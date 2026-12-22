class_name Roster
extends ListScreen

## Scherm met alle personages uit een groep: hun portret, naam en waarden.
## promotion_status(member) geeft terug wat er met de volgende rang kan:
## "" = nog niet, "full" = geen plek vrij, "ready" = kan nu.
## options(member) geeft {"note": tekst, "buttons": [[tekst, actie, kan het nu], ...]}.

# Naam, waarde, en vanaf en tot welke waarde die opvallend goed of zwak is
const STATS := [
	["Strength", "strength", 12, 8], ["Speed", "speed", 12, 8], ["Defense", "defense", 12, 8],
	["Agility", "agility", 13, 7], ["Loyalty", "loyalty", 13, 7], ["Aura", "aura", GangMember.REPUTATIONS[0].aura, -1],
	["Charisma", "charisma", GangMember.HIGH_CHARISMA, 7],
]

const PERK_COLOR := Color("d3a6ff")

static func create(title: String, members: Array[GangMember], gang_color: Color, screen: Vector2, on_close: Callable,
		promotion_status: Callable, on_promote: Callable, options: Callable) -> Roster:
	var roster := Roster.new("%s (%d)" % [title, members.size()], gang_color, screen, on_close)
	for member in members:
		var row := make_row(member, gang_color)
		roster.list.add_child(row)
		var info := _info_of(row)
		for perk in member.perks:
			info.add_child(make_text("%s: %s" % [Perk.title(perk), Perk.description(perk)], 20, PERK_COLOR))
		var next_rank: String = GangMember.RANK_NAMES.get(member.rank + 1, "")
		match promotion_status.call(member):
			"full":
				info.add_child(make_label("Ready for %s, but there is no free spot" % next_rank, 20, Color(0.7, 0.7, 0.75)))
			"ready":
				info.add_child(make_button("Promote to " + next_rank, on_promote.bind(member), true, Figure.GOLD))

		var option: Dictionary = options.call(member)
		if option.note != "":
			info.add_child(make_label(option.note, 20, Color("8fd0ff")))
		if not option.buttons.is_empty():
			var buttons := HBoxContainer.new()
			buttons.add_theme_constant_override("separation", 12)
			info.add_child(buttons)
			for entry in option.buttons:
				buttons.add_child(make_button(entry[0], entry[1], entry[2]))
	return roster

static func _info_of(row: PanelContainer) -> Control:
	return row.find_child("Info", true, false)

## Eén regel met portret, naam en waarden. Met name_perks staan ook de namen van de perks erbij.
static func make_row(member: GangMember, gang_color: Color, name_perks := false) -> PanelContainer:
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
	backdrop_style.bg_color = BattleGround.STREET
	backdrop_style.set_corner_radius_all(8)
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	portrait.add_child(backdrop)
	var figure := Figure.new()
	figure.position = Vector2(40, 58)
	figure.scale = Vector2.ONE * (1.6 if member.is_don else 1.4)
	figure.show_member(member, gang_color)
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
