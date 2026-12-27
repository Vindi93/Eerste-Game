class_name CityMapCrime
extends CityMap

## De speelmap als oud stadsplan op het bord van een misdaadbaas: gebied is met viltstift
## gearceerd, en bij de troepen hangt een foto van iemand van de gang. De tekeningen staan in
## res://gritty/map/crime.webp.

const PICTURE := "res://gritty/map/crime.webp"
const PAPER := "res://gritty/map/crime_paper.webp"
const VEIL := "res://gritty/map/crime_veil.webp"   # vouwen en lamplicht, komt over alles heen
const CELL := 192.0
const COLUMNS := 6
const HOUSES := 8
const PARKS := 3
enum Part { BRIDGE = 11, STAMP, MARKER, PHOTO, PIN, RING }

const LINE := Color("2b211a")
const SHORE := Color("7f9a92")
const HOME_TINT := Color("f0dfb8")   # een thuisbasis is verkleurd als een oude foto
const PLAN := Color("d8c69e")

var _picture: Texture2D
var _paper: Texture2D
var _veil: Texture2D

func _init(columns: int, rows: int, block_size: float, tiles := []) -> void:
	super(columns, rows, block_size, tiles)
	background = Color("2a1912")
	backdrop = load("res://gritty/map/crime_back.webp")
	_picture = load(PICTURE)
	_paper = load(PAPER)
	_veil = load(VEIL)

func _draw() -> void:
	if sea.has_area():
		draw_texture_rect(_paper, sea, false)
	_draw_plan()
	for pos in _blocks:
		_draw_block(pos, _blocks[pos])
	for pos in _homes():
		_draw_home(pos, HOME_TINT)
	var areas := _areas()
	for color in areas:
		for pos in areas[color]:
			_part(Part.MARKER, Rect2(Vector2(pos) * tile_size, Vector2.ONE * tile_size), Color(_ink_of(color), 0.42))
		for line in _draw_area(areas[color], Color(color, 0.16)):
			var pen := _wobble(line)
			draw_polyline(pen, _ink_of(color), tile_size * 0.1, true)
			draw_polyline(_wobble(line, 3), Color(_ink_of(color), 0.8), tile_size * 0.05, true)
	if sea.has_area():
		draw_texture_rect(_veil, sea, false)
	for pos in _blocks:
		if _blocks[pos].highlight == Highlight.NEIGHBOR:
			_draw_highlight(pos, Highlight.NEIGHBOR)
	for pos in _places():
		_draw_token(pos, _blocks[pos])
	for pos in _blocks:
		if _blocks[pos].highlight != Highlight.NEIGHBOR:
			_draw_highlight(pos, _blocks[pos].highlight)

## De kleur van de gang als viltstift: donker genoeg voor op het bruine papier
func _ink_of(color: Color) -> Color:
	return color.lerp(LINE, 0.22)

func _part(number: int, target: Rect2, tint := Color.WHITE) -> void:
	var source := Rect2(Vector2(number % COLUMNS, number / COLUMNS) * CELL, Vector2.ONE * CELL)
	draw_texture_rect_region(_picture, target, source.grow(-1), tint)

func _draw_plan() -> void:
	var land := {}
	for pos in _blocks:
		if not _blocks[pos].bridge:
			land[pos] = true
	var coast := _draw_area(land, PLAN)
	for edge in [[0.36, SHORE], [0.2, LINE], [0.12, PLAN]]:
		for line in coast:
			draw_polyline(line, edge[1], tile_size * edge[0], true)
	_draw_area(land, PLAN)

func _draw_block(pos: Vector2i, block: Dictionary) -> void:
	var middle := (Vector2(pos) + Vector2(0.5, 0.5)) * tile_size
	var rect := Rect2(-Vector2.ONE * tile_size / 2, Vector2.ONE * tile_size)
	if block.bridge:
		draw_set_transform(middle, PI / 2 if _is_across(pos) else 0.0, Vector2(1, 1.24))   # tot over de oever
		_part(Part.BRIDGE, rect)
		draw_set_transform(Vector2.ZERO)
		return
	if block.part_of != NO_HOME or block.building == Building.VILLA:
		return   # zie _draw_home
	draw_set_transform(middle)
	_part(HOUSES + block.look / 7 % PARKS if _is_park(block) else block.look / 7 % HOUSES, rect)
	draw_set_transform(Vector2.ZERO)

