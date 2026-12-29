class_name BattleGround
extends Node2D

## Tekent de arena: een vloer en bovenaan een muur waar de titel op staat. Hoe die eruitzien
## hangt af van het gebouw waar gevochten wordt. In een gebouw is er onderaan een muur met de
## ingang. Alles hier is plat, de meubels die in de weg staan komen uit Room en Furniture.
## Een nieuwe plek toevoegen: zet de kleuren in STYLES en teken de inrichting in _draw().

const STREET := Color("8f89ab")
# muur, stippen op de muur, plint, vloer
const STYLES := {
	"": [Color("4a3f63"), Color("5b4e78"), Color("c9c4dd"), STREET],
	Outside.PARK: [Color("3f6b52"), Color("4a7a5e"), Color("8d88a0"), Color("7fae66")],
	Building.PLOT: [Color("a8794a"), Color("b58655"), Color("6e5236"), Color("b08c62")],
	Building.VILLA: [Color("6b2f3f"), Color("7c3b4c"), Color("e6cf9a"), Color("cfc3b4")],
	HomeArena.MAFIA: [Color("7a4a34"), Color("8a5840"), Color("d8c4a0"), Color("a8927e")],
	HomeArena.YAKUZA: [Color("6b1f22"), Color("7c2a2d"), Color("4a3024"), Color("b3ab72")],
	HomeArena.BIKERS: [Color("343c48"), Color("404a58"), Color("e0a526"), Color("8a8e98")],
	HomeArena.SKINHEADS: [Color("3a3540"), Color("49434f"), Color("6cb644"), Color("6e6a78")],
	HomeArena.MIAMI: [Color("7a2f6e"), Color("8c3d80"), Color("36b8b0"), Color("e8b8be")],
	HomeArena.IRISH: [Color("5a5654"), Color("686462"), Color("8a5a34"), Color("8f8074")],
	HomeArena.HOOLIGANS: [Color("2f3542"), Color("3d4555"), Color("ee9a2b"), Color("6fa858")],
	HomeArena.CARTELS: [Color("c98a4a"), Color("d69a58"), Color("f0dcc0"), Color("d08a5c")],
	Building.GYM: [Color("3f4a5c"), Color("4c596e"), Color("f0b53a"), Color("878d99")],
	Building.HOSPITAL: [Color("4f8f8b"), Color("5f9f9b"), Color("e8f4f2"), Color("bcd3d1")],
	Building.YOUTH_CENTER: [Color("35558c"), Color("42649e"), Color("e9e2d0"), Color("cf9f68")],
	Building.CAFE: [Color("5c3d2e"), Color("6d4a38"), Color("d8b88c"), Color("b58f6b")],
	Building.SHOP: [Color("3f7a5a"), Color("4c8b69"), Color("f0ead8"), Color("cfc7ae")],
	Building.FIGHT_CLUB: [Color("33262e"), Color("463440"), Color("c2473f"), Color("4a4354")],
	Building.NIGHTCLUB: [Color("2a1a45"), Color("3b2560"), Color("c23b9a"), Color("6a5a94")],
	Building.HARBOR: [Color("3d6478"), Color("4a7389"), Color("e0a526"), Color("a3a6a4")],
	Building.CASINO: [Color("5a1f33"), Color("6b2a40"), Color("e6bf5a"), Color("8f3240")],
}
const SIDEWALK := Color("b9b4c9")
const SIDEWALK_LINE := Color("a5a0b8")
const FRONTS: Array[Color] = [Color("4a3f63"), Color("5a4054"), Color("3f4866"), Color("54465e")]
const CURB_HEIGHT := 22.0
const FRONT_WALL := 34.0   # hoogte van de muur onderaan, met de ingang erin

# De tekeningen voor Style.GRITTY: een muur en een vloer per plek
const PICTURES := "res://gritty/arena/%s_%s.webp"
const PICTURE_SCALE := 1 / 1.5
const MARK_ROOM := 460.0   # is de vloer lager dan dit, dan krimpt het mozaïek in het midden mee
const PATH_EDGE := 0.12   # zo ver steekt de rand van het pad in het park uit, als deel van het pad

var _size: Vector2
var _wall_height: float
var _front: float   # waar de vloer aan de voorkant ophoudt
var road: Rect2   # alleen buiten, zie Outside
var _place: String
var _floor_top: float
var _pen := Pen.new()
var _pictures := {}   # alleen in de stijl Style.GRITTY
var lamps: Array[Vector2] = []   # voeten van de lantaarnpalen, die geven dan licht

func _init(size: Vector2, wall_height: float, front: float, place := "") -> void:
	_size = size
	_wall_height = wall_height
	_front = front
	_place = place
	_floor_top = wall_height + CURB_HEIGHT + 2
	if Style.is_gritty() and not CafeArena.is_cafe(place):
		for part in ["wall", "floor"]:
			_pictures[part] = load(PICTURES % ["street" if place == "" else place, part])
		_pictures.sidewalk = load("res://gritty/arena/sidewalk.webp")
		if place == Outside.PARK:
			_pictures.path = load("res://gritty/arena/park_path.webp")
		if place == HomeArena.MAFIA:
			_pictures.mark = load("res://gritty/arena/villa_mafia_mark.webp")

