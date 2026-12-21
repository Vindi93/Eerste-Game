class_name MapNode
extends Resource

@export var position: Vector2i
@export var owner: Gang
@export var troops: Array[GangMember] = []   # de personages op deze tegel
@export var is_crucial: bool = false
@export var bonus_type: String = ""
@export var bonus_value: int = 0

var troop_count: int:
	get: return troops.size()

## Hoeveel personages deze beurt nog mogen bewegen
var unmoved_count: int:
	get: return troops.reduce(func(total, m): return total + int(not m.has_moved), 0)

## De personages die bij een zet van dit aantal op pad gaan: de gezondste eerst
func next_to_move(amount: int) -> Array[GangMember]:
	var ready := troops.filter(func(m): return not m.has_moved)
	ready.sort_custom(func(a, b): return a.health > b.health)
	return ready.slice(0, amount)

## Haalt personages van de tegel. Zij hebben daarmee deze beurt bewogen.
func take_troops(amount: int) -> Array[GangMember]:
	var taken := next_to_move(amount)
	for m in taken:
		m.has_moved = true
		troops.erase(m)
	return taken

func add_troops(list: Array[GangMember]) -> void:
	troops.append_array(list)

func set_all_moved(moved: bool) -> void:
	for m in troops:
		m.has_moved = moved

## Herstelt elk personage met een willekeurig aantal levenspunten
func regenerate(min_amount: int, max_amount: int) -> void:
	for m in troops:
		m.heal(randi_range(min_amount, max_amount))

## Hoe gezond de personages op deze tegel gemiddeld zijn, van 0 tot 1
func average_health_ratio() -> float:
	if troops.is_empty():
		return 0.0
	var total := 0.0
	for m in troops:
		total += m.health_ratio()
	return total / troops.size()
