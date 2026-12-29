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
	"tree": Vector2(24, 14), "young_tree": Vector2(14, 10), "bush": Vector2(50, 22), "hedge": Vector2(110, 16),
	"flower_bed": Vector2(84, 28), "park_bench": Vector2(82, 16), "picnic_table": Vector2(92, 44), "log": Vector2(78, 16),
	"pond": Vector2(196, 84), "fountain": Vector2(118, 58), "statue": Vector2(50, 30),
	"swing": Vector2(108, 20), "slide": Vector2(104, 24), "seesaw": Vector2(104, 14), "grass_hill": Vector2(196, 88),
	"mound": Vector2(178, 80), "small_mound": Vector2(118, 54), "pit": Vector2(150, 70), "platform": Vector2(136, 56),
	"rocks": Vector2(62, 26), "rubble": Vector2(86, 30), "pipes": Vector2(88, 30), "beams": Vector2(128, 24),
	"rebar": Vector2(60, 24), "bricks": Vector2(50, 24), "mixer": Vector2(50, 22), "barrier": Vector2(78, 12),
	"wheelbarrow": Vector2(52, 16), "toilet": Vector2(36, 26), "digger": Vector2(150, 46), "shaft": Vector2(124, 54),
	"site_hut": Vector2(120, 34), "site_light": Vector2(26, 14),
	"rose_fountain": Vector2(132, 42), "rose_bed": Vector2(92, 26), "citrus_pot": Vector2(32, 16), "wine_casks": Vector2(96, 20), "taiko_stage": Vector2(240, 32),
	"koi_pond": Vector2(142, 80), "sword_rack": Vector2(106, 14), "cherry_tree": Vector2(78, 32), "training_dummy": Vector2(42, 14), "tea_table": Vector2(124, 30),
	"folding_screen": Vector2(124, 12), "paper_lantern": Vector2(24, 14), "workbench": Vector2(240, 30), "bike_lift": Vector2(118, 22), "chopper": Vector2(108, 16),
	"tyre_stack": Vector2(50, 18), "engine_hoist": Vector2(102, 18), "ska_stage": Vector2(240, 34), "amp_stack": Vector2(54, 22), "crowd_fence": Vector2(106, 12),
	"merch_stand": Vector2(72, 24), "neon_bar": Vector2(240, 28), "flamingo": Vector2(112, 30), "lounger": Vector2(110, 20), "palm": Vector2(26, 14),
	"speedboat": Vector2(146, 28), "sports_car": Vector2(150, 34), "still_row": Vector2(240, 28), "copper_still": Vector2(98, 24), "mash_tub": Vector2(112, 28),
	"cask_stack": Vector2(120, 22), "grain_sacks": Vector2(104, 22), "bottling_line": Vector2(118, 14), "whiskey_barrel": Vector2(40, 16), "goal": Vector2(240, 16),
	"dugout": Vector2(120, 22), "ale_stand": Vector2(88, 22), "corner_flag": Vector2(12, 8), "fire_barrel": Vector2(34, 14), "cantina": Vector2(240, 28),
	"gang_piece": Vector2(40, 20),   # hoe groot die echt is, staat in GangPiece
	"tiled_fountain": Vector2(126, 40), "cactus": Vector2(34, 14), "agave_pot": Vector2(42, 20), "fiesta_table": Vector2(112, 28),
}
# Hier staat niemand omheen maar bovenop: zo hoog is het midden, of zo diep als het een kuil is. Een
# vlonder is overal even hoog, de rest loopt schuin af naar de rand.
const TERRAIN := {"mound": 25.0, "small_mound": 16.0, "grass_hill": 23.0, "pit": -16.0, "platform": 15.0}
# Meubels die iemand in hun geheel kan oppakken, en als welk voorwerp uit Prop
const LOOSE := {
	"stool": "stool", "chair_left": "chair", "chair_right": "chair", "chair_back": "chair", "plant": "plant",
	"trash_can": "trash_can", "corner_flag": "corner_flag",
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
	"picnic_table": {"kinds": ["bottle", "can"], "every": 40.0, "height": 24.0},
	"bricks": {"kinds": ["brick"], "every": 24.0, "height": 31.0},
	"rebar": {"kinds": ["iron_bar"], "every": 30.0, "height": 14.0},
	"wheelbarrow": {"kinds": ["shovel"], "every": 50.0, "height": 24.0},
	"sword_rack": {"kinds": ["bokken"], "every": 50.0, "height": 6.0},
	"tea_table": {"kinds": ["sake"], "every": 124.0, "height": 16.0},
	"workbench": {"kinds": ["wrench"], "every": 100.0, "height": 44.0},
	"ska_stage": {"kinds": ["mic_stand"], "every": 120.0, "height": 22.0},
	"neon_bar": {"kinds": ["glass", "bottle"], "every": 30.0, "height": 38.0},
	"bottling_line": {"kinds": ["bottle"], "every": 20.0, "height": 28.0},
	"whiskey_barrel": {"kinds": ["jug"], "every": 40.0, "height": 53.0},
	"ale_stand": {"kinds": ["bottle", "can"], "every": 22.0, "height": 33.0},
	"cantina": {"kinds": ["glass", "bottle", "clay_pot"], "every": 34.0, "height": 38.0},
	"fiesta_table": {"kinds": ["bottle"], "every": 56.0, "height": 22.0},
}
# De tekeningen voor Style.GRITTY staan in res://gritty/furniture. Van sommige meubels zijn er
# verschillende kleuren (naam met een nummer) of breedtes (naam met de breedte).
const PICTURES := "res://gritty/furniture/"
const PICTURE_SCALE := 1 / 2.6
const PICTURE_WIDTHS := [220, 320]
const COLORED := ["sofa", "beanbag", "car", "bike", "bike_down", "bike_rack", "container", "container_stack", "chopper"]
const LIGHTS := ["lamp_post", "site_light", "paper_lantern", "fire_barrel"]   # hier ligt licht op de grond omheen
const MIRRORED := ["car", "bike", "bike_down", "bike_rack", "bush", "log", "slide", "seesaw", "pond", "rocks", "rubble", "beams",
	"mixer", "wheelbarrow", "digger", "tree", "young_tree",
	"cherry_tree", "chopper", "engine_hoist", "lounger", "palm", "sports_car", "copper_still", "corner_flag", "cactus"]   # staan de ene of de andere kant op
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

## Het meubel is zo groot als de figuurtjes, of piece_scale als die niet 0 is
func _init(kind: String, place: Vector2, unit_scale: float, width := 0.0, piece_scale := 0.0) -> void:
	type = kind
	if piece_scale == 0:
		piece_scale = unit_scale
	_size = SIZES[kind]
	if width > 0:
		_size.x = width
	footprint = Rect2(place - _size * piece_scale / 2, _size * piece_scale)
	# Een eenheid staat met zijn voeten FEET onder zijn positie. Met dezelfde verschuiving
	# hier klopt het wie voor en wie achter het meubel staat.
	position = place - Vector2(0, Figure.FEET * unit_scale)
	scale = Vector2.ONE * piece_scale
	_base = Rect2(Vector2(0, Figure.FEET * unit_scale / piece_scale) - _size / 2, _size)
	_tint = TINTS.pick_random()
	_facing = [-1.0, 1.0].pick_random()
	if STOCK.has(type):
		var goods: Dictionary = STOCK[type]
		var count := maxi(1, int(_size.x / goods.every))
		for i in range(count):
			stock.append({"type": goods.kinds[i % goods.kinds.size()], "x": (i + 0.5) / count})
	if Style.is_gritty():
		_load_picture()