func _draw() -> void:
	_pen.clear()
	if CafeArena.is_cafe(_place):
		if not _pictures.has("floor"):   # pas als het gevecht in beeld is
			_pictures.floor = CafeArena.picture(_place, "floor")
		draw_texture_rect(_pictures.floor, Rect2(Vector2.ZERO, _size), false)
		return
	if not _pictures.is_empty():
		_draw_gritty()
		return
	var style: Array = STYLES[_place]
	_pen.draw_rect(Rect2(Vector2.ZERO, _size), style[3])
	match _place:
		Building.VILLA: _draw_villa_floor()
		HomeArena.MAFIA: _draw_courtyard()
		HomeArena.YAKUZA: _draw_tatami()
		HomeArena.BIKERS: _draw_garage_floor()
		HomeArena.SKINHEADS: _draw_ska_floor()
		HomeArena.MIAMI: _checker(80, Color("e09aa6"))
		HomeArena.IRISH: _draw_bricks(Vector2(84, 52), Color("7c6e63"))
		HomeArena.HOOLIGANS: _draw_grass_stripes()
		HomeArena.CARTELS: _draw_patio_tiles()
		Building.GYM: _draw_gym_floor()
		Building.HOSPITAL: _checker(80, Color("c9dedc"))
		Building.YOUTH_CENTER: _draw_court()
		Building.CAFE: _planks(46, Color("9c7756"))
		Building.SHOP: _checker(120, Color("dad3bc"))
		Building.NIGHTCLUB: _draw_dance_floor()
		Building.FIGHT_CLUB: _checker(96, Color("443d4e"))
		Building.HARBOR: _draw_quay()
		Building.CASINO: _draw_casino_carpet()
		Outside.PARK: _draw_lawn()
		Building.PLOT: _draw_dirt()
		_: _draw_street()

	_pen.draw_rect(Rect2(0, 0, _size.x, _wall_height), style[0])
	# Stippen zoals in gedrukte strips, naar onderen steeds kleiner
	var row := 0
	for y in range(8, int(_wall_height), 16):
		for x in range(8 * (row % 2), int(_size.x) + 8, 16):
			_pen.draw_circle(Vector2(x, y), 6.0 * (1.0 - y / _wall_height), style[1])
		row += 1
	match _place:
		Outside.STREET: _draw_house_fronts()
		Outside.PARK: _draw_park_fence()
		Building.PLOT: _draw_hoarding()
	_pen.draw_rect(Rect2(0, _wall_height, _size.x, CURB_HEIGHT), style[2])
	_pen.draw_rect(Rect2(0, _wall_height - 4, _size.x, 5), Figure.INK)
	_pen.draw_rect(Rect2(0, _wall_height + 20, _size.x, 4), Figure.INK)

	if _has_entrance():
		_draw_entrance(style)

	# De inrichting staat links en rechts tegen de muur, zodat de titel leesbaar blijft
	for side in [-1.0, 1.0]:
		var x: float = _size.x / 2 + side * (_size.x / 2 - 62)
		_pen.draw_set_transform(Vector2(x, _wall_height + CURB_HEIGHT), 0, Vector2(side, 1))
		match _place:
			Building.VILLA: _draw_column()
			HomeArena.MAFIA: _draw_shutters()
			HomeArena.YAKUZA: _draw_red_lantern()
			HomeArena.BIKERS: _draw_tool_board()
			HomeArena.SKINHEADS: _draw_ska_poster()
			HomeArena.MIAMI: _draw_hotel()
			HomeArena.IRISH: _draw_copper_pipes()
			HomeArena.HOOLIGANS: _draw_fans()
			HomeArena.CARTELS: _draw_bunting()
			Building.GYM: _draw_weight_rack()
			Building.HOSPITAL: _draw_bed()
			Building.YOUTH_CENTER: _draw_hoop()
			Building.CAFE: _draw_bottles()
			Building.SHOP: _draw_shelf()
			Building.NIGHTCLUB: _draw_speaker()
			Building.FIGHT_CLUB:
				if side < 0:   # rechts staat het geld
					_draw_poster()
			Building.HARBOR: _draw_ship()
			Building.CASINO: _draw_neon_sign()
	_pen.draw_set_transform(Vector2.ZERO)
	_pen.flush(self)

## Of er aan de voorkant een muur met een deur is
func _has_entrance() -> bool:
	return _place not in Outside.PLACES and _place != Building.FIGHT_CLUB

# ---------- Ruwe stijl ----------

func _draw_gritty() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), Color("17181d"))
	_repeat(_pictures.floor, _floor_top, _size.y)
	match _place:
		Outside.STREET: _draw_gritty_street()
		Outside.PARK:   # de randen van het pad steken een stukje over het gras
			var edge := road.size.y * PATH_EDGE
			_repeat(_pictures.path, road.position.y - edge, road.end.y + edge, true, true)
		HomeArena.MAFIA:
			var size: Vector2 = _pictures.mark.get_size() * PICTURE_SCALE * minf(1, floor_rect().size.y / MARK_ROOM)
			draw_texture_rect(_pictures.mark, Rect2(floor_rect().get_center() - size / 2, size), false)
		HomeArena.HOOLIGANS:
			_draw_pitch(Color("dfe6d8", 0.75))
			_pen.flush(self)
	if _place != Outside.STREET:
		_light_lamps()
	_repeat(_pictures.wall, 0, _floor_top, _place not in [Outside.STREET, Building.PLOT] and not HomeArena.is_home(_place))   # daar staat tekst op
	if _has_entrance():
		_draw_gritty_entrance()

## Zet een tekening zo vaak naast elkaar tot het scherm vol is, met mirror om en om in spiegelbeeld. De
## middelste staat in het midden. Is de hoogte groter dan de tekening, dan rekt die uit. Is de hoogte
## kleiner, dan valt de onderkant weg, of met whole krimpt de tekening.
func _repeat(picture: Texture2D, top: float, bottom: float, mirror := true, whole := false) -> void:
	var size := picture.get_size() * PICTURE_SCALE
	var height := size.y if whole else minf(bottom - top, size.y)
	var source := Rect2(0, 0, picture.get_width(), height / PICTURE_SCALE)
	var beside := ceili((_size.x - size.x) / 2 / size.x)
	for i in range(-beside, beside + 1):
		var part := Rect2(_size.x / 2 + (i - 0.5) * size.x, top, size.x, bottom - top)
		if mirror and i % 2 != 0:
			part.size.x = -size.x   # spiegelt de tekening op dezelfde plek
		draw_texture_rect_region(picture, part, source)

