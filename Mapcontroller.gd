extends Node2D
class_name MapController

@export var grid_width: int = 14
@export var grid_height: int = 10
@export var tile_size: int = 48   # wordt automatisch aangepast aan het scherm

# Bovenaan staat de balk met de beurt, de schermen, het geld en End turn. Links op de kaart staan de
# bendes en de zoomknoppen, en rechts ernaast het paneel over het gekozen blok.
const SIDE_MARGIN := 14.0
const GAP := 12.0
const ZOOM_BUTTON := Vector2(60, 60)
const MENU_FACE := Vector2(84, 105)
const REGEN_MIN := 5            # elk character krijgt per beurt willekeurig
const REGEN_MAX := 10           # tussen REGEN_MIN en REGEN_MAX levenspunten terug
const MEMBERS_PER_CAPO := 5     # tijdens het spel mag een bende één Capo hebben per zoveel leden
const START_MEMBERS_PER_CAPO := 10   # een bende begint met één Capo per zoveel leden, de Don meegeteld...
const START_SOLDIERS_PER_CAPO := 2   # ...en met zoveel Soldiers per Capo
const AI_MOVES := 2             # zetten per beurt voor de computer...
const AI_TROOPS_PER_MOVE := 15  # ...en een extra zet voor elke zoveel leden...
const AI_MAX_MOVES := 6         # ...tot dit maximum
const AI_VILLA_GUARDS := 0.25   # zoveel van wie aan het begin van de beurt in een thuisbasis staat, blijft daar
const AI_TRAINEES := 2          # zoveel leden laat de computer in een gym trainen
const AI_WOUNDED := 0.5         # onder dit deel van zijn gezondheid gaat iemand naar het ziekenhuis
const AI_ATTACK_RATIO := 1.2    # zoveel sterker wil de computer zijn voor hij aanvalt...
const AI_VILLA_RATIO := 2.0     # ...en voor een thuisbasis, want daar verliest hij anders bijna iedereen
const AI_PURCHASES := 40        # zoveel troepen en wapens koopt de computer hoogstens per beurt
const AI_ARMY_CHANCE := 0.5     # kans dat de computer deze beurt aan zijn leger besteedt in plaats van spaart
const AI_ARMY_CHANCE_OUTNUMBERED := 0.7   # hetzelfde als een andere bende meer troepen heeft
const AI_THREAT_DISTANCE := 2   # een sterkere vijand binnen zoveel stappen van een thuisbasis is een bedreiging
const AI_HOME_SAFETY := 1.2      # zoveel keer de kracht van die vijanden houdt de computer daar als hun bende sterker is...
const AI_HOME_SAFETY_STRONGER := 0.5   # ...en zoveel als hij zelf de sterkste is, want dan moet hij durven aanvallen
const AI_MAX_HOLD := 0.75        # maar hoogstens dit deel blijft daarvoor thuis, anders komt er geen beweging meer in het spel
const AI_SORTIE_RATIO := 1.5     # zoveel sterker wil hij zijn voor hij vanuit een thuisbasis aanvalt wie voor de deur staat
# Wat een upgrade de computer per beurt waard is, naast het extra geld dat het gebouw opbrengt
const AI_EXTRA_WORTH := {Building.GYM: 12, Building.HOSPITAL: 12, Building.YOUTH_CENTER: 20, Building.NIGHTCLUB: 5, Building.HARBOR: 8}
const AI_FIRST_WORTH := 1.4      # de eerste gym en het eerste ziekenhuis van een bende tellen zoveel zwaarder
const AI_BUILD_TURNS := 25       # over zoveel beurten telt de computer wat een gebouw op een lege plot opbrengt
const AI_SAME_WORTH := 0.85      # elk gebouw dat hij al van een soort heeft, maakt het volgende voor de computer zoveel minder waard
const AI_TASTE := 0.3           # zoveel scheelt het hoogstens per bende hoe graag ze een soort gebouw bouwt
const AI_GUARDED_DETOUR := 3    # zoveel stappen loopt de computer liever om dan door een bewaakte tegel van een ander
const AI_LANDMARK_BONUS := 2.0  # zoveel liever verovert de computer een haven of casino
const AI_CUT_OFF_WORTH := 0.5   # zoveel is elke tegel waard die een vijand door een zet kwijtraakt...
const AI_CUT_OFF_MAX := 4.0     # ...tot dit maximum
const AI_ENCLOSE_WORTH := 0.5   # zoveel is elke tegel waard die de computer met een zet insluit...
const AI_ENCLOSE_BUILDING := 3.0   # ...en dit komt erbij voor elk gebouw daartussen...
const AI_ENCLOSE_MAX := 6.0     # ...tot dit maximum
const SURROUND_MIN := 5 / 8.0   # een vakje van niemand met zo'n deel van de 8 buren van één bende wordt van die bende
const RECRUIT_PRICE := 40       # een nieuwe troep kost dit bedrag...
const RECRUIT_PRICE_PER_MEMBER := 2   # ...plus dit voor elk lid dat de bende al heeft
const NEW_LAND_TURNS := 1       # veroverd gebied is alleen nieuw in de beurt zelf, daarna loop je er gewoon door
const MOVE_TIME := 0.35          # seconden waarin het gezicht van de leider naar de volgende tegel schuift
const MAX_DETOUR := 4   # zoveel stappen mag het van de ene kant van een neutraal gebouw naar de andere zijn
const CITY_ATTEMPTS := 50        # zoveel steden proberen we voordat er een bende afvalt
const DIRECTIONS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
# De namen en kleuren in spellen van voor de gangtypes. Nieuwe spellen gebruiken GangType.
const GANG_COLORS := {
	"Player": Color("28b3c4"), "Rivals": Color("df4a42"), "Shadows": Color("8d5fd3"),
	"Crows": Color("ee9a2b"), "Wolves": Color("6cb644"),
}
# In spellen die zijn opgeslagen toen het spel nog Nederlands was, staan deze namen
const OLD_GANG_NAMES := {
	"Speler": "Player", "Rivalen": "Rivals", "Schaduwen": "Shadows", "Kraaien": "Crows", "Wolven": "Wolves",
}

var nodes: Dictionary = {}         # positie -> MapNode. Een thuisbasis staat er één keer in, met haar linkerbovenhoek
var _cells := {}                   # elk blok land -> de positie in nodes waar het bij hoort
var _links := {}                   # positie in nodes -> de posities waar je er vandaan kunt komen
var gangs: Array[Gang] = []
var current_gang_index: int = 0
var current_gang: Gang:
	get: return gangs[current_gang_index] if gangs.size() > 0 else null

var city_map: CityMap
var zoom_buttons: Array[Button] = []   # uitzoomen en inzoomen
var map_view: MapView             # laat de kaart zien en regelt zoomen, slepen en tikken
var city_seed := 0                # bepaalt welke gewone huizen waar staan
var selected_pos: Vector2i = Vector2i(-1, -1)
var viewed_pos: Vector2i = Vector2i(-1, -1)   # aangetikt om te bekijken, niet om te verplaatsen
var move_ui: Control         # het paneel om te verplaatsen, of een TacticScreen
var attack_tactic := Tactic.STORM     # wat de speler het laatst koos, zie Tactic
var defend_tactic := Tactic.PROTECT
var amount_slider: HSlider
var amount_label: Label
var loss_label: Label        # waarschuwing dat je met deze aanval gebied kunt kwijtraken
var confirm_button: Button
var _pending_move = {}
var _villa_guards := {}      # thuisbasis -> zoveel troepen houdt de computer daar deze beurt minstens...
var _villa_max_guards := {}  # ...en zoveel hoogstens als er vijanden voor de deur staan
var nav: NavBar              # de balk bovenaan, ook met het beurtnummer of welke andere bende bezig is
var side: PlacePanel         # het paneel rechts
var money_badge: MoneyBadge
var gang_bar: GangBar
var skip_fights := false     # gevechten tussen andere bendes niet laten zien
var in_battle := false
var is_moving := false       # er schuift een groep over de kaart
var ending_turn := false
var game_over := false
var lost_without_heir := false   # de Don van de speler viel en niemand kon hem opvolgen
var start_troops := 10      # troepen waarmee elke bende begint
var villa_troops := 1       # nieuwe troepen die elke thuisbasis per beurt voor haar eigenaar maakt
var turn_number := 0        # hoeveelste beurt van de speler dit is
var save_id := 0            # nummer van het opgeslagen spel, 0 = nog niet opgeslagen
var save_name := ""         # de eigen naam van dat spel, leeg = geen
var unsaved := true         # is er iets veranderd sinds de laatste keer opslaan?
var autosave_failed := false   # de speler weet al dat autosave niet lukt
var menu_ui: Control
var _leave_menu := Callable()   # wat Escape doet in het paneel dat open is
var _open_shop := _on_money_pressed   # het scherm waar de speler nu iets koopt, om na een aankoop opnieuw te openen
var notice := ""            # belangrijk nieuws dat de speler nog moet wegtikken
var move_rows: Dictionary = {}   # personage -> regel in het verplaatsscherm
var chosen: Array[GangMember] = []   # wie er bij deze zet meegaan

var fight_club := FightClub.new(self)
var home_rules := HomeRules.new(self)
var event_log := EventLog.new(self)
var city_rules := CityRules.new(self)
var ai_posts := AiPosts.new(self)
var rogues := Rogues.new(self)
var armory := Armory.new(self)
var game_stats := GameStats.new(self)

signal turn_started(gang: Gang)

func _ready() -> void:
	var tree = get_tree()
	if tree.has_meta("load_game"):
		var data: Dictionary = tree.get_meta("load_game")
		tree.remove_meta("load_game")
		_load_game(data)
		return

	if tree.has_meta("grid_width"):
		grid_width = tree.get_meta("grid_width")
	if tree.has_meta("grid_height"):
		grid_height = tree.get_meta("grid_height")
	var ai_count := 2
	if tree.has_meta("ai_count"):
		ai_count = tree.get_meta("ai_count")
	if tree.has_meta("start_troops"):
		start_troops = tree.get_meta("start_troops")
	if tree.has_meta("villa_troops"):
		villa_troops = tree.get_meta("villa_troops")

	city_seed = randi()
	_create_gangs(tree.get_meta("gang_type", GangType.MAFIA), ai_count)
	_create_city()
	_fit_grid_to_screen()
	_create_ui()
	_populate_city()
	game_stats.begin()
	_start_turn()

func _process(_delta: float) -> void:
	game_stats.tick()

func _exit_tree() -> void:
	# De andere schermen houden hun eigen achtergrond
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))

# ---------- Opbouw ----------

## Bedenkt een stad waar alle thuisbasissen in passen, en maakt de tegels
func _create_city() -> void:
	var plan: CityPlan
	var starts: Array[Vector2i] = []
	var attempts := 0
	while starts.is_empty():
		attempts += 1
		if attempts % CITY_ATTEMPTS == 0:
			gangs.pop_back()   # het menu laat niet meer bendes toe dan er passen, dus dit komt niet voor
		plan = CityPlan.new(grid_width, grid_height)
		starts = plan.pick_starts(gangs.size())
	for i in range(gangs.size()):
		gangs[i].base_position = starts[i]
		for cell in CityPlan.home_cells(starts[i]):
			plan.tiles.erase(cell)
		plan.tiles[starts[i]] = false
	for pos in plan.tiles:
		var map_node := MapNode.new()
		map_node.position = pos
		map_node.is_bridge = plan.tiles[pos]
		map_node.wide = pos in starts
		nodes[pos] = map_node
	_link_tiles()

## Onthoudt welke blokken bij welke tegel horen, en welke tegels naast elkaar liggen
func _link_tiles() -> void:
	for pos in nodes:
		for cell in nodes[pos].cells():
			_cells[cell] = pos
	for pos in nodes:
		var sides: Array[Vector2i] = []
		for cell in nodes[pos].cells():
			for d in DIRECTIONS:
				var side: Vector2i = _cells.get(cell + d, pos)
				if side != pos and side not in sides:
					sides.append(side)
		_links[pos] = sides

## De blokken land rond deze tegel, elk als de tegel waar het bij hoort. Een thuisbasis die met
## twee blokken aan deze tegel grenst, staat er dus twee keer in.
func _around(pos: Vector2i, corners := true) -> Array[Vector2i]:
	var around: Array[Vector2i] = []
	for cell in _ring(pos, corners):
		if _cells.has(cell):
			around.append(_cells[cell])
	return around

## Alle blokken rond deze tegel, ook water. Zonder corners alleen die er recht naast liggen.
func _ring(pos: Vector2i, corners := true) -> Array[Vector2i]:
	if nodes[pos].wide:
		return CityPlan.around_home(pos, corners)
	var ring: Array[Vector2i] = []
	for x in range(-1, 2):
		for y in range(-1, 2):
			if absi(x) + absi(y) == 1 or (corners and absi(x) + absi(y) == 2):
				ring.append(pos + Vector2i(x, y))
	return ring

## De tegels rond alle thuisbasissen. Daar staan alleen huizen of parken, nooit iets anders.
func _around_homes(corners := true) -> Dictionary:
	var around := {}
	for gang in gangs:
		for pos in _around(gang.base_position, corners):
			around[pos] = true
	return around

## Maakt de kaart voor alle tegels in nodes. De bendes moeten er al zijn, want het lijstje daarvan
## neemt ook ruimte in.
func _fit_grid_to_screen() -> void:
	var window := _map_window()
	gang_bar = GangBar.new(gangs.size())
	gang_bar.position = Vector2(SIDE_MARGIN, TopBar.HEIGHT + SIDE_MARGIN)
	var covers := _map_covers()
	var fit := MapView.best_fit(grid_width, grid_height, _cells.keys(), window, covers)
	tile_size = int(fit.block)
	city_map = Style.new_map(grid_width, grid_height, tile_size, _cells.keys())
	for node: MapNode in nodes.values():
		if node.wide:
			city_map.make_home(node.position)
	RenderingServer.set_default_clear_color(city_map.background)
	if city_map.backdrop:
		var backdrop := TextureRect.new()
		backdrop.texture = city_map.backdrop
		backdrop.stretch_mode = TextureRect.STRETCH_TILE
		backdrop.size = get_viewport_rect().size
		get_viewport().size_changed.connect(func(): backdrop.size = get_viewport_rect().size)
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)
	map_view = MapView.new(city_map, window, fit.origin, covers)
	map_view.position.y = TopBar.HEIGHT
	map_view.tapped.connect(_on_tile_tapped)
	map_view.tapped_water.connect(_on_water_tapped)
	add_child(map_view)
	map_view.start_at(nodes[gangs[0].base_position].middle())

## Zoveel ruimte heeft de kaart naast het paneel
func _map_window() -> Vector2:
	return get_viewport_rect().size - Vector2(PlacePanel.WIDTH, TopBar.HEIGHT)

## Waar iets over de kaart heen ligt, gemeten vanaf de hoek van de kaart
func _map_covers() -> Array[Rect2]:
	var zoom := _zoom_place(false) - Vector2(0, TopBar.HEIGHT)
	return [
		Rect2(0, 0, gang_bar.size.x + SIDE_MARGIN * 2, gang_bar.size.y + SIDE_MARGIN * 2),
		Rect2(0, zoom.y - SIDE_MARGIN, zoom.x + ZOOM_BUTTON.x * 2 + GAP + SIDE_MARGIN, ZOOM_BUTTON.y + SIDE_MARGIN * 2),
	]

## Zet alles op zijn plek als het venster een andere vorm krijgt, ook door Full screen
func _on_window_resized() -> void:
	var screen := get_viewport_rect().size
	nav.size.x = screen.x
	if menu_ui and not menu_ui is ListScreen:   # een lijst past zichzelf aan
		menu_ui.size = screen
	side.position.x = screen.x - PlacePanel.WIDTH
	side.size.y = screen.y - TopBar.HEIGHT
	if move_ui is PanelContainer:   # een TacticScreen past zichzelf aan
		move_ui.position = side.position
		move_ui.size = side.size
	for i in zoom_buttons.size():
		zoom_buttons[i].position = _zoom_place(i == 1)
	map_view.change_window(_map_window(), _map_covers())

## Waar deze zoomknop staat, inzoomen staat rechts van uitzoomen
func _zoom_place(zoom_in: bool) -> Vector2:
	var corner := Vector2(SIDE_MARGIN, get_viewport_rect().size.y - SIDE_MARGIN - ZOOM_BUTTON.y)
	return corner + Vector2(ZOOM_BUTTON.x + GAP, 0) if zoom_in else corner

func _create_ui() -> void:
	var screen := get_viewport_rect().size

	gang_bar.pressed.connect(_on_gang_bar_pressed)
	add_child(gang_bar)
	side = PlacePanel.new(screen.y - TopBar.HEIGHT)
	side.position = Vector2(screen.x - PlacePanel.WIDTH, TopBar.HEIGHT)
	side.opened.connect(_on_card_opened)
	side.member_pressed.connect(func(member): _on_roster_pressed(Roster.Tab.ALL, member))
	side.place_pressed.connect(func(node):
		if _player_can_act() and not move_ui:
			_go_to(node))
	add_child(side)
	money_badge = MoneyBadge.new()
	add_child(money_badge)
	visibility_changed.connect(func(): money_badge.set_boxed(not visible))

	nav = NavBar.new(screen.x)
	nav.button.pressed.connect(_on_nav_button)
	nav.chosen.connect(_on_nav_chosen)
	nav.end_turn_pressed.connect(_on_nav_end_turn)
	nav.set_active(false)
	add_child(nav)

	skip_fights = SettingsScreen.skips_fights()

	zoom_buttons = [_make_zoom_button("minus", false), _make_zoom_button("plus", true)]
	map_view.zoomed.connect(_update_zoom_buttons)
	_update_zoom_buttons()
	get_viewport().size_changed.connect(_on_window_resized)

