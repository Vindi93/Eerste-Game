class_name MapNode
extends Resource

const MAX_HP := 100   # elk character begint met 100 levenspunten

@export var position: Vector2i
@export var owner: Gang
@export var troops: Array[int] = []   # levenspunten van elk character op deze tegel
@export var unmoved_count: int = 0    # hoeveel characters deze beurt nog mogen bewegen
@export var is_crucial: bool = false
@export var bonus_type: String = ""
@export var bonus_value: int = 0

var troop_count: int:
	get: return troops.size()

## Voegt nieuwe, volledig gezonde characters toe
func add_fresh_troops(amount: int) -> void:
	for i in range(amount):
		troops.append(MAX_HP)

## Haalt characters van de tegel (de gezondste gaan eerst op pad)
func take_troops(amount: int) -> Array[int]:
	troops.sort()
	troops.reverse()
	var taken: Array[int] = troops.slice(0, amount)
	troops = troops.slice(amount)
	return taken

func add_troops(list: Array[int]) -> void:
	troops.append_array(list)

## Herstelt elk character met een willekeurig aantal levenspunten, maximaal tot MAX_HP
func regenerate(min_amount: int, max_amount: int) -> void:
	for i in range(troops.size()):
		troops[i] = mini(MAX_HP, troops[i] + randi_range(min_amount, max_amount))

func average_hp() -> float:
	if troops.is_empty():
		return 0.0
	var total := 0
	for hp in troops:
		total += hp
	return float(total) / troops.size()
