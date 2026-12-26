class_name Furniture
extends Node2D

## Een meubel dat in de weg staat. Een nieuw meubel toevoegen: zet in SIZES hoeveel vloer het
## inneemt, teken het in _draw() en zet het in een groepje in Room.LAYOUTS.

const WIDE := 240.0   # wat achterin de zaak staat, wordt zo breed als de zaal toelaat, zie Room

# Breedte en diepte op de vloer
const SIZES := {
	"bar": Vector2(240, 24), "dining_table": Vector2(240, 30), "reception": Vector2(240, 26),
	"checkout": Vector2(240, 26), "dj_booth": Vector2(240, 30), "dumbbells": Vector2(240, 20), "arcade": Vector2(240, 24),
	"stool": Vector2(16, 10), "chair_left": Vector2(20, 14), "chair_right": Vector2(20, 14), "chair_back": Vector2(20, 12),
	"round_table": Vector2(50, 28), "high_table": Vector2(32, 18), "table": Vector2(96, 30),
	"sofa": Vector2(94, 24), "coffee_table": Vector2(54, 18), "piano": Vector2(86, 32), "plant": Vector2(26, 16),
	"pool_table": Vector2(100, 46), "ping_pong": Vector2(100, 46), "foosball": Vector2(74, 34), "beanbag": Vector2(32, 20),
	"bench_press": Vector2(76, 36), "treadmill": Vector2(34, 58), "punching_bag": Vector2(34, 16), "weight_stack": Vector2(34, 22),
	"bed": Vector2(74, 32), "cabinet": Vector2(20, 14), "screen": Vector2(90, 8), "waiting_chairs": Vector2(96, 16),
	"shelf": Vector2(112, 22), "freezer": Vector2(100, 34), "crates": Vector2(36, 24), "speaker": Vector2(42, 24),
	"crane": Vector2(240, 30), "container": Vector2(116, 34), "container_stack": Vector2(116, 34), "barrels": Vector2(40, 22),
	"forklift": Vector2(62, 28),
	"vault": Vector2(240, 28), "roulette": Vector2(110, 42), "card_table": Vector2(92, 36), "slot_machines": Vector2(112, 22),
	"cocktail_bar": Vector2(104, 24),
	"car": Vector2(150, 38), "bike": Vector2(58, 10), "lamp_post": Vector2(12, 8), "trash_can": Vector2(24, 14),
	"bike_rack": Vector2(136, 18), "bike_down": Vector2(64, 18), "trash_bags": Vector2(40, 16),
}
# Meubels die iemand in hun geheel kan oppakken, en als welk voorwerp uit Prop
const LOOSE := {
	"stool": "stool", "chair_left": "chair", "chair_right": "chair", "chair_back": "chair", "plant": "plant",
	"trash_can": "trash_can",
}
# Losse voorwerpen die op een meubel staan. kinds = om de beurt welke, every = ruimte per stuk,
# height = hoe hoog het blad is. Het meubel blijft staan als ze weg zijn.
const STOCK := {
	"bar": {"kinds": ["glass", "bottle", "glass"], "every": 30.0, "height": 38.0},
	"cocktail_bar": {"kinds": ["bottle", "glass"], "every": 22.0, "height": 36.0},
	"round_table": {"kinds": ["glass"], "every": 22.0, "height": 23.0},
	"high_table": {"kinds": ["bottle", "glass"], "every": 15.0, "height": 40.0},
	"table": {"kinds": ["glass", "bottle", "glass"], "every": 30.0, "height": 22.0},
	"dining_table": {"kinds": ["glass"], "every": 46.0, "height": 20.0},
	"card_table": {"kinds": ["glass"], "every": 44.0, "height": 23.0},
	"dj_booth": {"kinds": ["bottle", "glass"], "every": 70.0, "height": 36.0},
	"shelf": {"kinds": ["can"], "every": 36.0, "height": 66.0},
	"checkout": {"kinds": ["can", "bottle"], "every": 60.0, "height": 28.0},
	"cabinet": {"kinds": ["medicine"], "every": 20.0, "height": 24.0},
	"reception": {"kinds": ["medicine"], "every": 80.0, "height": 34.0},
	"dumbbells": {"kinds": ["plate"], "every": 80.0, "height": 40.0},
	"weight_stack": {"kinds": ["plate"], "every": 30.0, "height": 34.0},
	"arcade": {"kinds": ["can"], "every": 80.0, "height": 58.0},
	"roulette": {"kinds": ["chips"], "every": 55.0, "height": 24.0},
}
# De tekeningen voor Style.GRITTY staan in res://gritty/furniture. Van sommige meubels zijn er
# verschillende kleuren (naam met een nummer) of breedtes (naam met de breedte).
const PICTURES := "res://gritty/furniture/"
const PICTURE_SCALE := 1 / 2.6
const PICTURE_WIDTHS := [220, 320]
const COLORED := ["sofa", "beanbag", "car", "bike", "bike_down", "bike_rack", "container", "container_stack"]
const MIRRORED := ["car", "bike", "bike_down", "bike_rack"]   # staan de ene of de andere kant op
# Hoe vol een fietsenrek is, per kleur: 1 = fiets, < = andersom, . = leeg
const RACKS := ["1.1<", ".11.", "1<1.", "11<1"]
const TINTS: Array[Color] = [Color("a3434d"), Color("4a6f9c"), Color("5a8a63"), Color("8a5f9e")]
const WOOD := Color("8a5a3a")
const LIGHT_WOOD := Color("d8b88c")
const STEEL := Color("70798a")
const DARK := Color("2f3542")
const GOODS := [Color("d8453e"), Color("e9b93a"), Color("4f86c6"), Color("62a85a"), Color("e8843a")]