## Waar een patiënt kan liggen, zie Room.beds_in_reach. Met look ligt hij anders dan op een gewoon bed.
func beds() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if type == "bed":
		found.append({"place": footprint.get_center(), "look": {}})
	return found

## Alles wat nodig is om hetzelfde meubel later nog eens neer te zetten, zie BattleRecording
func to_record() -> Dictionary:
	return {"type": type, "place": footprint.get_center(), "width": _size.x, "tint": _tint, "facing": _facing, "scale": scale.x}

static func restore(record: Dictionary, unit_scale: float) -> Furniture:
	if record.has("arena") or record.has("cafe"):   # cafe staat in oudere opnames
		return GangPiece.new(record.get("arena", record.get("cafe")), record.number, unit_scale)
	var piece := Furniture.new(record.type, record.place, unit_scale, record.width, record.get("scale", 0.0))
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

## Of je hier overheen loopt, zie TERRAIN
func is_terrain() -> bool:
	return TERRAIN.has(type)

## Hoeveel hoger de grond op deze plek is door deze heuvel, op het scherm
func height_at(place: Vector2) -> float:
	var away := (place - footprint.get_center()) / (footprint.size / 2)
	if type == "platform":
		return TERRAIN[type] * scale.y if absf(away.x) < 1 and absf(away.y) < 1 else 0.0
	return TERRAIN[type] * scale.y * maxf(0, 1 - away.length_squared())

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
		"grass_hill", "mound", "small_mound", "pit", "platform": _draw_terrain(b)
		"tree", "young_tree", "bush", "hedge", "flower_bed", "log", "pond", "fountain", "statue", "park_bench", "picnic_table", "swing", "slide", "seesaw":
			_draw_park_piece(b)
		"rocks", "rubble", "pipes", "beams", "rebar", "bricks", "mixer", "barrier", "wheelbarrow", "toilet", "digger", "shaft", "site_hut", "site_light":
			_draw_site_piece(b)
		"rose_fountain", "rose_bed", "citrus_pot", "wine_casks", "tiled_fountain", "cactus", "agave_pot", "fiesta_table", "cantina":
			_draw_patio_piece(b)
		"taiko_stage", "koi_pond", "sword_rack", "cherry_tree", "training_dummy", "tea_table", "folding_screen", "paper_lantern":
			_draw_dojo_piece(b)
		"workbench", "bike_lift", "chopper", "tyre_stack", "engine_hoist", "still_row", "copper_still", "mash_tub", "cask_stack", "grain_sacks", "bottling_line", "whiskey_barrel":
			_draw_workshop_piece(b)
		"ska_stage", "amp_stack", "crowd_fence", "merch_stand", "neon_bar", "flamingo", "lounger", "palm", "speedboat", "sports_car", "goal", "dugout", "ale_stand", "corner_flag", "fire_barrel":
			_draw_show_piece(b)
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

# ---------- Park en bouwplot ----------

## Een heuvel of kuil is een stapel ovalen, elk een stukje hoger of lager dan de vorige
func _draw_terrain(b: Rect2) -> void:
	var mid := b.get_center()
	var height: float = TERRAIN[type]
	if type == "platform":
		_block(b, height, height, LIGHT_WOOD, WOOD)
		for i in range(1, 6):
			_pen.draw_line(Vector2(b.position.x, b.position.y - height + b.size.y * i / 6), Vector2(b.end.x, b.position.y - height + b.size.y * i / 6), WOOD, 2)
		for x in [b.position.x + 8, mid.x - 5, b.end.x - 18]:
			_rect(Rect2(x, b.end.y - 8, 10, 7), DARK)
		return
	var color := Color("6fa05a") if type == "grass_hill" else Color("a87f54")
	if height < 0:
		color = Color("7d5a3a")
	_oval(mid, b.size / 2, color)
	const RINGS := 6
	for i in range(1, RINGS + 1):
		var reach := 1.0 - i / (RINGS + 1.0)
		var place := mid - Vector2(0, height * (1 - reach * reach))
		_pen.draw_set_transform(place, 0, Vector2(1, b.size.y / b.size.x))
		_pen.draw_circle(Vector2.ZERO, b.size.x / 2 * reach, color.lightened(i * 0.035) if height > 0 else color.darkened(i * 0.08))
	_pen.draw_set_transform(Vector2.ZERO)
	for i in range(9):   # pollen gras of steentjes
		var spot := Vector2.from_angle(i * 2.4) * sqrt((i + 0.5) / 9) * 0.85
		var place := mid + spot * b.size / 2 - Vector2(0, height * (1 - spot.length_squared()))
		if type == "grass_hill":
			_pen.draw_line(place, place + Vector2(-3, -7), color.darkened(0.3), 2)
			_pen.draw_line(place, place + Vector2(3, -7), color.darkened(0.3), 2)
		else:
			_pen.draw_circle(place, 2.5 + i % 3, color.darkened(0.25))
	if height < 0:
		_pen.draw_set_transform(mid - Vector2(0, height * 0.9), 0, Vector2(1, 0.4))
		_pen.draw_circle(Vector2.ZERO, b.size.x * 0.2, Color("5f7f8f"))
		_pen.draw_set_transform(Vector2.ZERO)

