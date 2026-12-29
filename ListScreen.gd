class_name ListScreen
extends ColorRect

## Schermvullende lijst met een balk erboven, met daarin een pijl terug en de titel. Met split() komen er
## kolommen naast elkaar, die elk apart scrollen. Wat je toevoegt, komt in de kolom die met use_column()
## gekozen is.

const ICON := 80.0
const FACE := Vector2(80, 100)
const MARGIN := 28
const MAX_WIDTH := 2500.0     # op een heel breed scherm wordt de inhoud niet breder dan dit
const READ_WIDTH := 1300.0    # en één kolom niet breder dan dit, anders lees je slecht
const COLUMN_GAP := 24
const HOVER := Color(1, 1, 1, 0.05)

var list: VBoxContainer         # de lijst in de gekozen kolom...
var scroll: ScrollContainer     # ...en waarin die scrolt
var columns: Array[ScrollContainer] = []
var bar: TopBar
var heading: Label
var close_button := Button.new()   # alleen zichtbaar als onderaan een knop nodig is, zie show_close
var _list_tabs := {}   # naam van een tab -> haar knop
var _margin := MarginContainer.new()
var _frame := HBoxContainer.new()   # de kolommen
var _grid: GridContainer        # hier komen de kaartjes in na start_grid
var _question: Control          # zie ask
var _width := READ_WIDTH        # zo breed mag de inhoud worden
var _under_bar := false

func _init(title: String, title_color: Color, screen: Vector2, on_close: Callable) -> void:
	color = MenuTheme.BACK
	size = screen
	theme = MenuTheme.create()

	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.offset_top = TopBar.HEIGHT
	_margin.add_theme_constant_override("margin_top", 20)
	_margin.add_theme_constant_override("margin_bottom", 20)
	_set_width(READ_WIDTH)
	add_child(_margin)

	bar = TopBar.new("back", title, MenuTheme.GOLD if title_color == Figure.GOLD else title_color, screen.x)
	bar.button.pressed.connect(_go_back)
	heading = bar.title
	add_child(bar)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_margin.add_child(vbox)
	_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_theme_constant_override("separation", COLUMN_GAP)
	vbox.add_child(_frame)
	_add_column(1)
	use_column(0)

	close_button.visible = false
	close_button.custom_minimum_size = Vector2(0, 90)
	close_button.add_theme_font_size_override("font_size", 28)
	close_button.pressed.connect(on_close)
	vbox.add_child(close_button)

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)

## Past zich aan als het venster een andere vorm krijgt, ook door Full screen
func _fit() -> void:
	size = get_viewport_rect().size - Vector2(0, TopBar.HEIGHT if _under_bar else 0.0)
	bar.size.x = size.x
	_set_width(_width)

func _set_width(width: float) -> void:
	_width = width
	var side := maxi(MARGIN, roundi((size.x - width) / 2))
	_margin.add_theme_constant_override("margin_left", side)
	_margin.add_theme_constant_override("margin_right", side)

## Verdeelt het scherm in kolommen. Een breedte boven de 10 is vast, de rest van de ruimte wordt verdeeld
## naar de andere getallen. Doe dit voordat er iets in de lijst staat.
func split(widths: Array) -> void:
	_set_width(MAX_WIDTH)
	_shape_column(columns[0].get_parent(), widths[0])
	for width in widths.slice(1):
		_add_column(width)

func _add_column(width: float) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_shape_column(column, width)
	_frame.add_child(column)
	var roll := ScrollContainer.new()
	roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(roll)
	var inside := VBoxContainer.new()
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.mouse_filter = Control.MOUSE_FILTER_PASS
	inside.add_theme_constant_override("separation", 12)
	roll.add_child(inside)
	columns.append(roll)

static func _shape_column(column: Control, width: float) -> void:
	column.custom_minimum_size.x = width if width > 10 else 1.0
	column.size_flags_horizontal = Control.SIZE_FILL if width > 10 else Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0 if width > 10 else width

func use_column(index: int) -> void:
	scroll = columns[index]
	list = scroll.get_child(0)
	_grid = null

## Vanaf nu komen de kaartjes in zoveel kolommen naast elkaar, tot de volgende kop
func start_grid(count: int) -> GridContainer:
	_grid = make_grid(count)
	list.add_child(_grid)
	return _grid

static func make_grid(count: int, gap := 12) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = count
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	return grid

## Zet een kaartje in de lijst, of in het raster als dat er is
func put(card: Control) -> void:
	if _grid:
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.x = maxf(1, card.custom_minimum_size.x)   # zo worden alle kolommen even breed
		_grid.add_child(card)
	else:
		list.add_child(card)