static var _corners := {}   # tekening -> linkerbovenhoek vanaf het midden van het stuk vloer

var type: String
var footprint: Rect2   # het stuk vloer dat bezet is, in het scherm
var _size: Vector2
var _base: Rect2       # hetzelfde stuk vloer in de tekening
var stock: Array[Dictionary] = []   # wat er nog op staat: het soort voorwerp en de plek op het blad
var _tint: Color
var _picture: Texture2D = null   # alleen in de stijl Style.GRITTY
var _picture_corner: Vector2
var _picture_size: Vector2
var _facing := 1.0      # -1 = in spiegelbeeld, voor auto's en fietsen
var _pen := Pen.new()

func _init(kind: String, place: Vector2, unit_scale: float, width := 0.0) -> void:
	type = kind
	_size = SIZES[kind]
	if width > 0:
		_size.x = width
	footprint = Rect2(place - _size * unit_scale / 2, _size * unit_scale)
	# Een eenheid staat met zijn voeten FEET onder zijn positie. Met dezelfde verschuiving
	# hier klopt het wie voor en wie achter het meubel staat.
	position = place - Vector2(0, Figure.FEET * unit_scale)
	scale = Vector2.ONE * unit_scale
	_base = Rect2(Vector2(0, Figure.FEET) - _size / 2, _size)
	_tint = TINTS.pick_random()
	_facing = [-1.0, 1.0].pick_random()
	if STOCK.has(type):
		var goods: Dictionary = STOCK[type]
		var count := maxi(1, int(_size.x / goods.every))
		for i in range(count):
			stock.append({"type": goods.kinds[i % goods.kinds.size()], "x": (i + 0.5) / count})
	if Style.is_gritty():
		_load_picture()

## Alles wat nodig is om hetzelfde meubel later nog eens neer te zetten, zie BattleRecording
func to_record() -> Dictionary:
	return {"type": type, "place": footprint.get_center(), "width": _size.x, "tint": _tint, "facing": _facing}

static func restore(record: Dictionary, unit_scale: float) -> Furniture:
	var piece := Furniture.new(record.type, record.place, unit_scale, record.width)
	piece._tint = record.tint
	piece._facing = record.facing
	if piece._picture:
		piece._load_picture()   # de kleur kan anders zijn dan die net gekozen was
	return piece

func _load_picture() -> void:
	var picture := type
	var stretch := 1.0
	if type in COLORED:
		picture += str(TINTS.find(_tint))
	elif SIZES[type].x == WIDE:
		var width: int = PICTURE_WIDTHS[0] if _size.x < 265 else PICTURE_WIDTHS[1]
		picture += str(width)
		stretch = _size.x / width
	_picture = load(PICTURES + picture + ".webp")
	if _corners.is_empty():
		_corners = load("res://gritty/furniture.json").data
	var by := Vector2(stretch, 1) * PICTURE_SCALE
	_picture_corner = Vector2(_corners[picture][0], _corners[picture][1]) * by
	_picture_size = _picture.get_size() * by

## Zet een auto of fiets met de neus naar links (-1) of naar rechts (1)
func face(side: float) -> void:
	_facing = side

## Iemand pakt dit voorwerp eraf
func take(kind: String, x: float) -> void:
	stock = stock.filter(func(item): return item.type != kind or item.x != x)
	queue_redraw()

## Waar iemand op de vloer moet staan om erbij te kunnen: erachter of ervoor
func reach_from(x: float, behind: bool) -> Vector2:
	var away := (Room.BODY.y + 6) * scale.x
	return Vector2(lerpf(footprint.position.x, footprint.end.x, x), footprint.position.y - away if behind else footprint.end.y + away)

