class_name CityMap
extends Control

## Tekent de stad als plattegrond van bovenaf. Gewone huizen blijven rustig op de
## achtergrond, het gebied van een bende is één vlak met één rand eromheen, en alleen
## gebouwen en troepen springen eruit. Kleur betekent altijd: van welke bende is dit.
##
## Dit is de klassieke kaart. De andere stijlen (CityMapDay, CityMapCrime en CityMapMetro) bouwen
## hierop voort en tekenen alleen anders. Style.new_map() maakt de kaart die de speler koos.

enum Highlight { NONE, NEIGHBOR, SELECTED, VIEWED }

const INK := Color("262233")
const STREET := Color("fbf9f4")
const BLOCK := Color("ded8cb")
const ROOF := Color("cfc8b9")
const PARK := Color("cfdcb9")
const TREE := Color("bccda3")
const RED_CROSS := Color("d8383a")
const HURT := Color("ff6a5c")
const SIDES := CityPlan.SIDES
const SEA := Color("9cc4d3")
const SHALLOWS := Color("b4d5df")   # ondiep water langs de kust
const WAVE := Color("83b1c3")
const QUAY := Color("7f8a90")
const COAST_WIDTH := 0.62           # dikte van de lijn van het ondiepe water, in blokken
const DECK := Color("cdb18a")       # wegdek van een brug

# Daken per soort blok: x, y, breedte en hoogte als deel van het blok
const ROOFS := [
	[[0.14, 0.14, 0.32, 0.72], [0.56, 0.14, 0.30, 0.32], [0.56, 0.56, 0.30, 0.30]],
	[[0.14, 0.14, 0.72, 0.30], [0.14, 0.56, 0.40, 0.30]],
	[[0.14, 0.14, 0.30, 0.30], [0.56, 0.14, 0.30, 0.72]],
]
const TREES := [Vector2(0.3, 0.34), Vector2(0.68, 0.3), Vector2(0.5, 0.7)]

const PARK_EVERY := 7               # zoveel van de blokken met gewone huizen is een park: één op de zoveel
const FACE_RADIUS := 0.32           # het gezicht van de leider van een groep, als deel van een blok
const SIGN_REACH := 0.3             # zo ver van het midden van een pictogram telt een tik als erop, in blokken
const NO_HOME := Vector2i(-1, -1)

const DEFAULTS := {
	"building": "",             # zie Building, leeg = gewone huizen
	"builder": "",              # het type van de bende die het gebouwd heeft, zie BuildingArt
	"art": -1,                  # welk ontwerp het heeft, -1 = de kaart wisselt ze af
	"level": 1,                 # level van het gebouw, vanaf 2 staan er zoveel stippen bij
	"bridge": false,            # een brug, met links en rechts of boven en onder land
	"look": 0,                  # willekeurig getal dat bepaalt welke huizen er staan
	"owner": Color.TRANSPARENT, # kleur van de eigenaar, doorzichtig = van niemand
	"gang": "",                 # het type van die bende, voor de stijlen met personages
	"text": "",                 # aantal troepen
	"wide": false,              # een thuisbasis van HomeBase.SIZE blokken breed en hoog, zie make_home
	"part_of": NO_HOME,         # dit blok hoort bij de thuisbasis op die plek, en tekent zelf niets
	"home": "",                 # het type van de bende van wie deze thuisbasis van oorsprong is
	"parts": [],                # de onderdelen die er al staan, zie HomeArt
	"face": "",                 # het gezicht van de leider van de groep, zie Mugshot. Leeg = iemand van de gang
	"crown": false,             # hier staat de Don
	"health": 1.0,              # gemiddelde gezondheid, onder de 1 komt er een balkje
	"highlight": Highlight.NONE,
}

var tile_size := 48.0
var sea := Rect2()             # waar het water rond de stad te zien is, leeg = geen water
var background := Color("ece7dc")   # kleur van het scherm rond de kaart
var backdrop: Texture2D = null       # herhaalde tekening rond de kaart, of niets
var _wave_scale := 1.0         # de golfjes groeien mee als de blokken groter worden
var _blocks: Dictionary = {}   # positie -> eigenschappen, zie DEFAULTS
var _font := FontVariation.new()

## Zonder tiles is de hele rechthoek stad, anders alleen die plekken en is de rest water
func _init(columns: int, rows: int, block_size: float, tiles := []) -> void:
	tile_size = block_size
	size = Vector2(columns, rows) * block_size
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # anders gaan de kleine gezichten korrelen
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.7
	for x in range(columns):
		for y in range(rows):
			if tiles.is_empty() or Vector2i(x, y) in tiles:
				_blocks[Vector2i(x, y)] = DEFAULTS.duplicate()

