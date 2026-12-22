class_name Figure
extends Node2D

## Tekent een personage. De bouw volgt de waarden: breder = meer leven, dikkere armen =
## sterker, een vest = goede verdediging, felle schoenen = snel. De trui heeft de bendekleur.
## Het midden van het figuurtje ligt op (0, 0), het is ongeveer 44 breed en 60 hoog.

const SKINS := [Color("f6d3b3"), Color("e8b48a"), Color("cf9364"), Color("a86d43"), Color("7c4a2b"), Color("54321f")]
const HAIR_COLORS := [Color("191512"), Color("4a2c1a"), Color("8a5a2b"), Color("e0b95a"), Color("b5432a"), Color("b9b9bd"), Color("e85fa8")]
const HAT_COLORS := [Color("20202a"), Color("f0f0f0"), Color("c0392b"), Color("2e6fb7"), Color("d9a520"), Color("4e6b3a")]
const PANTS := [Color("2f4468"), Color("3a3a42"), Color("6b5a43"), Color("5b6470"), Color("7a7f55")]
const GOLD := Color("ffd23f")
const FEET := 29.0   # afstand van het midden tot de grond
const OUTLINE := Color(0.03, 0.03, 0.05)

var _member: GangMember
var _color: Color

func show_member(member: GangMember, gang_color: Color) -> void:
	_member = member
	_color = gang_color
	queue_redraw()

func _pick(options: Array, key: String) -> Color:
	return options[_member.look.get(key, 0) % options.size()]

func _box(rect: Rect2, color: Color) -> void:
	draw_rect(rect.grow(1.5), OUTLINE)
	draw_rect(rect, color)

