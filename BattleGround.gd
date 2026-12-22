class_name BattleGround
extends Node2D

## Tekent de straat waarop gevochten wordt, met bovenaan een muur waar de titel op staat.

const WALL := Color("4a3f63")
const WALL_DOTS := Color("5b4e78")
const CURB := Color("c9c4dd")
const STREET := Color("8f89ab")
const PUDDLES := Color("7f799b")

var _size: Vector2
var _wall_height: float

func _init(size: Vector2, wall_height: float) -> void:
	_size = size
	_wall_height = wall_height

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), STREET)
	draw_rect(Rect2(0, 0, _size.x, _wall_height), WALL)
	# Stippen zoals in gedrukte strips, naar onderen steeds kleiner
	var row := 0
	for y in range(8, int(_wall_height), 16):
		for x in range(8 * (row % 2), int(_size.x) + 8, 16):
			draw_circle(Vector2(x, y), 6.0 * (1.0 - y / _wall_height), WALL_DOTS)
		row += 1
	draw_rect(Rect2(0, _wall_height, _size.x, 22), CURB)
	draw_rect(Rect2(0, _wall_height - 4, _size.x, 5), Figure.INK)
	draw_rect(Rect2(0, _wall_height + 20, _size.x, 4), Figure.INK)
	# Plassen, steeds op dezelfde plek
	for i in range(14):
		var place := Vector2(fmod(i * 211.0 + 60, _size.x), _wall_height + 70 + fmod(i * 167.0, _size.y - _wall_height - 100))
		draw_set_transform(place, 0, Vector2(1, 0.2))
		draw_circle(Vector2.ZERO, 34, PUDDLES)
	draw_set_transform(Vector2.ZERO)