func _draw() -> void:
	_pen.clear()
	if _picture:
		_draw_picture()
		return
	var b := _base
	var mid := b.get_center()
	match type:
		"bar": _draw_bar(b)
		"dining_table":
			_legs(b, 20)
			_block(b, 20, 6, Color("7a4a32"), Color("5c3626"))
			for x in range(int(b.size.x / 46)):
				_oval(b.position + Vector2(24 + x * 46, b.size.y / 2 - 20), Vector2(9, 5), Color.WHITE)
			_rect(Rect2(mid.x - 3, mid.y - 40, 6, 18), Figure.GOLD)
		"reception":
			_block(b, 34, 34, Color.WHITE, Color("6fb3cf"))
			_cross(Vector2(mid.x, b.end.y - 17), 9)
			_rect(Rect2(mid.x - 60, b.position.y - 50, 28, 20), DARK)
			_rect(Rect2(mid.x + 40, b.position.y - 32, 18, 10), Color("f4f0dc"))
		"checkout":
			_block(b, 28, 28, Color("e8e2cc"), Color("3f7a5a"))
			for side in [-1.0, 1.0]:
				var x: float = mid.x + side * b.size.x / 4
				_pen.draw_rect(Rect2(x - 44, b.position.y - 23, 60, b.size.y - 10), DARK)   # lopende band
				_rect(Rect2(x + 22, b.position.y - 42, 24, 24), STEEL)
				_pen.draw_rect(Rect2(x + 26, b.position.y - 38, 16, 8), Color("9fe0b0"))
		"dj_booth":
			_block(b, 36, 36, DARK, Color("3b2560"))
			for i in range(int(b.size.x / 24)):
				var bar := 8.0 + (i * 7) % 18
				_pen.draw_rect(Rect2(b.position.x + 8 + i * 24, b.end.y - 5 - bar, 14, bar), [Color("e84fb8"), Color("5fc8e8")][i % 2])
			for side in [-1.0, 1.0]:
				_oval(Vector2(mid.x + side * 34, mid.y - 36), Vector2(20, 10), Color("14121a"))
				_oval(Vector2(mid.x + side * 34, mid.y - 36), Vector2(6, 3), Color("e84fb8"))
			_rect(Rect2(mid.x - 9, mid.y - 42, 18, 12), STEEL)
		"dumbbells":
			for y in [40, 14]:
				_rect(Rect2(b.position.x, b.end.y - y, b.size.x, 7), STEEL)
				for i in range(int(b.size.x / 30)):
					_dumbbell(Vector2(b.position.x + 15 + i * 30, b.end.y - y - 7), 7 + i % 3)
			for x in [b.position.x, b.end.x - 6]:
				_rect(Rect2(x, b.end.y - 54, 6, 54), STEEL)
		"arcade":
			var count := int(b.size.x / 40)
			for i in range(count):
				var cabinet := Rect2(b.position.x + i * b.size.x / count, b.position.y, b.size.x / count - 3, b.size.y)
				var color: Color = GOODS[i % GOODS.size()]
				_block(cabinet, 58, 58, color.darkened(0.3), color)
				_rect(Rect2(cabinet.position.x + 6, b.end.y - 50, cabinet.size.x - 12, 18), Color("1b2a4a"))
				_pen.draw_circle(Vector2(cabinet.get_center().x + (i * 5) % 9 - 4, b.end.y - 41), 3, Color("9fe0b0"))
				_rect(Rect2(cabinet.position.x + 4, b.end.y - 26, cabinet.size.x - 8, 5), DARK)
		"stool":
			for x in [-7, 0, 5]:
				_rect(Rect2(mid.x + x, mid.y - 18, 2.5, 20 if x != 0 else 23), Prop.WOOD)
			_oval(mid - Vector2(0, 20), Vector2(11, 6), Prop.SEAT)
		"chair_left", "chair_right":
			var back: float = b.end.x - 5 if type == "chair_left" else b.position.x
			_legs(b, 14)
			_rect(Rect2(back, b.end.y - 40, 5, 28), WOOD)
			_block(b, 16, 5, LIGHT_WOOD, WOOD)
		"chair_back":
			_legs(b, 14)
			_block(b, 16, 5, LIGHT_WOOD, WOOD)
			_rect(Rect2(b.position.x, b.end.y - 40, b.size.x, 22), WOOD)
		"round_table":
			_rect(Rect2(mid.x - 4, mid.y - 20, 8, 24), DARK)
			_oval(mid + Vector2(0, 5), Vector2(15, 6), DARK)
			_oval(mid - Vector2(0, 19), Vector2(29, 16), Color("5c3626"))
			_oval(mid - Vector2(0, 23), Vector2(29, 16), LIGHT_WOOD)
		"high_table":
			_rect(Rect2(mid.x - 3, mid.y - 36, 6, 40), STEEL)
			_oval(mid + Vector2(0, 4), Vector2(12, 5), STEEL)
			_oval(mid - Vector2(0, 38), Vector2(20, 10), Color("e84fb8"))
			_oval(mid - Vector2(0, 40), Vector2(20, 10), Color("3b2560"))
		"table":
			_legs(b, 20)
			_block(b, 22, 6, LIGHT_WOOD, WOOD)
		"sofa":
			_block(Rect2(b.position, Vector2(b.size.x, 8)), 40, 40, _tint.lightened(0.15), _tint.darkened(0.15))
			_block(b, 16, 16, _tint.lightened(0.1), _tint)
			_pen.draw_line(Vector2(mid.x, b.position.y - 14), Vector2(mid.x, b.end.y), Figure.INK, 2)
			for x in [b.position.x - 3, b.end.x - 9]:
				_block(Rect2(x, b.position.y, 12, b.size.y), 26, 26, _tint.lightened(0.2), _tint.darkened(0.1))
		"coffee_table":
			_legs(b, 10)
			_block(b, 12, 4, LIGHT_WOOD, WOOD)
			_rect(Rect2(mid.x - 14, mid.y - 16, 16, 7), Color("f4f0dc"))
		"piano":
			_legs(b, 22)
			_block(b, 34, 18, Color("33323f"), Color("1f1e28"))
			_rect(Rect2(b.position.x + 6, b.end.y - 26, b.size.x - 12, 7), Color.WHITE)
			for x in range(int(b.position.x) + 12, int(b.end.x) - 8, 8):
				_pen.draw_line(Vector2(x, b.end.y - 26), Vector2(x, b.end.y - 22), Figure.INK, 3)
		"plant":
			for leaf in [Vector2(-15, -42), Vector2(15, -42), Vector2(-8, -56), Vector2(9, -57), Vector2(0, -44)]:
				_oval(mid + leaf, Vector2(12, 12), Color("4f8f55"))
			_block(Rect2(mid.x - 11, mid.y - 6, 22, 12), 20, 20, Color("5a4430"), Color("c9774f"))
		"pool_table":
			_legs(b, 18)
			_block(b, 22, 10, WOOD, Color("5c3626"))
			var cloth := Rect2(b.position - Vector2(0, 22), b.size).grow(-6)
			_pen.draw_rect(cloth, Color("3c8a5c"))
			for i in range(5):
				_pen.draw_circle(cloth.position + Vector2(20 + (i * 29) % 60, 8 + (i * 11) % 22), 3, GOODS[i])
		"ping_pong":
			_legs(b, 20)
			_block(b, 22, 5, Color("3a6ea8"), Color("2a4f7c"))
			var top := Rect2(b.position - Vector2(0, 22), b.size)
			_pen.draw_rect(top.grow(-3), Color.WHITE, false, 2)
			_rect(Rect2(mid.x - 1.5, top.position.y - 8, 3, b.size.y + 6), Color.WHITE)
		"foosball":
			_legs(b, 20)
			_block(b, 28, 14, Color("3c8a5c"), WOOD)
			for i in range(4):
				var x := b.position.x + 13 + i * 16
				_pen.draw_line(Vector2(x, b.position.y - 32), Vector2(x, b.end.y - 22), Prop.METAL, 2.5)
				_rect(Rect2(x - 3, mid.y - 34 + (i % 2) * 6, 6, 9), GOODS[(i % 2) * 2])
		"beanbag":
			_oval(mid - Vector2(0, 5), Vector2(20, 14), _tint)
			_oval(mid - Vector2(0, 13), Vector2(14, 9), _tint.lightened(0.15))
		"bench_press":
			for x in [b.position.x + 14, b.end.x - 19]:
				_rect(Rect2(x, b.position.y - 36, 5, 44), STEEL)
			_block(Rect2(mid.x - 11, b.position.y, 22, b.size.y), 14, 7, Color("c2473f"), DARK)
			_rect(Rect2(b.position.x, b.position.y - 32, b.size.x, 4), Prop.METAL)
			for x in [b.position.x, b.end.x - 7]:
				_rect(Rect2(x, b.position.y - 44, 7, 28), DARK)
		"treadmill":
			_block(b, 8, 8, DARK, STEEL)
			_pen.draw_rect(Rect2(b.position - Vector2(0, 8), b.size).grow(-6), Color("14121a"))
			for x in [b.position.x, b.end.x - 4]:
				_rect(Rect2(x, b.position.y - 42, 4, 42), STEEL)
			_rect(Rect2(b.position.x - 1, b.position.y - 52, b.size.x + 2, 13), DARK)
			_pen.draw_rect(Rect2(mid.x - 8, b.position.y - 49, 16, 7), Color("9fe0b0"))
		"punching_bag":
			_block(b, 4, 4, STEEL, DARK)
			_rect(Rect2(b.position.x, b.position.y - 76, 5, 84), STEEL)
			_rect(Rect2(b.position.x, b.position.y - 78, 24, 5), STEEL)
			_rect(Rect2(mid.x - 5, b.position.y - 64, 18, 48), Color("c2473f"))
			_pen.draw_rect(Rect2(mid.x - 5, b.position.y - 46, 18, 5), Color.WHITE)
		"weight_stack":
			_block(b, 6, 6, STEEL, DARK)
			for i in range(4):
				_oval(mid - Vector2(0, 10 + i * 7), Vector2(15 - i * 2, 7), [DARK, Color("4b5262")][i % 2])
		"bed":
			_legs(b, 10)
			_block(b, 18, 9, Color.WHITE, Prop.METAL)
			_rect(Rect2(b.position.x - 3, b.end.y - 46, 5, 44), Prop.METAL)
			_rect(Rect2(b.position.x + 5, b.position.y - 14, 16, b.size.y - 8), Color("dcecf5"))
			_rect(Rect2(b.position.x + 28, b.position.y - 18, b.size.x - 28, b.size.y), Color("6fb3cf"))
		"cabinet":
			_block(b, 24, 24, Color.WHITE, Color("dcecf5"))
			_pen.draw_line(Vector2(b.position.x, b.end.y - 12), Vector2(b.end.x, b.end.y - 12), Figure.INK, 1.5)
			_rect(Rect2(mid.x - 4, b.position.y - 30, 7, 11), Color("f2913d"))
		"screen":
			for i in range(3):
				_rect(Rect2(b.position.x + i * 30, b.end.y - 56 + i % 2 * 3, 30, 50), [Color("a9d6d0"), Color("c4e6e1")][i % 2])
		"waiting_chairs":
			_legs(b, 12)
			for i in range(4):
				_rect(Rect2(b.position.x + i * 24 + 1, b.position.y - 34, 21, 24), Color("e8843a"))
				_block(Rect2(b.position.x + i * 24 + 1, b.position.y, 21, b.size.y), 14, 5, Color("f0a35e"), Color("e8843a"))
		"shelf":
			_block(b, 66, 66, Color("a5825b"), WOOD)
			for y in range(3):
				_pen.draw_rect(Rect2(b.position.x + 4, b.end.y - 63 + y * 21, b.size.x - 8, 18), Color("5a4430"))
				for x in range(7):
					_rect(Rect2(b.position.x + 8 + x * 14.5, b.end.y - 58 + y * 21, 9, 12), GOODS[(x + y * 2) % 5])
		"freezer":
			_block(b, 24, 24, Color("e8f4f2"), Color("4f86c6"))
			_pen.draw_rect(Rect2(b.position - Vector2(0, 24), b.size).grow(-5), Color("a9d9ec"))
			for i in range(6):
				_rect(Rect2(b.position.x + 10 + i * 14, b.position.y - 14 + (i % 2) * 8, 9, 6), GOODS[i % 5])
		"crates":
			for i in range(2):
				var crate := Rect2(b.position - Vector2(0, i * 22), b.size).grow_individual(-i * 4, 0, -i * 2, 0)
				_block(crate, 20, 20, LIGHT_WOOD, Color("b07a45"))
				_pen.draw_line(Vector2(crate.position.x, crate.end.y - 10), Vector2(crate.end.x, crate.end.y - 10), WOOD, 2)
		"speaker":
			_block(b, 70, 70, Color("3a3350"), Color("1f1a2b"))
			for y in [18, 50]:
				_oval(Vector2(mid.x, b.end.y - y), Vector2(14, 14) if y == 18 else Vector2(9, 9), Color("6b6480"))
				_pen.draw_circle(Vector2(mid.x, b.end.y - y), 5, Color("c23b9a"))
		"crane": _draw_crane(b)
		"container":
			_container(b, 0, _tint)
		"container_stack":
			_container(b, 0, _tint.darkened(0.1))
			_container(b.grow_individual(-5, 0, 5, 0), 37, GOODS[int(absf(b.size.x + _tint.r * 100)) % GOODS.size()])
		"barrels":
			for barrel: Vector2 in [Vector2(-10, -4), Vector2(10, 3)]:
				var color := Color("4f86c6") if barrel.x < 0 else Color("d8453e")
				var foot := mid + barrel
				_oval(foot, Vector2(10, 5), color)
				_rect(Rect2(foot.x - 10, foot.y - 28, 20, 28), color)
				for y in [-10, -20]:
					_pen.draw_line(foot + Vector2(-10, y), foot + Vector2(10, y), color.darkened(0.3), 2)
				_oval(foot - Vector2(0, 28), Vector2(10, 5), color.lightened(0.2))
		"car": _draw_car(b)
		"bike": _draw_bike(Vector2(mid.x, b.end.y))
		"bike_down":
			_draw_bike(mid + Vector2(0, 7), Transform2D(Vector2(0.98, 0.1), Vector2(-0.5, 0.55), Vector2.ZERO))
		"bike_rack": _draw_bike_rack(b)
		"trash_bags":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			for bag in [[Vector2(-8, 1), 11.0, DARK], [Vector2(10, 3), 10.0, Color("454c5c")], [Vector2(-1, 7), 9.0, DARK]]:
				var foot: Vector2 = mid + bag[0]
				var size: float = bag[1]
				_rect(Rect2(foot.x - 3, foot.y - size * 1.8, 6, 5), bag[2])
				_oval(foot - Vector2(0, size * 0.75), Vector2(size, size * 0.75), bag[2])
				_pen.draw_line(foot + Vector2(-size * 0.5, -size * 0.6), foot + Vector2(-size * 0.3, -size * 1.1), Color(1, 1, 1, 0.4), 2)
		"lamp_post":
			_oval(mid, Vector2(9, 5), DARK)
			_rect(Rect2(mid.x - 2.5, mid.y - 122, 5, 122), STEEL)
			_rect(Rect2(mid.x - 5, mid.y - 16, 10, 16), DARK)
			_rect(Rect2(mid.x - 14, mid.y - 128, 28, 7), DARK)
			_rect(Rect2(mid.x - 10, mid.y - 121, 20, 5), Color("ffe58a"))
		"trash_can":
			_oval(mid + Vector2(0, 2), Vector2(11, 5), STEEL)
			_rect(Rect2(mid.x - 11, mid.y - 27, 22, 29), STEEL)
			for x in [-5, 1, 7]:
				_pen.draw_line(mid + Vector2(x, -22), mid + Vector2(x, 0), DARK, 2)
			_oval(mid - Vector2(0, 28), Vector2(13, 6), Prop.METAL)
			_rect(Rect2(mid.x - 4, mid.y - 36, 8, 3), DARK)
		"forklift":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			_rect(Rect2(b.end.x - 20, b.end.y - 5, 22, 4), STEEL)   # vorken
			_rect(Rect2(b.end.x - 24, b.end.y - 64, 5, 62), DARK)
			_block(Rect2(b.position.x, b.position.y, b.size.x - 26, b.size.y - 4), 24, 20, Color("f2c23a"), Color("e0a526"))
			_rect(Rect2(b.position.x + 10, b.position.y - 30, 14, 14), DARK)   # stoel
			for x in [b.position.x + 2, b.end.x - 32]:
				_rect(Rect2(x, b.end.y - 62, 4, 42), DARK)
			_rect(Rect2(b.position.x, b.end.y - 66, b.size.x - 25, 6), Color("e0a526"))
			for x in [b.position.x + 9, b.end.x - 33]:
				_oval(Vector2(x, b.end.y - 4), Vector2(8, 8), Color("14121a"))
				_pen.draw_circle(Vector2(x, b.end.y - 4), 3, STEEL)
		"vault": _draw_vault(b)
		"roulette":
			_legs(b, 18)
			_block(b, 24, 10, WOOD, Color("5c3626"))
			_pen.draw_rect(Rect2(b.position - Vector2(0, 24), b.size).grow(-4), Color("2f7a50"))
			for i in range(12):   # het veld met de nummers
				_pen.draw_rect(Rect2(mid.x - 4 + i % 6 * 9, mid.y - 36 + i / 6 * 12, 7, 9), Color("c2343a") if (i + i / 6) % 2 == 0 else Color("1b1822"))
			var wheel := Vector2(b.position.x + 26, mid.y - 26)
			_oval(wheel, Vector2(20, 14), WOOD)
			_pen.draw_set_transform(wheel, 0, Vector2(1, 0.7))
			for i in range(12):
				var from := i * TAU / 12
				_pen.draw_colored_polygon([Vector2.ZERO, Vector2.from_angle(from) * 16, Vector2.from_angle(from + TAU / 12) * 16],
					Color("c2343a") if i % 2 == 0 else Color("1b1822"))
			_pen.draw_circle(Vector2.ZERO, 6, Figure.GOLD)
			_pen.draw_set_transform(Vector2.ZERO)
			_pen.draw_circle(wheel + Vector2(11, -3), 2, Color.WHITE)
		"card_table":
			_rect(Rect2(mid.x - 5, mid.y - 18, 10, 24), DARK)
			_oval(mid + Vector2(0, 7), Vector2(20, 7), DARK)
			_oval(mid - Vector2(0, 18), Vector2(48, 21), Color("5c3626"))
			_oval(mid - Vector2(0, 23), Vector2(48, 21), WOOD)
			_pen.draw_set_transform(mid - Vector2(0, 23), 0, Vector2(1, 0.42))
			_pen.draw_circle(Vector2.ZERO, 42, Color("2f7a50"))
			_pen.draw_set_transform(Vector2.ZERO)
			for i in range(3):
				_rect(Rect2(mid.x - 30 + i * 24, mid.y - 24 + i % 2 * 5, 7, 9), Color.WHITE)
				_rect(Rect2(mid.x - 21 + i * 24, mid.y - 22 + i % 2 * 5, 7, 9), Color.WHITE)
				_oval(Vector2(mid.x - 18 + i * 18, mid.y - 33), Vector2(4, 3), [Color("c2343a"), Figure.GOLD, Color("3a6ea8")][i])
		"slot_machines":
			for i in range(4):
				var machine := Rect2(b.position.x + i * 28, b.position.y, 25, b.size.y)
				var color: Color = [Color("c2343a"), Color("8a5fb0")][i % 2]
				_block(machine, 60, 60, color.lightened(0.2), color)
				var left := machine.position.x
				_rect(Rect2(left + 3, b.end.y - 57, 19, 8), Figure.GOLD)
				_rect(Rect2(left + 3, b.end.y - 44, 19, 13), Color.WHITE)
				for reel in range(3):
					_pen.draw_circle(Vector2(left + 6.5 + reel * 6, b.end.y - 37.5), 2.3, GOODS[(i + reel * 2) % GOODS.size()])
				_rect(Rect2(left + 5, b.end.y - 14, 15, 6), DARK)
				_pen.draw_line(Vector2(left + 26, b.end.y - 28), Vector2(left + 26, b.end.y - 42), STEEL, 2.5)
				_pen.draw_circle(Vector2(left + 26, b.end.y - 43), 3, Color("d8453e"))
		"cocktail_bar":
			_block(b, 36, 36, Color("3a2530"), Color("6b2440"))
			_pen.draw_line(Vector2(b.position.x, b.end.y - 9), Vector2(b.end.x, b.end.y - 9), Figure.GOLD, 2.5)
	for item in stock:   # rechtop op het blad
		_pen.draw_set_transform(Vector2(lerpf(b.position.x, b.end.x, item.x), mid.y - STOCK[type].height), -PI / 2, Vector2.ONE * 0.85)
		Prop.draw_prop(_pen, item.type)
	_pen.draw_set_transform(Vector2.ZERO)
	_pen.flush(self)

