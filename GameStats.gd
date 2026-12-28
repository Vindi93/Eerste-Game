class_name GameStats
extends RefCounted

## Telt wat de speler in één spel doet: beurten, gevechten, kills, geld en meer. MapController en de
## klassen eromheen melden hier wat er gebeurt. De tellers gaan mee in het opgeslagen spel. Laad je een
## eerdere stand, dan tellen ze dus ook vanaf daar en telt er niets dubbel. PlayerStats bewaart van elk
## spel de laatste stand en telt alles op voor het scherm met statistieken.

const FROM_TURN := 2           # een spel dat je in de eerste beurt weer verlaat, telt niet mee
const MAX_IDLE := 1000         # duurt een beeld langer dan dit (milliseconden), dan stond het spel stil

const WON := "won"
const LOST := "lost"

# Waar geld aan uitgegeven is. Deze namen staan ook in opgeslagen spellen.
const RECRUITS := "recruits"
const WEAPONS := "weapons"
const BUILDINGS := "buildings"
const UPGRADES := "upgrades"
const HOME := "home"

const OBJECT := "object"       # uitgeschakeld met een voorwerp, naast de namen uit Weapon en "" voor blote handen

## Zie blank() voor wat erin staat
var data := {}

var map: MapController
var _started := false          # de eerste troepen van een bende tellen niet als rekruten
var _last_tick := 0
var _milliseconds := 0

func _init(controller: MapController) -> void:
	map = controller
	data = blank()

static func blank() -> Dictionary:
	return {
		"gang": "", "rivals": [], "map": "", "started": 0, "ended": 0, "result": "",
		"turns": 0, "seconds": 0,
		"partial": false,      # begonnen voordat het spel dit bijhield
		"streak": 0,           # zoveel gevechten op rij gewonnen tot nu toe
		"count": {},           # teller -> aantal
		"versus": {},          # type van een andere bende -> teller -> aantal
		"spent": {},           # waaraan -> bedrag
		"kills_with": {},      # wapen -> aantal
		"peak": {},            # hoogste stand van iets
		"best": {},            # het eigen lid met de meeste kills
	}

# ---------- Begin en einde van een spel ----------

func begin() -> void:
	_started = true
	data.gang = map.gangs[0].type
	data.rivals = map.gangs.slice(1).map(func(g): return g.type)
	data.map = "%d x %d" % [map.grid_width, map.grid_height]
	data.started = int(Time.get_unix_time_from_system())

func load_from(save: Dictionary) -> void:
	_started = true
	data = of_save(save)

## De tellers uit een opgeslagen spel. Een ouder spel heeft ze niet, daar zijn alleen de beurten van bekend.
static func of_save(save: Dictionary) -> Dictionary:
	var found := blank()
	if save.has("stats"):
		found.merge(_whole(save.stats), true)
		return found
	found.gang = save.gangs[0].get("type", "")
	found.rivals = save.gangs.slice(1).map(func(g): return g.get("type", ""))
	found.map = "%d x %d" % [int(save.grid_width), int(save.grid_height)]
	found.turns = int(save.turn)
	found.partial = true
	return found

## JSON kent alleen kommagetallen, hier zijn het allemaal hele
static func _whole(value: Variant) -> Variant:
	if value is float:
		return int(value)
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _whole(value[key])
		return result
	return value.map(_whole) if value is Array else value

func finish(won: bool) -> void:
	data.result = WON if won else LOST
	data.ended = int(Time.get_unix_time_from_system())
	write()

## Zet de stand van dit spel bij de statistieken
func write() -> void:
	if data.turns >= FROM_TURN or data.result != "":
		PlayerStats.write_game(map.city_seed, data)

## Houdt de speeltijd bij. Staat het spel op de achtergrond, dan telt dat niet.
func tick() -> void:
	var now := Time.get_ticks_msec()
	if _last_tick > 0 and not map.game_over:
		_milliseconds += mini(now - _last_tick, MAX_IDLE)
		data.seconds += _milliseconds / 1000
		_milliseconds %= 1000
	_last_tick = now

# ---------- Tellen ----------

func _add(counters: Dictionary, key: String, amount := 1) -> void:
	if amount != 0:
		counters[key] = counters.get(key, 0) + amount

