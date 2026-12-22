class_name Pen
extends RefCounted

## Verzamelt vormen en tekent ze in één keer. Elke draw_-functie van Godot is een eigen opdracht
## voor de videokaart. Een figuurtje bestaat uit meer dan honderd vormen, dus in een groot
## gevecht worden dat er duizenden per beeld en gaat het spel haperen, vooral in de browser.
##
## De functies heten hetzelfde als die van CanvasItem en geven hetzelfde beeld. Teken alles
## met de pen en roep aan het einde flush() aan in _draw().
##
## Een onderdeel dat niet van vorm verandert, teken je één keer met een eigen pen. Daarna zet
## stamp() het neer. Dat is veel sneller dan steeds opnieuw tekenen.

const FEATHER := 1.25          # breedte van de zachte rand, net als in Godot
const CIRCLE_POINTS := 64
const ROUNDNESS := 0.04        # zoveel mag een cirkel met zachte rand van een echte cirkel afwijken

var _transform := Transform2D.IDENTITY
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _sequence := PackedInt32Array()   # per vorm: het nummer en het aantal punten
var _shapes: Array[PackedInt32Array] = []   # nummer -> driehoeken
var _numbers := {}                    # driehoeken, of een Pen die als stempel dient -> nummer
var _orders := {}                     # _sequence -> alle driehoeken samen
var _strokes := {}                    # [kleur, dikte, aantal punten] -> punten van het bolletje, kleuren en nummer

func clear() -> void:
	_transform = Transform2D.IDENTITY
	_points.clear()
	_colors.clear()
	_sequence.clear()

## Zet alles op het scherm. Alleen aanroepen vanuit _draw() van canvas.
func flush(canvas: CanvasItem) -> void:
	if not _points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _triangles(), _points, _colors)

## Zet neer wat er met een andere pen is getekend
func stamp(part: Pen) -> void:
	if not _numbers.has(part):
		_numbers[part] = _number_of(part._triangles())
	_add(part._points, part._colors, _numbers[part])

func draw_set_transform_matrix(matrix: Transform2D) -> void:
	_transform = matrix

func draw_set_transform(place: Vector2, rotation := 0.0, scale := Vector2.ONE) -> void:
	_transform = Transform2D(rotation, scale, 0, place)

# ---------- Vormen ----------

func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
	_add_plain(points, color, Geometry2D.triangulate_polygon(points))

func draw_rect(rect: Rect2, color: Color, filled := true, width := -1.0) -> void:
	rect = rect.abs()
	if not filled and (width >= rect.size.x or width >= rect.size.y):
		rect = rect.grow(width / 2)
		filled = true
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	if filled:
		_add_plain(points, color, PackedInt32Array([0, 1, 2, 0, 2, 3]))
	else:
		points.append(rect.position)
		draw_polyline(points, color, width)

func draw_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var side := (from - to).orthogonal().normalized() * width / 2
	_add_plain(PackedVector2Array([from + side, from - side, to - side, to + side]), color, PackedInt32Array([0, 1, 2, 0, 2, 3]))

