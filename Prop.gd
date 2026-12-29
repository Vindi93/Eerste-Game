class_name Prop
extends Node2D

## Een voorwerp dat in een gevecht op de grond ligt. Troepen rapen het op om mee te gooien
## of te slaan. Een nieuw voorwerp toevoegen: zet het in INFO en PLACES en teken het in draw_prop().
## Ook meubels leveren voorwerpen op, zie LOOSE en STOCK in Furniture.

# throw = kracht van de worp. strength = extra kracht bij elke klap.
#   Heeft een voorwerp allebei, dan kiest iemand bij het oppakken wat hij ermee doet.
# hits = na zoveel worpen of klappen is het kapot (standaard 1). Tot dan blijft het na een worp liggen.
# shards = kleur van de scherven als het breekt (hoeft niet)
# leaves = [voorwerp, kans]: wat er overblijft als het breekt (hoeft niet)
# keeps = wie ermee sloeg, houdt dat overblijfsel in de hand. Anders valt het op de grond.
const INFO := {
	"plate": {"name": "Weight plate", "throw": 18, "hits": 2},
	"barbell": {"name": "Barbell", "strength": 10, "hits": 5},
	"medicine": {"name": "Medicine bottle", "throw": 11, "shards": Color("f2913d")},
	"drip_stand": {"name": "Drip stand", "strength": 7, "hits": 5},
	"basketball": {"name": "Basketball", "throw": 9, "hits": 4},
	"skateboard": {"name": "Skateboard", "strength": 8, "hits": 4, "shards": Color("d9485f")},
	"bottle": {"name": "Bottle", "throw": 13, "strength": 5, "hits": 1, "shards": GLASS_GREEN,
		"leaves": ["broken_bottle", 0.7], "keeps": true},
	"broken_bottle": {"name": "Broken bottle", "strength": 6, "hits": 4, "shards": GLASS_GREEN},
	"glass": {"name": "Glass", "throw": 11, "shards": Color("d5ecf2")},
	"chair": {"name": "Chair", "throw": 15, "strength": 9, "hits": 3, "shards": WOOD, "leaves": ["sharp_stick", 0.5]},
	"can": {"name": "Can", "throw": 11, "hits": 2},
	"broom": {"name": "Broom", "strength": 5, "hits": 4, "shards": WOOD, "leaves": ["sharp_stick", 0.5]},
	"vase": {"name": "Vase", "throw": 15, "shards": Color("4f86c6")},
	"golf_club": {"name": "Golf club", "strength": 9, "hits": 5},
	"stool": {"name": "Bar stool", "throw": 16, "strength": 9, "hits": 3, "shards": WOOD, "leaves": ["sharp_stick", 0.6]},
	"sharp_stick": {"name": "Sharp stick", "strength": 8, "hits": 4, "shards": WOOD},
	"plant": {"name": "Plant pot", "throw": 16, "shards": Color("c9774f")},
	"brick": {"name": "Brick", "throw": 14, "hits": 2, "shards": Color("b5533c")},
	"stone": {"name": "Stone", "throw": 12, "hits": 3},
	"trash_can": {"name": "Trash can", "throw": 17, "strength": 7, "hits": 3},
	"wrench": {"name": "Wrench", "throw": 15, "hits": 2},
	"crowbar": {"name": "Crowbar", "strength": 9, "hits": 6},
	"chips": {"name": "Poker chips", "throw": 10},
	"pipe": {"name": "Pipe", "strength": 7, "hits": 6},
	"iron_bar": {"name": "Iron bar", "strength": 10, "hits": 8},
	"shovel": {"name": "Shovel", "strength": 9, "hits": 4, "shards": WOOD, "leaves": ["sharp_stick", 0.5]},
	"branch": {"name": "Branch", "strength": 6, "hits": 3, "shards": WOOD, "leaves": ["sharp_stick", 0.5]},
	"candelabra": {"name": "Candelabra", "strength": 8, "hits": 5},
	"bokken": {"name": "Wooden sword", "strength": 9, "hits": 4, "shards": WOOD, "leaves": ["sharp_stick", 0.5]},
	"shuriken": {"name": "Throwing star", "throw": 14, "hits": 3},
	"sake": {"name": "Sake bottle", "throw": 12, "shards": Color("e8e0d0")},
	"tyre": {"name": "Tyre", "throw": 16, "hits": 3},
	"chain": {"name": "Chain", "strength": 9, "hits": 6},
	"guitar": {"name": "Guitar", "strength": 11, "hits": 2, "shards": Color("c2473f"), "leaves": ["sharp_stick", 0.5]},
	"mic_stand": {"name": "Mic stand", "strength": 8, "hits": 5},
	"cymbal": {"name": "Cymbal", "throw": 15, "hits": 3},
	"coconut": {"name": "Coconut", "throw": 14, "hits": 2, "shards": Color("8a5a3a")},
	"garden_flamingo": {"name": "Garden flamingo", "strength": 7, "hits": 3, "shards": Color("f07aa8")},
	"paddle": {"name": "Paddle", "strength": 9, "hits": 4, "shards": WOOD, "leaves": ["sharp_stick", 0.5]},
	"jug": {"name": "Whiskey jug", "throw": 15, "shards": Color("a08058")},
	"keg": {"name": "Keg", "throw": 18, "hits": 2, "shards": WOOD},
	"football": {"name": "Football", "throw": 11, "hits": 5},
	"corner_flag": {"name": "Corner flag", "strength": 7, "hits": 4, "shards": Color.WHITE, "leaves": ["sharp_stick", 0.5]},
	"maracas": {"name": "Maracas", "throw": 11, "strength": 5, "hits": 3, "shards": Color("e9b93a")},
	"clay_pot": {"name": "Clay pot", "throw": 15, "shards": Color("c9774f")},
	"pinata": {"name": "Piñata", "throw": 13, "hits": 2, "shards": Color("f0609e")},
}

