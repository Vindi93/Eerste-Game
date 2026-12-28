class_name GrittyLook
extends RefCounted

## Tekent een personage in de ruwe nachtstijl. Elke gang heeft één plaatje met acht verschillende
## lichamen in alle houdingen, in res://gritty/gangs. Een Don is meestal nummer 0 (zie GangDesign.dons) en
## de vrouw nummer 7, de anderen krijgen een lichaam met ongeveer dezelfde huidskleur. Een Don is
## compleet getekend, op de andere lichamen komt het hoofd dat bij hun mugshot hoort. Figure bepaalt
## welke houding er te zien is.
##
## De houdingen staan in het json-bestand naast het plaatje, onder "looks", met per houding: de plek in
## het plaatje (x, y, breedte, hoogte), de verschuiving vanaf de voeten, de hand met de richting van het
## wapen, en het gezicht met zijn kanteling. Bij een lichaam zonder hoofd komen daar bij: het midden van het
## hoofd, hoever het gedraaid is, welke stand van het hoofd erbij hoort, en soms wat er voor het
## gezicht langs komt, zoals een arm. Onder "heads" staat per mugshot elke stand van het hoofd.
## Alles in pixels, het personage kijkt naar rechts.
##
## De houdingen van de vechtstijlen staan apart, in res://gritty/styles, met één plaatje per lichaam. Die worden
## pas geladen als iemand echt gaat vechten, zie prepare_fight(). De plekken in het plaatje zijn verkleind
## ("scale"), de rest is in dezelfde maten. Een hoofd kan daar gespiegeld zijn, dat staat achteraan. De extra
## standen van het hoofd, voor als iemand draait of valt, staan per gang in <gang>h.

const FOLDER := "res://gritty/gangs/"
const STYLES := "res://gritty/styles/"
const SCALE := 0.385         # van pixels in het plaatje naar de maten van Figure
const PROP_SCALE := 1 / 6.0  # hetzelfde voor de voorwerpen
const DON := 0
const WOMAN := 7
const MEN := [1, 2, 3, 4, 5, 6]
const FIST := 6.0            # zoveel van de vuist komt voor het wapen langs
const LYING := ["fallA", "fallB", "down"]
const WOUND := Color("7d0c0c")

static var _atlases := {}    # gang -> inhoud van het json-bestand
static var _props := {}      # voorwerp -> plek in het plaatje
static var _prop_texture: Texture2D

var _texture: Texture2D
var _frames: Dictionary
var _head_texture: Texture2D
var _head := []              # de standen van het hoofd, leeg als dat al aan het lichaam vastzit
var _width := 1.0            # wie veel kan hebben, is breder

var _body := ""              # gang en nummer van het lichaam
var _face_gang := ""
var _face := 0
# Alleen voor wie vecht:
var _style_data: JSON = null   # vasthouden, dan laadt de volgende met dit lichaam hem niet opnieuw
var _style_texture: Texture2D
var _style_frames := {}
var _style_zoom := 1.0
var _heads_data: JSON = null
var _heads_texture: Texture2D
var _extra_heads := []
var _heads_zoom := 1.0
var _as_sumo := false        # een sumoworstelaar is breder, ook als hij gewoon staat of loopt

static func create(member: GangMember, gang_type: String) -> GrittyLook:
	var type := gang_type
	if type != Police.TYPE and not GangType.INFO.has(type):   # publiek, of een bende uit een oud spel
		type = GangType.INFO.keys()[hash(member.name) % GangType.INFO.size()]
	var look := GrittyLook.new()
	var number := number_of(member, type)
	look._texture = load(FOLDER + type + ".webp")
	look._frames = _atlas_of(type).looks[number]
	look._body = type + str(number)
	look._width = remap(clampi(member.max_health, 70, 140), 70, 140, 0.93, 1.09)
	if number != DON and type != Police.TYPE:
		# Wie overliep, heeft de kleren van zijn nieuwe gang en zijn eigen gezicht
		var face_gang := member.face_gang if member.face > 0 else type
		look._face_gang = face_gang
		look._face = member.face if member.face > 0 else number
		look._head_texture = load(FOLDER + face_gang + ".webp")
		look._head = _atlas_of(face_gang).heads[look._face - 1]
	return look

## Laadt de houdingen van de vechtstijl. Portretten hebben die niet nodig.
func prepare_fight(style: String) -> void:
	_style_data = load(STYLES + _body + ".json")
	_style_texture = load(STYLES + _body + ".webp")
	_style_frames = _style_data.data.frames
	_style_zoom = _style_data.data.scale
	_as_sumo = style == FightStyle.SUMO
	if not _head.is_empty():
		_heads_data = load(STYLES + _face_gang + "h.json")
		_heads_texture = load(STYLES + _face_gang + "h.webp")
		_extra_heads = _heads_data.data.heads[_face - 1]
		_heads_zoom = _heads_data.data.scale

static func _known(gang_type: String) -> String:
	return gang_type if GangType.INFO.has(gang_type) else GangType.INFO.keys()[0]

static func _atlas_of(type: String) -> Dictionary:
	if not _atlases.has(type):
		_atlases[type] = load(FOLDER + type + ".json").data
	return _atlases[type]

