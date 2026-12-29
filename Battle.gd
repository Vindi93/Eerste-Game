extends Node2D
class_name Battle

## Gevecht tussen twee bendes. De kaart maakt dit gevecht aan, wacht op
## battle_finished en verwerkt dan zelf de uitslag. Het gevecht ruimt zichzelf op.

## attacker_remaining en defender_remaining zijn de personages die het overleefden.
## Hun levenspunten zijn tijdens het gevecht al bijgewerkt.
signal battle_finished(winner: Gang, attacker_remaining: Array[GangMember], defender_remaining: Array[GangMember])

const TOP := 180.0             # ruimte voor de titel
const BOTTOM := 160.0          # ruimte voor de snelheidsknoppen
const CELL := Vector2(66, 90)  # ruimte per eenheid in de beginopstelling

# Een bende die ver in de minderheid is, vecht voorzichtig in plaats van overal op af te gaan.
# Pas als ze ook mensen verliest, trekt ze samen op één plek.
const HOLD_BELOW := 0.6        # vanaf zo weinig mensen vergeleken met de vijand...
const CHARGE_ABOVE := 0.85     # ...tot het weer bijna gelijk is
const LOSING_BELOW := 0.85     # hoogstens dit deel van de bende staat nog overeind
const TACTICS_TIME := 0.5
const RING_SPACE := 130.0      # zo ver buiten de vijanden loopt de kring van wie hen omsingelt...
const MAX_RING := 300.0        # ...maar niet verder van hun midden dan dit
const FLANK_TURN := 0.7        # zo'n stuk van de kring kijkt iemand vooruit bij het omlopen
const CLOSE_ENOUGH := 0.4      # wie zo dicht bij zijn kant van de kring is, valt aan
const MAX_PROP_PAIRS := 7
const THROW_SPEED := 700.0
const MAX_BARTENDERS := 3
const REACH := 45.0            # zo ver van een meubel kan iemand er nog iets van pakken
const SHOUT_PAUSE := 0.7       # niet te veel geroep door elkaar

# In een gebouw komen de aanvallers door de ingang binnen. De verdedigers hangen er in losse groepjes rond.
# Alleen in een villa zien ze de aanval aankomen, daar staan ze klaar in formatie.
const STREET_HEIGHT := 130.0   # de voorste muur en de stoep, met daarop de snelheidsknoppen
const STREET_BOTTOM := 92.0    # op straat lopen ze door tot vlak boven de snelheidsknoppen
const MAX_ROOM_SCALE := 1.25   # niet groter, anders passen er te weinig meubels in
# Verspreid staan is voor een kleine groep lastig. Die kent wel de weg en krijgt in een gebouw wat minder
# schade. Een grote groep heeft dat niet nodig, want dan komen de aanvallers in golfjes binnen.
const MAX_HOME_COVER := 0.06
const NO_HOME_COVER := 20      # vanaf zoveel verdedigers is er geen extra bescherming meer
const WAIT_UNTIL_INSIDE := 0.2   # vallen pas echt aan als hoogstens dit deel nog buiten is
const FORMATION_UNTIL := 0.6    # een klaarstaande bende valt aan als hoogstens dit deel nog buiten is
const SURPRISE_TIME := 1.6     # zo lang duurt het hoogstens voor een verdediger doorheeft wat er gebeurt

# Patiënten in een ziekenhuis liggen op bed als het gevecht begint. Wie sterk genoeg is, staat op en
# vecht mee. De rest blijft liggen, tot iemand geraakt wordt.
const PATIENT_FIGHTS_FROM := 0.4   # vanaf dit deel van zijn gezondheid

const BIG_FIGHT := 30           # vanaf zoveel mensen samen komt het een groot gevecht is, zie EventLog
const TURNCOAT_HEALTH := 0.3   # met zoveel van zijn levenspunten staat een overloper weer op

# Wie zijn Don beschermt, staat in een kring om hem heen, zie Tactic.PROTECT
const RING_NEAR := 78.0        # zo ver van de Don staat iedereen minstens
const RING_GAP := 58.0         # zoveel ruimte krijgt ieder op de kring
const QUIET_TIME := 10.0       # valt er zo lang geen klap, dan gaat iedereen gewoon vechten
const INTRO_TIME := 5.0

const MOST_NAMES := 5
const MAX_CAGE_SCALE := 1.8    # een duel in de fight club staat groot in beeld

const SPEEDS: Array[float] = [0.5, 1.0, 2.0, 4.0]
const PACE := 1.017            # zo snel loopt een gevecht op 1x, de andere snelheden gaan mee
const SPEED_BUTTON := Vector2(68, 64)
# Het gevecht rekent in kleine stapjes. Zo verandert versnellen of een trage telefoon niets
# aan het verloop, en schiet niemand in één keer ergens doorheen.
const MAX_STEP := 0.02
const MAX_STEPS := 12          # per beeld. Haalt een telefoon dat niet, dan gaat het gevecht trager

const GRITTY_GROW := 1.3        # in die stijl is alles in een gewoon gebouw of buiten groter, dan zie je de tekeningen beter
const SKIP_BUDGET := 12         # zoveel milliseconden per beeld rekent een overgeslagen gevecht

const HEAT_TIME := 0.5         # zo vaak luistert de muziek naar het gevecht
const DON_IN_DANGER := 0.4     # met minder dan dit deel van zijn gezondheid
const QUOTE_TIME := 5.0        # zo lang blijft staan wat de Dons zeggen, tenzij je klikt

static var speed := 1.0        # blijft staan voor het volgende gevecht

var attacker_gang: Gang
var defender_gang: Gang
var units: Array[Unit] = []   # iedereen die nog leeft
var _attackers: Array[GangMember] = []
var _defenders: Array[GangMember] = []
var _patients: Array[GangMember] = []   # de verdedigers die op bed liggen als het begint
var _start_levels: Dictionary = {}   # personage -> level aan het begin van het gevecht
var _start_reputations: Dictionary = {}   # personage -> aanzien aan het begin
var _start_xp: Dictionary = {}       # personage -> alle ervaring aan het begin
var _damage_dealt: Dictionary = {}   # personage -> schade die het uitdeelde
var _damage_taken: Dictionary = {}   # personage -> schade die het incasseerde
var _standing: Array[GangMember] = []   # wie aan het eind nog overeind staat
var _turncoat: GangMember = null   # wie na het verlies overloopt naar de winnaar, zie GangType
var _finished := false
var _cover := 0.0            # zoveel minder schade krijgen de verdedigers (0.25 = een kwart minder)
var _home_cover := 0.0       # hetzelfde, omdat ze in hun eigen gebouw de weg kennen
var _layout_damage := 1.0    # zie GangArena.damage
var _cover_label: Label
var _title: Label
var title_space := 0.0       # zoveel ruimte blijft rechts naast de titel vrij, voor het geld
var _speed_bar: HBoxContainer
var _pause_button: Button
var _tactic_label: Label
var _holding: Gang = null    # de bende die voorzichtig vecht
var _is_losing := false      # de bende in de minderheid heeft al mensen verloren en blijft bij elkaar
var _tactics_wait := 0.0
var _shout_wait := 0.0
var _unit_scale := 1.0
var props: Array[Prop] = []   # voorwerpen die nog op de grond liggen
var blood: Blood
var room: Room = null         # het gebouw met de meubels of een plek buiten (Outside), null in de kooi
var debris: Debris
var shadows: FightShadows = null   # alleen in de stijl Style.GRITTY
var effects: HitEffects = null   # flitsen en stof, alleen in de stijl Style.GRITTY als er iemand kijkt
var _outside := 0             # hoeveel aanvallers nog naar binnen moeten
var cage: Cage = null         # alleen in de fight club
var knockout := 0.0           # bij dit deel van zijn gezondheid ligt iemand eruit, 0 = tot de dood
var skipped := false          # niemand kijkt: zo snel mogelijk uitrekenen, zonder beeld en geluid
var skip_budget := SKIP_BUDGET
var _flights: Array[Tween] = []   # voorwerpen die door de lucht vliegen in een overgeslagen gevecht
var alarm := false            # vanaf nu weten de verdedigers dat er wordt aangevallen
var _is_prepared := false     # de verdedigers staan klaar in formatie
var _is_entered := false      # de eerste aanvaller is binnen
var screen: Vector2           # zo groot is het beeld waarin gevochten wordt
var recording: BattleRecording = null   # van grote gevechten en de fight club, om later terug te kijken
var tactics := {}             # bende -> Tactic, leeg als er niets te kiezen viel zoals in de fight club
var _leaders := {}            # bende die dicht bij elkaar blijft -> om wie ze heen staat
var _quiet := 0.0             # zo lang raakte niemand iemand
var _intro_left := 0.0        # zo lang staat nog in beeld wat beide bendes van plan zijn
var perks := {}               # bende -> wat haar thuisbasis in dit gevecht doet, zie HomeRules.battle_perks
var killers := {}             # wie er sneuvelde -> door wie
var dons := {}                # bende -> haar Don, ook als die niet meevecht. Hij geeft na afloop commentaar
var _heat_wait := 0.0
var _start_health := {}       # bende -> hoeveel gezondheid ze samen hadden
var kill_tools := {}          # wie er sneuvelde -> waarmee: een wapen, "" voor blote handen of GameStats.OBJECT
var _ground: BattleGround
var _pieces: Array[Furniture] = []   # alle meubels van het begin, ook wat intussen is opgepakt
var _terrain: Array[Furniture] = []  # de heuvels en kuilen
var _dropped := 0             # zoveel voorwerpen lagen er al op de grond