# Wat er waar op de vloer ligt. Zie Outside voor de plekken buiten.
const PLACES := {
	Outside.STREET: ["stone", "bottle", "brick", "pipe"],
	Outside.PARK: ["branch", "stone", "bottle", "can"],
	Building.PLOT: ["iron_bar", "brick", "stone", "shovel", "pipe"],
	Building.VILLA: ["vase", "golf_club", "glass"],
	HomeArena.MAFIA: ["candelabra", "vase", "golf_club"],
	HomeArena.YAKUZA: ["bokken", "shuriken", "sake"],
	HomeArena.BIKERS: ["wrench", "chain", "tyre"],
	HomeArena.SKINHEADS: ["guitar", "cymbal", "mic_stand", "bottle"],
	HomeArena.MIAMI: ["garden_flamingo", "coconut", "paddle"],
	HomeArena.IRISH: ["jug", "keg", "bottle", "pipe"],
	HomeArena.HOOLIGANS: ["football", "corner_flag", "can", "brick"],
	HomeArena.CARTELS: ["maracas", "clay_pot", "pinata", "bottle"],
	Building.GYM: ["plate", "barbell"],
	Building.HOSPITAL: ["medicine", "drip_stand"],
	Building.YOUTH_CENTER: ["basketball", "skateboard", "can"],
	Building.CAFE: ["bottle", "chair", "glass", "stool"],
	Building.SHOP: ["can", "broom", "bottle"],
	Building.NIGHTCLUB: ["bottle", "stool", "glass"],
	Building.HARBOR: ["wrench", "crowbar"],
	Building.CASINO: ["chips", "stool", "glass"],
}

const METAL := Color("c3cad3")
const WOOD := Color("b07a45")
const GLASS_GREEN := Color("4f9a5b")
const SEAT := Color("c2473f")   # bekleding van een barkruk

