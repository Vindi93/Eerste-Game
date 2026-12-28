class_name ListScreen
extends ColorRect

## Schermvullende lijst met een balk erboven, met daarin een pijl terug en de titel.

const ICON := 80.0
const MARGIN := 20
const MAX_WIDTH := 900.0   # op een breed scherm wordt de lijst niet breder dan dit

var list := VBoxContainer.new()
var scroll := ScrollContainer.new()
var bar: TopBar
var heading: Label
var close_button := Button.new()   # alleen zichtbaar als onderaan een knop nodig is, zie show_close
var _list_tabs := {}   # naam van een tab -> haar knop

func _init(title: String, title_color: Color, screen: Vector2, on_close: Callable) -> void:
	color = MenuTheme.BACK
	size = screen
	theme = MenuTheme.create()

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = TopBar.HEIGHT
	var side := maxi(MARGIN, roundi((screen.x - MAX_WIDTH) / 2))
	margin.add_theme_constant_override("margin_left", side)
	margin.add_theme_constant_override("margin_right", side)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	bar = TopBar.new("back", title, MenuTheme.GOLD if title_color == Figure.GOLD else title_color, screen.x)
	bar.button.pressed.connect(close_button.pressed.emit)
	heading = bar.title
	add_child(bar)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	close_button.visible = false
	close_button.custom_minimum_size = Vector2(0, 90)
	close_button.add_theme_font_size_override("font_size", 28)
	close_button.pressed.connect(on_close)
	vbox.add_child(close_button)

## Zet ook onderaan een knop om het scherm te verlaten, voor als dat meer doet dan alleen teruggaan. Met
## only_way vervalt de pijl bovenaan, zodat je er niet per ongeluk op tikt.
func show_close(text: String, only_way := false) -> void:
	close_button.text = text.to_upper()
	close_button.visible = true
	bar.button.visible = not only_way

## Houdt rechts naast de titel ruimte vrij, gemeten vanaf de rand van het scherm
func keep_right_free(width: float) -> void:
	bar.keep_right_free(width)

## Zet iets tussen de titel en de lijst, dat blijft staan tijdens het scrollen
func add_header(header: Control) -> void:
	scroll.add_sibling(header)
	scroll.get_parent().move_child(header, scroll.get_index())

## Zet tabs boven de lijst. titles is naam -> tekst, on_tab krijgt de naam van de tab.
func add_tabs(titles: Dictionary, on_tab: Callable) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	add_header(row)
	for tab in titles:
		var button := make_button(titles[tab], on_tab.bind(tab))
		button.add_theme_font_size_override("font_size", 22)
		button.custom_minimum_size.y = 56
		row.add_child(button)
		_list_tabs[tab] = button

## Laat zien welke tab open is en maakt de lijst leeg voor wat daarin hoort
func open_tab(tab: String) -> void:
	for other in _list_tabs:
		style_choice(_list_tabs[other], other == tab)
	clear_list()

func clear_list() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()

## Zet de lijst terug op een eerdere plek, bijvoorbeeld na een aankoop
func scroll_to(value: int) -> void:
	# Pas na twee frames is bekend hoe lang de lijst is
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = value

## Voegt een blok met een kop toe, eventueel met een gebouw als plaatje. Geeft de kolom terug
## waar de rest van de inhoud in kan.
func add_box(title: String, icon := "", icon_color := Color.WHITE) -> VBoxContainer:
	var panel := make_panel(icon_color if icon != "" else MenuTheme.FIELD_EDGE)
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	if icon != "":
		var picture := Control.new()
		picture.custom_minimum_size = Vector2.ONE * ICON
		picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.draw.connect(func():
			var style := StyleBoxFlat.new()
			style.bg_color = icon_color
			style.set_corner_radius_all(5)
			picture.draw_style_box(style, Rect2(0, 0, ICON, ICON))
			BuildingIcon.draw(picture, icon, Vector2.ONE * ICON / 2, 48, Color.WHITE, icon_color))
		row.add_child(picture)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	box.add_child(make_heading(title))
	return box