var unit_scene: PackedScene = load("res://Unit.tscn")   # preload gaat mis, Unit verwijst ook naar Battle

## Wat er opgehaald moet worden om naar dit gevecht te kijken, zie Packs. members is bende -> personages
static func packs_for(members: Dictionary, place: String) -> Array:
	var packs := GangArena.packs_of(GangArena.fitting(place))
	for gang: Gang in members:
		for member: GangMember in members[gang]:
			packs.append_array(GrittyLook.packs_of(member, gang.type))
	return packs

func start_battle(attacker: Gang, defender: Gang, attackers: Array[GangMember], defenders: Array[GangMember], cover := 0.0, place := "",
		patients: Array[GangMember] = []) -> void:
	_cover = cover
	attacker_gang = attacker
	defender_gang = defender
	_attackers = attackers
	_defenders = defenders
	_patients = patients
	for m in attackers + defenders:
		_start_levels[m] = m.level
		_start_xp[m] = m.total_xp()
		_start_reputations[m] = m.reputation

	if attackers.size() + defenders.size() >= BIG_FIGHT or place == Building.FIGHT_CLUB:
		recording = BattleRecording.new()

	visible = not skipped
	screen = get_viewport_rect().size
	place = GangArena.fitting(place)
	if not skipped and not GangArena.packs_of(place).all(Packs.is_ready):
		place = GangArena.building_of(place)   # geen internet
	if GangArena.has(place):
		screen = GangArena.SCREEN
		_layout_damage = GangArena.damage(place, defenders.size())
		_fit_to_screen()
	var in_cage := place == Building.FIGHT_CLUB
	_build_arena(place)
	if not skipped:
		Engine.time_scale = speed * PACE   # animaties en vliegende voorwerpen gaan zo mee

	_unit_scale = _fitting_scale(maxi(attackers.size(), defenders.size()))
	if in_cage:
		_add_cage()
		_unit_scale = _cage_scale(attackers.size())
	else:
		if GangArena.has(place):
			_unit_scale = minf(_unit_scale, GangArena.FURNITURE_SCALE)
		else:
			_unit_scale = minf(_unit_scale, MAX_ROOM_SCALE) * (GRITTY_GROW if Style.is_gritty() else 1.0)
	_add_floor_layers()
	if in_cage:
		alarm = true
		_spawn_in_cage(attacker, attackers, true)
		_spawn_in_cage(defender, defenders, false)
	elif place in Outside.PLACES:
		alarm = true   # buiten zie je elkaar aankomen
		var field := Outside.create(place, Rect2(0, TOP + 20, screen.x, screen.y - STREET_BOTTOM - TOP - 20), _unit_scale)
		_ground.road = field.road
		_enter_room(field)
		_spawn_outside(field)
	else:
		_home_cover = clampf((NO_HOME_COVER - defenders.size()) * 0.01, 0, MAX_HOME_COVER)
		var area := Rect2(0, TOP + 20, screen.x, screen.y - STREET_HEIGHT - TOP - 20)
		while not GangArena.has(place) and _unit_scale > 0.3 and Room.most_beds(area, _unit_scale) < patients.size():
			_unit_scale -= 0.05   # iedere patiënt krijgt een bed
		_enter_room(Room.new(place, area, _unit_scale, patients.size()))
		_is_prepared = HomeArena.is_home(place)
		alarm = _is_prepared
		_spawn_in_room()
	if recording:
		_record_stage(place)
	# Wie eerder in de lijst staat, beweegt net iets eerder. Door elkaar is dat eerlijk voor beide kanten.
	units.shuffle()
	for unit in units:
		move_child(unit, -1)
	if not in_cage:
		_scatter_props(place)   # in de kooi vechten ze met blote vuisten

	_show_plans()
	if not skipped:
		_start_sound()
	print("Battle started: ", attacker.gang_name, " vs ", defender.gang_name)

func _start_sound() -> void:
	if cage:
		Sound.music("cage")
		Sound.ambience("crowd")
		Sound.play("bell")
		return
	# Je hoort het thema van je tegenstander. Vechten er twee anderen, dan dat van wie er woont.
	Sound.fight((attacker_gang if defender_gang.is_player else defender_gang).type)

## Laat de muziek meegaan met het gevecht: ze zwelt aan als er veel klappen zijn gevallen en het nog
## gelijk opgaat, en ook als een Don er slecht aan toe is
func _update_heat(delta: float) -> void:
	_heat_wait -= delta
	if _heat_wait > 0 or cage:
		return
	_heat_wait = HEAT_TIME
	if _start_health.is_empty():
		_start_health = {true: maxf(1, _health_of(_attackers)), false: maxf(1, _health_of(_defenders))}
	var att := _health_of(_attackers)
	var def := _health_of(_defenders)
	var lost: float = 1.0 - (att + def) / (_start_health[true] + _start_health[false])
	var even := minf(att, def) / maxf(1, maxf(att, def))
	var heat := smoothstep(0.1, 0.5, lost) * (0.35 + 0.65 * even)
	for m in _attackers + _defenders:
		if m.is_don and m.health > 0 and m.health < m.max_health * DON_IN_DANGER:
			heat = 1.0
	Sound.set_heat(heat)

func _health_of(members: Array[GangMember]) -> float:
	return members.reduce(func(sum, m): return sum + maxf(0, m.health), 0.0)