## De huidskleur van een tekening, zoals in GangMember.look
static func skin_of(gang_type: String, number: int) -> int:
	return int(_atlas_of(_known(gang_type)).skins[number])

## Welk lichaam van deze gang bij dit personage hoort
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
	# Wie overliep, krijgt het liefst een lichaam dat zijn vechtstijl kan
	var style := FightStyle.home_of(member)
	var able := MEN.filter(func(i): return style in FightStyle.of_body(type, i))
	if not able.is_empty():
		able.sort_custom(func(a, b): return absi(int(skins[a]) - skin) < absi(int(skins[b]) - skin))
		return able[0]
	var closest: int = MEN.map(func(i): return absi(int(skins[i]) - skin)).min()
	var fitting := MEN.filter(func(i): return absi(int(skins[i]) - skin) <= closest + 1)
	return fitting[hash(member.name) % fitting.size()]

## Tekent deze houding met de voeten op ground. carries is een wapen of voorwerp, of leeg.
func draw(canvas: CanvasItem, pose: String, ground: Transform2D, carries: String, wounds: int) -> void:
	if pose in LYING:
		carries = ""
	if _as_sumo:
		draw_style(canvas, int(FightStyle.data().sumo[pose]), ground, carries, wounds)
		return
	var frame: Array = _frames.get(pose, _frames.idle if _frames.has("idle") else _frames.values()[0])
	_draw_frame(canvas, frame, _texture, 1.0, ground, carries, wounds)

## Hetzelfde voor een beeld van een vechtstijl, zie FightStyle.frame()
func draw_style(canvas: CanvasItem, nr: int, ground: Transform2D, carries: String, wounds: int) -> void:
	_draw_frame(canvas, _style_frames[str(nr)], _style_texture, _style_zoom, ground, carries, wounds)

func _draw_frame(canvas: CanvasItem, frame: Array, texture: Texture2D, zoom: float, ground: Transform2D, carries: String, wounds: int) -> void:
	var place := ground * Transform2D(0, Vector2(SCALE * _width, SCALE), 0, Vector2.ZERO)
	canvas.draw_set_transform_matrix(place)
	_draw_piece(canvas, texture, frame, zoom)
	if not _head.is_empty():
		_draw_head(canvas, place, frame, texture, zoom)
	if wounds > 0:
		_draw_wounds(canvas, place, frame, wounds)
	if carries == "":
		return
	var hand := Vector2(frame[6], frame[7])
	canvas.draw_set_transform_matrix(place * Transform2D(frame[8], Vector2.ONE / SCALE, 0, hand))
	draw_prop(canvas, carries)
	# De vuist nog eens over het wapen heen, zodat hij het echt vasthoudt
	var corner := Vector2(frame[4], frame[5])
	var fist := Rect2(hand - Vector2.ONE * FIST, Vector2.ONE * FIST * 2).intersection(Rect2(corner, Vector2(frame[2], frame[3]) / zoom))
	canvas.draw_set_transform_matrix(place)
	canvas.draw_texture_rect_region(texture, fist, Rect2((fist.position - corner) * zoom + Vector2(frame[0], frame[1]), fist.size * zoom))

## Een stuk uit een plaatje: plek en maat in het plaatje, en waar de linkerbovenhoek komt
static func _draw_piece(canvas: CanvasItem, texture: Texture2D, piece: Array, zoom: float) -> void:
	var size := Vector2(piece[2], piece[3])
	canvas.draw_texture_rect_region(texture, Rect2(Vector2(piece[4], piece[5]), size / zoom), Rect2(Vector2(piece[0], piece[1]), size))

func _draw_head(canvas: CanvasItem, place: Transform2D, frame: Array, texture: Texture2D, zoom: float) -> void:
	var mirrored := frame.size() > 17
	canvas.draw_set_transform_matrix(place * Transform2D(frame[14], Vector2(-1 if mirrored else 1, 1), 0, Vector2(frame[12], frame[13])))
	var stance := int(frame[15])
	if stance < _head.size():
		_draw_piece(canvas, _head_texture, _head[stance], 1.0)
	else:
		_draw_piece(canvas, _heads_texture, _extra_heads[stance - _head.size()], _heads_zoom)
	canvas.draw_set_transform_matrix(place)
	if frame.size() > 16 and frame[16] is Array:
		_draw_piece(canvas, texture, frame[16], zoom)

## Waar het midden van het lichaam in een beeld van een vechtstijl is, vanaf de voeten en kijkend naar rechts
func style_middle(nr: int) -> float:
	var frame: Array = _style_frames[str(nr)]
	return (frame[4] + frame[2] / _style_zoom / 2.0) * SCALE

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
	var area := prop_area(type)
	var frame: Array = _props[type]
	canvas.draw_texture_rect_region(_prop_texture, area, Rect2(frame[0], frame[1], frame[2], frame[3]))

## Waar draw_prop() dit voorwerp tekent, vanaf de hand
static func prop_area(type: String) -> Rect2:
	if _props.is_empty():
		_prop_texture = load("res://gritty/props.webp")
		_props = load("res://gritty/props.json").data
	var frame: Array = _props[type]
	return Rect2(Vector2(frame[4], frame[5]) * PROP_SCALE, Vector2(frame[2], frame[3]) * PROP_SCALE)