func _draw_gritty_street() -> void:
	for sidewalk in [[_floor_top, road.position.y], [road.end.y, _size.y]]:
		_repeat(_pictures.sidewalk, sidewalk[0], sidewalk[1])
	for y: float in [road.position.y, road.end.y]:   # stoepranden
		draw_rect(Rect2(0, y - 6, _size.x, 12), Figure.INK)
		draw_rect(Rect2(0, y - 4, _size.x, 8), Color("6b6e78"))
		draw_rect(Rect2(0, y - 4, _size.x, 2), Color("9a9da8"))
	for x in range(20, int(_size.x), 120):   # middenlijn
		draw_rect(Rect2(x, road.get_center().y - 5, 64, 10), Color("8d897a", 0.8))
	_light_lamps()

func _light_lamps() -> void:
	for lamp in lamps:
		_glow(lamp, Vector2(150, 74), Color("ffb45c", 0.34))

func _draw_gritty_entrance() -> void:
	var half := Room.door_width_for(_size.x) / 2
	var middle := _size.x / 2
	_repeat(_pictures.sidewalk, _front, _size.y)
	_glow(Vector2(middle, _front + 20), Vector2(half * 1.3, 90), Color("ffd9a0", 0.3))
	draw_rect(Rect2(middle - half * 0.7, _front - 30, half * 1.4, 30), Figure.INK)   # deurmat
	draw_rect(Rect2(middle - half * 0.7, _front - 30, half * 1.4, 30).grow(-2), Color("3a302c"))
	draw_rect(Rect2(middle - half * 0.7, _front - 30, half * 1.4, 30).grow(-6), Color("5a4a40"), false, 1.5)
	var colors: Array = STYLES[_place]
	var wall: Color = colors[0].darkened(0.45)
	for side in [-1.0, 1.0]:
		var part := Rect2(0.0 if side < 0 else middle + half, _front, middle - half, FRONT_WALL)
		draw_rect(part.grow_individual(0, 2, 0, 2), Figure.INK)
		draw_rect(part, wall)
		draw_rect(Rect2(part.position, Vector2(part.size.x, 9)), colors[2].darkened(0.35))
		for x in range(int(part.position.x), int(part.end.x), 24):
			draw_line(Vector2(x, _front + 11), Vector2(x, _front + FRONT_WALL), Color(Figure.INK, 0.4), 1.5)
		var post := Rect2(middle + side * half - 8, _front - 26, 16, FRONT_WALL + 28)
		draw_rect(post, Figure.INK)
		draw_rect(post.grow(-2), colors[2].darkened(0.45))

## Een zachte lichtvlek op de vloer
func _glow(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array([center])
	var colors := PackedColorArray([color])
	var triangles := PackedInt32Array()
	for ring in range(1, 5):   # het licht valt niet recht af, daarom een paar ringen
		for i in range(24):
			points.append(center + Vector2.from_angle(TAU * i / 24) * radius * ring / 4.0)
			colors.append(Color(color, color.a * pow(1 - ring / 4.0, 1.6)))
			var here := 1 + (ring - 1) * 24 + i
			var next := 1 + (ring - 1) * 24 + (i + 1) % 24
			if ring == 1:
				triangles.append_array([0, here, next])
			else:
				triangles.append_array([here - 24, here, next, here - 24, next, next - 24])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangles, points, colors)

# ---------- Klassieke stijl ----------

## De muur aan de voorkant met een open deur in het midden, en de stoep ervoor
func _draw_entrance(style: Array) -> void:
	var top := _front
	var half := Room.door_width_for(_size.x) / 2
	var middle := _size.x / 2
	_pen.draw_rect(Rect2(0, top, _size.x, _size.y - top), STREET)
	for x in range(40, int(_size.x), 80):   # stoeptegels
		_pen.draw_line(Vector2(x, top), Vector2(x, _size.y), Color("7f799b"), 2)
	_pen.draw_line(Vector2(0, top + 80), Vector2(_size.x, top + 80), Color("7f799b"), 2)
	_box(Rect2(middle - half * 0.7, top - 30, half * 1.4, 30), Color("6e5a4a"))   # deurmat
	_pen.draw_rect(Rect2(middle - half * 0.7, top - 30, half * 1.4, 30).grow(-5), Color("8a7360"), false, 2)
	for side in [-1.0, 1.0]:
		var from: float = 0.0 if side < 0 else middle + half
		_pen.draw_rect(Rect2(from, top, middle - half, FRONT_WALL), style[0])
		_pen.draw_rect(Rect2(from, top, middle - half, 12), style[2])
		_pen.draw_rect(Rect2(from, top - 3, middle - half, 3), Figure.INK)
		_pen.draw_rect(Rect2(from, top + 12, middle - half, 3), Figure.INK)
		_box(Rect2(middle + side * half - 6, top - 14, 12, FRONT_WALL + 14), style[2])   # deurpost

# ---------- Vloeren ----------

## Het deel waar je kunt lopen
func floor_rect(margin := 0.0) -> Rect2:
	if CafeArena.is_cafe(_place):
		return CafeArena.FLOOR.grow(-margin)
	return Rect2(margin, _floor_top + margin, _size.x - margin * 2, _front - _floor_top - margin * 2)

func _checker(tile: float, color: Color) -> void:
	for y in range(ceili((_size.y - _floor_top) / tile)):
		for x in range(y % 2, ceili(_size.x / tile), 2):
			_pen.draw_rect(Rect2(x * tile, _floor_top + y * tile, tile, tile), color)