## Een opname kan op een ander scherm gemaakt zijn, en een GangArena heeft een vaste maat. Dan past het beeld
## zich aan, met zwarte randen.
func _fit_to_screen() -> void:
	var now := get_viewport_rect().size
	var by := minf(now.x / screen.x, now.y / screen.y)
	scale = Vector2.ONE * by
	position = (now - screen * by) / 2
	var bar := position / by + Vector2.ONE
	for rect: Rect2 in [Rect2(-bar.x, 0, bar.x, screen.y), Rect2(screen.x, 0, bar.x, screen.y),
			Rect2(0, -bar.y, screen.x, bar.y), Rect2(0, screen.y, screen.x, bar.y)]:
		if rect.size.x <= 2 or rect.size.y <= 2:
			continue
		var edge := ColorRect.new()
		edge.color = Color.BLACK
		edge.position = rect.position
		edge.size = rect.size
		edge.z_index = 10
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(edge)

## De vloer en muren, de teksten erboven en de knoppen
func _build_arena(place: String) -> void:
	var front := screen.y if place in Outside.PLACES or place == Building.FIGHT_CLUB else screen.y - STREET_HEIGHT
	_ground = BattleGround.new(screen, TOP - 70, front, place)
	add_child(_ground)
	if Style.is_gritty():
		shadows = FightShadows.new()
		add_child(shadows)
		if not skipped:
			effects = HitEffects.new()
			effects.z_index = 2
			add_child(effects)
	if GangArena.has(place) and not skipped:
		for layer in GangArena.light(place):
			add_child(layer)
	y_sort_enabled = true   # wie lager op het scherm staat, staat vooraan

	_title = Label.new()
	_title.text = _title_text()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(screen.x - title_space / scale.x, 60)
	_title.position = Vector2(0, 30)
	var title_size := 36   # lange namen worden iets kleiner geschreven
	while title_size > 20 and ThemeDB.fallback_font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > _title.size.x - 32:
		title_size -= 1
	_title.add_theme_font_size_override("font_size", title_size)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 8)
	_title.z_index = 2   # voor boomkronen, bouwlampen en de lampen van een GangArena langs
	add_child(_title)

	if _cover > 0:
		_cover_label = _make_summary_label("%s protects %s: %d%% less damage" % [
			"The home base" if HomeArena.is_home(place) else "Their home base nearby", defender_gang.name_with_the, roundi(_cover * 100)], Color("ffd76a"))
		_cover_label.position = Vector2(20, 82)
		_cover_label.size.x = screen.x - 40
		_cover_label.z_index = 2
		add_child(_cover_label)
		if GangArena.has(place):
			_shade(_cover_label)

	_tactic_label = _make_summary_label("", Color.WHITE)
	_tactic_label.position = Vector2(20, 114 if _cover > 0 else 82)
	_tactic_label.size.x = screen.x - 40
	_tactic_label.z_index = 2
	add_child(_tactic_label)

	_add_speed_bar()

## Van wie de naam in beeld staat, zie FightNames
func names_shown() -> String:
	return FightNames.fights

func _title_text() -> String:
	return attacker_gang.gang_name + "  vs  " + defender_gang.gang_name

func _add_cage() -> void:
	cage = Cage.new(screen)
	_ground.add_child(cage)
	add_child(cage.front())

func _add_floor_layers() -> void:
	blood = Blood.new(_ground.floor_rect(), _unit_scale)
	_ground.add_child(blood)
	debris = Debris.new(_ground.floor_rect(), _unit_scale)
	_ground.add_child(debris)
	if Style.is_gritty():
		blood.modulate = Color(0.62, 0.5, 0.52)   # donkerder, past bij het licht

func _rows(unit_scale: float) -> int:
	return maxi(1, int((screen.y - TOP - BOTTOM) / (CELL.y * unit_scale)))

func _fitting_scale(biggest_side: int) -> float:
	# Kleine groepen staan groot in beeld. Bij grote groepen worden de eenheden kleiner, zodat elke kant op zijn eigen helft past
	var unit_scale := 1.5
	while unit_scale > 0.3:
		var columns := ceilf(float(biggest_side) / _rows(unit_scale))
		if columns * CELL.x * unit_scale <= screen.x * 0.4:
			break
		unit_scale -= 0.05
	return unit_scale

func _cage_scale(count: int) -> float:
	var unit_scale := MAX_CAGE_SCALE
	while unit_scale > 0.3:
		var per_column := maxi(1, int(cage.rect.size.y * 0.8 / (CELL.y * unit_scale)))
		if ceilf(float(count) / per_column) * CELL.x * unit_scale <= cage.rect.size.x * 0.4:
			break
		unit_scale -= 0.05
	return unit_scale

## Van hoog naar laag in rang, en binnen een rang door elkaar. De hoogste begint het verst van de vijand.
func _by_rank(members: Array[GangMember]) -> Array[GangMember]:
	var sorted := members.duplicate()
	sorted.shuffle()
	sorted.sort_custom(func(a, b): return a.rank > b.rank)
	return sorted

## Beide kanten beginnen tegen hun eigen kant van de kooi, midden voor elkaar. De hoogste rangen staan
## achteraan, dus een groep staat altijd in minstens twee rijen.
func _spawn_in_cage(gang: Gang, members: Array[GangMember], is_attacker: bool) -> void:
	var cell := CELL * _unit_scale
	var per_column := maxi(1, int(cage.rect.size.y * 0.8 / cell.y))
	per_column = mini(per_column, ceili(members.size() / 2.0))
	members = _by_rank(members)
	var middle := cage.rect.get_center()
	for i in range(members.size()):
		var in_column := mini(per_column, members.size() - i / per_column * per_column)
		var x := cage.rect.size.x / 2 - cell.x * (i / per_column + 0.7)
		var y := (i % per_column - (in_column - 1) / 2.0) * cell.y
		_spawn_unit(members[i], gang, keep_inside(middle + Vector2(-x if is_attacker else x, y) - Vector2(0, Figure.FEET * _unit_scale)))

func _spawn_unit(member: GangMember, gang: Gang, place: Vector2) -> Unit:
	var unit: Unit = unit_scene.instantiate()
	unit.position = place
	unit.scale = Vector2.ONE * _unit_scale
	unit.number = units.size()
	add_child(unit)                  # eerst toevoegen
	unit.setup(member, gang, self)   # daarna setup
	unit.follow_ground(INF)
	units.append(unit)
	if recording:   # een kopie, want tijdens het gevecht verandert het personage
		recording.fighters.append({"member": member.to_save_data().duplicate(true), "attacks": gang == attacker_gang})
	return unit

func _enter_room(new_room: Room) -> void:
	room = new_room
	_pieces.assign(room.furniture)
	_place_furniture()

func _place_furniture() -> void:
	for piece in _pieces:
		if piece.is_terrain():   # hoort bij de vloer, onder het bloed en de scherven
			_terrain.append(piece)
			_ground.add_child(piece)
			_ground.move_child(piece, 0)
			continue
		add_child(piece)
		if piece.type in Furniture.LIGHTS:
			_ground.lamps.append(piece.footprint.get_center())

## Hoeveel hoger de grond hier is dan de gewone vloer, op het scherm. In een kuil is dat minder dan 0.
func height_at(place: Vector2) -> float:
	var height := 0.0
	for piece in _terrain:
		height += piece.height_at(place)
	return height

