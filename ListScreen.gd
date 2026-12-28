class_name ListScreen
extends ColorRect

## Schermvullende lijst met een titel erboven en een knop Close eronder.

const ICON := 80.0
const MARGIN := 24

var list := VBoxContainer.new()
var scroll := ScrollContainer.new()
var heading: Label
var close_button := Button.new()
var _list_tabs := {}   # naam van een tab -> haar knop

func _init(title: String, title_color: Color, screen: Vector2, on_close: Callable) -> void:
	color = Color(0.08, 0.08, 0.1)
	size = screen

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	heading = make_label(title, 34, title_color)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(heading)

	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(0, 100)
	close_button.add_theme_font_size_override("font_size", 30)
	close_button.pressed.connect(on_close)
	vbox.add_child(close_button)

## Houdt rechts naast de titel ruimte vrij, gemeten vanaf de rand van het scherm
func keep_right_free(width: float) -> void:
	var space := StyleBoxEmpty.new()
	space.content_margin_right = maxf(0, width - MARGIN)
	heading.add_theme_stylebox_override("normal", space)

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
		button.focus_mode = Control.FOCUS_NONE
		row.add_child(button)
		_list_tabs[tab] = button

## Laat zien welke tab open is en maakt de lijst leeg voor wat daarin hoort
func open_tab(tab: String) -> void:
	for other in _list_tabs:
		for state in ["normal", "hover", "pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("6b5a1e") if other == tab else Color(0.17, 0.17, 0.22)
			style.border_color = Color.WHITE if other == tab else Color(0.32, 0.32, 0.4)
			style.set_border_width_all(3 if other == tab else 1)
			style.set_corner_radius_all(10)
			style.set_content_margin_all(10)
			_list_tabs[other].add_theme_stylebox_override(state, style)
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
	var panel := make_panel()
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	if icon != "":
		var picture := Control.new()
		picture.custom_minimum_size = Vector2.ONE * ICON
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.draw.connect(func():
			var style := StyleBoxFlat.new()
			style.bg_color = icon_color
			style.set_corner_radius_all(16)
			picture.draw_style_box(style, Rect2(0, 0, ICON, ICON))
			BuildingIcon.draw(picture, icon, Vector2.ONE * ICON / 2, 48, Color.WHITE, icon_color))
		row.add_child(picture)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	box.add_child(make_label(title, 28))
	return box

static func make_label(text: String, font_size: int, text_color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	return label

## Tekst die over meerdere regels mag lopen
static func make_text(text: String, font_size: int, text_color := Color.WHITE) -> Label:
	var label := make_label(text, font_size, text_color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

static func make_button(text: String, action: Callable, enabled := true, text_color := Color.WHITE) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(0, 70)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een knop beginnen met scrollen
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", text_color)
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
	button.custom_minimum_size = Vector2(190, 60)
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(button)
	return row

## Achtergrond van één regel in de lijst
static func make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS   # zodat je overal kunt scrollen
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.17, 0.22)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	return panel

## Knoppen waarvan er één gekozen is. Elke keuze is [tekst, gekozen, kan het, actie, eventueel een kleur].
static func make_choices(choices: Array, columns: int, color: Color) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for choice in choices:
		var button := make_button(choice[0], choice[3], choice[2])
		var tint: Color = choice[4] if choice.size() > 4 else color
		for state in ["normal", "hover", "pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = tint.darkened(0.35) if choice[1] else Color(0.24, 0.24, 0.3)
			style.border_color = Color.WHITE if choice[1] else Color(0.36, 0.36, 0.44)
			style.set_border_width_all(3 if choice[1] else 1)
			style.set_corner_radius_all(10)
			button.add_theme_stylebox_override(state, style)
		grid.add_child(button)
	return grid

## Een grote gouden knop voor waar het scherm om draait. Hij blijft onder de lijst staan.
func add_main_button(text: String, action: Callable) -> Button:
	var button := make_button(text, action, true, Figure.INK)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Figure.GOLD.darkened(0.15) if state == "pressed" else Figure.GOLD
		style.set_corner_radius_all(14)
		button.add_theme_stylebox_override(state, style)
	for state in ["font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Figure.INK)
	button.custom_minimum_size.y = 100
	button.add_theme_font_size_override("font_size", 28)
	scroll.add_sibling(button)
	return button