func _draw_park_piece(b: Rect2) -> void:
	var mid := b.get_center()
	var leaf := Color("4f8f55")
	match type:
		"tree", "young_tree":
			var big := type == "tree"
			var top := 78.0 if big else 58.0
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			_rect(Rect2(mid.x - (7.0 if big else 2.5), mid.y - top, 14 if big else 5, top), WOOD)
			var size := 30.0 if big else 14.0
			for spot: Vector2 in [Vector2(-0.8, 0), Vector2(0.8, -0.1), Vector2(0, -0.9), Vector2(0, 0.1)]:
				_oval(mid + Vector2(0, -top) + spot * size, Vector2(size, size * 0.9), leaf.lightened(-spot.y * 0.12))
		"bush":
			for spot: Vector2 in [Vector2(-14, -10), Vector2(14, -10), Vector2(0, -20)]:
				_oval(mid + spot, Vector2(17, 14), leaf.lightened(-spot.y * 0.005))
		"hedge":
			_block(b, 30, 30, leaf.lightened(0.15), leaf)
			for i in range(8):
				_pen.draw_circle(Vector2(b.position.x + 8 + i * 13.5, b.end.y - 10 - i % 3 * 6), 3, leaf.darkened(0.2))
		"flower_bed":
			_oval(mid, b.size / 2, Color("6e5a4a"))
			for i in range(14):
				var spot := Vector2.from_angle(i * 2.4) * sqrt((i + 0.5) / 14) * 0.85 * b.size / 2
				_pen.draw_line(mid + spot, mid + spot - Vector2(0, 9), leaf, 2)
				_oval(mid + spot - Vector2(0, 10), Vector2(3.5, 3), GOODS[i % GOODS.size()])
		"log":
			_rect(Rect2(b.position.x, b.end.y - 18, b.size.x, 18), WOOD)
			_oval(Vector2(b.end.x, b.end.y - 9), Vector2(6, 9), LIGHT_WOOD)
			for y in [6, 12]:
				_pen.draw_line(Vector2(b.position.x + 8, b.end.y - y), Vector2(b.end.x - 16, b.end.y - y), WOOD.darkened(0.3), 1.5)
		"pond":
			_oval(mid, b.size / 2, Color("a5a0b8"))
			_oval(mid + Vector2(0, 2), b.size / 2 - Vector2(8, 6), Color("4f8fb0"))
			for spot: Vector2 in [Vector2(-40, -8), Vector2(30, 14), Vector2(48, -10)]:
				_oval(mid + spot, Vector2(11, 5), leaf)
			for spot: Vector2 in [Vector2(-10, 12), Vector2(6, -14)]:
				_pen.draw_line(mid + spot, mid + spot + Vector2(26, 0), Color(1, 1, 1, 0.5), 2)
		"fountain":
			_oval(mid + Vector2(0, 2), b.size / 2, STEEL)
			_oval(mid - Vector2(0, 10), b.size / 2, Color("b9b4c9"))
			_oval(mid - Vector2(0, 9), b.size / 2 - Vector2(8, 6), Color("4f8fb0"))
			_rect(Rect2(mid.x - 5, mid.y - 50, 10, 42), Color("b9b4c9"))
			_oval(mid - Vector2(0, 50), Vector2(22, 8), Color("b9b4c9"))
			for side: int in [-1, 1]:
				_pen.draw_line(mid + Vector2(0, -62), mid + Vector2(18 * side, -14), Color(0.8, 0.93, 1, 0.8), 3)
		"statue":
			_block(b, 26, 26, Color("b9b4c9"), Color("8d88a0"))
			var bronze := Color("5f8f7f")
			_rect(Rect2(mid.x - 8, mid.y - 62, 16, 38), bronze)
			_rect(Rect2(mid.x + 6, mid.y - 78, 5, 24), bronze)
			_oval(mid - Vector2(0, 70), Vector2(8, 9), bronze)
		"park_bench":
			_legs(b, 14)
			_rect(Rect2(b.position.x, b.position.y - 32, b.size.x, 8), WOOD)
			_rect(Rect2(b.position.x, b.position.y - 21, b.size.x, 6), WOOD)
			_block(b, 16, 5, LIGHT_WOOD, WOOD)
		"picnic_table":
			_block(Rect2(b.position, Vector2(b.size.x, 9)), 13, 4, LIGHT_WOOD, WOOD)
			_legs(b, 14)
			_block(b.grow_individual(-4, -12, -4, -12), 24, 5, LIGHT_WOOD, WOOD)
			_block(Rect2(b.position.x, b.end.y - 9, b.size.x, 9), 13, 4, LIGHT_WOOD, WOOD)
		"swing":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			for x in [b.position.x, b.end.x - 5]:
				_rect(Rect2(x, b.end.y - 86, 5, 86), Color("d8453e"))
			_rect(Rect2(b.position.x, b.end.y - 90, b.size.x, 6), Color("d8453e"))
			for x in [-26, 26]:
				for side in [-8, 8]:
					_pen.draw_line(Vector2(mid.x + x + side, b.end.y - 84), Vector2(mid.x + x + side, b.end.y - 22), DARK, 2)
				_rect(Rect2(mid.x + x - 10, b.end.y - 24, 20, 4), Color("4f86c6"))
		"slide":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			for x in [-50, -34]:
				_rect(Rect2(x, b.end.y - 76, 4, 76), STEEL)
			for y in range(5):
				_rect(Rect2(-48, b.end.y - 12 - y * 12, 14, 2), STEEL)
			_shape([Vector2(-32, b.end.y - 60), Vector2(-20, b.end.y - 60), Vector2(50, b.end.y - 6), Vector2(38, b.end.y)], Color("e9b93a"))
			_pen.draw_set_transform(Vector2.ZERO)
		"seesaw":
			_rect(Rect2(mid.x - 6, b.end.y - 18, 12, 18), DARK)
			_shape([Vector2(b.position.x, mid.y - 4 * _facing - 14), Vector2(b.end.x, mid.y + 4 * _facing - 14), Vector2(b.end.x, mid.y + 4 * _facing - 8), Vector2(b.position.x, mid.y - 4 * _facing - 8)], Color("d8453e"))