func _draw_picture() -> void:
	var flip := _facing if type in MIRRORED else 1.0
	draw_set_transform(_base.get_center(), 0, Vector2(flip, 1))
	draw_texture_rect(_picture, Rect2(_picture_corner, _picture_size), false)
	for item in stock:   # rechtop op het blad
		var place := Vector2(lerpf(_base.position.x, _base.end.x, item.x), _base.get_center().y - STOCK[type].height)
		draw_set_transform(place, -PI / 2, Vector2.ONE * 0.85)
		GrittyLook.draw_prop(self, item.type)
	draw_set_transform(Vector2.ZERO)

func _container(base: Rect2, lift: float, color: Color) -> void:
	var box := Rect2(base.position - Vector2(0, lift), base.size)
	_block(box, 38, 38, color.lightened(0.2), color)
	for x in range(int(box.position.x) + 8, int(box.end.x) - 26, 9):   # ribbels
		_pen.draw_line(Vector2(x, box.end.y - 34), Vector2(x, box.end.y - 4), color.darkened(0.22), 2.5)
	for x in [box.end.x - 24, box.end.x - 12]:   # deuren
		_pen.draw_rect(Rect2(x, box.end.y - 35, 10, 32), color.darkened(0.12))
		_pen.draw_line(Vector2(x + 5, box.end.y - 33), Vector2(x + 5, box.end.y - 5), Color.WHITE, 1.5)