## Past alleen de genoemde eigenschappen aan (zie DEFAULTS), en tekent alleen opnieuw als dat nodig is
func change(pos: Vector2i, values: Dictionary) -> void:
	var updated: Dictionary = _blocks[pos].merged(values, true)
	if updated != _blocks[pos]:
		_blocks[pos] = updated
		queue_redraw()
		if updated.wide:
			for cell in CityPlan.home_cells(pos).slice(1):
				_blocks[cell].merge({"owner": updated.owner, "gang": updated.gang}, true)

## Maakt van dit blok en de blokken rechts en eronder één grote thuisbasis
func make_home(pos: Vector2i) -> void:
	for cell in CityPlan.home_cells(pos).slice(1):
		_blocks[cell].part_of = pos
	change(pos, {"wide": true})

## De plek waar dit blok bij hoort: het blok zelf, of de linkerbovenhoek van een thuisbasis
func place_of(pos: Vector2i) -> Vector2i:
	return pos if _blocks[pos].part_of == NO_HOME else _blocks[pos].part_of

## Waar het pictogram van een gebouw staat, vanaf het midden van het blok en gemeten in blokken
func sign_offset(troops: bool) -> Vector2:
	return Vector2(0.24, -0.22) if troops else Vector2.ZERO

## Of deze plek (in blokken) op het pictogram van dit blok ligt. Met wat ruimte eromheen voor vingers.
func is_on_sign(pos: Vector2i, spot: Vector2) -> bool:
	return spot.distance_to(Vector2(pos) + Vector2(0.5, 0.5) + sign_offset(_blocks[pos].text != "")) <= SIGN_REACH

func has_block(pos: Vector2i) -> bool:
	return _blocks.has(pos)

func cells() -> Array:
	return _blocks.keys()

## Tekent dezelfde kaart met blokken van een andere grootte
func resize_blocks(block_size: float) -> void:
	var factor := block_size / tile_size
	tile_size = block_size
	size *= factor
	sea = Rect2(sea.position * factor, sea.size * factor)
	_wave_scale *= factor
	queue_redraw()

# ---------- Tekenen ----------

func _draw() -> void:
	_draw_land()
	var areas := _areas()
	var borders := {}
	for color in areas:
		borders[color] = _draw_area(areas[color], color.lerp(Color.WHITE, 0.18))
	for pos in _blocks:
		if _blocks[pos].bridge:
			_draw_bridge(pos, _blocks[pos])
		else:
			_draw_block(pos, _blocks[pos])
	for pos in _homes():
		_draw_home(pos)
	for color in borders:
		for line in borders[color]:
			draw_polyline(line, color.lerp(INK, 0.38), tile_size * 0.09, true)
	for pos in _blocks:
		_draw_highlight(pos, _blocks[pos].highlight)
	for pos in _places():
		_draw_token(pos, _blocks[pos])

## De blokken van elke bende: kleur -> posities. Een brug hoort niet bij het vlak van een bende,
## die krijgt zelf de kleur van de eigenaar.
func _areas() -> Dictionary:
	var areas := {}
	for pos in _blocks:
		if _blocks[pos].owner.a > 0 and not _blocks[pos].bridge:
			areas.get_or_add(_blocks[pos].owner, {})[pos] = true
	return areas

func _is_park(block: Dictionary) -> bool:
	return is_park(block.look)

static func is_park(look: int) -> bool:
	return look % PARK_EVERY == 0

## Alle plekken van achter naar voor. Een grote thuisbasis telt als één plek, en komt voor de huizen
## naast haar voorste rij.
func _places() -> Array:
	var places := _blocks.keys().filter(func(pos): return _blocks[pos].part_of == NO_HOME)
	var row := func(pos): return pos.y + int(_blocks[pos].wide) * (HomeBase.SIZE - 1)
	places.sort_custom(func(a, b): return row.call(a) < row.call(b) or (row.call(a) == row.call(b) and a.x < b.x))
	return places

func _homes() -> Array:
	return _places().filter(func(pos): return _blocks[pos].building == Building.VILLA)

## Het stuk van de kaart dat deze plek inneemt
func _rect_of(pos: Vector2i) -> Rect2:
	return Rect2(Vector2(pos) * tile_size, Vector2.ONE * tile_size * (HomeBase.SIZE if _blocks[pos].wide else 1))

func _draw_home(pos: Vector2i, tint := Color.WHITE) -> void:
	HomeArt.draw(self, _blocks[pos].home, _blocks[pos].parts, _rect_of(pos), tint)

