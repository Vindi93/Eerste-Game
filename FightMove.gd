class_name FightMove
extends RefCounted

## Eén beweging van iemand met een vechtstijl: hij glijdt naar de goede afstand, raakt zijn vijand op het
## moment dat je het ziet, en maakt de beweging af. Sommige bewegingen nemen de vijand mee, zoals een body slam.
## Unit roept step() aan tot is_over. Zie FightStyle voor de bewegingen zelf.

const REACH_X := 95.0          # is de vijand intussen verder weg dan dit, dan gaat het mis
const REACH_Y := 42.0
const MAX_GLIDE := 48.0        # zo ver schuift iemand hoogstens naar zijn vijand toe
const STEP_IN_TIME := 0.22     # zo lang doet hij erover om iemand vast te pakken
const PULL_TIME := 0.15
const BREAK_CHANCE := 0.5      # kans dat een klap de beweging van de ander afbreekt
const DOWN_CHANCE := 0.28      # kans dat iemand na een harde klap even op de grond ligt
const DOWN_TIME := 1.35
const GET_UP_TIME := 0.8       # na een worp ligt hij al
const PUSHING := ["shove", "mae", "yoko", "spin", "palms", "belly"]
const EXTRA_PUSH := 1.7
const HEAVY := ["upper", "high", "spin", "heel", "hand", "back", "swing", "butt", "groin"]

var id: String
var by: Unit
var enemy: Unit
var is_over := false
var pause := 0.0               # zo lang wacht hij erna

var _data: Dictionary
var _length: float
var _time := 0.0
var _done := 0                 # zoveel van de klappen zijn al geweest
var _side: float               # de kant op waar hij kijkt, 1 = rechts
var _start: Vector2
var _contact: Vector2          # waar hij stond bij de eerste klap
var _damage: float             # hoeveel een klap telt vergeleken met een gewone
var _size: float
var holds := false            # heeft zijn vijand vast
var _grab_time := 0.0
var _anchor: Vector2           # vanaf hier tellen de verschuivingen van beide
var _anchor_track := 0.0
var _enemy_start: Vector2

func _init(move: String, attacker: Unit, target: Unit, wait: float, damage: float) -> void:
	id = move
	by = attacker
	enemy = target
	pause = wait
	_data = FightStyle.move(id)
	_length = FightStyle.length(id)
	_damage = damage
	_start = by.position
	_contact = by.position
	_size = by.scale.x * by.figure.scale.x
	var away := enemy.position.x - by.position.x
	_side = signf(away) if absf(away) > 1 else by.figure.facing
	by.show_anim(id, _side)
	if grabs_at_once(id):
		_grab()

## Of hij zijn vijand meteen vastpakt. Dat kan niet bij iedereen, zie Unit.can_be_grabbed().
static func grabs_at_once(move: String) -> bool:
	return FightStyle.move(move).get("grab", 1.0) == 0.0

func _has_enemy() -> bool:
	return is_instance_valid(enemy) and enemy.held_by == by

func _grab() -> void:
	holds = true
	_grab_time = _time
	_anchor_track = FightStyle.track(id, _time)
	_enemy_start = enemy.position
	enemy.held_by = by
	enemy.show_anim(_data.victim, -_side)
	if _time > 0:
		_anchor = by.position
	else:   # hij stapt naar zijn vijand toe
		_anchor = enemy.position - Vector2(_side * (FightStyle.track(_data.victim, 0) - _anchor_track) * _size, -1)

func step(delta: float) -> void:
	_time += delta
	var first_hit: float = _data.hits[0]
	if holds:
		_move_together(delta)
	elif _time < first_hit:
		if is_instance_valid(enemy) and enemy.is_alive:
			var size := by.scale.x * (by.figure.scale.x + enemy.figure.scale.x) / 2
			var goal := enemy.position + Vector2(-_side * _data.reach * FightStyle.UNIT * size, 1)
			goal = _start + (goal - _start).limit_length(MAX_GLIDE * _size)
			by.position = by.battle.step(by.position, _start.lerp(goal, smoothstep(0, 1, _time / first_hit)))
		_contact = by.position
	elif not _data.has("victim"):
		var on := FightStyle.track(id, _time) - FightStyle.track(id, first_hit)
		by.position = by.battle.step(by.position, _contact + Vector2(_side * on * _size, 0))
	while not is_over and _done < _data.hits.size() and _time >= _data.hits[_done]:
		_done += 1
		_land()
	if not is_over and _time >= _length and not _has_enemy():
		finish()

func _move_together(delta: float) -> void:
	var goal := _anchor + Vector2(_side * (FightStyle.track(id, _time) - _anchor_track) * _size, 0)
	if _grab_time == 0:
		goal = _start.lerp(goal, minf(1, _time / STEP_IN_TIME))
	by.position = by.battle.step(by.position, goal)
	if not _has_enemy():
		return
	var since := _time - _grab_time
	var to := _anchor + Vector2(_side * (FightStyle.track(_data.victim, since) - _anchor_track) * _size, -1)
	enemy.position = by.battle.step(enemy.position, _enemy_start.lerp(to, minf(1, since / PULL_TIME)))
	enemy.follow_ground(delta)
	if _time >= _data.free:
		enemy.let_go()

## Het moment van een klap
func _land() -> void:
	if not is_instance_valid(enemy) or not enemy.is_alive or (enemy.held_by != null and enemy.held_by != by) or enemy.lies_down():
		return
	var away := (enemy.position - by.position).abs() / by.scale.x
	if away.x > REACH_X or away.y > REACH_Y:
		return
	if enemy.held_by == null and enemy.move == null and enemy.dodges():
		enemy.dodge(by.position)
		return
	if not holds and _data.has("victim") and enemy.can_be_grabbed(by):
		_grab()
	elif enemy.held_by == null and enemy.move != null and not enemy.move.holds and randf() < BREAK_CHANCE:
		enemy.move.finish()
	if enemy.held_by == null and enemy.move == null:
		enemy.figure.look_towards(-_side * 100)
	var push: float = FightStyle.INFO[by.style].push * (EXTRA_PUSH if id in PUSHING else 1.0)
	by.battle.play_hit("")
	by.strike_with_move(enemy, _damage, push, _data.zone)
	if enemy.is_alive and id in HEAVY and enemy.can_be_grabbed(by) and randf() < DOWN_CHANCE:
		enemy.knock_down(DOWN_TIME)

## Ook als hij onderbroken wordt. Wie hij vasthield, komt dan los.
func finish() -> void:
	is_over = true
	if _has_enemy():
		enemy.let_go()
	by.end_move()