var type: String
var hits_left := 0
var claimed_by: Unit = null   # wie ernaar op weg is
var home: Furniture = null    # het meubel waar het nog op staat, of dat het zelf is
var spot := 0.0               # waar op dat meubel
var lift := 0.0:              # zoveel hoger is de grond eronder, in de schaal van het voorwerp
	set(value):
		if value != lift:
			lift = value
			queue_redraw()
var number := 0               # vast nummer binnen dit gevecht, voor de opname

## Wat er op deze plek op de vloer ligt. In elke GangArena van hetzelfde gebouw is dat hetzelfde.
static func kinds_at(place: String) -> Array:
	return PLACES[GangArena.building_of(place)]

func _init(prop_type: String) -> void:
	type = prop_type
	hits_left = INFO[type].get("hits", 1)

func _draw() -> void:
	draw_set_transform(Vector2(0, -lift))
	if Style.is_gritty():
		GrittyLook.draw_prop(self, type)
		return
	var pen := Pen.new()
	draw_prop(pen, type)
	pen.flush(self)

static func title(prop_type: String) -> String:
	return INFO[prop_type].name

static func is_throwable(prop_type: String) -> bool:
	return INFO[prop_type].has("throw")

static func is_swingable(prop_type: String) -> bool:
	return INFO[prop_type].has("strength")

