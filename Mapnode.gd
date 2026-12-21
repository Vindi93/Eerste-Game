class_name MapNode
extends Resource

@export var position: Vector2i
@export var owner: Gang
@export var troop_count: int = 0
@export var unmoved_count: int = 0   # ← nieuwe regel
@export var is_crucial: bool = false
@export var bonus_type: String = ""
@export var bonus_value: int = 0
