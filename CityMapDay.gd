class_name CityMapDay
extends CityMap

## De speelmap als stad bij daglicht, schuin van bovenaf. De huizen, parken en bruggen komen uit
## res://gritty/map/day.webp en de speciale gebouwen uit res://gritty/map/buildings.webp. De
## straten en het water tekenen we zelf. Bij de troepen staat iemand van de gang.

const PICTURE := "res://gritty/map/day.webp"
const BUILDINGS_PICTURE := "res://gritty/map/buildings.webp"
const CELL := Vector2(320, 400)    # één tekening in het plaatje
const MIDDLE := Vector2(140, 272)  # daarin het midden van het blok
const CELL_TILE := 224.0           # zo breed is een blok in het plaatje
const COLUMNS := 6
const HOUSES := 12
const PARKS := 3
const BRIDGES := ["bridge_down", "bridge_across"]   # in het plaatje na de huizen en de parken
# De kolommen in het plaatje met gebouwen. Van elk gebouw staan er DESIGNS ontwerpen onder elkaar.
const BUILDINGS := [Building.CAFE, Building.SHOP, Building.GYM, Building.HOSPITAL, Building.YOUTH_CENTER,
	Building.NIGHTCLUB, Building.FIGHT_CLUB, Building.CASINO, Building.VILLA, Building.HARBOR]
const DESIGNS := 3
const HOUSE_TINT := 0.62      # zoveel krijgen de huizen de kleur van de eigenaar
const BUILDING_TINT := 0.22   # een gebouw minder, anders zie je zijn eigen kleuren niet meer

const WATER := Color("3f8fa6")
const RIPPLE := Color("62acbe")
const SHORE := Color("7cc4cc")
const WALL := Color("cfc8b6")
const ROAD := Color("6d7079")
const ROAD_LINE := Color("e6dcb8")
const PAVEMENT := Color("b9b3a4")
const GRASS := Color("6fa052")
const SIGNS := {   # kleur van het bord bij een gebouw
	Building.GYM: Color("c9771a"), Building.HOSPITAL: Color("cf2f2f"), Building.CAFE: Color("8a4a26"),
	Building.SHOP: Color("23875a"), Building.YOUTH_CENTER: Color("6f4ab8"), Building.NIGHTCLUB: Color("c22a80"),
	Building.FIGHT_CLUB: Color("a8391c"), Building.HARBOR: Color("1f6f9c"), Building.CASINO: Color("b8860b"),
}

var _picture: Texture2D
var _buildings_picture: Texture2D

func _init(columns: int, rows: int, block_size: float, tiles := []) -> void:
	super(columns, rows, block_size, tiles)
	background = WATER
	_picture = load(PICTURE)
	_buildings_picture = load(BUILDINGS_PICTURE)

func _draw() -> void:
	if sea.has_area():
		draw_rect(sea, WATER)
		_draw_ripples()
	_draw_ground()
	var areas := _areas()
	for color in areas:
		for line in _draw_area(areas[color], Color(color, 0.5)):
			draw_polyline(line, INK, tile_size * 0.17, true)
			draw_polyline(line, color, tile_size * 0.12, true)
			draw_polyline(line, Color.WHITE, tile_size * 0.03, true)
	var places := _blocks.keys()
	places.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))   # van achter naar voor
	var designs := _designs(places)
	for pos in places:
		_draw_picture(pos, designs.get(pos, 0))
	for pos in _blocks:
		_draw_highlight(pos, _blocks[pos].highlight)
	for pos in places:
		_draw_token(pos, _blocks[pos])

func _draw_ripples() -> void:
	var step := Vector2(74, 46) * _wave_scale
	for y in range(int(sea.size.y / step.y)):
		for x in range(int(sea.size.x / step.x) + 1):
			var place := sea.position + step * Vector2(x + 0.5 * (y % 2), y + 0.5)
			place += Vector2((x * 37 + y * 53) % 40 - 20, (x * 29 + y * 17) % 20 - 10) * _wave_scale
			var ripple := Rect2(place, Vector2(16 + (x * 13 + y * 7) % 26, 2.5) * _wave_scale)
			if sea.encloses(ripple):
				draw_rect(ripple, RIPPLE)

func _draw_ground() -> void:
	var land := {}
	for pos in _blocks:
		if not _blocks[pos].bridge:
			land[pos] = true
	var coast := _draw_area(land, ROAD)
	for edge in [[0.5, SHORE], [0.34, WATER.darkened(0.12)], [0.24, INK], [0.16, WALL]]:
		for line in coast:
			draw_polyline(line, edge[1], tile_size * edge[0], true)
	_draw_area(land, ROAD)
	var t := tile_size
	for pos: Vector2i in land:
		var corner := Vector2(pos) * t
		var park: bool = _is_park(_blocks[pos])
		draw_rect(Rect2(corner, Vector2.ONE * t).grow(-0.09 * t), INK)
		draw_rect(Rect2(corner, Vector2.ONE * t).grow(-0.115 * t), GRASS if park else PAVEMENT)
		for i in range(5):   # strepen op de weg
			var along := (0.16 + i * 0.16) * t
			if land.has(pos + Vector2i.RIGHT):
				draw_rect(Rect2(corner + Vector2(t * 0.99, along), Vector2(0.02, 0.08) * t), ROAD_LINE)
			if land.has(pos + Vector2i.DOWN):
				draw_rect(Rect2(corner + Vector2(along, t * 0.99), Vector2(0.08, 0.02) * t), ROAD_LINE)