func _planks(height: float, line: Color) -> void:
	for y in range(ceili((_size.y - _floor_top) / height)):
		var top := _floor_top + y * height
		_pen.draw_line(Vector2(0, top), Vector2(_size.x, top), line, 2)
		var x := fmod(y * 173.0, 300)
		while x < _size.x:
			_pen.draw_line(Vector2(x, top), Vector2(x, top + height), line, 2)
			x += 300

## Een weg met aan weerskanten een voetpad
func _draw_street() -> void:
	_pen.draw_rect(Rect2(0, _floor_top, _size.x, _size.y - _floor_top), SIDEWALK)
	for y in range(ceili((_size.y - _floor_top) / 56)):
		var top := _floor_top + y * 56
		_pen.draw_line(Vector2(0, top), Vector2(_size.x, top), SIDEWALK_LINE, 2)
		for x in range(40 * (y % 2), int(_size.x), 80):
			_pen.draw_line(Vector2(x, top), Vector2(x, top + 56), SIDEWALK_LINE, 2)
	_pen.draw_rect(Rect2(0, road.position.y, _size.x, road.size.y), STREET)
	# Plassen, steeds op dezelfde plek
	for i in range(8):
		var place := Vector2(fmod(i * 211.0 + 60, _size.x), road.position.y + 40 + fmod(i * 167.0, road.size.y - 80))
		_pen.draw_set_transform(place, 0, Vector2(1, 0.2))
		_pen.draw_circle(Vector2.ZERO, 34, Color("7f799b"))
	_pen.draw_set_transform(Vector2.ZERO)
	for x in range(20, int(_size.x), 110):
		_pen.draw_rect(Rect2(x, road.get_center().y - 5, 62, 10), Color("d8d3e8"))
	# Stoepranden: aan de overkant zie je de voorkant, aan deze kant alleen de bovenkant
	_pen.draw_rect(Rect2(0, road.position.y - 8, _size.x, 14), Color("e2def0"))
	_pen.draw_rect(Rect2(0, road.position.y + 6, _size.x, 8), Color("6d6788"))
	_pen.draw_rect(Rect2(0, road.end.y - 2, _size.x, 12), Color("e2def0"))
	for y in [road.position.y - 10, road.position.y + 14, road.end.y - 4, road.end.y + 10]:
		_pen.draw_rect(Rect2(0, y, _size.x, 2.5), Figure.INK)
	# Een putdeksel
	var lid := Vector2(_size.x * 0.68, road.position.y + road.size.y * 0.3)
	_pen.draw_set_transform(lid, 0, Vector2(1, 0.45))
	_pen.draw_circle(Vector2.ZERO, 26, Figure.INK)
	_pen.draw_circle(Vector2.ZERO, 22, Color("6d6788"))
	_pen.draw_set_transform(Vector2.ZERO)
	for x in [-10, 0, 10]:
		_pen.draw_line(lid + Vector2(x, -5), lid + Vector2(x, 5), Figure.INK, 3)

## Gras met een pad erdoor
func _draw_lawn() -> void:
	var grass: Color = STYLES[_place][3]
	for i in range(int(_size.x * _size.y / 5000)):   # pollen, steeds op dezelfde plek
		var place := Vector2(fmod(i * 137.5, _size.x), _floor_top + fmod(i * 89.3 + i * i * 0.7, _size.y - _floor_top))
		for x in [-4, 0, 4]:
			_pen.draw_line(place, place + Vector2(x, -9), grass.darkened(0.18), 2)
	_pen.draw_rect(road.grow_individual(0, 5, 0, 5), Color("8f7c5c"))
	_pen.draw_rect(road, Color("d3bd92"))
	for i in range(int(_size.x / 16)):
		_pen.draw_circle(Vector2(fmod(i * 97.0, _size.x), road.position.y + 6 + fmod(i * 61.0, road.size.y - 12)), 2 + i % 2, Color("b39c72"))

## Omgewoelde grond met bandensporen
func _draw_dirt() -> void:
	var dirt: Color = STYLES[_place][3]
	for i in range(int(_size.x * _size.y / 9000)):
		var place := Vector2(fmod(i * 137.5, _size.x), _floor_top + fmod(i * 89.3 + i * i * 0.7, _size.y - _floor_top))
		_pen.draw_set_transform(place, 0, Vector2(1, 0.4))
		_pen.draw_circle(Vector2.ZERO, 6 + i % 5 * 7, dirt.darkened(0.06) if i % 3 else dirt.lightened(0.08))
	_pen.draw_set_transform(Vector2.ZERO)
	for part in [0.3, 0.72]:
		var y: float = lerpf(_floor_top, _size.y, part)
		for wheel in [0, 34]:
			for x in range(0, int(_size.x), 16):
				var shift := sin(x * 0.006 + part * 9) * 26
				_pen.draw_line(Vector2(x, y + wheel + shift), Vector2(x + 9, y + wheel + shift + 5), dirt.darkened(0.25), 4)

## Een hek met de bomen van het park erachter
func _draw_park_fence() -> void:
	for x in range(20, int(_size.x) + 40, 62):
		_ball(Vector2(x, _wall_height - 34 - x % 3 * 9), 34, Color("35604a") if x % 4 else Color("3f7056"))
	for y in [_wall_height - 52, _wall_height - 12]:
		_pen.draw_rect(Rect2(0, y, _size.x, 4), Figure.INK)
	for x in range(8, int(_size.x), 18):
		_pen.draw_rect(Rect2(x, _wall_height - 60, 3.5, 60), Figure.INK)

