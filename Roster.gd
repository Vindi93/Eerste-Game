class_name Roster
extends ListScreen

## Scherm met alle personages uit een groep, zo compact dat er veel onder elkaar passen.
## Tikken op iemand klapt de rest uit: wat perks doen, de volgende rang, waar diegene is en wat je kunt kopen.
## Met de tabs bovenaan zie je alleen wie een bepaalde rang heeft, en met het filter wie iets nodig heeft.
## promotion_status(member) geeft terug wat er met de volgende rang kan:
## "" = nog niet, "full" = geen plek vrij, "ready" = kan nu.
## options(member) geeft {"note": tekst, "buttons": [[tekst, actie, kan het nu], ...],
## "place": waar diegene is, "go": actie om daarnaartoe te gaan}.

enum Tab { ALL, LEADERS, SOLDIERS, RUNNERS, TURNCOATS, ARMED, UNARMED, WOUNDED, IN_HOSPITAL, READY }
const TAB_NAMES := {
	Tab.ALL: "All", Tab.LEADERS: "Leaders", Tab.SOLDIERS: "Soldiers", Tab.RUNNERS: "Runners",
	Tab.TURNCOATS: "Turncoats",
	Tab.ARMED: "Armed", Tab.UNARMED: "Unarmed", Tab.WOUNDED: "Wounded", Tab.IN_HOSPITAL: "In hospital", Tab.READY: "Ready to upgrade",
}
const RANK_TABS := [Tab.ALL, Tab.LEADERS, Tab.SOLDIERS, Tab.RUNNERS]
const FILTERS := [Tab.READY, Tab.WOUNDED, Tab.IN_HOSPITAL, Tab.UNARMED, Tab.ARMED, Tab.TURNCOATS]
const EMPTY_TEXTS := {
	Tab.ALL: "Nobody is here.", Tab.LEADERS: "No leaders here.", Tab.SOLDIERS: "No Soldiers here.",
	Tab.RUNNERS: "No Runners here.", Tab.TURNCOATS: "Nobody here came over from another gang.",
	Tab.ARMED: "Nobody has a weapon yet.", Tab.UNARMED: "Everyone has a weapon.",
	Tab.WOUNDED: "Nobody is wounded.", Tab.IN_HOSPITAL: "Nobody is in a hospital bed.",
	Tab.READY: "Nobody can be promoted right now.",
}

# Naam, waarde, en vanaf en tot welke waarde die opvallend goed of zwak is
const STATS := [
	["Strength", "strength", 12, 8], ["Defense", "defense", 12, 8], ["Agility", "agility", 13, 7],
	["Speed", "speed", 12, 8], ["Loyalty", "loyalty", 13, 7],
	["Charisma", "charisma", GangMember.HIGH_CHARISMA, 7], ["Aura", "aura", GangMember.REPUTATIONS[0].aura, -1],
]
const MAX_STAT := 20.0   # bij deze waarde is het balkje van een stat vol
const PERK_COLOR := MenuTheme.PERK
const STYLE_COLOR := Color("ff9d6b")
const WEAPON_COLOR := Color("8fd0ff")
const XP_COLOR := MenuTheme.GOLD
const GYM_COLOR := Color("f7b267")
const GRAY := MenuTheme.DIM
const RANK_COLORS := {
	GangMember.Rank.DON: MenuTheme.GOLD, GangMember.Rank.UNDERBOSS: Color("ff7a3c"), GangMember.Rank.CAPO: MenuTheme.EDGE,
	GangMember.Rank.SOLDIER: Color("6d5a94"), GangMember.Rank.RUNNER: MenuTheme.OFF_EDGE,
}

const PORTRAIT := Vector2(72, 88)
const WEAPON_SLOT := Vector2(96, 82)
# In deze tabs staan de knoppen er meteen bij, omdat je daar komt om iets te doen
const ACTION_TABS := [Tab.UNARMED, Tab.WOUNDED, Tab.IN_HOSPITAL, Tab.READY]

var tab := Tab.ALL
var members: Array[GangMember] = []
var gang: Gang
var in_bed: Array[GangMember]   # wie van hen in een ziekenhuisbed herstelt
var hints: Dictionary   # tab -> uitleg boven de lijst
var warning: String     # staat bij alle troepen en bij de leiders, "" = geen
var on_promote: Callable
var options: Callable
var _statuses := {}     # personage -> uitkomst van promotion_status
var _tab_buttons := {}  # tab -> knop
var _filters := HFlowContainer.new()
var _filter_button: Button
var _order := Label.new()   # hoe de lijst gesorteerd is

