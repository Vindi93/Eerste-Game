class_name TournamentScreen
extends ListScreen

## Het schema van een toernooi met de uitslagen tot nu toe. Van elk gevecht kiest de speler of hij het wil zien.

signal watch_pressed
signal skip_pressed
signal finish_pressed

const GRAY := Color(0.75, 0.75, 0.8)
const DIM := Color(0.5, 0.5, 0.56)

var tournament: Tournament
var _buttons := HBoxContainer.new()
var _again: Button

func _init(shown: Tournament, screen: Vector2, on_close: Callable, on_again: Callable) -> void:
	super("Tournament", Figure.GOLD, screen, on_close)
	tournament = shown
	close_button.text = "Leave the tournament"
	_add_settings_button()
	_buttons.add_theme_constant_override("separation", 8)
	scroll.add_sibling(_buttons)
	_again = add_main_button("Play it again", on_again)
	var watch := make_button("Watch next fight", watch_pressed.emit, true, Figure.GOLD)
	watch.size_flags_stretch_ratio = 1.5
	for button in [watch, make_button("Skip it", skip_pressed.emit), make_button("Skip all", finish_pressed.emit)]:
		button.custom_minimum_size.y = 90
		_buttons.add_child(button)

## Naast de knop om het toernooi te verlaten
func _add_settings_button() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	close_button.add_sibling(row)
	close_button.reparent(row, false)
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.size_flags_stretch_ratio = 2.0
	var button := make_button("Settings", _show_settings)
	button.custom_minimum_size.y = 100
	button.add_theme_font_size_override("font_size", 30)
	row.add_child(button)

## Komt over het schema heen, zodat gevechten die worden uitgerekend gewoon doorgaan
func _show_settings() -> void:
	var settings := FightSettingsScreen.new(size, func(): pass)
	settings.close_button.pressed.connect(settings.queue_free)
	add_child(settings)

## busy = er wordt nu een gevecht uitgerekend
func refresh(busy := false) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var champion := tournament.champion()
	_buttons.visible = champion == null
	_again.visible = champion != null
	for button: Button in _buttons.get_children():
		button.disabled = busy
	if champion:
		close_button.text = "Change the tournament"
		_add_champion(champion)
	if tournament.setup.league:
		_add_table()
	var next := tournament.next_match()
	var next_panel: Control = null
	for round in range(1, tournament.rounds + 1):
		list.add_child(make_label(tournament.round_title(round), 28, Figure.GOLD))
		for fight in tournament.matches_in(round):
			var panel := _add_match(fight, fight == next, busy)
			if fight == next:
				next_panel = panel
	if is_inside_tree():
		if champion:
			scroll_to(0)
		elif next_panel:
			_show_panel(next_panel)

func _show_panel(panel: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(panel):
		scroll.ensure_control_visible(panel)

func _add_champion(champion: FightSide) -> void:
	var box := add_box("%s win the tournament!" % champion.gang.gang_name, GangType.icon(champion.gang.type), champion.gang.color)
	var top := tournament.top_fighter()
	if not top.is_empty() and top[2] > 0:
		var member: GangMember = top[0]
		box.add_child(FightResultScreen.make_fighter(member, top[1], "Most %s: %s\n%s of %s\n%d in total" % [
			"kills" if tournament.setup.deadly else "knockouts", member.name, member.rank_name, top[1].name_with_the, top[2]]))

func _add_table() -> void:
	var box := add_box("Standings")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for title in ["Gang", "Won", "Lost", "Left", "Kills" if tournament.setup.deadly else "KOs"]:
		grid.add_child(make_label(title, 20, GRAY))
	for i in tournament.ranking():
		var gang := tournament.entrants[i].gang
		var name_label := make_label(gang.gang_name, 24, gang.color.lightened(0.35))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		for key in ["won", "lost", "standing", "kills"]:
			grid.add_child(make_label(str(tournament.table[i][key]), 24))

func _add_match(fight: Tournament.Match, is_next: bool, busy: bool) -> PanelContainer:
	var panel := make_panel()
	list.add_child(panel)
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel")
	if is_next:
		style.border_color = Figure.GOLD
		style.set_border_width_all(3)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	for i in fight.who:
		var entrant := tournament.entrants[i]
		var row := HBoxContainer.new()
		box.add_child(row)
		var is_out := fight.winner >= 0 and fight.winner != i
		var name_label := make_label(entrant.gang.gang_name, 25, DIM if is_out else entrant.gang.color.lightened(0.35))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var right := ""
		if tournament.wins_needed() > 1 and fight.who.size() > 1:
			right = str(fight.wins[i])
		elif fight.winner == i:
			right = "through" if fight.who.size() == 1 else "won"
		elif fight.winner < 0:
			right = "%d people" % entrant.members.size()
		row.add_child(make_label(right, 22, DIM if is_out else Color.WHITE))
	if is_next and busy:
		box.add_child(make_text("Fighting...", 20, Figure.GOLD))
	elif fight.note != "":
		box.add_child(make_text(fight.note, 20, GRAY))
	return panel