## Een schutting van planken met een bord erop
func _draw_hoarding() -> void:
	for x in range(0, int(_size.x), 30):
		_pen.draw_rect(Rect2(x, 0, 2.5, _wall_height), Figure.INK)
	for y in [18.0, _wall_height - 22]:
		_pen.draw_line(Vector2(0, y), Vector2(_size.x, y), Color("7d5836"), 5)
	for side: int in [-1, 1]:
		var board := Rect2(_size.x / 2 + side * (_size.x / 2 - 80) - 46, _wall_height - 62, 92, 44)
		_box(board, Color("e9b93a"))
		for i in range(5):   # zwarte strepen, zoals op afzetlint
			_pen.draw_colored_polygon([board.position + Vector2(i * 19 + 8, 0), board.position + Vector2(i * 19 + 16, 0), board.position + Vector2(i * 19 + 8, 44), board.position + Vector2(i * 19, 44)], Figure.INK)

## Gevels in rustige kleuren, want de titel staat ervoor
func _draw_house_fronts() -> void:
	var count := maxi(3, roundi(_size.x / 180))
	var width := _size.x / count
	for i in range(count):
		var x := i * width
		_pen.draw_rect(Rect2(x, 0, width, _wall_height), FRONTS[i % FRONTS.size()])
		_pen.draw_rect(Rect2(x - 1.5, 0, 3, _wall_height), Figure.INK)
		var door: float = x + (26.0 if i % 2 == 0 else width - 62)
		_pen.draw_rect(Rect2(door, _wall_height - 62, 36, 62), Figure.INK)
		_pen.draw_rect(Rect2(door + 3, _wall_height - 59, 30, 59), FRONTS[(i + 2) % FRONTS.size()].darkened(0.3))
		_pen.draw_circle(Vector2(door + 27, _wall_height - 28), 2.5, Figure.GOLD)
		var window := Rect2(x + (78.0 if i % 2 == 0 else 18.0), _wall_height - 60, width - 96, 38)
		_pen.draw_rect(window.grow(3), Figure.INK)
		_pen.draw_rect(window, Color("94764f") if i % 3 == 1 else Color("2c2540"))
		_pen.draw_rect(Rect2(window.get_center().x - 1.5, window.position.y, 3, window.size.y), Figure.INK)

func _draw_villa_floor() -> void:
	_checker(90, Color("ddd2c4"))
	var carpet := floor_rect(80)
	_pen.draw_rect(carpet, Color("a34a52"))
	_pen.draw_rect(carpet.grow(-12), Color("d9b45f"), false, 5)
	_pen.draw_rect(carpet.grow(-26), Color("b05a61"))

## Straatstenen met een zwarte roos van mozaïek
func _draw_courtyard() -> void:
	_draw_bricks(Vector2(96, 60), Color("94806d"))
	var middle := floor_rect().get_center()
	var radius := 190.0 * minf(1, floor_rect().size.y / MARK_ROOM)
	for ring in [[1.0, Figure.INK], [0.98, Color("d8c4a0")], [0.9, Color("5a3a86")], [0.8, Color("e6d6b4")]]:
		_pen.draw_set_transform(middle, 0, Vector2(1, 0.76))
		_pen.draw_circle(Vector2.ZERO, radius * ring[0], ring[1])
	for layer in range(4):
		for i in range(8 - layer):
			var petal := Vector2.from_angle(i * TAU / (8 - layer) + layer * 0.5) * radius * (0.45 - layer * 0.13)
			_pen.draw_circle(petal, radius * (0.2 - layer * 0.03), Figure.INK)
			_pen.draw_circle(petal, radius * (0.2 - layer * 0.03) - 2.5, [Color("2b2036"), Color("3a284e"), Color("4a3268"), Color("6a489a")][layer])
	_pen.draw_set_transform(Vector2.ZERO)

## Tegels of stenen in verband
func _draw_bricks(size: Vector2, line: Color) -> void:
	for y in range(ceili((_size.y - _floor_top) / size.y)):
		var top := _floor_top + y * size.y
		_pen.draw_line(Vector2(0, top), Vector2(_size.x, top), line, 2.5)
		for x in range(int(size.x / 2) * (y % 2), int(_size.x), int(size.x)):
			_pen.draw_line(Vector2(x, top), Vector2(x, top + size.y), line, 2.5)

## Matten van stro met een rode rand
func _draw_tatami() -> void:
	var mat := Vector2(180, 90)
	for y in range(ceili((_size.y - _floor_top) / mat.y)):
		for x in range(ceili(_size.x / mat.x)):
			var part := Rect2(Vector2(x * mat.x, _floor_top + y * mat.y), mat)
			if (x + y) % 2:
				_pen.draw_rect(part, Color("a59d66"))
			_pen.draw_rect(part, Color("8f3a38"), false, 5)

## Beton met olievlekken en vakken voor de bruggen
func _draw_garage_floor() -> void:
	_draw_bricks(Vector2(190, 180), Color("757984"))
	for i in range(6):
		_pen.draw_set_transform(Vector2(fmod(i * 257.0 + 130, _size.x), _floor_top + fmod(i * 311.0 + 170, _front - _floor_top)), 0, Vector2(1, 0.3))
		_pen.draw_circle(Vector2.ZERO, 50 + i % 3 * 16, Color("565b68"))
		_pen.draw_circle(Vector2(-12, -10), 18, Color("7f93a0"))
	_pen.draw_set_transform(Vector2.ZERO)
	for part: Vector2 in [Vector2(0.06, 0.2), Vector2(0.64, 0.5)]:
		_pen.draw_rect(Rect2(_size.x * part.x, lerpf(_floor_top, _front, part.y), _size.x * 0.3, 140), Color("e0a526"), false, 5)

