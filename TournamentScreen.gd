class_name TournamentScreen
extends ListScreen

## Het schema van een toernooi met de uitslagen tot nu toe. Van elk gevecht kiest de speler of hij het wil zien.

signal watch_pressed
signal skip_pressed
signal finish_pressed

const GRAY := MenuTheme.DIM
const SMALL_FACE := Vector2(40, 50)

var tournament: Tournament
var _watch: HBoxContainer
var _skip: HBoxContainer
var _again: HBoxContainer

func _init(shown: Tournament, screen: Vector2, on_close: Callable, on_again: Callable) -> void:
	super("Tournament", Figure.GOLD, screen, on_close)
	tournament = shown
	# Komt over het schema heen, zodat gevechten die worden uitgerekend gewoon doorgaan
	bar.add_action("settings", func(): open_over(SettingsScreen.new(SettingsScreen.Place.FIGHTS, size, func(): pass)))
	split([1.8, 1])
	use_column(1)
	_again = add_actions([["Change", close_button.pressed.emit, false], ["Play it again", on_again, true]])
	_skip = add_actions([["Skip this one", skip_pressed.emit, false], ["Skip all", finish_pressed.emit, false]])
	_watch = add_actions([["Watch fight", watch_pressed.emit, true]])

func _go_back() -> void:
	if tournament.champion() or tournament.matches.all(func(m): return m.note == ""):
		super()
	else:
		ask("Leave this tournament? The results so far will be lost.", "Leave", close_button.pressed.emit)

## busy = er wordt nu een gevecht uitgerekend
func refresh(busy := false) -> void:
	var places := scrolled()
	for i in columns.size():
		use_column(i)
		clear_list()
	var champion := tournament.champion()
	_watch.visible = champion == null
	_skip.visible = champion == null
	_again.visible = champion != null
	for button: Button in _watch.get_children() + _skip.get_children():
		button.disabled = busy
	if champion:
		_add_champion(champion)
	else:
		_add_next(busy)
	if tournament.setup.league:
		_add_table()
	use_column(0)
	var next_panel: Control = null
	var view: BracketView = null
	if tournament.setup.league:
		next_panel = _add_rounds()
	else:
		view = BracketView.new(tournament)
		list.add_child(view)
	if not is_inside_tree():
		return
	if view:
		scroll_to([places[0] if champion else roundi(view.next_position()) - 60])
	elif next_panel:
		_show_panel(next_panel)

func _show_panel(panel: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(panel):
		columns[0].ensure_control_visible(panel)

func _add_champion(champion: FightSide) -> void:
	list.add_child(FightResultScreen.make_winner(champion, champion.gang.gang_name, "win the tournament!", 480))
	var top := tournament.top_fighter()
	if not top.is_empty() and top[2] > 0:
		add_box("Most kills" if tournament.setup.deadly else "Most knockouts").add_child(FightResultScreen.make_fighter(top[0], top[1], top[2]))

## Wie er nu tegen elkaar moeten
func _add_next(busy: bool) -> void:
	var fight := tournament.next_match()
	var box := add_box("Next fight" if not busy else "Fighting...")
	box.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for i in fight.who:
		if row.get_child_count() > 0:
			row.add_child(make_heading("VS", MenuTheme.EDGE, 40 if fight.who.size() == 2 else 26))
		var side := tournament.entrants[i]
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 0)
		var face := make_face(side.gang.type, don_of(side.gang.type), side.gang.color)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(face)
		for label: Label in [make_heading(side.gang.gang_name, MenuTheme.CREAM, 26 if fight.who.size() == 2 else 20), make_label("%d fighters" % side.members.size(), 18, GRAY)]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(label)
		row.add_child(cell)
	var fought := tournament.matches.filter(func(m): return m.note != "")
	if not fought.is_empty():
		var last := make_text("Last fight: %s" % fought[-1].note, 19, GRAY)
		last.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(last)

# ---------- Competitie ----------

func _add_table() -> void:
	var box := add_box("Standings")
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for title in ["", "Gang", "Won", "Lost", "Left", "Kills" if tournament.setup.deadly else "KOs"]:
		grid.add_child(make_label(title, 18, GRAY))
	for i in tournament.ranking():
		var gang := tournament.entrants[i].gang
		grid.add_child(make_face(gang.type, don_of(gang.type), gang.color, SMALL_FACE))
		var name_label := make_label(gang.gang_name, 22)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		for key in ["won", "lost", "standing", "kills"]:
			var number := make_heading(str(tournament.table[i][key]), MenuTheme.GOLD if key == "won" else MenuTheme.CREAM, 24)
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grid.add_child(number)

## Geeft het kaartje terug van het gevecht dat nu aan de beurt is
func _add_rounds() -> Control:
	var next := tournament.next_match()
	var next_panel: Control = null
	for round in range(1, tournament.rounds + 1):
		add_section(tournament.round_title(round))
		start_grid(2)
		for fight in tournament.matches_in(round):
			var panel := _add_match(fight)
			if fight == next:
				next_panel = panel
				var style: StyleBoxFlat = panel.get_theme_stylebox("panel")
				style.border_color = MenuTheme.GOLD
				style.set_border_width_all(3)
	return next_panel

func _add_match(fight: Tournament.Match) -> PanelContainer:
	var panel := make_panel()
	put(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	for side in range(2):
		var i := fight.who[side]
		var gang := tournament.entrants[i].gang
		var is_out := fight.winner >= 0 and fight.winner != i
		var face := make_face(gang.type, don_of(gang.type), gang.color, SMALL_FACE)
		var name_label := make_label(gang.gang_name, 21)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		for part: Control in [face, name_label]:
			part.modulate.a = 0.4 if is_out else 1.0
		if side == 0:
			row.add_child(face)
			row.add_child(name_label)
			row.add_child(make_heading("VS" if fight.wins.values().max() == 0 else "%d - %d" % [fight.wins[fight.who[0]], fight.wins[fight.who[1]]],
				MenuTheme.GOLD, 24))
		else:
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(name_label)
			row.add_child(face)
	return panel
