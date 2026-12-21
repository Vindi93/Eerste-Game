extends Node2D
class_name Battle

signal battle_finished(winner: Gang, attacker_remaining: int, defender_remaining: int)

var attacker_gang: Gang
var defender_gang: Gang
var attacker_units: Array[Node2D] = []
var defender_units: Array[Node2D] = []

var unit_scene = preload("res://Unit.tscn")  # we maken dit straks

func start_battle(attacker: Gang, defender: Gang, attacker_count: int, defender_count: int) -> void:
	attacker_gang = attacker
	defender_gang = defender
	
	# Spawn units
	_spawn_side(attacker, attacker_count, true)
	_spawn_side(defender, defender_count, false)
	
	print("Gevecht gestart: ", attacker.gang_name, " vs ", defender.gang_name)

func _spawn_side(gang: Gang, count: int, is_attacker: bool) -> void:
	var start_x = 150 if is_attacker else 900
	for i in range(count):
		var unit = unit_scene.instantiate()
		unit.position = Vector2(start_x, 200 + i * 70)
		add_child(unit)               # eerst toevoegen
		unit.setup(gang, is_attacker) # daarna setup
		if is_attacker:
			attacker_units.append(unit)
		else:
			defender_units.append(unit)

func _process(delta: float) -> void:
	# Check of er nog units leven
	attacker_units = attacker_units.filter(func(u): return is_instance_valid(u) and u.health > 0)
	defender_units = defender_units.filter(func(u): return is_instance_valid(u) and u.health > 0)
	
	if attacker_units.is_empty() or defender_units.is_empty():
		_end_battle()

func _end_battle() -> void:
	var winner = attacker_gang if not attacker_units.is_empty() else defender_gang
	var att_rem = attacker_units.size()
	var def_rem = defender_units.size()
	
	print("Winnaar: ", winner.gang_name)
	battle_finished.emit(winner, att_rem, def_rem)
	
	# Terug naar map (later netter maken)
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://Map.tscn")

func _ready() -> void:
	if get_tree().has_meta("battle_attacker"):
		var att = get_tree().get_meta("battle_attacker")
		var def = get_tree().get_meta("battle_defender")
		var ac = get_tree().get_meta("battle_att_count")
		var dc = get_tree().get_meta("battle_def_count")
		start_battle(att, def, ac, dc)