## Een lijn met de hand getekend: elke hoek schiet een beetje uit, steeds op dezelfde manier
func _wobble(line: PackedVector2Array, start := 0) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(line.size()):
		var shift := Vector2(sin((i + start) * 2.4), cos((i + start) * 1.7)) * tile_size * 0.022
		result.append(line[i] + shift)
	return result

func _draw_highlight(pos: Vector2i, highlight: Highlight) -> void:
	var t := tile_size
	var rect := _rect_of(pos)
	match highlight:
		Highlight.NEIGHBOR:
			_box(rect.grow(-t * 0.05), Color(Color.WHITE, 0.42), t * 0.06)
			for i in range(4):   # stippellijn met een dikke stift
				var from := rect.position if i < 2 else rect.end
				var along := Vector2.RIGHT.rotated(PI / 2 * (i % 2)) * rect.size.x * (1 if i < 2 else -1)
				draw_dashed_line(from + along * 0.05, from + along * 0.95, LINE, t * 0.08, t * 0.16)
		Highlight.SELECTED:
			_part(Part.RING, rect.grow(t * 0.32), LINE)
			_part(Part.RING, rect.grow(t * 0.26), Color("c2261c"))
			_part(Part.RING, rect.grow(t * 0.22), Color("c2261c"))
		Highlight.VIEWED:
			_part(Part.RING, rect.grow(t * 0.2), LINE)

func sign_offset(troops: bool) -> Vector2:
	return Vector2(-0.2, -0.2) if troops else Vector2.ZERO

func _draw_token(pos: Vector2i, block: Dictionary) -> void:
	var t := tile_size
	var center := (Vector2(pos) + Vector2(0.5, 0.5)) * t
	var troops: bool = block.text != ""
	if block.building == Building.VILLA:
		_draw_emblem(pos)
	elif block.building != "":
		_draw_stamp(center + sign_offset(troops) * t, block, 0.62 if troops else 0.76)
	if not troops:
		return
	var by := 1.2 if block.wide else 0.72 if block.building != "" else 1.15 if block.crown else 1.0
	if block.wide:
		center = _rect_of(pos).get_center() + Vector2(0, 0.45) * t
	elif block.building != "":
		center += Vector2(0.2, 0.14) * t
	var turn: float = ((block.look % 13) - 6) * 0.018
	var place := Transform2D(turn, center)
	draw_set_transform_matrix(place)
	var size := t * by
	_part(Part.PHOTO, Rect2(-size / 2, -size / 2, size, size))
	var picture := Rect2(Vector2(-0.32, -0.41) * size, Vector2(0.64, 0.5) * size)
	Mugshot.draw(self, block.gang, _face_of(block), picture, block.owner)
	draw_rect(picture, LINE, false, maxf(1, t * 0.015))
	var font_size := maxi(8, roundi(size * (0.3 if block.text.length() < 4 else 0.23)))
	var baseline := size * 0.25 + (_font.get_ascent(font_size) - _font.get_descent(font_size)) / 2
	draw_string(_font, Vector2(-size * 0.36, baseline), block.text, HORIZONTAL_ALIGNMENT_CENTER, size * 0.72, font_size,
		block.owner.lerp(LINE, 0.45))
	if block.health < 1.0:
		_draw_health(Vector2(0, size * 0.47), block.health, size * 0.12, size * 0.7)
	_part(Part.PIN, Rect2(Vector2(-0.12, -0.56) * size, Vector2.ONE * 0.24 * size), block.owner)
	draw_set_transform(Vector2.ZERO)
	if block.crown:
		_draw_crown(self, center - Vector2(0, size * 0.62), t * 0.17)

func _draw_stamp(center: Vector2, block: Dictionary, by: float) -> void:
	var size := tile_size * by
	_part(Part.STAMP, Rect2(center - Vector2.ONE * size / 2, Vector2.ONE * size))
	var paper := Color("efe2c0")
	var color: Color = Color("b3261c") if block.building == Building.HOSPITAL else LINE
	BuildingIcon.draw(self, block.building, center, size * 0.52, color, paper)
	_draw_level(center + Vector2(0, size * 0.46), block.level)