## De knop linksboven: terug uit een scherm zonder eigen tab, en anders het menu
func _on_nav_button() -> void:
	if nav.is_back():
		menu_ui._go_back()
	elif _leave_list():
		_on_menu_pressed()

## Een klik op de balk bovenaan. Vanuit een lijst ga je meteen naar het andere scherm.
func _on_nav_chosen(tab: String) -> void:
	if not _leave_list():
		return
	match tab:
		"troops": _on_roster_pressed()
		"inventory": armory.open()
		"money": _on_money_pressed()
		"log": _on_log_pressed()

func _on_nav_end_turn() -> void:
	if _leave_list():
		_on_end_turn_pressed()

## Sluit de lijst die open is. Geeft terug of de speler daarna iets kan doen.
func _leave_list() -> bool:
	if menu_ui is ListScreen:
		_hide_menu()
	return _player_can_act()

## Of de speler iets kan aantikken op de kaart, de balk bovenaan en het menu
func _set_buttons(active: bool) -> void:
	nav.set_active(active)

func _make_zoom_button(icon: String, zoom_in: bool) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, MenuTheme.box(MenuTheme.FIELD_EDGE if state == "pressed" else Color("0f0d1e", 0.94), MenuTheme.FIELD_EDGE, 2))
	button.draw.connect(func(): MenuIcon.draw(button, icon, ZOOM_BUTTON / 2, 32, MenuTheme.OFF_EDGE if button.disabled else MenuTheme.CREAM))
	button.size = ZOOM_BUTTON
	button.position = _zoom_place(zoom_in)
	button.pressed.connect(func():
		var pos := _tapped()
		map_view.zoom_step(zoom_in, nodes[pos].middle() if nodes.has(pos) else Vector2.INF))
	add_child(button)
	return button

func _update_zoom_buttons() -> void:
	zoom_buttons[0].disabled = not map_view.can_zoom(false)
	zoom_buttons[1].disabled = not map_view.can_zoom(true)

func _create_gangs(player_type: String, ai_count: int) -> void:
	var player := Gang.create(player_type)
	player.is_player = true
	gangs.append(player)

	# De computer krijgt willekeurige andere gangs, elke gang komt hoogstens één keer voor
	var others := GangType.INFO.keys().filter(func(type): return type != player_type)
	others.shuffle()
	for type in others.slice(0, maxi(1, ai_count)):
		gangs.append(Gang.create(type))
	Sound.city(player_type)

## Zet de gebouwen en de bendes met hun eerste troepen in de stad
func _populate_city() -> void:
	_place_buildings()

	for gang in gangs:
		var base_node = nodes[gang.base_position]
		base_node.owner = gang
		var don := GangMember.create_don([] as Array[String], _pick_don(gang))
		gang.shape_member(don)
		base_node.add_troops([don] as Array[GangMember])
		var crew := _recruit(gang, gang.adjusted(start_troops, "start_troops"))
		_give_start_ranks(crew)
		base_node.add_troops(crew)

	_mark_parks()
	_refresh_all_tiles()

## Met welke Don deze bende begint. De speler krijgt de eerste, de computer wisselt af.
func _pick_don(gang: Gang) -> Dictionary:
	var options := GangDesign.of(gang.type).dons()
	return options[0] if gang.is_player else options.pick_random()

## Verdeelt de rangen onder de troepen waarmee een bende naast de Don begint. Ook een kleine
## bende krijgt een Capo, anders is die meteen verslagen als de Don valt.
func _give_start_ranks(crew: Array[GangMember]) -> void:
	var capos := maxi(1, (crew.size() + 1) / START_MEMBERS_PER_CAPO)
	for i in range(mini(crew.size(), capos * (1 + START_SOLDIERS_PER_CAPO))):
		crew[i].start_as(GangMember.Rank.CAPO if i < capos else GangMember.Rank.SOLDIER)

func _place_buildings() -> void:
	# Elke bende heeft een thuisbasis op de startplek. De rest van de stad heeft alleen lege bouwplots,
	# nooit vlak naast een thuisbasis.
	for gang in gangs:
		nodes[gang.base_position].building = Building.VILLA
		nodes[gang.base_position].home = gang
	for type in Building.landmarks():
		_place_landmark(type)
	_place_plots()

## Verspreidt de lege bouwplots over de stad. Elke bende krijgt er eerst twee bij haar in de buurt,
## waarvan een aan het water, zodat iedereen ongeveer dezelfde kansen heeft.
func _place_plots() -> void:
	var next_to_home := _around_homes()
	var free: Array[Vector2i] = []
	for pos in nodes:
		if nodes[pos].building == "" and not nodes[pos].is_bridge and not next_to_home.has(pos):
			free.append(pos)

	var wanted := maxi(1, roundi(float(nodes.size()) / Building.TILES_PER_PLOT))
	var by_water := free.filter(_is_waterside)
	var inland := free.filter(func(pos): return pos not in by_water)
	var plots: Array[Vector2i] = []
	for gang in gangs:
		var near := _steps_from([gang.base_position])
		_place_plot(by_water, plots, near)
		if not _place_plot(inland, plots, near):
			_place_plot(by_water, plots, near)
	while plots.size() < wanted and plots.size() < free.size():
		var wet := plots.filter(_is_waterside).size() < wanted * Building.WATER_PLOTS
		if not _place_plot(by_water if wet else inland, plots):
			_place_plot(free, plots)

## Maakt een van deze plekken een bouwplot, het liefst ver van de andere plots, en met near ook dicht
## bij een thuisbasis. Geeft false als er geen plek meer is.
func _place_plot(places: Array, plots: Array[Vector2i], near := {}) -> bool:
	var to_plots := _steps_from(plots)
	var best := Vector2i(-1, -1)
	var best_score := -INF
	for pos: Vector2i in places:
		if pos in plots:
			continue
		var score: float = randf() * 1.5 + minf(to_plots.get(pos, INF), 3) * 2.0 - near.get(pos, 0)
		if score > best_score:
			best = pos
			best_score = score
	if best_score == -INF:
		return false
	var waterside := _is_waterside(best)
	nodes[best].building = Building.PLOT
	nodes[best].look = 2 if waterside else randi() % 2   # de derde tekening in res://gangs/shared ligt aan het water
	plots.append(best)
	return true

## Of dit blok aan het water ligt. Rond de stad is overal water.
func _is_waterside(pos: Vector2i) -> bool:
	return DIRECTIONS.any(func(d): return not _cells.has(pos + d))

## Zet een gebouw neer waar er maar één van is, zie "spot" in Building.INFO. De twee dichtstbijzijnde
## bendes moeten er ongeveer even ver vandaan zitten, zodat niemand het cadeau krijgt.
func _place_landmark(type: String) -> void:
	var next_to_home := _around_homes(false)
	var spots := nodes.values().filter(func(n): return n.building == "" and not n.is_bridge and not next_to_home.has(n.position))
	var diagonal := _around_homes()
	if Building.is_neutral(type):
		# Niemand kan hier straks nog staan of langs
		spots = spots.filter(func(n): return n.troops.is_empty() and _is_connected_without(n.position))
		var out_of_the_way := spots.filter(func(n): return not _is_passage(n.position))
		if not out_of_the_way.is_empty():
			spots = out_of_the_way
	# In een spel dat al bezig is, het liefst op een plek die nog van niemand is
	for wish: Callable in [
			func(n): return not diagonal.has(n.position),
			func(n): return n.owner == null]:
		var fitting := spots.filter(wish)
		if not fitting.is_empty():
			spots = fitting

	var middle := Vector2.ZERO
	var others: Array[Vector2i] = []
	for pos in nodes:
		middle += Vector2(pos) / nodes.size()
		if nodes[pos].building in Building.landmarks():
			others.append(pos)
	var to_others := _steps_from(others)
	var to_bases := gangs.map(func(gang): return _steps_from([gang.base_position]))

	var best: MapNode = null
	var best_score := -INF
	for node: MapNode in spots:
		var steps := to_bases.map(func(distances): return distances.get(node.position, 0))
		steps.sort()
		var score := randf() + minf(steps[0], 4) * 1.5 + minf(to_others.get(node.position, INF), 4)
		if steps.size() > 1:
			score -= (steps[1] - steps[0]) * 2.0
		if Building.INFO[type].spot == "center":
			score -= Vector2(node.position).distance_to(middle)
		if score > best_score:
			best = node
			best_score = score
	if best:
		best.building = type
		if Building.is_neutral(type):
			best.owner = null

## Of je nog overal kunt komen als deze tegel dicht is
func _is_connected_without(pos: Vector2i) -> bool:
	var rest := nodes.duplicate()
	rest.erase(pos)
	return rest.is_empty() or CityPlan.distances(rest, [rest.keys()[0]], {}, _links).size() == rest.size()

## Of je flink moet omlopen als deze tegel dicht is, zoals op een landtong naar een brug
func _is_passage(pos: Vector2i) -> bool:
	var rest := nodes.duplicate()
	rest.erase(pos)
	var sides: Array[Vector2i] = _links[pos]
	if sides.any(func(side): return nodes[side].is_bridge):
		return true
	for side in sides:
		var steps := CityPlan.distances(rest, [side], {}, _links)
		if sides.any(func(other): return steps.get(other, INF) > MAX_DETOUR):
			return true
	return false

## In spellen van voor deze regel kan de fight club een brug blokkeren. Dan verhuist ze. Is ze dicht,
## dan wordt het een gewoon blok, en gaat ze weer open, dan krijgt ook een opgeslagen spel haar terug.
func _move_blocking_fight_club() -> void:
	var club := fight_club.place()
	if club != null and Building.FIGHT_CLUB_OPEN and not _is_passage(club.position):
		return
	if club != null:
		club.building = ""
	if Building.FIGHT_CLUB_OPEN:
		_place_landmark(Building.FIGHT_CLUB)

# ---------- Opslaan en laden ----------

func _to_save_data() -> Dictionary:
	var gang_list := []
	for g in gangs:
		gang_list.append({
			"name": g.gang_name,
			"type": g.type,
			"color": g.color.to_html(),
			"is_player": g.is_player,
			"money": g.money,
			"stock": g.stock,
			"base": [g.base_position.x, g.base_position.y],
			"is_defeated": g.is_defeated,
			"revenge_on": gangs.find(g.revenge_on),   # -1 = geen rogues
			"city_turns": g.city_turns,
			"challenge_wait": g.challenge_wait,
			"challenged_wait": g.challenged_wait,
			"truces": g.truces.keys().map(func(other): return [gangs.find(other), g.truces[other]]),
		})
	var node_list := []
	for pos in nodes:
		var n: MapNode = nodes[pos]
		node_list.append({
			"pos": [pos.x, pos.y],
			"owner": gangs.find(n.owner),   # -1 = van niemand
			"troops": n.troops.map(func(m): return m.to_save_data()),
			"building": n.building,
			"builder": n.builder,
			"look": n.look,
			"bridge": n.is_bridge,
			"wide": n.wide,
			"parts": n.parts,
			"tallies": n.tallies,
			"level": n.level,
			"patients": n.patients.map(func(m): return m.to_save_data()),
			"progress": n.progress,
			"new_land": n.new_land,
		})
	return {
		"turn": turn_number,
		"tactics": [attack_tactic, defend_tactic],
		"grid_width": grid_width,
		"grid_height": grid_height,
		"city_seed": city_seed,
		"start_troops": start_troops,
		"reinforcements": villa_troops,   # de oude naam, zodat eerder opgeslagen spellen blijven werken
		"current_gang": current_gang_index,
		"gangs": gang_list,
		"events": event_log.entries,
		"stats": game_stats.data,
		"nodes": node_list,
	}

func _load_game(data: Dictionary) -> void:
	# JSON kent alleen kommagetallen, daarom overal int()
	save_id = SaveGame.id_of(data)
	save_name = SaveGame.name_of(save_id)
	turn_number = int(data.turn)
	var tactics: Array = data.get("tactics", [attack_tactic, defend_tactic])
	attack_tactic = int(tactics[0])
	defend_tactic = int(tactics[1])
	grid_width = int(data.grid_width)
	grid_height = int(data.grid_height)
	start_troops = int(data.start_troops)
	villa_troops = int(data.reinforcements)
	current_gang_index = int(data.current_gang)
	city_seed = int(data.get("city_seed", data.id))

	for g in data.gangs:
		var gang := Gang.new()
		gang.gang_name = OLD_GANG_NAMES.get(g.name, g.name)
		gang.type = g.get("type", "")   # spellen van voor de gangtypes hebben geen type
		gang.color = GANG_COLORS.get(gang.gang_name, Color.html(g.color))
		gang.is_player = g.is_player
		if gang.is_player:
			Sound.city(gang.type)
		gang.money = int(g.money)
		for weapon in g.get("stock", {}):   # oudere spellen hebben geen voorraad
			if Weapon.INFO.has(weapon):
				gang.store(weapon, int(g.stock[weapon]))
		gang.base_position = Vector2i(int(g.base[0]), int(g.base[1]))
		gang.is_defeated = g.get("is_defeated", false)
		gang.city_turns = int(g.get("city_turns", 0))
		gang.challenge_wait = int(g.get("challenge_wait", 0))
		gang.challenged_wait = int(g.get("challenged_wait", 0))
		gangs.append(gang)
	event_log.load_entries(data.get("events", []))   # oudere spellen hebben geen log
	game_stats.load_from(data)
	for i in range(gangs.size()):
		var target := int(data.gangs[i].get("revenge_on", -1))
		if target >= 0:
			gangs[i].revenge_on = gangs[target]   # de naam en kleur van rogues zijn al opgeslagen
		for truce in data.gangs[i].get("truces", []) if Building.FIGHT_CLUB_OPEN else []:
			gangs[i].truces[gangs[int(truce[0])]] = int(truce[1])

	# Bij het omzetten van oude spellen zorgt het vaste begingetal ervoor dat je bij
	# opnieuw laden steeds dezelfde personages en karakters krijgt
	seed(save_id)
	for n in data.nodes:
		var map_node := MapNode.new()
		map_node.position = Vector2i(int(n.pos[0]), int(n.pos[1]))
		if int(n.owner) >= 0:
			map_node.owner = gangs[int(n.owner)]
		map_node.building = n.get("building", "")
		map_node.builder = n.get("builder", "")   # in oudere spellen stonden de gebouwen er al
		map_node.look = int(n.get("look", -1))
		map_node.is_bridge = n.get("bridge", false)
		map_node.progress = int(n.get("progress", 0))
		map_node.new_land = mini(int(n.get("new_land", 0)), NEW_LAND_TURNS)   # in oudere spellen bleef gebied langer nieuw
		# Spellen van voor de upgrades hebben de volgende twee nog niet
		map_node.level = int(n.get("level", 1))
		for m in n.get("patients", []):
			map_node.patients.append(_load_member(m))
		map_node.wide = n.get("wide", false)   # in oudere spellen is een thuisbasis één blok groot
		if map_node.is_home:
			map_node.home = gangs.filter(func(g): return g.base_position == map_node.position).front()
			_load_parts(map_node, n)
		nodes[map_node.position] = map_node
	_link_tiles()
	_fit_grid_to_screen()
	_create_ui()

	if int(data.version) == 1:
		_load_troops_v1(data)
	else:
		for n in data.nodes:
			var map_node: MapNode = nodes[Vector2i(int(n.pos[0]), int(n.pos[1]))]
			for m in n.troops:
				map_node.troops.append(_load_member(m))
	if int(data.version) < 3:
		_add_missing_dons()
	if int(data.version) < 4:
		_place_buildings()   # spellen van voor de stad
	_move_blocking_fight_club()
	if int(data.version) < 5:
		_add_missing_heirs()
	_add_missing_faces()
	_mark_parks()
	city_rules.update_strongest()
	randomize()

	# De beurt gaat verder waar je was: geen extra herstel of nieuwe troepen
	_refresh_all_tiles()
	_show_turn()
	unsaved = false

func _load_parts(node: MapNode, data: Dictionary) -> void:
	var known := node.design().parts().map(func(p): return p.id)
	if data.has("parts"):
		node.parts.assign(data.parts.filter(func(id): return id in known))
		for key: String in data.get("tallies", {}):
			if not key.contains(":") or key.get_slice(":", 1) in known:
				node.tallies[key] = int(data.tallies[key])
		return
	# Vroeger had een thuisbasis levels: level 2 was de helft waard en level 3 alles
	node.parts.assign(known.slice(0, ceili(known.size() * (node.level - 1) / float(Building.MAX_LEVEL - 1))))
	node.level = 1

func _load_member(data: Dictionary) -> GangMember:
	var m := GangMember.from_save_data(data)
	m.gain_xp(0)   # in oudere spellen kostte een level meer, dus er kan er al een verdiend zijn
	return m

func _load_troops_v1(data: Dictionary) -> void:
	# In oude spellen was een troep alleen een aantal levenspunten van de 100. Elke troep
	# wordt nu een personage dat even gezond is.
	for n in data.nodes:
		var map_node: MapNode = nodes[Vector2i(int(n.pos[0]), int(n.pos[1]))]
		if map_node.owner == null:
			continue
		var health_points: Array = n.troops
		health_points.sort()
		health_points.reverse()   # de gezondste gingen altijd als eerste op pad
		var recruits := _recruit(map_node.owner, health_points.size())
		for i in range(recruits.size()):
			recruits[i].health = clampi(roundi(recruits[i].max_health * health_points[i] / 100.0), 1, recruits[i].max_health)
			recruits[i].has_moved = i >= int(n.unmoved)
		map_node.add_troops(recruits)

