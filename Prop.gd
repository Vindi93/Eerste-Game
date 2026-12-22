class_name Prop
extends Node2D

## Een voorwerp dat in een gevecht op de grond ligt. Troepen rapen het op om mee te gooien
## of te slaan. Een nieuw voorwerp toevoegen: zet het in INFO en PLACES en teken het in draw_prop().

# throw = kracht van de worp, daarna is het weg.
# strength = extra kracht bij elke klap, en na zoveel hits is het kapot.
const INFO := {
	"plate": {"name": "Weight plate", "throw": 18},
	"barbell": {"name": "Barbell", "strength": 10, "hits": 5},
	"medicine": {"name": "Medicine bottle", "throw": 11},
	"drip_stand": {"name": "Drip stand", "strength": 7, "hits": 5},
	"basketball": {"name": "Basketball", "throw": 9},
	"skateboard": {"name": "Skateboard", "strength": 8, "hits": 4},
	"bottle": {"name": "Bottle", "throw": 13},
	"chair": {"name": "Chair", "strength": 9, "hits": 3},
	"can": {"name": "Can", "throw": 11},
	"broom": {"name": "Broom", "strength": 5, "hits": 4},
	"vase": {"name": "Vase", "throw": 15},
	"golf_club": {"name": "Golf club", "strength": 9, "hits": 5},
	"stool": {"name": "Bar stool", "strength": 9, "hits": 3},
	"brick": {"name": "Brick", "throw": 14},
	"pipe": {"name": "Pipe", "strength": 7, "hits": 6},
}

# Wat er waar ligt: eerst iets om te gooien, dan iets om mee te slaan. "" = gewone straat
const PLACES := {
	"": ["brick", "pipe"],
	Building.VILLA: ["vase", "golf_club"],
	Building.GYM: ["plate", "barbell"],
	Building.HOSPITAL: ["medicine", "drip_stand"],
	Building.YOUTH_CENTER: ["basketball", "skateboard"],
	Building.CAFE: ["bottle", "chair"],
	Building.SHOP: ["can", "broom"],
	Building.NIGHTCLUB: ["bottle", "stool"],
}

const METAL := Color("c3cad3")
const WOOD := Color("b07a45")

var type: String
var hits_left := 0
var claimed_by: Unit = null   # wie ernaar op weg is

func _init(prop_type: String) -> void:
	type = prop_type
	hits_left = INFO[type].get("hits", 0)

func _draw() -> void:
	draw_prop(self, type)

static func title(prop_type: String) -> String:
	return INFO[prop_type].name

static func is_throwable(prop_type: String) -> bool:
	return INFO[prop_type].has("throw")

## Tekent het voorwerp in de huidige stand van canvas. De hand zit op (0, 0) en het voorwerp
## steekt naar rechts uit, hoogstens 30 lang.
static func draw_prop(canvas: CanvasItem, prop_type: String) -> void:
	match prop_type:
		"plate":
			_disc(canvas, Vector2(5, 0), 9, Color("4b5262"))
			canvas.draw_arc(Vector2(5, 0), 5.5, 0, TAU, 16, Color("8b94a5"), 1.5)
			canvas.draw_circle(Vector2(5, 0), 2, Figure.INK)
		"barbell":
			_bar(canvas, -6, 28, 3, METAL)
			for x in [-5, 22]:
				_box(canvas, Rect2(x, -7, 5, 14), Color("4b5262"))
		"medicine":
			_box(canvas, Rect2(-3, -4, 10, 8), Color("f2913d"))
			_box(canvas, Rect2(7, -3, 3, 6), Color.WHITE)
		"drip_stand":
			_bar(canvas, -6, 28, 2.4, METAL)
			_box(canvas, Rect2(20, 2, 7, 9), Color("bfe6f5"))
			canvas.draw_line(Vector2(28, -6), Vector2(28, 6), Figure.INK, 2.5)
		"basketball":
			_disc(canvas, Vector2(5, 0), 8, Color("e8843a"))
			canvas.draw_line(Vector2(-3, 0), Vector2(13, 0), Figure.INK, 1.2)
			canvas.draw_line(Vector2(5, -8), Vector2(5, 8), Figure.INK, 1.2)
		"skateboard":
			_bar(canvas, -3, 27, 5, Color("d9485f"))
			for x in [3, 20]:
				_disc(canvas, Vector2(x, 5), 2.4, Color.WHITE)
		"bottle":
			_box(canvas, Rect2(4, -3.5, 12, 7), Color("4f9a5b"))
			_box(canvas, Rect2(-3, -1.6, 7, 3.2), Color("4f9a5b"))
		"chair":
			_bar(canvas, -2, 26, 2.8, WOOD)
			_box(canvas, Rect2(11, -9, 4, 18), WOOD)
			canvas.draw_line(Vector2(15, -8), Vector2(26, -8), Figure.INK, 4)
			canvas.draw_line(Vector2(15, -8), Vector2(25, -8), WOOD, 2)
		"can":
			_box(canvas, Rect2(-1, -4.5, 12, 9), Color("d2453c"))
			canvas.draw_rect(Rect2(3, -4.5, 4, 9), Color.WHITE)
		"broom":
			_bar(canvas, -6, 22, 2.4, WOOD)
			_box(canvas, Rect2(21, -7, 7, 14), Color("e3c15a"))
		"vase":
			_disc(canvas, Vector2(7, 0), 6.5, Color("4f86c6"))
			_box(canvas, Rect2(-3, -3, 5, 6), Color("4f86c6"))
			canvas.draw_line(Vector2(7, -6), Vector2(7, 6), Color.WHITE, 2)
		"golf_club":
			_bar(canvas, -4, 26, 2.2, METAL)
			_box(canvas, Rect2(23, -1, 5, 8), Color("4b5262"))
		"stool":
			_bar(canvas, -2, 20, 3, METAL)
			_box(canvas, Rect2(20, -8, 5, 16), Color("c23b72"))
		"brick":
			_box(canvas, Rect2(-2, -4, 14, 8), Color("b5533c"))
		"pipe":
			_bar(canvas, -5, 24, 4, Color("8d97a5"))
			_box(canvas, Rect2(21, -4, 4, 8), Color("8d97a5"))

static func _box(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	canvas.draw_rect(rect.grow(1.3), Figure.INK)
	canvas.draw_rect(rect, color)

static func _bar(canvas: CanvasItem, from: float, to: float, width: float, color: Color) -> void:
	_box(canvas, Rect2(from, -width / 2, to - from, width), color)

static func _disc(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_circle(center, radius + 1.3, Figure.INK)
	canvas.draw_circle(center, radius, color)
