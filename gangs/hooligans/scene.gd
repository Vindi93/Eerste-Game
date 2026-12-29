extends DonScene

## Het fakkelvak: een springende tribune vol sjaals, met oranje fakkels en rook.

const BEAT := 4.2
const FLARES := [Vector2(92, 330), Vector2(716, 300)]
const ORANGE := Color("ff8a2a")

func moment() -> float:
	return 1.7

func neck() -> float:
	return 555.0

func eyes() -> Array:
	return [[Vector2(267, 340), Color("8a685b")], [Vector2(376, 340), Color("805f54")]]

func head(t: float) -> Vector2:
	return Vector2(0, -9 * absf(sin(t * BEAT)))

func still(s: Sketch) -> void:
	s.sky([[0, Color("1b1626")], [0.45, Color("6e3214")], [1, Color("26140f")]])
	for x in [120, 680]:
		s.box(x - 6, -40, 12, 200, Color("15101a"))
		for k in range(6):
			var lamp := Vector2(x - 50 + k % 3 * 50, 34 + k / 3 * 44)
			s.glow(lamp.x, lamp.y, 100, Color("fff2c8"), 0.35)
			s.box(lamp.x - 20, lamp.y - 17, 40, 34, Color("fff7dd"), 5, 5)

func back(s: Sketch, t: float) -> void:
	s.glow(110, 420, 380, Color("ff7a1a"), 0.6 + 0.1 * sin(t * 13))
	s.glow(700, 390, 380, Color("ff7a1a"), 0.6 + 0.1 * sin(t * 11))
	_draw_row(s, t, 330, 15, 0.72, Color("54281a"), 26, 1, false)
	_draw_row(s, t, 420, 13, 0.9, Color("3c1d1a"), 32, 20, true)
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in range(21):
		var wave := 9 * sin(t * 3 + i * 0.6)
		top.append(Vector2(180 + i * 22, 176 + wave))
		bottom.append(Vector2(180 + i * 22, 268 + wave))
	for i in range(20):
		s.draw_colored_polygon(PackedVector2Array([top[i], top[i + 1], bottom[i + 1], bottom[i]]), Color("17264a"))
	bottom.reverse()
	top.append_array(bottom)
	top.append(top[0])
	s.draw_round_line(top, INK, 7)

func words(canvas: CanvasItem, t: float) -> void:
	canvas.draw_string(TitleLogo.FONT, Vector2(180, 246 + 5 * sin(t * 3 + 6)), "DOCK DOGS", HORIZONTAL_ALIGNMENT_CENTER, 440, 66, Color("ffb452"))

func near(s: Sketch, t: float) -> void:
	_draw_row(s, t, 540, 11, 1.15, Color("2a1518"), 36, 40, true)
	for i in range(2):
		_draw_flare(s, t, FLARES[i], i)
	_draw_row(s, t, 690, 9, 1.45, Color("1a0f14"), 40, 60, false)

## Een rij springende supporters met de armen omhoog, sommige met een sjaal
func _draw_row(s: Sketch, t: float, y: float, count: int, size: float, color: Color, jump: float, seed_number: int, scarves: bool) -> void:
	for i in range(count):
		var x := -20 + i * 840.0 / (count - 1)
		var up := -jump * absf(sin(t * BEAT + rnd(i + seed_number) * 1.6))
		var arms := rnd(i * 3 + seed_number) > 0.45
		s.push(x, y + up)
		s.part([color, size, arms], _draw_fan.bind(color, size, arms))
		if scarves and arms and i % 2:
			s.push(0, 5 * sin(t * 5 + i))
			s.part("sjaal", _draw_scarf)
			s.pop()
		s.pop()

func _draw_fan(on: Sketch, color: Color, size: float, arms: bool) -> void:
	on.scaled(0, 0, size)
	on.dot(0, 0, 26, color, 0, 32)
	on.box(-9, 20, 18, 30, color)
	on.shape("M-62,110C-60,56 -30,44 0,44C30,44 60,56 62,110V240H-62Z", color, 0)
	on.pop()
	if arms:
		for side in [-1, 1]:
			on.line([Vector2(side * 26, 60), Vector2(side * 34, -36)], color, 14)

func _draw_scarf(on: Sketch) -> void:
	on.box(-48, -52, 96, 24, Color("ee9a2b"), 4)
	for x in [-30, 0, 30]:
		on.box(x - 7, -50, 14, 20, Color("1b2a4c"))

func _draw_flare(s: Sketch, t: float, at: Vector2, i: int) -> void:
	var side := 1 if i else -1
	s.smoke(at.x, at.y, t * 1.2 + i, ORANGE, 13, 460, 120, 0.4, -90 * side, 0.17)
	s.line([at, at + Vector2(14 * side, 100)], Color("c22a1c"), 14)
	s.glow(at.x, at.y - 6, 130, Color("ffe28a"), 0.9)
	for k in range(9):
		var p := fposmod(t * 2.4 + k / 9.0, 1)
		var way := Vector2.from_angle(k * 2.4 + i)
		s.drop(at.x + way.x * 80 * p, at.y - 20 + way.y * 60 * p + 60 * p * p, 6 * (1 - p), Color("fff3b0"))
	s.dot(at.x, at.y - 6, 15, Color.WHITE)

func light(s: Sketch, t: float) -> void:
	for i in range(2):
		side_light(s, i == 1, 220, Color(1, 0.51, 0.12, 0.42 + 0.12 * sin(t * 13 + i)))

func front(s: Sketch, t: float) -> void:
	s.smoke(-20, 960, t, Color("ff9a45"), 9, 260, 150, 0.3, 200, 0.1)
	s.smoke(820, 980, t + 2, Color("ff9a45"), 9, 260, 150, 0.28, -200, 0.1)
	for i in range(24):
		var p := fposmod(t * 0.25 + rnd(i), 1)
		s.drop(rnd(i * 3) * 800 + 40 * sin(t + i), 960 - 900 * p, 4 * (1 - p) + 1, Color("ffd98a"))