## De verdedigers staan los bij elkaar in het midden, de aanvallers komen allemaal van links of van rechts
func _spawn_outside(field: Outside) -> void:
	var to_middle := Vector2(0, Figure.FEET * _unit_scale)
	var attackers := _by_rank(_attackers)
	attackers.reverse()   # de laatste komt achteraan
	_outside = attackers.size()
	var starts := field.ways_in(attackers.size())
	# De hoogste rangen van de verdedigers staan aan de kant waar geen aanvallers komen
	var defenders := _by_rank(_defenders)
	var places := field.around_middle(defenders.size(), starts.map(func(start): return start.place))
	for i in range(defenders.size()):
		_spawn_unit(defenders[i], defender_gang, places[i] - to_middle)
	if uses(attacker_gang, Tactic.SURROUND):
		# De helft komt van de andere kant
		for i in range(1, starts.size(), 2):
			var start := starts[i]
			start.way = -start.way
			start.place.x = field.floor_rect.get_center().x * 2 - start.place.x
	for i in range(attackers.size()):
		_spawn_unit(attackers[i], attacker_gang, starts[i].place - to_middle).wait_outside(starts[i].way)

## Om en om, zodat beide groepen even sterk zijn
func _every_other(members: Array[GangMember]) -> Array[GangMember]:
	var half: Array[GangMember] = []
	for i in range(1, members.size(), 2):
		half.append(members[i])
	return half

func _spawn_in_room() -> void:
	var to_middle := Vector2(0, Figure.FEET * _unit_scale)   # van de voeten naar het midden
	var beds := room.beds_in_reach(Unit.ATTACK_RANGE * 0.8 * _unit_scale)
	var in_bed: Array[GangMember] = _patients.slice(0, beds.size())
	for i in range(in_bed.size()):
		var bed: Vector2 = beds[i].place
		var is_weak := in_bed[i].health_ratio() < PATIENT_FIGHTS_FROM
		# Een klein stukje naar voren, anders kan hij achter het bed getekend worden
		_spawn_unit(in_bed[i], defender_gang, bed - to_middle + Vector2(0, 1)).lie_in_bed(room.nearest_free(bed), is_weak, randf_range(0.1, SURPRISE_TIME))
	# De hoogste rangen zitten het verst van de ingang, en komen als aanvaller als laatste binnen
	var defenders := _by_rank(_defenders.filter(func(m): return m not in in_bed))
	if _is_prepared:
		var ranks := room.in_formation(defenders.size())
		for i in range(defenders.size()):
			_spawn_unit(defenders[i], defender_gang, ranks[i] - to_middle)
	else:
		# In een café staat er altijd iemand achter de bar, maar niet de hoogste in rang
		var bar := room.behind_bar(mini(defenders.size() / 3, MAX_BARTENDERS))
		var spots := room.in_groups(defenders.size() - bar.size())
		for place in bar:
			spots.append({"place": place, "middle": place})
		for i in range(defenders.size()):
			_spawn_unit(defenders[i], defender_gang, spots[i].place - to_middle).relax(randf_range(0.1, SURPRISE_TIME), spots[i].middle.x)
	var attackers := _by_rank(_attackers)
	attackers.reverse()
	_outside = attackers.size()
	if uses(attacker_gang, Tactic.SURROUND):
		var around := _every_other(attackers)
		attackers = attackers.filter(func(m): return m not in around)
		var ways := room.side_way_in(around.size())
		for i in range(around.size()):
			_spawn_unit(around[i], attacker_gang, ways[i].place - to_middle).wait_outside(ways[i].way)
	var places := room.queue_outside(attackers.size(), screen.y)
	for i in range(attackers.size()):
		_spawn_unit(attackers[i], attacker_gang, places[i] - to_middle).wait_outside()

## Hoe iemand ligt in het bed dat hier staat, zie GangPiece.beds. Leeg voor een gewoon bed.
func bed_look(feet: Vector2) -> Dictionary:
	var best := {}
	var nearest := INF
	for piece in get_children():
		if piece is Furniture:
			for bed in piece.beds():
				var away := feet.distance_squared_to(bed.place)
				if away < nearest:
					nearest = away
					best = bed.look
	return best

## Er komt een aanvaller binnen. Bij de eerste gaat het alarm.
func has_entered(by: Unit) -> void:
	_outside -= 1
	if not _is_entered and not room.is_outside:
		_is_entered = true
		alarm = true
		play_sound("door")
		by.shout("This is our place now!")

## Er is iemand gevallen. Sommige bendes slaan dan terug, zie GangType.
func call_for_revenge(fallen: Unit) -> void:
	if revenge(fallen.gang) <= 0:
		return
	for u in units:
		if is_instance_valid(u) and u.is_alive and u.gang == fallen.gang:
			u.seek_revenge(fallen)

## Wat een onderdeel van de thuisbasis deze bende in dit gevecht geeft, 0 = niets
func perk(gang: Gang, effect: String) -> float:
	return perks.get(gang, {}).get(effect, 0.0)

## Wat dit lid op de thuisbasis meekreeg voor zijn volgende gevecht. In de kooi telt dat niet.
func boost(member: GangMember, effect: String) -> float:
	return 0.0 if cage else member.boost.get(effect, 0.0)

## Zoveel harder slaat iemand van deze bende die een vriend zag vallen
func revenge(gang: Gang) -> float:
	return maxf(GangType.revenge(gang.type), perk(gang, "vendetta"))

func revenge_time(gang: Gang) -> float:
	return HomeBase.VENDETTA_TIME if perk(gang, "vendetta") > 0 else GangType.REVENGE_TIME

## Welk deel van de schade bij deze bende aankomt
func damage_factor(gang: Gang) -> float:
	if gang != defender_gang:
		return 1.0
	return (1.0 - _cover) * (1.0 - _home_cover) * _layout_damage

## In grote gevechten bewegen de figuurtjes in minder tekeningen per seconde (24 tot 12),
## zodat het op een telefoon soepel blijft lopen
func figure_frame_time() -> float:
	if Style.is_gritty():
		return 1.0 / 240   # een plaatje tekenen kost weinig, dus gewoon elk beeld
	var count := clampf(_attackers.size() + _defenders.size(), 10, 30)
	return 1.0 / remap(count, 10, 30, 24, 12)

## Waar een eenheid uitkomt na deze stap: binnen het scherm en niet door meubels heen
func step(from: Vector2, to: Vector2) -> Vector2:
	if room == null:
		return keep_inside(to)
	var feet := Vector2(0, Figure.FEET * _unit_scale)
	return room.step(from + feet, to + feet) - feet

## Of je in een rechte lijn van de ene naar de andere plek op de vloer kunt lopen
func can_walk(from: Vector2, to: Vector2) -> bool:
	if room:
		return room.floor_rect.has_point(to) and room.is_clear(from, to)
	var feet := Vector2(0, Figure.FEET * _unit_scale)
	return keep_inside(to - feet).is_equal_approx(to - feet)

## Houdt een eenheid binnen het scherm
func keep_inside(pos: Vector2) -> Vector2:
	if cage:
		var feet := Vector2(0, Figure.FEET * _unit_scale)
		return cage.clamp_inside(pos + feet) - feet
	return pos.clamp(Vector2(30, TOP), Vector2(screen.x - 30, screen.y - BOTTOM))

# ---------- Opname ----------

## Schrijft op waar en door wie er gevochten wordt. De meubels staan er dan al, de voorwerpen nog niet.
func _record_stage(place: String) -> void:
	recording.stage = {
		"screen": screen, "place": place, "scale": _unit_scale, "cover": _cover, "knockout": knockout, "road": _ground.road,
		"gangs": [attacker_gang, defender_gang].map(func(g): return {"name": g.gang_name, "type": g.type, "color": g.color}),
	}
	recording.furniture = _pieces.map(func(piece): return piece.to_record())

## Schrijft op dat er iets te zien of te horen is, voor wie het gevecht later terugkijkt
func note(event: BattleRecording.Event, values: Array) -> void:
	if recording:
		recording.add(event, values)