## Een dansvloer in zwart en wit
func _draw_ska_floor() -> void:
	_checker(72, Color("646070"))
	var tile := 60.0
	var tiles := Vector2i(int(_size.x * 0.66 / tile), int((_front - _floor_top) * 0.7 / tile))
	var corner := floor_rect().get_center() - Vector2(tiles) * tile / 2
	_pen.draw_rect(Rect2(corner, Vector2(tiles) * tile).grow(4), Figure.INK)
	for y in range(tiles.y):
		for x in range(tiles.x):
			_pen.draw_rect(Rect2(corner + Vector2(x, y) * tile, Vector2.ONE * tile), Color("d8d4c8") if (x + y) % 2 else Color("45404c"))

func _draw_grass_stripes() -> void:
	for y in range(0, ceili((_size.y - _floor_top) / 84), 2):
		_pen.draw_rect(Rect2(0, _floor_top + y * 84, _size.x, 84), Color("64994e"))
	for spot: Vector2 in [Vector2(0.52, 0.5), Vector2(0.5, 0.17), Vector2(0.2, 0.74), Vector2(0.78, 0.8)]:   # modder
		_pen.draw_set_transform(floor_rect().position + floor_rect().size * spot, 0, Vector2(1, 0.4))
		for part: Vector2 in [Vector2(-34, 0), Vector2(30, -14), Vector2(8, 22)]:
			_pen.draw_circle(part, 48, Color("8a6a48"))
	_pen.draw_set_transform(Vector2.ZERO)
	_draw_pitch(Color(1, 1, 1, 0.8))

## De lijnen van een voetbalveld, met het strafschopgebied voor het doel achterin
func _draw_pitch(color: Color) -> void:
	var pitch := floor_rect(30)
	var middle := pitch.get_center()
	_pen.draw_rect(pitch, color, false, 5)
	_pen.draw_line(Vector2(pitch.position.x, middle.y), Vector2(pitch.end.x, middle.y), color, 5)
	var round_size := minf(100, pitch.size.y * 0.2)
	_pen.draw_set_transform(middle, 0, Vector2(1, 0.8))
	_pen.draw_arc(Vector2.ZERO, round_size, 0, TAU, 40, color, 5)
	_pen.draw_circle(Vector2.ZERO, 7, color)
	_pen.draw_set_transform(Vector2.ZERO)
	for part: Vector2 in [Vector2(0.78, 0.24), Vector2(0.64, 0.12)]:
		var box := Vector2(minf(pitch.size.x, 760) * part.x, pitch.size.y * part.y)
		_pen.draw_rect(Rect2(middle.x - box.x / 2, pitch.position.y, box.x, box.y), color, false, 5)

func _draw_patio_tiles() -> void:
	_checker(64, Color("c47c50"))
	for y in range(ceili((_size.y - _floor_top) / 192)):
		for x in range(ceili(_size.x / 192)):
			var place := Vector2(x * 192 + 64, _floor_top + y * 192 + 64)
			for size in [[18, Color("3a7a90")], [8, Color("f2c23a")]]:
				_pen.draw_colored_polygon([place - Vector2(0, size[0]), place + Vector2(size[0], 0), place + Vector2(0, size[0]), place - Vector2(size[0], 0)], size[1])

func _draw_gym_floor() -> void:
	# Trainingsmatten
	var rows := maxi(1, int((_front - _floor_top) / 270))
	var height := (_front - _floor_top) / rows
	for y in range(rows):
		for x in range(2):
			var mat := Rect2(_size.x / 2 * x, _floor_top + height * y, _size.x / 2, height).grow(-26)
			_pen.draw_rect(mat, Color("5d7fa6") if (x + y) % 2 == 0 else Color("a66a63"))
			_pen.draw_rect(mat.grow(-10), Color(1, 1, 1, 0.25), false, 3)

func _draw_court() -> void:
	_planks(40, Color("bd8d57"))
	var line := Color(1, 1, 1, 0.75)
	var court := floor_rect(28)
	var middle := court.get_center()
	_pen.draw_rect(court, line, false, 5)
	_pen.draw_line(Vector2(middle.x, court.position.y), Vector2(middle.x, court.end.y), line, 5)
	_pen.draw_arc(middle, 90, 0, TAU, 40, line, 5)
	for side in [-1.0, 1.0]:
		var edge: float = middle.x + side * court.size.x / 2
		_pen.draw_arc(Vector2(edge, middle.y), 190, PI / 2 if side > 0 else -PI / 2, PI * 1.5 if side > 0 else PI / 2, 40, line, 5)

func _draw_dance_floor() -> void:
	var colors := [Color("8a5fb0"), Color("5f78b8"), Color("a85c9a"), Color("5a94a8")]
	var columns := maxi(1, roundi(_size.x / 120))
	var tile := _size.x / columns
	for y in range(ceili((_size.y - _floor_top) / tile)):
		for x in range(columns):
			_pen.draw_rect(Rect2(x * tile, _floor_top + y * tile, tile, tile).grow(-4), colors[(x * 3 + y * 5 + x * y) % 4])

## Beton met gele vakken voor de containers
func _draw_quay() -> void:
	for y in range(ceili((_size.y - _floor_top) / 150)):
		_pen.draw_line(Vector2(0, _floor_top + y * 150), Vector2(_size.x, _floor_top + y * 150), Color("90938f"), 3)
	for x in range(150, int(_size.x), 150):
		_pen.draw_line(Vector2(x, _floor_top), Vector2(x, _size.y), Color("90938f"), 3)
	var line := Color("d9b84a")
	var lane := floor_rect(34)
	_pen.draw_rect(lane, line, false, 6)
	for y in range(1, 3):
		var height := lane.position.y + lane.size.y * y / 3
		for x in range(int(lane.position.x), int(lane.end.x) - 30, 60):
			_pen.draw_rect(Rect2(x, height, 34, 6), line)

