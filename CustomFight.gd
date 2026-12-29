class_name CustomFight
extends Control

## Eigen gevechten vanuit het hoofdmenu. Regelt welk scherm er te zien is en laat de gevechten lopen:
## FightSetupScreen om alles te kiezen, CrewScreen voor één bende, FightResultScreen voor de uitslag,
## FightOddsScreen om een gevecht vele keren uit te rekenen en TournamentScreen voor een toernooi.
## Niets hiervan raakt een opgeslagen spel.

signal closed

const UNSEEN_BUDGET := 30       # zoveel milliseconden per beeld rekent een gevecht dat niemand ziet

var setup := FightSetup.load_saved()
var _screen: Control = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_show_setup()

func _show(screen: Control) -> void:
	# Een gevecht dat nog uitgerekend wordt, hoort bij het vorige scherm. Meteen weg, anders zet zijn
	# einde straks de snelheid van een nieuw gevecht terug.
	for child in get_children():
		if child is CustomBattle and not child.is_queued_for_deletion():
			remove_child(child)
			child.queue_free()
	if _screen:
		_screen.queue_free()
	_screen = screen
	if screen:
		add_child(screen)

func _size() -> Vector2:
	return get_viewport_rect().size

func _show_setup(places := []) -> void:
	Sound.music("menu")
	var screen := FightSetupScreen.new(setup, _size(), closed.emit)
	screen.start_pressed.connect(func():
		if setup.is_tournament:
			_play_tournament()
		else:
			_play_fight(setup.recruit(), setup.pick_place()))
	screen.simulate_pressed.connect(_simulate)
	screen.crew_pressed.connect(func(crew): _show_crew(crew, screen.scrolled()))
	_show(screen)
	screen.scroll_to(places)

func _show_crew(crew: FightCrew, places: Array) -> void:
	_show(CrewScreen.new(crew, _size(), _show_setup.bind(places), func():
		for other in setup.crews:
			if other != crew:
				other.copy_from(crew)))

# ---------- Vechten ----------

## Laat deze bendes vechten. Geeft de winnaar terug, of null als de speler het gevecht afbrak.
func _fight(sides: Array[FightSide], place: String, watch: bool) -> FightSide:
	if watch:
		var members := {}
		for side in sides:
			members[side.gang] = side.members
		await Packs.need(Battle.packs_for(members, place))
	var battle := CustomBattle.new()
	battle.skipped = not watch
	battle.skip_budget = UNSEEN_BUDGET
	battle.knockout = 0.0 if setup.deadly else FightClub.KNOCKOUT
	battle.things = setup.things
	add_child(battle)
	battle.start_fight(sides, place, setup.raid and setup.can_raid())
	var result: Array = await battle.fight_finished
	return result[0]

func _play_fight(sides: Array[FightSide], place: String) -> void:
	_show(null)
	var fighting: Array[FightSide] = []
	for side in sides:
		fighting.append(side.copy())
	var winner := await _fight(fighting, place, true)
	if winner == null:
		_show_setup()
		return
	PlayerStats.custom_fight(fighting, winner)
	Sound.music("menu")
	_show(FightResultScreen.new(fighting, winner, setup.deadly, _size(), _show_setup, func():
		_play_fight(sides, setup.pick_place())))   # met dezelfde mensen

# ---------- Uitrekenen ----------

func _simulate() -> void:
	var gangs: Array[Gang] = []
	for side in setup.recruit():
		gangs.append(side.gang)
	var screen := FightOddsScreen.new(gangs, _size(), _show_setup)
	_show(screen)
	screen.more_pressed.connect(func():
		if not screen.has_meta("running"):
			_run_odds(screen))
	_run_odds(screen)

func _run_odds(screen: FightOddsScreen) -> void:
	screen.set_meta("running", true)
	while is_instance_valid(screen) and not screen.is_queued_for_deletion() and not screen.is_done():
		var sides := setup.recruit()
		var winner := await _fight(sides, setup.pick_place(), false)
		if is_instance_valid(screen):
			screen.add_result(sides.find(winner), winner.standing.size())
	if is_instance_valid(screen):
		screen.remove_meta("running")

# ---------- Toernooi ----------

func _play_tournament() -> void:
	_show_tournament(Tournament.new(setup))

func _show_tournament(tournament: Tournament) -> TournamentScreen:
	var screen := TournamentScreen.new(tournament, _size(), _show_setup, _play_tournament)
	screen.watch_pressed.connect(_watch_next.bind(tournament))
	screen.skip_pressed.connect(_skip_fights.bind(screen, false))
	screen.finish_pressed.connect(_skip_fights.bind(screen, true))
	_show(screen)
	screen.refresh()
	return screen

func _watch_next(tournament: Tournament) -> void:
	_show(null)
	await _play_match(tournament, true)
	Sound.music("menu")
	_show_tournament(tournament)

func _skip_fights(screen: TournamentScreen, all: bool) -> void:
	var tournament := screen.tournament
	screen.refresh(true)
	await _play_match(tournament, false)
	while is_instance_valid(screen) and not screen.is_queued_for_deletion() and all and tournament.next_match() != null:
		screen.refresh(true)
		await _play_match(tournament, false)
	if is_instance_valid(screen):
		screen.refresh()

## Het volgende gevecht. Breekt de speler het af, dan staat het nog open.
func _play_match(tournament: Tournament, watch: bool) -> void:
	var fight := tournament.next_match()
	var sides := tournament.sides_for(fight)
	var winner := await _fight(sides, setup.pick_place(), watch)
	if winner:
		tournament.report(fight, sides, winner)
		PlayerStats.custom_fight(sides, winner)
		if tournament.champion():
			PlayerStats.tournament_won(tournament.champion().gang)