## Een geparkeerde auto, met de neus naar links of naar rechts
func _draw_car(b: Rect2) -> void:
	var mid := b.get_center().x
	var half := b.size.x / 2
	var ground := b.end.y
	var glass := Color("bfe0ec")
	_pen.draw_rect(b.grow_individual(2, 0, 2, 3), Color(0, 0, 0, 0.22))   # schaduw
	_pen.draw_set_transform(Vector2(mid, 0), 0, Vector2(_facing, 1))
	for x in [-46, 46]:
		_pen.draw_circle(Vector2(x, ground - 7), 12, Figure.INK)
	# Motorkap en koffer van boven, en de zijkant
	_shape([Vector2(-half + 5, ground - 56), Vector2(half - 7, ground - 56), Vector2(half, ground - 34), Vector2(-half, ground - 34)], _tint.lightened(0.12))
	_rect(Rect2(-half, ground - 34, b.size.x, 24), _tint)
	_pen.draw_rect(Rect2(-half, ground - 16, b.size.x, 6), _tint.darkened(0.25))
	# Ruiten en dak
	_shape([Vector2(-50, ground - 60), Vector2(26, ground - 60), Vector2(42, ground - 35), Vector2(-60, ground - 35)], glass)
	_pen.draw_colored_polygon([Vector2(-44, ground - 57), Vector2(-30, ground - 57), Vector2(-42, ground - 38), Vector2(-54, ground - 38)], Color.WHITE)
	_shape([Vector2(-44, ground - 80), Vector2(18, ground - 80), Vector2(26, ground - 58), Vector2(-50, ground - 58)], _tint.lightened(0.22))
	_pen.draw_line(Vector2(-10, ground - 58), Vector2(-10, ground - 12), Figure.INK, 2.5)
	_pen.draw_line(Vector2(-4, ground - 28), Vector2(4, ground - 28), Figure.INK, 2.5)   # deurklink
	_rect(Rect2(half - 8, ground - 31, 8, 8), Color("ffe58a"))
	_rect(Rect2(-half, ground - 31, 6, 8), Color("d8453e"))
	for x in [-46, 46]:
		_pen.draw_circle(Vector2(x, ground - 7), 10, DARK)
		_pen.draw_circle(Vector2(x, ground - 7), 5, Prop.METAL)
	_pen.draw_set_transform(Vector2.ZERO)

