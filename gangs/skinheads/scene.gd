extends DonScene

## De staalfabriek: gloeiend staal stroomt uit de gietpan, tandwielen draaien en vonken spatten rond.

const ROUND := 8.0

func moment() -> float:
	return 1.4

func eyes() -> Array:
	return [[Vector2(266, 340), Color("8a685b")], [Vector2(375, 340), Color("805f54")]]

func _pour(t: float) -> float:
	return bump(fmod(t, ROUND), 0.6, 1.6, 6, 7)

func still(s: Sketch) -> void:
	s.sky([[0, Color("131a18")], [0.6, Color("2f3f2c")], [1, Color("14100c")]])
	s.glow(680, 200, 300, Color("6cb644"), 0.3)
	for i in range(5):
		s.box(i * 190 - 30, -40, 26, 1100, Color("1a211d"), 6)
	s.box(-30, 96, 860, 34, Color("232c26"), 7)
	for i in range(18):
		s.dot(i * 48, 113, 5, Color("56664f"))

func back(s: Sketch, t: float) -> void:
	var pour := _pour(t)
	s.glow(130, 640, 460, Color("ff8a1c"), 0.35 + 0.4 * pour + 0.04 * sin(t * 12))
	_draw_gear(s, 690, 300, 105, 12, t * 0.5, Color("4c6b46"))
	_draw_gear(s, 590, 175, 58, 8, -t * 0.75 + 0.3, Color("6b7f62"))
	_draw_gear(s, 745, 500, 76, 10, -t * 0.6, Color("5d6f58"))
	s.line([Vector2(130, 60), Vector2(130, 190)], Color("8a948a"), 12)
	s.scaled(130, 250, 1, 0.5 * pour)
	s.part("gietpan", func(on: Sketch):
		on.line([Vector2(-74, 0), Vector2(-60, -66), Vector2(60, -66), Vector2(74, 0)], Color("8a948a"), 13)
		on.shape("M-86,-10H86L62,130H-62Z", Color("39443b"), 9)
		on.box(-90, -22, 180, 26, Color("55624f"), 7)
		on.dot(0, -10, 74, Color("ffb63a"), 5, 11))
	s.pop()
	if pour > 0.3:
		var wide := 30 * pour + 4 * sin(t * 18)
		s.box(206 - wide / 2, 300, wide, 440, Color("ff7a14"), 0, 12)
		s.box(206 - wide / 4, 300, wide / 2, 440, Color("ffe37a"), 0, 8)
		s.glow(206, 500, 160, Color("ffa62e"), 0.5)
	s.part("bak", func(on: Sketch):
		on.box(40, 720, 250, 300, Color("2c342d"), 9)
		on.dot(165, 724, 118, Color("ff9a24"), 7, 22)
		on.dot(165, 724, 80, Color("ffe37a"), 0, 11))
	if pour > 0.4:
		_draw_sparks(s, t, 34, 1, Vector2(206, 716), 560)
	s.smoke(700, 860, t, Color("8fa287"), 7, 420, 80, 0.2)

func _draw_gear(s: Sketch, x: float, y: float, radius: float, teeth: int, turn: float, color: Color) -> void:
	s.scaled(x, y, 1, turn)
	s.part(radius, func(on: Sketch):
		for i in range(teeth):
			on.scaled(0, 0, 1, i * TAU / teeth)
			on.box(-radius * 0.15, -radius * 1.2, radius * 0.3, radius * 0.4, color, 6)
			on.pop()
		on.dot(0, 0, radius, color, 7)
		for i in range(5):
			var hole := Vector2.from_angle(i * TAU / 5) * radius * 0.58
			on.dot(hole.x, hole.y, radius * 0.2, Color("151b17"), 5)
		on.dot(0, 0, radius * 0.22, Color("151b17"), 5))
	s.pop()

func _draw_sparks(s: Sketch, t: float, count: int, seed_number: int, from: Vector2, speed: float) -> void:
	for i in range(count):
		var p := fposmod(t * 0.9 + rnd(i + seed_number), 1)
		var way := Vector2.from_angle(-PI / 2 + (rnd(i * 5 + seed_number) - 0.5) * 2.3) * speed * (0.5 + rnd(i * 7 + seed_number))
		var next := p + 0.035
		s.dash(from + way * p + Vector2(0, 520 * p * p), from + way * next + Vector2(0, 520 * next * next),
			Color("fff0a8") if p < 0.5 else Color("ff9d2e"), 5 * (1 - p) + 1.5)

func light(s: Sketch, t: float) -> void:
	side_light(s, false, 330, Color(1, 0.51, 0.08, 0.2 + 0.4 * _pour(t) + 0.05 * sin(t * 14)))

func front(s: Sketch, t: float) -> void:
	_draw_sparks(s, t, 12, 50, Vector2(760, 940), 620)
	s.glow(770, 940, 170, Color("ffd46b"), 0.5 + 0.3 * sin(t * 30))
	if _pour(t) > 0.4:
		_draw_sparks(s, t, 8, 80, Vector2(60, 960), 480)