func play_sound(sound: String, pitch := 1.0) -> void:
	Sound.play(sound, pitch)
	note(BattleRecording.Event.SOUND, [sound, pitch])

func play_hit(object: String) -> void:
	Sound.hit(object)
	note(BattleRecording.Event.HIT_SOUND, [object])

# ---------- Snelheid ----------

func _add_speed_bar() -> void:
	_speed_bar = HBoxContainer.new()
	_speed_bar.add_theme_constant_override("separation", 6)
	_speed_bar.z_index = 3
	_speed_bar.process_mode = Node.PROCESS_MODE_ALWAYS   # de knoppen werken ook als de rest stilstaat
	_pause_button = _make_text_button("Pause", 100, _toggle_pause)
	_speed_bar.add_child(_pause_button)
	_speed_bar.add_child(_make_sound_button())
	var group := ButtonGroup.new()
	for value in SPEEDS:
		var button := Button.new()
		button.text = ("%.1f" % value).trim_suffix(".0") + "x"
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = value == speed
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = SPEED_BUTTON
		button.add_theme_font_size_override("font_size", 26)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var chosen: bool = state.ends_with("pressed")
			button.add_theme_stylebox_override(state, _button_style(chosen))
			button.add_theme_color_override("font_%scolor" % ("" if state == "normal" else state + "_"), Figure.INK if chosen else Color.WHITE)
		button.pressed.connect(_set_speed.bind(value))
		_speed_bar.add_child(button)
	add_child(_speed_bar)
	_place_speed_bar()

func _place_speed_bar() -> void:
	var bar := _speed_bar.get_combined_minimum_size()
	_speed_bar.position = screen - bar - Vector2(8, 10)   # in de hoek, het midden blijft vrij

## Zet een knop met tekst links van de andere knoppen
func _add_text_button(text: String, width: float, action: Callable) -> void:
	var button := _make_text_button(text, width, action)
	_speed_bar.add_child(button)
	_speed_bar.move_child(button, 0)
	_place_speed_bar()

func _make_text_button(text: String, width: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, SPEED_BUTTON.y)
	button.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _button_style(false))
	button.pressed.connect(action)
	return button

## Zet alles in de arena stil, of laat het weer verder gaan
func _toggle_pause() -> void:
	var pausing := process_mode != Node.PROCESS_MODE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED if pausing else Node.PROCESS_MODE_INHERIT
	_pause_button.text = "Play" if pausing else "Pause"

func _button_style(chosen: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("ffd76a") if chosen else Color("2b2838")
	style.border_color = Figure.INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	return style

## Zet al het geluid aan of uit. Muziek en effecten apart regel je in het menu.
func _make_sound_button() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = SPEED_BUTTON
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _button_style(false))
	button.draw.connect(func():
		var middle := SPEED_BUTTON / 2 - Vector2(6, 0)
		var color := Color(0.6, 0.6, 0.66) if Sound.muted else Color.WHITE
		button.draw_colored_polygon(PackedVector2Array([Vector2(-14, -6), Vector2(-7, -6), Vector2(3, -15),
			Vector2(3, 15), Vector2(-7, 6), Vector2(-14, 6)].map(func(p): return middle + p)), color)
		if Sound.muted:
			button.draw_line(middle + Vector2(10, -7), middle + Vector2(24, 7), color, 4)
			button.draw_line(middle + Vector2(24, -7), middle + Vector2(10, 7), color, 4)
		else:
			for radius in [10.0, 18.0]:
				button.draw_arc(middle + Vector2(4, 0), radius, -0.9, 0.9, 12, color, 4))
	button.pressed.connect(func():
		Sound.set_volumes(Sound.music_volume, Sound.effects_volume, not Sound.muted)
		button.queue_redraw())
	return button

func _set_speed(value: float) -> void:
	speed = value
	Engine.time_scale = value * PACE

func _exit_tree() -> void:
	Engine.time_scale = 1.0   # de kaart loopt altijd op gewone snelheid

# ---------- Voorwerpen ----------

## Voorwerpen die bij de plek passen, overal op de vloer
func _scatter_props(place: String) -> void:
	var pairs := clampi((_attackers.size() + _defenders.size()) / 8, 1, MAX_PROP_PAIRS)
	var kinds := Prop.kinds_at(place)
	var first := randi()
	_offer_furniture()
	# Buiten staat er weinig op de meubels, dus daar slingert er meer rond
	for i in range(pairs * (3 if room.is_outside else 2)):
		drop_prop(Prop.new(kinds[(first + i) % kinds.size()]), room.random_spot())

## Krukken, stoelen en wat er op de tafels en achter de bar staat, kan iemand ook pakken. Daarvoor ligt
## er een onzichtbaar voorwerp op de plek waar je erbij kunt. Het meubel tekent het zelf.
func _offer_furniture() -> void:
	for piece in room.furniture:
		if Furniture.LOOSE.has(piece.type):
			_offer(Prop.new(Furniture.LOOSE[piece.type]), piece, piece.footprint.get_center())
		var behind := randf() < 0.5
		for item in piece.stock:
			var prop := Prop.new(item.type)
			prop.spot = item.x
			_offer(prop, piece, piece.reach_from(item.x, behind))
			behind = not behind

func _offer(prop: Prop, piece: Furniture, place: Vector2) -> void:
	var spot := room.nearest_free(place)
	if spot.distance_to(place) > REACH * _unit_scale:
		prop.free()   # hier kan niemand bij
		return
	prop.home = piece
	drop_prop(prop, spot)
	prop.hide()

func drop_prop(prop: Prop, place: Vector2) -> void:
	prop.position = place
	prop.scale = Vector2.ONE * _unit_scale
	prop.claimed_by = null
	prop.lift = height_at(place) / _unit_scale
	add_child(prop)
	props.append(prop)
	_dropped += 1
	prop.number = _dropped
	if prop.home == null:
		note(BattleRecording.Event.DROP, [prop.number, prop.type, place])

## Haalt een voorwerp van de grond. Wie het pakt, bewaart het zelf.
func take_prop(prop: Prop) -> void:
	props.erase(prop)
	remove_child(prop)
	if prop.home == null:
		note(BattleRecording.Event.TAKE, [prop.number])
		return
	_use_up(prop.home, prop.type, prop.spot)
	prop.home = null
	prop.show()

## Iemand pakt dit voorwerp van een meubel, of het hele meubel
func _use_up(piece: Furniture, type: String, spot: float) -> void:
	note(BattleRecording.Event.UNSTOCK, [_pieces.find(piece), type, spot])
	if Furniture.LOOSE.has(piece.type):
		if room:
			room.remove(piece)
		_pieces[_pieces.find(piece)] = null   # de andere houden hun nummer
		piece.queue_free()
	else:
		piece.take(type, spot)

func throw_prop(prop: Prop, from: Unit, target: Unit) -> void:
	note(BattleRecording.Event.THROW, [prop.type, from.number, target.number])
	var start := from.position
	fly_prop(prop, start - Vector2(0, from.height), target, func(landing: Vector2):
		if is_instance_valid(from) and is_instance_valid(target) and target.is_alive and not _finished:
			play_hit(prop.type)
			from.hit_with_throw(target, Prop.INFO[prop.type].throw, start)
		prop.rotation = 0
		prop.z_index = 0
		remove_child(prop)
		var left := wear_out(prop, landing)
		if left:
			drop_near(left, landing))