## Zet het scherm onder de balk van het spel, die dan de titel en de pijl terug laat zien
func sit_under_bar() -> void:
	_under_bar = true
	bar.hide()
	_margin.offset_top = 0
	position.y = TopBar.HEIGHT
	size.y -= TopBar.HEIGHT

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		if is_instance_valid(_question):
			_question.queue_free()
		elif bar.button.visible:
			_go_back()

## De pijl bovenaan en Escape
func _go_back() -> void:
	close_button.pressed.emit()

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

## Zet tabs in de kolom links. titles is naam -> tekst, on_tab krijgt de naam van de tab.
func add_tabs(titles: Dictionary, on_tab: Callable) -> void:
	for tab in titles:
		_list_tabs[tab] = add_side_tab(titles[tab], "", on_tab.bind(tab))

## Laat zien welke tab open is
func open_tab(tab: String) -> void:
	for other in _list_tabs:
		style_side_tab(_list_tabs[other], other == tab)

func clear_list() -> void:
	_grid = null
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()

## Hoe ver elke kolom gescrold is, om daar later met scroll_to naar terug te gaan
func scrolled() -> Array:
	return columns.map(func(column): return column.scroll_vertical)

## Zet de kolommen terug op een eerdere plek, bijvoorbeeld na een aankoop
func scroll_to(places: Array) -> void:
	# Pas na twee frames is bekend hoe lang de lijsten zijn
	await get_tree().process_frame
	await get_tree().process_frame
	for i in range(mini(places.size(), columns.size())):
		columns[i].scroll_vertical = places[i]

## Voegt een blok met een kop toe, eventueel met een gebouw als plaatje. Geeft de kolom terug
## waar de rest van de inhoud in kan.
func add_box(title: String, icon := "", icon_color := Color.WHITE) -> VBoxContainer:
	return _add_box(title, null if icon == "" else _make_sign(icon, icon_color, Vector2.ONE * ICON),
		MenuTheme.FIELD_EDGE if icon == "" else icon_color)

## Een blok over een bende, met een gezicht ernaast. key is wiens gezicht, zie Mugshot.
func add_gang_box(title: String, type: String, color_of_gang: Color, key := don_of(type)) -> VBoxContainer:
	return _add_box(title, make_face(type, key, color_of_gang), color_of_gang)

func _add_box(title: String, picture: Control, stripe: Color) -> VBoxContainer:
	var panel := make_panel(stripe)
	put(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	if picture:
		picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(picture)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	box.add_child(make_heading(title))
	return box

static func _make_sign(icon: String, back: Color, area: Vector2) -> Control:
	var picture := Control.new()
	picture.custom_minimum_size = area
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func():
		picture.draw_style_box(MenuTheme.box(back, back), Rect2(Vector2.ZERO, area))
		BuildingIcon.draw(picture, icon, area / 2, area.x * 0.6, Color.WHITE, back))
	return picture

## Iemands gezicht, zie Mugshot. Zonder key wordt het het teken van de bende.
static func make_face(type: String, key: String, back: Color, area := FACE) -> Control:
	if key == "":
		return _make_sign(GangType.icon(type), back, area)
	var face := Control.new()
	face.custom_minimum_size = area
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func(): Mugshot.draw(face, type, key, Rect2(Vector2.ZERO, area), back))
	return face

## Het gezicht dat bij een gang hoort. Spellen van voor de gangtypes hebben een bende zonder type.
static func don_of(type: String) -> String:
	return GangDesign.of(type).dons()[0].id if GangType.INFO.has(type) else ""

