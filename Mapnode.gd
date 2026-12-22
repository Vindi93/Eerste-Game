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

## De personages die nog mogen bewegen, de gezondste eerst en de Don als laatste
func movable_troops() -> Array[GangMember]:
	var movable := troops.filter(func(m): return not m.has_moved)
	movable.sort_custom(func(a, b): return a.health > b.health if a.is_don == b.is_don else b.is_don)
	return movable

## Haalt deze personages van de tegel. Zij hebben daarmee deze beurt bewogen.
func take_troops(members: Array[GangMember]) -> void:
	for m in members:
		m.has_moved = true
		troops.erase(m)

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