## Laat een voorwerp met een boog naar iemand toe vliegen. on_landing krijgt de plek op de vloer.
func fly_prop(prop: Prop, start: Vector2, target: Unit, on_landing: Callable) -> void:
	add_child(prop)
	prop.scale = Vector2.ONE * _unit_scale
	prop.z_index = 2
	prop.lift = 0
	var flight := clampf(start.distance_to(target.position) / THROW_SPEED, 0.15, 0.8)
	var landing := [target.feet()]   # het doel kan onderweg verdwijnen
	var tween := prop.create_tween()
	tween.tween_method(func(f: float):
		if is_instance_valid(target):
			var place := start.lerp(target.position - Vector2(0, target.height), f)
			prop.position = place + Vector2(0, -sin(f * PI) * 50 * _unit_scale)
			landing[0] = target.feet()
		prop.rotation = f * TAU * 1.5, 0.0, 1.0, flight)
	if skipped:
		tween.pause()   # _step laat hem met het gevecht meelopen
		_flights.append(tween)
	tween.tween_callback(func(): on_landing.call(landing[0]))

## Een voorwerp heeft een klap of worp achter de rug. Geeft terug wat er nog van over is: hetzelfde
## voorwerp, een stuk ervan, of null. Het voorwerp mag dan niet meer in de scène hangen.
func wear_out(prop: Prop, place: Vector2) -> Prop:
	prop.hits_left -= 1
	if prop.hits_left > 0:
		return prop
	var info: Dictionary = Prop.INFO[prop.type]
	prop.queue_free()
	if info.has("shards"):
		show_break(place, info.shards)
	if info.has("leaves") and randf() < info.leaves[1]:
		return Prop.new(info.leaves[0])
	return null

func show_break(place: Vector2, color: Color) -> void:
	note(BattleRecording.Event.BREAK, [place, color])
	Sound.play("smash")
	debris.burst(place - Vector2(0, height_at(place)), color)

## Een plek vlak naast deze, waar iemand bij kan
func _near_on_floor(place: Vector2) -> Vector2:
	place += Vector2(randf_range(-30, 30), randf_range(-14, 14)) * _unit_scale
	if room:
		return room.nearest_free(place)
	var feet := Vector2(0, Figure.FEET * _unit_scale)
	return keep_inside(place - feet) + feet

## Laat iets naast iemand op de grond vallen
func drop_near(prop: Prop, place: Vector2) -> void:
	drop_prop(prop, _near_on_floor(place))

# ---------- Tactiek ----------

func uses(gang: Gang, tactic: int) -> bool:
	return tactics.get(gang, Tactic.NONE) == tactic

## Om wie deze bende heen blijft staan, of null als ze gewoon vecht
func leader_of(gang: Gang) -> Unit:
	var leader: Unit = _leaders.get(gang)
	return leader if is_instance_valid(leader) and leader.is_alive else null

## Vertelt wat beide bendes van plan zijn
func _show_plans() -> void:
	var plans := []
	for gang in [attacker_gang, defender_gang]:
		if tactics.has(gang):
			plans.append(Tactic.NEWS[tactics[gang]] % gang.gang_name)
	if not plans.is_empty():
		show_tactic(".  ".join(plans) + ".")
		_intro_left = INTRO_TIME

## Zet iedereen van deze bende op een eigen plek rond de Don, of rond de hoogste in rang als die er niet is.
## Valt hij, zijn ze nog maar met een paar of gebeurt er te lang niets, dan vecht iedereen weer gewoon.
func _form_ring(gang: Gang) -> void:
	var own: Array[Unit] = []
	var enemies := Vector2.ZERO
	var count := 0
	for u in units:
		if not u.inside or u.in_bed:
			continue
		if u.gang == gang:
			own.append(u)
		else:
			enemies += u.feet()
			count += 1
	if not _leaders.has(gang):
		if own.is_empty() or is_coming_in(gang):
			return
		_leaders[gang] = own.reduce(func(a, b): return b if b.member.rank > a.member.rank else a)
	var leader := leader_of(gang)
	if leader == null or own.size() < Tactic.LEAST[Tactic.PROTECT] or _quiet > QUIET_TIME:
		tactics.erase(gang)
		_leaders.erase(gang)
		return
	if count == 0:
		return
	own.erase(leader)
	# Wie waar staat gaat op volgorde, zodat ze elkaar niet kruisen
	var middle := leader.feet()
	var facing := middle.direction_to(enemies / count).angle()
	var angles := {}
	for u in own:
		angles[u] = wrapf((u.feet() - middle).angle() - facing, -PI, PI)
	own.sort_custom(func(a, b): return angles[a] < angles[b])
	var radius := ring_size(own.size())
	for i in range(own.size()):
		own[i].guard_spot = _walkable(middle + Vector2.from_angle(facing + TAU * ((i + 0.5) / own.size() - 0.5)) * radius)

func ring_size(count: int) -> float:
	return maxf(RING_NEAR, count * RING_GAP / TAU) * _unit_scale

func is_holding(gang: Gang) -> bool:
	return gang == _holding

## Zoveel vrienden wil iemand in de minderheid om zich heen
func friends_wanted() -> int:
	return Unit.FEW_FRIENDS * (2 if _is_losing else 1)

## De kant op waar deze bende vandaan kwam. In een gebouw is dat de ingang of juist achterin.
func home_direction(gang: Gang) -> Vector2:
	if room:
		return Vector2.DOWN if gang == attacker_gang else Vector2.UP
	return Vector2.LEFT if gang == attacker_gang else Vector2.RIGHT

## Of de aanvallers met te veel zijn om samen door de deur te gaan
func comes_as_crowd() -> bool:
	return not room.is_outside and _attackers.size() > Room.CROWD

## Zolang een groot deel van de aanvallers nog buiten is, wachten de eersten bij de deur op de rest
func waits_for_others(gang: Gang) -> bool:
	return not uses(gang, Tactic.STORM) and is_coming_in(gang)

## Of er nog veel aanvallers door de deur moeten
func is_coming_in(gang: Gang) -> bool:
	return not (room and room.is_outside) and gang == attacker_gang and _outside > _attackers.size() * WAIT_UNTIL_INSIDE

## Wie klaarstaat in formatie, blijft staan tot er genoeg aanvallers binnen zijn
func holds_formation(gang: Gang) -> bool:
	return _is_prepared and gang == defender_gang and _outside > _attackers.size() * FORMATION_UNTIL

func may_shout() -> bool:
	if _shout_wait > 0:
		return false
	_shout_wait = SHOUT_PAUSE
	return true

func _update_tactics() -> void:
	for gang in [attacker_gang, defender_gang]:
		if uses(gang, Tactic.PROTECT):
			_form_ring(gang)
	var sides := {attacker_gang: 0, defender_gang: 0}
	var resting := 0   # wie nog op bed ligt, telt niet mee
	for u in units:
		if u.in_bed:
			resting += 1
		else:
			sides[u.gang] += 1
	var smallest := attacker_gang if sides[attacker_gang] < sides[defender_gang] else defender_gang
	var biggest := defender_gang if smallest == attacker_gang else attacker_gang
	var ratio: float = float(sides[smallest]) / sides[biggest]
	if _holding != null and (_holding != smallest or ratio > CHARGE_ABOVE):
		_holding = null
		_is_losing = false
		_stop_surrounding()
		show_tactic("")
	if _holding == null and ratio <= HOLD_BELOW:
		_holding = smallest
		_is_losing = false
		_stop_surrounding()
		if _intro_left <= 0:
			_warn_outnumbered()
	if _holding == null:
		for gang in [attacker_gang, defender_gang]:
			if uses(gang, Tactic.SURROUND) and not is_coming_in(attacker_gang):
				_surround(gang)
	if _holding != null:
		var started := _attackers.size() if _holding == attacker_gang else _defenders.size() - resting
		if not _is_losing and sides[_holding] > 1 and sides[_holding] <= started * LOSING_BELOW:
			show_tactic("%s: stick together!" % _holding.gang_name, _tactic_color())
			_is_losing = true
			_call_together()
		_surround(biggest)