func _add_missing_dons() -> void:
	# Spellen van voor de rangen: elke bende die nog leeft krijgt er een Don bij,
	# op de startplek of anders op de tegel met de meeste troepen
	for gang in gangs:
		var home: MapNode = nodes[gang.base_position]
		if home.owner != gang or home.troop_count == 0:
			for node in nodes.values():
				if node.owner == gang and (home.owner != gang or node.troop_count > home.troop_count):
					home = node
		if home.owner == gang and home.troop_count > 0:
			home.add_troops([GangMember.create_don(_used_names(gang), GangDesign.of(gang.type).dons()[0])] as Array[GangMember])

## Spellen van voor de extra mugshots: iedereen krijgt een eigen gezicht dat past bij hoe hij er al uitzag
func _add_missing_faces() -> void:
	for gang in gangs:
		if not GangType.INFO.has(gang.type):
			continue
		var used := _used_faces(gang)
		for m in _members_of(gang):
			if m.face == 0 and m.character == "":
				m.set_face(gang.type, GangDesign.of(gang.type).pick_face(m.is_woman, used, GrittyLook.number_of(m, gang.type)))
				used.append(m.face)

func _add_missing_heirs() -> void:
	# In oudere spellen kon iedereen de Don opvolgen. Een bende zonder opvolger krijgt er een:
	# de hoogste in rang wordt Capo.
	for gang in gangs:
		var others := _members_of(gang).filter(func(m): return not m.is_don)
		if not others.is_empty() and not others.any(func(m): return m.is_heir):
			_highest(others).set_rank(GangMember.Rank.CAPO)

func _save_game(id: int, title: String) -> void:
	if SaveGame.write_save(id, _to_save_data(), title):
		save_id = id
		save_name = title
		unsaved = false
		_show_menu("Saved as %s." % SaveGame.title(id, title))
	else:
		_show_menu("Saving failed.", MenuTheme.ORANGE)

## Bewaart het spel als autosave aan staat. Alleen tijdens de beurt van de speler, want na het
## laden gaat het spel verder met een beurt van de speler.
func _autosave() -> void:
	if not SaveGame.autosave_on():
		return
	if SaveGame.write_autosave(save_id, _to_save_data()):
		unsaved = false
		autosave_failed = false
	elif not autosave_failed:
		autosave_failed = true
		_notify("Autosave failed.\nOpen the menu to save the game yourself.")

# ---------- Menu tijdens het spel ----------

func _on_menu_pressed() -> void:
	if _player_can_act():
		_hide_move_ui()
		_show_menu()

## Het menu tijdens het spel. news is iets wat net gebeurd is, zoals dat het spel is opgeslagen.
func _show_menu(news := "", color := MenuTheme.GREEN) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	box.add_child(top)
	var members := _members_of(current_gang)
	var leader := _highest(members)
	var gang := current_gang
	if gang.type != "":   # spellen van voor de gangtypes
		var face := Control.new()
		face.custom_minimum_size = MENU_FACE
		face.draw.connect(func(): Mugshot.draw(face, gang.type, Mugshot.key_of(leader, gang.type), Rect2(Vector2.ZERO, MENU_FACE), gang.color))
		top.add_child(face)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	top.add_child(texts)
	texts.add_child(ListScreen.make_heading("Paused", MenuTheme.GOLD, 42))
	texts.add_child(ListScreen.make_text("%s  ·  Turn %d  ·  %d troops" % [gang.gang_name, turn_number, members.size()], 20, MenuTheme.DIM))
	if news != "":
		texts.add_child(ListScreen.make_text(news, 20, color))
	for entry in [
		["Save game", "Saved this turn" if not unsaved else "Keep this moment to come back to", _show_save, "save"],
		["Gangs in this city", "Compare your rivals", _show_gangs, "troops"],
		["Settings", "Sound, names, autosave", _show_settings, "settings"],
		["Main menu", "Stop playing this game", _on_quit_pressed, "door"],
	]:
		box.add_child(ListScreen.make_link(entry[0], entry[1], entry[2], "next", entry[3]))
	_show_menu_panel("", [["Keep playing", _hide_menu, true, true]], box)

func _show_settings() -> void:
	_hide_menu()
	_open_list(SettingsScreen.new(SettingsScreen.Place.GAME, get_viewport_rect().size, func():
		skip_fights = SettingsScreen.skips_fights()
		_show_menu()))

func _show_save() -> void:
	var buttons := []
	if save_id > 0:
		buttons.append(["Save to %s" % SaveGame.title(save_id, save_name), _save_game.bind(save_id, save_name)])
	if not _other_saves().is_empty():
		buttons.append(["Save to another game" if save_id > 0 else "Save to an existing game", _show_save_to])
	buttons.append(["Save as new game", func():
		var id := SaveGame.next_id()
		_ask_name("Name your new save", id, "", "Save", func(title): _save_game(id, title))])
	if save_id > 0:
		buttons.append(["Change name", func(): _ask_name("Change name", save_id, save_name, "OK", _rename_save)])
	buttons.append(["Back", _show_menu])
	_show_menu_panel("Save", buttons)

## De eigen opgeslagen spellen, behalve het spel waar je nu in zit
func _other_saves() -> Array[Dictionary]:
	return SaveGame.list_saves().filter(func(data): return not data.is_autosave and int(data.id) != save_id)

## Lijst met opgeslagen spellen om er een te overschrijven
func _show_save_to() -> void:
	_hide_menu()
	_open_list(LoadScreen.new("Save to", _other_saves(), "Save", get_viewport_rect().size, _show_save, _ask_overwrite))

func _ask_overwrite(data: Dictionary) -> void:
	_show_menu_panel("Overwrite %s?\nThe game saved there, at turn %d, will be lost." % [SaveGame.title_of(data), int(data.turn)], [
		["Overwrite", _save_game.bind(int(data.id), str(data.get("name", "")))],
		["Back", _show_save_to],
	])

## Vraagt om een naam en geeft die aan action. Zonder naam heet het spel naar zijn nummer.
func _ask_name(message: String, id: int, old_name: String, button: String, action: Callable) -> void:
	var field := LineEdit.new()
	field.text = old_name
	field.placeholder_text = SaveGame.title(id, "")
	field.max_length = SaveGame.MAX_NAME
	field.custom_minimum_size = Vector2(0, 80)
	field.add_theme_font_size_override("font_size", 30)
	var confirm := func(): action.call(field.text.strip_edges())
	field.text_submitted.connect(func(_text): confirm.call())
	_show_menu_panel(message, [[button, confirm], ["Back", _show_save]], field)
	field.edit()
	field.caret_column = old_name.length()

func _rename_save(title: String) -> void:
	if not SaveGame.rename(save_id, title):
		_show_menu("Changing the name failed.", MenuTheme.ORANGE)
		return
	save_name = title
	_show_menu("This game is now called %s." % SaveGame.title(save_id, title))

func _show_gangs() -> void:
	_hide_menu()
	var screen := GangScreen.new("Gangs in this city", Figure.GOLD, get_viewport_rect().size, _hide_menu)
	screen.make_room(gangs.size())
	for gang in gangs:
		var stats := _stats_of(gang)
		var place := _node_of(stats.don) if stats.don else null
		screen.add_standing(gang, stats, city_rules, place, _go_to.bind(place))
	_open_list(screen, "map", true)

## Sluit de lijst en laat deze plek op de kaart zien, alsof de speler haar heeft aangetikt
func _go_to(node: MapNode) -> void:
	_hide_menu()
	var can_move := node.owner == current_gang and node.unmoved_count > 0
	selected_pos = node.position if can_move else Vector2i(-1, -1)
	viewed_pos = Vector2i(-1, -1) if can_move else node.position
	map_view.go_to(node.middle())
	_highlight_selection()
	_update_info()

func _on_log_pressed() -> void:
	if _player_can_act() and not move_ui:
		_show_event_log()

func _show_event_log() -> void:
	_hide_menu()
	_open_list(EventLogScreen.new(event_log.entries, gangs, get_viewport_rect().size, _hide_menu, _watch_replay), "" if game_over else "log")

## Haalt in de browser alvast op wat er bij de volgende gevechten nodig is: eerst voor de eigen mensen, zie Packs
func _prepare_fights() -> void:
	var packs := []
	for gang in [current_gang] + gangs.filter(func(g): return g != current_gang):
		packs.append_array(Battle.packs_for({gang: _members_of(gang)}, ""))
	for node: MapNode in nodes.values():
		packs.append_array(GangArena.packs_of(GangArena.fitting(Building.arena(node))))
	Packs.prepare(packs)

## Speelt de opname van een gevecht af. Daarna is het log er weer, op dezelfde plek.
func _watch_replay(id: String) -> void:
	var recording := BattleRecording.load_from(id)
	if recording == null:
		_show_menu_panel("This replay can no longer be played.", [["Back", _show_event_log]])
		return
	in_battle = true
	var members := {}
	for fighter in recording.fighters:
		var gang := BattleReplay.gang_from(recording.stage.gangs[0 if fighter.attacks else 1])
		members[gang] = [GangMember.from_save_data(fighter.member)]
	var arena := GangArena.packs_of(recording.stage.place)
	await Packs.need(Battle.packs_for(members, "") + arena)
	if not arena.all(Packs.is_ready):
		in_battle = false
		_show_menu_panel("This replay could not be loaded. Check your internet connection.", [["Back", _show_event_log]])
		return
	visible = false
	var again := true
	while again:
		var replay := BattleReplay.new()
		get_parent().add_child(replay)
		replay.title_space = money_badge.space()
		replay.start_replay(recording)
		again = await replay.closed
	visible = true
	in_battle = false

func _on_gang_bar_pressed() -> void:
	if _player_can_act() and not move_ui:
		_show_gangs()

## De cijfers van een bende voor de lijst op de kaart en het scherm met gangs
func _stats_of(gang: Gang) -> Dictionary:
	var members := _members_of(gang)
	var dons := members.filter(func(m): return m.is_don)
	var owned := nodes.values().filter(func(n): return n.owner == gang)
	return {
		"name": gang.gang_name,
		"type": gang.type,
		"face": Mugshot.key_of(_highest(members), gang.type) if gang.type != "" and not members.is_empty() else "",
		"color": gang.color,
		"alive": not members.is_empty(),
		"troops": members.size(),
		"wounded": members.filter(func(m): return m.is_wounded).size(),
		"rogue": gang.is_rogue,
		"income": _income_of(gang),
		"city_turns": gang.city_turns,
		"is_strongest": gang == city_rules.strongest,
		"blocks": _count_blocks(owned),
		"buildings": owned.filter(func(n): return n.building != "" and not n.is_plot).size(),
		"don": null if dons.is_empty() else dons[0],
		"heirs": members.filter(func(m): return m.is_heir),
	}

func _on_quit_pressed() -> void:
	if not unsaved:
		_go_to_main_menu()
		return
	_show_menu_panel("You have unsaved progress. Quit anyway?", [
		["Quit without saving", _go_to_main_menu],
		["Back", _show_menu],
	])

func _go_to_main_menu() -> void:
	if unsaved and not game_over:
		game_stats.write()
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _hide_menu() -> void:
	if menu_ui:
		menu_ui.queue_free()
		menu_ui = null
		_leave_menu = Callable()
		nav.show_tab("map")
		money_badge.set_beside_button(not game_over)

## Opent een lijst. Met een tab blijft de balk van het spel in beeld, met die tab gekozen. Is het een
## scherm dat daaronder valt (inner), dan staat daar ook de titel met een pijl terug. Zonder tab vult de
## lijst het hele scherm.
func _open_list(screen: ListScreen, tab := "", inner := false) -> void:
	if tab != "":
		screen.sit_under_bar()
		nav.show_tab(tab, screen.heading.text if inner else "")
	else:
		money_badge.set_beside_button(false)
		screen.keep_right_free(money_badge.space())
	menu_ui = screen
	add_child(menu_ui)

## content komt tussen de tekst en de knoppen, als er meer nodig is dan dat
func _show_menu_panel(message: String, buttons: Array, content: Control = null) -> void:
	_hide_menu()
	# Donkere laag over het hele scherm, die ook het tikken op de kaart tegenhoudt
	menu_ui = ColorRect.new()
	menu_ui.color = Color(0, 0, 0, 0.7)
	menu_ui.size = get_viewport_rect().size
	menu_ui.theme = MenuTheme.create()
	add_child(menu_ui)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_ui.add_child(center)

	var panel := PanelContainer.new()
	var style := MenuTheme.box(MenuTheme.CARD, current_gang.color, 2)
	style.border_width_top = 6
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(520, 0)
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	# De eerste regel is de titel. Is die lang, dan is het gewone tekst.
	var lines := message.split("\n", true, 1)
	if lines[0] != "" and lines[0].length() <= 26:
		var title := ListScreen.make_heading(lines[0], MenuTheme.GOLD, 36)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(title)
		message = lines[1].strip_edges() if lines.size() > 1 else ""
	if message != "":
		var label := ListScreen.make_text(message, 25)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(label)
	if content:
		vbox.add_child(content)

	for entry in buttons:
		var button := ListScreen.make_button(entry[0], entry[1], entry.size() < 3 or entry[2], entry.size() > 3 and entry[3])
		button.custom_minimum_size.y = 80
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # een eigen naam kan lang zijn
		vbox.add_child(button)
	_leave_menu = buttons[-1][1]   # de laatste knop is altijd die om terug of verder te gaan

## who is wie er meteen helemaal te zien is
func _on_roster_pressed(tab := Roster.Tab.ALL, who: GangMember = null) -> void:
	if not _player_can_act() or move_ui:
		return
	# Met een geselecteerde tegel zie je wie daar staat, anders je hele bende
	var members := _members_of(current_gang)
	var title := "Your gang"
	if selected_pos != Vector2i(-1, -1):
		members = nodes[selected_pos].troops.duplicate()
		members.append_array(nodes[selected_pos].patients)
		title = "On this tile"
	members.sort_custom(func(a, b):
		if a.rank != b.rank:
			return a.rank > b.rank
		return a.level > b.level if a.level != b.level else a.name < b.name)
	_hide_menu()
	var warning := "" if _members_of(current_gang).any(func(m): return m.is_heir) \
		else "You have no Capo. If your Don falls now, you lose."
	_open_list(Roster.create(title, members, current_gang, get_viewport_rect().size, _hide_menu,
		_promotion_status.bind(current_gang), _on_promote, _member_options, _roster_hints(), warning, tab, _in_bed(current_gang), who), "troops")

## Iedereen uit deze bende die in een ziekenhuisbed herstelt
func _in_bed(gang: Gang) -> Array[GangMember]:
	var found: Array[GangMember] = []
	for node: MapNode in nodes.values():
		if node.owner == gang and node.building == Building.HOSPITAL:
			found.append_array(node.in_bed())
	return found

## Wat je kunt doen voor de troepen in een tab van het scherm met troepen
func _roster_hints() -> Dictionary:
	var hints := {Roster.Tab.UNARMED: "You have $%d. Weapons start at $%d. Arm many at once in your inventory." % [
		current_gang.money, _weapon_price(current_gang, Weapon.price(Weapon.for_sale()[0]))]}
	if _owns_building(current_gang, Building.HOSPITAL):
		var beds := 0
		for node: MapNode in nodes.values():
			if node.owner == current_gang and node.building == Building.HOSPITAL:
				beds += node.free_beds
		hints[Roster.Tab.WOUNDED] = "Free hospital beds: %d" % beds
	else:
		hints[Roster.Tab.WOUNDED] = "Capture a hospital to heal them faster."
	return hints

## Bouwt het scherm met troepen opnieuw op, met dezelfde tab open
func _reopen_roster(tab: Roster.Tab, who: GangMember, places: Array) -> void:
	_reopen(_on_roster_pressed.bind(tab, who), places)

func _on_promote(member: GangMember) -> void:
	member.set_rank(member.rank + 1)
	game_stats.did(current_gang, "promotions")
	Sound.play("promote")
	unsaved = true
	_refresh_all_tiles()
	_update_roster_button()
	_reopen_roster(menu_ui.tab, member, menu_ui.scrolled())

## Bouwt een lijst opnieuw op na een verandering, op dezelfde plek in de lijst
func _reopen(open: Callable, places: Array) -> void:
	_hide_menu()
	open.call()
	menu_ui.scroll_to(places)

## Wat je in de lijst met troepen met iemand kunt doen, zie Roster
func _member_options(member: GangMember) -> Dictionary:
	var node := _node_of(member)
	if member in node.patients:
		return {"note": "In the hospital, back when fully healed", "buttons": [], "weapons": [], "place": node, "go": _go_to.bind(node)}
	var note := ""
	if node.building == Building.HOSPITAL and member in node.in_bed():
		note = "Stands at the hospital and uses a bed, but can still move and fight"
	var buttons := []
	if member.is_wounded and node.building != Building.HOSPITAL and _owns_building(current_gang, Building.HOSPITAL):
		if member.has_moved:
			buttons.append(["Already moved", _hide_menu, false])
		elif _hospital_for(current_gang, node.position) == null:
			buttons.append(["Hospital full", _hide_menu, false])
		else:
			buttons.append(["To hospital", _on_hospital_pressed.bind(member), true])
			var lost := _lost_without(current_gang, node, 1)
			if not lost.is_empty():
				note = "Going to the hospital costs you %s" % _blocks_text(lost)
	var done := func(): _reopen_roster(menu_ui.tab, member, menu_ui.scrolled())
	return {"note": note, "buttons": buttons, "place": node, "go": _go_to.bind(node),
		"weapons": armory.choices(member, done), "store": armory.put_away.bind(member, done)}

