class_name MenuTheme
extends RefCounted

## Hoe alle menu's eruitzien: de kleuren, de knoppen, de schuiven en de kaartjes. In een scherm mag één
## knop goud zijn, zoals New game of End turn, zie GOLD_BUTTON.

const BACK := Color("0b0a16")         # achtergrond van een scherm
const BAR := Color("141126")          # de balken boven en onder
const CARD := Color("19162b")         # een kaartje in een lijst
const CARD_EDGE := Color("39324f")
const FIELD := Color("15112a")        # een knop, of een vak om iets in te kiezen
const FIELD_EDGE := Color("57496f")
const TRACK := Color("352d4a")        # het lege deel van een balkje
const OFF_EDGE := Color("4a4260")     # een knop die nu niet kan
const OFF_TEXT := Color("8d839d")
const EDGE := Color("e3202b")
const GOLD := Color("ffc23c")
const GOLD_EDGE := Color("fff0c4")
const DARK_TEXT := Color("1a1020")    # tekst op goud
const INK := Color("07070d")
const CREAM := Color("fff1da")
const DIM := Color("aaa0b8")
const GREEN := Color("7ddc8a")
const HEALTH := Color("5fce72")
const ORANGE := Color("ff9d5c")
const PERK := Color("c9a6ff")
const SLANT := 0.1

const GOLD_BUTTON := "GoldButton"

static var _theme: Theme

## Het uiterlijk voor elk scherm. Alle knoppen en teksten daarin nemen het over.
static func create() -> Theme:
	if _theme:
		return _theme
	var theme := Theme.new()
	_style_buttons(theme, "Button", FIELD, EDGE, CREAM)
	theme.set_font("font", "Button", TitleLogo.FONT)
	theme.add_type(GOLD_BUTTON)
	theme.set_type_variation(GOLD_BUTTON, "Button")
	_style_buttons(theme, GOLD_BUTTON, GOLD, GOLD_EDGE, DARK_TEXT)
	theme.add_type("BigButton")
	theme.set_type_variation("BigButton", "Button")
	theme.set_color("font_color", "Label", CREAM)
	theme.add_type("Heading")
	theme.set_type_variation("Heading", "Label")
	theme.set_font("font", "Heading", TitleLogo.FONT)
	theme.set_color("font_color", "Heading", GOLD)
	theme.set_color("font_outline_color", "Heading", INK)
	theme.set_constant("outline_size", "Heading", 14)

	var track := StyleBoxFlat.new()
	track.bg_color = TRACK
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	theme.set_stylebox("slider", "HSlider", track)
	for state in ["grabber_area", "grabber_area_highlight"]:
		var filled := track.duplicate()
		filled.bg_color = EDGE
		theme.set_stylebox(state, "HSlider", filled)
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(state, "HSlider", _make_grabber())
	for state in ["normal", "hover", "pressed", "disabled"]:   # een vak dat een lijstje opent
		var choice := box(FIELD, FIELD_EDGE, 2)
		choice.set_content_margin_all(10)
		theme.set_stylebox(state, "OptionButton", choice)
	theme.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	theme.set_font("font", "OptionButton", ThemeDB.fallback_font)
	theme.set_constant("scrollbar_h_separation", "ScrollContainer", 8)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color.TRANSPARENT
	rail.set_content_margin_all(3)
	theme.set_stylebox("scroll", "VScrollBar", rail)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var grabber := box(FIELD_EDGE, FIELD_EDGE, 0)
		grabber.set_corner_radius_all(3)
		theme.set_stylebox(state, "VScrollBar", grabber)
	var field := box(FIELD, FIELD_EDGE, 2)
	field.set_content_margin_all(12)
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, GOLD, 2))
	var popup := box(CARD, FIELD_EDGE, 2)
	popup.set_content_margin_all(12)
	theme.set_stylebox("panel", "PopupMenu", popup)
	_theme = theme
	return theme

## Het rondje van een schuif: licht met een rode rand
static func _make_grabber() -> Texture2D:
	const SIDE := 32
	var picture := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for x in range(SIDE):
		for y in range(SIDE):
			var away := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * SIDE / 2)
			var color := CREAM.lerp(EDGE, clampf(away - 11.5, 0, 1))
			color.a = clampf(15.5 - away, 0, 1)
			picture.set_pixel(x, y, color)
	return ImageTexture.create_from_image(picture)

static func _style_buttons(theme: Theme, type: String, back: Color, edge: Color, text: Color) -> void:
	theme.set_stylebox("normal", type, slanted(back, edge))
	theme.set_stylebox("hover", type, slanted(back.lightened(0.08), edge))
	theme.set_stylebox("pressed", type, slanted(back.lerp(edge, 0.45), Color.WHITE))
	theme.set_stylebox("disabled", type, slanted(FIELD, OFF_EDGE))
	theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, type, text)
	theme.set_color("font_disabled_color", type, OFF_TEXT)

## Een schuin vlak met links een dikke rand, voor knoppen
static func slanted(back: Color, edge: Color) -> StyleBoxFlat:
	var style := box(back, edge, 2)
	style.border_width_left = 7
	style.skew = Vector2(SLANT, 0)
	style.content_margin_left = 16
	style.content_margin_right = 12
	return style

## Een recht vlak met een rand rondom, voor kaartjes en vakken
static func box(back: Color, edge: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = back
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(5)
	return style

## De gekleurde streep links op een kaartje, zie ListScreen.make_panel
static func draw_stripe(canvas: CanvasItem, height: float, color: Color) -> void:
	var stripe := StyleBoxFlat.new()
	stripe.bg_color = color
	stripe.corner_radius_top_left = 5
	stripe.corner_radius_bottom_left = 5
	canvas.draw_style_box(stripe, Rect2(0, 0, 6, height))

## Een balkje dat voor dit deel vol is
static func draw_bar(canvas: CanvasItem, area: Rect2, part: float, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = TRACK
	style.set_corner_radius_all(ceili(area.size.y / 2))
	canvas.draw_style_box(style, area)
	if part > 0:
		style = style.duplicate()
		style.bg_color = color
		canvas.draw_style_box(style, Rect2(area.position, Vector2(maxf(area.size.y, area.size.x * minf(part, 1)), area.size.y)))