## Een fiets met de wielen op deze plek. Met lean ligt of hangt hij schuin.
func _draw_bike(place: Vector2, lean := Transform2D.IDENTITY, side := 1.0, color := _tint) -> void:
	var ground := 0.0
	_pen.draw_set_transform_matrix(Transform2D(0, Vector2(_facing, 1), 0, Vector2(place.x, place.y)) * lean * Transform2D(0, Vector2(side, 1), 0, Vector2.ZERO))
	for x in [-18, 18]:
		_pen.draw_arc(Vector2(x, ground - 12), 11, 0, TAU, 24, Figure.INK, 4.5)
		_pen.draw_arc(Vector2(x, ground - 12), 11, 0, TAU, 24, STEEL, 1.5)
	var back := Vector2(-18, ground - 12)
	var front := Vector2(18, ground - 12)
	var pedals := Vector2(-3, ground - 11)
	var saddle := Vector2(-9, ground - 32)
	var steer := Vector2(12, ground - 33)
	for pass_nr in range(2):   # eerst de rand, dan de kleur
		for line in [[back, pedals], [back, saddle], [saddle, pedals], [saddle, steer], [pedals, steer], [front, steer + Vector2(-1, -6)]]:
			_pen.draw_line(line[0], line[1], Figure.INK if pass_nr == 0 else color.lightened(0.15), 5.5 if pass_nr == 0 else 2.5)
	_pen.draw_line(saddle + Vector2(-6, -4), saddle + Vector2(5, -4), Figure.INK, 5)
	_pen.draw_line(steer + Vector2(-2, -7), steer + Vector2(8, -9), Figure.INK, 4)
	_pen.draw_set_transform(Vector2.ZERO)

