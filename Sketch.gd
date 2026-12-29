class_name Sketch
extends Pen

## Een pen voor de bewegende dons, zie DonScene. Hiermee teken je zoals in een stripverhaal: vlakken
## met een dikke inktlijn eromheen, gloed en rook. Width is steeds de dikte van die lijn, 0 = geen lijn.
## Wat niet van vorm verandert wordt bewaard en daarna alleen nog neergezet.

const INK := Color("0d0d14")
const CURVE_STEPS := 9
const GLOW_POINTS := 20
const GLOW_RINGS := [[0.4, 0.45], [0.7, 0.17], [1.0, 0.0]]   # hoe ver van het midden, en hoe sterk nog
const DROP := 30.0
const MOST_ORDERS := 60       # vonken en regen geven steeds andere reeksen, dus af en toe opruimen
const MOST_PARTS := 600

static var _paths := {}       # tekst van een pad -> [punten, of hij dicht is] per stuk
static var _glow_points := PackedVector2Array()
static var _glow_shape := PackedInt32Array()

var alpha := 1.0              # alles wat je tekent wordt zoveel doorzichtig
var _parts := {}              # sleutel -> Pen met een vaste vorm
var _stack: Array[Transform2D] = []

func start() -> void:
	clear()
	_stack.clear()
	alpha = 1.0
	if _orders.size() > MOST_ORDERS:
		_orders.clear()
	if _parts.size() > MOST_PARTS:
		_parts.clear()
	if _strokes.size() > MOST_PARTS:
		_strokes.clear()

## Gooit alle bewaarde vormen weg
func forget() -> void:
	for kept in [_parts, _numbers, _orders, _strokes, _shapes]:
		kept.clear()

# ---------- Plaats ----------

## Alles tot pop() staat ten opzichte van deze plek
func push(x: float, y: float, size := Vector2.ONE, turn := 0.0) -> void:
	_stack.append(_transform)
	_transform = _transform * Transform2D(turn, size, 0, Vector2(x, y))

func pop() -> void:
	_transform = _stack.pop_back()

func scaled(x: float, y: float, size: float, turn := 0.0) -> void:
	push(x, y, Vector2(size, size), turn)

# ---------- Vormen ----------

## Een vorm die altijd hetzelfde is: make krijgt één keer een eigen Sketch om op te tekenen
func part(key: Variant, make: Callable) -> void:
	if not _parts.has(key):
		var made := Sketch.new()
		make.call(made)
		_parts[key] = made
	stamp(_parts[key])

func stamp(made: Pen) -> void:
	if alpha >= 1:
		super(made)
		return
	if not _numbers.has(made):
		_numbers[made] = _number_of(made._triangles())
	var colors := made._colors.duplicate()
	for i in range(colors.size()):
		colors[i].a *= alpha
	_add(made._points, colors, _numbers[made])

## Een pad zoals in SVG, met alleen de hoofdletters M, L, H, V, C en Z
func shape(path: String, fill: Color, width := 6.0, edge := INK) -> void:
	part([path, fill, width, edge], func(on: Sketch):
		for piece in _pieces(path):
			var points: PackedVector2Array = piece[0]
			if fill.a > 0:
				on.draw_colored_polygon(points, fill)
				if width <= 0:   # zachte rand
					on.draw_polyline(_closed(points), fill, 1.5, true)
			if width > 0:
				on.draw_round_line(_closed(points) if piece[1] else points, edge, width))

func curve(path: String, color: Color, width: float) -> void:
	shape(path, Color.TRANSPARENT, width, color)

func dot(x: float, y: float, radius: float, color: Color, width := 0.0, tall := -1.0, turn := 0.0) -> void:
	if radius <= 0:
		return
	color.a *= alpha
	push(x, y, Vector2(1, 1.0 if tall < 0 else maxf(tall, 0.01) / radius), turn)
	if width > 0:
		var ink := Color(INK, alpha)
		if tall < 0:
			draw_circle(Vector2.ZERO, radius + width / 2, ink, true)
		else:   # de lijn is overal even dik
			pop()
			push(x, y, Vector2(1, (tall + width / 2) / (radius + width / 2)), turn)
			draw_circle(Vector2.ZERO, radius + width / 2, ink, true)
			pop()
			push(x, y, Vector2(1, maxf(0.01, tall - width / 2) / maxf(0.01, radius - width / 2)), turn)
		radius -= width / 2
	if radius > 0 and color.a > 0:
		draw_circle(Vector2.ZERO, radius, color, true)
	pop()