func _draw_site_piece(b: Rect2) -> void:
	var mid := b.get_center()
	var concrete := Color("a3a0ad")
	var yellow := Color("f2c23a")
	match type:
		"rocks", "rubble":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			var count := 3 if type == "rocks" else 5
			for i in range(count):
				var size := Vector2(24, 26 if type == "rocks" else 20) * (1.0 - i % 2 * 0.25)
				var place := Vector2(b.position.x + (i + 0.5) * b.size.x / count, b.end.y - i % 2 * 8)
				_shape([place + size * Vector2(-0.6, 0), place + size * Vector2(-0.45, -0.7), place + size * Vector2(0.1, -1), place + size * Vector2(0.6, -0.5), place + size * Vector2(0.5, 0)], concrete.darkened(i % 3 * 0.1))
			if type == "rubble":
				for i in range(4):
					_pen.draw_line(Vector2(mid.x - 24 + i * 15, mid.y - 8), Vector2(mid.x - 32 + i * 20, mid.y - 38 + i % 2 * 8), Color("8a5a45"), 3)
		"pipes":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			for spot: Vector2 in [Vector2(-29, -12), Vector2(0, -12), Vector2(29, -12), Vector2(-14, -36), Vector2(15, -36)]:
				_oval(Vector2(mid.x, b.end.y) + spot, Vector2(14, 13), concrete)
				_oval(Vector2(mid.x, b.end.y) + spot, Vector2(8, 7.5), DARK)
		"beams":
			for i in range(3):
				var beam := Rect2(b.position.x + i * 6, b.position.y, b.size.x - i * 12, b.size.y - i * 3)
				_block(Rect2(beam.position - Vector2(0, i * 9), beam.size), 9, 9, Color("b5533c"), Color("8f4030"))
		"rebar":
			_block(b, 14, 14, concrete, concrete.darkened(0.2))
			for i in range(6):
				var x := b.position.x + 7 + i * 9
				_pen.draw_line(Vector2(x, mid.y - 14), Vector2(x + (i % 3 - 1) * 4, mid.y - 50 + i % 2 * 8), Color("8a5a45"), 3)
		"bricks":
			_block(b, 30, 30, Color("c9664c"), Color("b5533c"))
			for y in range(1, 4):
				_pen.draw_line(Vector2(b.position.x, b.end.y - y * 7.5), Vector2(b.end.x, b.end.y - y * 7.5), Color("8f4030"), 1.5)
		"mixer":
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			for x in [-18, 14]:
				_rect(Rect2(x, b.end.y - 26, 4, 26), STEEL)
			_oval(Vector2(-14, b.end.y - 6), Vector2(8, 8), DARK)
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			_shape([Vector2(-20, b.end.y - 26), Vector2(-14, b.end.y - 48), Vector2(16, b.end.y - 62), Vector2(24, b.end.y - 48), Vector2(8, b.end.y - 22)], Color("e8843a"))
			_pen.draw_set_transform(Vector2.ZERO)
		"barrier":
			for x in [b.position.x + 8, b.end.x - 14]:
				_rect(Rect2(x, b.end.y - 40, 6, 40), STEEL)
			_rect(Rect2(b.position.x, b.end.y - 40, b.size.x, 14), Color.WHITE)
			for i in range(4):
				_pen.draw_rect(Rect2(b.position.x + 2 + i * 20, b.end.y - 40, 10, 14), Color("d8453e"))
		"wheelbarrow":
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			_pen.draw_line(Vector2(-30, b.end.y - 22), Vector2(20, b.end.y - 8), DARK, 4)
			_shape([Vector2(-16, b.end.y - 26), Vector2(22, b.end.y - 26), Vector2(12, b.end.y - 9), Vector2(-8, b.end.y - 9)], Color("5a8a63"))
			_pen.draw_circle(Vector2(20, b.end.y - 6), 8, DARK)
			_pen.draw_set_transform(Vector2.ZERO)
		"toilet":
			_block(b, 72, 72, Color.WHITE, Color("4f86c6"))
			_rect(Rect2(b.position.x + 6, b.end.y - 64, b.size.x - 12, 60), Color("6b9ed6"))
			_pen.draw_circle(Vector2(b.end.x - 11, b.end.y - 34), 2.5, Figure.INK)
		"site_hut":
			_block(b, 58, 58, Color("e8e2cc"), Color("d8d3b8"))
			_rect(Rect2(b.position.x + 10, b.end.y - 48, 22, 46), Color("4f86c6"))
			_rect(Rect2(b.position.x + 46, b.end.y - 46, 58, 24), Color("ffe58a"))
		"shaft":
			_block(b, 4, 4, Color("c9a37a"), Color("8a6a48"))
			_rect(b.grow_individual(-8, -6, -8, -8), Color("221d2a"))
			_pen.draw_rect(Rect2(b.position.x + 10, b.position.y + 8, b.size.x - 20, 12), Color("5a4430"))
			for x in [b.end.x - 34, b.end.x - 20]:
				_rect(Rect2(x, b.position.y - 16, 3, 44), yellow)
			for y in range(4):
				_rect(Rect2(b.end.x - 32, b.position.y - 10 + y * 10, 13, 2), yellow)
		"digger":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			_rect(Rect2(-72, b.end.y - 20, 88, 20), DARK)
			for i in range(5):
				_pen.draw_circle(Vector2(-62 + i * 17, b.end.y - 10), 6, STEEL)
			_rect(Rect2(-74, b.end.y - 54, 60, 32), yellow)
			_rect(Rect2(-14, b.end.y - 80, 30, 58), yellow)
			_rect(Rect2(-9, b.end.y - 75, 20, 26), Color("bfe0ec"))
			_shape([Vector2(14, b.end.y - 42), Vector2(44, b.end.y - 92), Vector2(56, b.end.y - 88), Vector2(24, b.end.y - 34)], yellow)
			_shape([Vector2(46, b.end.y - 92), Vector2(58, b.end.y - 92), Vector2(70, b.end.y - 32), Vector2(62, b.end.y - 30)], yellow)
			_shape([Vector2(52, b.end.y - 32), Vector2(76, b.end.y - 34), Vector2(74, b.end.y - 8), Vector2(54, b.end.y - 6)], STEEL)
			_pen.draw_set_transform(Vector2.ZERO)
		"site_light":
			for side: int in [-1, 1]:
				_pen.draw_line(Vector2(mid.x, mid.y - 40), Vector2(mid.x + 14 * side, b.end.y), Figure.INK, 5)
				_pen.draw_line(Vector2(mid.x, mid.y - 40), Vector2(mid.x + 14 * side, b.end.y), yellow, 2)
			_rect(Rect2(mid.x - 2, mid.y - 104, 4, 100), STEEL)
			for x in [-19, 3]:
				_rect(Rect2(mid.x + x, mid.y - 116, 16, 14), DARK)
				_pen.draw_rect(Rect2(mid.x + x + 2, mid.y - 113, 12, 9), Color("fff3c0"))

