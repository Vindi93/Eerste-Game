class_name HitEffects
extends Node2D

## Wat er te zien is als een klap aankomt: een flits met strepen, wat zweet en bloed, en stof als iemand op de
## grond valt. Alleen voor het oog. Het toeval is van hier, dus het verandert niets aan het gevecht.

const FLASH_TIME := 0.16
const DROP_TIME := 0.55
const DUST_TIME := 0.6
const HARD_HIT := 28.0       # bij zoveel schade is de flits op zijn gewone grootte
const GRAVITY := 420.0
const EDGE := Color("120a14")
const CORE := Color("fff8db")
const BLOOD := Color("b3161c")
const SWEAT := Color("eaf6ff")
const DUST := Color("d1c2a8")

var _random := RandomNumberGenerator.new()
var _hits: Array[Dictionary] = []
var _dust: Array[Dictionary] = []

## side = welke kant de klap op ging, size = de schaal van wie geraakt is
func hit(place: Vector2, side: float, damage: int, color: Color, size: float) -> void:
	var force := clampf(damage / HARD_HIT, 0.25, 1.3)
	var drops := []
	for i in int(5 + 9 * force):
		drops.append({"speed": Vector2(side * _random.randf_range(20, 190), _random.randf_range(-190, 30)) * size,
			"radius": _random.randf_range(0.9, 2.1) * size, "color": BLOOD if _random.randf() < 0.3 else SWEAT})
	var rays := range(9).map(func(_i): return [Vector2.from_angle(_random.randf() * TAU), _random.randf_range(0.5, 1)])
	_hits.append({"place": place, "time": 0.0, "force": force, "color": color, "size": size, "turn": _random.randf() * TAU, "drops": drops, "rays": rays})
	queue_redraw()

func land(place: Vector2, size: float) -> void:
	_dust.append({"place": place, "time": 0.0, "size": size,
		"puffs": range(12).map(func(_i): return Vector2(_random.randf_range(-1, 1), _random.randf()))})
	queue_redraw()

func _process(delta: float) -> void:
	if _hits.is_empty() and _dust.is_empty():
		return
	for effect in _hits + _dust:
		effect.time += delta
	_hits = _hits.filter(func(effect): return effect.time < DROP_TIME)
	_dust = _dust.filter(func(effect): return effect.time < DUST_TIME)
	queue_redraw()

func _draw() -> void:
	for cloud in _dust:
		var left: float = 1 - cloud.time / DUST_TIME
		var spread := 1 - left * left
		for puff: Vector2 in cloud.puffs:
			draw_circle(cloud.place + Vector2(puff.x * (16 + 26 * spread), -3 - 14 * puff.y * spread) * cloud.size,
				(4 + 8 * spread * puff.y) * cloud.size, Color(DUST, 0.26 * left), true, -1, true)
	for blow in _hits:
		var part: float = blow.time / FLASH_TIME
		if part < 1:
			_draw_flash(blow, part)
		for drop in blow.drops:
			var time: float = blow.time
			draw_circle(blow.place + drop.speed * time + Vector2(0, GRAVITY * blow.size * time * time),
				drop.radius * (1 - time / DUST_TIME), drop.color, true, -1, true)

func _draw_flash(blow: Dictionary, part: float) -> void:
	var radius: float = (7 + 9 * blow.force) * blow.size * (0.75 + 0.4 * sqrt(part))
	var alpha := minf(1, (1 - part) * 2.2)
	_draw_star(blow.place, radius * 1.22, blow.turn, Color(EDGE, alpha))
	_draw_star(blow.place, radius, blow.turn, Color(blow.color, alpha))
	_draw_star(blow.place, radius * 0.62, blow.turn, Color(CORE, alpha))
	for ray in blow.rays:
		var from: Vector2 = blow.place + ray[0] * radius * (1 + part)
		draw_line(from, from + ray[0] * radius * 0.6 * (1 - part) * ray[1], Color(1, 1, 1, 1 - part), 1.4 * blow.size * (1 - part) + 0.3, true)

func _draw_star(center: Vector2, radius: float, turn: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 18:
		points.append(center + Vector2.from_angle(turn + TAU * i / 18) * radius * (0.42 if i % 2 else 0.85 + 0.2 * sin(i * 5.0 + turn)))
	draw_colored_polygon(points, color)
