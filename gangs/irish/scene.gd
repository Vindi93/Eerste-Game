extends DonScene

## De geluksmunt: hij gooit een munt op, vangt hem en knipoogt. Achter hem pruttelt de whiskyketel.

const ROUND := 4.4
const HAND := Vector2(655, 850)
const TOSS := 614.0            # zo hoog gaat de munt
const GOLD := Color("ffe27a")
const STAR := "M0,-18L5,-5L18,0L5,5L0,18L-5,5L-18,0L-5,-5Z"
const PIPE := "M-10,-300C-10,-420 40,-450 110,-440C180,-430 200,-380 196,-280"

func moment() -> float:
	return 0.3

func neck() -> float:
	return 640.0

func eyes() -> Array:
	return [[Vector2(255, 395), Color("bd9782")], [Vector2(384, 395), Color("b08c7e")]]

func head(t: float) -> Vector2:
	return Vector2(0, -5 * bump(fmod(t, ROUND), 0.4, 0.6, 0.9, 1.3))

func shut(t: float) -> Vector2:
	return Vector2(bump(fmod(t, ROUND), 2.7, 2.8, 3.3, 3.45), 0)

func still(s: Sketch) -> void:
	s.sky([[0, Color("152a26")], [0.6, Color("2f4a34")], [1, Color("141410")]])
	for row in range(18):
		for i in range(8):
			s.box(-30 + i * 120 - row % 2 * 60, row * 62 - 20, 114, 56, Color("23382e") if rnd(row * 9 + i) > 0.5 else Color("1e3128"), 3, 8)
	s.glow(170, 480, 420, Color("ff9a4a"), 0.4)
	s.shape("M590,420V180C590,90 760,90 760,180V420Z", Color("5a78a0"), 9)
	s.glow(690, 200, 150, Color("fff6d8"), 0.5)
	s.dot(690, 200, 42, Color("fff6d8"))
	s.line([Vector2(675, 116), Vector2(675, 420)], INK, 8)
	s.line([Vector2(590, 270), Vector2(760, 270)], INK, 8)
	s.box(570, 640, 260, 16, Color("6d3a1c"), 7)
	for i in range(5):
		s.push(596 + i * 50, 636)
		s.shape("M-22,0V-60C-22,-74 -9,-74 -9,-100H9C9,-74 22,-74 22,-60V0Z", Color("c9822c"), 6)
		s.box(-15, -48, 30, 26, Color("f2ead8"), 3)
		s.pop()

func back(s: Sketch, t: float) -> void:
	s.scaled(130, 700, 1 + 0.008 * sin(t * 8))
	s.part("ketel", func(on: Sketch):
		on.curve(PIPE, INK, 44)
		on.curve(PIPE, Color("d9813f"), 28)
		on.shape("M-40,-190C-30,-250 -40,-290 -34,-310H26C30,-290 20,-250 34,-190Z", Color("c06a30"), 9)
		on.shape("M-124,30C-140,-110 -80,-190 -4,-196C76,-190 132,-110 116,30Z", Color("d9813f"), 10)
		on.curve("M-96,10C-104,-90 -70,-150 -30,-166", Color("ffc48a"), 16)
		on.shape("M60,-172C110,-120 116,-50 108,26H60C76,-50 80,-120 60,-172Z", Color("a4521f"), 0)
		for i in range(9):
			on.dot(-112 + i * 27, -20, 6, Color("7a3a16"))
		on.dot(-4, -90, 30, Color("f2ead8"), 7)
		on.box(-130, 30, 252, 60, Color("5e4c44"), 8))
	var needle := -1 + 0.5 * sin(t * 2) + 0.3 * sin(t * 9)
	s.line([Vector2(-4, -90), Vector2(-4, -90) + Vector2(0, -20).rotated(needle)], Color("c2342b"), 5)
	for i in range(4):
		s.flame(-80 + i * 50, 88, 1.1, t, i)
	s.pop()
	s.smoke(196, 330, t, Color("f0e6d8"), 10, 330, 70, 0.35, 80)

func light(s: Sketch, t: float) -> void:
	var p := _flight(t)
	if p > 0 and p < 1:
		side_light(s, true, 260, Color(1, 0.86, 0.35, 0.4 * sin(p * PI)))

## Hoe ver de munt is: 0 = net opgegooid, 1 = weer in zijn hand
func _flight(t: float) -> float:
	return (fmod(t, ROUND) - 0.5) / 1.8

func front(s: Sketch, t: float) -> void:
	var u := fmod(t, ROUND)
	var p := _flight(t)
	var hand := HAND.y - 34 * bump(u, 0.35, 0.5, 0.6, 0.9) + 14 * bump(u, 2.25, 2.35, 2.6, 3.1)
	if p > 0 and p < 1:
		for i in range(1, 5):
			s.dot(HAND.x, _coin_height(hand, maxf(0, p - i * 0.02)), 34, Color(GOLD, 0.16))
		_draw_coin(s, _coin_height(hand, p), t)
	s.push(HAND.x, hand)
	s.part("vuist", fist.bind(Color("e6b89c"), Color("b98a74"), Color("2c2a26"), Color("efe6d8")))
	if u < 0.5:
		s.dot(10, -56, 42, Color("f2b52c"), 7, 13)
		s.dot(10, -60, 32, Color("ffe08a"), 0, 7)
	s.pop()
	if u > 2.25 and u < 3.1:
		var q := (u - 2.25) / 0.85
		for i in range(10):
			var at := Vector2(HAND.x, hand - 20) + Vector2.from_angle(i * TAU / 10) * (70 + 130 * q)
			s.scaled(at.x, at.y, 1 - q)
			s.shape(STAR, GOLD, 3)
			s.pop()
	fall(s, t, 9, 5, 0.07, 0, func(_i): s.part("klaver", func(on: Sketch):
		for i in range(4):
			on.scaled(0, 0, 1, i * TAU / 4)
			on.shape("M0,0C-18,-8 -14,-26 0,-18C14,-26 18,-8 0,0Z", Color("5fae5a"), 4)
			on.pop()))

func _coin_height(hand: float, p: float) -> float:
	return hand - 60 - TOSS * 4 * p * (1 - p)

func _draw_coin(s: Sketch, y: float, t: float) -> void:
	var wide := absf(cos(t * 16))
	s.glow(HAND.x, y, 130, Color("ffdf6a"), 0.6)
	s.push(HAND.x, y, Vector2(maxf(0.12, wide), 1))
	s.part("munt", func(on: Sketch):   # met de vos van de Copper Foxes
		on.dot(0, 0, 46, Color("f2b52c"), 8)
		on.dot(0, 0, 34, Color("ffd95a"), 4)
		on.shape("M-16,14L-20,-20L-4,-8H4L20,-20L16,14L0,24Z", Color("c2701c"), 0))
	s.pop()
	if wide > 0.95:
		s.scaled(HAND.x + 26, y - 26, 1.7)
		s.shape(STAR, Color.WHITE, 0)
		s.pop()