func _count(key: String, amount := 1) -> void:
	_add(data.count, key, amount)

func _against(gang: Gang, key: String, amount := 1) -> void:
	if amount != 0:
		_add(data.versus.get_or_add(gang.type, {}), key, amount)

func _peak(key: String, value: int) -> void:
	data.peak[key] = maxi(value, data.peak.get(key, 0))

func new_turn() -> void:
	data.turns = map.turn_number
	var player := map.gangs[0]
	var now := map._stats_of(player)
	_peak("members", now.troops)
	_peak("blocks", now.blocks)
	_peak("income", now.income)
	_peak("money", player.money)

func earned(gang: Gang, amount: int) -> void:
	if gang.is_player:
		_count("earned", amount)

func spent(gang: Gang, amount: int, what: String) -> void:
	if gang.is_player:
		_add(data.spent, what, amount)

## Iets dat de speler deed zonder dat er een andere bende bij hoort, zoals bouwen
func did(gang: Gang, key: String, amount := 1) -> void:
	if gang.is_player and _started:
		_count(key, amount)

func block_changed(node: MapNode, previous: Gang, new_owner: Gang) -> void:
	if previous == new_owner:
		return
	var size := node.cells().size()
	if new_owner and new_owner.is_player:
		_count("blocks_taken", size)
		if previous:
			_against(previous, "blocks_taken", size)
		if node.is_home:
			_count("homes_taken")
		elif node.building != "" and not node.is_plot:
			_count("buildings_taken")
	elif previous and previous.is_player:
		_count("blocks_lost", size)
		if new_owner:
			_against(new_owner, "blocks_lost", size)

# ---------- Gevechten ----------

## Een gevecht op de kaart of in de fight club, nadat bekend is wie het overleefde
func fight(battle: Battle, attacker: Gang, defender: Gang, attackers: Array[GangMember], defenders: Array[GangMember], winner: Gang) -> void:
	if not attacker.is_player and not defender.is_player:
		return
	var enemy := defender if attacker.is_player else attacker
	var own := attackers if attacker.is_player else defenders
	var others := defenders if attacker.is_player else attackers
	var won := winner.is_player
	var fallen := own.filter(func(m): return m.health <= 0 and not m.is_hired)

	_count("fights")
	_against(enemy, "fights")
	_count("attacks" if attacker.is_player else "defenses")
	if won:
		_count("fights_won")
		_against(enemy, "fights_won")
		_count("attacks_won" if attacker.is_player else "defenses_won")
		if fallen.is_empty():
			_count("flawless")
		if own.size() < others.size():
			_count("outnumbered_wins")
	data.streak = data.streak + 1 if won else 0
	_peak("streak", data.streak)
	_peak("fight_size", own.size() + others.size())

	# In de fight club gaat het vaak niet tot de dood
	var beaten := battle.killers.keys().filter(func(m): return m in others)
	if battle.knockout > 0:
		_count("knockouts", beaten.size())
	else:
		_count("kills", beaten.size())
		_against(enemy, "kills", beaten.size())
		_peak("fight_kills", beaten.size())
		for m in beaten:
			_add(data.kills_with, battle.kill_tools.get(m, ""))
	_count("losses", fallen.size())
	_against(enemy, "losses", fallen.size())
	var dons := others.filter(func(m): return m.is_don and m.health <= 0).size()
	_count("dons_killed", dons)
	_against(enemy, "dons_killed", dons)
	_count("dons_lost", fallen.filter(func(m): return m.is_don).size())
	_count("damage_dealt", battle.damage_by(own))
	_count("damage_taken", battle.damage_by(others))
	for m in own:
		if not m.is_hired and m.kills > data.best.get("kills", 0):
			data.best = {"name": m.name, "rank": m.rank_name, "level": m.level, "kills": m.kills}

## Wie na een gevecht of het einde van een bende bij de speler kwam, of juist bij hem wegging
func switched_sides(from: Gang, to: Gang, amount := 1) -> void:
	if to.is_player:
		_count("joined", amount)
	elif from.is_player:
		_count("deserted", amount)

func gang_fell(gang: Gang, by: Gang) -> void:
	if by == null:
		return
	if by.is_player:
		_count("gangs_beaten")
		_against(gang, "gangs_beaten")
	elif gang.is_player:
		_against(by, "beat_you")
