class_name NavBar
extends Control

## De balk onder aan de kaart en de lijsten in het spel, met de schermen waar je naartoe kunt en de knop
## om je beurt te beëindigen.

signal chosen(tab: String)
signal end_turn_pressed

const HEIGHT := 137.0
const MAX_WIDTH := 900.0       # op een breed scherm staan de knoppen in het midden
const END_BUTTON := Vector2(178, 92)
const MARGIN := 14.0
const TABS := {"map": "Map", "troops": "Troops", "inventory": "Inventory", "money": "Money", "log": "Log"}
const ICON := 38.0
const TEXT_SIZE := 18
const QUIET := Color("b9adc4")

var _tab := "map"              # welk scherm open is
var _titles := TABS.duplicate()
var _hints := {}               # tab -> of er iets te doen is
var _active := true
var _buttons := {}
var _end := Button.new()

func _init(width: float) -> void:
	size = Vector2(width, HEIGHT)
	theme = MenuTheme.create()
	var room := minf(width, MAX_WIDTH) - MARGIN * 2
	var left := (width - room) / 2
	var each := (room - END_BUTTON.x - 14) / TABS.size()
	for tab in TABS:
		var button := ListScreen.make_cover(chosen.emit.bind(tab))
		button.position = Vector2(left, 3)
		button.size = Vector2(each, HEIGHT - 3)
		button.draw.connect(_draw_tab.bind(button, tab))
		add_child(button)
		_buttons[tab] = button
		left += each
	_end.text = "END TURN"
	_end.theme_type_variation = MenuTheme.GOLD_BUTTON
	_end.add_theme_font_size_override("font_size", 32)
	_end.focus_mode = Control.FOCUS_NONE
	_end.position = Vector2(left + 10, 3 + (HEIGHT - 3 - END_BUTTON.y) / 2)
	_end.size = END_BUTTON
	_end.pressed.connect(end_turn_pressed.emit)
	add_child(_end)

func show_tab(tab: String) -> void:
	_tab = tab
	_redraw()

func set_title(tab: String, text: String) -> void:
	if _titles[tab] != text:
		_titles[tab] = text
		_redraw()

## Zet een rood bolletje bij een scherm waar iets te doen is
func set_hint(tab: String, on: bool) -> void:
	_hints[tab] = on
	_redraw()

## Buiten de beurt van de speler doen de knoppen niets
func set_active(active: bool) -> void:
	_active = active
	_end.disabled = not active
	for button: Button in _buttons.values():
		button.disabled = not active
	_redraw()

func _redraw() -> void:
	for button: Button in _buttons.values():
		button.queue_redraw()

func _draw_tab(button: Button, tab: String) -> void:
	var color := MenuTheme.OFF_EDGE if not _active else MenuTheme.GOLD if tab == _tab else QUIET
	var middle := Vector2(button.size.x / 2, 50)
	MenuIcon.draw(button, tab, middle, ICON, color)
	button.draw_string(ThemeDB.fallback_font, Vector2(0, 95), _titles[tab], HORIZONTAL_ALIGNMENT_CENTER, button.size.x, TEXT_SIZE, color)
	if _active and _hints.get(tab, false):
		var spot := middle + Vector2(20, -17)
		button.draw_circle(spot, 14, MenuTheme.BAR, true, -1, true)
		button.draw_circle(spot, 11, MenuTheme.EDGE, true, -1, true)
		button.draw_string(TitleLogo.FONT, spot + Vector2(-11, 7), "!", HORIZONTAL_ALIGNMENT_CENTER, 22, 18, Color.WHITE)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0f0d1e"))
	draw_rect(Rect2(0, 0, size.x, 3), MenuTheme.EDGE)
