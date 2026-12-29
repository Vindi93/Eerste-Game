class_name TacticScreen
extends Control

## Vlak voor een gevecht: links wie er gaat, in het midden de tactieken en rechts wie er tegenover je staat.
## Wordt de speler aangevallen, dan vecht iedereen die er staat mee en is alleen de tactiek te kiezen.

signal confirmed(members: Array[GangMember], tactic: int)
signal cancelled

const MARGIN := Vector2(60, 96)   # het geld blijft er bovenaan boven staan, zie MoneyBadge
const BOTTOM := 40.0
const LEFT := 500.0
const RIGHT := 470.0
const FACE := Vector2(74, 88)
const MOST_FACES := 15         # meer gezichten passen er rechts niet, de rest wordt een getal
const TWICE := 500             # zo snel na het openen telt nog een klik op het blok als meteen aanvallen, in milliseconden...
const SAME_SPOT := 24.0        # ...als die zo dichtbij is
const SHADE := Color(0.03, 0.03, 0.06, 0.72)
const ENEMY := Color("ff8a7a")
# Hoeveel sterker je bent -> wat er staat, van hoog naar laag
const ODDS := [[1.6, "You are much stronger"], [1.15, "You have the edge"], [0.87, "A close fight"], [0.62, "They have the edge"], [0.0, "They are much stronger"]]

var own: Array[GangMember]
var chosen: Array[GangMember]
var tactic := Tactic.STORM
var seats := 999
var enemy_helpers := 0         # zoveel van de vijanden komen van de blokken ernaast
## Krijgt wie er gekozen is, en geeft een waarschuwing terug of ""
var warning := Callable()
## Krijgt wie er gekozen is, en geeft terug hoeveel keer zo sterk die zijn als de vijand
var strength := Callable()

var _gang: Gang
var _enemy: Gang
var _enemies: Array[GangMember]
var _is_attack: bool
var _opened_at := 0
var _opened_on := Vector2.ZERO
var _panel := PanelContainer.new()
var _columns := HBoxContainer.new()
var _rows := {}                # personage -> regel
var _cards := {}               # tactiek -> {card, title, text, reason}
var _amount: Label
var _slider: HSlider
var _warning: Label
var _odds: Label
var _odds_bar: Control
var _part := 0.5
var _confirm: Button

func _init(gang: Gang, members: Array[GangMember], enemy: Gang, enemies: Array[GangMember], is_attack: bool, place: String) -> void:
	_gang = gang
	own = members
	_enemy = enemy
	_enemies = enemies
	_is_attack = is_attack
	theme = MenuTheme.create()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var style := MenuTheme.box(MenuTheme.BACK, MenuTheme.CARD_EDGE, 2)
	style.border_width_top = 6
	style.set_content_margin_all(26)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.draw.connect(func(): _panel.draw_rect(Rect2(0, 0, _panel.size.x, 6), gang.color))
	add_child(_panel)
	# Teksten weten pas hoe hoog ze zijn als ze hun breedte kennen, en tot dan is het vlak te hoog
	_panel.minimum_size_changed.connect(func(): _fit.call_deferred())

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 22)
	box.add_child(top)
	top.add_child(ListScreen.make_heading("Attack %s" % enemy.name_with_the if is_attack else "%s attack you!" % enemy.gang_name, MenuTheme.GOLD, 48))
	var where := ListScreen.make_label(place, 24, MenuTheme.DIM)
	where.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(where)

	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_columns.add_theme_constant_override("separation", 26)
	box.add_child(_columns)

## Vult het scherm. Zet daarvoor eerst wie er gekozen is, de tactiek en de functies hierboven.
func open(clicked_on := Vector2.INF) -> void:
	_add_people()
	_add_tactics()
	_add_enemies()
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 22)
	_columns.add_sibling(buttons)
	if _is_attack:
		buttons.add_child(ListScreen.make_button("Cancel  [Esc]", cancelled.emit))
	_confirm = ListScreen.make_button("Attack!  [Enter]" if _is_attack else "Fight!  [Enter]", confirm, true, true)
	buttons.add_child(_confirm)
	for button: Button in buttons.get_children():
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.custom_minimum_size = Vector2(460 if button == _confirm else 280, 84)
		button.add_theme_font_size_override("font_size", 30)
	_opened_at = Time.get_ticks_msec()
	_opened_on = clicked_on
	get_viewport().size_changed.connect(_fit)
	_fit()
	_update()

