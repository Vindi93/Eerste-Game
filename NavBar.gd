class_name NavBar
extends TopBar

## De balk boven aan het spel: de menuknop en de beurt, de schermen waar je naartoe kunt, en rechts het
## geld (zie MoneyBadge) en de knop om je beurt te beëindigen. In een scherm zonder eigen tab, zoals dat
## van een gebouw, staan links een pijl terug en de titel daarvan.

signal chosen(tab: String)
signal end_turn_pressed

const TABS := {"map": "Map", "troops": "Troops", "inventory": "Inventory", "money": "Money", "log": "Log"}
const END_BUTTON := Vector2(226, 70)
const TITLE_ROOM := 380.0      # zoveel ruimte is er links voor de knop en de titel
const ICON := 34.0
const TEXT_SIZE := 24
const KEY := Vector2(28, 28)   # het vakje met de sneltoets
const QUIET := Color("b9adc4")

var _tab := "map"              # welk scherm open is
var _titles := TABS.duplicate()
var _hints := {}               # tab -> of er iets te doen is
var _active := true
var _buttons := {}
var _end := Button.new()
var _turn := ""                # wat er staat als er geen ander scherm open is

func _init(width: float) -> void:
	super("menu", "", MenuTheme.GOLD, width)
	for tab in TABS:
		var tab_button := ListScreen.make_cover(chosen.emit.bind(tab))
		tab_button.draw.connect(_draw_tab.bind(tab_button, tab))
		add_child(tab_button)
		_buttons[tab] = tab_button
	_place_tabs()
	_end.text = "END TURN"
	_end.theme_type_variation = MenuTheme.GOLD_BUTTON
	_end.add_theme_font_size_override("font_size", 32)
	_end.focus_mode = Control.FOCUS_NONE
	_end.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_end.size = END_BUTTON
	_end.pressed.connect(end_turn_pressed.emit)
	add_child(_end)
	resized.connect(_place_end)
	_place_end()

func _place_end() -> void:
	_end.position = Vector2(size.x - END_BUTTON.x - 24, (HEIGHT - 3 - END_BUTTON.y) / 2)
	keep_right_free(size.x - TITLE_ROOM + 24)

## Elke tab is zo breed als zijn tekst
func _place_tabs() -> void:
	var x := TITLE_ROOM
	for tab in TABS:
		var text := ThemeDB.fallback_font.get_string_size(_titles[tab], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
		_buttons[tab].position = Vector2(x, 0)
		_buttons[tab].size = Vector2(126 + text, HEIGHT - 3)
		x += 132 + text

## Welk scherm open is. Een scherm zonder eigen tab geeft zijn titel mee, dan komt er een pijl terug.
func show_tab(tab: String, screen_title := "") -> void:
	_tab = tab
	_icon = "menu" if screen_title == "" else "back"
	button.queue_redraw()
	show_title(_turn if screen_title == "" else screen_title)
	_redraw()

func is_back() -> bool:
	return _icon == "back"

func show_turn(text: String) -> void:
	_turn = text
	if not is_back():
		show_title(text)

func set_title(tab: String, text: String) -> void:
	if _titles[tab] != text:
		_titles[tab] = text
		_place_tabs()
		_redraw()

## Zet een rood bolletje bij een scherm waar iets te doen is
func set_hint(tab: String, on: bool) -> void:
	_hints[tab] = on
	_redraw()

## Buiten de beurt van de speler doen de knoppen niets
func set_active(active: bool) -> void:
	_active = active
	button.visible = active
	_end.disabled = not active
	for tab_button: Button in _buttons.values():
		tab_button.disabled = not active
	_redraw()

func is_active() -> bool:
	return _active

## Na het einde van het spel blijft alleen de titel staan
func hide_tabs() -> void:
	_end.hide()
	for tab_button: Button in _buttons.values():
		tab_button.hide()

func _redraw() -> void:
	for tab_button: Button in _buttons.values():
		tab_button.queue_redraw()

func _draw_tab(canvas: Button, tab: String) -> void:
	var color := MenuTheme.OFF_EDGE if not _active else MenuTheme.GOLD if tab == _tab else QUIET
	if tab == _tab and _active:
		canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(MenuTheme.GOLD, 0.1))
		canvas.draw_rect(Rect2(0, canvas.size.y - 5, canvas.size.x, 5), MenuTheme.GOLD)
	MenuIcon.draw(canvas, tab, Vector2(36, 46), ICON, color)
	canvas.draw_string(ThemeDB.fallback_font, Vector2(64, 54), _titles[tab], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, color)
	var key := Rect2(Vector2(canvas.size.x - 46, 33), KEY)
	canvas.draw_style_box(MenuTheme.box(MenuTheme.FIELD, MenuTheme.FIELD_EDGE if _active else MenuTheme.CARD_EDGE), key)
	canvas.draw_string(ThemeDB.fallback_font, key.position + Vector2(0, 20), str(TABS.keys().find(tab) + 1),
		HORIZONTAL_ALIGNMENT_CENTER, KEY.x, 17, MenuTheme.DIM if _active else MenuTheme.OFF_EDGE)
	if _active and _hints.get(tab, false):
		var spot := Vector2(53, 29)
		canvas.draw_circle(spot, 14, MenuTheme.BAR, true, -1, true)
		canvas.draw_circle(spot, 11, MenuTheme.EDGE, true, -1, true)
		canvas.draw_string(TitleLogo.FONT, spot + Vector2(-11, 7), "!", HORIZONTAL_ALIGNMENT_CENTER, 22, 18, Color.WHITE)