## De kop van een kaartje of van een stuk van de lijst
static func make_heading(text: String, text_color := MenuTheme.GOLD, font_size := 27) -> Label:
	var label := make_label(text, font_size, text_color)
	label.uppercase = true
	label.add_theme_font_override("font", TitleLogo.FONT)
	return label

## Een kop boven een stuk van de lijst, met rechts ernaast een korte tekst
func add_section(title: String, note := "") -> void:
	var row := HBoxContainer.new()
	list.add_child(row)
	var label := make_heading(title, MenuTheme.GOLD, 29)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(make_label(note, 20, MenuTheme.DIM))

static func make_label(text: String, font_size: int, text_color := MenuTheme.CREAM) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	return label

## Tekst die over meerdere regels mag lopen
static func make_text(text: String, font_size: int, text_color := MenuTheme.CREAM) -> Label:
	var label := make_label(text, font_size, text_color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

## Met main wordt het een gouden knop, voor wat de speler hier waarschijnlijk wil doen
static func make_button(text: String, action: Callable, enabled := true, main := false) -> Button:
	var button := Button.new()
	button.text = text.to_upper()
	button.disabled = not enabled
	if main:
		button.theme_type_variation = MenuTheme.GOLD_BUTTON
	button.custom_minimum_size = Vector2(0, 66)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een knop beginnen met scrollen
	button.add_theme_font_size_override("font_size", 25)
	button.pressed.connect(action)
	return button

## Een onzichtbare knop om over iets heen te leggen, zodat je het hele vlak kunt aantikken
static func make_cover(action: Callable) -> Button:
	var button := Button.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook hier beginnen met scrollen
	button.pressed.connect(action)
	return button

## Waar iemand op de kaart is, met een knop om naar dat blok te gaan
static func make_place(node: MapNode, on_go: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := make_text("Now at: " + node.place_name(), 22)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var button := make_button("Go to block", on_go)
	button.custom_minimum_size = Vector2(190, 58)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(button)
	return row

## Achtergrond van één regel in de lijst, eventueel met links een gekleurde streep
static func make_panel(stripe := Color.TRANSPARENT) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS   # zodat je overal kunt scrollen
	var style := MenuTheme.box(MenuTheme.CARD, MenuTheme.CARD_EDGE)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	if stripe.a > 0:
		style.content_margin_left = 20
		panel.draw.connect(func(): MenuTheme.draw_stripe(panel, panel.size.y, stripe))
	return panel

## Laat zien of een regel gekozen is, in de kleur van de bende
static func mark_row(row: PanelContainer, chosen: bool, color: Color) -> void:
	row.modulate = Color.WHITE if chosen else Color(1, 1, 1, 0.5)
	var style: StyleBoxFlat = row.get_theme_stylebox("panel")
	style.border_color = color if chosen else MenuTheme.CARD_EDGE
	style.set_border_width_all(3 if chosen else 1)

## Knoppen waarvan er één gekozen is. Elke keuze is [tekst, gekozen, kan het, actie, eventueel een kleur].
static func make_choices(choices: Array, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for choice in choices:
		var button := make_button(choice[0], choice[3], choice[2])
		button.add_theme_font_size_override("font_size", 22)
		style_choice(button, choice[1], choice[4] if choice.size() > 4 else MenuTheme.GOLD)
		grid.add_child(button)
	return grid

## Een vakje om uit te kiezen. Het gekozen vakje is goud, of krijgt de kleur van zijn bende.
static func style_choice(button: Button, chosen: bool, tint := MenuTheme.GOLD) -> void:
	var gold := tint == MenuTheme.GOLD
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := MenuTheme.box(MenuTheme.FIELD, MenuTheme.FIELD_EDGE, 2)
		if chosen:
			style.bg_color = tint if gold else tint.darkened(0.35)
			style.border_color = MenuTheme.GOLD_EDGE if gold else Color.WHITE
		elif state == "disabled":
			style.border_color = MenuTheme.CARD_EDGE
		style.set_content_margin_all(8)
		button.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, MenuTheme.DARK_TEXT if chosen and gold else MenuTheme.CREAM)

## Vakjes naast elkaar waarvan er één gekozen is. Elke keuze is [tekst, gekozen, actie, kan het].
static func make_segments(choices: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", -2)
	for choice in choices:
		var button := make_button("", choice[2], choice.size() < 4 or choice[3])
		button.text = choice[0]
		button.custom_minimum_size.y = 52
		button.clip_text = true
		button.size_flags_stretch_ratio = 1.0
		button.add_theme_font_override("font", ThemeDB.fallback_font)
		button.add_theme_font_size_override("font_size", 19)
		style_choice(button, choice[1])
		row.add_child(button)
	return row

## Een regel met links een tekst en rechts iets om te bedienen
static func add_line(box: Container, text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 58
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(row)
	var label := make_label(text, 22)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(control)

## Een regel met een schuif en de waarde erachter. on_change krijgt de nieuwe waarde.
static func add_slider(box: Container, text: String, from: int, to: int, value: int, on_change: Callable, text_width := 100) -> SliderLine:
	var line := SliderLine.new(text, from, to, value, on_change, text_width)
	box.add_child(line)
	return line

## Een regel die iets opent, met rechts een korte tekst en een pijltje. Met een icoon komt note eronder.
static func make_link(text: String, note: String, action: Callable, arrow := "next", icon := "") -> Control:
	var area := MarginContainer.new()
	area.custom_minimum_size.y = 58 if icon == "" else 84
	area.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(row)
	if icon != "":
		row.add_child(_make_icon(icon, 36, MenuTheme.GOLD))
	var label := make_label(text, 22 if icon == "" else 25)
	var side := make_label(note, 19 if icon == "" else 18, MenuTheme.GOLD if icon == "" else MenuTheme.DIM)
	if icon == "":
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(side)
	else:
		var texts := VBoxContainer.new()
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", -4)
		texts.add_child(label)
		texts.add_child(side)
		row.add_child(texts)
	row.add_child(_make_icon(arrow, 22, MenuTheme.GOLD))
	area.add_child(make_cover(action))
	return area

static func _make_icon(icon: String, icon_size: float, color_of_icon: Color) -> Control:
	var picture := Control.new()
	picture.custom_minimum_size = Vector2.ONE * icon_size
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func(): MenuIcon.draw(picture, icon, picture.size / 2, icon_size, color_of_icon))
	return picture

## De gekozen stijlen. Aantikken opent een scherm met voorbeelden, zie StyleScreen.
func add_styles(box: Container, with_map := true) -> void:
	for part in ["map", "fights"] if with_map else ["fights"]:
		var holder := MarginContainer.new()
		box.add_child(holder)
		var update := func():
			for child in holder.get_children():
				child.queue_free()
			holder.add_child(make_link("Map style" if part == "map" else "Fight style",
				Style.MAPS[Style.map] if part == "map" else Style.FIGHTS[Style.fights], holder.get_meta("open")))
		holder.set_meta("open", func(): open_over(StyleScreen.new(part, size, update)))
		update.call()

## Legt een ander scherm over dit scherm, tot je het sluit
func open_over(screen: ListScreen) -> void:
	screen.close_button.pressed.connect(screen.queue_free)
	add_child(screen)

## Een grote gouden knop voor waar het scherm om draait. Hij blijft onder de lijst staan.
func add_main_button(text: String, action: Callable) -> Button:
	var button := make_button(text, action, true, true)
	button.custom_minimum_size.y = 96
	button.add_theme_font_size_override("font_size", 32)
	scroll.add_sibling(button)
	return button