## Het teken van de bende die hier begon, in de kleur van wie de basis nu heeft
func _draw_emblem(pos: Vector2i) -> void:
	var block: Dictionary = _blocks[pos]
	var size := tile_size * (0.5 if block.wide else 0.32)
	var place := Rect2(_rect_of(pos).position - Vector2.ONE * tile_size * 0.04, Vector2.ONE * size)
	if not block.wide:
		place.position.x += tile_size - size   # links staat het gezicht van de leider
	var color: Color = block.owner.lerp(INK, 0.25) if block.owner.a > 0 else QUAY
	_box(place, color, size * 0.25, size * 0.08, INK)
	BuildingIcon.draw(self, GangType.icon(block.home), place.get_center(), size * 0.68, Color.WHITE, color)

func _face_of(block: Dictionary) -> String:
	if block.face != "":
		return block.face
	var design := GangDesign.of(block.gang)
	return design.dons()[0].id if block.crown else str(1 + block.look % design.face_count())

## De groep op deze plek: het gezicht van de leider met het aantal troepen eronder
func _draw_group(pos: Vector2i, back: Color, edge := Color.WHITE) -> void:
	var block: Dictionary = _blocks[pos]
	var t := tile_size
	var center := _rect_of(pos).get_center() - Vector2(0, t * 0.08)
	var radius := t * FACE_RADIUS
	if block.wide:
		center.y += t * 0.55
		radius *= 1.25
	elif block.building != "":
		center.x -= t * 0.18
		radius *= 0.85
	draw_leader(self, block.gang, _face_of(block), center, radius, block.owner, block.crown)
	_draw_count(center + Vector2(0, radius * 1.15), block, t * (0.32 if block.wide else 0.28), back, edge)

static func draw_leader(canvas: CanvasItem, gang_type: String, face: String, center: Vector2, radius: float, color: Color, crown: bool) -> void:
	Mugshot.draw_round(canvas, gang_type, face, center, radius, color)
	if crown:
		_draw_crown(canvas, center - Vector2(0, radius * 1.3), radius * 0.5)

## Of deze brug van links naar rechts loopt
func _is_across(pos: Vector2i) -> bool:
	return _blocks.has(pos + Vector2i.LEFT) and _blocks.has(pos + Vector2i.RIGHT)

func _box(rect: Rect2, color: Color, radius: float, line := 0.0, line_color := Color.WHITE) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(roundi(radius))
	if line > 0:
		style.border_color = line_color
		style.set_border_width_all(maxi(1, roundi(line)))
	draw_style_box(style, rect)

## Het water met daarin de stad. De straat steekt overal een stukje buiten de blokken.
func _draw_land() -> void:
	if sea.has_area():
		draw_rect(sea, SEA)
		_draw_waves()
	var land := {}
	for pos in _blocks:
		if not _blocks[pos].bridge:
			land[pos] = true
	# Eerst de dikke lijnen van de kust, met het land eroverheen. Wat je ziet, valt buiten de blokken.
	var coast := _draw_area(land, STREET)
	if sea.has_area():
		for edge in [[COAST_WIDTH, SHALLOWS], [0.36, QUAY]]:
			for line in coast:
				draw_polyline(line, edge[1], tile_size * edge[0], true)
		_draw_area(land, STREET)
	for line in coast:
		draw_polyline(line, STREET, tile_size * 0.24, true)

func _draw_waves() -> void:
	var step := Vector2(92, 58) * _wave_scale
	for y in range(int(sea.size.y / step.y)):
		for x in range(int(sea.size.x / step.x) + 1):
			# Steeds op dezelfde plek, maar niet in nette rijen
			var place := sea.position + step * Vector2(x + 0.5 * (y % 2), y + 0.5)
			place += Vector2((x * 37 + y * 53) % 30 - 15, (x * 29 + y * 17) % 20 - 10) * _wave_scale
			for side: int in [-1, 1]:
				draw_arc(place + Vector2(7 * side, 0) * _wave_scale, 7 * _wave_scale, 0.35, PI - 0.35, 8, WAVE, 2.5 * _wave_scale, true)

func _draw_bridge(pos: Vector2i, block: Dictionary) -> void:
	var middle := (Vector2(pos) + Vector2(0.5, 0.5)) * tile_size
	# In de tekening loopt de brug van links naar rechts
	draw_set_transform(middle, 0.0 if _is_across(pos) else PI / 2, Vector2.ONE * tile_size)
	var color: Color = block.owner.lerp(Color.WHITE, 0.25) if block.owner.a > 0 else DECK
	draw_rect(Rect2(-0.56, -0.36, 1.12, 0.72), color.lerp(INK, 0.5))   # leuning
	draw_rect(Rect2(-0.56, -0.29, 1.12, 0.58), color)
	for i in range(8):
		draw_line(Vector2(-0.49 + i * 0.14, -0.29), Vector2(-0.49 + i * 0.14, 0.29), color.lerp(INK, 0.16), 0.02)
	draw_set_transform(Vector2.ZERO)

