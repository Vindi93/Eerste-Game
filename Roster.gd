class_name Roster
extends ListScreen

## Scherm met alle personages uit een groep: hun portret, naam, waarden en wat ze nodig hebben.
## Met de tabs bovenaan zie je alleen wie een bepaalde rang heeft of iets nodig heeft.
## promotion_status(member) geeft terug wat er met de volgende rang kan:
## "" = nog niet, "full" = geen plek vrij, "ready" = kan nu.
## options(member) geeft {"note": tekst, "buttons": [[tekst, actie, kan het nu], ...]}.

enum Tab { ALL, CAPOS, SOLDIERS, RUNNERS, TURNCOATS, ARMED, UNARMED, WOUNDED, READY }
const TAB_NAMES := {
	Tab.ALL: "All", Tab.CAPOS: "Capos", Tab.SOLDIERS: "Soldiers", Tab.RUNNERS: "Runners",
	Tab.TURNCOATS: "Turncoats",
	Tab.ARMED: "Armed", Tab.UNARMED: "Unarmed", Tab.WOUNDED: "Wounded", Tab.READY: "Ready to upgrade",
}
const TAB_ROWS := [
	[Tab.ALL, Tab.CAPOS, Tab.SOLDIERS, Tab.RUNNERS, Tab.TURNCOATS],
	[Tab.ARMED, Tab.UNARMED, Tab.WOUNDED, Tab.READY],
]
const EMPTY_TEXTS := {
	Tab.ALL: "Nobody is here.", Tab.CAPOS: "No Capos here.", Tab.SOLDIERS: "No Soldiers here.",
	Tab.RUNNERS: "No Runners here.", Tab.TURNCOATS: "Nobody here came over from another gang.",
	Tab.ARMED: "Nobody has a weapon yet.", Tab.UNARMED: "Everyone has a weapon.",
	Tab.WOUNDED: "Nobody is wounded.", Tab.READY: "Nobody can be promoted right now.",
}

# Naam, waarde, en vanaf en tot welke waarde die opvallend goed of zwak is
const STATS := [
	["Strength", "strength", 12, 8], ["Speed", "speed", 12, 8], ["Defense", "defense", 12, 8],
	["Agility", "agility", 13, 7], ["Loyalty", "loyalty", 13, 7], ["Aura", "aura", GangMember.REPUTATIONS[0].aura, -1],
	["Charisma", "charisma", GangMember.HIGH_CHARISMA, 7],
]

const PERK_COLOR := Color("d3a6ff")
const WEAPON_COLOR := Color("8fd0ff")
const WOUND_COLOR := Color("ff9a8f")
const GRAY := Color(0.7, 0.7, 0.75)

var tab := Tab.ALL
var members: Array[GangMember] = []
var gang: Gang
var hints: Dictionary   # tab -> uitleg boven de lijst
var warning: String     # staat bij alle troepen en bij de Capo's, "" = geen
var on_promote: Callable
var options: Callable
var _statuses := {}     # personage -> uitkomst van promotion_status
var _tab_buttons := {}  # tab -> knop

static func create(title: String, group: Array[GangMember], group_gang: Gang, screen: Vector2, on_close: Callable,
		promotion_status: Callable, promote: Callable, member_options: Callable, tab_hints := {}, warning_text := "",
		start_tab := Tab.ALL) -> Roster:
	var roster := Roster.new("%s (%d)" % [title, group.size()], group_gang.color, screen, on_close)
	roster.members = group
	roster.gang = group_gang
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
	rows.add_theme_constant_override("separation", 8)
	add_header(rows)
	for tabs in TAB_ROWS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		rows.add_child(row)
		for type in tabs:
			var button := make_button("%s\n%d" % [TAB_NAMES[type], _members_in(type).size()], show_tab.bind(type))
			button.custom_minimum_size.y = 84
			button.add_theme_font_size_override("font_size", 22)
			row.add_child(button)
			_tab_buttons[type] = button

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
			Tab.READY: return _statuses[m] == "ready"
		return true)
	if type == Tab.WOUNDED:   # wie er het slechtst aan toe is, staat bovenaan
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
		style.set_content_margin_all(6)
		style.content_margin_left = 12
		style.content_margin_right = 12
		button.add_theme_stylebox_override(state, style)
	button.focus_mode = Control.FOCUS_NONE
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Figure.GOLD if gold else Color.WHITE)

func _add_member(member: GangMember) -> void:
	var row := make_row(member, gang)
	list.add_child(row)
	var info := _info_of(row)
	var needs := _needs_of(member)
	if needs.get_child_count() > 0:
		info.add_child(needs)
		info.move_child(needs, 1)   # meteen onder de naam
	for perk in member.perks:
		info.add_child(make_text("%s: %s" % [Perk.title(perk), Perk.description(perk)], 20, PERK_COLOR))
	if _statuses[member] == "ready":
		info.add_child(make_button("Promote to " + GangMember.RANK_NAMES[member.rank + 1], on_promote.bind(member), true, Figure.GOLD))

	var option: Dictionary = options.call(member)
	if option.note != "":
		info.add_child(make_label(option.note, 20, WEAPON_COLOR))
	if not option.buttons.is_empty():
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 12)
		info.add_child(buttons)
		for entry in option.buttons:
			buttons.add_child(make_button(entry[0], entry[1], entry[2]))