## De binnenplaats van de maffia en de patio van de kartels
func _draw_patio_piece(b: Rect2) -> void:
	var mid := b.get_center()
	var leaf := Color("4f8f55")
	match type:
		"rose_fountain", "tiled_fountain":
			var stone := Color("d8c4a0") if type == "rose_fountain" else Color("f0e4cc")
			_oval(mid, b.size / 2, stone.darkened(0.2))
			_pen.draw_rect(Rect2(b.position.x, mid.y - 24, b.size.x, 24), stone.darkened(0.2))
			if type == "tiled_fountain":
				for i in range(9):
					_shape([Vector2(b.position.x + 10 + i * 13, mid.y - 8), Vector2(b.position.x + 16 + i * 13, mid.y), Vector2(b.position.x + 10 + i * 13, mid.y + 8), Vector2(b.position.x + 4 + i * 13, mid.y)], GOODS[1 + i % 2])
			_oval(mid - Vector2(0, 24), b.size / 2, stone)
			_oval(mid - Vector2(0, 24), b.size / 2 - Vector2(8, 6), Color("6fb3cf"))
			_rect(Rect2(mid.x - 5, mid.y - 66, 10, 42), stone)
			_oval(mid - Vector2(0, 66), Vector2(26, 8), stone)
			_oval(mid - Vector2(0, 67), Vector2(20, 5), Color("6fb3cf"))
			if type == "rose_fountain":
				_oval(mid - Vector2(0, 84), Vector2(11, 10), Color("3d2a58"))
				_pen.draw_circle(mid - Vector2(0, 84), 4, Color("8d5fd3"))
		"rose_bed":
			for i in range(9):
				_oval(Vector2(b.position.x + 8 + i * 9.5, b.position.y - 6 - i % 3 * 7), Vector2(9, 8), leaf)
			for i in range(8):
				_oval(Vector2(b.position.x + 10 + i * 10.5, b.position.y - 8 - (i * 2) % 3 * 7), Vector2(5, 5), Color("8d5fd3"))
			_rect(Rect2(b.position.x, b.end.y - 26, b.size.x, 26), Color("d8c4a0"))
		"citrus_pot":
			_rect(Rect2(mid.x - 2, mid.y - 62, 4, 44), WOOD)
			for spot in [Vector2(-10, -62), Vector2(10, -62), Vector2(0, -76)]:
				_oval(mid + spot, Vector2(14, 13), leaf)
			for spot in [Vector2(-12, -60), Vector2(8, -56), Vector2(2, -78), Vector2(14, -68)]:
				_pen.draw_circle(mid + spot, 3, Color("f2c23a"))
			_block(Rect2(mid.x - 12, mid.y - 6, 24, 14), 22, 22, Color("5a4430"), Color("c9774f"))
		"wine_casks":
			_draw_casks(b, 2, 23)
		"cactus":
			var green := Color("5f9a4a")
			for arm in [Rect2(-22, -50, 9, 26), Rect2(13, -62, 9, 28)]:
				_rect(Rect2(mid + arm.position, arm.size), green)
			for y in [-34, -44]:
				_rect(Rect2(mid.x if y == -44 else mid.x - 18, mid.y + y, 18, 9), green)
			_rect(Rect2(mid.x - 7, mid.y - 84, 14, 88), green)
			_oval(mid - Vector2(0, 88), Vector2(5, 4), Color("f0609e"))
		"agave_pot":
			for angle in [-2.7, -2.2, -1.8, -1.35, -0.95, -0.45]:
				var tip := mid + Vector2(cos(angle) * 36, -28 + sin(angle) * 36)
				_shape([mid + Vector2(-5, -22), tip, mid + Vector2(5, -22)], Color("6fae9a"))
			_block(Rect2(mid.x - 19, mid.y - 8, 38, 16), 22, 22, Color("5a4430"), Color("e8843a"))
		"fiesta_table":
			_legs(b, 18)
			_block(b, 22, 7, Color("f0609e"), Color("7a4a32"))
			for i in range(6):
				_pen.draw_rect(Rect2(b.position.x + 2 + i * 19, b.position.y - 21, 9, b.size.y - 1), Color("f2c23a") if i % 2 else Color("4f86c6"))
			for x in [-36, 0, 36]:
				_oval(Vector2(mid.x + x, mid.y - 22), Vector2(9, 5), Color.WHITE)
		"cantina":
			for x in [b.position.x, b.end.x - 9]:
				_rect(Rect2(x, b.end.y - 118, 9, 118), WOOD)
			_block(b.grow_individual(-9, 0, -9, 0), 38, 38, LIGHT_WOOD, WOOD)
			for i in range(int(b.size.x / 24)):
				_pen.draw_circle(Vector2(b.position.x + 22 + i * 24, b.end.y - 20), 5, GOODS[i % 3])
			var strips := int(b.size.x / 16)
			for i in range(strips):
				_rect(Rect2(b.position.x - 4 + i * (b.size.x + 8) / strips, b.end.y - 144, (b.size.x + 8) / strips - 1, 30 + i % 3 * 4), Color("e3c15a") if i % 2 else Color("cfa845"))

## De dojo van de yakuza
func _draw_dojo_piece(b: Rect2) -> void:
	var mid := b.get_center()
	var dark_wood := Color("4a3024")
	var red := Color("a3343a")
	match type:
		"taiko_stage":
			_block(b, 18, 18, Color("8a5a3a"), dark_wood)
			for side in [-1, 1]:
				_rect(Rect2(mid.x + side * 40 - 4, mid.y - 44, 8, 26), dark_wood)
				var stand := Vector2(mid.x + side * (b.size.x / 2 - 20), mid.y - 18)
				_rect(Rect2(stand - Vector2(2, 30), Vector2(4, 30)), DARK)
				_oval(stand - Vector2(0, 36), Vector2(4, 7), Color("ffd070"))
			_oval(mid - Vector2(0, 66), Vector2(46, 46), red)
			_oval(mid - Vector2(0, 66), Vector2(36, 36), Color("f0e4cc"))
			for i in range(3):
				_pen.draw_arc(mid - Vector2(0, 66) + Vector2.from_angle(i * TAU / 3) * 11, 11, i * TAU / 3 - 1.6, i * TAU / 3 + 1.2, 14, Figure.INK, 5)
		"koi_pond":
			_oval(mid, b.size / 2, Color("8d8a96"))
			for i in range(18):
				_oval(mid + Vector2.from_angle(i * TAU / 18) * (b.size / 2 - Vector2(8, 6)), Vector2(10, 7), Color("a3a0ad").darkened(i % 3 * 0.08))
			_oval(mid, b.size / 2 - Vector2(17, 13), Color("4a8ea8"))
			for i in range(5):
				var place := mid + Vector2.from_angle(i * 1.26) * Vector2(30, 13)
				_oval(place, Vector2(9, 4), [Color("e8843a"), Color.WHITE, Color("d8453e")][i % 3])
				_pen.draw_circle(place + Vector2(5, -1), 1.2, Figure.INK)
			for spot in [Vector2(-40, 8), Vector2(38, -10)]:
				_oval(mid + spot, Vector2(8, 4), Color("5f9a4a"))
		"sword_rack":
			for x in [b.position.x + 10, b.end.x - 16]:
				_rect(Rect2(x, b.end.y - 74, 6, 74), dark_wood)
			_rect(Rect2(b.position.x, b.end.y - 6, b.size.x, 6), dark_wood)
			for i in range(4):
				var y := b.end.y - 66 + i * 14
				_rect(Rect2(b.position.x, y, 34, 3), Color("d8c8a0"))
				_rect(Rect2(b.position.x + 36, y, b.size.x - 36, 3.5), red if i % 2 else DARK)
		"cherry_tree":
			_block(b, 18, 18, Color("5a4430"), red)
			_rect(Rect2(mid.x - 5, mid.y - 74, 10, 62), dark_wood)
			for spot in [Vector2(-34, -84), Vector2(34, -88), Vector2(-14, -104), Vector2(16, -110), Vector2(0, -84)]:
				_oval(mid + spot, Vector2(25, 20), Color("f0a0b8"))
			for i in range(14):
				_pen.draw_circle(mid + Vector2(fmod(i * 37.0, 100) - 50, -76 - fmod(i * 23.0, 44)), 2.5, Color("ffd6e2") if i % 2 else Color("d8708e"))
		"training_dummy":
			_rect(Rect2(b.position.x, mid.y - 2, b.size.x, 7), dark_wood)
			_rect(Rect2(mid.x - 4, mid.y - 80, 8, 80), WOOD)
			_rect(Rect2(mid.x - 34, mid.y - 60, 68, 6), WOOD)
			_oval(mid - Vector2(0, 48), Vector2(18, 23), Color("d8c08a"))
			_oval(mid - Vector2(0, 80), Vector2(12, 13), Color("d8c08a"))
			_rect(Rect2(mid.x - 12, mid.y - 85, 24, 5), Color("d8453e"))
		"tea_table":
			for side in [-1, 1]:
				_oval(Vector2(mid.x + side * 50, mid.y - 2), Vector2(16, 9), red)
			_block(b.grow_individual(-24, 0, -24, 0), 14, 14, Color("7a4a32"), Color("5c3626"))
			for x in [-24, 24]:
				_rect(Rect2(mid.x + x - 3, mid.y - 20, 6, 6), Color.WHITE)
		"folding_screen":
			for i in range(4):
				_rect(Rect2(b.position.x + i * 31, b.end.y - 84 + i % 2 * 5, 31, 80), Color("f0d79a") if i % 2 else Color("e3c680"))
			_pen.draw_polyline([Vector2(b.position.x + 10, b.end.y - 34), Vector2(mid.x - 16, b.end.y - 58), Vector2(mid.x + 18, b.end.y - 44), Vector2(b.end.x - 10, b.end.y - 66)], dark_wood, 4)
			for i in range(10):
				_pen.draw_circle(Vector2(b.position.x + 14 + i * 11, b.end.y - 50 + (i * 7) % 20 - 10), 3.5, Color("d8453e"))
		"paper_lantern":
			_rect(Rect2(mid.x - 13, mid.y - 56, 26, 50), Color("ffe0a0"))
			_pen.draw_rect(Rect2(mid.x - 1, mid.y - 56, 2, 50), dark_wood)
			for y in [-60, -40, -23, -8]:
				_rect(Rect2(mid.x - 14, mid.y + y, 28, 3), dark_wood)

