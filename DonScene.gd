class_name DonScene
extends RefCounted

## Wat er gebeurt rond de Don van een gang op het scherm waar je een gang kiest. Een gang met een
## scene.gd in haar map in res://gangs heeft een eigen scène, zie DonPicture voor hoe die in beeld komt.
##
## Een scène is 800 breed en 960 hoog. Teken onderaan door tot 1060 en opzij iets over de rand. De Don (poster.webp) staat op DON. Alles hangt alleen af van t,
## de tijd in seconden, dus niets onthouden tussen twee beelden. Teken van achter naar voren:
## still() wat nooit verandert, back(), words() voor letters, near(), dan de Don, en front() ervoor.

const SIZE := Vector2(800, 960)
const DON := Vector2(80, 130)
const POSTER := Vector2(640, 800)
const INK := Sketch.INK
const NONE := Color.TRANSPARENT
const FULL := Rect2(-80, 0, 800, 800)    # de Don met schouders, in de maten van zijn poster

# ---------- Voor scene.gd ----------

## Op dit moment begint de scène
func moment() -> float:
	return 0.0

## Vanaf deze hoogte in de poster staat alles stil. Daarboven beweegt het hoofd mee.
func neck() -> float:
	return 560.0

## Per oog: het midden in de poster en de kleur van het ooglid
func eyes() -> Array:
	return []

## Brillenglazen als pad, waar glass() in tekent
func lenses() -> Array[String]:
	return []

## Schouders die buiten de poster vallen: het pad, de kleur links en rechts, en de dikte van de lijn
func shoulders() -> Array:
	return []

## Hoeveel het hoofd nu van zijn plek is, bovenop het ademen
func head(_t: float) -> Vector2:
	return Vector2.ZERO

## Hoe ver de ogen dicht zijn, links en rechts. Knipperen gaat vanzelf.
func shut(_t: float) -> Vector2:
	return Vector2.ZERO

func still(_s: Sketch) -> void: pass
func back(_s: Sketch, _t: float) -> void: pass
func words(_canvas: CanvasItem, _t: float) -> void: pass
func near(_s: Sketch, _t: float) -> void: pass
func front(_s: Sketch, _t: float) -> void: pass
## Licht dat alleen op de Don valt, in de maten van zijn poster
func light(_s: Sketch, _t: float) -> void: pass
## Iets op het gezicht dat met het hoofd meebeweegt
func on_face(_s: Sketch, _t: float) -> void: pass
## De spiegeling in de zonnebril: een lijst van [punten, kleur]
func glass(_t: float) -> Array:
	return []

# ---------- Voor de rest van het spel ----------

## De scène van deze gang, of null als ze er geen heeft
static func of(type: String) -> DonScene:
	var path := GangDesign.FOLDER + type + "/scene.gd"
	return load(path).new() if ResourceLoader.exists(path) else null

# ---------- Hulp ----------

## Een vast toevalsgetal van 0 tot 1 bij dit nummer
static func rnd(i: float) -> float:
	return fposmod(sin(i * 127.1 + 311.7) * 43758.5453, 1)

static func ease_in(x: float) -> float:
	return smoothstep(0, 1, x)

## Loopt van 0 naar 1 tussen a en b, en terug tussen c en d
static func bump(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1 - smoothstep(c, d, t))

## Een gekleurd schijnsel van opzij op de Don
static func side_light(s: Sketch, right: bool, reach: float, color: Color) -> void:
	if right:
		s.blend(Rect2(640 - reach, 0, reach, 800), Color(color, 0), color, false)
		s.blend(Rect2(640, 0, 80, 800), color, color)
	else:
		s.blend(Rect2(0, 0, reach, 800), color, Color(color, 0), false)
		s.blend(Rect2(-80, 0, 80, 800), color, color)

## Dingen die naar beneden dwarrelen: draw krijgt het nummer
static func fall(s: Sketch, t: float, count: int, seed_number: int, speed: float, wind: float, draw: Callable) -> void:
	for i in range(count):
		var p := fposmod(t * speed * (0.7 + rnd(i + seed_number) * 0.7) + rnd(i * 3 + seed_number), 1)
		var x := fposmod(rnd(i * 7 + seed_number) * 960 + wind * p + sin(t * 1.3 + i * 2) * 40, 960) - 80
		s.scaled(x, p * 1120 - 60, 0.7 + rnd(i * 5 + seed_number) * 0.6, t * (rnd(i) - 0.5) * 4 + i)
		draw.call(i)
		s.pop()

static func rain(s: Sketch, t: float, count: int, color: Color, slant: float) -> void:
	for i in range(count):
		var p := fposmod(t * (1.5 + rnd(i) * 0.7) + rnd(i * 3), 1)
		var at := Vector2(rnd(i * 7) * 900 - 20 + slant * (1 - p), p * 1150 - 80)
		s.dash(at, at + Vector2(-slant * 0.06, 46), color, 2.5)

## Een stad in de verte
static func city(s: Sketch, bottom: float, color: Color, seed_number: int, height: float, width: float, lit: Color) -> void:
	for i in range(16):
		var x := -40 + i * width
		var h := height * (0.4 + rnd(i + seed_number) * 0.6)
		s.box(x, bottom - h, width + 1, h, color)
		for j in range(12):
			if rnd(i * 31 + j + seed_number) > 0.55 and 14 + j / 3 * 26 + 13 < h:
				s.box(x + 10 + j % 3 * 15, bottom - h + 14 + j / 3 * 26, 8, 13, lit)

## Een vuist die iets vasthoudt, van voren. De hand zit op (0, 0) en de arm gaat naar beneden.
static func fist(s: Sketch, skin: Color, dark: Color, sleeve: Color, cuff: Color) -> void:
	s.shape("M-52,40L-74,330L84,330L58,40Z", sleeve, 8)
	s.shape("M-54,40L-60,84L64,84L60,40Z", cuff, 7)
	s.shape("M-56,-34C-60,20 -58,46 -44,56L48,56C62,40 62,0 56,-36Z", skin, 8)
	s.shape("M20,-40C50,-44 60,-20 56,30L50,54L26,54C40,20 36,-10 20,-40Z", dark, 0)
	for i in range(4):
		s.box(-58 + i * 2, -44 + i * 24, 96 - i * 6, 25, skin, 6, 12)
	s.shape("M44,-40C66,-34 66,6 50,22C36,26 24,10 32,-6Z", skin, 6)