static func create(title: String, group: Array[GangMember], group_gang: Gang, screen: Vector2, on_close: Callable,
		promotion_status: Callable, promote: Callable, member_options: Callable, tab_hints := {}, warning_text := "",
		start_tab := Tab.ALL, healing: Array[GangMember] = []) -> Roster:
	var roster := Roster.new(title, Figure.GOLD, screen, on_close)
	roster.members = group
	roster.gang = group_gang
	roster.in_bed = healing
	roster.on_promote = promote
	roster.options = member_options
	roster.hints = tab_hints
	roster.warning = warning_text
	for member in group:
		roster._statuses[member] = promotion_status.call(member)
	roster._add_tabs()
	roster.show_tab(start_tab)
	return roster

func _add_tabs() -> void:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	add_header(rows)
	var ranks := HBoxContainer.new()
	ranks.add_theme_constant_override("separation", 0)
	rows.add_child(ranks)
	for type in RANK_TABS:
		_add_tab(ranks, type, 52).size_flags_stretch_ratio = 0.75 if type == Tab.ALL else 1.0

	var line := HBoxContainer.new()
	rows.add_child(line)
	_order.add_theme_font_size_override("font_size", 20)
	_order.add_theme_color_override("font_color", GRAY)
	_order.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_order)
	_filter_button = make_cover(func():
		_filters.visible = not _filters.visible
		_update_filter_button())
	_filter_button.custom_minimum_size.y = 40
	_filter_button.add_theme_font_override("font", ThemeDB.fallback_font)
	_filter_button.add_theme_font_size_override("font_size", 20)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		_filter_button.add_theme_color_override(state, MenuTheme.GOLD)
	_filter_button.draw.connect(func():
		MenuIcon.draw(_filter_button, "up" if _filters.visible else "down", Vector2(_filter_button.size.x - 10, 21), 18, MenuTheme.GOLD))
	line.add_child(_filter_button)

	_filters.add_theme_constant_override("h_separation", 6)
	_filters.add_theme_constant_override("v_separation", 6)
	_filters.visible = false
	rows.add_child(_filters)
	for type in FILTERS:
		_add_tab(_filters, type, 46)

func _add_tab(row: Container, type: Tab, height: float) -> Button:
	var button := make_button("", show_tab.bind(type))
	button.text = "%s %d" % [TAB_NAMES[type], _members_in(type).size()]
	button.custom_minimum_size.y = height
	button.add_theme_font_override("font", ThemeDB.fallback_font)
	button.add_theme_font_size_override("font_size", 20)
	row.add_child(button)
	_tab_buttons[type] = button
	return button

func _update_filter_button() -> void:
	var ready := _members_in(Tab.READY).size()
	# De spaties houden plek vrij voor het pijltje
	_filter_button.text = ("Filter: %s" % TAB_NAMES[tab].to_lower() if tab in FILTERS
		else "%d can be promoted" % ready if ready > 0 and not _filters.visible else "Filter: wounded, unarmed...") + "      "
	_filter_button.queue_redraw()

## Een melding boven de lijst, die ook in beeld blijft als je scrolt
func show_message(text: String) -> void:
	var line := make_text(text, 22, MenuTheme.GREEN)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_header(line)

## Laat alleen de personages zien die bij deze tab horen
func show_tab(type: Tab) -> void:
	tab = type
	for other in _tab_buttons:
		style_choice(_tab_buttons[other], other == tab)
	if not _members_in(Tab.READY).is_empty() and tab != Tab.READY:   # goud valt op als er iemand bevorderd kan worden
		_tab_buttons[Tab.READY].add_theme_color_override("font_color", MenuTheme.GOLD)
	if tab in FILTERS:
		_filters.visible = true
	_order.text = "Worst health first" if tab in [Tab.WOUNDED, Tab.IN_HOSPITAL] else "Sorted by rank"
	_update_filter_button()
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0

	if warning != "" and tab in [Tab.ALL, Tab.LEADERS]:
		_add_line(warning, MenuTheme.ORANGE)
	if hints.has(tab):
		_add_line(hints[tab], MenuTheme.GOLD)
	if tab == Tab.READY:
		var waiting := _statuses.values().count("full")
		if waiting > 0:
			_add_line("%d more reached the level, but there is no free spot in the next rank." % waiting, GRAY)
	var shown := _members_in(tab)
	if shown.is_empty():
		_add_line(EMPTY_TEXTS[tab], GRAY)
	for member in shown:
		_add_member(member)

