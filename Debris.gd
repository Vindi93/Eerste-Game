class_name Debris
extends Node2D

## Scherven en splinters als er in een gevecht iets breekt. Ze spatten weg en blijven op de vloer
## liggen. Het is alleen om te zien, niemand struikelt erover.
## Hangt aan de BattleGround, onder iedereen. Net als bij Blood wordt wat op de vloer ligt maar één
## keer getekend, en gaat alles samen in twee opdrachten naar de videokaart.

const FLIGHT := 0.35           # seconden tot alles ligt
const PIECES := 7              # per voorwerp
const MOST_PIECES := 140       # daarna verdwijnen de oudste

var _floor: Rect2
var _unit_scale: float
var _random := RandomNumberGenerator.new()   # eigen toeval, zodat scherven niets aan het gevecht veranderen
var _flying: Array[Piece] = []
var _lying: Array[Piece] = []
var _ground := Blood.Layer.new()
var _air := Blood.Layer.new()

func _init(floor_rect: Rect2, unit_scale: float) -> void:
	_floor = floor_rect
	_unit_scale = unit_scale
	_air.z_index = 1   # voor de figuurtjes langs
	add_child(_ground)
	add_child(_air)
	set_process(false)

## Er breekt iets boven deze plek op de vloer
func burst(place: Vector2, color: Color) -> void:
	for i in range(PIECES):
		var piece := Piece.new()
		var away := Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(10, 42) * _unit_scale
		piece.from = place
		piece.to = (place + away * Vector2(1, Blood.FLATTEN)).clamp(_floor.position, _floor.end)
		piece.color = color.lightened(_random.randf() * 0.35)
		var turn := _random.randf() * TAU
		for corner in range(3):
			piece.shape.append(Vector2.from_angle(turn + corner * TAU / 3 + _random.randf() * 0.9) * _random.randf_range(2.0, 5.0) * _unit_scale)
		_flying.append(piece)
	set_process(true)

func _process(delta: float) -> void:
	_air.clear()
	var still_flying: Array[Piece] = []
	for piece in _flying:
		piece.time += delta
		var f := piece.time / FLIGHT
		if f >= 1:
			_lying.append(piece)
			continue
		still_flying.append(piece)
		var height := lerpf(34, 0, f) + sin(f * PI) * 16
		_air.add_blob(piece.from.lerp(piece.to, f) - Vector2(0, height * _unit_scale), 1.0, piece.shape, piece.color)
	_air.queue_redraw()
	if still_flying.size() < _flying.size():
		_draw_lying()
	_flying = still_flying
	set_process(not _flying.is_empty())

func _draw_lying() -> void:
	_lying = _lying.slice(maxi(0, _lying.size() - MOST_PIECES))
	_ground.clear()
	for piece in _lying:
		_ground.add_blob(piece.to, 1.0, piece.shape, piece.color)
	_ground.queue_redraw()

class Piece:
	var from: Vector2
	var to: Vector2
	var shape := PackedVector2Array()
	var color: Color
	var time := 0.0
