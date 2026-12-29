extends DonScene

## Achtervolging op zee: hij staat aan het roer van zijn speedboot, met de politie en een helikopter
## achter zich aan.

const BLUE := Color("3a7aff")
const RED := Color("ff3a4a")
const FOAM := Color("eefaff")
const METAL := Color("cfd8e6")
const CIGAR := Vector2(445, 546)

func moment() -> float:
	return 2.3

func neck() -> float:
	return 575.0

func eyes() -> Array:
	return [[Vector2(260, 340), Color("b98058")], [Vector2(382, 340), Color("8a655a")]]

func head(t: float) -> Vector2:
	return Vector2(-10 * sin(t * 1.1), 6 * sin(t * 1.7 + 1))

func _tilt(t: float) -> float:
	return 0.055 * sin(t * 1.1)

func _wave(t: float) -> float:
	return 16 * sin(t * 1.7)

func _is_blue(t: float) -> bool:
	return sin(t * 9) > 0

func back(s: Sketch, t: float) -> void:
	var blue := _is_blue(t)
	s.scaled(400, 500, 1.12, _tilt(t))
	s.push(-400, -500 + _wave(t))
	s.sky([[0, Color("1a1450")], [0.4, Color("7a2a8a")], [0.56, Color("ff7aa0")], [0.565, Color("16396a")], [1, Color("0e1c40")]])
	s.part("stad", func(on: Sketch):
		for i in range(30):
			on.dot(rnd(i) * 800, rnd(i * 3) * 300, 2.4, Color.WHITE)
		city(on, 562, Color("2c1a5a"), 7, 230, 56, Color("ffb0d8")))
	for i in range(26):
		var k := pow(1 - fposmod(i / 26.0 + t * 0.22, 1), 2.4)
		var x := 400 + (rnd(i * 3) - 0.5) * 1500 * k
		s.dash(Vector2(x - 60 * k, 568 + 440 * k), Vector2(x + 60 * k, 568 + 440 * k), Color(0.59, 0.86, 1, 0.5), 7 * k + 1)
	for side in [-1, 1]:   # het schuim achter zijn boot
		for i in range(12):
			var k := pow(1 - fposmod(i / 12.0 + t * 0.45, 1), 2)
			s.drop(400 + side * (30 + 420 * k), 572 + 330 * k, 66 * k + 4, Color(0.92, 0.98, 1, 0.8), 30 * k + 3)
	_draw_boat(s, t, 120, 600, 1.15, 0, blue)
	_draw_boat(s, t, 690, 590, 0.95, 2, blue)
	_draw_helicopter(s, t, blue)
	s.pop()
	s.pop()

func _draw_boat(s: Sketch, t: float, x: float, y: float, size: float, i: int, blue: bool) -> void:
	s.scaled(x + 26 * sin(t * 0.9 + i), y + 9 * sin(t * 4 + i), size, 0.06 * sin(t * 3 + i))
	s.glow(0, -70, 230, BLUE if blue else RED, 0.8)
	s.part("boot", func(on: Sketch):
		on.shape("M-40,40C-90,20 -130,24 -160,60C-110,56 -70,66 -40,70Z", FOAM, 0)
		on.shape("M40,40C90,20 130,24 160,60C110,56 70,66 40,70Z", FOAM, 0)
		on.shape("M-78,-6L0,70L78,-6L56,-34H-56Z", Color("f4f6fa"), 7)
		on.shape("M-60,0L0,54L60,0Z", Color("2a4a9a"), 0)
		on.shape("M-44,-34L-34,-80H34L44,-34Z", Color("7ac0e0"), 7))
	for k in range(7):
		s.dot(-72 + k * 24, 62 + 5 * sin(t * 9 + k * 2), 24, FOAM, 0, 17)
	s.box(-30, -98, 28, 18, BLUE if blue else Color("1a2a5a"), 5)
	s.box(2, -98, 28, 18, Color("5a1a2a") if blue else RED, 5)
	s.pop()

func _draw_helicopter(s: Sketch, t: float, blue: bool) -> void:
	var x := 610 + 120 * sin(t * 0.5)
	var y := 190 + 26 * sin(t * 1.2)
	var aim := 160 * sin(t * 0.8)
	s.poly([Vector2(x - 20, y + 40), Vector2(x + 6, y + 40), Vector2(430 + aim, 660), Vector2(250 + aim, 660)], Color(1, 1, 0.86, 0.22))
	s.scaled(x, y, 1.1, 0.08 * sin(t * 0.5))
	s.part("helikopter", func(on: Sketch):
		on.line([Vector2(40, 0), Vector2(130, -16)], Color("1a1430"), 13)
		on.shape("M-60,14C-60,-26 0,-36 44,-14C50,16 20,34 -20,34C-44,34 -58,28 -60,14Z", Color("1a1430"), 6)
		on.shape("M-54,8C-50,-16 -30,-22 -14,-22V8Z", Color("8ad0f0"), 4)
		on.line([Vector2(-6, -26), Vector2(-6, -44)], Color("1a1430"), 8))
	var spin := Vector2.from_angle(t * 30) * 18
	s.dash(Vector2(130, -16) - spin, Vector2(130, -16) + spin, Color("cfd8f0"), 5)
	s.drop(-6, -46, 120 * absf(cos(t * 21)) + 12, Color(0.86, 0.9, 1, 0.75), 4)
	s.dot(-20, 40, 7, BLUE if blue else RED)
	s.pop()

func light(s: Sketch, t: float) -> void:
	var blue := _is_blue(t)
	for right in [false, true]:
		side_light(s, right, 230, Color(BLUE, 0.4) if blue != right else Color(RED, 0.34))

func on_face(s: Sketch, t: float) -> void:
	s.dot(CIGAR.x, CIGAR.y, 13 + 3 * sin(t * 3), Color(1, 0.75, 0.27, 0.45 + 0.4 * sin(t * 3)))

func front(s: Sketch, t: float) -> void:
	var mouth := DON + CIGAR + head(t)
	s.smoke(mouth.x + 17, mouth.y - 16, t * 1.4, Color("ffe6f2"), 8, 420, 34, 0.4, 60, 0.17)
	s.scaled(400, 940 + _wave(t) * 0.4, 1, -_tilt(t) * 0.6)
	s.part("dashboard", func(on: Sketch):
		on.shape("M-460,-20C-300,-70 300,-70 460,-20V200H-460Z", Color("f7f2f8"), 10)
		on.curve("M-460,20C-300,-30 300,-30 460,20", Color("ff4a9a"), 14))
	s.scaled(0, 0, 1, 0.4 * sin(t * 1.1))
	s.part("stuur", func(on: Sketch):
		on.ring(0, 0, 104, INK, 32)
		on.ring(0, 0, 104, Color("8a4a26"), 18)
		for i in range(3):
			on.scaled(0, 0, 1, i * TAU / 3)
			on.box(-8, -96, 16, 96, METAL, 5)
			on.pop()
		on.dot(0, 0, 26, METAL, 7))
	s.pop()
	s.pop()
	for i in range(16):
		var p := fposmod(t * 1.3 + rnd(i), 1)
		var side := 1 if i % 2 else -1
		s.drop(400 + side * (430 - 170 * p * rnd(i * 3)), 930 - 430 * p * rnd(i * 5) + 330 * p * p, 13 * (1 - p) + 2, Color(0.94, 0.99, 1, 0.85))
