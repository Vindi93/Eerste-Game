class_name GrittyLook
extends RefCounted

## Tekent een personage in de ruwe nachtstijl. Elke gang heeft één plaatje met acht verschillende
## lichamen in de gewone houdingen, in res://gritty/gangs. Een Don is meestal nummer 0 (zie GangDesign.dons) en
## de vrouw nummer 7, de anderen krijgen een lichaam met ongeveer dezelfde huidskleur. Een Don is
## compleet getekend, op de andere lichamen komt het hoofd dat bij hun mugshot hoort. Figure bepaalt
## welke houding er te zien is.
##
## De houdingen staan in het json-bestand naast het plaatje, onder "looks", met per houding: de plek in
## het plaatje (x, y, breedte, hoogte), de verschuiving vanaf de voeten, de hand met de richting van het
## wapen, en het gezicht met zijn kanteling. Daarna komt voor het losse hoofd: het midden, hoever het
## gedraaid is, welke stand erbij hoort, wat er voor het gezicht langs komt (zoals een arm, 0 als er niets is)
## en of het hoofd gespiegeld is. Als laatste de schaduw op de grond. Onder "heads" staat per mugshot elke
## stand van het hoofd. Alles in pixels, het personage kijkt naar rechts.
##
## De vloeiende bewegingen voor een gevecht staan apart, in res://gritty/styles, met een json-bestand per
## lichaam, en een plaatje per vechtstijl. In "basis" staat wat iedereen nodig heeft, zoals lopen en
## vallen. Een plaatje wordt pas geladen als iemand echt gaat vechten, zie prepare_fight(). De plekken in
## die plaatjes zijn verkleind ("scale"), de rest is in dezelfde maten.
##
## Van alles bestaan twee uitvoeringen, zie FOLDERS. Style.COMIC heeft grotere hoofden en vuisten, en
## minder beelden per beweging, zie FightStyle.PICTURES. Alleen de gekozen uitvoering wordt geladen.

const FOLDERS := {Style.GRITTY: "res://gritty/", Style.COMIC: "res://gritty/comic/"}
const BASIS := "basis"
const SCALE := 0.385         # van pixels in het plaatje naar de maten van Figure
const PROP_SCALE := 1 / 6.0  # hetzelfde voor de voorwerpen
const SHADOW_ZOOM := 1 / 3.0 # een schaduw is zoveel kleiner getekend, hij is toch zacht
const DON := 0
const WOMAN := 7
const MEN := [1, 2, 3, 4, 5, 6]
const FISTS := {Style.GRITTY: 7.6, Style.COMIC: 10.0}   # zoveel van de vuist komt voor het wapen langs
const LYING := ["fallA", "fallB", "down"]
const WOUND := Color("7d0c0c")

# Wat er op welke plek van een houding staat
const FRONT := 16
const MIRRORED := 17
const SHADOW := 18

# Wat er bij de beelden van Taunt in de naam staat als iemand zo breed is als een sumoworstelaar
const WIDE := "b"

static var _atlases := {}    # pad -> inhoud van het json-bestand
static var _props := {}      # voorwerp -> plek in het plaatje
static var _prop_texture: Texture2D

var _look := Style.GRITTY    # de uitvoering, zie FOLDERS
var _texture: Texture2D
var _frames: Dictionary
var _head_texture: Texture2D
var _head := []              # de standen van het hoofd, leeg als dat al aan het lichaam vastzit
var _width := 1.0            # wie veel kan hebben, is breder

var _type := ""              # gang en nummer van het lichaam
var _number := 0
# Alleen voor wie vecht:
var _style_data: JSON = null   # vasthouden, dan laadt de volgende met dit lichaam hem niet opnieuw
var _style_textures := {}      # vechtstijl of BASIS -> plaatje
var _style_frames := []
var _style_zoom := 1.0
var _waits_for := ""           # deze vechtstijl wordt nog opgehaald
# Voor wie kan winnen, zie Taunt:
var _taunt_data: JSON = null
var _taunt_texture: Texture2D
var _waits_for_taunts := ""    # dit pakketje wordt nog opgehaald

