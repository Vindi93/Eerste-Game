class_name Roster
extends ListScreen

## Scherm met alle personages uit een groep, zo compact dat er veel onder elkaar passen.
## Tikken op iemand klapt de rest uit: wat perks doen, de volgende rang, waar diegene is en wat je kunt kopen.
## Met de tabs bovenaan zie je alleen wie een bepaalde rang heeft of iets nodig heeft.
## promotion_status(member) geeft terug wat er met de volgende rang kan:
## "" = nog niet, "full" = geen plek vrij, "ready" = kan nu.
## options(member) geeft {"note": tekst, "buttons": [[tekst, actie, kan het nu], ...],
## "place": waar diegene is, "go": actie om daarnaartoe te gaan}.

enum Tab { ALL, CAPOS, SOLDIERS, RUNNERS, TURNCOATS, ARMED, UNARMED, WOUNDED, IN_HOSPITAL, READY }
const TAB_NAMES := {
	Tab.ALL: "All", Tab.CAPOS: "Capos", Tab.SOLDIERS: "Soldiers", Tab.RUNNERS: "Runners",
	Tab.TURNCOATS: "Turncoats",
	Tab.ARMED: "Armed", Tab.UNARMED: "Unarmed", Tab.WOUNDED: "Wounded", Tab.IN_HOSPITAL: "In hospital", Tab.READY: "Ready to upgrade",
}
const TAB_ROWS := [
	[Tab.ALL, Tab.CAPOS, Tab.SOLDIERS, Tab.RUNNERS, Tab.TURNCOATS],
	[Tab.ARMED, Tab.UNARMED, Tab.WOUNDED, Tab.IN_HOSPITAL, Tab.READY],
]
const EMPTY_TEXTS := {
	Tab.ALL: "Nobody is here.", Tab.CAPOS: "No Capos here.", Tab.SOLDIERS: "No Soldiers here.",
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
# Vaste breedtes, zodat de waarden van iedereen recht onder elkaar staan
const LEFT_WIDTH := 142
const STAT_WIDTHS := [112, 118, 94, 82]

const PERK_COLOR := Color("d3a6ff")
const WEAPON_COLOR := Color("8fd0ff")
const XP_COLOR := Color("ffd76a")
const GYM_COLOR := Color("f7b267")
const GRAY := Color(0.7, 0.7, 0.75)

const PORTRAIT := Vector2(70, 88)
# In deze tabs staan de knoppen er meteen bij, omdat je daar komt om iets te doen
const ACTION_TABS := [Tab.UNARMED, Tab.WOUNDED, Tab.IN_HOSPITAL, Tab.READY]

var tab := Tab.ALL
var members: Array[GangMember] = []
var gang: Gang
var in_bed: Array[GangMember]   # wie van hen in een ziekenhuisbed herstelt
var hints: Dictionary   # tab -> uitleg boven de lijst
var warning: String     # staat bij alle troepen en bij de Capo's, "" = geen
var on_promote: Callable
var options: Callable
var _statuses := {}     # personage -> uitkomst van promotion_status
var _tab_buttons := {}  # tab -> knop

static func create(title: String, group: Array[GangMember], group_gang: Gang, screen: Vector2, on_close: Callable,
		promotion_status: Callable, promote: Callable, member_options: Callable, tab_hints := {}, warning_text := "",
		start_tab := Tab.ALL, healing: Array[GangMember] = []) -> Roster:
	var roster := Roster.new("%s (%d)" % [title, group.size()], group_gang.color, screen, on_close)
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
	rows.add_theme_constant_override("separation", 6)
	add_header(rows)
	for tabs in TAB_ROWS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		rows.add_child(row)
		for type in tabs:
			var button := make_button("%s %d" % [TAB_NAMES[type], _members_in(type).size()], show_tab.bind(type))
			button.custom_minimum_size.y = 54
			button.add_theme_font_size_override("font_size", 19)
			row.add_child(button)
			_tab_buttons[type] = button

## Een melding boven de lijst, die ook in beeld blijft als je scrolt
func show_message(text: String) -> void:
	var line := make_text(text, 24, Color("7ee08a"))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_header(line)

## Laat alleen de personages zien die bij deze tab horen
func show_tab(type: Tab) -> void:
	tab = type
	for other in _tab_buttons:
		_style_tab(_tab_buttons[other], other == tab, other == Tab.READY and not _members_in(other).is_empty())
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0

	if warning != "" and tab in [Tab.ALL, Tab.CAPOS]:
		_add_line(warning, Color(1, 0.6, 0.55))
	if hints.has(tab):
		_add_line(hints[tab], Color("ffd76a"))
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
			Tab.CAPOS: return m.rank == GangMember.Rank.CAPO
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
	var line := make_text(text, 24, text_color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(line)

## De gekozen tab krijgt de kleur van de bende, en goud valt op als er iemand bevorderd kan worden
func _style_tab(button: Button, selected: bool, gold: bool) -> void:
	var background := gang.color.darkened(0.35) if selected else Color(0.17, 0.17, 0.22)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = background.lightened(0.1) if state == "pressed" else background
		style.border_color = Color.WHITE if selected else Color(0.32, 0.32, 0.4)
		style.set_border_width_all(3 if selected else 1)
		style.set_corner_radius_all(10)
		style.set_content_margin_all(2)   # smal, want vijf tabs passen net naast elkaar
		button.add_theme_stylebox_override(state, style)
	button.focus_mode = Control.FOCUS_NONE
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Figure.GOLD if gold else Color.WHITE)

func _add_member(member: GangMember) -> void:
	var row := make_row(member, gang)
	list.add_child(row)
	var box: VBoxContainer = row.get_child(0)
	if _statuses[member] == "ready" and tab not in ACTION_TABS:
		var extras := row.find_child("Extras", true, false)
		extras.add_child(make_label("Can be promoted", 19, Figure.GOLD))
		extras.move_child(extras.get_child(-1), 0)

	var option: Dictionary = options.call(member)
	var details := _details_of(member)
	details.add_child(make_place(option.place, option.go))
	box.add_child(details)
	var actions := VBoxContainer.new()
	box.add_child(actions)
	if option.note != "":
		actions.add_child(make_text(option.note, 20, WEAPON_COLOR))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	actions.add_child(buttons)
	if _statuses[member] == "ready":
		buttons.add_child(_make_action("Promote to " + GangMember.RANK_NAMES[member.rank + 1], on_promote.bind(member), true, Figure.GOLD))
	for entry in option.buttons:
		buttons.add_child(_make_action(entry[0], entry[1], entry[2]))

	# Zonder knoppen is de uitleg iets wat je altijd moet zien, zoals dat iemand in het ziekenhuis ligt
	var has_actions: bool = option.note != "" or buttons.get_child_count() > 0
	var always: bool = tab in ACTION_TABS or (option.note != "" and option.buttons.is_empty())
	details.visible = false
	actions.visible = always and has_actions
	var arrow: Label = row.find_child("Arrow", true, false)
	arrow.text = "+"
	var toggle := Button.new()
	toggle.flat = true
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een regel beginnen met scrollen
	toggle.pressed.connect(func():
		details.visible = not details.visible
		actions.visible = (always or details.visible) and has_actions
		arrow.text = "-" if details.visible else "+")
	box.get_child(0).add_child(toggle)

static func _make_action(text: String, action: Callable, enabled := true, text_color := Color.WHITE) -> Button:
	var button := make_button(text, action, enabled, text_color)
	button.custom_minimum_size.y = 56
	button.add_theme_font_size_override("font_size", 22)
	return button

## Wat je pas ziet als je iemand uitklapt: de volgende rang en wat alles precies doet
func _details_of(member: GangMember) -> VBoxContainer:
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 2)
	if member.rank < GangMember.Rank.UNDERBOSS:
		var next_rank: String = GangMember.RANK_NAMES[member.rank + 1]
		match _statuses[member]:
			"ready":
				details.add_child(make_text("Ready to become %s" % next_rank, 20, Figure.GOLD))
			"full":
				details.add_child(make_text("Needs a free %s spot" % next_rank, 20, GRAY))
			_:
				details.add_child(make_text("%s at level %d" % [next_rank, GangMember.RANK_LEVELS[member.rank + 1]], 20, GRAY))
	if member.weapon != "":
		details.add_child(make_text("%s: %s" % [Weapon.title(member.weapon), Weapon.bonus_text(member.weapon)], 20, WEAPON_COLOR))
	for perk in member.perks:
		details.add_child(make_text("%s: %s" % [Perk.title(perk), Perk.description(perk)], 20, PERK_COLOR))
	if member.reputation > 0:
		details.add_child(make_text("%s: enemies hit %d%% softer" % [member.reputation_title, roundi(member.intimidation() * 100)], 20, member.reputation_color))
	if member.training > 0 or member.trained > 0:
		var gym_text := "Gym: %d of %d improvements" % [member.trained, Building.MAX_TRAINED]
		if member.training > 0 and member.can_train():
			gym_text += ", busy with the next"
		details.add_child(make_text(gym_text, 20, GYM_COLOR))
	if details.get_child_count() == 0:
		details.add_child(make_text("Nothing more to tell.", 20, GRAY))
	return details