func _warn_outnumbered() -> void:
	show_tactic("Outnumbered! %s: watch out!" % _holding.gang_name, _tactic_color())

func _tactic_color() -> Color:
	return _holding.color.lightened(0.45)

func show_tactic(text: String, color := Color.WHITE) -> void:
	note(BattleRecording.Event.TACTIC, [text, color])
	_tactic_label.text = text
	_tactic_label.add_theme_color_override("font_color", color)

func _stop_surrounding(gang: Gang = null) -> void:
	for u in units:
		if gang == null or u.gang == gang:
			u.flank = Vector2.INF

## De Don of anders wie de meeste aura heeft, roept de rest bij elkaar
func _call_together() -> void:
	var leader: Unit = null
	for u in units:
		if u.gang == _holding and not u.in_bed and (leader == null or u.member.is_don or (not leader.member.is_don and u.member.aura > leader.member.aura)):
			leader = u
	leader.shout("Stick together!")

## Deze bende verdeelt zich in een kring om de vijanden. Iedereen krijgt een eigen kant,
## in dezelfde volgorde als ze nu staan, zodat ze elkaar niet kruisen.
func _surround(gang: Gang) -> void:
	var center := Vector2.ZERO
	var enemies: Array[Unit] = []
	var hunters: Array[Unit] = []
	for u in units:
		if not u.inside or u.in_bed:
			continue
		if u.gang != gang:
			enemies.append(u)
			center += u.feet()
		else:
			hunters.append(u)
	if enemies.is_empty() or hunters.size() < 2:
		_stop_surrounding(gang)
		return
	center /= enemies.size()
	var ring := 0.0
	for u in enemies:
		ring += u.feet().distance_to(center) / enemies.size()
	ring = minf(ring + RING_SPACE * _unit_scale, MAX_RING * _unit_scale)

	var angles := {}
	for u in hunters:
		angles[u] = (u.feet() - center).angle()
	# De telling begint in het grootste gat, dus tegenover de plek waar de meesten staan
	hunters.sort_custom(func(a, b): return angles[a] < angles[b])
	var first := 0
	var widest := 0.0
	for i in range(hunters.size()):
		var gap := fposmod(angles[hunters[i]] - angles[hunters[i - 1]], TAU)
		if gap > widest:
			widest = gap
			first = i
	var start: float = angles[hunters[first]]
	var share := TAU / hunters.size()
	var middle := 0.0
	var turned := PackedFloat32Array()
	for i in range(hunters.size()):
		turned.append(fposmod(angles[hunters[(first + i) % hunters.size()]] - start, TAU))
		middle += (turned[i] - i * share) / hunters.size()
	for i in range(hunters.size()):
		var u := hunters[(first + i) % hunters.size()]
		var to_go := middle + i * share - turned[i]
		u.flank = Vector2.INF
		if absf(to_go) < CLOSE_ENOUGH or u.feet().distance_to(center) < ring * 0.5:
			continue
		var place := _walkable(center + Vector2.from_angle(angles[u] + clampf(to_go, -FLANK_TURN, FLANK_TURN)) * ring)
		if u.feet().distance_to(place) > 40 * _unit_scale:
			u.flank = place

## De dichtstbijzijnde plek waar iemand kan staan
func _walkable(place: Vector2) -> Vector2:
	if room:
		return room.nearest_free(place)
	var feet := Vector2(0, Figure.FEET * _unit_scale)
	return keep_inside(place - feet) + feet

func _process(delta: float) -> void:
	if room:
		room.new_frame()
	if skipped:
		_run_unseen()
		return
	_update_heat(delta / Engine.time_scale)
	delta = minf(delta, MAX_STEP * MAX_STEPS)   # delta is al versneld
	var steps := ceili(delta / MAX_STEP)
	for i in range(steps):
		if _finished:
			return
		_step(delta / steps)

## Rekent door zolang er in dit beeld tijd voor is. De stapjes en dus de kansen zijn dezelfde als in
## een gevecht dat je wel ziet.
func _run_unseen() -> void:
	var until := Time.get_ticks_msec() + skip_budget
	Sound.skipping = true
	while not _finished and Time.get_ticks_msec() < until:
		if room:
			room.new_frame()
		_step(MAX_STEP)
	Sound.skipping = false

func _step(delta: float) -> void:
	if recording:
		recording.advance(units, delta)
	_shout_wait -= delta
	_tactics_wait -= delta
	_quiet += delta
	if _intro_left > 0:
		_intro_left -= delta
		if _intro_left <= 0:
			if _holding == null:
				show_tactic("")
			elif not _is_losing:
				_warn_outnumbered()
	if _somebody_fell():
		units = units.filter(func(u): return is_instance_valid(u) and u.is_alive)
	if _is_decided():
		_end_battle()
		return
	if not _flights.is_empty():
		_flights = _flights.filter(func(tween): return tween.custom_step(delta))
	if alarm and _tactics_wait <= 0:
		_tactics_wait = TACTICS_TIME
		_update_tactics()
	for unit in units:
		unit.step(delta)

# Deze drie worden bij elk stapje aangeroepen, dus ze maken geen nieuwe lijsten

func _is_decided() -> bool:
	return not _anyone_left(_attackers) or not _anyone_left(_defenders)

func _somebody_fell() -> bool:
	for u in units:
		if not is_instance_valid(u) or not u.is_alive:
			return true
	return false

func _anyone_left(members: Array[GangMember]) -> bool:
	for m in members:
		if m.health > limit_of(m):
			return true
	return false

## Met zo weinig levenspunten ligt iemand eruit
func limit_of(member: GangMember) -> int:
	return ceili(member.max_health * knockout) if knockout > 0 else 0

func _survivors(members: Array[GangMember]) -> Array[GangMember]:
	return members.filter(func(m): return m.health > limit_of(m))

## Hoeveel ervaring dit gevecht een bende oplevert vergeleken met gelijke aantallen
func xp_factor(gang: Gang) -> float:
	var own := _attackers.size() if gang == attacker_gang else _defenders.size()
	return GangMember.xp_factor(own, _attackers.size() + _defenders.size() - own, knockout == 0)

func count_damage(from: GangMember, to: GangMember, amount: int) -> void:
	_quiet = 0
	_damage_dealt[from] = _damage_dealt.get(from, 0) + amount
	_damage_taken[to] = _damage_taken.get(to, 0) + amount

## Hoeveel schade deze personages samen uitdeelden
func damage_by(members: Array[GangMember]) -> int:
	return members.reduce(func(sum, m): return sum + _damage_dealt.get(m, 0), 0)

## Iedereen die nog leeft leert van het gevecht, ook wie verloor of niemand versloeg
func _share_xp() -> void:
	for gang in [attacker_gang, defender_gang]:
		var factor := xp_factor(gang)
		var own := _attackers if gang == attacker_gang else _defenders
		if own.size() * 2 < _attackers.size() + _defenders.size():
			factor *= 1.0 + perk(gang, "underdog_xp")
		for m in own:
			if m.health > 0:
				m.finish_fight(_damage_dealt.get(m, 0), _damage_taken.get(m, 0), factor)