## Tekent het voorwerp in de huidige stand van pen. De hand zit op (0, 0) en het voorwerp
## steekt naar rechts uit, hoogstens 30 lang.
static func draw_prop(pen: Pen, prop_type: String) -> void:
	match prop_type:
		"plate":
			_disc(pen, Vector2(5, 0), 9, Color("4b5262"))
			pen.draw_arc(Vector2(5, 0), 5.5, 0, TAU, 16, Color("8b94a5"), 1.5)
			pen.draw_circle(Vector2(5, 0), 2, Figure.INK)
		"barbell":
			_bar(pen, -6, 28, 3, METAL)
			for x in [-5, 22]:
				_box(pen, Rect2(x, -7, 5, 14), Color("4b5262"))
		"medicine":
			_box(pen, Rect2(-3, -4, 10, 8), Color("f2913d"))
			_box(pen, Rect2(7, -3, 3, 6), Color.WHITE)
		"drip_stand":
			_bar(pen, -6, 28, 2.4, METAL)
			_box(pen, Rect2(20, 2, 7, 9), Color("bfe6f5"))
			pen.draw_line(Vector2(28, -6), Vector2(28, 6), Figure.INK, 2.5)
		"basketball":
			_disc(pen, Vector2(5, 0), 8, Color("e8843a"))
			pen.draw_line(Vector2(-3, 0), Vector2(13, 0), Figure.INK, 1.2)
			pen.draw_line(Vector2(5, -8), Vector2(5, 8), Figure.INK, 1.2)
		"skateboard":
			_bar(pen, -3, 27, 5, Color("d9485f"))
			for x in [3, 20]:
				_disc(pen, Vector2(x, 5), 2.4, Color.WHITE)
		"bottle":
			_box(pen, Rect2(4, -3.5, 12, 7), GLASS_GREEN)
			_box(pen, Rect2(-3, -1.6, 7, 3.2), GLASS_GREEN)
		"broken_bottle":
			_shape(pen, [Vector2(4, -3.5), Vector2(15, -5), Vector2(11, -1.5), Vector2(17, 0.5), Vector2(11, 2), Vector2(14, 5), Vector2(4, 3.5)], GLASS_GREEN)
			_box(pen, Rect2(-3, -1.6, 7, 3.2), GLASS_GREEN)
		"glass":
			_box(pen, Rect2(-3, -4, 9, 8), Color("e9b93a"))
			_box(pen, Rect2(6, -4, 3, 8), Color.WHITE)
		"sharp_stick":
			_shape(pen, [Vector2(-5, -1.8), Vector2(17, -2.2), Vector2(27, 1), Vector2(16, 2), Vector2(-5, 1.8)], WOOD)
		"plant":
			for leaf in [Vector2(13, -6), Vector2(18, 0), Vector2(13, 6)]:
				_disc(pen, leaf, 5.5, Color("4f8f55"))
			_box(pen, Rect2(-3, -6, 11, 12), Color("c9774f"))
		"chair":
			_bar(pen, -2, 26, 2.8, WOOD)
			_box(pen, Rect2(11, -9, 4, 18), WOOD)
			pen.draw_line(Vector2(15, -8), Vector2(26, -8), Figure.INK, 4)
			pen.draw_line(Vector2(15, -8), Vector2(25, -8), WOOD, 2)
		"can":
			_box(pen, Rect2(-1, -4.5, 12, 9), Color("d2453c"))
			pen.draw_rect(Rect2(3, -4.5, 4, 9), Color.WHITE)
		"broom":
			_bar(pen, -6, 22, 2.4, WOOD)
			_box(pen, Rect2(21, -7, 7, 14), Color("e3c15a"))
		"vase":
			_disc(pen, Vector2(7, 0), 6.5, Color("4f86c6"))
			_box(pen, Rect2(-3, -3, 5, 6), Color("4f86c6"))
			pen.draw_line(Vector2(7, -6), Vector2(7, 6), Color.WHITE, 2)
		"golf_club":
			_bar(pen, -4, 26, 2.2, METAL)
			_box(pen, Rect2(23, -1, 5, 8), Color("4b5262"))
		"stool":
			_bar(pen, -2, 20, 3, WOOD)
			_box(pen, Rect2(20, -8, 5, 16), SEAT)
		"stone":
			_shape(pen, [Vector2(-3, 2), Vector2(-1, -4), Vector2(5, -6), Vector2(11, -2), Vector2(10, 4), Vector2(2, 5)], Color("a3a0ad"))
			pen.draw_line(Vector2(2, -3), Vector2(6, -3.5), Color.WHITE, 1.5)
		"trash_can":
			_box(pen, Rect2(-3, -8, 25, 16), Color("70798a"))
			for y in [-4, 0, 4]:
				pen.draw_line(Vector2(1, y), Vector2(18, y), Color("2f3542"), 1.6)
			_box(pen, Rect2(22, -9.5, 4, 19), METAL)
		"wrench":
			_bar(pen, -4, 14, 4, METAL)
			_disc(pen, Vector2(16, 0), 5, METAL)
			pen.draw_rect(Rect2(16, -1.8, 6, 3.6), Figure.INK)
		"crowbar":
			_bar(pen, -6, 26, 3, Color("d2453c"))
			_box(pen, Rect2(24, -6, 3.5, 7.5), Color("d2453c"))
		"chips":
			for i in range(3):
				_disc(pen, Vector2(3 + i * 5, i % 2 * 3 - 1.5), 5, [Color("d2453c"), Color("3a6ea8"), Color("3c8a5c")][i])
				pen.draw_arc(Vector2(3 + i * 5, i % 2 * 3 - 1.5), 3, 0, TAU, 12, Color.WHITE, 1.4)
		"brick":
			_box(pen, Rect2(-2, -4, 14, 8), Color("b5533c"))
		"iron_bar":
			_bar(pen, -7, 29, 3, Color("8a5a45"))
			for x in range(-4, 28, 4):   # ribbels van betonijzer
				pen.draw_line(Vector2(x, 1.5), Vector2(x + 1.5, -1.5), Figure.INK, 1)
		"shovel":
			_bar(pen, -6, 18, 2.6, WOOD)
			_box(pen, Rect2(-8, -4, 3, 8), WOOD)
			_shape(pen, [Vector2(17, -5.5), Vector2(25, -5.5), Vector2(30, 0), Vector2(25, 5.5), Vector2(17, 5.5)], METAL)
		"branch":
			_shape(pen, [Vector2(-5, -2), Vector2(9, -2.5), Vector2(14, -8), Vector2(16, -7), Vector2(13, -2), Vector2(28, 0), Vector2(12, 2.5), Vector2(-5, 2)], WOOD.darkened(0.2))
		"candelabra":
			_bar(pen, -5, 16, 2.6, Figure.GOLD)
			_box(pen, Rect2(-7, -5, 3, 10), Figure.GOLD)
			_box(pen, Rect2(14, -8, 3, 16), Figure.GOLD)
			for y in [-7, 0, 7]:
				_box(pen, Rect2(18, y - 1.5, 7, 3), Color.WHITE)
				pen.draw_circle(Vector2(28, y), 2, Color("f2913d"))
		"bokken":
			_shape(pen, [Vector2(8, -2), Vector2(24, -3), Vector2(31, -5), Vector2(30, -1), Vector2(24, 1), Vector2(8, 2)], WOOD)
			_box(pen, Rect2(-6, -2, 13, 4), Color("5c3626"))
		"shuriken":
			var points := PackedVector2Array()
			for i in range(8):
				points.append(Vector2(5, 0) + Vector2.from_angle(i * TAU / 8 + 0.2) * (3.5 if i % 2 else 10.0))
			_shape(pen, points, METAL)
			pen.draw_circle(Vector2(5, 0), 2, Figure.INK)
		"sake":
			_disc(pen, Vector2(8, 0), 6, Color.WHITE)
			_box(pen, Rect2(-3, -2, 6, 4), Color.WHITE)
			pen.draw_line(Vector2(8, -5), Vector2(8, 5), Color("4f86c6"), 2)
		"tyre":
			_disc(pen, Vector2(7, 0), 11, Color("2f3542"))
			_disc(pen, Vector2(7, 0), 4.5, Color("70798a"))
		"chain":
			for i in range(8):
				pen.draw_arc(Vector2(-3 + i * 4.4, sin(i * 0.9) * 2), 2.4, 0, TAU, 12, Figure.INK, 3.4)
				pen.draw_arc(Vector2(-3 + i * 4.4, sin(i * 0.9) * 2), 2.4, 0, TAU, 12, METAL, 1.6)
		"guitar":
			_bar(pen, -7, 14, 2.8, Color("5c3626"))
			_box(pen, Rect2(-11, -3, 5, 6), Color("5c3626"))
			_disc(pen, Vector2(17, 0), 6, SEAT)
			_disc(pen, Vector2(24, 0), 8, SEAT)
			pen.draw_circle(Vector2(20, 0), 2.6, Figure.INK)
		"mic_stand":
			_bar(pen, -7, 23, 2.2, METAL)
			_box(pen, Rect2(-8, -6, 2.4, 12), METAL)
			_disc(pen, Vector2(26, 0), 4, Color("4b5262"))
		"cymbal":
			_disc(pen, Vector2(6, 0), 10, Figure.GOLD)
			pen.draw_arc(Vector2(6, 0), 6.5, 0, TAU, 16, Color("a87f2a"), 1.2)
			_disc(pen, Vector2(6, 0), 2, Figure.GOLD)
		"coconut":
			_disc(pen, Vector2(4, 0), 7, Color("8a5a3a"))
			for eye in [Vector2(8, -2), Vector2(8, 2), Vector2(5.5, 0)]:
				pen.draw_circle(eye, 1.1, Figure.INK)
		"garden_flamingo":
			_bar(pen, -7, 12, 1.8, METAL)
			_disc(pen, Vector2(17, 0), 6, Color("f07aa8"))
			pen.draw_polyline([Vector2(22, -1), Vector2(27, -3), Vector2(27, -8), Vector2(31, -8)], Figure.INK, 5)
			pen.draw_polyline([Vector2(22, -1), Vector2(27, -3), Vector2(27, -8), Vector2(31, -8)], Color("f07aa8"), 2.6)
		"paddle":
			_bar(pen, -6, 18, 2.4, WOOD)
			_shape(pen, [Vector2(17, -2), Vector2(21, -5), Vector2(31, -5), Vector2(33, 0), Vector2(31, 5), Vector2(21, 5), Vector2(17, 2)], Color("d8b88c"))
		"jug":
			_disc(pen, Vector2(9, 0), 7.5, Color("c9a36b"))
			_box(pen, Rect2(-3, -2.4, 5, 4.8), Color("8a5a3a"))
			for y in [-3, 1]:
				pen.draw_line(Vector2(7, y), Vector2(11, y + 3), Figure.INK, 1.4)
		"keg":
			_box(pen, Rect2(-3, -8, 24, 16), WOOD)
			for x in [1, 15]:
				pen.draw_rect(Rect2(x, -8, 3, 16), Color("4b5262"))
		"football":
			_disc(pen, Vector2(5, 0), 8, Color.WHITE)
			pen.draw_circle(Vector2(5, 0), 3, Figure.INK)
			for i in range(5):
				pen.draw_circle(Vector2(5, 0) + Vector2.from_angle(i * TAU / 5) * 6.6, 1.6, Figure.INK)
		"corner_flag":
			_bar(pen, -7, 29, 2, Color.WHITE)
			_shape(pen, [Vector2(29, 1), Vector2(14, 1), Vector2(21, 12)], Color("e8843a"))
		"maracas":
			for side: int in [-1, 1]:
				pen.draw_line(Vector2(-5, -side), Vector2(13, side * 3), Figure.INK, 4)
				pen.draw_line(Vector2(-5, -side), Vector2(13, side * 3), WOOD, 2)
				_disc(pen, Vector2(18, side * 4), 5.5, Color("d2453c") if side < 0 else Color("e9b93a"))
		"clay_pot":
			_disc(pen, Vector2(9, 0), 7.5, Color("c9774f"))
			_box(pen, Rect2(-3, -4, 4, 8), Color("c9774f"))
			pen.draw_line(Vector2(9, -6), Vector2(9, 6), Color("3a6ea8"), 2)
		"pinata":
			_shape(pen, [Vector2(-2, -4), Vector2(12, -5), Vector2(16, -11), Vector2(18, -6), Vector2(24, -3), Vector2(23, 1), Vector2(14, 1), Vector2(13, 9), Vector2(9, 9), Vector2(9, 5), Vector2(3, 5), Vector2(3, 9), Vector2(-1, 9)], Color("f0609e"))
			for i in range(3):
				pen.draw_line(Vector2(1 + i * 4, -3.5), Vector2(1 + i * 4, 4), [Color("e9b93a"), Color("4f86c6"), Color("62a85a")][i], 2)
			pen.draw_circle(Vector2(19, -4), 1, Figure.INK)
		"pipe":
			_bar(pen, -5, 24, 4, Color("8d97a5"))
			_box(pen, Rect2(21, -4, 4, 8), Color("8d97a5"))

static func _box(pen: Pen, rect: Rect2, color: Color) -> void:
	pen.draw_rect(rect.grow(1.3), Figure.INK)
	pen.draw_rect(rect, color)

static func _shape(pen: Pen, points: PackedVector2Array, color: Color) -> void:
	pen.draw_colored_polygon(points, color)
	points.append(points[0])
	pen.draw_polyline(points, Figure.INK, 1.4)

static func _bar(pen: Pen, from: float, to: float, width: float, color: Color) -> void:
	_box(pen, Rect2(from, -width / 2, to - from, width), color)

static func _disc(pen: Pen, center: Vector2, radius: float, color: Color) -> void:
	pen.draw_circle(center, radius + 1.3, Figure.INK)
	pen.draw_circle(center, radius, color)
