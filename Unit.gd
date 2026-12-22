class_name Unit
extends Node2D

## Een personage in een gevecht. De positie is het midden van het figuurtje.

const ATTACK_RANGE := 62.0
const PERSONAL_SPACE := 50.0   # binnen deze afstand duwen eenheden elkaar opzij
const HEIGHT_FACTOR := 0.62     # figuurtjes zijn hoger dan breed, dus boven elkaar is meer ruimte nodig
const PUSH_SPEED := 200.0
const BAR_WIDTH := 44.0
const DON_SCALE := 1.4

var member: GangMember
var gang: Gang
var battle: Battle
var attack_cooldown := 0.0

var is_alive: bool:
	get: return member.health > 0

@onready var figure: Figure = $Figure
@onready var name_label: Label = $Name
@onready var hp_bar: ColorRect = $HpBar

func setup(m: GangMember, g: Gang, in_battle: Battle) -> void:
	member = m
	gang = g
	battle = in_battle
	figure.show_member(member, gang.color)
	figure.animated = true
	figure.frame_time = battle.figure_frame_time()
	figure.guard = true
	figure.look_towards(get_viewport_rect().size.x / 2 - position.x)
	if member.is_don:
		# Groter, met de voeten op dezelfde hoogte
		figure.scale = Vector2.ONE * DON_SCALE
		figure.position.y = -Figure.FEET * (DON_SCALE - 1.0)
	_update_name()
	_update_hp()

func _process(delta: float) -> void:
	if not is_alive:
		return
	attack_cooldown = maxf(0, attack_cooldown - delta)

	# In één ronde de dichtstbijzijnde vijand zoeken en afstand houden van de rest
	var target: Unit = null
	var best_dist := INF
	var push := Vector2.ZERO
	for u in battle.units:
		if u == self or not u.is_alive:
			continue
		var away: Vector2 = position - u.position
		var dist := Vector2(away.x, away.y * HEIGHT_FACTOR).length()
		if u.gang != gang and dist < best_dist:
			best_dist = dist
			target = u
		var space := PERSONAL_SPACE * scale.x
		if dist < space:
			var dir := away.normalized() if dist > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)
			push += dir * (1.0 - dist / space)

	figure.walking = target != null and best_dist > ATTACK_RANGE * scale.x
	if target:
		figure.look_towards(target.position.x - position.x)
		if best_dist > ATTACK_RANGE * scale.x:
			position += (target.position - position).normalized() * _walk_speed() * delta
		elif attack_cooldown <= 0:
			_attack(target)
			attack_cooldown = _attack_pause()
	position = battle.keep_inside(position + push.limit_length(1.0) * PUSH_SPEED * delta)

# Een gemiddeld personage (alles 10) doet ongeveer 15 schade per seconde

func _walk_speed() -> float:
	return 100.0 + member.speed * 6.0

func _attack_pause() -> float:
	return clampf(1.4 - member.hit_speed * 0.04, 0.4, 1.4)

func _roll_damage(enemy: Unit) -> int:
	var hit := member.hit_strength * randf_range(1.7, 2.7)
	return maxi(1, roundi(hit / (1.0 + enemy.member.defense * 0.05) * battle.damage_factor(enemy.gang)))

func _attack(target: Unit) -> void:
	figure.punch()
	target.take_damage(_roll_damage(target))
	if not target.is_alive and member.register_kill(target.member) > 0:
		_update_name()
		_update_hp()
		_show_level_up()

func _show_level_up() -> void:
	# Tekst die boven het hoofd omhoog zweeft
	var label := Label.new()
	label.text = "Level %d!" % member.level
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(100, 24)
	label.position = Vector2(-50, -62)
	label.z_index = 2
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("ffd76a"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", -90.0, 1.4)
	tween.tween_callback(label.queue_free)

func _update_name() -> void:
	name_label.text = member.short_name
	if member.level > 1:
		name_label.text += " %d" % member.level

func take_damage(amount: int) -> void:
	member.health = maxi(0, member.health - amount)
	_update_hp()
	if is_alive:
		figure.take_hit()
	else:
		_fall_down()

## Valt om, blijft even liggen en verdwijnt dan
func _fall_down() -> void:
	figure.fall()
	name_label.hide()
	hp_bar.hide()
	$HpBack.hide()
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func celebrate() -> void:
	set_process(false)
	figure.cheer()

func _update_hp() -> void:
	var ratio := member.health_ratio()
	hp_bar.size.x = BAR_WIDTH * ratio
	hp_bar.color = Color.RED.lerp(Color.GREEN, ratio)