func _end_battle() -> void:
	_finished = true   # zorgt dat het einde maar één keer gebeurt
	Engine.time_scale = 1.0   # de uitslag moet leesbaar blijven
	_speed_bar.hide()
	var att_rem := _survivors(_attackers)
	var def_rem := _survivors(_defenders)
	var winner := attacker_gang if not att_rem.is_empty() else defender_gang
	_standing = att_rem + def_rem

	_turncoat = _pick_turncoat(winner)
	if _turncoat:
		_turncoat.health = maxi(1, roundi(_turncoat.max_health * TURNCOAT_HEALTH))
		_turncoat.has_moved = true
		_turncoat.turned_from = (defender_gang if winner == attacker_gang else attacker_gang).type
		(att_rem if winner == attacker_gang else def_rem).append(_turncoat)

	if recording:
		recording.add_frame(units)
		recording.stage.attacker_won = winner == attacker_gang
	_share_xp()   # na de opname, want een nieuw level verandert de levenspunten

	print("Winner: ", winner.gang_name)
	if skipped:
		Sound.skipping = false   # de kaart gaat meteen verder en mag wel geluid maken
		battle_finished.emit(winner, att_rem, def_rem)
		queue_free()
		return
	if cage:
		Sound.play("bell_end")
		Sound.play("cheer")
	if attacker_gang.is_player or defender_gang.is_player:
		Sound.music("")
		Sound.play("win" if winner.is_player else "lose")
	_title.text = "Winner: " + winner.gang_name

	# Overgebleven eenheden laten stoppen met vechten en uitdagen
	for u in units:
		u.celebrate()

	if _cover_label:
		_cover_label.hide()   # hier komt de samenvatting
	_tactic_label.hide()
	var has_news := _show_summary()
	if _show_quotes(winner):
		await _wait_or_click(QUOTE_TIME)
	else:
		await get_tree().create_timer(3.0 if has_news else 2.0).timeout
	Sound.ambience("")
	Sound.city()
	battle_finished.emit(winner, att_rem, def_rem)
	queue_free()

## Wat de Dons ervan vinden, alleen bij een gevecht van de speler. Wie viel of geen Don heeft, zwijgt.
## Geeft terug of er iemand iets zei.
func _show_quotes(winner: Gang) -> bool:
	if not attacker_gang.is_player and not defender_gang.is_player:
		return false
	var quotes: Array[DonQuote] = []
	for gang: Gang in [attacker_gang, defender_gang]:
		var don: GangMember = dons.get(gang)
		if don == null or don.health <= 0 or gang.is_rogue or gang.type not in GangType.INFO:
			continue
		var moment := "win" if gang == winner else "betrayed" if _turncoat else "lose"
		quotes.append(DonQuote.new(don, gang, moment, gang == defender_gang))
	DonQuote.place(quotes, screen)
	for quote in quotes:
		add_child(quote)
	return not quotes.is_empty()

## Wacht zoveel seconden, of tot de speler klikt of een toets indrukt
func _wait_or_click(seconds: float) -> void:
	var until := Time.get_ticks_msec() + seconds * 1000
	var clicked := false
	while Time.get_ticks_msec() < until and not clicked:
		await get_tree().process_frame
		var pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_ENTER)
		clicked = pressed and Time.get_ticks_msec() > until - seconds * 1000 + 700   # niet door een klik van tijdens het gevecht

## Wie van de verliezers bij de winnaar gaat horen, of null. Alleen een Runner of Soldier doet dat.
func _pick_turncoat(winner: Gang) -> GangMember:
	var loser := defender_gang if winner == attacker_gang else attacker_gang
	if winner.is_rogue:
		return null   # bij een bende die niet meer bestaat, sluit niemand zich aan
	if cage or randf() >= GangType.defect_chance(loser.type) * (1.0 - perk(loser, "loyalty_gifts")):
		return null
	var losers := _defenders if winner == attacker_gang else _attackers
	var willing := losers.filter(func(m): return not m.is_hired and m.rank < GangMember.Rank.CAPO)
	return null if willing.is_empty() else willing.pick_random()

## Laat zien wie de speler voorgoed kwijt is en wie er een level steeg.
## Geeft terug of er iets te melden was.
func _show_summary() -> bool:
	if not attacker_gang.is_player and not defender_gang.is_player:
		return false
	var own := (_attackers if attacker_gang.is_player else _defenders).filter(func(m): return not m.is_hired)
	var fallen := own.filter(func(m): return m.health <= 0)
	var risen := own.filter(func(m): return m.health > 0 and m != _turncoat and m.level > _start_levels[m])

	var box := VBoxContainer.new()
	box.position = Vector2(20, 82)
	box.size.x = screen.x - 40
	box.z_index = 3
	add_child(box)
	if not fallen.is_empty():
		box.add_child(_make_summary_label("Fallen: " + _names_of(fallen, own), Color(1, 0.6, 0.55)))
	var beaten := own.filter(func(m): return m.health > 0 and m not in _standing) if knockout > 0 else []
	if not beaten.is_empty():
		box.add_child(_make_summary_label("Knocked out: " + _names_of(beaten, own), Color(1, 0.6, 0.55)))
	if not risen.is_empty():
		var names := risen.map(func(m): return "%s (%d)" % [m.short_name, m.level])
		box.add_child(_make_summary_label("Leveled up: " + ", ".join(names), Color("ffd76a")))
	if _turncoat:
		box.add_child(_make_summary_label("%s joins the winner!" % _turncoat.short_name if _turncoat in own
			else "%s switches sides and joins you!" % _turncoat.short_name, Color("ffd76a")))
	var famous := own.filter(func(m): return m in _standing and m.reputation > _start_reputations[m])
	if not famous.is_empty():
		var names := famous.map(func(m): return "%s (%s)" % [m.short_name, m.reputation_title])
		box.add_child(_make_summary_label("New reputation: " + ", ".join(names), Color("ffd76a")))
	var enemy := defender_gang if attacker_gang.is_player else attacker_gang
	var enemies := _defenders if attacker_gang.is_player else _attackers
	if enemies.any(func(m): return m.is_don and m.health <= 0):
		box.add_child(_make_summary_label("The Don of %s has fallen!" % enemy.name_with_the, Color.WHITE))
	var has_news := box.get_child_count() > 0
	var learned := own.filter(func(m): return m.health > 0 and m != _turncoat and m.total_xp() > _start_xp[m])
	if not learned.is_empty():
		box.add_child(_make_summary_label(_xp_text(learned), Color.WHITE))
	if cage:   # anders valt de tekst weg tegen het publiek
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.08, 0.06, 0.1, 0.8)
		for label in box.get_children():
			label.add_theme_stylebox_override("normal", back)
	return has_news

## Hoeveel ervaring het gevecht opleverde, en wie het meeste leerde
func _xp_text(members: Array) -> String:
	var earned := members.map(func(m): return m.total_xp() - _start_xp[m])
	var most: int = earned.max()
	var best: String = members[earned.find(most)].short_name
	if members.size() == 1:
		return "XP: %s +%d" % [best, most]
	return "XP: everyone at least +%d, %s the most with +%d" % [earned.min(), best, most]

## Namen achter elkaar. In de fight club is weinig plaats, daar wordt een lange rij een aantal.
func _names_of(members: Array, everyone: Array) -> String:
	if cage and members.size() > MOST_NAMES:
		return "%d of your %d" % [members.size(), everyone.size()]
	return ", ".join(members.map(func(m): return m.short_name))

## Een donker vlak achter de tekst, anders is die niet te lezen voor de neonlampen langs
func _shade(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.7)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	label.add_theme_stylebox_override("normal", style)
	label.size = label.get_minimum_size()
	label.position.x = (screen.x - label.size.x) / 2

func _make_summary_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label
