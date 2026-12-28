class_name TitleLogo
extends Node2D

## De naam van het spel, City of Gangs, met een neonrand die af en toe hapert. (0, 0) is het midden
## van de onderkant. De tekening zelf is menu/logo.webp, de gloed eromheen menu/logo_glow.webp.

const FONT := preload("res://menu/Anton-Regular.ttf")   # ook voor de knoppen, zie MenuTheme
const INK := Color("07070d")
const LOGO := preload("res://menu/logo.webp")
const GLOW := preload("res://menu/logo_glow.webp")
const SIZE := Vector2(720, 436)

var power := 1.0                        # 0 = de neon is uit
var _glow := Node2D.new()
var _flicker := 0.0                     # zoveel seconden hapert de neon nog
var _until_flicker := 5.0

func _init() -> void:
	var area := Rect2(Vector2(-SIZE.x / 2, -SIZE.y), SIZE)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(func(): _glow.draw_texture_rect(GLOW, area, false))
	add_child(_glow)
	var letters := Node2D.new()
	letters.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	letters.draw.connect(func(): letters.draw_texture_rect(LOGO, area, false))
	add_child(letters)

func _process(delta: float) -> void:
	_until_flicker -= delta
	if _until_flicker < 0:
		_until_flicker = randf_range(4, 11)
		_flicker = randf_range(0.15, 0.5)
	_flicker = maxf(0, _flicker - delta)
	_glow.modulate.a = power * (0.25 if _flicker > 0 and randf() < 0.5 else 0.85)