## Labels met wat dit personage nodig heeft: genezing, een wapen of een hogere rang
func _needs_of(member: GangMember) -> HFlowContainer:
	var needs := HFlowContainer.new()
	needs.mouse_filter = Control.MOUSE_FILTER_PASS
	needs.add_theme_constant_override("h_separation", 8)
	needs.add_theme_constant_override("v_separation", 6)
	if member.is_wounded:
		needs.add_child(_make_tag("Needs %d health" % (member.max_health - member.health), WOUND_COLOR))
	if member.weapon == "":
		needs.add_child(_make_tag("Needs a weapon", WEAPON_COLOR))
	if member.rank < GangMember.Rank.UNDERBOSS:
		var next_rank: String = GangMember.RANK_NAMES[member.rank + 1]
		match _statuses[member]:
			"ready":
				needs.add_child(_make_tag("Ready for " + next_rank, Figure.GOLD))
			"full":
				needs.add_child(_make_tag("Needs a free %s spot" % next_rank, GRAY))
			_:
				needs.add_child(_make_tag("%s at level %d" % [next_rank, GangMember.RANK_LEVELS[member.rank + 1]], GRAY))
	return needs

static func _make_tag(text: String, tag_color: Color) -> Label:
	var tag := make_label(text, 20, tag_color)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(tag_color, 0.14)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	tag.add_theme_stylebox_override("normal", style)
	return tag

static func _info_of(row: PanelContainer) -> Control:
	return row.find_child("Info", true, false)

## Eén regel met portret, naam en waarden. Met name_perks staan ook de namen van de perks erbij.
static func make_row(member: GangMember, gang: Gang, name_perks := false) -> PanelContainer:
	var panel := make_panel()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)

	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(80, 112)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)
	# Lichte achtergrond, zodat de zwarte lijnen goed te zien zijn
	var backdrop := Panel.new()
	backdrop.size = Vector2(80, 112)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop_style := StyleBoxFlat.new()
	backdrop_style.bg_color = Color("4b4a5c") if Style.is_gritty() else BattleGround.STREET
	backdrop_style.set_corner_radius_all(8)
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	portrait.add_child(backdrop)
	var figure := Figure.new()
	figure.position = Vector2(40, 58)
	figure.scale = Vector2.ONE * (1.6 if member.is_don else 1.4)
	figure.show_member(member, gang.color, gang.type)
	portrait.add_child(figure)

	var info := VBoxContainer.new()
	info.name = "Info"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var heading := HBoxContainer.new()
	info.add_child(heading)
	var name_label := make_label(member.name, 28)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	heading.add_child(make_label(member.rank_name, 22,
		Figure.GOLD if member.rank > GangMember.Rank.RUNNER else Color(0.6, 0.6, 0.65)))
	if member.is_turncoat:
		info.add_child(make_label("Turncoat from " + GangType.title(member.turned_from), 20,
			GangType.INFO[member.turned_from].color.lightened(0.3)))
	info.add_child(make_label("Level %d, %s, XP %s" % [member.level, member.kills_text(), member.xp_text()], 20, Color("ffd76a")))
	if member.reputation > 0:
		info.add_child(make_label("%s: enemies hit %d%% softer" % [member.reputation_title, roundi(member.intimidation() * 100)], 20, Figure.GOLD))
	info.add_child(make_label("Health %d of %d" % [member.health, member.max_health], 22,
		Color.RED.lerp(Color.GREEN, member.health_ratio()).lightened(0.35)))
	if member.training > 0 or member.trained > 0:
		var gym_text := "Gym: +%d of %d" % [member.trained, Building.MAX_TRAINED]
		if member.training > 0 and member.can_train():
			gym_text += ", busy with the next"
		info.add_child(make_label(gym_text, 20, Color("f7b267")))

	if member.weapon != "":
		info.add_child(make_label("%s: %s" % [Weapon.title(member.weapon), Weapon.bonus_text(member.weapon)], 20, Color("8fd0ff")))

	var stats := GridContainer.new()
	stats.columns = 3
	stats.add_theme_constant_override("h_separation", 22)
	stats.add_theme_constant_override("v_separation", 0)
	info.add_child(stats)
	for stat in STATS:
		var value: int = member.get(stat[1])
		# Opvallend goed is groen, opvallend zwak is oranje
		var color := Color("7ee08a") if value >= stat[2] else Color("f0a35e") if value <= stat[3] else Color(0.8, 0.8, 0.85)
		stats.add_child(make_label("%s %d" % [stat[0], value], 22, color))
	if name_perks and not member.perks.is_empty():
		info.add_child(make_text(", ".join(member.perks.map(Perk.title)), 20, PERK_COLOR))
	return panel