func _fit() -> void:
	var screen := get_viewport_rect().size
	size = screen
	_panel.position = MARGIN
	_panel.size = Vector2(screen.x - MARGIN.x * 2, screen.y - MARGIN.y - BOTTOM)

func confirm() -> void:
	if not _confirm.disabled:
		confirmed.emit(chosen, tactic)

## Nog een klik op hetzelfde blok, vlak na de eerste, valt meteen aan
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _opened_on != Vector2.INF \
			and Time.get_ticks_msec() - _opened_at < TWICE and make_input_local(event).position.distance_to(_opened_on) < SAME_SPOT:
		get_viewport().set_input_as_handled()
		confirm()

func _unhandled_key_input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()   # de kaart eronder reageert niet
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if _is_attack:
			cancelled.emit()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		confirm()
	else:
		var number: int = event.keycode - (KEY_KP_1 if event.keycode >= KEY_KP_0 else KEY_1)
		if number >= 0 and number < Tactic.ALL.size():
			_choose_tactic(Tactic.ALL[number])

func _add_column(width: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size.x = width
	if width == 0:
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.add_child(column)
	return column

func _add_heading(column: Container, title: String, color: Color, note := "") -> Label:
	var row := HBoxContainer.new()
	column.add_child(row)
	var label := ListScreen.make_heading(title, color, 32)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var number := ListScreen.make_heading(note, MenuTheme.CREAM, 32)
	row.add_child(number)
	return number

# ---------- Wie er vecht ----------

func _add_people() -> void:
	var column := _add_column(LEFT)
	_amount = _add_heading(column, "Who goes?" if _is_attack else "Your people here", MenuTheme.GOLD)
	if _is_attack:
		_slider = HSlider.new()
		_slider.max_value = own.size()
		_slider.step = 1
		_slider.custom_minimum_size.y = 44
		_slider.value_changed.connect(func(value: float):   # de gezondste gaan mee, zie MapNode.movable_troops
			chosen = own.slice(0, int(value))
			_update())
		column.add_child(_slider)
	_warning = ListScreen.make_text("", 20, CityMap.HURT)
	column.add_child(_warning)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for member in own:
		var row := Roster.make_row(member, _gang)
		if _is_attack:
			row.add_child(ListScreen.make_cover(_toggle.bind(member)))
		list.add_child(row)
		_rows[member] = row

func _toggle(member: GangMember) -> void:
	if member in chosen:
		chosen.erase(member)
	else:
		chosen.append(member)
	_update()

# ---------- De tactieken ----------

func _add_tactics() -> void:
	var column := _add_column(0)
	_add_heading(column, "How do you attack?" if _is_attack else "How do you defend?", MenuTheme.GOLD)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	for i in Tactic.ALL.size():
		row.add_child(_make_card(Tactic.ALL[i], i + 1))

func _make_card(kind: int, number: int) -> PanelContainer:
	var texts: Array = (Tactic.ATTACK_TEXTS if _is_attack else Tactic.DEFEND_TEXTS)[kind]
	var card := ListScreen.make_panel()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 1
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	card.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title := ListScreen.make_heading("", MenuTheme.CREAM, 36)
	title.clip_text = true
	box.add_child(title)
	var picture := Control.new()
	picture.custom_minimum_size.y = 200
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func(): _draw_plan(picture, kind))
	box.add_child(picture)
	# Vaste hoogtes, zodat de drie kaartjes naast elkaar gelijk lopen
	var text := ListScreen.make_text("", 23)
	text.custom_minimum_size.y = 128
	box.add_child(text)
	box.add_child(ListScreen.make_text("+ " + texts[1], 22, MenuTheme.GREEN))
	box.add_child(ListScreen.make_text("– " + texts[2], 22, ENEMY))
	box.add_child(HSeparator.new())
	var reason := ListScreen.make_label("", 20, MenuTheme.DIM)
	box.add_child(reason)
	var handy := ListScreen.make_text(texts[3], 22)
	handy.custom_minimum_size.y = 96
	box.add_child(handy)
	card.add_child(ListScreen.make_cover(_choose_tactic.bind(kind)))
	_cards[kind] = {"card": card, "title": title, "text": text, "texts": texts, "reason": reason, "number": number}
	return card

func _choose_tactic(kind: int) -> void:
	if Tactic.fits(kind, chosen.size()):
		tactic = kind
		Sound.play("tap")
		_update()