func _limb(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	draw_line(from, to, OUTLINE, width + 3)
	draw_line(from, to, color, width)

func _draw() -> void:
	if _member == null:
		return
	var skin := _pick(SKINS, "skin")
	var half := remap(clampi(_member.max_health, 70, 140), 70, 140, 7.5, 14.0)
	var arm := remap(clampi(_member.strength, 5, 16), 5, 16, 3.5, 9.0)

	# Schaduw in de bendekleur
	draw_set_transform(Vector2(0, FEET), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, half + 9, Color(_color, 0.45))
	draw_set_transform(Vector2.ZERO)

	# Benen en schoenen
	var leg := half * 0.75
	var shoes := Color("ffe14d") if _member.speed >= 12 else Color("15151a")
	for side in [-1, 1]:
		var x: float = side * half * 0.55 - leg / 2
		_box(Rect2(x, 12, leg, 14), _pick(PANTS, "pants"))
		_box(Rect2(x - (1.5 if side < 0 else 0.0), 26, leg + 1.5, 3), shoes)

	# Armen, met handen
	for side in [-1, 1]:
		var shoulder := Vector2(side * (half + arm * 0.3), -5)
		var hand := Vector2(side * (half + arm * 0.5 + 2), 10)
		_limb(shoulder, hand, _color.darkened(0.25), arm)
		draw_circle(hand, arm * 0.5 + 1, OUTLINE)
		draw_circle(hand, arm * 0.5, skin)

	# Romp, eventueel met kogelvrij vest
	_box(Rect2(-half, -8, half * 2, 20), _color)
	if _member.defense >= 12:
		draw_rect(Rect2(-half + 1, -7, half * 2 - 2, 15), Color("2b2f36"))
		draw_line(Vector2(0, -7), Vector2(0, 8), Color("59606b"), 1.5)
		draw_line(Vector2(-half + 2, 1), Vector2(half - 2, 1), Color("59606b"), 1.5)

	_draw_rank_mark()
	_draw_head(skin)

## Gouden strepen op de borst: één voor een soldaat, drie voor de onderbaas.
## De Don heeft een gouden ketting.
func _draw_rank_mark() -> void:
	if _member.is_don:
		draw_arc(Vector2(0, -8), 7, 0, PI, 12, OUTLINE, 5)
		draw_arc(Vector2(0, -8), 7, 0, PI, 12, GOLD, 2.5)
		draw_circle(Vector2(0, 0), 2.8, GOLD)
		return
	for i in range(_member.rank - 1):
		var y := 7.0 - i * 4
		draw_line(Vector2(-6, y), Vector2(6, y), OUTLINE, 4)
		draw_line(Vector2(-5, y), Vector2(5, y), GOLD, 2)

func _draw_head(skin: Color) -> void:
	var c := Vector2(0, -17)
	var r := 9.0
	var hair := _pick(HAIR_COLORS, "hair_color")
	var hair_style: int = _member.look.get("hair", 0)
	var hat: int = 3 if _member.is_don else _member.look.get("hat", 0)   # een Don draagt altijd een gleufhoed

	# Haar achter het hoofd
	if hair_style == 3:      # lang
		_box(Rect2(-r - 1, -19, r * 2 + 2, 15), hair)
	elif hair_style == 4 and hat == 0:   # afro
		draw_circle(c + Vector2(0, -3), r + 5.5, OUTLINE)
		draw_circle(c + Vector2(0, -3), r + 4, hair)

	draw_circle(c, r + 1.5, OUTLINE)
	draw_circle(c, r, skin)

	if hair_style in [1, 3, 4]:   # kort of een pony
		_cap(c, r, hair)
	elif hair_style == 2 and hat == 0:   # hanenkam
		_box(Rect2(-2.5, -32, 5, 10), hair)
	elif hair_style == 5:   # knotje
		_cap(c, r, hair)
		if hat == 0:
			draw_circle(Vector2(0, -29), 5, OUTLINE)
			draw_circle(Vector2(0, -29), 3.7, hair)

	# Baard of snor
	match _member.look.get("beard", 0):
		1:
			draw_line(Vector2(-4, -13.5), Vector2(4, -13.5), hair, 2.5)
		2:
			var points := PackedVector2Array()
			for i in range(9):
				points.append(c + Vector2.RIGHT.rotated(PI * i / 8) * r)
			draw_colored_polygon(points, hair)
			draw_line(Vector2(-2.5, -12.5), Vector2(2.5, -12.5), skin.darkened(0.4), 1.5)

	# Ogen of bril
	match _member.look.get("glasses", 0):
		1:   # zonnebril
			draw_rect(Rect2(-7.5, -19.5, 6.5, 4.5), Color.BLACK)
			draw_rect(Rect2(1, -19.5, 6.5, 4.5), Color.BLACK)
			draw_line(Vector2(-8.5, -19), Vector2(8.5, -19), Color.BLACK, 1.5)
		_:
			draw_circle(Vector2(-3.5, -17.5), 1.5, OUTLINE)
			draw_circle(Vector2(3.5, -17.5), 1.5, OUTLINE)

	_draw_hat(hat, c, r)

## Haar of muts dat de bovenkant van het hoofd bedekt
func _cap(c: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(13):
		points.append(c + Vector2(0, -3) + Vector2.LEFT.rotated(PI * i / 12) * (r + 0.5))
	draw_colored_polygon(points, color)

func _draw_hat(hat: int, c: Vector2, r: float) -> void:
	var color := Color("17171d") if _member.is_don else _pick(HAT_COLORS, "hat_color")
	match hat:
		1:   # pet
			_cap(c, r + 1, color)
			_box(Rect2(0, -22, 14, 2.5), color.darkened(0.2))
		2:   # muts
			_cap(c, r + 1.5, color)
			_box(Rect2(-r - 1, -23, r * 2 + 2, 3.5), color.lightened(0.25))
		3:   # gleufhoed
			_box(Rect2(-7.5, -31, 15, 9), color)
			draw_rect(Rect2(-7.5, -25, 15, 3), GOLD if _member.is_don else _color)
			_box(Rect2(-14, -23, 28, 2.5), color)
		4:   # bandana
			_box(Rect2(-r, -23.5, r * 2, 3.5), color)
			_limb(Vector2(r, -22), Vector2(r + 5, -17), color, 2)
