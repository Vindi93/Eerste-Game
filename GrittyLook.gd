class_name GrittyLook
extends RefCounted

## Tekent een personage in de ruwe nachtstijl. Elke gang heeft één plaatje met acht verschillende
## leden in alle houdingen, in res://gritty/gangs. Een Don is meestal nummer 0 (zie GangDesign.dons) en
## de vrouw nummer 7, de anderen krijgen iemand die op hun mugshot lijkt, of met ongeveer dezelfde
## huidskleur. Figure bepaalt welke houding er te zien is.
##
## De houdingen staan in het json-bestand naast het plaatje, met per houding: de plek in het plaatje
## (x, y, breedte, hoogte), de verschuiving vanaf de voeten, de hand met de richting van het
## wapen, en het hoofd met zijn kanteling. Alles in pixels, het personage kijkt naar rechts.

const FOLDER := "res://gritty/gangs/"
const SCALE := 0.385         # van pixels in het plaatje naar de maten van Figure
const PROP_SCALE := 1 / 6.0  # hetzelfde voor de voorwerpen
const DON := 0
const WOMAN := 7
const MEN := [1, 2, 3, 4, 5, 6]
const FIST := 6.0            # zoveel van de vuist komt voor het wapen langs
const FACE_HEIGHT := 78.0    # zoveel van het personage staat er op een pasfoto
const LYING := ["fallA", "fallB", "down"]
const WOUND := Color("7d0c0c")

static var _atlases := {}    # gang -> inhoud van het json-bestand
static var _props := {}      # voorwerp -> plek in het plaatje
static var _prop_texture: Texture2D

static var _picked := {}     # wat pick() al eens gemaakt heeft

var _texture: Texture2D
var _frames: Dictionary
var _width := 1.0            # wie veel kan hebben, is breder

static func create(member: GangMember, gang_type: String) -> GrittyLook:
	var type := gang_type
	if type != Police.TYPE and not GangType.INFO.has(type):   # publiek, of een bende uit een oud spel
		type = GangType.INFO.keys()[hash(member.name) % GangType.INFO.size()]
	var look := _make(type, number_of(member, type))
	look._width = remap(clampi(member.max_health, 70, 140), 70, 140, 0.93, 1.09)
	return look

## Iemand van een gang zonder dat er een GangMember is, voor op de kaart
static func pick(gang_type: String, number: int) -> GrittyLook:
	var type := _known(gang_type)
	var who := [type, number]
	if not _picked.has(who):
		_picked[who] = _make(type, number)
	return _picked[who]

static func _known(gang_type: String) -> String:
	return gang_type if GangType.INFO.has(gang_type) else GangType.INFO.keys()[0]

static func _make(type: String, number: int) -> GrittyLook:
	var look := GrittyLook.new()
	look._texture = load(FOLDER + type + ".webp")
	look._frames = _atlas_of(type).looks[number]
	return look

static func _atlas_of(type: String) -> Dictionary:
	if not _atlases.has(type):
		_atlases[type] = load(FOLDER + type + ".json").data
	return _atlases[type]

## De huidskleur van een tekening, zoals in GangMember.look
static func skin_of(gang_type: String, number: int) -> int:
	return int(_atlas_of(_known(gang_type)).skins[number])

## Welke tekening van deze gang bij dit personage hoort
static func number_of(member: GangMember, gang_type: String) -> int:
	var type := gang_type if gang_type == Police.TYPE else _known(gang_type)
	var skins: Array = _atlas_of(type).skins
	if type == Police.TYPE:
		return clampi(member.rank - 1, 0, skins.size() - 1)
	if member.character != "":
		return GangDesign.of(type).don(member.character).figure
	if member.face > 0 and member.face_gang == type:
		return GangDesign.of(type).figure_of(member.face)
	if member.is_woman:
		return WOMAN
	var skin: int = member.look.get("skin", 0)
	var closest: int = MEN.map(func(i): return absi(int(skins[i]) - skin)).min()
	var fitting := MEN.filter(func(i): return absi(int(skins[i]) - skin) <= closest + 1)
	return fitting[hash(member.name) % fitting.size()]

