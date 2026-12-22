class_name CityGround
extends Node2D

## Tekent wat er achter de stadsblokken ligt: de straten, de skyline erboven en het water eronder.

const SKY := Color("2d2640")
const SKYLINE := [Color("3a3154"), Color("4a3f63")]
const SKYLINE_LIGHT := Color("8d7f6a")
const STREET := Color("4b4860")
const STREET_LINES := Color("8f89ab")
const WATER := Color("2b4a63")
const WAVES := Color("47718c")

var _screen: Vector2
var _city: Rect2
var _tile: float

func _init(screen: Vector2, city: Rect2, tile_size: float) -> void:
	_screen = screen
	_city = city
	_tile = tile_size

func _draw() -> void:
	# Straat rondom de stad, over de hele breedte van het scherm
	var top := _city.position.y - 10
	var bottom := _city.end.y + 10
	draw_rect(Rect2(Vector2.ZERO, _screen), SKY)
	_draw_skyline(top)
	draw_rect(Rect2(0, top, _screen.x, bottom - top), STREET)
	draw_line(Vector2(0, top), Vector2(_screen.x, top), Figure.INK, 4)

	# Witte strepen midden op elke straat
	var dash := _tile * 0.16
	for x in range(1, roundi(_city.size.x / _tile)):
		var px := _city.position.x + x * _tile
		draw_dashed_line(Vector2(px, _city.position.y), Vector2(px, _city.end.y), STREET_LINES, maxf(1, _tile * 0.02), dash)
	for y in range(1, roundi(_city.size.y / _tile)):
		var py := _city.position.y + y * _tile
		draw_dashed_line(Vector2(_city.position.x, py), Vector2(_city.end.x, py), STREET_LINES, maxf(1, _tile * 0.02), dash)

	draw_rect(Rect2(0, bottom, _screen.x, _screen.y - bottom), WATER)
	draw_rect(Rect2(0, bottom, _screen.x, 12), BattleGround.CURB)
	draw_line(Vector2(0, bottom), Vector2(_screen.x, bottom), Figure.INK, 4)
	draw_line(Vector2(0, bottom + 12), Vector2(_screen.x, bottom + 12), Figure.INK, 4)
	var row := 0
	for y in range(int(bottom) + 40, int(_screen.y), 34):
		for x in range(-60 + 70 * (row % 2), int(_screen.x), 140):
			draw_arc(Vector2(x, y), 14, 0.3, PI - 0.3, 8, WAVES, 3)
			draw_arc(Vector2(x + 27, y), 14, 0.3, PI - 0.3, 8, WAVES, 3)
		row += 1

func _draw_skyline(ground: float) -> void:
	# Twee rijen torens, steeds op dezelfde plek. Ze blijven onder de tekst bovenaan.
	var room := clampf(ground - MapController.TOP_MARGIN, 0, 190)
	if room < 30:
		return
	for layer in range(2):
		var x := -20.0
		var i := layer * 7
		while x < _screen.x:
			var w := 46.0 + fmod(i * 37.0, 44)
			var h := room * (0.45 + fmod(i * 0.37, 0.5)) * (1.0 if layer == 0 else 0.62)
			draw_rect(Rect2(x, ground - h, w, h), SKYLINE[layer])
			if layer == 1:
				for wy in range(int(ground - h) + 12, int(ground) - 14, 20):
					for wx in range(int(x) + 9, int(x + w) - 12, 16):
						if (wx * 7 + wy * 3) % 5 < 2:
							draw_rect(Rect2(wx, wy, 6, 9), SKYLINE_LIGHT)
			x += w + (4.0 if layer == 0 else 14.0)
			i += 1