## Een plattegrond met de deur onderaan. De eigen mensen zijn stippen in de kleur van de bende.
func _draw_plan(canvas: Control, kind: int) -> void:
	var scale_by := minf(canvas.size.x / 300, canvas.size.y / 200)
	var corner := (canvas.size - Vector2(300, 200) * scale_by) / 2
	canvas.draw_set_transform(corner, 0, Vector2.ONE * scale_by)
	canvas.draw_style_box(MenuTheme.box(Color("26223c"), MenuTheme.FIELD_EDGE, 3), Rect2(4, 4, 292, 192))
	canvas.draw_line(Vector2(120, 195), Vector2(180, 195), Color("26223c"), 6)
	for x in [120, 180]:
		canvas.draw_line(Vector2(x, 187), Vector2(x, 200), MenuTheme.GOLD, 4)
	var we := []
	var they := []
	var ways := []   # [van, bocht, naar]
	match [kind, _is_attack]:
		[Tactic.STORM, true]:
			they = [[112, 62], [150, 48], [190, 62], [132, 88], [172, 88]]
			we = [[110, 152], [137, 146], [164, 146], [191, 152], [150, 172]]
			ways = [[[150, 130], [150, 120], [150, 110]], [[112, 134], [108, 122], [104, 110]], [[188, 134], [192, 122], [196, 110]]]
		[Tactic.STORM, false]:
			we = [[112, 52], [150, 42], [190, 52], [132, 76], [172, 76]]
			they = [[137, 158], [164, 158], [150, 178]]
			ways = [[[150, 92], [150, 112], [150, 134]], [[116, 82], [122, 108], [130, 132]], [[186, 82], [180, 108], [172, 132]]]
		[Tactic.SURROUND, true]:
			they = [[150, 82], [128, 100], [172, 100], [136, 124], [164, 124]]
			we = [[60, 70], [36, 70], [124, 170], [150, 170], [176, 170]]
			ways = [[[76, 74], [94, 78], [110, 88]], [[150, 156], [150, 150], [150, 144]]]
		[Tactic.SURROUND, false]:
			they = [[150, 112], [130, 130], [170, 130], [138, 156], [162, 156]]
			we = [[52, 126], [82, 74], [150, 48], [218, 74], [248, 126]]
			ways = [[[66, 128], [86, 129], [108, 130]], [[92, 84], [104, 96], [118, 108]], [[150, 62], [150, 76], [150, 90]],
				[[208, 84], [196, 96], [182, 108]], [[234, 128], [214, 129], [192, 130]]]
		_:
			var y := 0 if _is_attack else -40
			we = [[110, 112 + y], [138, 96 + y], [166, 96 + y], [194, 112 + y], [106, 146 + y], [198, 146 + y]]
			they = [[76, 44], [118, 34], [182, 34], [224, 44]] if _is_attack else [[124, 174], [150, 168], [176, 174]]
			ways = [[[86, 58], [92, 70], [98, 84]], [[214, 58], [208, 70], [202, 84]]] if _is_attack \
				else [[[126, 158], [122, 146], [118, 134]], [[174, 158], [178, 146], [182, 134]]]
			_draw_dot(canvas, Vector2(151, 136 + y), MenuTheme.GOLD, 13)
	for way in ways:
		_draw_way(canvas, way)
	for at in they:
		_draw_dot(canvas, Vector2(at[0], at[1]), _enemy.color)
	for at in we:
		_draw_dot(canvas, Vector2(at[0], at[1]), _gang.color.lightened(0.25))

func _draw_dot(canvas: Control, at: Vector2, color: Color, radius := 11.0) -> void:
	canvas.draw_circle(at, radius + 2.5, MenuTheme.INK, true, -1, true)
	canvas.draw_circle(at, radius, color, true, -1, true)

## Een stippellijn met een pijlpunt
func _draw_way(canvas: Control, way: Array) -> void:
	var points := way.map(func(at): return Vector2(at[0], at[1]))
	for i in 4:
		var f := i / 4.0
		canvas.draw_circle(points[0].lerp(points[1], f).lerp(points[1].lerp(points[2], f), f), 2.2, MenuTheme.CREAM, true, -1, true)
	var forward: Vector2 = (points[2] - points[1]).normalized()
	canvas.draw_colored_polygon(PackedVector2Array([points[2] + forward * 6, points[2] - forward * 5 + forward.orthogonal() * 8,
		points[2] - forward * 5 - forward.orthogonal() * 8]), MenuTheme.CREAM)