func _members_in(type: Tab) -> Array[GangMember]:
	var found := members.filter(func(m: GangMember) -> bool:
		match type:
			Tab.LEADERS: return m.rank >= GangMember.Rank.CAPO
			Tab.SOLDIERS: return m.rank == GangMember.Rank.SOLDIER
			Tab.RUNNERS: return m.rank == GangMember.Rank.RUNNER
			Tab.TURNCOATS: return m.is_turncoat
			Tab.ARMED: return m.weapon != ""
			Tab.UNARMED: return m.weapon == ""
			Tab.WOUNDED: return m.is_wounded
			Tab.IN_HOSPITAL: return m in in_bed
			Tab.READY: return _statuses[m] == "ready"
		return true)
	if type in [Tab.WOUNDED, Tab.IN_HOSPITAL]:   # wie er het slechtst aan toe is, staat bovenaan
		found.sort_custom(func(a, b): return a.health_ratio() < b.health_ratio())
	return found

func _add_line(text: String, text_color: Color) -> void:
	var line := make_text(text, 21, text_color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(line)

func _add_member(member: GangMember) -> void:
	var row := make_row(member, gang)
	list.add_child(row)
	var box: VBoxContainer = row.get_child(0)
	var is_ready: bool = _statuses[member] == "ready"
	if is_ready and tab not in ACTION_TABS:
		var extras := row.find_child("Extras", true, false)
		extras.add_child(make_label("Can be promoted", 18, MenuTheme.GOLD))
		extras.move_child(extras.get_child(-1), 2)   # achter de rang en het level

	var option: Dictionary = options.call(member)
	var details := _details_of(member, option.place)
	box.add_child(details)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	box.add_child(actions)
	if option.note != "":
		actions.add_child(make_text(option.note, 19, WEAPON_COLOR))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	actions.add_child(buttons)
	if is_ready:
		buttons.add_child(_make_action("Promote to " + GangMember.RANK_NAMES[member.rank + 1], on_promote.bind(member), true, true))
	for i in range(option.buttons.size()):
		var entry: Array = option.buttons[i]
		# Goud is wat iemand het hardst nodig heeft: een bed, en anders een eerste wapen
		var main: bool = not is_ready and entry[2] and i == option.buttons.size() - 1 and (i > 0 or member.weapon == "")
		buttons.add_child(_make_action(entry[0], entry[1], entry[2], main))
	var go := _make_action("Go to block", option.go)
	buttons.add_child(go)

	# Zonder knoppen is de uitleg iets wat je altijd moet zien, zoals dat iemand in het ziekenhuis ligt
	var always: bool = (tab in ACTION_TABS and (is_ready or not option.buttons.is_empty())) or (option.note != "" and option.buttons.is_empty())
	details.visible = false
	actions.visible = always
	go.visible = false
	box.get_child(0).add_child(make_cover(func():
		details.visible = not details.visible
		go.visible = details.visible
		actions.visible = always or details.visible))

static func _make_action(text: String, action: Callable, enabled := true, main := false) -> Button:
	var button := make_button(text, action, enabled, main)
	button.custom_minimum_size.y = 58
	button.add_theme_font_size_override("font_size", 23)
	return button

## Wat je pas ziet als je iemand uitklapt: alle stats, de volgende rang en wat alles precies doet
func _details_of(member: GangMember, place: MapNode) -> VBoxContainer:
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 3)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 26)
	stats.add_theme_constant_override("v_separation", 2)
	details.add_child(stats)
	for stat in STATS:
		stats.add_child(_make_stat(stat[0], member.get(stat[1]), stat[2], stat[3]))
	var facts := "Health %d/%d  ·  XP %s  ·  %s" % [member.health, member.max_health, member.xp_text(), member.kills_text()]
	if member.rank < GangMember.Rank.UNDERBOSS:
		var next_rank: String = GangMember.RANK_NAMES[member.rank + 1]
		match _statuses[member]:
			"ready": facts += "  ·  ready to become %s" % next_rank
			"full": facts += "  ·  needs a free %s spot" % next_rank
			_: facts += "  ·  %s at level %d" % [next_rank, GangMember.RANK_LEVELS[member.rank + 1]]
	details.add_child(make_text(facts, 19, GRAY))
	var style := FightStyle.of(member, gang.type)
	details.add_child(make_text("%s: %s" % [FightStyle.title(style), FightStyle.description(style)], 19, STYLE_COLOR))
	if member.weapon != "":
		details.add_child(make_text("%s: %s" % [Weapon.title(member.weapon), Weapon.bonus_text(member.weapon)], 19, WEAPON_COLOR))
	for perk in member.perks:
		details.add_child(make_text("%s: %s" % [Perk.title(perk), Perk.description(perk)], 19, PERK_COLOR))
	if member.reputation > 0:
		details.add_child(make_text("%s: enemies hit %d%% softer" % [member.reputation_title, roundi(member.intimidation() * 100)], 19, member.reputation_color))
	if member.training > 0 or member.trained > 0:
		var gym_text := "Gym: %d of %d improvements" % [member.trained, Building.MAX_TRAINED]
		if member.training > 0 and member.can_train():
			gym_text += ", busy with the next"
		details.add_child(make_text(gym_text, 19, GYM_COLOR))
	details.add_child(make_text("Now at: " + place.place_name(), 19))
	return details