func draw_arc(center: Vector2, radius: float, start: float, end: float, point_count: int, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in range(point_count):
		points.append(center + Vector2.from_angle(lerpf(start, end, i / (point_count - 1.0))) * radius)
	draw_polyline(points, color, width)

func draw_circle(center: Vector2, radius: float, color: Color, antialiased := false) -> void:
	var points := _circle(radius, antialiased)
	var colors := _filled(color, points.size())
	if antialiased:
		for i in range((points.size() + 1) / 2, points.size()):
			colors[i].a = 0
	_add(Transform2D(0, center) * points, colors, _number_of(_circle_triangles(points.size(), antialiased)))

func draw_polyline(points: PackedVector2Array, color: Color, width: float, antialiased := false) -> void:
	if antialiased:
		var closed := points[0].is_equal_approx(points[-1])
		_add(_soft_line(points, width), _soft_line_colors(points.size(), closed, color),
			_number_of(_soft_line_triangles(points.size(), closed)))
		return
	var edge := PackedVector2Array()
	var offsets := _edge_offsets(points)
	for i in range(points.size()):
		edge.append(points[i] + offsets[i] * width / 2)
		edge.append(points[i] - offsets[i] * width / 2)
	var triangles := PackedInt32Array()
	for i in range(0, edge.size() - 2, 2):
		triangles.append_array([i, i + 1, i + 2, i + 1, i + 2, i + 3])
	_add_plain(edge, color, triangles)

## Open lijn met een zachte rand en een bolletje op elk punt. Alleen de plek van de punten wordt
## elke keer berekend, dus dit is snel genoeg voor armen en benen die steeds bewegen.
func draw_round_line(points: PackedVector2Array, color: Color, width: float) -> void:
	var key := [color, width, points.size()]
	var fixed: Array = _strokes.get(key, [])
	if fixed.is_empty():
		var once := Pen.new()
		once.draw_polyline(points, color, width, true)
		for p in points:
			once.draw_circle(p, width / 2, color, true)
		fixed = [_circle(width / 2, true), once._colors, _number_of(once._triangles())]
		_strokes[key] = fixed
	var all := _soft_line(points, width)
	for p in points:
		all.append_array(Transform2D(0, p) * (fixed[0] as PackedVector2Array))
	_add(all, fixed[1], fixed[2])

# ---------- Verzamelen ----------

func _add(points: PackedVector2Array, colors: PackedColorArray, shape: int) -> void:
	_points.append_array(_transform * points)
	_colors.append_array(colors)
	_sequence.append(shape)
	_sequence.append(points.size())

func _number_of(triangles: PackedInt32Array) -> int:
	if not _numbers.has(triangles):
		_numbers[triangles] = _shapes.size()
		_shapes.append(triangles)
	return _numbers[triangles]

func _add_plain(points: PackedVector2Array, color: Color, triangles: PackedInt32Array) -> void:
	_add(points, _filled(color, points.size()), _number_of(triangles))

static func _filled(color: Color, count: int) -> PackedColorArray:
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(color)
	return colors

## Alle driehoeken samen. Een figuurtje tekent bijna steeds dezelfde reeks vormen, dus dit
## hoeft maar een paar keer te worden uitgerekend.
func _triangles() -> PackedInt32Array:
	if _orders.has(_sequence):
		return _orders[_sequence]
	var all := PackedInt32Array()
	var first := 0
	for i in range(0, _sequence.size(), 2):
		for index in _shapes[_sequence[i]]:
			all.append(first + index)
		first += _sequence[i + 1]
	_orders[_sequence.duplicate()] = all
	return all

# ---------- Cirkels ----------

## Eerst het midden, dan de rand en bij een zachte cirkel daarna de doorzichtige buitenrand
static func _circle(radius: float, antialiased: bool) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	if not antialiased:
		for i in range(CIRCLE_POINTS):
			points.append(Vector2.from_angle(TAU * i / CIRCLE_POINTS) * radius)
		return points
	var count := CIRCLE_POINTS
	if radius > ROUNDNESS:   # kleine cirkels zijn met minder punten ook rond
		count = clampi(ceili(PI / acos(1 - ROUNDNESS / radius) / 4) * 4, 12, CIRCLE_POINTS)
	radius = maxf(0, radius - FEATHER / 4)
	var border := FEATHER * radius if radius < 0.5 else FEATHER
	for r in [radius, radius + border]:
		for i in range(count):
			points.append(Vector2.from_angle(TAU * i / count) * r)
	return points

static func _circle_triangles(point_count: int, antialiased: bool) -> PackedInt32Array:
	var count := (point_count - 1) / 2 if antialiased else point_count - 1
	var triangles := PackedInt32Array()
	for i in range(count):
		var next := (i + 1) % count
		triangles.append_array([0, 1 + i, 1 + next])
	if antialiased:
		for i in range(count):
			var next := (i + 1) % count
			triangles.append_array([1 + i, 1 + count + i, 1 + next, 1 + count + i, 1 + next, 1 + count + next])
	return triangles

# ---------- Lijnen ----------

## Voor elk punt van een lijn: hoe ver de rand opzij ligt, bij een dikte van 2. In een hoek is dat verder.
static func _edge_offsets(points: PackedVector2Array) -> PackedVector2Array:
	var offsets := PackedVector2Array()
	var last := points.size() - 1
	var closed := points[0].is_equal_approx(points[last])
	var before := (points[last] - points[last - 1]).normalized() if closed else Vector2.ZERO
	for i in range(last + 1):
		var after := before
		if i < last:
			after = (points[i + 1] - points[i]).normalized()
			if after.is_zero_approx():
				after = before
		elif closed:
			after = (points[1] - points[0]).normalized()
		if before == Vector2.ZERO or before.is_equal_approx(after):
			offsets.append(after.orthogonal())
		else:
			var middle := (before - after).normalized()
			var sine := middle.cross(before)
			offsets.append(middle * clampf(1 / sine, -3, 3) if not is_zero_approx(sine) else after.orthogonal())
		before = after
	return offsets

## Per punt vier plekken naast elkaar: buitenrand, lijn, lijn, buitenrand.
## Een open lijn heeft aan beide uiteinden nog een doorzichtig randje.
static func _soft_line(points: PackedVector2Array, width: float) -> PackedVector2Array:
	# Godot maakt de lijn zelf iets smaller, omdat de zachte rand er nog bij komt
	if width <= FEATHER * 2:
		width *= 0.5
	elif width <= FEATHER * 4:
		width = remap(width, FEATHER * 2, FEATHER * 4, width * 0.5, width - FEATHER / 2)
	else:
		width -= FEATHER / 2
	var border := FEATHER * minf(1, width)
	var offsets := _edge_offsets(points)
	var edge := PackedVector2Array()
	var last := points.size() - 1
	var closed := points[0].is_equal_approx(points[last])
	for i in range(last + 1):
		var inner := offsets[i] * width / 2
		var outer := inner + offsets[i] * border
		var p := points[i]
		if i == 0 and not closed:
			var start := p - (points[1] - p).normalized() * border
			edge.append_array([start + outer, start + inner, start - inner, start - outer])
		edge.append_array([p + outer, p + inner, p - inner, p - outer])
		if i == last and not closed:
			var end := p + (p - points[last - 1]).normalized() * border
			edge.append_array([end + outer, end + inner, end - inner, end - outer])
	return edge

static func _soft_line_colors(point_count: int, closed: bool, color: Color) -> PackedColorArray:
	var clear_color := Color(color, 0)
	var colors := _filled(clear_color, 4 * (point_count + (0 if closed else 2)))
	for i in range(point_count):
		var first := 4 * (i + (0 if closed else 1))
		colors[first + 1] = color
		colors[first + 2] = color
	return colors

static func _soft_line_triangles(point_count: int, closed: bool) -> PackedInt32Array:
	var triangles := PackedInt32Array()
	var rows := point_count + (0 if closed else 2)
	for row in range(rows - 1):
		var i := row * 4
		# De naad in elk vlak loopt zoals bij Godot, in de laatste hoeken andersom
		if row == rows - 2 and not closed:
			triangles.append_array([i, i + 1, i + 4, i + 1, i + 4, i + 5, i + 3, i + 2, i + 7, i + 2, i + 7, i + 6])
		else:
			triangles.append_array([i + 1, i, i + 5, i, i + 5, i + 4, i + 2, i + 3, i + 6, i + 3, i + 6, i + 7])
		triangles.append_array([i + 1, i + 2, i + 5, i + 2, i + 5, i + 6])
	return triangles