# ---------- De vijand ----------

func _add_enemies() -> void:
	var column := _add_column(RIGHT)
	_add_heading(column, "They have", ENEMY, str(_enemies.size()))
	var box := _add_card(column)
	var faces := HFlowContainer.new()
	faces.add_theme_constant_override("h_separation", 8)
	faces.add_theme_constant_override("v_separation", 8)
	box.add_child(faces)
	var shown := _enemies.duplicate()
	shown.sort_custom(func(a, b): return a.rank > b.rank)
	for member in shown.slice(0, MOST_FACES):
		faces.add_child(ListScreen.make_face(_enemy.type, Mugshot.key_of(member, _enemy.type), _enemy.color, FACE))
	if shown.size() > MOST_FACES:
		box.add_child(ListScreen.make_label("and %d more" % (shown.size() - MOST_FACES), 20, MenuTheme.DIM))
	if enemy_helpers > 0:
		box.add_child(ListScreen.make_text("%d of them come%s from next door to help." % [enemy_helpers, "s" if enemy_helpers == 1 else ""], 21, MenuTheme.ORANGE))
	if shown.any(func(m): return m.is_don):
		box.add_child(ListScreen.make_text("Their Don is with them.", 21, MenuTheme.GOLD))
	box = _add_card(column)
	box.add_child(ListScreen.make_label("How will they fight?", 23))
	box.add_child(ListScreen.make_text("You only find out when it starts.", 20, MenuTheme.DIM))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(space)
	box = _add_card(column)
	_odds = ListScreen.make_heading("", MenuTheme.GOLD, 28)
	box.add_child(_odds)
	_odds_bar = Control.new()
	_odds_bar.custom_minimum_size.y = 16
	_odds_bar.draw.connect(func():
		MenuTheme.draw_bar(_odds_bar, Rect2(Vector2.ZERO, _odds_bar.size), 1.0, _enemy.color)
		MenuTheme.draw_bar(_odds_bar, Rect2(Vector2.ZERO, _odds_bar.size), _part, _gang.color))
	box.add_child(_odds_bar)
	box.add_child(ListScreen.make_text("Counts people, levels, weapons and wounds. Luck and tactics can still turn it around.", 19, MenuTheme.DIM))

func _add_card(column: Container) -> VBoxContainer:
	var panel := ListScreen.make_panel()
	column.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	return box

# ---------- Bijwerken ----------

func _update() -> void:
	var count := chosen.size()
	_amount.text = "%d of %d" % [count, own.size()] if _is_attack else str(count)
	if _slider:
		_slider.set_value_no_signal(count)
	var warnings := []
	if seats < own.size():
		warnings.append("The plane has %d seats." % seats)
	var more: String = warning.call(chosen) if warning.is_valid() else ""
	if more != "":
		warnings.append(more)
	_warning.text = "\n".join(warnings)
	_warning.visible = not warnings.is_empty()
	for member in _rows:
		ListScreen.mark_row(_rows[member], member in chosen, _gang.color)
	_confirm.disabled = chosen.is_empty() or count > seats

	if not Tactic.fits(tactic, count):
		tactic = Tactic.STORM
	var leader: GangMember = null
	for m in chosen:
		if leader == null or m.rank > leader.rank:
			leader = m
	for kind in _cards:
		var parts: Dictionary = _cards[kind]
		var is_able := Tactic.fits(kind, count)
		parts.title.text = "%d  %s" % [parts.number, Tactic.title(kind, leader != null and leader.is_don)]
		parts.title.add_theme_color_override("font_color", MenuTheme.GOLD if kind == tactic else MenuTheme.CREAM)
		parts.text.text = parts.texts[0] % (leader.short_name if leader else "Your leader") if "%s" in parts.texts[0] else parts.texts[0]
		parts.reason.text = "Handy when" if is_able else "Needs at least %d people" % Tactic.LEAST[kind]
		parts.card.modulate.a = 1.0 if is_able else 0.45
		ListScreen.mark_card(parts.card, kind == tactic)
	var times: float = strength.call(chosen) if strength.is_valid() and not chosen.is_empty() else 0.0
	_part = times / (times + 1)
	_odds.text = ODDS.filter(func(entry): return times >= entry[0])[0][1]
	_odds_bar.queue_redraw()