## De garage van de bikers en de stokerij van de Ieren
func _draw_workshop_piece(b: Rect2) -> void:
	var mid := b.get_center()
	var copper := Color("cf7a42")
	match type:
		"workbench":
			_block(b, 44, 44, LIGHT_WOOD, WOOD)
			for i in range(int(b.size.x / 56)):
				_rect(Rect2(b.position.x + 10 + i * 56, b.end.y - 36, 42, 26), DARK)
				_pen.draw_rect(Rect2(b.position.x + 25 + i * 56, b.end.y - 31, 12, 3), Prop.METAL)
			_rect(Rect2(mid.x - b.size.x * 0.32 - 26, mid.y - 72, 52, 30), Color("d8453e"))
			_oval(Vector2(mid.x + 10, mid.y - 50), Vector2(26, 15), STEEL)
			for x in [0, 22]:
				_oval(Vector2(mid.x + x, mid.y - 64), Vector2(9, 11), Prop.METAL)
		"bike_lift":
			_rect(Rect2(b.position.x, b.end.y - 6, b.size.x, 6), DARK)
			for side: int in [-1, 1]:
				_pen.draw_line(Vector2(mid.x - side * 36, b.end.y - 6), Vector2(mid.x + side * 24, b.end.y - 40), Figure.INK, 8)
				_pen.draw_line(Vector2(mid.x - side * 36, b.end.y - 6), Vector2(mid.x + side * 24, b.end.y - 40), Prop.METAL, 5)
			_rect(Rect2(b.position.x, b.end.y - 48, b.size.x, 8), Color("d8453e"))
			_draw_chopper(Vector2(mid.x, b.end.y - 48), 0.75, Color("28b3c4"))
		"chopper":
			_draw_chopper(Vector2(mid.x, b.end.y), 1.0, _tint)
		"tyre_stack":
			for i in range(3):
				_oval(mid - Vector2(0, 2 + i * 14), Vector2(25, 10), DARK)
				_rect(Rect2(mid.x - 25, mid.y - 12 - i * 14, 50, 10), DARK)
				_oval(mid - Vector2(0, 14 + i * 14), Vector2(25, 9), Color("4b5262"))
			_oval(mid - Vector2(0, 42), Vector2(12, 4), Figure.INK)
		"engine_hoist":
			var yellow := Color("f2c23a")
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			_rect(Rect2(-50, b.end.y - 8, 100, 7), yellow)
			_rect(Rect2(32, b.end.y - 118, 9, 112), yellow)
			_shape([Vector2(40, b.end.y - 118), Vector2(38, b.end.y - 108), Vector2(-26, b.end.y - 94), Vector2(-28, b.end.y - 103)], yellow)
			_pen.draw_line(Vector2(-24, b.end.y - 96), Vector2(-24, b.end.y - 64), Figure.INK, 4)
			_rect(Rect2(-46, b.end.y - 64, 44, 34), STEEL)
			for x in [-43, -29, -15]:
				_rect(Rect2(x, b.end.y - 71, 10, 7), Prop.METAL)
			_pen.draw_circle(Vector2(-24, b.end.y - 44), 9, DARK)
			_pen.draw_set_transform(Vector2.ZERO)
		"still_row":
			var count := 3 if b.size.x > 265 else 2
			for i in range(count):
				_draw_still(Vector2(b.position.x + (i + 0.42) * b.size.x / count, b.end.y), copper)
		"copper_still":
			_draw_still(Vector2(mid.x - 6, b.end.y), copper)
		"mash_tub":
			_shape([Vector2(b.position.x, mid.y - 24), Vector2(b.end.x, mid.y - 24), Vector2(b.end.x - 8, b.end.y), Vector2(b.position.x + 8, b.end.y)], WOOD)
			_pen.draw_rect(Rect2(b.position.x + 3, mid.y - 12, b.size.x - 6, 5), DARK)
			_oval(mid - Vector2(0, 24), Vector2(b.size.x / 2, 15), WOOD)
			_oval(mid - Vector2(0, 24), Vector2(b.size.x / 2 - 7, 11), Color("e3c15a"))
			_pen.draw_line(mid + Vector2(14, -22), mid + Vector2(38, -66), Figure.INK, 7)
			_pen.draw_line(mid + Vector2(14, -22), mid + Vector2(38, -66), LIGHT_WOOD, 4)
		"cask_stack":
			_draw_casks(b, 3, 19)
		"grain_sacks":
			for spot in [Vector2(-27, 0), Vector2(27, 0), Vector2(0, -28)]:
				_oval(mid + spot - Vector2(0, 6), Vector2(27, 16), Color("d8bf90"))
				_pen.draw_line(mid + spot + Vector2(-10, -13), mid + spot + Vector2(12, -12), Color("a88a5c"), 2.5)
		"bottling_line":
			_legs(b, 22)
			_block(b, 28, 9, DARK, WOOD)
			for i in range(8):
				_pen.draw_circle(Vector2(b.position.x + 9 + i * 14, b.end.y - 23), 2.6, Prop.METAL)
		"whiskey_barrel":
			_shape([Vector2(mid.x - 15, mid.y - 46), Vector2(mid.x + 15, mid.y - 46), Vector2(mid.x + 20, mid.y - 20), Vector2(mid.x + 15, b.end.y), Vector2(mid.x - 15, b.end.y), Vector2(mid.x - 20, mid.y - 20)], WOOD)
			for y in [-36, -8]:
				_pen.draw_rect(Rect2(mid.x - 17, mid.y + y, 34, 5), DARK)
			_oval(mid - Vector2(0, 46), Vector2(15, 6), LIGHT_WOOD)

## Vaten op hun kant, met een laag erbovenop
func _draw_casks(b: Rect2, count: int, radius: float) -> void:
	var from := b.get_center().x - (count - 1) * radius
	for i in range(count * 2 - 1):
		var on_top := i >= count
		var center := Vector2(from + (i - count + 0.5 if on_top else float(i)) * radius * 2, b.end.y - radius - (radius * 1.73 if on_top else 0.0))
		_oval(center, Vector2.ONE * radius, WOOD)
		_pen.draw_arc(center, radius * 0.76, 0, TAU, 20, Color("5c3626"), 2.5)
		_pen.draw_circle(center, 2.5, Figure.GOLD)