## Welk ontwerp elk gebouw krijgt: positie -> nummer. Het toeval van de stad bepaalt waar een soort
## begint, daarna wisselen de ontwerpen elkaar af. Zo staan er nooit alleen dezelfde cafés, en
## een bewaarde stad ziet er altijd weer hetzelfde uit.
func _designs(places: Array) -> Dictionary:
	var designs := {}
	var next := {}
	for pos: Vector2i in places:
		var type: String = _blocks[pos].building
		if type != "":
			designs[pos] = next.get(type, _blocks[pos].look) % DESIGNS
			next[type] = designs[pos] + 1
	return designs

func _draw_picture(pos: Vector2i, design: int) -> void:
	var block: Dictionary = _blocks[pos]
	var special: bool = block.building != "" and not block.bridge
	var number := 0
	if special:
		number = design * BUILDINGS.size() + BUILDINGS.find(block.building)
	elif block.bridge:
		number = HOUSES + PARKS + BRIDGES.find("bridge_across" if _is_across(pos) else "bridge_down")
	elif _is_park(block):
		number = HOUSES + block.look / 7 % PARKS
	else:
		number = block.look / 7 % HOUSES
	var columns := BUILDINGS.size() if special else COLUMNS
	var source := Rect2(Vector2(number % columns, number / columns) * CELL, CELL)
	var by := tile_size / CELL_TILE
	var target := Rect2((Vector2(pos) + Vector2(0.5, 0.5)) * tile_size - MIDDLE * by, CELL * by)
	var amount := BUILDING_TINT if special else HOUSE_TINT
	var tint: Color = Color.WHITE.lerp(block.owner.lightened(0.35), amount) if block.owner.a > 0 else Color.WHITE
	draw_texture_rect_region(_buildings_picture if special else _picture, target, source, tint)

func _draw_highlight(pos: Vector2i, highlight: Highlight) -> void:
	if highlight == Highlight.NONE:
		return
	var t := tile_size
	var rect := Rect2(Vector2(pos) * t, Vector2.ONE * t)
	var color: Color = Figure.GOLD if highlight == Highlight.SELECTED else Color.WHITE
	if highlight == Highlight.NEIGHBOR:
		_box(rect.grow(-t * 0.05), Color(Color.WHITE, 0.3), t * 0.1)
	_box(rect.grow(t * 0.02), Color.TRANSPARENT, t * 0.12, t * 0.13, INK)
	_box(rect.grow(-t * 0.015), Color.TRANSPARENT, t * 0.1, t * (0.07 if highlight != Highlight.VIEWED else 0.04), color)

func _draw_token(pos: Vector2i, block: Dictionary) -> void:
	var t := tile_size
	var center := (Vector2(pos) + Vector2(0.5, 0.5)) * t
	var troops: bool = block.text != ""
	if block.building != "":
		# In een hoek, zodat het gebouw zelf te zien blijft
		_draw_sign(center + (Vector2(0.35, -0.35) if troops else Vector2(-0.33, 0.33)) * t, block)
	if not troops:
		return
	var feet := center + Vector2(-0.2 if block.building != "" else -0.12, 0.4) * t
	var height := t * (1.2 if block.crown else 0.95)
	draw_set_transform(feet, 0, Vector2(1, 0.34))
	draw_circle(Vector2.ZERO, t * 0.31, INK, true, -1, true)
	draw_circle(Vector2.ZERO, t * 0.27, block.owner, true, -1, true)
	_figure_of(block).draw_standing(self, feet, height)
	if block.crown:
		_draw_crown(feet - Vector2(0, height + t * 0.1), t * 0.15)
	_draw_count(center + Vector2(0.2, 0.3) * t, block, t * 0.34, INK, block.owner)

func _draw_sign(center: Vector2, block: Dictionary) -> void:
	var t := tile_size
	var color: Color = block.owner.lerp(INK, 0.6) if block.home else SIGNS.get(block.building, Color.WHITE)
	var size := t * (0.34 if block.home else 0.31)
	_box(Rect2(center - Vector2.ONE * size / 2, Vector2.ONE * size).grow(t * 0.03), INK, t * 0.13)
	_box(Rect2(center - Vector2.ONE * size / 2, Vector2.ONE * size), color, t * 0.1, t * 0.03)
	BuildingIcon.draw(self, block.building, center, size * 0.66, INK if color == Color.WHITE else Color.WHITE, color)
	_draw_level(center + Vector2(0, size * 0.56), block.level)