## Een rek met een paar fietsen erin, soms half leeg
func _draw_bike_rack(b: Rect2) -> void:
	var mid := b.get_center()
	var variant := TINTS.find(_tint)
	_pen.draw_rect(b, Color(0, 0, 0, 0.18))
	for i in range(4):
		var x := mid.x + _facing * (i * 26 - 39)
		var spot: String = RACKS[variant][i]
		if spot != ".":
			_draw_bike(Vector2(x, mid.y + 3 + i % 2 * 3), Transform2D.IDENTITY, -1.0 if spot == "<" else 1.0, TINTS[(variant + i * 3) % TINTS.size()])
		for pass_nr in range(2):   # beugel: eerst de rand, dan de kleur
			for line in [[Vector2(-5, 8), Vector2(-5, -10)], [Vector2(-5, -10), Vector2(5, -10)], [Vector2(5, -10), Vector2(5, 8)]]:
				_pen.draw_line(Vector2(x, mid.y) + line[0], Vector2(x, mid.y) + line[1], Figure.INK if pass_nr == 0 else Prop.METAL, 5.0 if pass_nr == 0 else 2.0)
	_rect(Rect2(b.position.x + 2, mid.y + 7, b.size.x - 4, 3), Prop.METAL)

## Een kraan die op rails staat en een container optilt
func _draw_crane(b: Rect2) -> void:
	var yellow := Color("f2c23a")
	_pen.draw_rect(b, Color(0, 0, 0, 0.18))
	var top := b.end.y - 88
	for x in [b.position.x + 4, b.end.x - 14]:
		_rect(Rect2(x, top, 10, 86), yellow)
		_rect(Rect2(x - 5, b.end.y - 8, 20, 8), DARK)
	_rect(Rect2(b.position.x - 6, top - 8, b.size.x + 12, 11), yellow)
	for x in range(int(b.position.x), int(b.end.x) - 8, 18):
		_pen.draw_line(Vector2(x, top + 2), Vector2(x + 9, top - 7), Color("b98a1c"), 2)
	var hook := b.position.x + b.size.x * 0.4
	_rect(Rect2(hook - 13, top - 3, 26, 12), DARK)
	for side: int in [-1, 1]:
		_pen.draw_line(Vector2(hook, top + 9), Vector2(hook + 38 * side, b.end.y - 54), Figure.INK, 2)
	_container(Rect2(hook - 50, b.position.y, 100, 12), 6, Color("c2473f"))
	_container(Rect2(b.end.x - 74, b.position.y, 56, b.size.y - 4), 0, Color("4a6f9c"))

