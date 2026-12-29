extends DonScene

## De stier: uit het donker doemt een reusachtige stier op. Zijn ogen gloeien en hij snuift stoom.

const ROUND := 6.0
const HIDE := Color("33201e")
const DARK := Color("1f1214")

func moment() -> float:
	return 0.8

func neck() -> float:
	return 585.0

func eyes() -> Array:
	return [[Vector2(266, 357), Color("8f6147")], [Vector2(377, 357), Color("8f6147")]]

func shoulders() -> Array:
	return ["M6,744C-8,768 -14,790 -16,820H6", Color("291b1d"), Color("3a2418"), 13]

func head(t: float) -> Vector2:
	return Vector2(3 * sin(t * 0.9), 0)

func _snort(t: float) -> float:
	return bump(fmod(t, ROUND), 2.6, 2.9, 3.4, 4.2)

func _rise(t: float) -> float:
	return bump(fmod(t, ROUND), 0.4, 2, 4.8, 5.8)

func still(s: Sketch) -> void:
	s.sky([[0, Color("2a0f0c")], [0.55, Color("8a3414")], [1, Color("2a120c")]])
	for i in range(9):
		s.push(i * 100, 560)
		s.shape("M-46,0V-90C-46,-150 46,-150 46,-90V0Z", Color("1c0a0a"), 7, Color("5a2412"))
		s.pop()
	s.box(-30, 556, 860, 40, Color("5a2412"), 7)
	s.box(-30, 596, 860, 460, Color("a8521c"), 7)

func back(s: Sketch, t: float) -> void:
	var up := _rise(t)
	var snort := _snort(t)
	s.glow(400, 420, 500, Color("ff9a2a"), 0.4 + 0.3 * up)
	for i in range(8):
		s.scaled(40 + i * 104, 0, 1, 0.12 * sin(t * 2 + i))
		s.shape("M-34,-30H34V90L0,66L-34,90Z", Color("f5cf2a") if i % 2 else Color("8c1a26"), 6)
		s.pop()
	var shiver := snort * 2 * sin(t * 40)
	s.scaled(400 + shiver, lerpf(400, 350, up), lerpf(0.98, 1.1, up), 0.05 * sin(t * 1.1) + 0.05 * snort * sin(t * 16))
	s.shape("M-330,460C-340,120 -200,40 0,40C200,40 340,120 330,460Z", DARK, 10)
	for side in [-1, 1]:
		s.push(0, 0, Vector2(side, 1))
		s.part("hoorn", func(on: Sketch):
			on.shape("M120,-90C220,-80 320,-120 336,-300C400,-160 350,20 150,0Z", Color("f4e2b8"), 11)
			on.shape("M150,-20C270,-10 340,-90 350,-200C372,-100 330,16 150,0Z", Color("c99a5a"), 0)
			on.shape("M322,-240L336,-300C352,-270 360,-240 362,-214Z", Color("3a2418"), 0))
		s.scaled(226, 0, 1, 0.16 * sin(t * 3 + side))
		s.shape("M0,0C60,-30 130,-10 156,40C100,60 40,56 0,40Z", Color("2c1a1a"), 9)
		s.pop()
		s.pop()
	s.part("kop", func(on: Sketch):
		on.shape("M-226,-50C-236,-130 -100,-150 0,-150C100,-150 236,-130 226,-50C262,50 236,150 150,300C80,340 -80,340 -150,300C-236,150 -262,50 -226,-50Z", HIDE, 11)
		for i in range(9):
			on.scaled(-80 + i * 20, -132, 1, (i - 4) * 0.12)
			on.shape("M-14,0C-20,40 -4,60 0,84C10,56 18,36 14,0Z", DARK, 5)
			on.pop())
	for side in [-1, 1]:
		s.glow(side * 200, 60, 120, Color("ff4a1c"), 0.4 + 0.6 * up)
		s.push(side * 196, 50, Vector2(side, 1), 0.3 * side)
		s.part("oog", func(on: Sketch):
			on.shape("M-34,0C-20,-26 20,-26 36,4C16,20 -20,20 -34,0Z", Color("ffb02a"), 8)
			on.dot(4, -3, 9, Color("5a0c08"), 0, 14))
		s.pop()
	s.pop()
	for side in [-1, 1]:
		for k in range(9):
			var p := (fmod(t, ROUND) - 2.7 - k * 0.05) / 1.5
			if p > 0 and p < 1:
				s.glow(400 + side * (190 + 300 * sqrt(p) + 20 * sin(k * 3)), 560 + 110 * p + 34 * sin(k * 2.3), 60 + 150 * p, Color("ffecd6"), 0.5 * (1 - p))

func light(s: Sketch, t: float) -> void:
	var glowing := Color(1, 0.47, 0.12, 0.16 + 0.2 * _rise(t))
	s.blend(Rect2(-80, 0, 800, 420), glowing, Color(glowing, 0))

func front(s: Sketch, t: float) -> void:
	s.smoke(60, 990, t, Color("d08a4a"), 8, 230, 150, 0.35, 150, 0.12)
	s.smoke(760, 990, t + 4, Color("d08a4a"), 8, 230, 150, 0.35, -150, 0.12)
	for i in range(22):
		var p := fposmod(t * 0.22 + rnd(i), 1)
		s.drop(rnd(i * 3) * 800 + 40 * sin(t + i), 950 - 820 * p, 4 * (1 - p) + 1.5, Color("ffb84a"))
