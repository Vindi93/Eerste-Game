class_name RageFlame
extends Node2D

## De vlammetjes rond de voeten van iemand met rage. Hoe meer rage, hoe hoger. Bij wraak om een
## gevallen vriend zijn ze blauw, zodat je het verschil ziet. Elk vlammetje wordt
## één keer getekend en beweegt daarna alleen door het te kantelen en te rekken, dat kost bijna niets.

const OUTER := Color("f2541b")
const INNER := Color("ffc83d")
const REVENGE_OUTER := Color("2a6be0")
const REVENGE_INNER := Color("b4ecff")
const HEIGHT := 20.0         # zo hoog is een vlammetje getekend
const LOWEST := 9.0          # zo hoog branden ze zonder rage...
const PER_LEVEL := 2.0       # ...en zoveel hoger per trap
const POP_HEIGHT := 11.0     # de vlam boven het hoofd, zonder de trappen
const FADE := 0.2            # zoveel seconden duurt het doven
const FLICKER := 11.0

# Per vlammetje: hoe ver opzij het staat en hoe hoog het is vergeleken met de anderen. Het laatste staat vooraan.
const TONGUES: Array[Vector2] = [Vector2(-19, 0.75), Vector2(19, 0.8), Vector2(-10, 1), Vector2(10, 0.95), Vector2(0, 0.8)]

static var _pens := {}       # revenge -> één vlammetje, voor iedereen hetzelfde

var revenge := false         # de vlammen zijn blauw

var _time := randf() * 10.0
var _size := 1.0
var _popped: Node2D = null   # de vlam boven het hoofd
var _left := INF             # zoveel seconden brandt het nog

func _init() -> void:
	position.y = Figure.FEET + 3
	hide()
	for tongue in TONGUES:
		var flame := Node2D.new()
		flame.position.x = tongue.x
		flame.draw.connect(_draw_tongue.bind(flame))
		add_child(flame)

## Zonder duration blijft het branden
func burn(level: int, duration := INF, for_revenge := false) -> void:
	if for_revenge != revenge:
		revenge = for_revenge
		for flame in get_children():
			flame.queue_redraw()
	_left = duration
	modulate.a = 1.0
	_size = (LOWEST + PER_LEVEL * level) / HEIGHT
	_flicker()
	show()

func _process(delta: float) -> void:
	if visible:
		_time += delta
		_flicker()
		_left -= delta / sqrt(Engine.time_scale)   # versneld blijft het iets langer te zien
		modulate.a = clampf(_left / FADE, 0, 1)
		if _left <= 0:
			hide()

## Elk vlammetje beweegt in zijn eigen ritme
func _flicker() -> void:
	for i in range(TONGUES.size()):
		var flame: Node2D = get_child(i)
		var size := _size * TONGUES[i].y
		flame.scale = Vector2(size, size * (1 + sin(_time * FLICKER + i * 2.3) * 0.13))
		flame.skew = sin(_time * FLICKER * 0.64 + i * 1.7) * 0.14

## Eén vlam die boven iemands hoofd opkomt als de rage begint of erger wordt, of bij wraak. height is hoe ver
## boven de voeten. Hij dooft samen met de vlammetjes rond de voeten.
func pop(level: int, height: float) -> void:
	if _popped:
		_popped.queue_free()
	_popped = Node2D.new()
	_popped.position.y = -height
	_popped.scale = Vector2.ZERO
	_popped.z_index = 2   # voor de figuurtjes langs
	_popped.draw.connect(_draw_tongue.bind(_popped))
	add_child(_popped)
	_popped.create_tween().tween_property(_popped, "scale", Vector2.ONE * (POP_HEIGHT + PER_LEVEL * level) / HEIGHT, 0.15) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _draw_tongue(flame: Node2D) -> void:
	if not _pens.has(revenge):
		var pen := Pen.new()
		var edge := _tongue_shape(HEIGHT)
		edge.append(edge[0])
		pen.draw_polyline(edge, Figure.INK, 2.4, true)
		pen.draw_colored_polygon(_tongue_shape(HEIGHT), REVENGE_OUTER if revenge else OUTER)
		pen.draw_set_transform(Vector2(0, -HEIGHT * 0.05))
		pen.draw_colored_polygon(_tongue_shape(HEIGHT * 0.56), REVENGE_INNER if revenge else INNER)
		_pens[revenge] = pen
	_pens[revenge].flush(flame)

## Een druppel met de punt omhoog en de onderkant op y = 0
func _tongue_shape(height: float) -> PackedVector2Array:
	var w := height * 0.36
	var bottom := Vector2.ZERO
	var side := Vector2(-w * 0.2, -height * 0.62)
	var tip := Vector2(0, -height)
	var points := PackedVector2Array()
	for curve in [
			[bottom, Vector2(-w * 1.5, 0), Vector2(-w * 1.05, -height * 0.5), side],
			[side, Vector2(0, -height * 0.75), Vector2(-w * 0.1, -height * 0.9), tip],
			[tip, Vector2(w * 0.5, -height * 0.8), Vector2(w * 1.9, -height * 0.35), bottom]]:
		for i in range(8):
			points.append(curve[0].bezier_interpolate(curve[1], curve[2], curve[3], i / 8.0))
	return points