## Een stip die steeds van grootte verandert, zoals schuim of een vonk. Sneller dan dot().
func drop(x: float, y: float, radius: float, color: Color, tall := -1.0) -> void:
	push(x, y, Vector2(radius, radius if tall < 0 else tall) / DROP)
	part(color, func(on: Sketch): on.dot(0, 0, DROP, color))
	pop()

func box(x: float, y: float, wide: float, tall: float, color: Color, width := 0.0, corner := 0.0) -> void:
	color.a *= alpha
	if width > 0:
		_round_box(Rect2(x, y, wide, tall).grow(width / 2), Color(INK, alpha), corner + width / 2)
		_round_box(Rect2(x, y, wide, tall).grow(-width / 2), color, maxf(0, corner - width / 2))
	else:
		_round_box(Rect2(x, y, wide, tall), color, corner)

func _round_box(area: Rect2, color: Color, corner: float) -> void:
	corner = minf(corner, minf(area.size.x, area.size.y) / 2)
	if corner < 1:
		convex(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]), color)
		return
	var points := PackedVector2Array()
	var inner := area.grow(-corner)
	for i in range(4):
		var middle := Vector2(inner.end.x if i in [0, 3] else inner.position.x, inner.end.y if i < 2 else inner.position.y)
		for step in range(5):
			points.append(middle + Vector2.from_angle((i + step / 4.0) * PI / 2) * corner)
	convex(points, color)

## Een vlak zonder deuken, met een zachte rand
func convex(points: PackedVector2Array, color: Color) -> void:
	var count := points.size()
	var closed := _closed(points)
	var offsets := _edge_offsets(closed)
	var away := 1.0 if Geometry2D.is_polygon_clockwise(points) else -1.0
	if (points[0] + offsets[0] * away).distance_squared_to(_middle(points)) < points[0].distance_squared_to(_middle(points)):
		away = -away
	var all := points.duplicate()
	for i in range(count):
		all.append(points[i] + offsets[i] * away * FEATHER)
	var colors := _filled(color, count * 2)
	for i in range(count, count * 2):
		colors[i].a = 0
	_add(all, colors, _convex_number(count))

static func _middle(points: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in points:
		sum += p
	return sum / points.size()

func _convex_number(count: int) -> int:
	var key := "convex%d" % count
	if not _numbers.has(key):
		var triangles := PackedInt32Array()
		for i in range(1, count - 1):
			triangles.append_array([0, i, i + 1])
		for i in range(count):
			var next := (i + 1) % count
			triangles.append_array([i, next, count + i, next, count + i, count + next])
		_numbers[key] = _number_of(triangles)
	return _numbers[key]

func poly(points: Array, color: Color, width := 0.0) -> void:
	var packed := PackedVector2Array(points)
	color.a *= alpha
	convex(packed, color)
	if width > 0:
		draw_round_line(_closed(packed), Color(INK, alpha), width)

func line(points: Array, color: Color, width: float) -> void:
	color.a = snappedf(color.a * alpha, 0.05)
	draw_round_line(PackedVector2Array(points), color, snappedf(width, 0.5))

## Regen en vonken: korte streepjes zonder ronde punten
func dash(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	color.a *= alpha
	draw_line(from, to, color, width)

func ring(x: float, y: float, radius: float, color: Color, width: float, from := 0.0, to := TAU) -> void:
	var points := PackedVector2Array()
	for i in range(33):
		points.append(Vector2(x, y) + Vector2.from_angle(lerpf(from, to, i / 32.0)) * radius)
	color.a *= alpha
	draw_polyline(points, color, width, true)

# ---------- Licht en lucht ----------

func glow(x: float, y: float, radius: float, color: Color, strength := 1.0) -> void:
	strength *= alpha
	if strength <= 0.004 or radius <= 0:
		return
	if _glow_shape.is_empty():
		_make_glow()
	if not _numbers.has("glow"):
		_numbers["glow"] = _number_of(_glow_shape)
	var colors := PackedColorArray([Color(color, minf(1, strength))])
	for ring_at in GLOW_RINGS:
		colors.append_array(_filled(Color(color, strength * ring_at[1]), GLOW_POINTS))
	_add(Transform2D(0, Vector2(radius, radius), 0, Vector2(x, y)) * _glow_points, colors, _numbers["glow"])

static func _make_glow() -> void:
	_glow_points.append(Vector2.ZERO)
	for ring_at in GLOW_RINGS:
		for i in range(GLOW_POINTS):
			_glow_points.append(Vector2.from_angle(TAU * i / GLOW_POINTS) * ring_at[0])
	for i in range(GLOW_POINTS):
		var next := (i + 1) % GLOW_POINTS
		_glow_shape.append_array([0, 1 + i, 1 + next])
		for r in range(GLOW_RINGS.size() - 1):
			var a := 1 + r * GLOW_POINTS
			_glow_shape.append_array([a + i, a + next, a + GLOW_POINTS + i, a + next, a + GLOW_POINTS + i, a + GLOW_POINTS + next])

## Een vlak dat van links naar rechts of van boven naar onder verkleurt
func blend(area: Rect2, first: Color, last: Color, down := true) -> void:
	first.a *= alpha
	last.a *= alpha
	_add(PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]),
		PackedColorArray([first, first, last, last] if down else [first, last, last, first]), _number_of(PackedInt32Array([0, 1, 2, 0, 2, 3])))

