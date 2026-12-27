class_name TitleLogo
extends Node2D

## De naam van het spel als neonreclame. (0, 0) is het midden van de onderkant van de letters.

const TEXT := "EERSTE GAME"             # de naam op het startscherm
const TAGLINE := "EIGHT BOSSES. ONE CITY."
const FONT := preload("res://menu/Anton-Regular.ttf")
const NEON := Color("ff2f78")
const INK := Color("07070d")
const WIDTH := 640.0                    # zo breed worden de letters
const TILT := -0.045

var power := 1.0                        # 0 = de neon is uit
var _glow := Node2D.new()
var _tubes := Node2D.new()
var _font_size := 100
var _text_width := 0.0
var _flicker := 0.0                     # zoveel seconden hapert de neon nog
var _until_flicker := 5.0

func _init() -> void:
	_font_size = int(100 * WIDTH / _width_of(TEXT, 100))
	_text_width = _width_of(TEXT, _font_size)
	transform = Transform2D(TILT, Vector2.ONE, -0.12, Vector2.ZERO)

	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_tubes.draw.connect(_draw_tubes)
	add_child(_tubes)

	var letters := Node2D.new()
	var gold := ShaderMaterial.new()
	gold.shader = preload("res://menu/logo.gdshader")
	gold.set_shader_parameter("top", -_font_size * 0.88)
	letters.material = gold
	letters.draw.connect(func(): _write(letters, TEXT, _font_size, Vector2.ZERO, Color.WHITE))
	add_child(letters)

	var tagline := Node2D.new()
	tagline.draw.connect(func():
		_write(tagline, TAGLINE, 30, Vector2(0, 52), INK, 12)
		_write(tagline, TAGLINE, 30, Vector2(0, 52), Color("ffe9c9")))
	add_child(tagline)

func _process(delta: float) -> void:
	_until_flicker -= delta
	if _until_flicker < 0:
		_until_flicker = randf_range(4, 11)
		_flicker = randf_range(0.15, 0.5)
	_flicker = maxf(0, _flicker - delta)
	var shine := power * (0.35 if _flicker > 0 and randf() < 0.5 else 1.0)
	_glow.modulate.a = shine
	_tubes.modulate = Color.WHITE.lerp(Color(0.35, 0.3, 0.4), 1 - shine)

static func _width_of(text: String, font_size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

## outline = 0: de letters zelf, anders alleen een rand van zoveel pixels
func _write(canvas: Node2D, text: String, font_size: int, at: Vector2, color: Color, outline := 0) -> void:
	at.x -= _width_of(text, font_size) / 2
	if outline > 0:
		canvas.draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, color)
	else:
		canvas.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw_glow() -> void:
	for size in [92, 74, 58, 44]:
		_write(_glow, TEXT, _font_size, Vector2.ZERO, Color(NEON, 0.13), size)

## Zwarte letters met een roze buis eromheen
func _draw_tubes() -> void:
	_write(_tubes, TEXT, _font_size, Vector2(5, 8), INK, 40)
	_write(_tubes, TEXT, _font_size, Vector2.ZERO, INK, 38)
	_write(_tubes, TEXT, _font_size, Vector2.ZERO, NEON, 30)
	_write(_tubes, TEXT, _font_size, Vector2.ZERO, Color("ffc4d8"), 24)
	_write(_tubes, TEXT, _font_size, Vector2.ZERO, INK, 20)