## Tekent deze houding met de voeten op ground. carries is een wapen of voorwerp, of leeg.
func draw(canvas: CanvasItem, pose: String, ground: Transform2D, carries: String, wounds: int) -> void:
	var frame: Array = _frames.get(pose, _frames.idle if _frames.has("idle") else _frames.values()[0])
	var place := ground * Transform2D(0, Vector2(SCALE * _width, SCALE), 0, Vector2.ZERO)
	canvas.draw_set_transform_matrix(place)
	var source := Rect2(frame[0], frame[1], frame[2], frame[3])
	var corner := Vector2(frame[4], frame[5])
	canvas.draw_texture_rect_region(_texture, Rect2(corner, source.size), source)
	if wounds > 0:
		_draw_wounds(canvas, place, frame, wounds)
	if carries == "" or pose in LYING:
		return
	var hand := Vector2(frame[6], frame[7])
	canvas.draw_set_transform_matrix(place * Transform2D(frame[8], Vector2.ONE / SCALE, 0, hand))
	draw_prop(canvas, carries)
	# De vuist nog eens over het wapen heen, zodat hij het echt vasthoudt
	var fist := Rect2(hand - Vector2.ONE * FIST, Vector2.ONE * FIST * 2).intersection(Rect2(corner, source.size))
	canvas.draw_set_transform_matrix(place)
	canvas.draw_texture_rect_region(_texture, fist, Rect2(fist.position - corner + source.position, fist.size))

## Iemand die rustig staat, met de voeten op feet en zo hoog als height
func draw_standing(canvas: CanvasItem, feet: Vector2, height: float) -> void:
	var frame: Array = _frames.get("stand", _frames.idle)
	canvas.draw_set_transform(feet, 0, Vector2.ONE * height / -frame[5])
	var source := Rect2(frame[0], frame[1], frame[2], frame[3])
	canvas.draw_texture_rect_region(_texture, Rect2(Vector2(frame[4], frame[5]), source.size), source)
	canvas.draw_set_transform(Vector2.ZERO)

func picture() -> Texture2D:
	return _texture

## Waar iemand die rustig staat in picture() te vinden is
func place_in_picture() -> Rect2:
	var frame: Array = _frames.get("stand", _frames.idle)
	return Rect2(frame[0], frame[1], frame[2], frame[3])

## Het deel van picture() met het hoofd en de schouders, in de verhouding van size. Met zoom kom je
## dichter bij het gezicht. Het kan buiten place_in_picture() vallen, en daar staat dan iemand anders.
func face(size: Vector2, zoom := 1.0) -> Rect2:
	var frame: Array = _frames.get("stand", _frames.idle)
	var width := FACE_HEIGHT / zoom * minf(1, size.x / size.y)
	var view := Vector2(width, width * size.y / size.x)
	var corner := Vector2(frame[9] - view.x / 2, frame[10] - FACE_HEIGHT / zoom * (0.42 if zoom == 1.0 else 0.5))
	return Rect2(corner - Vector2(frame[4], frame[5]) + Vector2(frame[0], frame[1]), view)

## Waar het midden van iemand die ligt zich bevindt, vanaf de voeten en kijkend naar rechts
func lying_middle() -> float:
	var frame: Array = _frames.down
	return (frame[4] + frame[2] / 2.0) * SCALE

## Bloed in het gezicht, en bij zware verwondingen ook op de borst
func _draw_wounds(canvas: CanvasItem, place: Transform2D, frame: Array, wounds: int) -> void:
	canvas.draw_set_transform_matrix(place * Transform2D(frame[11], Vector2(frame[9], frame[10])))
	canvas.draw_circle(Vector2(1, 1), 1.8, WOUND)
	canvas.draw_line(Vector2(1, 1), Vector2(0.5, 5), WOUND, 1.6)
	if wounds > 1:
		canvas.draw_circle(Vector2(-3, -5), 2.2, WOUND)
		canvas.draw_line(Vector2(-3, -5), Vector2(-3, 3), WOUND, 1.8)
	if wounds > 2:
		for spot: Vector2 in [Vector2(-6, 26), Vector2(1, 31), Vector2(-3, 36)]:
			canvas.draw_circle(spot, 2.6, WOUND)

## Een wapen of voorwerp met de hand op (0, 0), het steekt naar rechts uit. Net als Prop.draw_prop().
static func draw_prop(canvas: CanvasItem, type: String) -> void:
	if _props.is_empty():
		_prop_texture = load("res://gritty/props.webp")
		_props = load("res://gritty/props.json").data
	var frame: Array = _props[type]
	var size := Vector2(frame[2], frame[3])
	canvas.draw_texture_rect_region(_prop_texture,
		Rect2(Vector2(frame[4], frame[5]) * PROP_SCALE, size * PROP_SCALE), Rect2(Vector2(frame[0], frame[1]), size))