static func create(member: GangMember, gang_type: String) -> GrittyLook:
	var type := _type_for(member, gang_type)
	var look := GrittyLook.new()
	var number := number_of(member, type)
	var packs := _look_packs(member, type)
	if packs.all(Packs.is_ready):
		look._look = Style.fights if FOLDERS.has(Style.fights) else Style.GRITTY
	else:
		Packs.prepare(packs)   # tot die er zijn, ziet hij eruit als in Style.GRITTY
	look._texture = load(look._folder() + "gangs/" + type + ".webp")
	look._frames = _atlas_of(type, look._look).looks[number]
	look._type = type
	look._number = number
	look._width = remap(clampi(member.max_health, 70, 140), 70, 140, 0.93, 1.09)
	if number != DON and type != Police.TYPE:
		var face_gang := _face_gang(member, type)
		look._head_texture = load(look._folder() + "gangs/" + face_gang + ".webp")
		look._head = _atlas_of(face_gang, look._look).heads[(member.face if member.face > 0 else number) - 1]
	return look

## In wiens kleren dit personage getekend is
static func _type_for(member: GangMember, gang_type: String) -> String:
	if gang_type == Police.TYPE or GangType.INFO.has(gang_type):
		return gang_type
	return GangType.INFO.keys()[hash(member.name) % GangType.INFO.size()]   # publiek, of een bende uit een oud spel

## De pakketjes met de bewegingen van dit personage, zie Packs
static func packs_of(member: GangMember, gang_type: String) -> Array:
	var style := FightStyle.of(member, gang_type)
	if not Style.is_gritty() or style == "":
		return []
	var type := _type_for(member, gang_type)
	var packs := _packs_for(Style.fights, type, number_of(member, type), style)
	return packs + _look_packs(member, type)

static func _packs_for(look: String, type: String, number: int, style: String) -> Array:
	return [BASIS, style].map(func(part): return Packs.name_of(FOLDERS[look] + "styles/%s/%d_%s.webp" % [type, number, part]))

## De pakketjes met het lichaam en het hoofd. Die van Style.GRITTY zitten altijd in het spel zelf.
static func _look_packs(member: GangMember, type: String) -> Array:
	if Style.fights != Style.COMIC:
		return []
	return [type, _face_gang(member, type)].map(func(gang): return Packs.name_of(FOLDERS[Style.COMIC] + "gangs/%s.webp" % gang))

## Wie overliep, heeft de kleren van zijn nieuwe gang en zijn eigen gezicht
static func _face_gang(member: GangMember, type: String) -> String:
	return member.face_gang if member.face > 0 else type

## Laadt de bewegingen van de vechtstijl. Portretten hebben die niet nodig. Zijn ze er nog niet, dan worden ze
## opgehaald, en zolang vecht iemand in de gewone houdingen.
func prepare_fight(style: String) -> void:
	var packs := _packs_for(_look, _type, _number, style)
	if not packs.all(Packs.is_ready):
		Packs.prepare(packs)
		_waits_for = style
		return
	_waits_for = ""
	_style_data = load(_folder() + "styles/%s/%d.json" % [_type, _number])
	_style_frames = _style_data.data.frames
	_style_zoom = _style_data.data.scale
	_style_texture(BASIS)
	_style_texture(style)
	prepare_taunts()   # nu al, anders hapert het beeld bij het winnen

## Welk beeld van een beweging er na zoveel seconden te zien is
func frame(anim: String, time: float) -> int:
	return FightStyle.frame(anim, time, _look)

## Of er schimmen achter een klap aan komen
func has_ghosts() -> bool:
	return _look == Style.GRITTY

func gang_type() -> String:
	return _type