## Een stat met een balkje. Opvallend goed is groen, opvallend zwak is oranje.
static func _make_stat(title: String, value: int, good: int, bad: int) -> Control:
	var stat := Control.new()
	stat.custom_minimum_size.y = 30
	stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat.draw.connect(func():
		var color := MenuTheme.GREEN if value >= good else MenuTheme.ORANGE if value <= bad else MenuTheme.GOLD
		stat.draw_string(ThemeDB.fallback_font, Vector2(0, 22), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GRAY)
		stat.draw_string(ThemeDB.fallback_font, Vector2(stat.size.x - 40, 22), str(value), HORIZONTAL_ALIGNMENT_RIGHT, 40, 19, MenuTheme.CREAM)
		MenuTheme.draw_bar(stat, Rect2(94, 11, stat.size.x - 94 - 40, 8), value / MAX_STAT, color))
	return stat

## Eén compacte regel: het portret, dan de naam met daaronder de rang, het level, perks en andere
## bijzonderheden en een balkje voor de gezondheid, en rechts het wapen. Met with_stats staan ook de
## belangrijkste stats erbij, voor als je iemand moet kiezen.
static func make_row(member: GangMember, gang: Gang, with_stats := false) -> PanelContainer:
	var panel := make_panel(RANK_COLORS[member.rank])
	var style := panel.get_theme_stylebox("panel")
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	style.content_margin_left = 18
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var top := MarginContainer.new()   # hier kan een knop overheen die de hele regel aantikbaar maakt
	box.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	top.add_child(row)
	row.add_child(_make_portrait(member, gang))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	var name_label := make_label(member.name, 24)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(name_label)

	var extras := HFlowContainer.new()
	extras.name = "Extras"
	extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extras.add_theme_constant_override("h_separation", 9)
	extras.add_theme_constant_override("v_separation", 0)
	info.add_child(extras)
	extras.add_child(make_badge(member.rank_name, RANK_COLORS[member.rank]))
	extras.add_child(make_label("Level %d" % member.level, 18))
	extras.add_child(make_label(FightStyle.title(FightStyle.of(member, gang.type)), 18, STYLE_COLOR))
	for perk in member.perks:
		extras.add_child(make_label(Perk.title(perk), 18, PERK_COLOR))
	if member.reputation > 0:
		extras.add_child(make_label(member.reputation_title, 18, member.reputation_color))
	if member.training > 0 or member.trained > 0:
		extras.add_child(make_label("Gym %d/%d" % [member.trained, Building.MAX_TRAINED], 18, GYM_COLOR))
	if member.is_turncoat:
		extras.add_child(make_label("Turncoat from " + GangType.title(member.turned_from), 18,
			GangType.INFO[member.turned_from].color.lightened(0.3)))
	if with_stats:
		info.add_child(make_label("Str %d  Def %d  Agi %d  Spd %d  Loy %d" % [
			member.strength, member.defense, member.agility, member.speed, member.loyalty], 18, GRAY))
	info.add_child(_make_health(member))
	row.add_child(_make_weapon_slot(member.weapon))
	return panel

