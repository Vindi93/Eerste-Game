class_name GangMember
extends Resource

## Eén personage uit een bende, met een eigen naam, uiterlijk en waarden.
## Een personage staat altijd op precies één tegel. Sterft het, dan is het voorgoed weg.

const FIRST_NAMES := [
	"Vito", "Rico", "Sal", "Enzo", "Dante", "Marco", "Nico", "Tony", "Luca", "Bruno",
	"Carlo", "Gino", "Franco", "Aldo", "Milo", "Otto", "Boris", "Ivan", "Dimitri", "Viktor",
	"Jamal", "Tyrone", "Malik", "Andre", "Diego", "Pablo", "Hector", "Javier", "Ramon", "Mateo",
	"Karim", "Samir", "Yusuf", "Omar", "Kenji", "Hiro", "Chen", "Kees", "Joop", "Sjaak",
	"Rosa", "Carmen", "Bianca", "Gina", "Sofia", "Lola", "Nina", "Vera", "Olga", "Tanya",
	"Keisha", "Jada", "Yara", "Leila", "Mei", "Yuki", "Roxy", "Ruby", "Greet", "Mira",
]
const LAST_NAMES := [
	"Moretti", "Romano", "Falcone", "Greco", "Bianchi", "Conti", "Ricci", "Marino", "Costa", "Ferrara",
	"Volkov", "Petrov", "Sokolov", "Orlov", "Novak", "Kovac", "Jackson", "Brooks", "Carter", "Stone",
	"Vargas", "Mendoza", "Castillo", "Reyes", "Santos", "Cruz", "Haddad", "Aziz", "Demir", "Kaya",
	"Tanaka", "Mori", "Wong", "Lin", "de Wit", "Bakker", "de Boer", "Visser", "van Dam", "Smit",
]

# De eigenschappen van het uiterlijk, met het aantal keuzes per eigenschap (zie Figure.gd)
const LOOK_OPTIONS := {
	"skin": 6, "hair": 6, "hair_color": 7, "hat": 6, "hat_color": 6, "pants": 5, "glasses": 4, "beard": 4,
}

const MAX_LEVEL := 20

# De hiërarchie. De Don staat bovenaan en wordt niet bevorderd, maar opgevolgd.
enum Rank { RUNNER = 1, SOLDIER, CAPO, UNDERBOSS, DON }
const RANK_NAMES := {
	Rank.RUNNER: "Runner", Rank.SOLDIER: "Soldier", Rank.CAPO: "Capo",
	Rank.UNDERBOSS: "Underboss", Rank.DON: "Don",
}
const RANK_LEVELS := {Rank.SOLDIER: 2, Rank.CAPO: 4, Rank.UNDERBOSS: 7}   # level dat nodig is
# Wat een rang in totaal extra geeft: levenspunten, en punten kracht, snelheid en verdediging
const RANK_HEALTH := {Rank.RUNNER: 0, Rank.SOLDIER: 10, Rank.CAPO: 20, Rank.UNDERBOSS: 35, Rank.DON: 80}
const RANK_STATS := {Rank.RUNNER: 0, Rank.SOLDIER: 1, Rank.CAPO: 2, Rank.UNDERBOSS: 3, Rank.DON: 5}
const DON_START_LEVEL := 5

@export var name: String = "Unknown"
@export var rank: int = Rank.RUNNER
@export var level: int = 1
@export var xp: int = 0           # ervaring sinds het laatste level
@export var kills: int = 0        # hoeveel vijanden dit personage versloeg
@export var max_health: int = 100
@export var health: int = 100
@export var strength: int = 10    # hoe hard elke klap aankomt
@export var speed: int = 10       # hoe snel het personage loopt en slaat
@export var defense: int = 10     # hoeveel schade het tegenhoudt
@export var weapon: String = ""   # zie Weapon, leeg = blote vuisten
@export var look: Dictionary = {}
@export var has_moved: bool = false   # heeft deze beurt al bewogen
@export var training: int = 0     # beurten in de gym sinds de laatste verbetering
@export var trained: int = 0      # verbeteringen die in de gym zijn gehaald
@export var cred: int = 0
@export var fear: int = 0
@export var lore_entries: Array[String] = []

var first_name: String:
	get: return name.get_slice(" ", 0)

## Maakt een nieuw, gezond personage. Voornamen uit used_names worden vermeden zolang dat kan.
static func recruit(used_names: Array[String] = []) -> GangMember:
	var m := GangMember.new()
	var free := FIRST_NAMES.filter(func(n): return n not in used_names)
	m.name = (FIRST_NAMES if free.is_empty() else free).pick_random() + " " + LAST_NAMES.pick_random()

	# De meesten zitten rond het gemiddelde, uitschieters zijn zeldzaam
	m.max_health = roundi(randfn(100, 8))
	m.strength = roundi(randfn(10, 1.2))
	m.speed = roundi(randfn(10, 1.2))
	m.defense = roundi(randfn(10, 1.2))
	# Iedereen is ergens goed in en ergens minder goed in
	var talents := ["max_health", "strength", "speed", "defense"]
	talents.shuffle()
	m._adjust(talents[0], 3)
	m._adjust(talents[1], -2)
	m.max_health = clampi(m.max_health, 70, 140)
	m.strength = clampi(m.strength, 5, 16)
	m.speed = clampi(m.speed, 5, 16)
	m.defense = clampi(m.defense, 5, 16)
	m.health = m.max_health

	for key in LOOK_OPTIONS:
		m.look[key] = randi() % LOOK_OPTIONS[key]
	return m