func _draw_block(pos: Vector2i, block: Dictionary) -> void:
	var gap := tile_size * 0.055
	var rect := Rect2(Vector2(pos) * tile_size, Vector2.ONE * tile_size).grow(-gap)
	var owned: bool = block.owner.a > 0
	var park: bool = _is_park(block)
	_box(rect, block.owner.lerp(Color.WHITE, 0.36) if owned else PARK if park else BLOCK, tile_size * 0.14)
	if block.building != "" or block.text != "" or block.part_of != NO_HOME:
		return   # hier komt een gebouw of een aantal te staan
	# De daken hebben bijna dezelfde kleur als het blok
	var color: Color = block.owner.lerp(Color.WHITE, 0.25) if owned else TREE if park else ROOF
	if park:
		for tree in TREES:
			draw_circle(rect.position + rect.size * tree, rect.size.x * 0.13, color, true, -1, true)
	else:
		for roof in ROOFS[block.look / 7 % ROOFS.size()]:
			draw_rect(Rect2(rect.position + rect.size * Vector2(roof[0], roof[1]), rect.size * Vector2(roof[2], roof[3])), color)

func _draw_highlight(pos: Vector2i, highlight: Highlight) -> void:
	var rect := _rect_of(pos)
	match highlight:
		Highlight.SELECTED:
			_box(rect.grow(tile_size * 0.05), Color.TRANSPARENT, tile_size * 0.22, tile_size * 0.12, INK)
		Highlight.VIEWED:
			_box(rect, Color.TRANSPARENT, tile_size * 0.2, tile_size * 0.06, INK)
		Highlight.NEIGHBOR:
			_box(rect.grow(-tile_size * 0.05), Color.TRANSPARENT, tile_size * 0.16, tile_size * 0.09, Color.WHITE)
			_box(rect.grow(-tile_size * 0.05), Color.TRANSPARENT, tile_size * 0.16, tile_size * 0.05, INK)

func _draw_token(pos: Vector2i, block: Dictionary) -> void:
	var center := (Vector2(pos) + Vector2(0.5, 0.5)) * tile_size
	var dark: Color = block.owner.lerp(INK, 0.6)
	if block.building == Building.VILLA:
		_draw_emblem(pos)
	elif block.building != "":
		var radius: float = tile_size * 0.36
		var place := center + (sign_offset(block.text != "") * tile_size)
		if block.text != "":
			radius *= 0.72
		draw_circle(place, radius, Color.WHITE, true, -1, true)
		var icon_color := RED_CROSS if block.building == Building.HOSPITAL else INK
		BuildingIcon.draw(self, block.building, place, radius * 1.22, icon_color, Color.WHITE)
		if block.level > 1:
			for i in range(block.level):
				var dot := place + Vector2.from_angle(0.45 * (i - (block.level - 1) / 2.0)) * radius
				draw_circle(dot, tile_size * 0.09, INK, true, -1, true)
				draw_circle(dot, tile_size * 0.06, Figure.GOLD, true, -1, true)
	if block.text != "":
		_draw_group(pos, dark)
	elif block.crown:   # de Don ligt hier alleen in het ziekenhuis
		_draw_crown(self, center - Vector2(0, tile_size * 0.48), tile_size * 0.17)

