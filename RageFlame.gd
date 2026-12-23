class_name RageFlame
extends Node2D

## De vlammen achter iemand met rage. Hoe meer rage, hoe groter. Ze worden één keer getekend en
## bewegen daarna alleen door ze te kantelen en te rekken, dat kost bijna niets.

const OUTER := Color("f2541b")
const INNER := Color("ffc83d")
const FLICKER := 11.0

# Punten rond het figuurtje, met de voeten op y = 0
const SHAPE: Array[Vector2] = [
	Vector2(-17, 2), Vector2(-27, -14), Vector2(-23, -24), Vector2(-32, -44), Vector2(-20, -40), Vector2(-24, -64),
	Vector2(-11, -56), Vector2(-9, -82), Vector2(1, -64), Vector2(12, -80), Vector2(13, -56), Vector2(26, -62),
	Vector2(21, -40), Vector2(32, -42), Vector2(23, -23), Vector2(27, -12), Vector2(17, 2)]

var _time := randf() * 10.0
var _size := 1.0

func _init() -> void:
	position.y = Figure.FEET
	hide()

func burn(level: int) -> void:
	_size = 0.82 + 0.16 * level
	show()

func _process(delta: float) -> void:
	if visible:
		_time += delta
		scale = Vector2(1 + sin(_time * FLICKER * 0.7) * 0.05, 1 + sin(_time * FLICKER) * 0.08) * _size
		skew = sin(_time * FLICKER * 0.6) * 0.09

func _draw() -> void:
	var pen := Pen.new()
	var shape := PackedVector2Array(SHAPE)
	pen.draw_colored_polygon(shape, OUTER)
	shape.append(shape[0])
	pen.draw_polyline(shape, Figure.INK, 2.5)
	pen.draw_set_transform(Vector2.ZERO, 0, Vector2(0.78, 0.8))
	pen.draw_colored_polygon(PackedVector2Array(SHAPE), INNER)
	pen.flush(self)