## Maakt de baas waarmee een bende begint
static func create_don(used_names: Array[String] = []) -> GangMember:
	var don := recruit(used_names)
	while don.level < DON_START_LEVEL:
		don._level_up()
	don.set_rank(Rank.DON)
	return don

func _adjust(stat: String, points: int) -> void:
	# Eén punt kracht, snelheid of verdediging weegt ongeveer even zwaar als 6 levenspunten
	set(stat, get(stat) + points * (6 if stat == "max_health" else 1))

## Kracht en snelheid van een klap, met het wapen erbij
var hit_strength: int:
	get: return strength + Weapon.strength(weapon)

var hit_speed: int:
	get: return speed + Weapon.speed(weapon)

var is_wounded: bool:
	get: return health < max_health

func health_ratio() -> float:
	return float(health) / max_health

func heal(amount: int) -> void:
	health = mini(max_health, health + amount)

# ---------- Rangen ----------

var is_don: bool:
	get: return rank == Rank.DON

var rank_name: String:
	get: return RANK_NAMES[rank]

## Korte naam voor in het gevecht en in meldingen
var short_name: String:
	get: return "Don " + first_name if is_don else first_name

## Of het level hoog genoeg is voor de volgende rang
func is_ready_for_promotion() -> bool:
	return rank < Rank.UNDERBOSS and level >= RANK_LEVELS[rank + 1]

func set_rank(new_rank: int) -> void:
	var extra_health: int = RANK_HEALTH[new_rank] - RANK_HEALTH[rank]
	var extra_stats: int = RANK_STATS[new_rank] - RANK_STATS[rank]
	rank = new_rank
	max_health += extra_health
	health += extra_health
	strength += extra_stats
	speed += extra_stats
	defense += extra_stats

# ---------- Ervaring en levels ----------

func xp_for_next_level() -> int:
	return level * 100

## Ervaring voor wie dit personage verslaat. Een hoger level of hogere rang levert meer op.
func xp_reward() -> int:
	return 40 + 20 * level + 20 * (rank - 1)

## Verwerkt een verslagen vijand. Geeft terug hoeveel levels het personage steeg.
func register_kill(enemy: GangMember) -> int:
	kills += 1
	if level >= MAX_LEVEL:
		return 0
	xp += enemy.xp_reward()
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_for_next_level():
		xp -= xp_for_next_level()
		_level_up()
		gained += 1
	if level >= MAX_LEVEL:
		xp = 0
	return gained

func _level_up() -> void:
	level += 1
	var extra_health := randi_range(4, 8)
	max_health += extra_health
	health += extra_health
	# Eén andere waarde stijgt ook. Waar het personage al goed in is, stijgt het vaakst.
	var stats := ["strength", "speed", "defense"]
	var weights := PackedFloat32Array(stats.map(func(stat): return float(get(stat) * get(stat))))
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var stat: String = stats[rng.rand_weighted(weights)]
	set(stat, get(stat) + 1)

func xp_text() -> String:
	return "max level" if level >= MAX_LEVEL else "%d/%d" % [xp, xp_for_next_level()]

func kills_text() -> String:
	return "1 kill" if kills == 1 else "%d kills" % kills

# ---------- Training ----------

func can_train() -> bool:
	return trained < Building.MAX_TRAINED

## Eén beurt in de gym, waar een verbetering zoveel beurten duurt. Geeft terug wat er
## beter werd, of "" als het nog niet zover is.
func train(turns_needed: int) -> String:
	training += 1
	if training < turns_needed:
		return ""
	training = 0
	trained += 1
	var stat: String = ["max_health", "strength", "speed", "defense"].pick_random()
	var before: int = get(stat)
	_adjust(stat, 1)
	var gained: int = get(stat) - before
	if stat == "max_health":
		health += gained
	return "+%d %s" % [gained, "health" if stat == "max_health" else stat]

func add_lore(text: String) -> void:
	lore_entries.append(text)

# ---------- Opslaan en laden ----------

func to_save_data() -> Dictionary:
	return {
		"name": name,
		"rank": rank,
		"level": level,
		"xp": xp,
		"kills": kills,
		"max_health": max_health,
		"health": health,
		"strength": strength,
		"speed": speed,
		"defense": defense,
		"training": training,
		"trained": trained,
		"weapon": weapon,
		"look": look,
		"moved": has_moved,
	}

static func from_save_data(data: Dictionary) -> GangMember:
	# JSON kent alleen kommagetallen, daarom overal int()
	var m := GangMember.new()
	m.name = data.name
	# Spellen van voor de levels hebben deze waarden nog niet
	m.rank = int(data.get("rank", Rank.RUNNER))
	m.level = int(data.get("level", 1))
	m.xp = int(data.get("xp", 0))
	m.kills = int(data.get("kills", 0))
	m.max_health = int(data.max_health)
	m.health = int(data.health)
	m.strength = int(data.strength)
	m.speed = int(data.speed)
	m.defense = int(data.defense)
	m.training = int(data.get("training", 0))
	m.trained = int(data.get("trained", 0))
	m.weapon = data.get("weapon", "")
	for key in data.look:
		m.look[key] = int(data.look[key])
	m.has_moved = data.moved
	return m