static func _draw_crown(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	var crown := Transform2D(0, center) * MapController.crown_points(radius)
	var line := crown.duplicate()
	line.append_array([crown[0], crown[1]])
	canvas.draw_polyline(line, INK, radius * 0.53, true)
	canvas.draw_colored_polygon(crown, Figure.GOLD)

## Een rijtje gouden stippen voor het level, vanaf level 2
func _draw_level(center: Vector2, level: int) -> void:
	if level < 2:
		return
	for i in range(level):
		var dot := center + Vector2((i - (level - 1) / 2.0) * tile_size * 0.17, 0)
		draw_circle(dot, tile_size * 0.09, INK, true, -1, true)
		draw_circle(dot, tile_size * 0.06, Figure.GOLD, true, -1, true)

func _draw_count(center: Vector2, block: Dictionary, height: float, back: Color, edge := Color.WHITE) -> void:
	var font_size := maxi(10, roundi(height))
	var text_width := _font.get_string_size(block.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pill := Vector2(maxf(text_width + height * 0.6, height * 1.3), height * 1.24)
	var rect := Rect2(center - pill / 2, pill)
	_box(rect, back, pill.y / 2, height * 0.11, edge)
	var baseline := center.y + (_font.get_ascent(font_size) - _font.get_descent(font_size)) / 2
	draw_string(_font, Vector2(rect.position.x, baseline), block.text, HORIZONTAL_ALIGNMENT_CENTER, pill.x, font_size)
	if block.health < 1.0:
		var bar_height := maxf(5, height * 0.32)
		_draw_health(Vector2(center.x, rect.end.y - height * 0.08 + bar_height / 2), block.health, bar_height, tile_size * 0.64)

func _draw_health(center: Vector2, health: float, height: float, width: float) -> void:
	var bar := Rect2(center - Vector2(width, height) / 2, Vector2(width, height))
	_box(bar, INK, height / 2)
	bar = bar.grow(-1.5)
	bar.size.x *= health
	_box(bar, HURT, bar.size.y / 2)

# ---------- Gebied van een bende ----------

## Vult deze blokken als één vlak en geeft de afgeronde randen terug, om later over de blokken te tekenen
func _draw_area(area: Dictionary, fill: Color) -> Array[PackedVector2Array]:
	var radius := tile_size * 0.26
	for pos in area:
		# Alleen een hoek die naar buiten steekt wordt rond, de rest sluit aan op de buren
		var side := SIDES.map(func(d): return area.has(pos + d))
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.anti_aliasing = false   # anders zie je naden tussen de blokken
		style.corner_radius_top_left = 0 if side[3] or side[0] else roundi(radius)
		style.corner_radius_top_right = 0 if side[0] or side[1] else roundi(radius)
		style.corner_radius_bottom_right = 0 if side[1] or side[2] else roundi(radius)
		style.corner_radius_bottom_left = 0 if side[2] or side[3] else roundi(radius)
		draw_style_box(style, Rect2(Vector2(pos) * tile_size, Vector2.ONE * tile_size))

	var lines: Array[PackedVector2Array] = []
	for outline in _outlines(area):
		var line := PackedVector2Array()
		for i in range(outline.size()):
			var corner := Vector2(outline[i]) * tile_size
			var from := Vector2(outline[i - 1] - outline[i]).normalized() * radius
			var to := Vector2(outline[(i + 1) % outline.size()] - outline[i]).normalized() * radius
			var arc := PackedVector2Array()
			for step in range(7):
				# Kwart cirkel van de ene kant van de hoek naar de andere
				var angle := step / 6.0 * PI / 2
				arc.append(corner + from * (1 - sin(angle)) + to * (1 - cos(angle)))
			line.append_array(arc)
			if from.cross(to) > 0:   # hoek naar binnen: ook het stukje buiten het blok inkleuren
				var wedge := arc.duplicate()
				wedge.append(corner)
				draw_colored_polygon(wedge, fill)
		line.append_array([line[0], line[1]])
		lines.append(line)
	return lines

## De hoekpunten van alle randen rond het gebied, met de klok mee
func _outlines(area: Dictionary) -> Array:
	# Elke zijde van een blok zonder buur uit het gebied is een stukje rand
	var next := {}   # beginpunt -> lijst met eindpunten
	for pos in area:
		var corners := [pos, pos + Vector2i(1, 0), pos + Vector2i(1, 1), pos + Vector2i(0, 1)]
		for i in range(4):
			if not area.has(pos + SIDES[i]):
				next.get_or_add(corners[i], []).append(corners[(i + 1) % 4])

	var outlines := []
	while not next.is_empty():
		var point: Vector2i = next.keys()[0]
		var points: Array[Vector2i] = []
		var direction := Vector2i.ZERO
		while next.has(point):
			var options: Array = next[point]
			# Raken twee blokken elkaar alleen met de punt, dan hoort de bocht naar rechts erbij
			var pick := maxi(0, options.find(point + Vector2i(-direction.y, direction.x)))
			var target: Vector2i = options.pop_at(pick)
			if options.is_empty():
				next.erase(point)
			if target - point != direction:
				points.append(point)   # rechtdoor is geen hoek
			direction = target - point
			point = target
		if points.size() > 1 and _in_line(points[-1], points[0], points[1]):
			points.remove_at(0)   # het beginpunt lag midden op een rechte rand
		outlines.append(points)
	return outlines

func _in_line(a: Vector2i, b: Vector2i, c: Vector2i) -> bool:
	return (a.x == b.x and b.x == c.x) or (a.y == b.y and b.y == c.y)