## Laadt de uitdagende bewegingen. De politie heeft die niet. Moeten ze nog opgehaald worden, dan gebeurt dat
## tijdens het gevecht. Niemand wacht erop: zijn ze er bij het winnen nog niet, dan staat iemand gewoon stil.
func prepare_taunts() -> void:
	if _taunt_data != null or _type == Police.TYPE:
		return
	var path := _folder() + "styles/%s/%d_taunt" % [_type, _number]
	var pack := Packs.name_of(path + ".webp")
	if not Packs.is_ready(pack):
		Packs.prepare([pack])
		_waits_for_taunts = pack
		return
	_waits_for_taunts = ""
	_taunt_data = load(path + ".json")
	_taunt_texture = load(path + ".webp")

func can_taunt() -> bool:
	if _waits_for_taunts != "" and Packs.is_ready(_waits_for_taunts):
		prepare_taunts()
	return _taunt_data != null

func can_fight() -> bool:
	if _waits_for != "" and _packs_for(_look, _type, _number, _waits_for).all(Packs.is_ready):
		prepare_fight(_waits_for)
	return not _style_frames.is_empty()

## Het plaatje van een vechtstijl. In een herhaling kan iemand ook een beweging van een andere stijl doen.
func _style_texture(style: String) -> Texture2D:
	if not _style_textures.has(style):
		var packs := _packs_for(_look, _type, _number, style)
		if not packs.all(Packs.is_ready):
			Packs.prepare(packs)
			return null
		_style_textures[style] = load(_folder() + "styles/%s/%d_%s.webp" % [_type, _number, style])
	return _style_textures[style]

func _folder() -> String:
	return FOLDERS[_look]

static func _known(gang_type: String) -> String:
	return gang_type if GangType.INFO.has(gang_type) else GangType.INFO.keys()[0]

static func _atlas_of(type: String, look := Style.GRITTY) -> Dictionary:
	var path: String = FOLDERS[look] + "gangs/" + type + ".json"
	if not _atlases.has(path):
		_atlases[path] = load(path).data
	return _atlases[path]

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
	_draw_frame(canvas, _pose_frame(pose), _texture, 1.0, ground, "" if pose in LYING else carries, wounds)

## Hetzelfde voor een beeld van een beweging, zie frame()
func draw_style(canvas: CanvasItem, nr: int, ground: Transform2D, carries: String, wounds: int) -> void:
	var texture := _style_texture(FightStyle.part_of(nr, _look))
	if texture == null:
		draw(canvas, "idle", ground, carries, wounds)
		return
	_draw_frame(canvas, _style_frames[nr], texture, _style_zoom, ground, carries, wounds)

## Hetzelfde voor een beeld van een uitdagende beweging, zie Taunt.frame()
func draw_taunt(canvas: CanvasItem, nr: int, wide: bool, ground: Transform2D, carries: String, wounds: int) -> void:
	_draw_frame(canvas, _taunt_frame(nr, wide), _taunt_texture, _taunt_data.data.scale, ground, carries, wounds)

func draw_taunt_shadow(canvas: CanvasItem, nr: int, wide: bool, ground: Transform2D, alpha := 1.0) -> void:
	_draw_shadow(canvas, _taunt_frame(nr, wide), _taunt_texture, _taunt_data.data.scale, ground, alpha)

## Alleen lichamen waar sumo bij hoort, zijn ook breed getekend
func _taunt_frame(nr: int, wide: bool) -> Array:
	var frames: Dictionary = _taunt_data.data.frames
	return frames.get(WIDE + str(nr), frames[str(nr)]) if wide else frames[str(nr)]

## De schaduw op de grond die bij deze houding hoort
func draw_shadow(canvas: CanvasItem, pose: String, ground: Transform2D, alpha := 1.0) -> void:
	_draw_shadow(canvas, _pose_frame(pose), _texture, 1.0, ground, alpha)

func draw_style_shadow(canvas: CanvasItem, nr: int, ground: Transform2D, alpha := 1.0) -> void:
	var texture := _style_texture(FightStyle.part_of(nr, _look))
	if texture == null:
		draw_shadow(canvas, "idle", ground, alpha)
		return
	_draw_shadow(canvas, _style_frames[nr], texture, _style_zoom, ground, alpha)

