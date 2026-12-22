class_name Blood
extends Node2D

## Bloed in een gevecht: druppels die rondvliegen, spetters op de vloer en een plas onder wie valt.
## Hangt aan de BattleGround, zodat iedereen en alle meubels eroverheen staan.
##
## Alles wat op de vloer ligt wordt één keer getekend en blijft dan staan. Alleen druppels in de
## lucht en plassen die nog groeien worden elk beeld opnieuw getekend, samen in twee opdrachten
## voor de videokaart. Zo blijft een groot gevecht soepel lopen.

const FRESH := Color("d3202a")
const DRIED := Color("8a1019")
const SHINE := Color("f0747a")

const MAX_DROPS := 90          # tegelijk in de lucht
const STAINS_PER_LAYER := 30
const MAX_LAYERS := 10         # daarna verdwijnen de oudste spetters
const STAIN_CHANCE := 0.45     # niet elke druppel laat een spetter achter
const GRAVITY := 700.0
const FLATTEN := 0.42          # de vloer zie je schuin van boven
const POOL_TIME := 1.3

var _floor: Rect2
var _unit_scale: float
var _random := RandomNumberGenerator.new()   # eigen toeval, zodat bloed niets aan het gevecht verandert
var _drops: Array[Drop] = []
var _growing: Array[Pool] = []
var _layers: Array[Layer] = []   # spetters, de nieuwste als laatste
var _pools := Layer.new()
var _wet := Layer.new()          # plassen die nog groeien
var _air := Layer.new()

func _init(floor_rect: Rect2, unit_scale: float) -> void:
	_floor = floor_rect
	_unit_scale = unit_scale
	_air.z_index = 1   # voor de figuurtjes langs
	add_child(_pools)
	add_child(_wet)
	add_child(_air)

## Druppels die wegvliegen van een klap. feet is de plek op de vloer, amount loopt van 0 tot 1.
func splash(feet: Vector2, direction: Vector2, amount: float) -> void:
	for i in range(roundi(lerpf(2, 9, clampf(amount, 0, 1)))):
		if _drops.size() >= MAX_DROPS:
			return
		var drop := Drop.new()
		drop.place = feet
		drop.speed = (direction.rotated(_random.randf_range(-0.7, 0.7)) * _random.randf_range(40, 190)) * _unit_scale
		drop.speed.y *= FLATTEN
		drop.height = _random.randf_range(28, 46) * _unit_scale
		drop.rise = _random.randf_range(20, 170) * _unit_scale
		drop.size = _random.randf_range(1.6, 3.4) * _unit_scale
		_drops.append(drop)

## Eén druppel op de vloer, van iemand die zwaar gewond rondloopt
func drip(feet: Vector2) -> void:
	_add_stain(feet + Vector2(_random.randf_range(-7, 7), _random.randf_range(-3, 3)) * _unit_scale,
		_random.randf_range(2.2, 4) * _unit_scale)

## Een plas die langzaam groter wordt
func pool(place: Vector2) -> void:
	var made := Pool.new()
	made.place = place.clamp(_floor.position, _floor.end)
	made.size = _random.randf_range(27, 35) * _unit_scale
	made.shape = _blob_shape(32, 0.28)
	_growing.append(made)

func _process(delta: float) -> void:
	if not _drops.is_empty():
		_move_drops(delta)
	if not _growing.is_empty():
		_grow_pools(delta)

func _move_drops(delta: float) -> void:
	_air.clear()
	var flying: Array[Drop] = []
	for drop in _drops:
		drop.place += drop.speed * delta
		drop.rise -= GRAVITY * _unit_scale * delta
		drop.height += drop.rise * delta
		if drop.height > 0:
			flying.append(drop)
			_air.add_drop(drop.place - Vector2(0, drop.height), drop.speed - Vector2(0, drop.rise), drop.size)
		elif _random.randf() < STAIN_CHANCE:
			_add_stain(drop.place, drop.size * _random.randf_range(1.4, 2.6))
	_drops = flying
	_air.queue_redraw()

