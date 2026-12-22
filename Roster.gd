class_name Roster
extends ColorRect

## Scherm met alle personages uit een groep: hun portret, naam en waarden.
## promotion_status(member) geeft terug wat er met de volgende rang kan:
## "" = nog niet, "full" = geen plek vrij, "ready" = kan nu.

const STATS := [["Strength", "strength"], ["Speed", "speed"], ["Defense", "defense"]]

static func create(title: String, members: Array[GangMember], gang_color: Color, screen: Vector2, on_close: Callable,
		promotion_status: Callable, on_promote: Callable) -> Roster:
	var roster := Roster.new()
	roster.color = Color(0.08, 0.08, 0.1)
	roster.size = screen

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	roster.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var heading := _make_label("%s (%d)" % [title, members.size()], 34, gang_color)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for member in members:
		var row := make_row(member, gang_color)
		list.add_child(row)
		var next_rank: String = GangMember.RANK_NAMES.get(member.rank + 1, "")
		match promotion_status.call(member):
			"full":
				_info_of(row).add_child(_make_label("Ready for %s, but there is no free spot" % next_rank, 20, Color(0.7, 0.7, 0.75)))
			"ready":
				var promote := Button.new()
				promote.text = "Promote to " + next_rank
				promote.custom_minimum_size = Vector2(0, 70)
				promote.mouse_filter = Control.MOUSE_FILTER_PASS
				promote.add_theme_font_size_override("font_size", 24)
				promote.add_theme_color_override("font_color", Figure.GOLD)
				promote.pressed.connect(on_promote.bind(member))
				_info_of(row).add_child(promote)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 100)
	close.add_theme_font_size_override("font_size", 30)
	close.pressed.connect(on_close)
	vbox.add_child(close)
	return roster

static func _make_label(text: String, font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

static func _info_of(row: PanelContainer) -> Control:
	return row.find_child("Info", true, false)

## Eén regel met portret, naam en waarden
static func make_row(member: GangMember, gang_color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS   # zodat je overal kunt scrollen
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.17, 0.22)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)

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
	var name_label := _make_label(member.name, 28)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	heading.add_child(_make_label(member.rank_name, 22,
		Figure.GOLD if member.rank > GangMember.Rank.RUNNER else Color(0.6, 0.6, 0.65)))
	info.add_child(_make_label("Level %d, %s, XP %s" % [member.level, member.kills_text(), member.xp_text()], 20, Color("ffd76a")))
	info.add_child(_make_label("Health %d of %d" % [member.health, member.max_health], 22,
		Color.RED.lerp(Color.GREEN, member.health_ratio()).lightened(0.35)))
	if member.training > 0 or member.trained > 0:
		var gym_text := "Gym: +%d of %d" % [member.trained, Building.MAX_TRAINED]
		if member.can_train():
			gym_text += ", next after %d more turns" % (Building.TRAINING_TURNS - member.training)
		info.add_child(_make_label(gym_text, 20, Color("f7b267")))

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 22)
	info.add_child(stats)
	for stat in STATS:
		var value: int = member.get(stat[1])
		# Opvallend goed is groen, opvallend zwak is oranje
		var color := Color("7ee08a") if value >= 12 else Color("f0a35e") if value <= 8 else Color(0.8, 0.8, 0.85)
		stats.add_child(_make_label("%s %d" % [stat[0], value], 22, color))
	return panel