func _draw_still(foot: Vector2, copper: Color) -> void:
	_rect(Rect2(foot - Vector2(34, 18), Vector2(68, 18)), Color("a35a45"))
	_oval(foot - Vector2(0, 8), Vector2(10, 6), Color("f2913d"))
	_shape([foot + Vector2(-33, -19), foot + Vector2(-37, -50), foot + Vector2(-26, -72), foot + Vector2(-8, -82), foot + Vector2(-5, -108), foot + Vector2(5, -108), foot + Vector2(8, -82), foot + Vector2(26, -72), foot + Vector2(37, -50), foot + Vector2(33, -19)], copper)
	for width in [[9.0, Figure.INK], [6.0, copper]]:
		_pen.draw_polyline([foot + Vector2(0, -108), foot + Vector2(7, -122), foot + Vector2(48, -92), foot + Vector2(50, -8)], width[1], width[0])
	_oval(foot + Vector2(12, -44), Vector2(7, 7), Color.WHITE)

func _draw_chopper(foot: Vector2, size: float, color: Color) -> void:
	_pen.draw_set_transform(foot, 0, Vector2(_facing if type == "chopper" else 1.0, 1) * size)
	for x in [-32, 36]:
		_pen.draw_circle(Vector2(x, -14), 16, Figure.INK)
		_pen.draw_circle(Vector2(x, -14), 9, Prop.METAL)
		_pen.draw_circle(Vector2(x, -14), 6, DARK)
	_pen.draw_polyline([Vector2(36, -14), Vector2(18, -48), Vector2(10, -60), Vector2(0, -58)], Figure.INK, 6)
	_pen.draw_polyline([Vector2(36, -14), Vector2(18, -48), Vector2(10, -60), Vector2(0, -58)], Prop.METAL, 3)
	_rect(Rect2(-18, -26, 32, 16), STEEL)
	_rect(Rect2(-36, -34, 28, 6), DARK)
	_shape([Vector2(-8, -32), Vector2(16, -44), Vector2(20, -36), Vector2(10, -28)], color)
	_pen.draw_set_transform(Vector2.ZERO)