func _on_hospital_pressed(member: GangMember) -> void:
	var places: Array = menu_ui.scrolled()
	var tab: Roster.Tab = menu_ui.tab
	_send_to_hospital(current_gang, member)
	if selected_pos != Vector2i(-1, -1) and nodes[selected_pos].unmoved_count == 0:
		selected_pos = Vector2i(-1, -1)
		_highlight_selection()
	_after_purchase()
	_reopen_roster(tab, member, places)
	# Uit de lijst van een tegel verdwijnt de patiënt, dus vertel waar die nu is
	var hospital := _node_of(member)
	if hospital and member in hospital.patients:
		var turns := hospital.turns_to_heal(member)
		menu_ui.show_message("%s is now in the hospital, for about %s." % [
			member.name, "1 turn" if turns == 1 else "%d turns" % turns])

func _after_purchase() -> void:
	unsaved = true
	_refresh_all_tiles()
	_update_info()

func _on_money_pressed() -> void:
	if not _player_can_act() or move_ui:
		return
	var gang := current_gang
	var tapped := _tapped()
	if _is_own_plot(tapped):
		_open_build_screen(nodes[tapped])
		return
	_open_shop = _on_money_pressed
	var screen := MoneyScreen.new("Money", Figure.GOLD, get_viewport_rect().size, _hide_menu)
	screen.income = _income_of(gang)

	screen.split([MoneyScreen.SIDE, 1])
	var post := _recruit_post(gang, tapped)
	var place := ""
	if post:
		place = "your home base" if post.position == gang.base_position else "a home base you captured" if post.is_home else "the block you chose"
	screen.add_recruiting(place, gang.money, {1: _recruit_cost(gang, post, 1), 5: _recruit_cost(gang, post, 5)},
		post.best_talker() if post else null, _on_recruit_pressed)
	var prices := {}
	for type in Weapon.for_sale():
		prices[type] = _weapon_price(gang, Weapon.price(type))
	screen.add_weapons(prices, _members_of(gang).filter(func(m): return m.weapon == "").size(), func():
		_hide_menu()
		armory.open())

	var owned: Array = nodes.values().filter(func(node): return node.owner == gang and node.building != "")
	var income := {}   # gebouw -> wat het oplevert, min wat er nog afbetaald wordt
	for node in owned:
		income[node] = _income_at(node, gang) - home_rules.debts_of(node, gang)
	var earners := owned.filter(func(node): return income[node] != 0)
	earners.sort_custom(func(a, b): return income[a] > income[b])
	screen.add_income(earners.map(func(node): return [node.heading(), income[node]]))

	# Wat je op de kaart hebt gekozen staat bovenaan, daarna de thuisbases
	screen.use_column(MoneyScreen.Column.BUILDINGS)
	var homes := owned.filter(func(node): return node.is_home)
	var others := owned.filter(func(node): return not node.is_home)
	for group in [homes, others]:
		if _is_own_building(tapped) and nodes[tapped] in group:
			group.erase(nodes[tapped])
			group.push_front(nodes[tapped])
	var show_others := func():
		screen.add_section("Your buildings")
		if others.is_empty():
			screen.add_note("Take an empty plot to put up a building there, or capture a building from another gang.")
		else:
			screen.start_grid(4)
		for node in others:
			_add_building_to(screen, node)
	var others_first: bool = _is_own_building(tapped) and not nodes[tapped].is_home
	if others_first:
		show_others.call()
	for node in homes:
		_add_building_to(screen, node)
	if not others_first:
		show_others.call()
	_open_list(screen, "money")

func _is_own_building(pos: Vector2i) -> bool:
	return nodes.has(pos) and nodes[pos].owner == current_gang and nodes[pos].building != ""

func _add_building_to(screen: MoneyScreen, node: MapNode) -> void:
	if node.is_home:
		screen.add_home(node, _building_note(node), current_gang, home_rules, _on_part_pressed, _on_tear_down_pressed)
	elif node.is_plot:
		screen.add_plot(node, Building.description(node.building, 1), current_gang, func(plot: MapNode):
			_hide_menu()
			_open_build_screen(plot))
	else:
		screen.add_building(node, _building_note(node), current_gang, _on_upgrade_pressed)

## Het scherm met alles over één gebouw. Wat van de speler is, kan hij hier ook verbeteren. Wat van een
## ander of van niemand is, kan hij alleen bekijken.
func _open_building(node: MapNode) -> void:
	_open_shop = _open_building.bind(node)
	var screen := BuildingScreen.new(Building.title(node.building), Figure.GOLD, get_viewport_rect().size, _hide_menu)
	screen.income = _income_of(current_gang)
	var own := node.owner == current_gang
	if node.is_home or (node.is_plot and not own):
		screen.use_sides()
	screen.add_owner(_owner_text(node), node.owner)
	if own:
		if node.is_home:
			screen.add_picture(node, "", current_gang, home_rules)
			screen.use_column(BuildingScreen.Side.PARTS)
		_add_building_to(screen, node)
	else:
		# Van een gebouw zonder eigenaar zie je wat het jou zou opleveren
		var gang := node.owner if node.owner else current_gang
		if node.is_home:
			screen.view_home(node, _building_note(node), gang, home_rules)
		elif node.is_plot:
			screen.view_plot(node, _building_note(node), gang)
			for type in Building.buildable():
				screen.view_option(type, _build_cost(current_gang, type), _why_not_build(current_gang, node, type), current_gang)
		else:
			screen.view_building(node, _building_note(node), gang)
	_open_list(screen, "map", true)

## De plek die de speler heeft aangetikt, of (-1, -1)
func _tapped() -> Vector2i:
	return viewed_pos if viewed_pos != Vector2i(-1, -1) else selected_pos

func _is_own_plot(pos: Vector2i) -> bool:
	return nodes.has(pos) and nodes[pos].is_plot and nodes[pos].owner == current_gang

## Het scherm waar de speler kiest wat er op zijn plot komt
func _open_build_screen(node: MapNode) -> void:
	var screen := BuildScreen.new("What will you build here?", Figure.GOLD, get_viewport_rect().size, _hide_menu)
	for type in Building.buildable():
		screen.add_option(type, current_gang, _build_cost(current_gang, type), _why_not_build(current_gang, node, type),
			_owned_of(current_gang, type), func(look: int):
				_hide_menu()
				_build(current_gang, node, type, look)
				_after_purchase())
	_open_list(screen, "money", true)

func _on_recruit_pressed(amount: int) -> void:
	var places: Array = menu_ui.scrolled()
	_buy_recruits(current_gang, _recruit_post(current_gang, _tapped()), amount)
	_after_purchase()
	_reopen(_on_money_pressed, places)

func _on_part_pressed(node: MapNode, part: Dictionary) -> void:
	var places: Array = menu_ui.scrolled()
	_buy_part(current_gang, node, part)
	_after_purchase()
	_reopen(_open_shop, places)

func _on_tear_down_pressed(node: MapNode, part: Dictionary) -> void:
	var places: Array = menu_ui.scrolled()
	home_rules.tear_down(node, part, current_gang)
	_after_purchase()
	_reopen(_open_shop, places)

func _on_upgrade_pressed(node: MapNode) -> void:
	var places: Array = menu_ui.scrolled()
	_buy_upgrade(current_gang, node)
	_after_purchase()
	_reopen(_open_shop, places)

## Laat op de balk zien of je iemand kunt bevorderen
func _update_roster_button() -> void:
	nav.set_hint("troops", _members_of(gangs[0]).any(func(m): return _promotion_status(m, gangs[0]) == "ready"))

## Laat op de balk zien of er iets klaarligt waar iemand beter van wordt
func _update_inventory_button() -> void:
	nav.set_hint("inventory", armory.is_useful(gangs[0]))

# ---------- Invoer van de speler ----------

func _on_tile_tapped(pos: Vector2i, spot: Vector2) -> void:
	if not _player_can_act():
		return
	if move_ui:
		# Nogmaals op de bestemming tikken = meteen gaan, met iedereen die aan staat
		if not move_ui is TacticScreen and pos == _pending_move.to and not confirm_button.disabled:
			_on_confirm_move()
		return
	Sound.play("tap")
	var node: MapNode = nodes[pos]
	var was_viewed := pos == viewed_pos
	viewed_pos = Vector2i(-1, -1)
	if node.building == Building.FIGHT_CLUB:
		selected_pos = Vector2i(-1, -1)
		_highlight_selection()
		_update_info()
		fight_club.open()
		return
	if _is_own_plot(pos) and city_map.is_on_sign(pos, spot) and not _moves_here(pos):
		if pos != selected_pos:
			viewed_pos = pos
		_highlight_selection()
		_update_info()
		_open_build_screen(node)
		return

	if pos == selected_pos:
		# Nogmaals op de geselecteerde tegel tikken = selectie opheffen
		selected_pos = Vector2i(-1, -1)
	elif selected_pos != Vector2i(-1, -1) and pos in _reachable(current_gang, selected_pos):
		_ask_and_move(selected_pos, pos, spot)
		return
	elif node.owner == current_gang and node.unmoved_count > 0:
		# Eigen tegel selecteren
		selected_pos = pos
	elif not was_viewed:
		# Elke andere plek kun je bekijken, en met nog een tik is het weer weg
		viewed_pos = pos
	_highlight_selection()
	_update_info()

## Of een tik op het hamertje van deze plot bedoeld is om de gekozen groep ernaartoe te sturen. Dat kan
## alleen in kaartstijlen waar het hamertje midden op het blok staat.
func _moves_here(pos: Vector2i) -> bool:
	return selected_pos not in [Vector2i(-1, -1), pos] and city_map.sign_offset(nodes[pos].troop_count > 0) == Vector2.ZERO \
		and pos in _reachable(current_gang, selected_pos)

func _on_card_opened() -> void:
	if not _player_can_act() or move_ui or not nodes.has(_tapped()):
		return
	Sound.play("tap")
	if _is_own_plot(_tapped()):
		_open_build_screen(nodes[_tapped()])
	else:
		_open_building(nodes[_tapped()])

## Tikken naast de stad heft de selectie op en maakt het paneel leeg
func _on_water_tapped() -> void:
	if not _player_can_act() or move_ui:
		return
	selected_pos = Vector2i(-1, -1)
	viewed_pos = Vector2i(-1, -1)
	_highlight_selection()
	_update_info()

func _player_can_act() -> bool:
	return menu_ui == null and not in_battle and not is_moving and not game_over and not ending_turn and current_gang != null and current_gang.is_player

func _ask_and_move(from: Vector2i, to: Vector2i, spot: Vector2) -> void:
	var available = nodes[from].unmoved_count   # alleen troepen die nog niet bewogen hebben
	if available <= 0:
		return
	if _has_truce(current_gang, nodes[to].owner):
		var turns: int = current_gang.truces[nodes[to].owner]
		_notify("You lost a truce in the fight club.\nYou cannot attack %s for %d more turn%s." % [
			nodes[to].owner.name_with_the, turns, "" if turns == 1 else "s"])
		return
	_pending_move = {"from": from, "to": to, "spot": spot}
	var target: MapNode = nodes[to]
	var is_attack := target.owner != null and target.owner != current_gang
	if is_attack and mini(available, home_rules.defenders_of(target).size()) >= Tactic.ASK_FROM:
		_show_attack_ui(nodes[from], target)
	else:
		_show_move_ui(nodes[from].movable_troops(), is_attack)

## Een groter gevecht: de speler kiest op een eigen scherm wie er gaat en met welke tactiek
func _show_attack_ui(from: MapNode, target: MapNode) -> void:
	var screen := TacticScreen.new(current_gang, from.movable_troops(), target.owner, home_rules.defenders_of(target), true, target.place_name())
	screen.seats = _seats(current_gang, from.position, target.position)
	screen.enemy_helpers = home_rules.helpers_of(target).size()
	screen.chosen = _first_choice(screen.own, screen.seats)
	screen.tactic = attack_tactic
	screen.warning = func(members: Array[GangMember]) -> String: return _loss_text(from, members.size())
	screen.strength = func(members: Array[GangMember]) -> float: return sqrt(_fighting_power(members) / maxf(1, _defense_at(target)))
	screen.cancelled.connect(_hide_move_ui)
	screen.confirmed.connect(func(members: Array[GangMember], tactic: int):
		attack_tactic = tactic
		chosen = members
		_on_confirm_move())
	move_ui = screen
	add_child(screen)
	screen.open(map_view.position + map_view.point_of(_pending_move.spot))

## De speler wordt aangevallen en kiest hoe zijn mensen zich verdedigen
func _ask_defense(attacker: Gang, target: MapNode, attackers: Array[GangMember]) -> void:
	var defenders := home_rules.defenders_of(target)
	if mini(defenders.size(), attackers.size()) < Tactic.ASK_FROM:
		return
	var screen := TacticScreen.new(target.owner, defenders, attacker, attackers, false, target.place_name())
	screen.chosen = defenders
	screen.tactic = defend_tactic
	screen.strength = func(_members: Array[GangMember]) -> float: return sqrt(_defense_at(target) / maxf(1, _fighting_power(attackers)))
	add_child(screen)
	Sound.play("turn")
	screen.open()
	defend_tactic = (await screen.confirmed)[1]
	screen.queue_free()

## Wat een bende in dit gevecht doet. De computer kiest elke keer opnieuw.
func _tactic_of(gang: Gang, members: Array[GangMember], enemies: int, last_choice: int) -> int:
	if not gang.is_player:
		return Tactic.pick(members, enemies)
	return last_choice if Tactic.fits(last_choice, members.size()) else Tactic.STORM

## Wie er meegaat als de speler niets verandert. De Don blijft thuis, tenzij hij de enige is.
func _first_choice(movable: Array[GangMember], seats: int) -> Array[GangMember]:
	var first := movable.filter(func(m): return not m.is_don)
	return (movable if first.is_empty() else first).slice(0, seats)

## Verplaatsen kan geen kwaad, maar wie bij een aanval sneuvelt houdt een afgesneden stuk niet vast
func _loss_text(from: MapNode, amount: int) -> String:
	var lost := _lost_without(current_gang, from, amount)
	return "" if lost.is_empty() else "You are cut off here. If you lose this battle, you also lose %s." % _blocks_text(lost)