## Een gekleurd vakje met de rang erin
static func make_badge(text: String, color: Color) -> Label:
	var label := make_label(text, 17, MenuTheme.DARK_TEXT if color.get_luminance() > 0.45 else Color.WHITE)
	label.uppercase = true
	label.add_theme_font_override("font", TitleLogo.FONT)
	var style := MenuTheme.box(color, color, 0)
	style.set_corner_radius_all(3)
	style.content_margin_left = 9
	style.content_margin_right = 9
	label.add_theme_stylebox_override("normal", style)
	return label

static func _make_health(member: GangMember) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size.y = 18
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		var ratio := member.health_ratio()
		var width := bar.size.x
		if member.is_wounded:   # wie gewond is, krijgt het precieze getal erbij
			width -= 82
			bar.draw_string(ThemeDB.fallback_font, Vector2(width + 4, 15), "%d/%d" % [member.health, member.max_health], HORIZONTAL_ALIGNMENT_RIGHT, 78, 17, GRAY)
		MenuTheme.draw_bar(bar, Rect2(0, 5, width, 10), ratio,
			MenuTheme.HEALTH if ratio > 0.6 else MenuTheme.GOLD if ratio > 0.3 else MenuTheme.EDGE))
	return bar

## Het wapen dat iemand draagt, of een gestippeld vak als dat er niet is
static func _make_weapon_slot(weapon: String) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = WEAPON_SLOT
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.draw.connect(func():
		var area := Rect2(Vector2.ONE, WEAPON_SLOT - Vector2.ONE * 2)
		if weapon == "":
			var corners := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
			for i in range(4):
				slot.draw_dashed_line(corners[i], corners[(i + 1) % 4], MenuTheme.FIELD_EDGE, 2, 6)
			MenuIcon.draw(slot, "inventory", Vector2(WEAPON_SLOT.x / 2, 30), 28, GRAY)
		else:
			slot.draw_style_box(MenuTheme.box(MenuTheme.FIELD, MenuTheme.FIELD_EDGE, 2), area)
			draw_weapon(slot, weapon, Rect2(8, 6, WEAPON_SLOT.x - 16, 46))
		slot.draw_string(ThemeDB.fallback_font, Vector2(2, 70), "Unarmed" if weapon == "" else Weapon.short_title(weapon),
			HORIZONTAL_ALIGNMENT_CENTER, WEAPON_SLOT.x - 4, 16, GRAY if weapon == "" else MenuTheme.CREAM))
	return slot

## Tekent een wapen schuin, zo groot als het in dit vak past
static func draw_weapon(canvas: CanvasItem, weapon: String, area: Rect2, turned := -0.35, biggest := 3.0) -> void:
	var prop := GrittyLook.prop_area(weapon)
	var turned_size := Vector2(absf(cos(turned)) * prop.size.x + absf(sin(turned)) * prop.size.y,
		absf(sin(turned)) * prop.size.x + absf(cos(turned)) * prop.size.y)
	var zoom := minf(biggest, minf(area.size.x / turned_size.x, area.size.y / turned_size.y))
	var turn := Transform2D(turned, Vector2.ONE * zoom, 0, area.get_center())
	canvas.draw_set_transform_matrix(turn.translated_local(-prop.get_center()))
	GrittyLook.draw_prop(canvas, weapon)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _make_portrait(member: GangMember, gang: Gang) -> Control:
	var portrait := Control.new()
	portrait.custom_minimum_size = PORTRAIT
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Style.is_gritty():
		portrait.draw.connect(func():
			Mugshot.draw(portrait, gang.type, Mugshot.key_of(member, gang.type), Rect2(Vector2.ZERO, PORTRAIT), gang.color))
		return portrait
	# Lichte achtergrond, zodat de zwarte lijnen goed te zien zijn
	var backdrop := Panel.new()
	backdrop.size = PORTRAIT
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop_style := StyleBoxFlat.new()
	backdrop_style.bg_color = BattleGround.STREET
	backdrop_style.set_corner_radius_all(5)
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	portrait.add_child(backdrop)
	var figure := Figure.new()
	figure.position = Vector2(PORTRAIT.x / 2, PORTRAIT.y * 0.52)
	figure.scale = Vector2.ONE * (1.3 if member.is_don else 1.15)
	figure.show_member(member, gang.color, gang.type)
	portrait.add_child(figure)
	return portrait
