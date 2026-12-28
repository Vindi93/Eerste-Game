class_name MenuTheme
extends RefCounted

## Hoe de knoppen en schuiven van het hoofdmenu eruitzien. Eén knop, zoals New game, mag goud zijn.

const DARK := Color(0.05, 0.045, 0.1, 0.9)
const EDGE := Color("e3202b")
const GOLD := Color("ffc23c")
const INK := Color("07070d")
const CREAM := Color("fff1da")
const SLANT := 0.1

static func create() -> Theme:
	var theme := Theme.new()
	_style_buttons(theme, "Button", DARK, EDGE, CREAM)
	theme.add_type("GoldButton")
	theme.set_type_variation("GoldButton", "Button")
	_style_buttons(theme, "GoldButton", GOLD, Color("fff0c4"), Color("1a1020"))
	theme.set_font("font", "GoldButton", TitleLogo.FONT)
	theme.add_type("BigButton")
	theme.set_type_variation("BigButton", "Button")
	theme.set_font("font", "BigButton", TitleLogo.FONT)
	theme.add_type("Heading")
	theme.set_type_variation("Heading", "Label")
	theme.set_font("font", "Heading", TitleLogo.FONT)
	theme.set_color("font_color", "Heading", GOLD)
	theme.set_color("font_outline_color", "Heading", INK)
	theme.set_constant("outline_size", "Heading", 14)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.16)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	theme.set_stylebox("slider", "HSlider", track)
	for state in ["grabber_area", "grabber_area_highlight"]:
		var filled := track.duplicate()
		filled.bg_color = EDGE
		theme.set_stylebox(state, "HSlider", filled)
	return theme

static func _style_buttons(theme: Theme, type: String, back: Color, edge: Color, text: Color) -> void:
	theme.set_stylebox("normal", type, _box(back, edge))
	theme.set_stylebox("hover", type, _box(back.lightened(0.12), edge))
	theme.set_stylebox("pressed", type, _box(back.lerp(edge, 0.45), Color.WHITE))
	theme.set_stylebox("disabled", type, _box(Color(back, 0.5), Color(edge, 0.3)))
	theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, type, text)

static func _box(back: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = back
	box.border_color = edge
	box.set_border_width_all(2)
	box.border_width_left = 9
	box.set_corner_radius_all(5)
	box.skew = Vector2(SLANT, 0)
	box.shadow_color = Color(edge, 0.22)
	box.shadow_size = 9
	box.content_margin_left = 18
	box.content_margin_right = 18
	return box