func _show_move_ui(movable: Array[GangMember], is_attack: bool) -> void:
	if move_ui:
		move_ui.queue_free()
	# Komt op de plek van het paneel rechts, zodat je de kaart blijft zien. Klik je daar nog een keer op
	# de bestemming, dan gaan ze meteen.
	move_ui = PanelContainer.new()
	move_ui.position = side.position
	move_ui.size = side.size
	move_ui.theme = MenuTheme.create()
	var style := MenuTheme.box(MenuTheme.CARD, current_gang.color, 2)
	style.border_width_top = 6
	move_ui.add_theme_stylebox_override("panel", style)
	add_child(move_ui)

	var margin = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	move_ui.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var title := ListScreen.make_heading("Who will attack?" if is_attack else "Who is moving?", MenuTheme.GOLD, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var building_text := _building_text(nodes[_pending_move.to])
	if building_text != "":
		var building_label := Label.new()
		building_label.text = "%s: %s" % [nodes[_pending_move.to].title(), building_text]
		building_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		building_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		building_label.add_theme_font_size_override("font_size", 20)
		building_label.add_theme_color_override("font_color", MenuTheme.DIM)
		vbox.add_child(building_label)

	# Zie _update_chosen
	loss_label = Label.new()
	loss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loss_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loss_label.add_theme_font_size_override("font_size", 22)
	loss_label.add_theme_color_override("font_color", CityMap.HURT)
	vbox.add_child(loss_label)

	amount_label = Label.new()
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount_label.add_theme_font_size_override("font_size", 36)
	vbox.add_child(amount_label)

	amount_slider = HSlider.new()
	amount_slider.min_value = 0
	amount_slider.max_value = movable.size()
	amount_slider.step = 1
	amount_slider.value = movable.size()
	amount_slider.custom_minimum_size = Vector2(0, 60)
	amount_slider.value_changed.connect(_on_slider_changed)
	vbox.add_child(amount_slider)

	# Tikken op een personage zet het aan of uit
	var move_scroll := ScrollContainer.new()
	move_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	move_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(move_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 8)
	move_scroll.add_child(list)
	move_rows.clear()
	for member in movable:
		var row := Roster.make_row(member, current_gang, true)
		row.add_child(ListScreen.make_cover(_toggle_chosen.bind(member)))
		list.add_child(row)
		move_rows[member] = row

	var buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	vbox.add_child(buttons)

	buttons.add_child(ListScreen.make_button("Cancel", _hide_move_ui))
	confirm_button = ListScreen.make_button("Attack!" if is_attack else "Move", _on_confirm_move, true, true)
	buttons.add_child(confirm_button)
	for button: Button in buttons.get_children():
		button.custom_minimum_size.y = 80
		button.add_theme_font_size_override("font_size", 28)

	# Wil je de Don mee, dan tik je hem aan
	chosen = _first_choice(movable, _seats(current_gang, _pending_move.from, _pending_move.to))
	amount_slider.set_value_no_signal(chosen.size())
	_update_chosen()

func _on_slider_changed(value: float) -> void:
	# Snel kiezen: de gezondste personages gaan mee
	chosen = nodes[_pending_move.from].movable_troops().slice(0, int(value))
	_update_chosen()

func _toggle_chosen(member: GangMember) -> void:
	if member in chosen:
		chosen.erase(member)
	else:
		chosen.append(member)
	amount_slider.set_value_no_signal(chosen.size())
	_update_chosen()

func _update_chosen() -> void:
	var seats := _seats(current_gang, _pending_move.from, _pending_move.to)
	amount_label.text = "%d of %d" % [chosen.size(), move_rows.size()]
	if seats < move_rows.size():
		amount_label.text += "\nThe plane has %d seats" % seats
	confirm_button.disabled = chosen.is_empty() or chosen.size() > seats
	var target: MapNode = nodes[_pending_move.to]
	var is_battle := target.owner != null and target.owner != current_gang and _is_defended(target)
	loss_label.text = _loss_text(nodes[_pending_move.from], chosen.size()) if is_battle else ""
	loss_label.visible = loss_label.text != ""
	for member in move_rows:
		ListScreen.mark_row(move_rows[member], member in chosen, current_gang.color)

func _on_confirm_move() -> void:
	if _pending_move.is_empty() or chosen.is_empty():
		return
	var moving := chosen
	var from: Vector2i = _pending_move.from
	var to: Vector2i = _pending_move.to
	_hide_move_ui()
	await _move_troops(from, to, moving)
	_check_game_over()

func _hide_move_ui(reset_selection: bool = true) -> void:
	if move_ui:
		move_ui.queue_free()
		move_ui = null
	_pending_move.clear()
	if reset_selection:
		selected_pos = Vector2i(-1, -1)
		viewed_pos = Vector2i(-1, -1)
		_clear_highlight()
		_update_info()

func _on_end_turn_pressed() -> void:
	if _player_can_act():
		_end_turn()

## Spatie beëindigt de beurt, 1 tot en met 5 openen de schermen en Escape gaat terug of opent het menu.
## Een lijst regelt Escape zelf.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo or not visible:
		return
	var number: int = event.keycode - (KEY_KP_1 if event.keycode >= KEY_KP_0 else KEY_1)
	if event.keycode == KEY_SPACE:
		if _player_can_act() and not move_ui:
			_end_turn()
	elif event.keycode == KEY_ESCAPE:
		if move_ui:
			_hide_move_ui()
		elif menu_ui == null:
			_on_menu_pressed()
		elif not menu_ui is ListScreen and _leave_menu.is_valid():
			_leave_menu.call()
	elif number >= 0 and number < NavBar.TABS.size() and nav.is_active() and not move_ui:
		if menu_ui == null or (menu_ui is ListScreen and not menu_ui.bar.visible):   # niet over een scherm dat alles vult
			_on_nav_chosen(NavBar.TABS.keys()[number])

# ---------- Spelregels ----------

## Of troepen op deze plek kunnen staan. Water heeft geen tegel, en neutraal terrein is van niemand.
func _can_enter(pos: Vector2i) -> bool:
	return nodes.has(pos) and not Building.is_neutral(nodes[pos].building)

## Of deze bende de andere niet mag aanvallen, na een verloren gevecht in de fight club
func _has_truce(gang: Gang, other: Gang) -> bool:
	return other != null and gang.truces.has(other)

## Aantal stappen vanaf elke tegel naar de dichtstbijzijnde van deze plekken, zie CityPlan.distances
func _steps_from(places: Array, extra := {}) -> Dictionary:
	var land := {}
	for pos in nodes:
		if _can_enter(pos):
			land[pos] = true
	return CityPlan.distances(land, places, extra, _links)

## Waar troepen vanaf deze tegel in één beurt kunnen komen: elke buurtegel, en in gebied dat al
## langer van de bende is ook twee tegels ver. De tegel ertussen moet dan ook van de bende zijn. Met een
## vliegtuig kunnen ze naar elke eigen tegel.
func _reachable(gang: Gang, from: Vector2i) -> Array[Vector2i]:
	var places := _on_foot(gang, from)
	if home_rules.has_plane(nodes[from]):
		for pos in nodes:
			if pos != from and nodes[pos].owner == gang and pos not in places:
				places.append(pos)
	return places

## Hetzelfde zonder vliegtuig. Uit sommige thuisbasissen kom je op motoren verder dan twee tegels.
func _on_foot(gang: Gang, from: Vector2i) -> Array[Vector2i]:
	var places: Array[Vector2i] = []
	places.assign(_links[from].filter(_can_enter))
	if not _is_settled(gang, from):
		return places
	var last := places.filter(func(pos): return _is_settled(gang, pos))
	for i in range(home_rules.ride_of(nodes[from]) - 1):
		var next: Array[Vector2i] = []
		for between: Vector2i in last:
			for pos: Vector2i in _links[between]:
				if pos != from and pos not in places and _is_settled(gang, pos):
					places.append(pos)
					next.append(pos)
		last = next
	return places

## Hoeveel mensen er tegelijk van de ene naar de andere plek kunnen. Alleen in het vliegtuig is de ruimte beperkt.
func _seats(gang: Gang, from: Vector2i, to: Vector2i) -> int:
	return nodes[from].troop_count if to in _on_foot(gang, from) else HomeBase.FLIGHT_SEATS

## Of er gevochten moet worden om deze plek
func _is_defended(node: MapNode) -> bool:
	return not node.defenders().is_empty() or not home_rules.helpers_of(node).is_empty()

## Of deze plek van de bende is en niet pas veroverd
func _is_settled(gang: Gang, pos: Vector2i) -> bool:
	return nodes.has(pos) and nodes[pos].owner == gang and nodes[pos].new_land == 0

## Of deze eigen plek twee tegels verderop ligt, maar alleen door pas veroverd gebied onbereikbaar is
func _blocked_by_new_land(gang: Gang, from: Vector2i, to: Vector2i) -> bool:
	if from == to or nodes[to].owner != gang or to in _reachable(gang, from):
		return false
	return _links[from].any(func(between): return nodes[between].owner == gang and to in _links[between])

# ---------- Afgesneden gebied ----------

## De losse stukken gebied van een bende, elk als positie -> aantal troepen. Het hoofdgebied staat
## vooraan: dat met de eigen thuisbasis, anders met een veroverde, anders met de meeste leden.
## Met changes kijk je vooruit: positie -> aantal troepen dat er dan staat, of -1 als de tegel dan
## niet van deze bende is.
func _areas_of(gang: Gang, changes := {}) -> Array[Dictionary]:
	var own := {}
	for pos in nodes:
		var troops: int = changes.get(pos, nodes[pos].troop_count if nodes[pos].owner == gang else -1)
		if troops >= 0:
			own[pos] = troops
	var areas: Array[Dictionary] = []
	var main := 0
	var main_worth := []
	var seen := {}
	for start in own:
		if seen.has(start):
			continue
		var area := {}
		var villas := 0
		var members := 0
		for pos in CityPlan.distances(own, [start], {}, _links):
			seen[pos] = true
			area[pos] = own[pos]
			villas += int(nodes[pos].building == Building.VILLA)
			members += own[pos] + (nodes[pos].patients.size() if nodes[pos].owner == gang else 0)
		var worth := [int(area.has(gang.base_position)), mini(villas, 1), members, area.size()]
		if main_worth.is_empty() or worth > main_worth:
			main = areas.size()
			main_worth = worth
		areas.append(area)
	if main > 0:
		areas.push_front(areas.pop_at(main))
	return areas

## De tegels die los liggen van het hoofdgebied zonder dat er in dat stuk nog troepen staan.
## Patiënten tellen niet als troepen. Voor changes zie _areas_of.
func _cut_off(gang: Gang, changes := {}) -> Array[MapNode]:
	var lost: Array[MapNode] = []
	for area in _areas_of(gang, changes).slice(1):
		if area.values().max() == 0:
			for pos in area:
				lost.append(nodes[pos])
	return lost

## Wat een bende kwijtraakt als er zoveel troepen van deze tegel verdwijnen
func _lost_without(gang: Gang, node: MapNode, amount: int) -> Array[MapNode]:
	return _cut_off(gang, {node.position: node.troop_count - amount})

## Past de regels voor ingesloten, omringd en afgesneden gebied toe. Aanroepen na alles waardoor een tegel
## van eigenaar verandert of troepen ergens weggaan.
func _settle_territory() -> void:
	rogues.drop_empty()
	_claim_territory()   # eerst, want dit kan een los stuk weer met de rest verbinden
	_drop_cut_off()
	_claim_territory()   # wat een ander net kwijtraakte, kan ingesloten of omringd zijn
	city_rules.check_holders()

## Gebied dat is afgesneden en waar niemand meer staat, is van niemand meer
func _drop_cut_off() -> void:
	for gang in gangs:
		var lost := _cut_off(gang)
		if lost.is_empty():
			continue
		print(gang.gang_name, " loses ", lost.size(), " tiles that were cut off")
		var text := _blocks_text(lost)
		event_log.area_cut_off(gang, text)
		# Ziekenhuizen als laatste, zodat patiënten niet naar een tegel vluchten die ook wegvalt
		lost.sort_custom(func(a, b): return a.patients.size() < b.patients.size())
		for node in lost:
			if node.troops.is_empty():
				_change_owner(node, null)
		if gang.is_player:
			_notify("Part of your territory was cut off from the rest, with none of your troops in it.\nYou lost %s." % text)
		else:
			_show_news({lost[0].position: "%s\ncut off!" % gang.gang_name}, "")

# ---------- Ingesloten en omringd gebied ----------

## De ene regel kan de andere weer mogelijk maken, dus doorgaan tot er niets meer verandert
func _claim_territory() -> void:
	while _claim_enclosed() or _claim_surrounded():
		pass

## Het stuk zonder eigenaar rond deze plek, als dat maar aan één bende grenst. Water, de rand van
## de kaart en neutraal terrein sluiten ook af. Leeg als het stuk nog open ligt voor een ander.
## Met taken kijk je vooruit: alsof current_gang die tegel al heeft.
func _enclosed_area(start: Vector2i, taken := Vector2i(-1, -1)) -> Array[MapNode]:
	var area: Array[MapNode] = [nodes[start]]
	var seen := {start: true}
	var around: Gang = null
	var next := 0
	while next < area.size():
		var pos := area[next].position
		next += 1
		for side: Vector2i in _links[pos]:
			if seen.has(side) or not _can_enter(side):
				continue
			var owner: Gang = current_gang if side == taken else nodes[side].owner
			if owner == null:
				seen[side] = true
				area.append(nodes[side])
			elif around == null:
				around = owner
			elif owner != around:
				return []
	return area if around != null else []

## Een stuk zonder eigenaar dat helemaal door één bende is ingesloten, wordt van die bende.
## Geeft terug of er iets is ingenomen.
func _claim_enclosed() -> bool:
	var claimed := false
	var seen := {}
	for start in nodes:
		if seen.has(start) or nodes[start].owner != null or not _can_enter(start):
			continue
		seen[start] = true
		var area := _enclosed_area(start)
		if area.is_empty() or _neighbor_gang(area).is_rogue:
			continue
		for node in area:
			seen[node.position] = true
		_claim_area(_neighbor_gang(area), area, "enclosed")
		claimed = true
	return claimed

## Vakjes van niemand waarvan de meeste van de 8 buren van één bende zijn, worden van die bende.
## Geeft terug of er iets is ingenomen.
func _claim_surrounded() -> bool:
	var claimed := false
	# Wie aan de beurt is, gaat voor als twee bendes hetzelfde stuk kunnen krijgen
	for i in range(gangs.size()):
		var gang := gangs[(current_gang_index + i) % gangs.size()]
		if gang.is_rogue:
			continue
		var area := _surrounded_area(gang, nodes.keys())
		if not area.is_empty():
			_claim_area(gang, area, "surrounded")
			claimed = true
	return claimed

## Alle vakjes die deze bende krijgt doordat ze omringd zijn, te beginnen bij deze plekken. Elk
## nieuw vakje telt weer mee voor zijn buren. Met taken kijk je vooruit: alsof de bende die tegel al heeft.
func _surrounded_area(gang: Gang, places: Array, taken := Vector2i(-1, -1)) -> Array[MapNode]:
	var area: Array[MapNode] = []
	var gained := {taken: true}
	var todo := places.duplicate()
	while not todo.is_empty():
		var pos: Vector2i = todo.pop_back()
		if gained.has(pos) or not _can_enter(pos) or nodes[pos].owner != null:
			continue
		var around := _around(pos)
		if around.filter(func(p): return gained.has(p) or nodes[p].owner == gang).size() >= _ring(pos).size() * SURROUND_MIN:
			gained[pos] = true
			area.append(nodes[pos])
			todo.append_array(around)
	return area

## Geeft dit stuk in één keer aan de bende. how is hoe ze het kreeg, voor het nieuws op de kaart.
func _claim_area(gang: Gang, area: Array[MapNode], how: String) -> void:
	var middle := Vector2.ZERO
	for node in area:
		middle += Vector2(node.position) / area.size()
		_change_owner(node, gang)
	print(gang.gang_name, " gets ", area.size(), " tiles, ", how)
	if how == "enclosed":
		event_log.area_enclosed(gang, _blocks_text(area))
	else:
		event_log.area_surrounded(gang, _blocks_text(area))
	var center: MapNode = area.reduce(func(a, b):
		return b if Vector2(b.position).distance_to(middle) < Vector2(a.position).distance_to(middle) else a)
	_show_news({center.position: "+%s\n%s!" % [_blocks_text(area).replace(", including: ", "\n"), how]}, "coins" if gang.is_player else "")

## De bende die aan dit ingesloten stuk grenst
func _neighbor_gang(area: Array[MapNode]) -> Gang:
	for node in area:
		for side: Vector2i in _links[node.position]:
			if _can_enter(side) and nodes[side].owner != null:
				return nodes[side].owner
	return null

## Hoeveel het de computer waard is wat deze bende insluit of omringt door deze tegel in te nemen
func _enclose_worth(to: Vector2i) -> float:
	var counted := {}
	for node in _surrounded_area(current_gang, _around(to), to):
		counted[node.position] = true
	for side: Vector2i in _links[to]:
		if counted.has(side) or not _can_enter(side) or nodes[side].owner != null:
			continue
		for node in _enclosed_area(side, to):
			counted[node.position] = true
	var worth := 0.0
	for pos in counted:
		worth += AI_ENCLOSE_WORTH + (AI_ENCLOSE_BUILDING if nodes[pos].building != "" else 0.0)
	return minf(worth, AI_ENCLOSE_MAX)

## Bijvoorbeeld "3 blocks, including the Gym"
func _blocks_text(lost: Array[MapNode]) -> String:
	var blocks := _count_blocks(lost)
	var text := "1 block" if blocks == 1 else "%d blocks" % blocks
	var buildings := lost.filter(func(n): return n.building != "").map(func(n): return n.title() if n.is_home else n.title().to_lower())
	return text if buildings.is_empty() else text + ", including: " + ", ".join(buildings)

## Een thuisbasis telt voor alle blokken waar ze op staat
func _count_blocks(places: Array) -> int:
	return places.reduce(func(total, n): return total + n.cells().size(), 0)

func _move_troops(from: Vector2i, to: Vector2i, moving: Array[GangMember]) -> void:
	var from_node: MapNode = nodes[from]
	var to_node: MapNode = nodes[to]

	if moving.is_empty():
		return

	unsaved = true
	_set_buttons(false)   # niet opslaan terwijl er nog een zet bezig is
	# De characters vertrekken in beide gevallen van de begintegel
	if moving.size() <= HomeBase.FLIGHT_SEATS and home_rules.has_plane(from_node) and to not in _on_foot(current_gang, from):
		home_rules.use_plane(from_node)
	from_node.take_troops(moving)

	Sound.play("step")
	await _show_move(from_node, to_node, moving)
	# Eigen, lege of onbewaakte tegel: gewoon verplaatsen
	if to_node.owner == null or to_node.owner == current_gang or not _is_defended(to_node):
		var previous := to_node.owner
		if previous != current_gang:
			event_log.block_taken(current_gang, to_node, previous)
			home_rules.block_taken(current_gang, previous)
		_change_owner(to_node, current_gang)
		to_node.add_troops(moving)
		if previous != null and previous != current_gang:
			previous.truces.erase(current_gang)   # wie zelf aanvalt, verbreekt de wapenstilstand
		print("Moved ", moving.size(), " troops to ", to)
	# Vijandige tegel: gevecht, en wachten tot het klaar is
	else:
		print("Attack on ", to, " with ", moving.size(), " troops")
		to_node.owner.truces.erase(current_gang)
		await _run_battle(current_gang, to_node, moving)
	_settle_territory()

	_set_buttons(current_gang.is_player)
	_update_roster_button()
	_refresh_all_tiles()

## Laat het gezicht van de leider van deze groep naar de volgende tegel schuiven
func _show_move(from: MapNode, to: MapNode, moving: Array[GangMember]) -> void:
	var leader := _highest(moving)
	var start := map_view.point_of(from.middle())
	var end := map_view.point_of(to.middle())
	var window := Rect2(Vector2.ZERO, map_view.size)
	if not window.has_point(start) and not window.has_point(end):
		return   # ingezoomd op een ander deel van de stad
	is_moving = true
	_clear_highlight()
	_update_tile_visual(from.position)   # wie achterblijft, krijgt een andere leider
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = start
	var radius := map_view.tile() * CityMap.FACE_RADIUS * 1.15
	icon.draw.connect(func():
		CityMap.draw_leader(icon, current_gang.type, Mugshot.key_of(leader, current_gang.type), Vector2.ZERO, radius, current_gang.color, leader.is_don))
	map_view.add_child(icon)
	var tween := icon.create_tween()
	tween.tween_property(icon, "position", end, MOVE_TIME).set_trans(Tween.TRANS_SINE)
	await tween.finished
	icon.queue_free()
	is_moving = false

func _run_battle(attacker: Gang, target: MapNode, attacker_troops: Array[GangMember]) -> void:
	in_battle = true
	var defender: Gang = target.owner
	if defender.is_player:
		await _ask_defense(attacker, target, attacker_troops)
	var guards := home_rules.hire_guards(target)
	var skipped := skip_fights and not attacker.is_player and not defender.is_player
	if not skipped:
		await Packs.need(Battle.packs_for({attacker: attacker_troops, defender: home_rules.defenders_of(target) + guards}, Building.arena(target)))
	# Geen preload: Battle verwijst via de kaartstijlen terug naar MapController, en dan blijft de scène leeg
	var battle: Battle = load("res://Battle.tscn").instantiate()

	# De kaart verbergen (niet weggooien!) zodat alles bewaard blijft. Een gevecht dat de speler
	# overslaat, gaat juist onzichtbaar en zo snel mogelijk achter de kaart langs.
	battle.skipped = skipped
	if skipped:
		city_map.change(target.position, {"highlight": CityMap.Highlight.VIEWED})
	else:
		visible = false
	get_parent().add_child(battle)
	battle.title_space = money_badge.space()
	var helpers := {}   # tegel -> wie er van daar komt helpen. Zij gaan na het gevecht weer terug.
	for m in home_rules.helpers_of(target):
		var from := _node_of(m)
		helpers.get_or_add(from, [] as Array[GangMember]).append(m)
	var defenders := home_rules.defenders_of(target)
	for from: MapNode in helpers:
		from.troops = from.troops.filter(func(m): return m not in helpers[from])
	var patients := target.patients
	var fighters: Array[GangMember] = defenders + guards
	battle.perks = {
		attacker: home_rules.battle_perks(attacker, target, true, attacker_troops.size(), fighters.size()),
		defender: home_rules.battle_perks(defender, target, false, fighters.size(), attacker_troops.size()),
	}
	battle.tactics = {
		attacker: _tactic_of(attacker, attacker_troops, fighters.size(), attack_tactic),
		defender: _tactic_of(defender, fighters, attacker_troops.size(), defend_tactic),
	}
	home_rules.shoot_at(attacker_troops, target)
	battle.dons = dons_of([attacker, defender], attacker_troops)
	battle.start_battle(attacker, defender, attacker_troops, fighters, _cover_at(target), Building.arena(target), patients)

	# De uitslag bevat de personages die het gevecht overleefden, de rest is voorgoed dood
	var result = await battle.battle_finished
	var winner: Gang = result[0]
	var att_left: Array[GangMember] = result[1]
	var def_left: Array[GangMember] = result[2]
	var remarks := home_rules.after_battle(attacker, target, attacker_troops, fighters, winner == attacker, att_left, def_left, guards, battle.killers)
	var held := not def_left.is_empty()
	for from: MapNode in helpers:
		from.add_troops(helpers[from].filter(func(m): return m in def_left))
		def_left = def_left.filter(func(m): return m not in helpers[from])
	def_left = def_left.filter(func(m): return m not in guards)
	game_stats.fight(battle, attacker, defender, attacker_troops, fighters, winner)
	var switched := (att_left if winner == attacker else def_left).filter(func(m): return (m in attacker_troops) != (winner == attacker))
	game_stats.switched_sides(defender if winner == attacker else attacker, winner, switched.size())
	event_log.battle_fought(attacker, defender, target, attacker_troops, defenders, winner == attacker, battle.killers,
		battle.recording.save(city_seed) if battle.recording else "")

	# Patiënten die het overleefden, gaan terug in bed. Valt het ziekenhuis, dan is er niemand van hen over.
	target.patients = patients.filter(func(m): return m in def_left)
	if winner == attacker and not att_left.is_empty():
		_change_owner(target, attacker)
		target.troops = att_left   # zij hebben al bewogen en mogen deze beurt niet nog eens
	elif held:
		target.troops = def_left.filter(func(m): return m not in patients)
	else:
		# Iedereen is gevallen: de tegel wordt leeg
		_change_owner(target, null)
		target.troops = []

	visible = true
	in_battle = false
	if skipped:
		_clear_highlight()
		remarks.push_front("%s\n%s" % [winner.gang_name, "took this block!" if winner == attacker else "held this block!"])
	if not remarks.is_empty():
		_show_news({target.position: "\n".join(remarks)}, "")
	_appoint_new_don(attacker, defender)
	_appoint_new_don(defender, attacker)

func _cover_at(node: MapNode) -> float:
	return home_rules.cover_at(node)

## Hoe sterk de verdediging van deze plek is
func _defense_at(node: MapNode) -> float:
	return _fighting_power(home_rules.defenders_of(node)) * home_rules.guard_factor(node) / (1.0 - _cover_at(node))

## Geeft de tegel een nieuwe eigenaar. Ging dat zonder gevecht, bijvoorbeeld omdat het gebied werd
## afgesneden, dan vluchten de patiënten van de vorige eigenaar. Ze gaan, nog steeds gewond, naar hun
## eigen thuisbasis of anders naar hun tegel met de meeste troepen.
func _change_owner(node: MapNode, new_owner: Gang) -> void:
	var previous := node.owner
	node.owner = new_owner
	game_stats.block_changed(node, previous, new_owner)
	if previous != new_owner:
		node.new_land = NEW_LAND_TURNS if new_owner else 0
	if previous == new_owner or node.patients.is_empty():
		return
	var fleeing := node.patients
	node.patients = []
	var home: MapNode = nodes[previous.base_position]
	if home.owner != previous:
		home = null
		for other in nodes.values():
			if other.owner == previous and (home == null or other.troop_count > home.troop_count):
				home = other
	for m in fleeing:
		m.has_moved = true
	if home:
		home.add_troops(fleeing)
	if previous.is_player:
		_notify("You lost your hospital.\n%s" % (
			"The patients had nowhere to go and are gone." if home == null
			else "The patients fled to your home base, still wounded." if home.building == Building.VILLA
			else "The patients fled to your other troops, still wounded."))

## Nieuws dat de speler moet wegtikken. Staat er al nieuws, dan komt dit eronder.
func _notify(text: String) -> void:
	Sound.play("news")
	notice = text if notice == "" else notice + "\n\n" + text
	_show_menu_panel(notice, [["Continue", func():
		notice = ""
		_hide_menu()]])

# ---------- Gebouwen ----------

## Uitleg over het gebouw op deze tegel, of "" als er gewone huizen staan
func _building_text(node: MapNode) -> String:
	if node.building == "":
		return ""
	# Van een gebouw zonder eigenaar zie je wat het jou zou opleveren
	var gang := node.owner if node.owner else gangs[0]
	var text := home_rules.description(node, gang) if node.is_home else Building.description(node.building, node.level, gang)
	var note := _building_note(node)
	return text if note == "" else text + " " + note

## Wat er in dit spel of op dit moment voor dit gebouw geldt, of ""
func _building_note(node: MapNode) -> String:
	if node.is_home:
		var lines: Array[String] = []
		if villa_troops > 0:
			lines.append("Brings %s per turn." % _new_troops_text(villa_troops))
		if node.owner and node.owner.is_player:
			lines.append_array(home_rules.progress_of(node, node.owner))
		return " ".join(lines)
	if node.is_plot:
		var note := "It is by the water, so a harbor is possible too." if _is_waterside(node.position) else ""
		return note + " Click the hammer or Build to choose one." if node.owner and node.owner.is_player else note
	if node.owner == null:
		return ""
	if node.building == Building.YOUTH_CENTER and node.owner.is_player:
		return "Turns to go: %d." % maxi(1, Building.at_level(Building.RECRUIT_TURNS, node.level) - node.progress)
	if node.building == Building.HOSPITAL and not node.patients.is_empty():
		if not node.owner.is_player:
			return "Patients: %d." % node.patients.size()
		return "In bed: %s." % ", ".join(node.patients.map(func(m): return "%s (%d/%d)" % [m.short_name, m.health, m.max_health]))
	return ""

func _new_troops_text(amount: int) -> String:
	return "1 new troop" if amount == 1 else "%d new troops" % amount

## Van wie deze tegel is en wie er staat
func _owner_text(node: MapNode) -> String:
	if node.owner == null:
		return "Nobody owns this yet"
	var text := "Yours" if node.owner.is_player else node.owner.gang_name
	if node.owner.is_rogue:
		text += ", out for revenge on %s" % event_log.who(node.owner.revenge_on)
	if node.troop_count > 0:
		text += ", 1 troop" if node.troop_count == 1 else ", %d troops" % node.troop_count
		var leader := _highest(node.troops)
		if leader.rank > GangMember.Rank.RUNNER:
			text += " led by %s" % (leader.short_name if leader.is_don else "%s %s" % [leader.rank_name, leader.first_name])
		if node.average_health_ratio() < 1.0:
			text += ", %d%% health" % clampi(roundi(node.average_health_ratio() * 100), 1, 99)
	if node.owner.is_player and not _areas_of(node.owner)[0].has(node.position):
		text += ", cut off"
	elif node.owner.is_player and node.troop_count == 0:
		var behind := _cut_off(node.owner, {node.position: -1}).size()
		if behind > 0:
			text += ", links %d more block%s" % [behind, "" if behind == 1 else "s"]
	var helpers := home_rules.helpers_of(node).size()
	if helpers > 0:
		text += ". If attacked, %d from next door come%s to help" % [helpers, "s" if helpers == 1 else ""]
	return text

## Alles wat gebouwen aan het begin van de beurt doen.
## Geeft per tegel een tekst terug om te laten zien.
func _use_buildings(gang: Gang) -> Dictionary:
	var news := {}
	for pos in nodes:
		var node: MapNode = nodes[pos]
		if node.owner != gang or node.building == "":
			continue
		if node.is_home:   # ook een veroverde thuisbasis levert iets op, voor wie haar nu bezit
			news[pos] = home_rules.new_turn(node, gang)
			continue
		var income := _income_at(node, gang)
		var remark := ""
		if node.building == Building.CASINO:
			var night := Building.casino_night(node.level, gang)
			income = night[0]
			remark = night[1]
		if income > 0:
			gang.money += income
			game_stats.earned(gang, income)
			news[pos] = "+$%d" % income
			if remark != "":
				news[pos] = remark + "\n" + news[pos]
		match node.building:
			Building.NIGHTCLUB:
				for member in node.party_people():
					var gain := mini(member.club_aura(), node.club_max_aura - member.aura)
					var new_title := member.gain_aura(gain)
					news[pos] += "\n%s +%d aura" % [member.first_name, gain]
					if new_title != "":
						news[pos] += "\n%s!" % new_title
			Building.GYM:
				var lines: Array[String] = []
				for member in node.trainees():
					var gain: String = member.train(Building.at_level(Building.TRAINING_TURNS, node.level))
					if gain != "":
						lines.append("%s %s" % [member.first_name, gain])
				if not lines.is_empty():
					news[pos] = "\n".join(lines)
			Building.HOSPITAL:
				var healed := node.treat(REGEN_MIN, REGEN_MAX)
				if not healed.is_empty():
					news[pos] = "%s healed!" % (healed[0].first_name if healed.size() == 1 else str(healed.size()))
			Building.YOUTH_CENTER:
				node.progress += 1
				if node.progress >= Building.at_level(Building.RECRUIT_TURNS, node.level):
					node.progress = 0
					var recruits := _recruit(gang, 1)
					node.add_troops(recruits)
					news[pos] = "%s joins!" % recruits[0].first_name
	return news

## Wat deze plek gemiddeld per beurt oplevert
func _income_at(node: MapNode, gang: Gang) -> int:
	return home_rules.income(node, gang) if node.is_home else Building.income(node.building, node.level, gang)

## Wat een bende per beurt overhoudt
func _income_of(gang: Gang) -> int:
	var total := 0
	for node in nodes.values():
		if node.owner == gang:
			total += _income_at(node, gang) - home_rules.debts_of(node, gang)
	return total

func _show_news(news: Dictionary, sound := "coins") -> void:
	# Teksten die boven de gebouwen omhoog zweven
	if not news.is_empty() and sound != "":
		Sound.play(sound)
	for pos in news:
		var center := map_view.point_of(nodes[pos].middle() - Vector2(0, 0.7 if nodes[pos].wide else 0.2))
		if not Rect2(Vector2.ZERO, map_view.size).has_point(center):
			continue   # ingezoomd op een ander deel van de stad
		center += map_view.position
		var label := Label.new()
		label.text = news[pos]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color("ffd76a"))
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)
		label.size = label.get_combined_minimum_size()
		label.position = center - label.size / 2
		label.position.x = clampf(label.position.x, 4, map_view.size.x - label.size.x - 4)
		var tween := label.create_tween()
		tween.tween_property(label, "position:y", label.position.y - 36, 2.2)
		tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_delay(1.6)
		tween.tween_callback(label.queue_free)

