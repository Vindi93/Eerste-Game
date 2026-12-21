extends Node2D

var gang: Gang
var is_attacker: bool = true
var health: int = 100
var strength: int = 10
var speed: float = 160.0
var attack_range: float = 50.0
var attack_cooldown: float = 0.0

@onready var visual: ColorRect = $ColorRect
@onready var hp_label: Label = $Label

func setup(g: Gang, attacker: bool, hp: int) -> void:
	gang = g
	is_attacker = attacker
	health = hp   # begint met de levenspunten die het character nog had
	strength = 8 + randi_range(0, 6)
	
	# Wacht tot de node klaar is voordat we de visual aanpassen
	if is_node_ready():
		_apply_visuals()
	else:
		ready.connect(_apply_visuals, CONNECT_ONE_SHOT)

func _apply_visuals() -> void:
	if visual:
		visual.color = gang.color
	_update_hp()

func _process(delta: float) -> void:
	attack_cooldown = max(0, attack_cooldown - delta)
	
	var enemies = get_tree().get_nodes_in_group("units")
	var target = _find_nearest_enemy(enemies)
	
	if target:
		var dist = global_position.distance_to(target.global_position)
		if dist > attack_range:
			# Bewegen
			var dir = (target.global_position - global_position).normalized()
			position += dir * speed * delta
		elif attack_cooldown <= 0:
			# Aanvallen
			target.take_damage(strength)
			attack_cooldown = 1.0

func _find_nearest_enemy(units: Array) -> Node2D:
	var nearest = null
	var best_dist = INF
	for u in units:
		if u == self or u.gang == gang or u.health <= 0:
			continue
		var d = global_position.distance_to(u.global_position)
		if d < best_dist:
			best_dist = d
			nearest = u
	return nearest

func take_damage(amount: int) -> void:
	health -= amount
	_update_hp()
	if health <= 0:
		queue_free()

func _update_hp() -> void:
	hp_label.text = str(health)

func _ready() -> void:
	add_to_group("units")
