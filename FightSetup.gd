class_name FightSetup
extends RefCounted

## Alles wat de speler instelt voor een eigen gevecht of toernooi, zie FightSetupScreen. De laatste
## keuzes worden bewaard voor de volgende keer.

const PATH := "user://custom_fight.json"
const MIN_GANGS := 2
const MAX_GANGS := 4           # zoveel vechten er hoogstens tegelijk
const MAX_ENTRANTS := 8        # zoveel doen er hoogstens mee aan een toernooi
const RANDOM_PLACE := "random"
# Alleen plekken die hier anders heten dan in Building
const PLACE_NAMES := {"": "Street", Building.PLOT: "Building site"}

enum Things { NONE, NORMAL, LOTS }                # voorwerpen om op te pakken
enum Between { FRESH, HEALED, WOUNDED }           # hoe een bende aan haar volgende gevecht in een toernooi begint

var is_tournament := false
var fight_crews: Array[FightCrew] = []
var tournament_crews: Array[FightCrew] = []
var place := RANDOM_PLACE
var raid := false              # de eerste bende valt de andere aan, die nergens van weet
var deadly := true
var things := Things.NORMAL
var at_home := false           # elke bende vecht alsof haar thuisbasis helemaal af is
# Alleen voor een toernooi
var league := false            # iedereen tegen iedereen, anders valt de verliezer af
var per_fight := 2
var wins_needed := 1
var between := Between.FRESH

var crews: Array[FightCrew]:
	get: return tournament_crews if is_tournament else fight_crews

var most_crews: int:
	get: return MAX_ENTRANTS if is_tournament else MAX_GANGS

func _init() -> void:
	var types := GangType.INFO.keys()
	for i in range(MAX_ENTRANTS):
		if i < MIN_GANGS:
			fight_crews.append(FightCrew.new(types[i]))
		tournament_crews.append(FightCrew.new(types[i % types.size()], 6))

# ---------- Arena's ----------

## Elke plek die BattleGround kan tekenen. Een nieuwe arena komt hier dus vanzelf bij.
static func places() -> Array:
	var all := BattleGround.STYLES.keys().filter(func(type): return type != Building.VILLA)   # elke bende heeft haar eigen
	return all + CafeArena.NAMES.keys() if CafeArena.available() else all

static func place_title(type: String) -> String:
	if type == RANDOM_PLACE:
		return "Random"
	if PLACE_NAMES.has(type):
		return PLACE_NAMES[type]
	if HomeArena.NAMES.has(type):
		return HomeArena.NAMES[type]
	if CafeArena.is_cafe(type):
		return CafeArena.NAMES[type]
	return Building.title(type) if Building.INFO.has(type) else type.capitalize()

func pick_place() -> String:
	return places().pick_random() if place == RANDOM_PLACE else place

func can_raid() -> bool:
	return not is_tournament and crews.size() == 2 and place != Building.FIGHT_CLUB

# ---------- Bendes ----------

func add_crew() -> void:
	var used := crews.map(func(crew): return crew.type)
	var free := GangType.INFO.keys().filter(func(type): return type not in used)
	var crew := FightCrew.new(free[0] if not free.is_empty() else GangType.INFO.keys().pick_random())
	crew.copy_from(crews[-1])
	crews.append(crew)

## Andere gangs, met willekeurige mensen en wapens
func shuffle_crews() -> void:
	var types := GangType.INFO.keys()
	types.shuffle()
	var amount := randi_range(4, 16)   # eerlijk: iedereen is met evenveel
	for i in range(crews.size()):
		crews[i].choose_gang(types[i % types.size()])
		crews[i].use_mix(FightCrew.MIXES.keys().pick_random(), amount)
		for rank in FightCrew.RANKS:
			crews[i].weapons[rank] = FightCrew.RANDOM

## Maakt echte bendes. Doet een gang vaker mee, dan krijgen ze een nummer. De tweede en verder lenen de
## kleur van een gang die niet meedoet, zodat je ze uit elkaar houdt.
func recruit() -> Array[FightSide]:
	var sides: Array[FightSide] = []
	var free_colors := GangType.INFO.keys().filter(func(type): return crews.all(func(crew): return crew.type != type))
	var seen := {}
	for crew in crews:
		var side := crew.recruit(at_home)
		seen[crew.type] = seen.get(crew.type, 0) + 1
		if crews.filter(func(other): return other.type == crew.type).size() > 1:
			var number: int = seen[crew.type]
			var short := GangType.short_title(crew.type)
			side.gang.gang_name = "%s %d" % [short if short != "" else side.gang.gang_name, number]
			if number > 1:
				side.gang.color = GangType.INFO[free_colors.pop_front()].color
		sides.append(side)
	return sides

# ---------- Bewaren ----------

const SAVED := ["is_tournament", "place", "raid", "deadly", "things", "at_home", "league", "per_fight", "wins_needed", "between"]

func save() -> void:
	var data := {
		"fight": fight_crews.map(func(crew): return crew.to_data()),
		"tournament": tournament_crews.map(func(crew): return crew.to_data()),
	}
	for key in SAVED:
		data[key] = get(key)
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

static func load_saved() -> FightSetup:
	var setup := FightSetup.new()
	if not FileAccess.file_exists(PATH):
		return setup
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary:
		return setup
	for key in SAVED:
		if data.has(key):
			setup.set(key, type_convert(data[key], typeof(setup.get(key))))
	if setup.place != RANDOM_PLACE and setup.place not in places():
		setup.place = RANDOM_PLACE
	setup.per_fight = clampi(setup.per_fight, 2, MAX_GANGS)
	setup._load_crews(setup.fight_crews, data.get("fight", []), MAX_GANGS)
	setup._load_crews(setup.tournament_crews, data.get("tournament", []), MAX_ENTRANTS)
	return setup

func _load_crews(into: Array[FightCrew], saved: Array, most: int) -> void:
	if saved.size() < MIN_GANGS or saved.size() > most:
		return
	into.assign(saved.map(func(data): return FightCrew.from_data(data)))