func _draw_casino_carpet() -> void:
	var step := 72.0
	for y in range(ceili((_size.y - _floor_top) / step)):
		for x in range(ceili(_size.x / step) + 1):
			var place := Vector2((x + 0.5 * (y % 2)) * step, _floor_top + (y + 0.5) * step)
			_pen.draw_colored_polygon([place - Vector2(0, 26), place + Vector2(22, 0), place + Vector2(0, 26), place - Vector2(22, 0)], Color("a13c49"))
			_pen.draw_circle(place, 5, Color("c98f4a"))
	_pen.draw_rect(floor_rect(16), Color("d9a94f"), false, 5)

# ---------- Inrichting ----------

# Elk stuk staat met zijn onderkant op y = 0 en is rechts in spiegelbeeld te zien

func _box(rect: Rect2, color: Color) -> void:
	_pen.draw_rect(rect.grow(2), Figure.INK)
	_pen.draw_rect(rect, color)

func _ball(center: Vector2, radius: float, color: Color) -> void:
	_pen.draw_circle(center, radius + 2, Figure.INK)
	_pen.draw_circle(center, radius, color)

func _draw_column() -> void:
	_box(Rect2(-16, -112, 32, 112), Color("efe6d6"))
	for x in [-7, 0, 7]:
		_pen.draw_line(Vector2(x, -100), Vector2(x, -12), Color("cdbfa8"), 2)
	_box(Rect2(-24, -10, 48, 10), Color("efe6d6"))
	_box(Rect2(-24, -112, 48, 10), Color("efe6d6"))

## Een verlicht raam met paarse luiken
func _draw_shutters() -> void:
	_box(Rect2(-22, -96, 44, 78), Color("ffd07a"))
	_pen.draw_rect(Rect2(-1.5, -96, 3, 78), Figure.INK)
	for x in [-46, 26]:
		_box(Rect2(x, -96, 20, 78), Color("6a489a"))
		for y in range(6):
			_pen.draw_line(Vector2(x + 3, -88 + y * 13), Vector2(x + 17, -88 + y * 13), Color("4a3268"), 2.5)

func _draw_red_lantern() -> void:
	_pen.draw_line(Vector2(0, -130), Vector2(0, -90), Figure.INK, 3)
	_ball(Vector2(0, -62), 27, Color("e0503c"))
	for y in [-76, -62, -48]:
		_pen.draw_line(Vector2(-23, y), Vector2(23, y), Color("a8322a"), 2)
	for y in [-94, -38]:
		_box(Rect2(-12, y, 24, 6), Color("3a2a24"))

func _draw_tool_board() -> void:
	_box(Rect2(-50, -100, 100, 66), Color("8a5a3a"))
	for i in range(6):
		_box(Rect2(-41 + i * 16, -88, 4, 24 + i % 3 * 7), Prop.METAL)
		_ball(Vector2(-39 + i * 16, -88), 5, Prop.METAL)

func _draw_ska_poster() -> void:
	_box(Rect2(-36, -104, 72, 84), Color("6cb644"))
	_ball(Vector2(0, -76), 16, Color.WHITE)
	_pen.draw_circle(Vector2(0, -76), 5, Figure.INK)
	for y in range(2):
		for x in range(6):
			_pen.draw_rect(Rect2(-36 + x * 12, -46 + y * 12, 12, 12), Figure.INK if (x + y) % 2 else Color.WHITE)

func _draw_hotel() -> void:
	_box(Rect2(-60, -116, 120, 116), Color("f0a0b8"))
	for y in range(3):
		_pen.draw_rect(Rect2(-60, -112 + y * 36, 120, 6), Color.WHITE)
		for x in range(4):
			_box(Rect2(-52 + x * 28, -100 + y * 36, 20, 20), Color("ffd890") if (x + y * 2) % 3 else Color("3a5a78"))

func _draw_copper_pipes() -> void:
	for x in [-30, 0, 30]:
		_box(Rect2(x - 6, -130, 12, 130), Color("cf7a42"))
		_box(Rect2(x - 9, -70 + x / 2, 18, 8), Color("a85c2e"))
	_ball(Vector2(0, -66), 15, Color.WHITE)
	_pen.draw_line(Vector2(0, -66), Vector2(8, -74), Color("d8453e"), 3)

func _draw_fans() -> void:
	for y in range(3):
		for x in range(5):
			var place := Vector2(-48 + x * 24 + y % 2 * 10, -88 + y * 30)
			_box(Rect2(place.x - 10, place.y + 8, 20, 22), [Color("ee9a2b"), Color.WHITE, Color("d2703a")][(x + y) % 3])
			_ball(place, 8, [Color("e0b08c"), Color("8a5a3c"), Color("c99472")][(x * 2 + y) % 3])

func _draw_bunting() -> void:
	var colors := [Color("f0609e"), Color("f2c23a"), Color("3aa0b0"), Color("e8843a"), Color("7ab04a")]
	_box(Rect2(-30, -78, 60, 78), Color("6e3a22"))
	_ball(Vector2(0, -78), 30, Color("6e3a22"))
	_pen.draw_rect(Rect2(-30, -80, 60, 78), Color("6e3a22"))
	for i in range(6):
		var x := -66 + i * 23
		_pen.draw_colored_polygon([Vector2(x, -112), Vector2(x + 20, -112), Vector2(x + 20, -88), Vector2(x + 10, -95), Vector2(x, -88)], colors[i % 5])

func _draw_weight_rack() -> void:
	for y in [-58, -22]:
		_box(Rect2(-50, y, 100, 7), Color("70798a"))
		for i in range(3):
			var x := -34 + i * 34
			_box(Rect2(x - 9, y - 11, 18, 4), Prop.METAL)
			_box(Rect2(x - 13, y - 17, 6, 16), Color("2f3542"))
			_box(Rect2(x + 7, y - 17, 6, 16), Color("2f3542"))
	for x in [-50, 44]:
		_box(Rect2(x, -80, 6, 80), Color("70798a"))

