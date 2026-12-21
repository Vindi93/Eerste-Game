class_name Gang
extends Resource

@export var gang_name: String
@export var color: Color = Color.WHITE
@export var is_player: bool = false
@export var money: int = 100
@export var members: Array[GangMember] = []
@export var base_position: Vector2i

func get_total_strength() -> int:
	var total = 0
	for m in members:
		total += m.strength
	return total
