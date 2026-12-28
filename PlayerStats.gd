class_name PlayerStats
extends RefCounted

## Bewaart de statistieken van alle spellen in user://stats, los van de opgeslagen spellen. Wis je een
## opgeslagen spel, dan blijven zijn cijfers dus staan. Elk spel heeft een eigen bestand met wat
## GameStats telde, en de eigen gevechten uit het hoofdmenu staan samen in één bestand.

const DIR := "user://stats"
const CUSTOM_PATH := DIR + "/custom.json"
const PREFIX := "game_"

# ---------- Spellen ----------

static func _path(city_seed: int) -> String:
	return "%s/%s%d.json" % [DIR, PREFIX, city_seed]

static func write_game(city_seed: int, data: Dictionary) -> void:
	var before := _read(_path(city_seed))
	if _keeps(before.get("result", ""), data.result):
		return
	SaveGame._store(_path(city_seed), data)

## Is een spel al afgelopen en laad je daarna een eerdere stand, dan blijft de uitslag staan tot het
## opnieuw is afgelopen. Een gewonnen spel blijft altijd gewonnen.
static func _keeps(old_result: String, new_result: String) -> bool:
	return old_result != "" and (new_result == "" or (old_result == GameStats.WON and new_result == GameStats.LOST))

static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return GameStats._whole(json.data)

## Van elk spel de cijfers, het nieuwste eerst. Opgeslagen spellen van voor de statistieken doen ook mee.
static func all_games() -> Array[Dictionary]:
	var found := {}   # begingetal van de stad -> cijfers
	for file in SaveGame._files(DIR):
		if file.begins_with(PREFIX) and file.ends_with(".json"):
			var data := _read(DIR.path_join(file))
			if not data.is_empty():
				var full := GameStats.blank()
				full.merge(data, true)
				found[file.trim_prefix(PREFIX).to_int()] = full
	for save in SaveGame.list_saves():
		var city := int(save.get("city_seed", save.id))
		if found.has(city) or int(save.turn) < GameStats.FROM_TURN:
			continue
		found[city] = GameStats.of_save(save)
		if found[city].started == 0:
			found[city].started = int(save.saved_at)   # beter dan niets, voor de volgorde
	var games: Array[Dictionary] = []
	games.assign(found.values())
	games.sort_custom(func(a, b): return a.started > b.started)
	return games

## Telt deze spellen bij elkaar op. Van records blijft het hoogste over.
static func total(games: Array) -> Dictionary:
	var sum := GameStats.blank()
	for game in games:
		sum.turns += game.turns
		sum.seconds += game.seconds
		for part in ["count", "spent", "kills_with"]:
			add_to(sum[part], game[part])
		for type in game.versus:
			add_to(sum.versus.get_or_add(type, {}), game.versus[type])
		for key in game.peak:
			sum.peak[key] = maxi(game.peak[key], sum.peak.get(key, 0))
		if game.best.get("kills", 0) > sum.best.get("kills", 0):
			sum.best = game.best.merged({"gang": game.gang})
	return sum

static func add_to(sum: Dictionary, more: Dictionary) -> void:
	for key in more:
		sum[key] = sum.get(key, 0) + more[key]

## Het langste rijtje gewonnen spellen achter elkaar
static func best_streak(games: Array) -> int:
	var ended := games.filter(func(g): return g.result != "")
	ended.sort_custom(func(a, b): return a.ended < b.ended)
	var best := 0
	var now := 0
	for game in ended:
		now = now + 1 if game.result == GameStats.WON else 0
		best = maxi(best, now)
	return best

# ---------- Eigen gevechten ----------

## fights, tournaments en per type bende: fights, won, beaten (hoeveel ze er uitschakelden), lost en cups
static func custom() -> Dictionary:
	var data := {"fights": 0, "tournaments": 0, "gangs": {}}
	data.merge(_read(CUSTOM_PATH), true)
	return data

static func custom_fight(sides: Array[FightSide], winner: FightSide) -> void:
	var data := custom()
	data.fights += 1
	for side in sides:
		add_to(data.gangs.get_or_add(side.gang.type, {}), {"fights": 1, "won": int(side == winner),
			"beaten": side.total_kills(), "lost": side.members.size() - side.standing.size()})
	SaveGame._store(CUSTOM_PATH, data)

static func tournament_won(by: Gang) -> void:
	var data := custom()
	data.tournaments += 1
	add_to(data.gangs.get_or_add(by.type, {}), {"cups": 1})
	SaveGame._store(CUSTOM_PATH, data)