## Het podium van de skins, het terras van Miami en het voetbalveld van de hooligans
func _draw_show_piece(b: Rect2) -> void:
	var mid := b.get_center()
	var pink := Color("f07aa8")
	var teal := Color("36b8b0")
	var orange := Color("ee9a2b")
	match type:
		"ska_stage":
			_block(b, 23, 23, WOOD, DARK)
			var tile := b.size.x / roundf(b.size.x / 20)
			for i in range(roundi(b.size.x / tile)):
				_pen.draw_rect(Rect2(b.position.x + i * tile, b.end.y - 22 + i % 2 * 10, tile, 10), Color.WHITE)
			var floor_at := Vector2(mid.x, mid.y - 20)
			for side in [-1, 1]:
				_rect(Rect2(floor_at.x + side * 40 - 14, floor_at.y - 20, 28, 18), Color("d8453e"))
				_oval(floor_at + Vector2(side * 40, -20), Vector2(14, 6), Color.WHITE)
				_rect(Rect2(floor_at.x + side * 57 - 1, floor_at.y - 52, 2, 52), DARK)
				_oval(floor_at + Vector2(side * 57, -53), Vector2(19, 4), Figure.GOLD)
			_oval(floor_at - Vector2(0, 22), Vector2(28, 28), Color("6cb644"))
			_oval(floor_at - Vector2(0, 22), Vector2(20, 20), Color.WHITE)
			_pen.draw_set_transform(floor_at + Vector2(-b.size.x * 0.4, -36), PI / 2 - 0.25, Vector2.ONE * 1.5)
			Prop.draw_prop(_pen, "guitar")
			_pen.draw_set_transform(Vector2.ZERO)
		"amp_stack":
			for y in [0, 50]:
				_rect(Rect2(b.position.x, b.end.y - 50 - y, b.size.x, 50), DARK)
				_oval(Vector2(mid.x, b.end.y - 25 - y), Vector2(18, 18), Color("4b5262"))
				_oval(Vector2(mid.x, b.end.y - 25 - y), Vector2(6, 6), Color("6cb644"))
		"crowd_fence":
			for y in [-48, -12]:
				_rect(Rect2(b.position.x, b.end.y + y, b.size.x, 4), Prop.METAL)
			for i in range(9):
				_rect(Rect2(b.position.x + i * (b.size.x - 4) / 8, b.end.y - 48, 3 if i % 8 else 4, 38 if i % 8 else 48), Prop.METAL)
		"merch_stand":
			_block(b, 38, 38, Color("4c5a48"), DARK)
			for i in range(6):
				_pen.draw_rect(Rect2(b.position.x + i * 12, b.end.y - 10, 6, 8), Color.WHITE)
			_rect(Rect2(b.position.x + 8, b.end.y - 32, b.size.x - 16, 16), Color("6cb644"))
			_rect(Rect2(mid.x + 8, mid.y - 60, 18, 22), Color.WHITE)
			_rect(Rect2(mid.x - 24, mid.y - 56, 9, 18), Color("a3343a"))
			_rect(Rect2(mid.x - 24, mid.y - 44, 18, 7), Color("a3343a"))
		"neon_bar":
			_block(b, 38, 38, Color("7a3a78"), Color("4a1f52"))
			for i in range(2):
				_pen.draw_line(Vector2(b.position.x + 6, b.end.y - 28 + i * 18), Vector2(b.end.x - 6, b.end.y - 28 + i * 18), [pink, Color("6fe0d6")][i], 4)
		"flamingo":
			_oval(mid, b.size / 2, teal.darkened(0.2))
			_oval(mid - Vector2(0, 9), b.size / 2, teal)
			_oval(mid - Vector2(0, 9), b.size / 2 - Vector2(10, 5), Color("f4e4e0"))
			_rect(Rect2(mid.x - 4, mid.y - 54, 4, 46), pink)
			_pen.draw_polyline([mid + Vector2(8, -54), mid + Vector2(18, -36), mid + Vector2(6, -28)], Figure.INK, 7)
			_pen.draw_polyline([mid + Vector2(8, -54), mid + Vector2(18, -36), mid + Vector2(6, -28)], pink, 4)
			var neck: Array[Vector2] = [mid + Vector2(-20, -64), mid + Vector2(-34, -78), mid + Vector2(-22, -94), mid + Vector2(-26, -112)]
			_pen.draw_polyline(neck, Figure.INK, 14)
			_oval(mid - Vector2(0, 62), Vector2(30, 16), pink)
			_shape([mid + Vector2(18, -70), mid + Vector2(48, -66), mid + Vector2(24, -56)], Color("d85a8c"))
			_pen.draw_polyline(neck, pink, 10)
			_oval(mid + Vector2(-28, -114), Vector2(11, 9), pink)
			_shape([mid + Vector2(-37, -117), mid + Vector2(-50, -108), mid + Vector2(-44, -101), mid + Vector2(-35, -109)], Color.WHITE)
			_pen.draw_circle(mid + Vector2(-30, -116), 2, Figure.INK)
		"lounger":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			_rect(Rect2(-28, b.end.y - 126, 4, 114), Color.WHITE)
			for i in range(6):
				_shape([Vector2(-26, b.end.y - 146), Vector2(-74 + i * 16, b.end.y - 108), Vector2(-58 + i * 16, b.end.y - 108)], pink if i % 2 else Color.WHITE)
			for x in [-46, -8, 34]:
				_rect(Rect2(x, b.end.y - 14, 4, 14), Color.WHITE)
			_shape([Vector2(-54, b.end.y - 24), Vector2(18, b.end.y - 24), Vector2(52, b.end.y - 60), Vector2(42, b.end.y - 66), Vector2(12, b.end.y - 34), Vector2(-54, b.end.y - 34)], teal)
			_pen.draw_set_transform(Vector2.ZERO)
		"palm":
			_pen.draw_set_transform(mid, 0, Vector2(_facing, 1))
			_shape([Vector2(-7, 4), Vector2(2, -72), Vector2(8, -122), Vector2(15, -122), Vector2(11, -70), Vector2(8, 4)], WOOD)
			for angle in [-2.9, -2.3, -1.6, -0.8, -0.2]:
				var tip := Vector2(11 + cos(angle) * 58, -110 + sin(angle) * 26)
				_shape([Vector2(11, -122), Vector2(11, -122).lerp(tip, 0.5) - Vector2(0, 18), tip, Vector2(11, -122).lerp(tip, 0.5) - Vector2(0, 4)], Color("4f8f55"))
			for x in [7, 15]:
				_oval(Vector2(x, -116), Vector2(4, 4), Color("6e4a2e"))
			_pen.draw_set_transform(Vector2.ZERO)
		"speedboat":
			_rect(Rect2(b.position.x + 8, b.end.y - 14, b.size.x - 12, 4), STEEL)
			for x in [-34, -12]:
				_oval(Vector2(mid.x + x, b.end.y - 8), Vector2(9, 9), DARK)
			_shape([Vector2(b.position.x + 4, b.end.y - 44), Vector2(mid.x + 28, b.end.y - 45), Vector2(b.end.x, b.end.y - 51), Vector2(b.end.x - 24, b.end.y - 22), Vector2(mid.x + 28, b.end.y - 14), Vector2(b.position.x + 12, b.end.y - 14)], Color.WHITE)
			_shape([Vector2(b.position.x + 6, b.end.y - 36), Vector2(b.end.x - 9, b.end.y - 41), Vector2(b.end.x - 17, b.end.y - 31), Vector2(b.position.x + 8, b.end.y - 27)], pink)
			_shape([Vector2(mid.x - 8, b.end.y - 45), Vector2(mid.x + 6, b.end.y - 61), Vector2(mid.x + 30, b.end.y - 46)], Color("3a6ea8"))
			_rect(Rect2(b.position.x - 4, b.end.y - 49, 11, 25), DARK)
		"sports_car":
			_pen.draw_rect(b, Color(0, 0, 0, 0.18))
			_pen.draw_set_transform(Vector2(mid.x, 0), 0, Vector2(_facing, 1))
			_shape([Vector2(-72, b.end.y - 12), Vector2(-74, b.end.y - 30), Vector2(-48, b.end.y - 35), Vector2(-22, b.end.y - 52), Vector2(13, b.end.y - 52), Vector2(34, b.end.y - 35), Vector2(70, b.end.y - 27), Vector2(74, b.end.y - 12)], Color("f2c23a"))
			_shape([Vector2(-36, b.end.y - 35), Vector2(-18, b.end.y - 48), Vector2(11, b.end.y - 48), Vector2(26, b.end.y - 35)], Color("3a6ea8"))
			_rect(Rect2(-76, b.end.y - 42, 20, 4), DARK)
			for x in [-45, 47]:
				_pen.draw_circle(Vector2(x, b.end.y - 11), 14, Figure.INK)
				_pen.draw_circle(Vector2(x, b.end.y - 11), 8, Color.WHITE)
			_pen.draw_set_transform(Vector2.ZERO)
		"goal":
			for i in range(int(b.size.x / 12)):
				_pen.draw_line(Vector2(b.position.x + i * 12, b.end.y - 80), Vector2(lerpf(b.position.x + i * 12, mid.x, 0.12), b.end.y - 16), Color(1, 1, 1, 0.55), 1.5)
			for i in range(6):
				_pen.draw_line(Vector2(b.position.x + i * 2, b.end.y - 78 + i * 12), Vector2(b.end.x - i * 2, b.end.y - 78 + i * 12), Color(1, 1, 1, 0.55), 1.5)
			for x in [b.position.x, b.end.x - 8]:
				_rect(Rect2(x, b.end.y - 82, 8, 82), Color.WHITE)
			_rect(Rect2(b.position.x, b.end.y - 86, b.size.x, 8), Color.WHITE)
		"dugout":
			_rect(Rect2(b.position.x + 4, b.end.y - 50, b.size.x - 8, 48), Color("35465a"))
			for i in range(4):
				_rect(Rect2(b.position.x + 12 + i * 25, b.end.y - 28, 19, 20), orange)
			for x in [b.position.x, b.end.x - 5]:
				_rect(Rect2(x, b.end.y - 52, 5, 52), Color.WHITE)
			_rect(Rect2(b.position.x - 2, b.end.y - 62, b.size.x + 4, 13), orange)
		"ale_stand":
			_block(b, 33, 33, orange, Color("d2703a"))
			_oval(Vector2(mid.x, b.end.y - 16), Vector2(10, 10), Color("f0e4cc"))
			_rect(Rect2(mid.x - 5, b.end.y - 22, 8, 12), Color("e9b93a"))
		"corner_flag":
			_rect(Rect2(mid.x - 1.5, mid.y - 54, 3, 56), Color.WHITE)
			_shape([Vector2(mid.x + 2, mid.y - 54), Vector2(mid.x + 28 * _facing, mid.y - 45), Vector2(mid.x + 2, mid.y - 36)], orange)
		"fire_barrel":
			_rect(Rect2(mid.x - 16, mid.y - 38, 32, 42), STEEL)
			for y in [-28, -12]:
				_pen.draw_rect(Rect2(mid.x - 16, mid.y + y, 32, 3), DARK)
			_oval(mid - Vector2(0, 38), Vector2(16, 6), DARK)
			_shape([mid + Vector2(-12, -38), mid + Vector2(-13, -56), mid + Vector2(-4, -50), mid + Vector2(1, -70), mid + Vector2(6, -52), mid + Vector2(13, -58), mid + Vector2(12, -38)], Color("f2913d"))
			_shape([mid + Vector2(-5, -38), mid + Vector2(0, -52), mid + Vector2(6, -38)], Color("ffe58a"))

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
