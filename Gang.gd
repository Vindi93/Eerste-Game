class_name Gang
extends Resource

@export var gang_name: String
@export var type: String = ""   # zie GangType, leeg in spellen van voor de gangtypes
@export var color: Color = Color.WHITE
@export var is_player: bool = false
@export var money: int = 100
@export var members: Array[GangMember] = []
@export var base_position: Vector2i
var stock := {}   # wapen -> hoeveel er klaarliggen, alleen bij de speler, zie Armory
var is_defeated := false    # doet niet meer mee, zie MapController._gang_is_alive
var revenge_on: Gang = null   # op wie de rogues van deze gevallen bende uit zijn, zie Rogues
var city_turns := 0         # zoveel beurten heeft ze de stad al in handen, zie CityRules
# Afspraken uit de fight club, zie FightClub
var challenge_wait := 0     # beurten tot deze bende weer iemand mag uitdagen
var challenged_wait := 0    # beurten tot deze bende weer uitgedaagd mag worden
var truces := {}            # bende die ze niet mag aanvallen -> hoeveel beurten nog

## De naam met een lidwoord voor midden in een zin: "the Hooligans", maar niet "the The Irish"
var name_with_the: String:
	get: return "the " + gang_name.trim_prefix("The ")

const ROGUE := "Rogue "
const ROGUE_COLOR := Color("3a3540")   # zoveel donkerder dan de bende waren, zie go_rogue
const ROGUE_SHADE := 0.45

## De naam zonder lidwoord, ook als er alleen nog rogues over zijn
var base_name: String:
	get: return gang_name.trim_prefix(ROGUE).trim_prefix("The ")

var is_rogue: bool:
	get: return revenge_on != null

## De bende is uiteengevallen, maar een deel zint op wraak. Op de kaart krijgen ze een eigen naam en kleur.
func go_rogue(target: Gang) -> void:
	revenge_on = target
	gang_name = ROGUE + base_name
	color = color.lerp(ROGUE_COLOR, ROGUE_SHADE)

func end_revenge() -> void:
	revenge_on = null
	gang_name = GangType.title(type) if type != "" else base_name
	if type != "":
		color = GangType.INFO[type].color

static func create(gang_type: String) -> Gang:
	var gang := Gang.new()
	gang.type = gang_type
	gang.gang_name = GangType.title(gang_type)
	gang.color = GangType.INFO[gang_type].color
	gang.money = gang.adjusted(gang.money, "start_money")
	return gang

func in_stock(weapon: String) -> int:
	return stock.get(weapon, 0)

## Legt zoveel wapens in de voorraad, of haalt ze eruit met een negatief aantal
func store(weapon: String, amount: int) -> void:
	stock[weapon] = in_stock(weapon) + amount
	if stock[weapon] <= 0:
		stock.erase(weapon)

func get_total_strength() -> int:
	var total = 0
	for m in members:
		total += m.strength
	return total

## Waarmee deze bende een prijs, inkomsten of aantal vermenigvuldigt, zie GangType.FACTORS
func factor(key: String) -> float:
	return GangType.INFO[type].factors.get(key, 1.0) if type != "" else 1.0

## Een bedrag of aantal zoals dat voor deze bende geldt
func adjusted(amount: int, key: String) -> int:
	return roundi(amount * factor(key))

## Geeft een nieuw lid de sterke en zwakke punten van deze bende
func shape_member(member: GangMember) -> void:
	if type == "":
		return
	var stats: Dictionary = GangType.INFO[type].stats
	for stat in stats:
		member.set(stat, member.get(stat) + stats[stat])
	member.health += stats.get("max_health", 0)
