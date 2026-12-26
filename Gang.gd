class_name Gang
extends Resource

@export var gang_name: String
@export var type: String = ""   # zie GangType, leeg in spellen van voor de gangtypes
@export var color: Color = Color.WHITE
@export var is_player: bool = false
@export var money: int = 100
@export var members: Array[GangMember] = []
@export var base_position: Vector2i
var is_defeated := false    # voor de vermelding in EventLog, die komt er maar één keer
# Afspraken uit de fight club, zie FightClub
var challenge_wait := 0     # beurten tot deze bende weer iemand mag uitdagen
var challenged_wait := 0    # beurten tot deze bende weer uitgedaagd mag worden
var truces := {}            # bende die ze niet mag aanvallen -> hoeveel beurten nog

## De naam met een lidwoord voor midden in een zin: "the Hooligans", maar niet "the The Irish"
var name_with_the: String:
	get: return "the " + gang_name.trim_prefix("The ")

static func create(gang_type: String) -> Gang:
	var gang := Gang.new()
	gang.type = gang_type
	gang.gang_name = GangType.title(gang_type)
	gang.color = GangType.INFO[gang_type].color
	gang.money = gang.adjusted(gang.money, "start_money")
	return gang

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
