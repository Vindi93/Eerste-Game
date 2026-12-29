extends DonScene

## De raven: onweer boven een dode boom. Een raaf landt op zijn schouder, krast en vliegt weer weg.

const ROUND := 8.0
const STORM := 5.2             # om de zoveel seconden bliksemt het
const PERCH := Vector2(664, 722)
const FEATHERS := Color("16212a")
const WING := Color("0b1218")
const LINE := Color("050709")

func moment() -> float:
	return 0.6

func neck() -> float:
	return 590.0

func lenses() -> Array[String]:
	return ["M207,360C250,350 280,350 304,358C306,400 290,428 272,432C236,424 214,400 207,360Z", "M334,358C370,350 400,352 432,360C426,400 400,428 366,432C346,424 332,396 334,358Z"]

func shoulders() -> Array:
	return ["M8,708C-32,728 -58,760 -68,820H8", Color("33313d"), Color("24232c"), 13]

func head(t: float) -> Vector2:
	return Vector2(-6 * bump(fmod(t, ROUND), 1.9, 2.3, 5.5, 6), 0)

func _flash(t: float) -> float:
	var u := fmod(t, STORM)
	if u < 0.1 or (u > 0.2 and u < 0.42):
		return 1.0
	return 0.25 if u < 0.8 else 0.0

func back(s: Sketch, t: float) -> void:
	var flash := _flash(t)
	if flash > 0.5:
		s.sky([[0, Color("7fc4d0")], [0.6, Color("3f8794")], [1, Color("101a22")]])
	else:
		s.sky([[0, Color("132a38")], [0.6, Color("27626e")], [1, Color("101a22")]])
	for i in range(9):
		var x := fposmod(t * (10 + i * 3) + i * 170, 1200) - 220
		var color := Color("1c3b48") if i % 2 else Color("234a57")
		s.dot(x, 60 + i % 3 * 62, 190, color, 0, 56)
		s.dot(x + 90, 40 + i % 3 * 62, 120, color, 0, 58)
	if flash > 0:
		var x := 660 if int(t / STORM) % 2 else 130
		var bolt := [Vector2(x, 120), Vector2(x - 36, 230), Vector2(x + 20, 250), Vector2(x - 30, 380), Vector2(x + 14, 396), Vector2(x - 40, 600)]
		s.line(bolt, Color(0.78, 0.96, 1, 0.5), 24 * flash)
		s.line(bolt, Color.WHITE, 9 * flash)
		s.line([bolt[2], Vector2(x + 80, 330), Vector2(x + 66, 420)], Color("dffaff"), 6 * flash)
	s.shape("M-40,680C160,620 280,660 420,650C600,640 720,630 860,660V1060H-40Z", Color("15262e"), 0)
	s.scaled(92, 700, 1, 0.01 * sin(t * 1.2))
	s.curve("M-30,60C-10,-60 -20,-160 -40,-250C-60,-300 -90,-320 -120,-330M-28,-180C10,-240 40,-260 60,-330M-36,-240C-30,-320 -10,-380 -20,-440M44,-290C80,-310 90,-340 120,-350M-70,-300C-80,-360 -70,-390 -84,-420", Color("0a1116"), 24)
	var spots := [Vector2(62, -346), Vector2(-24, -458), Vector2(-88, -436)]
	for i in range(3):
		s.scaled(spots[i].x, spots[i].y, 0.62)
		_draw_raven(s, 0, fmod(t + i * 2, 5) < 0.5)
		s.pop()
	s.pop()
	for i in range(7):
		s.scaled(fposmod(t * (70 + i * 9) + i * 190, 1100) - 130, 260 + 90 * sin(i * 2) + 26 * sin(t + i), 0.3 + 0.1 * (i % 3))
		_draw_flying(s, t * 1.3 + i)
		s.pop()
	rain(s, t, 40, Color(0.67, 0.86, 0.9, 0.35), 110)

func glass(t: float) -> Array:
	var flash := _flash(t)
	return [[[Vector2(180, 330), Vector2(460, 330), Vector2(460, 450), Vector2(180, 450)], Color(0.9, 0.98, 1, 0.8 * flash)]] if flash > 0 else []

