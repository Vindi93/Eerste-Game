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

@export var name: String = "Onbekend"
@export var rank: int = 1
@export var max_health: int = 100
@export var health: int = 100
@export var strength: int = 10    # hoe hard elke klap aankomt
@export var speed: int = 10       # hoe snel het personage loopt en slaat
@export var defense: int = 10     # hoeveel schade het tegenhoudt
@export var look: Dictionary = {}
@export var has_moved: bool = false   # heeft deze beurt al bewogen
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

func _adjust(stat: String, points: int) -> void:
	# Eén punt kracht, snelheid of verdediging weegt ongeveer even zwaar als 6 levenspunten
	set(stat, get(stat) + points * (6 if stat == "max_health" else 1))

func health_ratio() -> float:
	return float(health) / max_health

func heal(amount: int) -> void:
	health = mini(max_health, health + amount)

func add_lore(text: String) -> void:
	lore_entries.append(text)

# ---------- Opslaan en laden ----------

func to_save_data() -> Dictionary:
	return {
		"name": name,
		"max_health": max_health,
		"health": health,
		"strength": strength,
		"speed": speed,
		"defense": defense,
		"look": look,
		"moved": has_moved,
	}

static func from_save_data(data: Dictionary) -> GangMember:
	# JSON kent alleen kommagetallen, daarom overal int()
	var m := GangMember.new()
	m.name = data.name
	m.max_health = int(data.max_health)
	m.health = int(data.health)
	m.strength = int(data.strength)
	m.speed = int(data.speed)
	m.defense = int(data.defense)
	for key in data.look:
		m.look[key] = int(data.look[key])
	m.has_moved = data.moved
	return m