## Eén compacte regel: portret, dan naam, level, rang en kills naast elkaar, daaronder links
## Health, XP en het wapen, en rechts de waarden met perks en andere bijzonderheden.
static func make_row(member: GangMember, gang: Gang) -> PanelContainer:
	var panel := make_panel()
	panel.get_theme_stylebox("panel").set_content_margin_all(8)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var top := MarginContainer.new()   # hier kan een knop overheen die de hele regel aantikbaar maakt
	box.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	top.add_child(row)
	row.add_child(_make_portrait(member, gang))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	info.add_child(heading)
	var name_label := make_label(member.name, 25)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	heading.add_child(name_label)
	heading.add_child(make_label("Level %d" % member.level, 20, XP_COLOR))
	heading.add_child(make_label(member.rank_name, 20,
		Figure.GOLD if member.rank > GangMember.Rank.RUNNER else Color(0.6, 0.6, 0.65)))
	heading.add_child(make_label(member.kills_text(), 20))
	var arrow := make_label("", 25, GRAY)   # Roster zet hier + of - in als je de regel kunt uitklappen
	arrow.name = "Arrow"
	arrow.custom_minimum_size.x = 16
	arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_child(arrow)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	info.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = LEFT_WIDTH
	left.add_theme_constant_override("separation", -3)
	columns.add_child(left)
	left.add_child(make_label("Health %d/%d" % [member.health, member.max_health], 19,
		Color.RED.lerp(Color.GREEN, member.health_ratio()).lightened(0.35)))
	left.add_child(make_label("XP " + member.xp_text(), 19, XP_COLOR))
	left.add_child(make_label("No weapon" if member.weapon == "" else Weapon.title(member.weapon), 19,
		GRAY if member.weapon == "" else WEAPON_COLOR))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", -3)
	columns.add_child(right)
	var stats := GridContainer.new()
	stats.columns = 4
	stats.add_theme_constant_override("h_separation", 6)
	stats.add_theme_constant_override("v_separation", -3)
	right.add_child(stats)
	for stat in STATS:
		var value: int = member.get(stat[1])
		# Opvallend goed is groen, opvallend zwak is oranje
		var color := Color("7ee08a") if value >= stat[2] else Color("f0a35e") if value <= stat[3] else Color(0.8, 0.8, 0.85)
		var label := make_label("%s %d" % [stat[0], value], 19, color)
		label.custom_minimum_size.x = STAT_WIDTHS[stats.get_child_count() % stats.columns]
		stats.add_child(label)

	var extras := HFlowContainer.new()
	extras.name = "Extras"
	extras.add_theme_constant_override("h_separation", 12)
	extras.add_theme_constant_override("v_separation", -3)
	right.add_child(extras)
	for perk in member.perks:
		extras.add_child(make_label(Perk.title(perk), 19, PERK_COLOR))
	if member.reputation > 0:
		extras.add_child(make_label(member.reputation_title, 19, member.reputation_color))
	if member.training > 0 or member.trained > 0:
		extras.add_child(make_label("Gym %d/%d" % [member.trained, Building.MAX_TRAINED], 19, GYM_COLOR))
	if member.is_turncoat:
		extras.add_child(make_label("Turncoat from " + GangType.title(member.turned_from), 19,
			GangType.INFO[member.turned_from].color.lightened(0.3)))
	return panel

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
	backdrop_style.set_corner_radius_all(8)
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	portrait.add_child(backdrop)
	var figure := Figure.new()
	figure.position = Vector2(PORTRAIT.x / 2, PORTRAIT.y * 0.52)
	figure.scale = Vector2.ONE * (1.3 if member.is_don else 1.15)
	figure.show_member(member, gang.color, gang.type)
	portrait.add_child(figure)
	return portrait