# ---------- Geld uitgeven ----------

# De _buy-functies gelden voor de speler en de computer. Ze doen niets en geven false terug
# als de bende te weinig geld heeft.

## what is waar het geld heen gaat, zie GameStats
func _pay(gang: Gang, cost: int, what: String) -> bool:
	if gang.money < cost:
		return false
	gang.money -= cost
	game_stats.spent(gang, cost, what)
	if gang.is_player:
		Sound.play("buy")
	return true

## De thuisbasis waar gekochte troepen aankomen: liefst de aangetikte, dan de eigen startplek en
## anders een veroverde. Geeft null als de bende er geen heeft. Sommige bendes laten ze ook op een andere
## aangetikte plek komen.
func _recruit_post(gang: Gang, preferred := Vector2i(-1, -1)) -> MapNode:
	for pos in [preferred, gang.base_position] + nodes.keys():
		if nodes.has(pos) and nodes[pos].owner == gang and (nodes[pos].is_home or (pos == preferred and home_rules.can_arrive_at(gang, nodes[pos]))):
			return nodes[pos]
	return null

## Hoe groter de bende, hoe duurder elke volgende troep. De beste prater in de thuisbasis waar ze
## aankomen geeft korting.
func _recruit_cost(gang: Gang, post: MapNode, amount: int) -> int:
	var talker := post.best_talker() if post else null
	var discount := talker.recruit_discount() if talker else 0.0
	var members := _members_of(gang).size()
	var factor := home_rules.recruit_factor(gang, amount)
	var total := 0
	for i in range(amount):
		var price := gang.adjusted(RECRUIT_PRICE + RECRUIT_PRICE_PER_MEMBER * (members + i), "recruit_cost")
		total += roundi(price * (1.0 - discount) * _home_price(gang, "recruit_discount") * factor)
	return total

## Waarmee een prijs wordt vermenigvuldigd door de onderdelen van de thuisbasissen van deze bende
func _home_price(gang: Gang, effect: String) -> float:
	var factor := 1.0
	for node: MapNode in nodes.values():
		if node.owner == gang and node.is_home:
			factor *= 1.0 - minf(HomeBase.total(node, effect), 0.9)
	return factor

func _buy_recruits(gang: Gang, post: MapNode, amount: int) -> bool:
	if post == null or not _pay(gang, _recruit_cost(gang, post, amount), GameStats.RECRUITS):
		return false
	var recruits := _recruit(gang, amount)
	for m in recruits:
		m.has_moved = true   # ze kunnen pas de volgende beurt weg
	post.add_troops(recruits)
	return true

## Een oud wapen wordt ingeruild voor wat het gekost heeft
func _weapon_cost(gang: Gang, member: GangMember, type: String) -> int:
	return _weapon_price(gang, Weapon.price(type) - Weapon.price(member.weapon))

## Wat deze bende voor een wapen met deze gewone prijs betaalt. De haven en een thuisbasis kunnen korting geven.
func _weapon_price(gang: Gang, price: int) -> int:
	var discount := 0.0
	for node in nodes.values():
		if node.owner == gang and node.building == Building.HARBOR:
			discount = maxf(discount, Building.at_level(Building.HARBOR_DISCOUNT, node.level))
	return roundi(gang.adjusted(price, "weapon_cost") * (1.0 - discount) * _home_price(gang, "weapon_discount"))

func _buy_weapon(gang: Gang, member: GangMember, type: String) -> bool:
	if not _pay(gang, _weapon_cost(gang, member, type), GameStats.WEAPONS):
		return false
	member.weapon = type
	return true

func _buy_upgrade(gang: Gang, node: MapNode) -> bool:
	if node.is_home or node.level >= Building.MAX_LEVEL or not _pay(gang, Building.upgrade_cost(node.building, node.level, gang), GameStats.UPGRADES):
		return false
	node.level += 1
	game_stats.did(gang, "upgrades")
	return true

func _owned_of(gang: Gang, type: String) -> int:
	return nodes.values().filter(func(n): return n.owner == gang and n.building == type).size()

func _build_cost(gang: Gang, type: String) -> int:
	return Building.build_cost(type, _owned_of(gang, type), gang)

## Waarom deze bende dit hier niet kan bouwen, ook al heeft ze genoeg geld, of "" als het wel kan
func _why_not_build(gang: Gang, node: MapNode, type: String) -> String:
	if Building.INFO[type].has("waterside") and not _is_waterside(node.position):
		return "Only on a plot by the water."
	if Building.INFO[type].has("limit") and _owned_of(gang, type) >= Building.INFO[type].limit:
		return "You already own one."
	return ""

## Zet een gebouw op een lege plot, in de stijl van deze bende. look is welk ontwerp, zie BuildingArt.
func _build(gang: Gang, node: MapNode, type: String, look: int) -> bool:
	if not node.is_plot or node.owner != gang or _why_not_build(gang, node, type) != "" or not _pay(gang, _build_cost(gang, type), GameStats.BUILDINGS):
		return false
	game_stats.did(gang, "built")
	node.building = type
	node.builder = gang.type
	node.look = look
	node.level = 1
	node.progress = 0
	_show_news({node.position: "New: %s" % node.title().to_lower()}, "")
	return true

## Hoeveel dit gebouw de computer per beurt ongeveer waard is. Elke bende heeft per stad een eigen smaak.
func _build_worth(gang: Gang, type: String, level := 1) -> float:
	var worth := float(Building.income(type, level, gang) + AI_EXTRA_WORTH.get(type, 0) * level)
	if type in [Building.GYM, Building.HOSPITAL] and _owned_of(gang, type) == 0:
		worth *= AI_FIRST_WORTH
	worth *= pow(AI_SAME_WORTH, _owned_of(gang, type))   # anders staat de stad vol met dezelfde gebouwen
	return worth * (1.0 + AI_TASTE * (absi(hash([city_seed, gang.type, type])) % 101 / 50.0 - 1.0))

