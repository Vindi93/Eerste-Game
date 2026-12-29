class_name CityNews
extends Control

## Groot nieuws over de stad, een paar tellen boven op de kaart: een bende wordt te sterk of heeft de stad in
## handen. Er is niets voor nodig om verder te spelen.

const SIZE := Vector2(940, 136)
const FACE := Rect2(22, 14, 92, 108)
const SHOWN := 7.0             # seconden in beeld

var _gang: Gang
var _face: String
var _title: String
var _text: String

func _init(gang: Gang, face: String, title: String, text: String) -> void:
	_gang = gang
	_face = face
	_title = title.to_upper()
	_text = text
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var end := position.y
	position.y -= 30
	modulate.a = 0
	var tween := create_tween()
	tween.tween_property(self, "position:y", end, 0.3).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(self, "modulate:a", 1.0, 0.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.6).set_delay(SHOWN)
	tween.tween_callback(queue_free)

func _draw() -> void:
	var back := MenuTheme.box(MenuTheme.BACK, _gang.color, 2)
	back.border_width_left = 8
	draw_style_box(back, Rect2(Vector2.ZERO, SIZE))
	if _face != "":
		Mugshot.draw(self, _gang.type, _face, FACE, _gang.color)
	var left := FACE.end.x + 22
	_write(_title, TitleLogo.FONT, Vector2(left, 60), 42, _gang.color.lightened(0.3))
	_write(_text, ThemeDB.fallback_font, Vector2(left, 102), 24, MenuTheme.CREAM)

func _write(text: String, font: Font, at: Vector2, font_size: int, color: Color) -> void:
	while font_size > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > SIZE.x - at.x - 18:
		font_size -= 1
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
