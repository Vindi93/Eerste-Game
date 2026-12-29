extends DonScene

## De katana: een zwaard flitst en het papieren scherm achter hem schuift schuin uit elkaar. Daarachter
## staat de rode zon.

const ROUND := 7.0
const CUT := [Vector2(-60, 720), Vector2(860, 20)]     # de snede door het scherm
const APART := Vector2(130, 172)                       # zoveel schuift elke helft opzij
const BLADE := "M-15,-60C-12,-300 -20,-480 -46,-600C-6,-560 14,-300 14,-60Z"
const PAPER := Color("f0e2c6")
const WOOD := Color("3a1d1c")

func moment() -> float:
	return 0.2

func lenses() -> Array[String]:
	return ["M192,326H303C300,380 290,402 262,408C214,408 194,380 192,326Z", "M340,326H456C452,380 432,410 390,410C356,408 342,380 340,326Z"]

func shoulders() -> Array:
	return ["M8,694C-22,722 -44,764 -54,820H8", Color("7c1c21"), Color("57161c"), 20]

func head(t: float) -> Vector2:
	return Vector2(7 * bump(fmod(t, ROUND), 1.1, 1.4, 1.6, 2.4), 0)

func _open(t: float) -> float:
	return bump(fmod(t, ROUND), 1.5, 2.6, 5.4, 6.5)

func back(s: Sketch, t: float) -> void:
	s.sky([[0, Color("f2b25c")], [0.6, Color("e8653f")], [1, Color("7a1f2c")]])
	s.dot(400, 360, 250 + 5 * sin(t * 2), Color("d3202c"))
	for i in range(3):
		s.box(fposmod(t * 20 + i * 330, 1100) - 220, 300 + i * 70, 220, 13, Color("f7cf86"), 0, 7)
	s.shape("M-40,700C60,640 130,560 180,480C240,560 300,640 420,690C520,650 600,610 660,600C720,620 800,680 860,700V1060H-40Z", Color("7f2333"), 0)
	var open := _open(t)
	s.push(-APART.x * open, -APART.y * open)
	s.part("boven", _draw_half.bind(PackedVector2Array([Vector2(-60, -60), Vector2(860, -60), CUT[1], CUT[0]])))
	s.pop()
	s.push(APART.x * open, APART.y * open)
	s.part("onder", _draw_half.bind(PackedVector2Array([CUT[0], CUT[1], Vector2(860, 1060), Vector2(-60, 1060)])))
	s.part("tak", _draw_branch)
	s.pop()
	var u := fmod(t, ROUND)
	var flash := 1 - absf(u - 1.38) / 0.22
	if flash > 0:
		s.poly([Vector2(-60, 735), Vector2(860, 5), Vector2(860, 35), Vector2(-60, 705)], Color(1, 1, 1, flash))
		s.box(-60, -60, 920, 1120, Color(1, 1, 1, flash * 0.5))
	fall(s, t, 16, 8, 0.12, 180, _draw_petal.bind(s))

func _draw_half(on: Sketch, area: PackedVector2Array) -> void:
	on.draw_colored_polygon(area, PAPER)
	var bars: Array[Rect2] = []
	for i in range(8):
		bars.append(Rect2(i * 120 - 30, -60, 11, 1120))
	for i in range(9):
		bars.append(Rect2(-60, i * 120 - 20, 920, 11))
	for bar in bars:
		for piece in Geometry2D.intersect_polygons(PackedVector2Array([bar.position, Vector2(bar.end.x, bar.position.y), bar.end, Vector2(bar.position.x, bar.end.y)]), area):
			on.draw_colored_polygon(piece, WOOD)
	on.line([CUT[0], CUT[1]], WOOD, 3)

func _draw_branch(on: Sketch) -> void:
	on.scaled(696, 380, 1.5)
	on.curve("M-60,240C40,140 -30,40 40,-90M6,60C40,40 60,50 80,20M8,-10C-20,-30 -30,-60 -60,-70", Color("6e4a46"), 11)
	for i in range(13):
		on.dot(-60 + rnd(i) * 140, -100 + rnd(i + 9) * 170, 11, Color("f08aa2"), 4)
	on.pop()

func _draw_petal(i: int, s: Sketch) -> void:
	s.shape("M0,-13C12,-10 12,6 0,13C-12,6 -12,-10 0,-13Z", Color("ffc2cf") if i % 2 else Color("f47f9c"), 3)

func glass(t: float) -> Array:
	var shines := []
	var open := _open(t)
	if open > 0:
		shines.append([[Vector2(180, 320), Vector2(470, 320), Vector2(470, 420), Vector2(180, 420)], Color(Color("ff5a34"), 0.35 * open)])
	for start in [180.0, 330.0]:
		var x: float = start + fmod(t * 0.4, 1) * 380 - 60
		if x < start + 150:
			shines.append([[Vector2(x, 320), Vector2(x + 24, 320), Vector2(x - 20, 420), Vector2(x - 44, 420)], Color(1, 1, 1, 0.6)])
	return shines

func light(s: Sketch, t: float) -> void:
	var glowing := Color("ff8a3c", 0.3 * _open(t))
	s.blend(Rect2(-80, 0, 800, 500), glowing, Color(glowing, 0))

func front(s: Sketch, t: float) -> void:
	var u := fmod(t, ROUND)
	var turn := lerpf(-0.95, -1.05, u / 1.2)
	if u > 1.45:
		turn = lerpf(0.1, -0.95, smoothstep(3.6, 5, u))
	elif u > 1.2:
		turn = lerpf(-1.05, 0.1, (u - 1.2) / 0.25)
	s.scaled(690, 880, 1, turn + 0.02 * sin(t * 1.5))
	s.shape(BLADE, Color("dfe6f2"), 7)
	s.curve("M2,-70C2,-300 -8,-450 -34,-570", Color("93a0b8"), 5)
	var y := -60 - fmod(t * 0.5, 1) * 760   # de glans loopt over het lemmet omhoog
	if y > -560:
		for piece in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(-60, y), Vector2(40, y), Vector2(40, y + 40), Vector2(-60, y + 40)]), Sketch._pieces(BLADE)[0][0]):
			s.convex(piece, Color.WHITE)
	s.dot(0, -54, 44, Color("d9a53a"), 7, 13)
	s.part("vuist", fist.bind(Color("d8a26f"), Color("a87b57"), Color("201c2b"), Color("c33a34")))
	s.pop()
	fall(s, t + 4, 6, 77, 0.16, 300, _draw_petal.bind(s))