## De kassa met in het midden de deur van de kluis
func _draw_vault(b: Rect2) -> void:
	_block(b, 36, 36, Color("e6cf9a"), Color("6b2440"))
	var mid := b.get_center()
	for x in range(int(b.position.x) + 10, int(b.end.x) - 10, 22):   # tralies voor de kassa
		if absf(x - mid.x) > 40:
			_pen.draw_line(Vector2(x, b.position.y - 66), Vector2(x, b.position.y - 32), Figure.GOLD, 2.5)
	for side: int in [-1, 1]:
		var from := mid.x + 40 if side > 0 else b.position.x
		_rect(Rect2(from, b.position.y - 70, b.size.x / 2 - 40, 6), Figure.GOLD)
		for i in range(3):   # stapels geld
			_rect(Rect2(mid.x + side * (56 + i * 16) - 6, b.position.y - 34 - i % 2 * 3, 12, 8 + i % 2 * 3), Color("62a85a"))
	_rect(Rect2(mid.x - 36, b.end.y - 80, 72, 80), STEEL)
	_oval(Vector2(mid.x, b.end.y - 40), Vector2(30, 30), Color("9aa4b4"))
	_oval(Vector2(mid.x, b.end.y - 40), Vector2(22, 22), Color("c3cad3"))
	for i in range(3):
		var arm := Vector2.from_angle(i * PI / 3 + 0.3) * 15
		_pen.draw_line(Vector2(mid.x, b.end.y - 40) - arm, Vector2(mid.x, b.end.y - 40) + arm, DARK, 3)
	_pen.draw_circle(Vector2(mid.x, b.end.y - 40), 5, Figure.GOLD)

func _draw_bar(b: Rect2) -> void:
	_block(b, 38, 38, LIGHT_WOOD, WOOD)
	for x in range(int(b.position.x) + 20, int(b.end.x) - 6, 30):
		_pen.draw_line(Vector2(x, b.end.y - 33), Vector2(x, b.end.y - 4), Color("6d4630"), 2)
	_pen.draw_line(Vector2(b.position.x, b.end.y - 8), Vector2(b.end.x, b.end.y - 8), Figure.GOLD, 2.5)
	var top := b.position.y - 38
	# Biertap
	var mid := b.get_center().x
	_rect(Rect2(mid - 3, top - 18, 6, 24), Figure.GOLD)
	_rect(Rect2(mid - 13, top - 22, 26, 6), Figure.GOLD)

# ---------- Vormen ----------

func _rect(rect: Rect2, color: Color) -> void:
	_pen.draw_rect(rect.grow(1.6), Figure.INK)
	_pen.draw_rect(rect, color)

func _shape(points: Array[Vector2], color: Color) -> void:
	_pen.draw_colored_polygon(points, color)
	_pen.draw_polyline(points + [points[0], points[1]] as Array[Vector2], Figure.INK, 3)

func _oval(center: Vector2, radius: Vector2, color: Color) -> void:
	_pen.draw_set_transform(center, 0, Vector2(1, radius.y / radius.x))
	_pen.draw_circle(Vector2.ZERO, radius.x + 1.6, Figure.INK)
	_pen.draw_circle(Vector2.ZERO, radius.x, color)
	_pen.draw_set_transform(Vector2.ZERO)

## Een blok op deze plek van de vloer: de bovenkant zit op deze hoogte, de voorkant is zo dik
func _block(base: Rect2, height: float, thickness: float, top: Color, front: Color) -> void:
	_rect(Rect2(base.position.x, base.end.y - height, base.size.x, thickness), front)
	_rect(Rect2(base.position - Vector2(0, height), base.size), top)

func _legs(base: Rect2, height: float) -> void:
	_pen.draw_rect(Rect2(base.position, base.size), Color(0, 0, 0, 0.18))   # schaduw
	for x in [base.position.x + 2, base.end.x - 6]:
		_rect(Rect2(x, base.end.y - height, 4, height), DARK)

func _cross(center: Vector2, size: float) -> void:
	_pen.draw_rect(Rect2(center - Vector2(size, size / 3), Vector2(size * 2, size / 1.5)), Color.WHITE)
	_pen.draw_rect(Rect2(center - Vector2(size / 3, size), Vector2(size / 1.5, size * 2)), Color.WHITE)

func _dumbbell(center: Vector2, size: float) -> void:
	_rect(Rect2(center - Vector2(9, 2), Vector2(18, 4)), Prop.METAL)
	for x in [-10, 5]:
		_rect(Rect2(center + Vector2(x, -size), Vector2(5, size * 2)), DARK)
