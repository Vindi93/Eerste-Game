extends DonScene

## De werkkamer: koplampen trekken strepen door de luxaflex, een sigaar smeult in de asbak.

const WINDOW := Rect2(590, 70, 240, 520)
const BOOKS: Array[Color] = [Color("5d3a8c"), Color("7c2836"), Color("3b4a6b"), Color("8a6a35"), Color("40305e")]
const ROUND_TRIP := 7.0        # om de zoveel seconden komt er een auto langs
const DRIVE := 4.6
const BEAM := Color("ffe9b0")

func moment() -> float:
	return 1.2

func eyes() -> Array:
	return [[Vector2(262, 340), Color("8d6b5a")], [Vector2(377, 340), Color("7b5c53")]]

## Waar de strepen licht nu zijn, van 0 tot 1. Daarbuiten is er geen auto.
func _car(t: float) -> float:
	return fmod(t, ROUND_TRIP) / DRIVE

func still(s: Sketch) -> void:
	s.sky([[0, Color("241a3d")], [1, Color("120d20")]])
	for i in range(9):
		s.box(i * 100 - 20, -40, 4, 740, Color("1a122e"))
	s.box(-30, 60, 240, 760, Color("2c1c22"), 7)
	for row in range(5):
		s.box(-10, 84 + row * 145, 200, 124, Color("150e18"), 5)
		for i in range(8):
			var tall := 70 + rnd(i + row * 9) * 42
			s.box(6 + i * 23, 208 + row * 145 - tall, 21, tall, BOOKS[int(rnd(i * 3 + row) * 5)], 3)

func back(s: Sketch, t: float) -> void:
	var p := _car(t)
	s.box(WINDOW.position.x, WINDOW.position.y, WINDOW.size.x, WINDOW.size.y, Color("4c3d86"), 8)
	s.glow(700, 260, 210, Color("a58cff"), 0.55 + (0.4 * sin(p * PI) if p < 1 else 0.0))
	s.part("huizen", func(on: Sketch):
		for i in range(4):
			var tall := 110 + rnd(i + 4) * 130
			on.box(594 + i * 60, 586 - tall, 61, tall, Color("2b2158"))
			for j in range(12):
				if rnd(i * 31 + j) > 0.5 and j / 3 * 26 + 30 < tall:
					on.box(604 + i * 60 + j % 3 * 15, 600 - tall + j / 3 * 26, 8, 13, Color("ffd98a")))
	s.part("luxaflex", func(on: Sketch):
		for i in range(17):
			on.box(584, 76 + i * 30, 250, 15, Color("1c1431"), 2)
		on.line([Vector2(640, 70), Vector2(640, 590)], INK, 3))
	if p < 1:
		_beams(s, lerpf(-500, 1150, p), 190, 60, 52, Color(BEAM, 0.13))
	s.glow(120, 800, 330, Color("ffb648"), 0.4 + 0.02 * sin(t * 8))

func _beams(s: Sketch, x: float, half: float, top: float, step: float, color: Color) -> void:
	for i in range(16):
		var y := top + i * step
		s.convex(PackedVector2Array([Vector2(x - half, y), Vector2(x + half, y - 30), Vector2(x + half, y - 6), Vector2(x - half, y + 24)]), color)

func light(s: Sketch, t: float) -> void:
	if _car(t) < 1:
		_beams(s, lerpf(-580, 1070, _car(t)), 190, 20, 48, Color(BEAM, 0.38))
	side_light(s, false, 260, Color(1, 0.67, 0.24, 0.28))

func front(s: Sketch, t: float) -> void:
	s.part("bureau", func(on: Sketch):
		on.box(-30, 860, 860, 200, Color("4a2620"), 9)
		on.box(-30, 872, 860, 10, Color("7a4030"))
		on.box(96, 730, 14, 130, Color("c99a3a"), 5)
		on.shape("M20,740C24,676 180,676 184,740Z", Color("1f7a55"), 8)
		on.curve("M44,722C54,696 100,690 120,692", Color("57c795"), 6)
		on.dot(102, 862, 54, Color("c99a3a"), 7, 13)
		on.dot(664, 862, 74, Color("6f6a86"), 8, 20)
		on.dot(664, 856, 52, Color("322c46"), 0, 11)
		on.scaled(700, 846, 1, -0.3)
		on.box(-70, -12, 104, 24, Color("6b3f22"), 7, 9)
		on.box(-24, -12, 14, 24, Color("ffc83d"), 4)
		on.pop())
	s.scaled(700, 846, 1, -0.3)
	s.box(-72, -10, 15, 20, Color("e4572a").lerp(Color("ff8a3c"), 0.5 + 0.5 * sin(t * 2)), 4, 6)
	s.pop()
	s.smoke(634, 850, t, Color("cfc4ee"), 11, 560, 46, 0.32, 46, 0.1)