func _pose_frame(pose: String) -> Array:
	return _frames.get(pose, _frames.idle)

func _place(ground: Transform2D) -> Transform2D:
	return ground * Transform2D(0, Vector2(SCALE * _width, SCALE), 0, Vector2.ZERO)

func _draw_shadow(canvas: CanvasItem, frame: Array, texture: Texture2D, zoom: float, ground: Transform2D, alpha: float) -> void:
	if frame[SHADOW] is Array:
		canvas.draw_set_transform_matrix(_place(ground))
		_draw_piece(canvas, texture, frame[SHADOW], zoom * SHADOW_ZOOM, Color(1, 1, 1, alpha))

func _draw_frame(canvas: CanvasItem, frame: Array, texture: Texture2D, zoom: float, ground: Transform2D, carries: String, wounds: int) -> void:
	var place := _place(ground)
	canvas.draw_set_transform_matrix(place)
	_draw_piece(canvas, texture, frame, zoom)
	if not _head.is_empty():
		canvas.draw_set_transform_matrix(place * _head_place(frame))
		_draw_piece(canvas, _head_texture, _head[int(frame[15])], 1.0)
		canvas.draw_set_transform_matrix(place)
		if frame[FRONT] is Array:
			_draw_piece(canvas, texture, frame[FRONT], zoom)
	if wounds > 0:
		_draw_wounds(canvas, place, frame, wounds)
	if carries == "":
		return
	var hand := Vector2(frame[6], frame[7])
	canvas.draw_set_transform_matrix(place * Transform2D(frame[8], Vector2.ONE / SCALE, 0, hand))
	draw_prop(canvas, carries)
	# De vuist nog eens over het wapen heen, zodat hij het echt vasthoudt
	var corner := Vector2(frame[4], frame[5])
	var size: float = FISTS[_look]
	var fist := Rect2(hand - Vector2.ONE * size, Vector2.ONE * size * 2).intersection(Rect2(corner, Vector2(frame[2], frame[3]) / zoom))
	canvas.draw_set_transform_matrix(place)
	canvas.draw_texture_rect_region(texture, fist, Rect2((fist.position - corner) * zoom + Vector2(frame[0], frame[1]), fist.size * zoom))

## Een schim van een beeld in deze kleur, voor achter iemand die uithaalt
func draw_ghost(canvas: CanvasItem, nr: int, ground: Transform2D, color: Color) -> void:
	var texture := _style_texture(FightStyle.part_of(nr, _look))
	if texture == null:
		return
	var frame: Array = _style_frames[nr]
	var place := _place(ground)
	canvas.draw_set_transform_matrix(place)
	_draw_piece(canvas, texture, frame, _style_zoom, color)
	if not _head.is_empty():
		canvas.draw_set_transform_matrix(place * _head_place(frame))
		_draw_piece(canvas, _head_texture, _head[int(frame[15])], 1.0, color)

## Waar het losse hoofd komt, vanaf de voeten
static func _head_place(frame: Array) -> Transform2D:
	return Transform2D(frame[14], Vector2(-1 if frame[MIRRORED] else 1, 1), 0, Vector2(frame[12], frame[13]))

## Een stuk uit een plaatje: plek en maat in het plaatje, en waar de linkerbovenhoek komt
static func _draw_piece(canvas: CanvasItem, texture: Texture2D, piece: Array, zoom: float, color := Color.WHITE) -> void:
	var size := Vector2(piece[2], piece[3])
	canvas.draw_texture_rect_region(texture, Rect2(Vector2(piece[4], piece[5]), size / zoom), Rect2(Vector2(piece[0], piece[1]), size), color)

## Waar het midden van het lichaam in een beeld van een vechtstijl is, vanaf de voeten en kijkend naar rechts
func style_middle(nr: int) -> float:
	var frame: Array = _style_frames[nr]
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