func _draw_bed() -> void:
	_box(Rect2(-22, -104, 28, 28), Color.WHITE)
	_pen.draw_rect(Rect2(-11, -100, 6, 20), Color("d8453e"))
	_pen.draw_rect(Rect2(-18, -93, 20, 6), Color("d8453e"))
	_box(Rect2(-52, -44, 6, 44), Prop.METAL)
	_box(Rect2(46, -30, 6, 30), Prop.METAL)
	_box(Rect2(-46, -26, 92, 14), Color.WHITE)
	_box(Rect2(-44, -36, 24, 10), Color("dcecf5"))
	_box(Rect2(-14, -30, 60, 16), Color("6fb3cf"))

func _draw_hoop() -> void:
	_box(Rect2(-34, -112, 68, 50), Color.WHITE)
	_pen.draw_rect(Rect2(-14, -92, 28, 20), Color("d8453e"), false, 3)
	for i in range(5):
		_pen.draw_line(Vector2(-16 + i * 8, -68), Vector2(-9 + i * 4.5, -40), Color.WHITE, 2)
	_box(Rect2(-18, -70, 36, 4), Color("e8843a"))

func _draw_bottles() -> void:
	_box(Rect2(-46, -110, 92, 38), Color("2b3a35"))   # menubord
	for i in range(3):
		_pen.draw_line(Vector2(-36, -101 + i * 10), Vector2(18 - i * 8, -101 + i * 10), Color(1, 1, 1, 0.7), 2)
	# Plank met flessen, de echte bar staat in de zaak
	_box(Rect2(-54, -26, 108, 7), Color("8a5a3a"))
	for i in range(7):
		_box(Rect2(-46 + i * 14, -46, 7, 20), [Color("4f9a5b"), Color("b5533c"), Color("e9b93a")][i % 3])
		_box(Rect2(-44 + i * 14, -54, 3, 8), Color("d8b88c"))

func _draw_shelf() -> void:
	var goods := [Color("d8453e"), Color("e9b93a"), Color("4f86c6"), Color("62a85a"), Color("e8843a")]
	_box(Rect2(-54, -108, 108, 108), Color("8a6a48"))
	for y in range(3):
		_pen.draw_rect(Rect2(-49, -103 + y * 34, 98, 29), Color("5a4430"))
		for x in range(5):
			_box(Rect2(-45 + x * 19, -94 + y * 34, 12, 19), goods[(x + y * 2) % 5])

func _draw_poster() -> void:
	_pen.draw_colored_polygon([Vector2(14, -118), Vector2(46, -118), Vector2(150, -4), Vector2(40, -4)], Color(1, 0.9, 0.6, 0.12))
	_box(Rect2(10, -120, 40, 12), Color("5c6370"))   # schijnwerper
	_pen.draw_rect(Rect2(14, -108, 32, 5), Color("ffe58a"))
	_box(Rect2(-50, -104, 56, 78), Color("e9dfc4"))
	_pen.draw_rect(Rect2(-46, -100, 48, 12), Color("c2473f"))
	for side in [-1, 1]:   # twee vuisten tegenover elkaar
		_ball(Vector2(-22 + 12 * side, -68), 9, Color("c2473f") if side < 0 else Color("4f86c6"))
	for y in [-48, -40]:
		_pen.draw_rect(Rect2(-42, y, 40, 3), Figure.INK)

func _draw_speaker() -> void:
	_pen.draw_colored_polygon([Vector2(26, -120), Vector2(60, -10), Vector2(120, -10)], Color(1, 0.4, 0.85, 0.25))
	_box(Rect2(-44, -104, 54, 104), Color("1f1a2b"))
	_ball(Vector2(-17, -78), 14, Color("6b6480"))
	_ball(Vector2(-17, -32), 21, Color("6b6480"))
	_pen.draw_circle(Vector2(-17, -32), 8, Color("c23b9a"))
	_pen.draw_circle(Vector2(-17, -78), 5, Color("c23b9a"))

## De boeg van een vrachtschip aan de kade
func _draw_ship() -> void:
	_pen.draw_rect(Rect2(-62, -16, 124, 16), Color("6fa3b8"))
	_box(Rect2(4, -104, 34, 34), Color.WHITE)
	for x in [10, 24]:
		_pen.draw_rect(Rect2(x, -96, 8, 8), Figure.INK)
	_box(Rect2(12, -118, 12, 14), Color("d8453e"))
	_pen.draw_colored_polygon([Vector2(-60, -74), Vector2(64, -74), Vector2(64, -7), Vector2(-34, -7)], Figure.INK)
	_pen.draw_colored_polygon([Vector2(-56, -71), Vector2(64, -71), Vector2(64, -10), Vector2(-32, -10)], Color("2f3542"))
	_pen.draw_colored_polygon([Vector2(-40, -26), Vector2(64, -26), Vector2(64, -10), Vector2(-32, -10)], Color("b5433c"))
	_pen.draw_circle(Vector2(-28, -54), 5, Color("c3cad3"))

func _draw_neon_sign() -> void:
	_box(Rect2(-46, -112, 92, 74), Color("1f1226"))
	for i in range(8):   # lampjes
		for y in [-107, -43]:
			_pen.draw_circle(Vector2(-40 + i * 11.4, y), 3, Color("ffe58a") if i % 2 == 0 else Color("ff7a5c"))
	for i in range(3):   # drie rode ruiten op een rij, gespiegeld ziet dat er hetzelfde uit
		var x := -23 + i * 23
		_box(Rect2(x - 10, -95, 20, 40), Color.WHITE)
		_pen.draw_colored_polygon([Vector2(x, -88), Vector2(x + 7, -75), Vector2(x, -62), Vector2(x - 7, -75)], Color("d8343e"))
	_box(Rect2(-5, -36, 10, 36), Color("d9a94f"))