func light(s: Sketch, t: float) -> void:
	var flash := _flash(t)
	if flash > 0:
		s.box(FULL.position.x, 0, FULL.size.x, FULL.size.y, Color(0.78, 0.96, 1, 0.4 * flash))

func front(s: Sketch, t: float) -> void:
	var u := fmod(t, ROUND)
	if u > 0.9 and u < 2:
		var p := ease_in((u - 0.9) / 1.1)
		s.push(lerpf(960, PERCH.x, p), lerpf(180, PERCH.y, p) - 60 * sin(p * PI), Vector2(-1.12, 1.12), 0.1)
		_draw_flying(s, t * 2)
		s.pop()
	elif u >= 2 and u < 6:
		s.push(PERCH.x, PERCH.y, Vector2(-1.12, 1.12))
		_draw_raven(s, 0.22 * sin(t * 1.7), (u > 3.4 and u < 3.9) or (u > 4.2 and u < 4.6))
		s.pop()
	elif u >= 6 and u < 7.3:   # achter hem langs omhoog zou hij verdwijnen, dus hij vliegt naar rechts weg
		var p := (u - 6) / 1.3
		s.push(lerpf(PERCH.x, 1000, p), lerpf(PERCH.y - 20, 120, ease_in(p)), Vector2(1.25, 1.25), -0.3)
		_draw_flying(s, t * 2)
		s.pop()
	fall(s, t, 6, 9, 0.1, 0, func(_i): s.shape("M0,-26C12,-10 10,12 0,28C-10,12 -12,-10 0,-26Z", Color("0d141a"), 4, Color("3c6470")))
	rain(s, t * 1.2, 24, Color(0.82, 0.94, 0.96, 0.6), 140)

## Een zittende raaf met zijn poten op (0, 0), die naar rechts kijkt
func _draw_raven(s: Sketch, turn: float, caws: bool) -> void:
	s.part("raaf", func(on: Sketch):
		on.shape("M-30,-30L-96,24L-40,8Z", WING, 6, LINE)
		for x in [-6, 14]:
			on.line([Vector2(x, -10), Vector2(x, 8)], Color("4a4038"), 7)
		on.shape("M-46,-20C-50,-90 10,-120 40,-86C54,-50 30,-8 -4,-6C-26,-6 -44,-8 -46,-20Z", FEATHERS, 7, LINE)
		on.shape("M-44,-24C-40,-70 0,-86 14,-60C10,-30 -20,-10 -60,2Z", Color("0e161d"), 5, Color("2f5663")))
	s.scaled(34, -92, 1, turn - (0.25 if caws else 0.0))
	s.part("krast" if caws else "kop", func(on: Sketch):
		on.shape("M20,-20L74,-26L24,-6Z" if caws else "M20,-20L72,-6L22,2Z", Color("39434c"), 6, LINE)
		if caws:
			on.shape("M20,-4L62,14L16,10Z", Color("39434c"), 6, LINE)
			for ray in [[88, -40, 104, -52], [92, -6, 114, -6], [84, 26, 100, 40]]:
				on.line([Vector2(ray[0], ray[1]), Vector2(ray[2], ray[3])], Color("dffaff"), 7)
		on.dot(4, -10, 29, FEATHERS, 7)
		on.dot(4, -10, 26, FEATHERS)
		on.dot(12, -16, 7, Color("ffc83d"), 3)
		on.dot(13, -16, 3, INK))
	s.pop()

func _draw_flying(s: Sketch, t: float) -> void:
	var flap := sin(t * 7)
	s.shape("M-50,0L-110,14L-108,-12Z", WING, 5, LINE)
	for wing in [[-1, 0.8, WING], [1, 1.0, FEATHERS]]:
		s.push(wing[0] * 6, -8, Vector2(wing[1], wing[1] * flap))
		s.shape("M-26,0C-50,-60 -60,-110 -110,-136C-60,-140 0,-110 30,-6Z", wing[2], 6, LINE)
		s.pop()
	s.part("lijf", func(on: Sketch):
		on.shape("M-60,0C-40,-26 30,-28 56,-14C40,10 -20,18 -60,0Z", FEATHERS, 6, LINE)
		on.shape("M50,-18L88,-6L50,0Z", Color("39434c"), 5, LINE)
		on.dot(46, -12, 17, FEATHERS)
		on.dot(50, -15, 4, Color("ffc83d")))
