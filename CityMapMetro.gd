class_name CityMapMetro
extends CityMap

## De speelmap als metrokaart op een perron: elk blok is een halte, en de haltes van een gang
## vormen samen een lijn in haar kleur.

const POSTER := "res://gritty/map/metro_paper.webp"
const VEIL := "res://gritty/map/metro_veil.webp"   # krassen en licht op het glas
const LAND := Color("f0ebdc")
const GREEN := Color("b5cf9a")
const TRACK := Color("8c8a86")
const DARK := Color("17171d")
const NAMES_FROM := 64.0   # op kleinere blokken is de naam van een halte niet te lezen

var _poster: Texture2D
var _veil: Texture2D

func _init(columns: int, rows: int, block_size: float, tiles := []) -> void:
	super(columns, rows, block_size, tiles)
	background = Color("4b504e")
	backdrop = load("res://gritty/map/metro_back.webp")
	title_color = Color.WHITE
	_poster = load(POSTER)
	_veil = load(VEIL)

func _draw() -> void:
	if sea.has_area():
		draw_texture_rect(_poster, sea, false)
	_draw_land()
	_draw_tracks()
	if sea.has_area():
		draw_texture_rect(_veil, sea, false)
	for pos in _blocks:
		_draw_highlight(pos, _blocks[pos].highlight)
	for pos in _blocks:
		_draw_station(pos, _blocks[pos])
	for pos in _blocks:
		_draw_token(pos, _blocks[pos])

func _middle(pos: Vector2i) -> Vector2:
	return (Vector2(pos) + Vector2(0.5, 0.5)) * tile_size

func _draw_land() -> void:
	var land := {}
	for pos in _blocks:
		if not _blocks[pos].bridge:
			land[pos] = true
	for line in _draw_area(land, LAND):
		draw_polyline(line, LAND, tile_size * 0.2, true)
	for pos in land:
		if _is_park(_blocks[pos]):
			_box(Rect2(Vector2(pos) * tile_size, Vector2.ONE * tile_size).grow(-tile_size * 0.06), GREEN, tile_size * 0.22)
	var areas := _areas()
	for color in areas:
		_draw_area(areas[color], Color(color, 0.22))

func _draw_tracks() -> void:
	var own := []   # de lijnen van de gangs komen boven de andere
	for pos: Vector2i in _blocks:
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not _blocks.has(pos + side):
				continue
			var color: Color = _blocks[pos].owner
			if color.a > 0 and color == _blocks[pos + side].owner:
				own.append([pos, pos + side, color])
			else:
				draw_line(_middle(pos), _middle(pos + side), TRACK, tile_size * 0.1)
	for track in own:
		_draw_track(track, LAND, 0.24)
	for track in own:
		_draw_track(track, track[2], 0.16)

func _draw_track(track: Array, color: Color, width: float) -> void:
	var from := _middle(track[0])
	var to := _middle(track[1])
	var half := Vector2.ONE * tile_size * width / 2
	draw_rect(Rect2(from - half, to - from + half * 2), color)

func _draw_highlight(pos: Vector2i, highlight: Highlight) -> void:
	var t := tile_size
	var rect := Rect2(Vector2(pos) * t, Vector2.ONE * t)
	match highlight:
		Highlight.NEIGHBOR:
			_box(rect.grow(-t * 0.04), Color(Figure.GOLD, 0.5), t * 0.2, t * 0.06, DARK)
		Highlight.SELECTED:
			_box(rect.grow(t * 0.04), Figure.GOLD, t * 0.24, t * 0.11, DARK)
		Highlight.VIEWED:
			_box(rect, Color.TRANSPARENT, t * 0.22, t * 0.06, DARK)

func _draw_station(pos: Vector2i, block: Dictionary) -> void:
	if block.building == "" and block.text == "":
		_ring(_middle(pos), 0.12, 0.05, Color.WHITE, block.owner if block.owner.a > 0 else DARK)

## Een halte, met de straal en de dikte van de rand als deel van een blok
func _ring(center: Vector2, radius: float, line: float, color: Color, edge: Color) -> void:
	draw_circle(center, tile_size * radius, edge, true, -1, true)
	draw_circle(center, tile_size * (radius - line), color, true, -1, true)

func _draw_token(pos: Vector2i, block: Dictionary) -> void:
	var t := tile_size
	var center := _middle(pos)
	var troops: bool = block.text != ""
	if block.building != "":
		var place := center - Vector2(0, t * (0.16 if troops else 0.0))
		var edge: Color = block.owner if block.owner.a > 0 else DARK
		var back: Color = block.owner.lerp(DARK, 0.6) if block.home else Color.WHITE
		_ring(place, 0.36 if block.home else 0.31, 0.06, back, edge)
		var color := Color.WHITE if block.home else RED_CROSS if block.building == Building.HOSPITAL else DARK
		BuildingIcon.draw(self, block.building, place, t * 0.36, color, back)
		_draw_level(place - Vector2(0, t * 0.33), block.level)
		if troops:
			_draw_count(center + Vector2(0, t * 0.27), block, t * 0.34, block.owner.lerp(DARK, 0.25))
		elif t >= NAMES_FROM:
			_draw_name(center + Vector2(0, t * 0.46), Building.title(block.building))
	elif troops:
		var radius := 0.4 if block.crown else 0.34
		_ring(center, radius, 0.05, block.owner.lerp(DARK, 0.18), Color.WHITE)
		var font_size := maxi(9, roundi(t * (0.4 if block.text.length() < 3 else 0.29 if block.text.length() < 4 else 0.23)))
		var baseline := center.y + (_font.get_ascent(font_size) - _font.get_descent(font_size)) / 2
		draw_string(_font, Vector2(center.x - t / 2, baseline), block.text, HORIZONTAL_ALIGNMENT_CENTER, t, font_size)
		if block.health < 1.0:
			_draw_health(center + Vector2(0, t * 0.42), block.health, t * 0.12, t * 0.64)
	if block.crown:
		_draw_crown(center - Vector2(0, t * 0.48), t * 0.17)

func _draw_name(center: Vector2, text: String) -> void:
	var font_size := roundi(tile_size * 0.17)
	var from := Vector2(center.x - tile_size, center.y)
	draw_string_outline(_font, from, text, HORIZONTAL_ALIGNMENT_CENTER, tile_size * 2, font_size, roundi(font_size * 0.4), LAND)
	draw_string(_font, from, text, HORIZONTAL_ALIGNMENT_CENTER, tile_size * 2, font_size, DARK)