## Getallen met hun naam eronder, elk als [getal, naam, eventueel een kleur]
static func add_numbers(box: Container, entries: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 4 if entries.size() % 4 == 0 else mini(3, entries.size())
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for entry in entries:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size.x = 1   # alle kolommen even breed, wat niet past gaat naar een nieuwe regel
		cell.add_theme_constant_override("separation", -4)
		var number := make_heading(entry[0], entry[2] if entry.size() > 2 else MenuTheme.CREAM, 32)
		number.uppercase = false   # 2h 5m
		cell.add_child(number)
		cell.add_child(make_text(entry[1], 18, MenuTheme.DIM))
		for label: Label in cell.get_children():
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(cell)

## Een balkje dat voor dit deel vol is
static func make_bar(part: float, color_of_bar: Color, height := 14) -> Control:
	var bar_control := Control.new()
	bar_control.custom_minimum_size.y = height
	bar_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_control.draw.connect(func(): MenuTheme.draw_bar(bar_control, Rect2(Vector2.ZERO, bar_control.size), part, color_of_bar))
	return bar_control

## De kop van een kaartje of van een stuk van de lijst
static func make_heading(text: String, text_color := MenuTheme.GOLD, font_size := 27) -> Label:
	var label := make_label(text, font_size, text_color)
	label.uppercase = true
	label.add_theme_font_override("font", TitleLogo.FONT)
	return label

## Een kop boven een stuk van de lijst, met rechts ernaast een korte tekst. Met een actie kun je die aantikken.
func add_section(title: String, note := "", action := Callable()) -> void:
	_grid = null
	var row := HBoxContainer.new()
	list.add_child(row)
	var label := make_heading(title, MenuTheme.GOLD, 29)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if not action.is_valid():
		row.add_child(make_label(note, 20, MenuTheme.DIM))
		return
	var link := MarginContainer.new()
	link.add_child(make_label(note, 20, MenuTheme.GOLD))
	link.add_child(make_cover(action))
	row.add_child(link)
	row.add_child(_make_icon("next", 20, MenuTheme.GOLD))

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
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 25)
	button.pressed.connect(action)
	return button

## Een onzichtbare knop om over iets heen te leggen, zodat je het hele vlak kunt aantikken
static func make_cover(action: Callable) -> Button:
	var button := Button.new()
	for state in ["normal", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", MenuTheme.box(HOVER, HOVER, 0))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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

## Een gouden rand om het kaartje dat gekozen is
static func mark_card(card: PanelContainer, chosen: bool) -> void:
	var style: StyleBoxFlat = card.get_theme_stylebox("panel")
	style.border_color = MenuTheme.GOLD if chosen else MenuTheme.CARD_EDGE
	style.set_border_width_all(3 if chosen else 1)
	card.queue_redraw()

## Een tab in de kolom links, met rechts een korte tekst zoals een aantal
func add_side_tab(text: String, note: String, action: Callable) -> Button:
	var button := make_button("", action)
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 52
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_font_size_override("font_size", 21)
	button.draw.connect(func(): button.draw_string(ThemeDB.fallback_font, Vector2(button.size.x - 76, 33), note,
		HORIZONTAL_ALIGNMENT_RIGHT, 60, 21, button.get_theme_color("font_color")))
	list.add_child(button)
	return button

static func style_side_tab(button: Button, chosen: bool, color := MenuTheme.CREAM) -> void:
	style_choice(button, chosen)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.get_theme_stylebox(state).content_margin_left = 16
	if not chosen:
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, color)
	button.queue_redraw()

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
		if state == "hover":
			style.bg_color = MenuTheme.FIELD.lightened(0.08)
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

## Een regel met links een tekst en rechts vakjes om uit te kiezen, zie make_segments
static func add_choice_line(box: Container, text: String, choices: Array) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 62
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(row)
	var label := make_label(text, 21)
	label.custom_minimum_size.x = 176
	row.add_child(label)
	var segments := make_segments(choices)
	segments.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	segments.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(segments)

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
static func add_slider(box: Container, text: String, from: int, to: int, value: int, on_change: Callable, text_width := 100, step := 1) -> SliderLine:
	var line := SliderLine.new(text, from, to, value, on_change, text_width, step)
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

## Vraagt eerst of de speler het zeker weet
func ask(question: String, yes: String, action: Callable) -> void:
	var shade := ColorRect.new()
	shade.color = Color(MenuTheme.BACK, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_question = shade
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(middle)
	var panel := make_panel(MenuTheme.EDGE)
	panel.custom_minimum_size.x = 520
	middle.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	box.add_child(make_text(question, 25))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	buttons.add_child(make_button("Stay", shade.queue_free))
	buttons.add_child(make_button(yes, action))

## Knoppen naast elkaar onder de lijst, elk als [tekst, actie, is het de gouden]
func add_actions(actions: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	scroll.add_sibling(row)
	for action in actions:
		var button := make_button(action[0], action[1], true, action[2])
		button.custom_minimum_size.y = 96 if actions.any(func(other): return other[2]) else 76
		button.size_flags_stretch_ratio = 1.8 if action[2] else 1.0
		button.add_theme_font_size_override("font_size", 32 if action[2] else 26)
		row.add_child(button)
	return row

## Een grote gouden knop voor waar het scherm om draait. Hij blijft onder de lijst staan.
func add_main_button(text: String, action: Callable) -> Button:
	var button := make_button(text, action, true, true)
	button.custom_minimum_size.y = 96
	button.add_theme_font_size_override("font_size", 32)
	scroll.add_sibling(button)
	return button