## Bouwt een onderdeel aan een thuisbasis, zie GangDesign.parts
func _buy_part(gang: Gang, node: MapNode, part: Dictionary) -> bool:
	if part not in HomeBase.missing(node) or home_rules.why_not(node, part, gang) != "" or not _pay(gang, home_rules.price(node, part, gang), GameStats.HOME):
		return false
	game_stats.did(gang, "parts_built")
	home_rules.build(node, part)
	return true

## De computer verdeelt zijn geld over zijn leger en zijn gebouwen. Eerst maakt hij een thuisbasis die
## gevaar loopt weer veilig. Daarna spaart hij de ene beurt voor de upgrade of het onderdeel dat zich het snelst
## terugverdient, en geeft hij de andere beurt ongeveer één beurt inkomsten uit aan zijn leger. Heeft
## hij een lege bouwplot, dan gaat bouwen altijd voor.
func _spend_ai(gang: Gang) -> void:
	for i in range(AI_PURCHASES):
		var villa := _threatened_villa(gang)
		if villa == null or not _strengthen_ai(gang, gang.money, villa):
			break

	var upgrade := _best_upgrade(gang)
	var army_chance := AI_ARMY_CHANCE_OUTNUMBERED if _is_outnumbered(gang) else AI_ARMY_CHANCE
	var budget := _income_of(gang)
	if _owned_of(gang, Building.PLOT) > 0 or randf() >= army_chance:
		while upgrade.is_valid() and upgrade.call():
			upgrade = _best_upgrade(gang)
		if upgrade.is_valid():
			return   # sparen voor de volgende upgrade
	if not upgrade.is_valid():
		budget = gang.money
	for i in range(AI_PURCHASES):
		# De eerste aankoop mag boven het budget uitkomen, anders koopt een arme bende nooit iets
		var before := gang.money
		if not _strengthen_ai(gang, gang.money if i == 0 else budget):
			return
		budget -= before - gang.money

## Koopt een troep of een wapen, wat voor zijn prijs de meeste kracht geeft, voor hoogstens dit
## bedrag. Met place komt het terecht bij de verdedigers daar.
func _strengthen_ai(gang: Gang, limit: int, place: MapNode = null) -> bool:
	limit = mini(limit, gang.money)
	var group: Array[GangMember] = place.troops if place else _members_of(gang)
	var post := place if place else _recruit_post(gang, home_rules.front_of(gang))
	var best := Callable()
	var best_value := 0.0
	if post:
		for amount in [1, HomeBase.GROUP_SIZE]:   # samen zijn ze soms goedkoper
			var cost := _recruit_cost(gang, post, amount)
			# Een extra lid telt twee keer: de groep houdt het langer vol en slaat vaker
			var value: float = 2.0 * amount / maxi(1, group.size()) / cost
			if cost <= limit and value > best_value:
				best = _buy_recruits.bind(gang, post, amount)
				best_value = value
	var total := 0.0
	for m in group:
		total += _damage_of(m)
	# Eerst krijgt iedereen een wapen, daarna ruilt hij wapens in voor betere
	var unarmed := _best_unarmed(group)
	var costs := {}   # [oud wapen, nieuw wapen] -> prijs, want die is voor iedereen gelijk
	for fighter: GangMember in [unarmed] if unarmed else group:
		var old := fighter.weapon
		var damage := _damage_of(fighter)
		for type in Weapon.better_than(old):
			if not costs.has([old, type]):
				costs[[old, type]] = maxi(1, _weapon_cost(gang, fighter, type))
			var cost: int = costs[[old, type]]
			if cost > limit:
				continue
			fighter.weapon = type
			var value := (_damage_of(fighter) - damage) / total / cost
			fighter.weapon = old
			if value > best_value:
				best = _buy_weapon.bind(gang, fighter, type)
				best_value = value
	return best.is_valid() and best.call()

## De aankoop van het gebouw, de upgrade of het onderdeel van een thuisbasis die zich het snelst terugverdient.
## Ongeldig als alles er al is.
func _best_upgrade(gang: Gang) -> Callable:
	var best := Callable()
	var best_turns := INF
	var income := maxf(1, _income_of(gang))
	for node: MapNode in nodes.values():
		if node.owner != gang or node.building == "":
			continue
		if node.is_home:
			for part in HomeBase.missing(node):
				var turns := home_rules.payback(node, part, gang)
				if turns < best_turns and home_rules.why_not(node, part, gang) == "":
					best = _buy_part.bind(gang, node, part)
					best_turns = turns
		elif node.is_plot:
			var type := _best_building(gang, node, income)
			var cost := _build_cost(gang, type)
			var turns := cost / _build_worth(gang, type) + _saving_turns(gang, cost, income)
			if turns < best_turns:
				best = _build.bind(gang, node, type, randi() % BuildingArt.looks(gang.type, type))
				best_turns = turns
		elif node.level < Building.MAX_LEVEL:
			var gain: int = Building.income(node.building, node.level + 1, gang) - _income_at(node, gang)
			gain += AI_EXTRA_WORTH.get(node.building, 0)
			var turns := float(Building.upgrade_cost(node.building, node.level, gang)) / gain
			if turns < best_turns:
				best = _buy_upgrade.bind(gang, node)
				best_turns = turns
	return best

## Wat de computer op deze lege plot wil zetten. Slopen kan niet, dus hij kiest wat over een langere tijd,
## met alle levels erbij, het meeste oplevert, en niet wat zich het snelst terugverdient.
func _best_building(gang: Gang, node: MapNode, income: float) -> String:
	var best := ""
	var most := -INF
	for type in Building.buildable():
		if _why_not_build(gang, node, type) != "":
			continue
		var cost := _build_cost(gang, type)
		# Lang sparen terwijl de plot leeg blijft, kost ook geld
		var turns := maxf(0, AI_BUILD_TURNS - _saving_turns(gang, cost, income))
		var total := _build_worth(gang, type, Building.MAX_LEVEL) * turns - cost
		for level in range(1, Building.MAX_LEVEL):
			total -= Building.upgrade_cost(type, level, gang)
		if total > most:
			most = total
			best = type
	return best

## Hoeveel beurten deze bende ongeveer moet sparen om dit te betalen
func _saving_turns(gang: Gang, cost: int, income: float) -> float:
	return maxi(0, cost - gang.money) / income

## Een eigen thuisbasis waar vlakbij een groep vijanden staat die sterker is dan de verdediging, of null
func _threatened_villa(gang: Gang) -> MapNode:
	for node in nodes.values():
		if node.owner != gang or node.building != Building.VILLA:
			continue
		var defense := _defense_at(node)
		var steps := _steps_from([node.position])
		for other in nodes.values():
			if other.owner == null or other.owner == gang:
				continue
			if steps.get(other.position, INF) <= AI_THREAT_DISTANCE and _fighting_power(other.troops) > defense:
				return node
	return null

## De vijandelijke groepen vlak bij deze thuisbasis: positie -> hoe sterk de verdediging tegen die groep moet zijn
func _enemies_near(home: MapNode) -> Dictionary:
	var near := {}
	var safety := {}   # bende -> hoe voorzichtig je bij haar moet zijn
	var own_power := _fighting_power(_members_of(home.owner))
	var steps := _steps_from([home.position])
	for pos in steps:
		var node: MapNode = nodes[pos]
		if steps[pos] <= AI_THREAT_DISTANCE and node.owner != null and node.owner != home.owner and not node.troops.is_empty():
			if not safety.has(node.owner):
				var is_stronger := _fighting_power(_members_of(node.owner)) > own_power
				safety[node.owner] = AI_HOME_SAFETY if is_stronger else AI_HOME_SAFETY_STRONGER
			near[pos] = _fighting_power(node.troops) * safety[node.owner]
	return near

## Hoe sterk de verdediging tegen deze groepen samen moet zijn. De groepen van één bende tellen samen, want die
## kunnen in dezelfde beurt na elkaar aanvallen. Met without tel je één groep niet mee.
func _defense_needed(near: Dictionary, without := Vector2i(-1, -1)) -> float:
	var power := {}   # bende -> kracht
	for pos in near:
		if pos != without:
			power[nodes[pos].owner] = power.get(nodes[pos].owner, 0.0) + near[pos]
	return 0.0 if power.is_empty() else power.values().max()

## Hoeveel van deze leden, van voor naar achter, weg kunnen terwijl de rest de thuisbasis nog kan verdedigen
func _can_spare(home: MapNode, members: Array[GangMember], needed: float) -> int:
	if needed <= 0.0:
		return members.size()
	var everyone := home.troops
	var count := 0
	home.troops = everyone.duplicate()
	for m in members:
		home.troops.erase(m)
		if _defense_at(home) < needed:
			break
		count += 1
	home.troops = everyone
	return count

func _is_outnumbered(gang: Gang) -> bool:
	var own := _members_of(gang).size()
	return gangs.any(func(other): return _members_of(other).size() > own)

func _best_unarmed(members: Array[GangMember]) -> GangMember:
	var best: GangMember = null
	for m in members:
		if m.weapon == "" and (best == null or m.level > best.level):
			best = m
	return best

# ---------- Ziekenhuis ----------

func _node_of(member: GangMember) -> MapNode:
	for node in nodes.values():
		if member in node.troops or member in node.patients:
			return node
	return null

func _owns_building(gang: Gang, type: String) -> bool:
	return nodes.values().any(func(n): return n.owner == gang and n.building == type)

## Het dichtstbijzijnde eigen ziekenhuis met een vrij bed, of null
func _hospital_for(gang: Gang, from: Vector2i) -> MapNode:
	var best: MapNode = null
	var best_distance := INF
	var steps := _steps_from([from])
	for node in nodes.values():
		if node.owner == gang and node.building == Building.HOSPITAL and node.free_beds > 0:
			var distance: float = steps.get(node.position, INF)
			if distance < best_distance:
				best = node
				best_distance = distance
	return best

## Brengt een gewonde van waar dan ook naar een bed. Dat telt als de zet van deze beurt.
func _send_to_hospital(gang: Gang, member: GangMember) -> bool:
	var from := _node_of(member)
	var hospital := _hospital_for(gang, from.position)
	if hospital == null or member.has_moved or not member.is_wounded:
		return false
	from.take_troops([member] as Array[GangMember])
	hospital.patients.append(member)
	_settle_territory()
	return true

func _send_wounded_ai(gang: Gang) -> void:
	for node in nodes.values():
		if node.owner != gang or node.building == Building.HOSPITAL:
			continue
		if node.is_home and _defense_at(node) < _defense_needed(_enemies_near(node)):
			continue   # daar is iedereen nodig
		for member in node.movable_troops():
			# Een gebouw blijft bewaakt, en de Don blijft waar hij is
			if node.building != "" and node.troop_count <= 1:
				break
			if not member.is_don and member.health_ratio() < AI_WOUNDED \
					and _lost_without(gang, node, 1).is_empty():
				_send_to_hospital(gang, member)

# ---------- Rangen ----------

## Wat er met de volgende rang van dit personage kan, zie Roster
func _promotion_status(member: GangMember, gang: Gang) -> String:
	if not member.is_ready_for_promotion():
		return ""
	var next_rank := member.rank + 1
	var members := _members_of(gang)
	var taken := members.filter(func(m): return m.rank == next_rank).size()
	var places := members.size()   # soldaten mag je onbeperkt hebben
	if next_rank == GangMember.Rank.CAPO:
		places = maxi(1, members.size() / MEMBERS_PER_CAPO)
	elif next_rank == GangMember.Rank.UNDERBOSS:
		places = 1
	return "ready" if taken < places else "full"

func _promote_ai(gang: Gang) -> void:
	# De computer bevordert iedereen die dat kan, het hoogste level eerst
	var members := _members_of(gang)
	members.sort_custom(func(a, b): return a.level > b.level)
	for member in members:
		while _promotion_status(member, gang) == "ready":
			member.set_rank(member.rank + 1)

## Is de Don gevallen, dan volgt een Underboss of anders een Capo hem op. Op de plek van die
## Capo komt een Soldier, en ook als er na een Underboss geen Capo meer over is. Is er geen
## opvolger, dan valt de bende uiteen. enemy is de bende waar ze net tegen vocht.
func _appoint_new_don(gang: Gang, enemy: Gang) -> void:
	if gang.is_defeated:
		rogues.check_left(gang)
		return
	var members := _members_of(gang)
	if members.any(func(m): return m.is_don):
		return
	if members.is_empty():
		gang.is_defeated = true
		game_stats.gang_fell(gang, enemy)
		event_log.gang_defeated(gang, "Nobody is left.")
		rogues.don_fell(gang)
		return
	var heirs := members.filter(func(m): return m.is_heir)
	if heirs.is_empty():
		game_stats.gang_fell(gang, enemy)
		_disband(gang, enemy)
		rogues.don_fell(gang)
		return
	var heir := _highest(heirs)
	var old_rank := heir.rank
	heir.set_rank(GangMember.Rank.DON)
	event_log.new_don(gang, heir)
	print("New Don of ", gang.gang_name, ": ", heir.name)
	var whose := "Your Don" if gang.is_player else "The Don of %s" % gang.name_with_the
	var news := "%s has fallen.\n%s takes over as the new Don." % [whose, heir.name]

	# Een Runner die al Soldier had mogen worden, telt mee. Anders blijft de plek leeg als de
	# speler hem nog niet heeft bevorderd.
	var candidates := members.filter(func(m):
		return m.rank == GangMember.Rank.SOLDIER or (m.rank == GangMember.Rank.RUNNER and m.is_ready_for_promotion()))
	var needs_capo := old_rank == GangMember.Rank.CAPO or not members.any(func(m): return m.is_heir)
	if needs_capo and not candidates.is_empty():
		var capo := _highest(candidates)
		news += "\n%s was a %s and is now a Capo." % [capo.name, capo.rank_name]
		capo.set_rank(GangMember.Rank.CAPO)
	if not members.any(func(m): return m.is_heir):
		news += "\nYou have no Capo left. If this Don falls too, you lose." if gang.is_player \
			else "\nThey have no Capo left. If this Don falls too, they are defeated."
	_notify(news)
	rogues.don_fell(gang)

## De hoogste in rang. Bij gelijke rang gaat de meeste aura voor, en dan het hoogste level.
func _highest(members: Array[GangMember]) -> GangMember:
	return members.reduce(func(best, m):
		return m if [m.rank, m.aura, m.level] > [best.rank, best.aura, best.level] else best)

## De Don van elk van deze bendes, voor Battle.dons. extra = wie er net niet op een tegel staat.
func dons_of(those: Array[Gang], extra: Array[GangMember]) -> Dictionary:
	var found := {}
	for m in extra:
		if m.is_don:
			found[those[0]] = m
	for gang in those:
		for m in _members_of(gang):
			if m.is_don:
				found[gang] = m
	return found

## Een bende zonder leider valt uiteen, zie Rogues
func _disband(gang: Gang, killer: Gang) -> void:
	print(gang.gang_name, " has no heir and is defeated")
	var whose := gang.name_with_the   # wie rogue gaat, krijgt een andere naam
	var fates := rogues.break_up(gang, killer)
	if gang.is_player:
		lost_without_heir = true
	else:
		_notify("The Don of %s has fallen, and they have no Capo to take over.\nThe gang falls apart: %s" % [whose, fates])

## Groot nieuws over wie de stad in handen krijgt, aan het begin van de beurt van de speler
func _show_city_news() -> void:
	var news := city_rules.news()
	if news.is_empty():
		return
	var banner := CityNews.new(news.gang, _stats_of(news.gang).face, news.title, news.text)
	banner.position = map_view.position + Vector2((map_view.size.x - banner.size.x) / 2, SIDE_MARGIN)
	add_child(banner)
	Sound.play("news")

## Of deze bende nog meedoet. Alleen rogues tellen niet mee.
func _gang_is_alive(gang: Gang) -> bool:
	if gang.is_defeated:
		return false
	for n in nodes.values():
		if n.owner == gang and (n.troop_count > 0 or not n.patients.is_empty()):
			return true
	return false

func _check_game_over() -> bool:
	if in_battle:
		return false
	var player: Gang = gangs[0]
	var alive_enemies := 0
	for g in gangs:
		if not g.is_player and _gang_is_alive(g):
			alive_enemies += 1

	if not _gang_is_alive(player):
		_show_game_over("You lost!")
		return true
	if alive_enemies == 0:
		_show_game_over("You won!")
		return true
	var holder := city_rules.winner()
	if holder:
		_show_game_over("You won!" if holder.is_player else "You lost!", "%s held %d%% of the city for %d turns." % [
			"You" if holder.is_player else city_rules.capital(holder), roundi(city_rules.win_share() * 100), CityRules.WIN_TURNS])
		return true
	return false

func _show_game_over(text: String, reason := "") -> void:
	game_over = true
	game_stats.finish(text == "You won!")
	Sound.play("win" if text == "You won!" else "lose")
	_set_buttons(false)
	nav.hide_tabs()
	nav.show_turn("Turn %d" % turn_number)
	money_badge.set_beside_button(false)
	side.show_message(text, reason if reason != ""
		else "The city belongs to you." if text == "You won!"
		else "Your Don has fallen and there was no Capo to take over." if lost_without_heir
		else "Your gang has nobody left.", [["Event log", _show_event_log, false], ["Back to menu", _go_to_main_menu, true]])

# ---------- Weergave ----------