## De lucht: stops = [hoogte van 0 tot 1, kleur]
func sky(stops: Array) -> void:
	for i in range(stops.size() - 1):
		var top: float = -60.0 if i == 0 else stops[i][0] * 1000.0
		var bottom: float = 1060.0 if i == stops.size() - 2 else stops[i + 1][0] * 1000.0
		blend(Rect2(-60, top, 920, bottom - top), stops[i][1], stops[i + 1][1])

func smoke(x: float, y: float, t: float, color: Color, count: int, up: float, size: float, strength: float, drift := 40.0, speed := 0.16) -> void:
	for i in range(count):
		var p := fposmod(t * speed + float(i) / count, 1)
		glow(x + sin(p * 5 + i * 2) * drift * p + drift * p * 0.6, y - up * p, size * (0.5 + p * 1.5), color, strength * 1.9 * (1 - p) * minf(1, p * 6))

func flame(x: float, y: float, size: float, t: float, i := 0, outside := Color("ff9d2e"), inside := Color("ffe08a")) -> void:
	push(x, y, Vector2(size * (1 + 0.12 * sin(t * 11 + i)), size * (1 + 0.18 * sin(t * 9 + i * 2))), 0.08 * sin(t * 6 + i))
	shape("M0,0C-18,-4 -16,-26 0,-48C16,-26 18,-4 0,0Z", outside, 0)
	shape("M0,-2C-9,-4 -8,-16 0,-28C8,-16 9,-4 0,-2Z", inside, 0)
	pop()

# ---------- Paden ----------

static func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var closed := points.duplicate()
	if not closed[0].is_equal_approx(closed[-1]):
		closed.append(closed[0])
	return closed

static func _pieces(path: String) -> Array:
	if _paths.has(path):
		return _paths[path]
	var pieces := []
	var points := PackedVector2Array()
	var finder := RegEx.create_from_string("([MLHVCZ])([^MLHVCZ]*)")
	for found in finder.search_all(path):
		var numbers := found.get_string(2).replace(",", " ").split_floats(" ", false)
		var here := points[-1] if not points.is_empty() else Vector2.ZERO
		match found.get_string(1):
			"M":
				if points.size() > 1:
					pieces.append([points, false])
				points = PackedVector2Array([Vector2(numbers[0], numbers[1])])
			"L":
				for i in range(0, numbers.size(), 2):
					points.append(Vector2(numbers[i], numbers[i + 1]))
			"H":
				points.append(Vector2(numbers[0], here.y))
			"V":
				points.append(Vector2(here.x, numbers[0]))
			"C":
				for i in range(0, numbers.size(), 6):
					here = points[-1]
					for step in range(1, CURVE_STEPS + 1):
						points.append(here.bezier_interpolate(Vector2(numbers[i], numbers[i + 1]), Vector2(numbers[i + 2], numbers[i + 3]), Vector2(numbers[i + 4], numbers[i + 5]), float(step) / CURVE_STEPS))
			"Z":
				if points[0].is_equal_approx(points[-1]):
					points.remove_at(points.size() - 1)
				pieces.append([points, true])
				points = PackedVector2Array()
	if points.size() > 1:
		pieces.append([points, false])
	_paths[path] = pieces
	return pieces
