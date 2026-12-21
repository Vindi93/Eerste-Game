class_name GangMember
extends Resource

@export var name: String = "Onbekend"
@export var rank: int = 1
@export var strength: int = 10
@export var health: int = 50
@export var cred: int = 0
@export var fear: int = 0
@export var lore_entries: Array[String] = []

func add_lore(text: String) -> void:
	lore_entries.append(text)