func _highlight_selection() -> void:
	_clear_highlight()
	if selected_pos != Vector2i(-1, -1):
		city_map.change(selected_pos, {"highlight": CityMap.Highlight.SELECTED})
		for pos in _reachable(current_gang, selected_pos):
			city_map.change(pos, {"highlight": CityMap.Highlight.NEIGHBOR})
	if viewed_pos != Vector2i(-1, -1):
		city_map.change(viewed_pos, {"highlight": CityMap.Highlight.VIEWED})

func _clear_highlight() -> void:
	for pos in nodes:
		city_map.change(pos, {"highlight": CityMap.Highlight.NONE})

func _refresh_all_tiles() -> void:
	for pos in nodes:
		_update_tile_visual(pos)
	money_badge.show_money(gangs[0].money, _income_of(gangs[0]))
	_update_inventory_button()
	var entries: Array[Dictionary] = []
	entries.assign(gangs.map(_stats_of))
	gang_bar.show_gangs(entries, current_gang_index)

## Het getal dat bepaalt welke huizen er op dit blok staan, of welk park, zie CityMap
func _look_of(pos: Vector2i) -> int:
	var look := absi(hash([city_seed, pos.x, pos.y]))
	if nodes[pos].building == "" and nodes[_cells.get(pos + Vector2i.UP, pos)].is_home:
		look -= look % CityMap.PARK_EVERY   # een park, want hoge huizen zouden de ingang verbergen
	return look

## Onthoudt welke blokken op de kaart een park zijn, daar vechten ze ook in het park
func _mark_parks() -> void:
	for node: MapNode in nodes.values():
		node.is_park = node.building == "" and not node.is_bridge and CityMap.is_park(_look_of(node.position))

func _update_tile_visual(pos: Vector2i) -> void:
	var node: MapNode = nodes[pos]
	var look := _look_of(pos)
	var text := str(node.troop_count) if node.troop_count > 0 else ""
	if node.owner == current_gang and current_gang.is_player and node.unmoved_count > 0 and node.unmoved_count < node.troop_count:
		text = "%d/%d" % [node.unmoved_count, node.troop_count]
	city_map.change(pos, {
		"building": node.building,
		"bridge": node.is_bridge,
		"builder": node.builder,
		"art": node.look,
		"level": node.level,
		"look": look,
		"owner": node.owner.color if node.owner else Color.TRANSPARENT,
		"gang": node.owner.type if node.owner else "",
		"text": text,
		"home": node.home.type if node.home else "",
		"parts": node.parts.duplicate(),
		"face": Mugshot.key_of(_highest(node.defenders()), node.owner.type) if node.troop_count > 0 else "",
		# Kroontje: hier staat de Don
		"crown": (node.troops + node.patients).any(func(m): return m.is_don),
		"health": node.average_health_ratio() if node.troop_count > 0 else 1.0,
	})

static func crown_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in [Vector2(-1, 0.7), Vector2(-1, -0.6), Vector2(-0.45, 0), Vector2(0, -0.9), Vector2(0.45, 0), Vector2(1, -0.6), Vector2(1, 0.7)]:
		points.append(point * radius)
	return points

func _update_info() -> void:
	if game_over or current_gang == null:
		return
	var pos := _tapped()
	nav.set_title("money", "Build" if current_gang.is_player and _is_own_plot(pos) else "Money")
	if not current_gang.is_player:
		side.show_message(current_gang.gang_name, "Their turn. You can move again when everyone has had theirs.")
		return
	if pos == Vector2i(-1, -1):
		var groups := nodes.values().filter(func(n): return n.owner == current_gang and n.unmoved_count > 0)
		groups.sort_custom(func(a, b): return a.unmoved_count > b.unmoved_count)
		side.show_turn(groups.map(func(n): return [n, _highest(n.movable_troops())]))
		return
	var node: MapNode = nodes[pos]
	var text := " ".join(home_rules.progress_of(node, node.owner)) if node.is_home and node.owner and node.owner.is_player \
		else "" if node.is_home else _building_text(node)
	if selected_pos != Vector2i(-1, -1) and _blocked_by_new_land(current_gang, selected_pos, pos):
		text = "Too far this turn. You can't move 2 blocks from, through or to a block you captured this turn. Next turn you can."
	elif text == "" and not (node.is_home and pos != selected_pos):
		if node.is_bridge:
			text = "One of the few ways across the water. "
		if pos == selected_pos:
			text += "Click an outlined block to move or attack."
			if node.new_land > 0:
				text = "Newly captured, so troops can only move 1 block from here. Click an outlined block to move or attack."
		elif selected_pos != Vector2i(-1, -1):
			text = "Too far. You can move 2 blocks inside your own territory, and 1 block anywhere else."
		elif node.owner and node.owner.is_player and node.troop_count > 0:
			text += "These troops have already moved this turn."
		elif node.owner and node.owner.is_player:
			var behind := _cut_off(node.owner, {pos: -1})
			if not behind.is_empty():
				text = "Guard this place! If you lose it, you also lose %s." % _blocks_text(behind)
	var leader := _highest(node.defenders()) if node.troop_count > 0 else null
	var button := "" if node.building == "" else "Build" if _is_own_plot(pos) else "Open"
	var members: Array = node.troops + node.patients if node.owner and node.owner.is_player else []
	side.show_place(node, _owner_text(node), text, _tags_of(node), leader, button, members)

## Wat een thuisbasis oplevert, als korte feiten voor in het paneel
func _tags_of(node: MapNode) -> Array:
	if not node.is_home:
		return []
	var tags := [["+$%d" % home_rules.income(node, node.owner if node.owner else gangs[0]), MenuTheme.GREEN],
		["−%d%% damage" % roundi(_cover_at(node) * 100), MenuTheme.CREAM]]
	if villa_troops > 0:
		tags.append(["+%d troop%s" % [villa_troops, "" if villa_troops == 1 else "s"], MenuTheme.GOLD])
	return tags

# ---------- Beurten ----------

func _regenerate(gang: Gang) -> void:
	# Aan het begin van de beurt herstellen de characters van deze bende een beetje.
	# Het ziekenhuis regelt dat zelf, zie _use_buildings.
	for node in nodes.values():
		if node.owner == gang and node.building != Building.HOSPITAL:
			var extra := home_rules.extra_healing(node, gang)
			node.regenerate(REGEN_MIN + extra, REGEN_MAX + extra)

func _recruit(gang: Gang, amount: int) -> Array[GangMember]:
	# Nieuwe personages, zoveel mogelijk met een voornaam en een gezicht die de bende nog niet heeft
	var used := _used_names(gang)
	var faces := _used_faces(gang)
	var members := _members_of(gang)
	var women := members.filter(func(m): return m.is_woman).size()
	var recruits: Array[GangMember] = []
	game_stats.did(gang, "recruits", amount)
	for i in range(amount):
		var recruit := GangMember.recruit(used, GangMember.next_is_woman(members.size() + i, women), gang.type, faces)
		if recruit.is_woman:
			women += 1
		gang.shape_member(recruit)
		home_rules.shape_recruit(gang, recruit)
		used.append(recruit.first_name)
		faces.append(recruit.face)
		recruits.append(recruit)
	return recruits

func _used_names(gang: Gang) -> Array[String]:
	var used: Array[String] = []
	for m in _members_of(gang):
		used.append(m.first_name)
	return used

func _used_faces(gang: Gang) -> Array[int]:
	var used: Array[int] = []
	for m in _members_of(gang):
		if m.face_gang == gang.type and m.character == "":
			used.append(m.face)
	return used

func _members_of(gang: Gang) -> Array[GangMember]:
	var members: Array[GangMember] = []
	for node in nodes.values():
		if node.owner == gang:
			members.append_array(node.troops)
			members.append_array(node.patients)
	return members

func _reset_unmoved_troops() -> void:
	for node in nodes.values():
		node.set_all_moved(node.owner != current_gang)

func _start_turn() -> void:
	if game_over:
		return
	# Bendes zonder tegels meer slaan we over, maar rogues hebben nog een beurt
	var tries := 0
	while not _gang_is_alive(current_gang) and not current_gang.is_rogue and tries < gangs.size():
		current_gang_index = (current_gang_index + 1) % gangs.size()
		tries += 1

	city_rules.new_turn(current_gang)
	if _check_game_over():
		_refresh_all_tiles()
		return
	fight_club.new_turn(current_gang)
	_regenerate(current_gang)
	var news := {} if current_gang.is_rogue else _use_buildings(current_gang)
	for node: MapNode in nodes.values():
		if node.owner == current_gang:
			node.new_land = maxi(0, node.new_land - 1)
	if current_gang.is_player:
		_warn_cut_off(news)
		_show_news(news)
	if not current_gang.is_player and not current_gang.is_rogue:
		_promote_ai(current_gang)
	_reset_unmoved_troops()
	_refresh_all_tiles()
	turn_started.emit(current_gang)
	print("=== Turn: ", current_gang.gang_name, " ===")
	if current_gang.is_player:
		turn_number += 1
		Sound.play("turn")
	unsaved = true
	_show_turn()
	if current_gang.is_player:
		_prepare_fights()
		game_stats.new_turn()
		game_stats.write()
		if turn_number > 1:
			_autosave()
		_show_city_news()

	if current_gang.is_rogue:
		_do_rogue_turn()
	elif not current_gang.is_player:
		_do_ai_turn()

## Zet bij het nieuws van deze beurt welke stukken van de speler alleen nog door troepen behouden blijven
func _warn_cut_off(news: Dictionary) -> void:
	for area in _areas_of(current_gang).slice(1):
		var best: Vector2i = area.keys().reduce(func(a, b): return b if area[b] > area[a] else a)
		news[best] = "Cut off!" + ("\n" + news[best] if news.has(best) else "")

func _show_turn() -> void:
	_update_roster_button()
	viewed_pos = Vector2i(-1, -1)
	_highlight_selection()
	_set_buttons(current_gang.is_player)
	nav.show_turn("Turn %d" % turn_number if current_gang.is_player else "Turn %d: %s" % [turn_number, current_gang.gang_name])
	_update_info()

func _end_turn() -> void:
	if ending_turn:
		return   # voorkomt dat dubbel tikken twee beurten overslaat
	ending_turn = true
	_hide_move_ui()
	_set_buttons(false)
	if _check_game_over():
		ending_turn = false
		return
	if current_gang.is_player:
		game_stats.write()
		_autosave()   # ook nu al, voor wie stopt terwijl de andere bendes bezig zijn
	current_gang_index = (current_gang_index + 1) % gangs.size()
	await get_tree().create_timer(0.4).timeout
	ending_turn = false
	_start_turn()

func _do_ai_turn() -> void:
	await get_tree().create_timer(0.6).timeout
	_send_wounded_ai(current_gang)
	_spend_ai(current_gang)
	_refresh_all_tiles()
	await fight_club.ai_turn(current_gang)
	if game_over:
		return
	ai_posts.plan(current_gang)
	_villa_guards.clear()
	_villa_max_guards.clear()
	for node: MapNode in nodes.values():
		if node.owner == current_gang and node.building == Building.VILLA:
			_villa_guards[node.position] = maxi(home_rules.guards_needed(node), ceili(node.troop_count * AI_VILLA_GUARDS))
			_villa_max_guards[node.position] = ceili(node.troop_count * AI_MAX_HOLD)
	for i in range(_ai_moves(current_gang)):
		var move := _ai_pick_move(current_gang)
		if move.is_empty():
			break
		ai_posts.has_chosen(move.from, move.to, move.members.size())
		await _move_troops(move.from, move.to, move.members)
		if _check_game_over():
			return
		await get_tree().create_timer(0.4).timeout
	_end_turn()

func _do_rogue_turn() -> void:
	await get_tree().create_timer(0.6).timeout
	await rogues.take_turn(current_gang)
	if not game_over:
		_end_turn()

## Een grotere bende doet meer zetten, anders staat het grootste deel van haar leger stil
func _ai_moves(gang: Gang) -> int:
	return mini(AI_MAX_MOVES, AI_MOVES + _members_of(gang).size() / AI_TROOPS_PER_MOVE)

## Kiest de beste zet: gebouwen veroveren, in de gym trainen en vijanden aanvallen als dat kansrijk is.
## Staan er vijanden bij een thuisbasis, dan blijven daar genoeg leden om ze tegen te houden, tot AI_MAX_HOLD.
## Geeft een lege Dictionary als blijven staan beter is.
func _ai_pick_move(gang: Gang) -> Dictionary:
	var goals: Array[Vector2i] = []       # gebouwen om naartoe te gaan
	var enemies: Array[Vector2i] = []
	for pos in nodes:
		var node: MapNode = nodes[pos]
		if not _can_enter(pos) or _has_truce(gang, node.owner):
			continue
		if node.building != "" and node.owner != gang:
			goals.append(pos)
		elif node.building == Building.GYM and node.troop_count < AI_TRAINEES:
			goals.append(pos)
		if node.owner != null and node.owner != gang and _is_defended(node):
			enemies.append(pos)
	if goals.is_empty():
		goals = enemies
	# Een bewaakte brug of straat telt als een omweg, zodat ze niet voor een te sterke vijand blijven staan
	var detours := {}
	for pos in enemies:
		detours[pos] = AI_GUARDED_DETOUR
	var steps := _steps_from(goals, detours)
	ai_posts.find_way()

	var best := {}
	var best_score := 0.0
	for from in nodes:
		var node: MapNode = nodes[from]
		if node.owner != gang:
			continue
		var movable := _ai_movable(node)
		if movable.is_empty():
			continue
		var group := movable
		var can_leave := 0
		var near := {}   # de vijanden vlak bij deze thuisbasis
		if node.building == Building.VILLA:
			# Een deel bewaakt de thuisbasis, ook als er in één beurt meer groepen vertrekken
			can_leave = clampi(node.troop_count - _villa_guards.get(from, 0), 0, movable.size())
			near = _enemies_near(node)
			var spare := maxi(_can_spare(node, movable, _defense_needed(near)), node.troop_count - _villa_max_guards.get(from, 0))
			group = movable.slice(0, mini(mini(can_leave, spare), maxi(1, movable.size() / 2)))
		elif node.building != "" and movable.size() == node.troop_count:
			group = movable.slice(0, -1)   # er blijft iemand achter om het gebouw te bewaken
		var kept := ai_posts.free_to_go(node, movable)
		if kept.size() < group.size():
			group = kept

		for to in _reachable(gang, from):
			var target: MapNode = nodes[to]
			if _has_truce(gang, target.owner):
				continue
			var guarded := target.owner != null and target.owner != gang and _is_defended(target)

			var team := group
			var is_sortie: bool = guarded and near.has(to)
			if is_sortie:
				# Een uitval tegen wie voor de deur staat, mag met meer: is die groep weg, dan is ze geen gevaar meer
				team = movable.slice(0, mini(can_leave, _can_spare(node, movable, _defense_needed(near, to))))
			if team.is_empty():
				continue
			# Een tweede stap telt minder, anders gaat rondlopen voor op veroveren
			var closer: int = steps.get(from, 0) - steps.get(to, 0)
			var score: float = randf() + mini(closer, 1) * 2.0 + maxi(closer - 1, 0) * 0.5
			score += ai_posts.worth_going(from, to, team.size())
			if target.owner != gang:
				if target.owner != null:
					score += city_rules.ai_hunt(gang, target.owner)
				if guarded:
					var ratio := AI_VILLA_RATIO if target.building == Building.VILLA \
						else AI_SORTIE_RATIO if is_sortie else AI_ATTACK_RATIO
					if _fighting_power(team) < _defense_at(target) * ratio * city_rules.ai_dare(gang, target.owner):
						continue
					score += 3.0
				score += 1.0 if target.building == "" else 6.0
				if Building.INFO.get(target.building, {}).has("limit"):
					score += AI_LANDMARK_BONUS
				score += _enclose_worth(to)
				if target.owner != null:
					# Een ander gebied afsnijden levert meer op dan één tegel
					score += minf(_cut_off(target.owner, {to: -1}).size() * AI_CUT_OFF_WORTH, AI_CUT_OFF_MAX)
			if score > best_score:
				best_score = score
				best = {"from": from, "to": to, "members": team.slice(0, _seats(gang, from, to))}
	return best

## Schatting van hoe sterk een groep is. Leven en slagkracht van de hele groep worden
## vermenigvuldigd, want met meer mensen hou je het langer vol én sla je vaker.
func _fighting_power(members: Array[GangMember]) -> float:
	var health := 0.0
	var damage := 0.0
	var aura := 0
	for m in members:
		aura = maxi(aura, m.aura)
		health += m.health * (1.0 + m.defense * 0.05) / (1.0 - m.dodge_chance()) / (1.0 - m.intimidation())
		damage += _damage_of(m)
	return health * damage * (1.0 + aura * Unit.AURA_DAMAGE)

## Hoeveel schade iemand ongeveer uitdeelt: hoe hard en hoe vaak hij slaat
func _damage_of(member: GangMember) -> float:
	return member.hit_strength / (1.4 - minf(member.hit_speed, 25) * 0.04)

## Wie de computer mag verplaatsen. De Don blijft waar hij is, en in het ziekenhuis en de
## gym blijven gewonden en een paar trainende leden staan. Wie in de nachtclub opvalt, blijft ook.
func _ai_movable(node: MapNode) -> Array[GangMember]:
	var staying: Array[GangMember] = []
	if node.building == Building.GYM:
		staying = node.trainees().slice(0, AI_TRAINEES)
	elif node.building == Building.HOSPITAL:
		staying = node.troops.filter(func(m): return m.health_ratio() < 0.9)
	elif node.building == Building.NIGHTCLUB:
		staying = node.party_people()
	return node.movable_troops().filter(func(m): return not m.is_don and m not in staying)
