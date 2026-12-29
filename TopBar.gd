class_name TopBar
extends Control

## De balk boven aan elk scherm, met links een vierkante knop en de titel. Rechts komt in het spel het
## geld te staan, zie MoneyBadge.

const HEIGHT := 95.0
const BUTTON := 60.0
const MARGIN := 18.0
const TITLE_SIZE := 34

var button := Button.new()
var title := Label.new()
var _icon: String
var _right := MARGIN          # zoveel ruimte blijft rechts vrij

func _init(icon: String, text: String, color: Color, width: float) -> void:
	_icon = icon
	size = Vector2(width, HEIGHT)
	theme = MenuTheme.create()
	button.position = Vector2(MARGIN, 16)
	button.size = Vector2.ONE * BUTTON
	button.focus_mode = Control.FOCUS_NONE
	button.draw.connect(func(): MenuIcon.draw(button, _icon, button.size / 2 + Vector2(2, 0), 32, MenuTheme.CREAM))
	button.visibility_changed.connect(_place_title)
	add_child(button)
	title.text = text
	title.uppercase = true
	title.theme_type_variation = "Heading"
	title.add_theme_constant_override("outline_size", 0)
	title.add_theme_color_override("font_color", color)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(title)
	resized.connect(_place_title)
	_place_title()

## Zet rechts nog een knop met een icoon
func add_action(icon: String, action: Callable) -> void:
	var other := Button.new()
	other.size = Vector2.ONE * BUTTON
	var place := func(): other.position = Vector2(size.x - MARGIN - BUTTON, 16)
	resized.connect(place)
	place.call()
	other.focus_mode = Control.FOCUS_NONE
	other.draw.connect(func(): MenuIcon.draw(other, icon, other.size / 2 + Vector2(2, 0), 32, MenuTheme.CREAM))
	other.pressed.connect(action)
	add_child(other)
	keep_right_free(BUTTON + MARGIN * 2)

## Laat rechts naast de titel zoveel ruimte vrij, gemeten vanaf de rand van het scherm
func keep_right_free(width: float) -> void:
	_right = maxf(MARGIN, width)
	_place_title()

func show_title(text: String) -> void:
	title.text = text
	_place_title()

func _place_title() -> void:
	var left := MARGIN + (BUTTON + 18 if button.visible else 0.0)
	var room := size.x - left - _right
	var font_size := TITLE_SIZE   # een lange titel wordt iets kleiner geschreven
	while font_size > 20 and TitleLogo.FONT.get_string_size(title.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	title.add_theme_font_size_override("font_size", font_size)
	title.position = Vector2(left, 0)
	title.size = Vector2(room, HEIGHT - 3)

func _draw() -> void:
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)],
		[MenuTheme.BACK, MenuTheme.BACK, MenuTheme.BAR, MenuTheme.BAR])
	draw_rect(Rect2(0, size.y - 3, size.x, 3), MenuTheme.EDGE)