func _grow_pools(delta: float) -> void:
	_wet.clear()
	var still_growing: Array[Pool] = []
	for p in _growing:
		p.time += delta
		if p.time < POOL_TIME:
			still_growing.append(p)
			_draw_pool(_wet, p)
		else:
			_draw_pool(_pools, p)
			_pools.queue_redraw()
	_growing = still_growing
	_wet.queue_redraw()

func _draw_pool(layer: Layer, p: Pool) -> void:
	var size := p.size * sqrt(clampf(p.time / POOL_TIME, 0.02, 1))
	layer.add_blob(p.place, size, p.shape, DRIED)
	layer.add_blob(p.place, size * 0.88, p.shape, FRESH)
	layer.add_blob(p.place + Vector2(-0.38, -0.16) * size, size * 0.2, p.shape, SHINE)

func _add_stain(place: Vector2, size: float) -> void:
	if not _floor.has_point(place):
		return
	if _layers.is_empty() or _layers[-1].count >= STAINS_PER_LAYER:
		_add_layer()
	var layer := _layers[-1]
	layer.count += 1
	layer.add_blob(place, size, _blob_shape(12, 0.3), DRIED if _random.randf() < 0.4 else FRESH)
	layer.queue_redraw()

func _add_layer() -> void:
	var layer := Layer.new()
	add_child(layer)
	move_child(layer, 0)   # onder de plassen
	_layers.append(layer)
	if _layers.size() > MAX_LAYERS:
		var oldest: Layer = _layers.pop_front()
		var tween := oldest.create_tween()
		tween.tween_property(oldest, "modulate:a", 0.0, 1.0)
		tween.tween_callback(oldest.queue_free)

## Punten rond een vlek met een golvende rand
func _blob_shape(count: int, roughness: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var wide := _random.randf() * TAU
	var small := _random.randf() * TAU
	for i in range(count):
		var angle := TAU * i / count
		var reach := 1 + roughness * (sin(angle * 2 + wide) + sin(angle * 5 + small)) / 2
		points.append(Vector2.from_angle(angle) * Vector2(1, FLATTEN) * reach)
	return points

class Drop:
	var place: Vector2    # op de vloer
	var speed: Vector2
	var height: float     # boven de vloer
	var rise: float
	var size: float

class Pool:
	var place: Vector2
	var size: float
	var shape: PackedVector2Array
	var time := 0.0

## Verzamelt vlekken en tekent ze in één keer. Vlekken veranderen steeds van vorm en aantal,
## daarom gaat dit niet met een Pen, die bewaart elke reeks vormen.
class Layer extends Node2D:
	var count := 0
	var _points := PackedVector2Array()
	var _colors := PackedColorArray()
	var _triangles := PackedInt32Array()

	func clear() -> void:
		_points.clear()
		_colors.clear()
		_triangles.clear()

	func add_blob(place: Vector2, size: float, shape: PackedVector2Array, color: Color) -> void:
		var middle := _points.size()
		_points.append(place)
		_colors.append(color)
		for i in range(shape.size()):
			_points.append(place + shape[i] * size)
			_colors.append(color)
			_triangles.append_array([middle, middle + 1 + i, middle + 1 + (i + 1) % shape.size()])

	## Druppel in de lucht, met een staart achter zich aan
	func add_drop(place: Vector2, speed: Vector2, size: float) -> void:
		var along := speed.normalized() * size
		var side := along.orthogonal()
		var first := _points.size()
		_points.append_array([place - along * 2.6, place + side, place + along, place - side])
		_colors.append_array([DRIED, FRESH, FRESH, FRESH])
		_triangles.append_array([first, first + 1, first + 3, first + 1, first + 2, first + 3])

	func _draw() -> void:
		if not _points.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _triangles, _points, _colors)
