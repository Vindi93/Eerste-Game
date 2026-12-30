class_name TitleBrawl
extends Node2D

## Het straatgevecht op het startscherm: overal op de kade vecht iemand van de ene gang tegen iemand
## van een andere. Wie neergaat, blijft even liggen en dan komt de volgende. Dit is alleen beeld, er
## wordt niets berekend zoals in een echt gevecht. (0, 0) is links op de kade, op de stoeprand.

const SIZE := 2.25                 # zoveel groter dan in een gevecht
const SPACE := 232.0               # zo breed is de plek van één tweegevecht
const REACH := 47.0                # hoever de twee uit het midden staan
const WEAPONS := ["bat", "machete", "bat", "knife", "pipe", "crowbar", "", "katana", "broken_bottle"]
const BLOOD := [Color("8f0d12"), Color("b5121a"), Color("6d070c")]
const MAX_STAINS := 90

class Fighter:
	var figure: Figure
	var type := ""
	var lives := 3

class Duel:
	var middle := Vector2.ZERO
	var sides: Array[Fighter] = [null, null]
	var wait := 0.0
	var fallen := -1               # wie er op de grond ligt

var width := 720.0
var _duels: Array[Duel] = []
var _drops := []                   # vliegende druppels: [plek, snelheid, straal, hoogte van de grond, kleur]
var _stains := []                  # vlekken op de grond: [plek, straal, kleur]
var _ground := Node2D.new()
var _people := Node2D.new()
var _air := Node2D.new()

func _init() -> void:
	_ground.draw.connect(_draw_ground)
	_air.draw.connect(_draw_air)
	_people.y_sort_enabled = true
	for layer in [_ground, _people, _air]:
		add_child(layer)

## Verdeelt de gevechten over deze breedte
func arrange(new_width: float) -> void:
	var count := maxi(3, roundi(new_width / SPACE))
	if count == _duels.size() and is_equal_approx(width, new_width):
		return
	width = new_width
	for child in _people.get_children():
		child.queue_free()
	_duels.clear()
	_drops.clear()
	_stains.clear()
	for i in range(count):
		var duel := Duel.new()
		duel.middle = Vector2(width * (i + 0.5) / count, [2.0, 13.0, 5.0, 10.0][i % 4])
		duel.wait = randf_range(0.1, 0.9)
		_duels.append(duel)
		for side in range(2):
			_enter(duel, side)
			duel.sides[side].figure.position.x = _spot(duel, side).x
		for k in range(3):
			_stain(duel.middle + Vector2(randf_range(-80, 80), randf_range(-4, 14)), randf_range(5, 12))

func _spot(duel: Duel, side: int) -> Vector2:
	return duel.middle + Vector2(REACH * (1 if side else -1), 0)

## Een nieuw iemand voor deze kant, van een andere gang dan de tegenstander
func _enter(duel: Duel, side: int) -> void:
	var other := duel.sides[1 - side]
	var types := GangType.INFO.keys().filter(func(type): return other == null or type != other.type)
	var fighter := Fighter.new()
	fighter.type = types.pick_random()
	fighter.lives = randi_range(3, 5)
	var member := GangMember.recruit([], randf() < 0.15, fighter.type)
	var weapon: String = WEAPONS.pick_random()
	fighter.figure = Figure.new()
	# Bij het startscherm horen de getekende vechters, ook als je in gevechten de klassieke stijl koos
	var chosen := Style.fights
	if not Style.is_gritty():
		Style.fights = Style.GRITTY
	fighter.figure.show_member(member, GangType.INFO[fighter.type].color, fighter.type)
	Style.fights = chosen
	fighter.figure.held = weapon
	fighter.figure.guard = true
	fighter.figure.scale = Vector2.ONE * SIZE
	var from_left := side == 0
	fighter.figure.position = Vector2(-90.0 if from_left else width + 90, duel.middle.y - Figure.FEET * SIZE)
	fighter.figure.look_towards(100.0 if from_left else -100.0)
	_people.add_child(fighter.figure)
	duel.sides[side] = fighter

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for duel in _duels:
		_fight(duel, delta)
	_move_drops(delta)

func _fight(duel: Duel, delta: float) -> void:
	var ready := true
	for side in range(2):
		var figure := duel.sides[side].figure
		var goal := _spot(duel, side).x
		figure.walking = absf(figure.position.x - goal) > 1 and duel.fallen != side
		if figure.walking:
			figure.position.x = move_toward(figure.position.x, goal, 270 * delta)
			ready = false
	if not ready:
		return
	duel.wait -= delta
	if duel.wait > 0:
		return
	if duel.fallen >= 0:
		var down := duel.sides[duel.fallen].figure
		down.create_tween().tween_property(down, "modulate:a", 0.0, 0.5).finished.connect(down.queue_free)
		duel.sides[1 - duel.fallen].figure.taunt(false)
		_enter(duel, duel.fallen)
		duel.fallen = -1
		return
	var attacker := randi() % 2
	var target := duel.sides[1 - attacker]
	duel.sides[attacker].figure.punch()
	duel.wait = randf_range(0.42, 0.95)
	if randf() < 0.2:
		target.figure.dodge()
		return
	target.lives -= 1
	var away := 1.0 if attacker == 0 else -1.0
	var spot := _spot(duel, 1 - attacker)
	_spray(spot + Vector2(0, -118), away, 9 if target.lives > 0 else 20, duel.middle.y)
	if target.lives > 0:
		target.figure.take_hit()
		return
	target.figure.fall()
	_stain(spot + Vector2(away * 55, 5), 24)
	duel.sides[attacker].figure.taunt()
	duel.fallen = 1 - attacker
	duel.wait = randf_range(1.7, 2.8)

# ---------- Bloed ----------

func _spray(from: Vector2, away: float, amount: int, ground: float) -> void:
	for i in range(amount):
		_drops.append([from, Vector2(away * randf_range(40, 330), randf_range(-260, 40)), randf_range(2.0, 5.2), ground + randf_range(-6, 16), BLOOD.pick_random()])

func _stain(at: Vector2, radius: float) -> void:
	_stains.append([at, radius, BLOOD.pick_random()])
	if _stains.size() > MAX_STAINS:
		_stains.pop_front()
	_ground.queue_redraw()

func _move_drops(delta: float) -> void:
	if _drops.is_empty():
		return
	for drop in _drops:
		drop[1].y += 900 * delta
		drop[0] += drop[1] * delta
		if drop[0].y >= drop[3]:
			_stain(Vector2(drop[0].x, drop[3]), drop[2] * 1.3)
	_drops = _drops.filter(func(drop): return drop[0].y < drop[3])
	_air.queue_redraw()

func _draw_ground() -> void:
	for stain in _stains:
		_ground.draw_set_transform(stain[0], 0, Vector2(1.7, 0.42))
		_ground.draw_circle(Vector2.ZERO, stain[1], stain[2])
	_ground.draw_set_transform(Vector2.ZERO)

func _draw_air() -> void:
	for drop in _drops:
		_air.draw_line(drop[0], drop[0] - drop[1] * 0.022, drop[4], drop[2] * 1.5)
		_air.draw_circle(drop[0], drop[2], drop[4])
