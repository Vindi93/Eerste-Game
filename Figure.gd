class_name Figure
extends Node2D

## Tekent een personage als stripfiguur en laat het bewegen. De bouw volgt de waarden:
## breder = meer leven, dikkere armen = sterker, een vest = goede verdediging, gele
## schoenen = snel. De trui heeft de bendekleur. De Don draagt een pak met hoed en sigaar.
##
## Zonder animated staat het figuurtje stil (voor een portret). In een gevecht stuurt Unit
## het aan met walking, guard, look_towards(), punch(), take_hit(), dodge(), fall() en cheer().
##
## Het midden ligt op (0, 0), het is ongeveer 44 breed en 64 hoog. Binnen de tekening is
## (0, 0) de grond tussen de voeten en kijkt het figuurtje altijd naar rechts.

const SKINS := [Color("f6d3b3"), Color("e8b48a"), Color("cf9364"), Color("a86d43"), Color("7c4a2b"), Color("54321f")]
const HAIR_COLORS := [Color("1d1815"), Color("4a2c1a"), Color("8a5a2b"), Color("e0b95a"), Color("b5432a"), Color("b9b9bd"), Color("e85fa8")]
const HAT_COLORS := [Color("2b2b38"), Color("f0f0f0"), Color("c0392b"), Color("2e6fb7"), Color("d9a520"), Color("4e6b3a")]
const PANTS := [Color("2f4468"), Color("3a3a42"), Color("6b5a43"), Color("5b6470"), Color("7a7f55")]
const GOLD := Color("ffd23f")
const INK := Color("14121a")
const SUIT := Color("33323f")
const FEET := 29.0   # afstand van het midden tot de grond


const DRAW_SCALE := 0.88
const LINE := 3.2             # dikte van de inktlijn, de helft valt buiten de vorm
const HIP := 21.0             # hoogte van de heup
const SHOULDER := 22.0        # van heup tot schouder

const PUNCH_TIME := 0.32
const HIT_TIME := 0.3
const DODGE_TIME := 0.35
const FALL_TIME := 0.4
const BURST_TIME := 0.22
const KNOCKOUT_TIME := 0.5
const KNOCKOUT_WORDS := ["BAM!", "POW!", "WHAM!"]

var animated := false: set = _set_animated
var frame_time := 1.0 / 24   # tijd tussen twee tekeningen, langer kost minder rekenkracht
var walking := false
var held := ""        # voorwerp in de hand, zie Prop
var guard := false   # vuisten omhoog

var _member: GangMember
var _color: Color
var _facing := 1.0

# Vaste onderdelen, één keer uitgerekend omdat ze niet veranderen
var _half: float
var _arm: float
var _torso: PackedVector2Array
var _torso_shade: Array[PackedVector2Array]
var _face: PackedVector2Array
var _face_shade: Array[PackedVector2Array]
var _pen := Pen.new()
var _parts := {}        # naam -> onderdeel dat niet van vorm verandert, één keer getekend met een eigen Pen
var _parts_look := []   # wat er aan het uiterlijk kan veranderen toen _parts werd getekend

# Stand van de animatie
var _time := randf() * 10.0
var _since_draw := randf() / 24   # verschilt per figuurtje, zodat ze niet allemaal tegelijk tekenen
var _step := 0.0
var _guard_amount := 0.0
var _punch_time := INF   # tijd sinds de laatste klap, enzovoort
var _hit_time := INF
var _dodge_time := INF
var _fall_time := INF
var _cheering := false
var _word := ""
var _burst := Node2D.new()

var _walk: float
var _punch: float
var _hit: float
var _dodge: float
var _fall: float

func _init() -> void:
	set_process(false)
	_burst.z_index = 1
	_burst.draw.connect(_draw_burst)
	add_child(_burst)

func show_member(member: GangMember, gang_color: Color) -> void:
	_member = member
	_color = gang_color.lerp(Color("3a3a4a"), 0.2)   # iets zachter dan op de kaart
	_half = remap(clampi(member.max_health, 70, 140), 70, 140, 7.5, 14.0)
	_arm = remap(clampi(member.strength, 5, 16), 5, 16, 3.5, 9.0) * 0.85 + 1.5
	_build_shapes()
	_forget_parts()
	queue_redraw()

func _set_animated(value: bool) -> void:
	animated = value
	set_process(value)

# ---------- Aansturing ----------

func look_towards(direction_x: float) -> void:
	if absf(direction_x) > 8.0:   # niet heen en weer draaien als iemand recht boven of onder staat
		_facing = signf(direction_x)

func punch() -> void:
	_punch_time = 0.0

func take_hit() -> void:
	_hit_time = 0.0

## Leunt naar achteren, de klap gaat ernaast
func dodge() -> void:
	_dodge_time = 0.0

func fall() -> void:
	_hit_time = 0.0
	_fall_time = 0.0
	_word = KNOCKOUT_WORDS.pick_random()

func cheer() -> void:
	_cheering = true
	walking = false

func _process(delta: float) -> void:
	_time += delta
	_punch_time += delta
	_hit_time += delta
	_dodge_time += delta
	_fall_time += delta
	if walking:
		_step += delta * (7.0 + _member.speed * 0.4)
	_guard_amount = move_toward(_guard_amount, 1.0 if guard and not _cheering else 0.0, delta * 6)
	_since_draw += delta / Engine.time_scale   # versneld niet vaker tekenen
	if _since_draw >= frame_time:
		_since_draw = fmod(_since_draw, frame_time)
		queue_redraw()
		_burst.queue_redraw()

# ---------- Vormen ----------

func _build_shapes() -> void:
	var w := _half
	var sh := -SHOULDER
	_torso = PackedVector2Array([Vector2(-w * 0.82, 3), Vector2(-w * 1.08, sh + 3)])
	_curve(_torso, Vector2(-w * 0.9, sh - 3), Vector2(0, sh - 3))
	_curve(_torso, Vector2(w * 0.95, sh - 3), Vector2(w * 1.12, sh + 4))
	_torso.append(Vector2(w * 0.84, 3))
	var shade := PackedVector2Array([Vector2(-w * 1.3, -30), Vector2(-w * 0.55, -30)])
	_curve(shade, Vector2(-w * 0.1, -8), Vector2(-w * 0.5, 5))
	shade.append(Vector2(-w * 1.3, 5))
	_torso_shade = Geometry2D.intersect_polygons(_torso, shade)

	_face = PackedVector2Array([Vector2(-11, -3)])
	for i in range(1, 9):
		_face.append(Vector2(-11, -3).bezier_interpolate(Vector2(-11, -15), Vector2(11, -15), Vector2(11, -3), i / 8.0))
	_face.append(Vector2(10, 7))
	_curve(_face, Vector2(8, 13), Vector2(0, 13))
	_curve(_face, Vector2(-9, 12), Vector2(-10.9, -2.5))
	_face_shade = Geometry2D.intersect_polygons(_face, PackedVector2Array([
		Vector2(-12, -15), Vector2(-6, -15), Vector2(-6, 15), Vector2(-12, 15)]))

## Voegt een kromme toe vanaf het laatste punt
func _curve(points: PackedVector2Array, control: Vector2, to: Vector2) -> void:
	var from := points[-1]
	for i in range(1, 7):
		var f := i / 6.0
		points.append(from.lerp(control, f).lerp(control.lerp(to, f), f))

func _shade(color: Color, amount := 0.24) -> Color:
	return color.lerp(Color("120e1c"), amount)

func _pick(options: Array, key: String) -> Color:
	return options[_member.look.get(key, 0) % options.size()]

func _forget_parts() -> void:
	_parts.clear()
	_pen = Pen.new()

## Zet een vast onderdeel neer. draw tekent het, maar wordt alleen de eerste keer aangeroepen.
func _stamp(part: Variant, place: Transform2D, draw_part: Callable) -> void:
	if not _parts.has(part):
		var pen := _pen
		_pen = Pen.new()
		draw_part.call()
		_parts[part] = _pen
		_pen = pen
	_pen.draw_set_transform_matrix(place)
	_pen.stamp(_parts[part])

func _shape(points: PackedVector2Array, color: Color, line := LINE) -> void:
	if line > 0:
		var edge := points.duplicate()
		edge.append(points[0])
		edge.append(points[1])
		_pen.draw_polyline(edge, INK, line, true)
	_pen.draw_colored_polygon(points, color)

func _box(rect: Rect2, color: Color, line := LINE) -> void:
	if line > 0:
		_pen.draw_rect(rect.grow(line / 2), INK)
	_pen.draw_rect(rect, color)

func _ball(center: Vector2, radius: float, color: Color, line := LINE) -> void:
	if line > 0:
		_pen.draw_circle(center, radius + line / 2, INK, true)
	_pen.draw_circle(center, radius, color, true)

func _oval(center: Vector2, size: Vector2, color: Color, line := LINE) -> void:
	for pass_nr in [0, 1]:
		var r := size + Vector2.ONE * (line / 2 if pass_nr == 0 else 0.0)
		if pass_nr == 0 and line <= 0:
			continue
		var points := PackedVector2Array()
		for i in range(16):
			points.append(center + Vector2.from_angle(TAU * i / 16) * r)
		_pen.draw_colored_polygon(points, INK if pass_nr == 0 else color)

## Lijn met ronde uiteinden en hoeken
func _stroke(points: PackedVector2Array, color: Color, width: float) -> void:
	_pen.draw_round_line(points, color, width)

## Plek van de knie of elleboog tussen twee punten
func _joint(a: Vector2, b: Vector2, length_a: float, length_b: float, side: float) -> Vector2:
	var d := clampf(a.distance_to(b), 0.01, length_a + length_b - 0.01)
	var dir := (b - a).normalized()
	var along := (length_a * length_a - length_b * length_b + d * d) / (2 * d)
	var out := sqrt(maxf(0, length_a * length_a - along * along))
	return a + dir * along + dir.orthogonal() * -out * side

# ---------- Tekenen ----------

func _draw() -> void:
	if _member == null:
		return
	# In een gevecht kan iemand een level stijgen of aanzien krijgen
	var look := [_member.is_don, _member.rank, _member.reputation, _member.weapon, _member.speed >= 12, _member.defense >= 12]
	if look != _parts_look:
		_parts_look = look
		_forget_parts()
	_pen.clear()
	_walk = 1.0 if walking else 0.0
	_punch = _pulse(_punch_time, PUNCH_TIME)
	_hit = _pulse(_hit_time, HIT_TIME)
	_dodge = _pulse(_dodge_time, DODGE_TIME)
	_fall = pow(clampf(_fall_time / FALL_TIME, 0, 1), 2) if is_finite(_fall_time) else 0.0

	var ground := Transform2D(0, Vector2(_facing, 1) * DRAW_SCALE, 0, Vector2(0, FEET))
	if _fall == 0:
		_stamp("ground", ground, _draw_ground)
	_draw_body(ground * Transform2D(-1.5 * _fall, Vector2(-8, -6) * _fall))
	_pen.flush(self)

func _draw_ground() -> void:
	# Schaduw in de bendekleur
	_oval(Vector2(0, 1), Vector2(_half + 11, 4.5), Color(_shade(_color, 0.35), 0.6), 0)
	# Een gouden ring voor elke trede van aanzien
	_pen.draw_set_transform_matrix(Transform2D(0, Vector2(1, 0.34), 0, Vector2(0, 1)))
	for i in range(_member.reputation):
		_pen.draw_arc(Vector2.ZERO, _half + 14 + i * 6, 0, TAU, 20, GOLD, 3)

## Snel omhoog en langzamer terug, van 0 naar 1 naar 0
func _pulse(time: float, duration: float) -> float:
	var f := time / duration
	if f >= 1:
		return 0.0
	return f / 0.25 if f < 0.25 else 1.0 - (f - 0.25) / 0.75

func _draw_body(base: Transform2D) -> void:
	var skin := _pick(SKINS, "skin")
	var coat := SUIT if _member.is_don else _color
	var pants := SUIT if _member.is_don else _pick(PANTS, "pants")
	var w := _half
	var hop := absf(sin(_time * 7)) * 6 if _cheering else 0.0
	var breath := sin(_time * 2.6) * 0.5
	var swing := sin(_step) * 8 * _walk

	# Benen
	var hip := Vector2(_punch * 3 - _hit * 2 - _dodge * 5, -HIP + _walk * absf(sin(_step)) * 1.8 - hop)
	var stand := (5 + w * 0.15) * (1 - _walk)
	var back_foot := _foot(_step) + Vector2(-stand, -hop)
	var front_foot := _foot(_step + PI) + Vector2(stand, -hop)
	_draw_leg(base, hip + Vector2(-w * 0.4, 0), back_foot, _shade(pants))
	_draw_leg(base, hip + Vector2(w * 0.4, 0), front_foot, pants)

	# Bovenlijf, leunt mee met een klap
	var lean := _punch * 0.24 - _hit * 0.32 - _dodge * 0.55 + _walk * 0.1
	var body := base * Transform2D(lean, hip)
	var back_hand := Vector2(-w - 3 + swing, -SHOULDER + 23.5).lerp(Vector2(2, -SHOULDER + 6), _guard_amount)
	var front_hand := Vector2(w + 3 - swing, -SHOULDER + 23.5).lerp(Vector2(15, -SHOULDER + 7), _guard_amount)
	front_hand += Vector2(17, -7) * _punch
	back_hand.y += _hit * 6
	front_hand.y += _hit * 7
	if _cheering:
		back_hand = Vector2(-18, -SHOULDER - 15)
		front_hand = Vector2(19, -SHOULDER - 16)
	_draw_arm(body, Vector2(-w * 0.75, -SHOULDER + 3 + breath), back_hand, _shade(coat), skin, -1 if _cheering else 1)
	_stamp("torso", body, _draw_torso.bind(coat))
	var hurt := _hit > 0.3 or _fall > 0
	var open_mouth := hurt or _punch > 0.2 or _cheering
	_stamp([hurt, open_mouth], body * Transform2D(-_hit * 0.25 - lean * 0.5, Vector2(2.5, -SHOULDER - 13 + breath)),
		_draw_head.bind(skin, hurt, open_mouth))
	var grip := body * Transform2D(_swing_angle(), front_hand)
	if held == "":
		_stamp("weapon", grip, _draw_weapon)
	else:
		_stamp(held, grip, func(): Prop.draw_prop(_pen, held))
	_draw_arm(body, Vector2(w * 0.85, -SHOULDER + 3 + breath), front_hand, coat, skin, 1)
	if _member.weapon == "knuckles" and held == "":
		_stamp("knuckles", body * Transform2D(0, front_hand), func(): _box(Rect2(_arm * 0.3, -4, 3.5, 8), GOLD, 1.6))

func _swing_angle() -> float:
	return lerpf(lerpf(-0.7, -1.25, _guard_amount), -0.1, _punch)

## Het wapen steekt uit de voorste vuist en zwaait naar voren bij een klap. De hand zit op (0, 0)
## en het wapen steekt naar rechts uit, net als bij Prop.draw_prop().
func _draw_weapon() -> void:
	match _member.weapon:
		"knife":
			_draw_blade(15, 4)
		"machete":
			_draw_blade(25, 6)
		"bat":
			var line := PackedVector2Array([Vector2(-5, 0), Vector2(12, 0)])
			var thick := PackedVector2Array([Vector2(12, 0), Vector2(25, 0)])
			_stroke(line, INK, 3.5 + LINE)
			_stroke(thick, INK, 6.5 + LINE)
			_stroke(line, Color("c98f4e"), 3.5)
			_stroke(thick, Color("c98f4e"), 6.5)

func _draw_blade(length: float, width: float) -> void:
	var side := Vector2.RIGHT.orthogonal() * width / 2
	_shape(PackedVector2Array([-side, side, side + Vector2(length, 0), Vector2(length - width, 0) - side]), Color("dfe5ec"), 2)

func _foot(step: float) -> Vector2:
	return Vector2(sin(step) * 9, -maxf(0, cos(step)) * 6) * _walk

func _draw_leg(frame: Transform2D, hip: Vector2, foot: Vector2, color: Color) -> void:
	var knee := _joint(hip, foot + Vector2(0, -3), 9.6, 9.2, -1)
	var leg := PackedVector2Array([hip, knee, foot + Vector2(0, -4)])
	var width := _half * 0.62 + 1
	_pen.draw_set_transform_matrix(frame)
	_stroke(leg, INK, width + LINE)
	_stroke(leg, color, width)
	_stamp("shoe", frame * Transform2D(0, foot), _draw_shoe)

func _draw_shoe() -> void:
	var shoe := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -5)])
	_curve(shoe, Vector2(3, -7), Vector2(8, -2))
	shoe.append(Vector2(8, 0))
	var fast := _member.speed >= 12
	_shape(shoe, Color("15141b") if _member.is_don else Color("ffd92e") if fast else Color("f4f1ea"))

func _draw_arm(frame: Transform2D, shoulder: Vector2, hand: Vector2, sleeve: Color, skin: Color, side: float) -> void:
	var elbow := _joint(shoulder, hand, 11, 11, side)
	var arm := PackedVector2Array([shoulder, elbow, hand])
	_pen.draw_set_transform_matrix(frame)
	_stroke(arm, INK, _arm + LINE)
	if _member.is_don:
		_stroke(arm, sleeve, _arm)
	else:
		_stroke(PackedVector2Array([elbow, hand]), skin, _arm * 0.86)
		_stroke(PackedVector2Array([shoulder, elbow, elbow.lerp(hand, 0.35)]), sleeve, _arm)
	_stamp("fist", frame * Transform2D(0, hand), _draw_fist.bind(skin))

func _draw_fist(skin: Color) -> void:
	var fist := _arm * 0.55 + 2
	_ball(Vector2.ZERO, fist, skin)
	_pen.draw_line(Vector2(-1, -1), Vector2(fist * 0.6, -1), _shade(skin, 0.45), 1)

func _draw_torso(coat: Color) -> void:
	var w := _half
	var sh := -SHOULDER
	_shape(_torso, coat, LINE * 1.5)
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, _shade(coat))
	if _member.is_don:
		_shape(PackedVector2Array([Vector2(-5, sh - 2.5), Vector2(8, sh - 2.5), Vector2(3, -7)]), Color.WHITE, 1.4)
		_shape(PackedVector2Array([Vector2(1, sh - 2), Vector2(5, sh - 2), Vector2(6, -13), Vector2(3.2, -9), Vector2(0.6, -13)]), _color, 1)
		_pen.draw_circle(Vector2(3, -3), 1.4, GOLD)
	else:
		if _member.defense >= 12:   # kogelvrij vest
			_box(Rect2(-w * 0.7, sh, w * 1.45, 19), Color("353b47"), 1.6)
			_pen.draw_line(Vector2(w * 0.05, sh), Vector2(w * 0.05, -3), Color("6b7688"), 1.6)
			_box(Rect2(-w * 0.55, -11, w * 0.45, 6), Color("525c6d"), 1)
			_box(Rect2(w * 0.2, -11, w * 0.45, 6), Color("525c6d"), 1)
		else:
			_pen.draw_line(Vector2(w * 0.15, sh - 2), Vector2(w * 0.15, 2), _shade(coat, 0.4), 1.3)
		_pen.draw_line(Vector2(-w * 0.82, 1.5), Vector2(w * 0.85, 1.5), INK, 3)
		_draw_rank_mark()

## Gouden strepen op de borst: één voor een soldaat, drie voor de onderbaas
func _draw_rank_mark() -> void:
	for i in range(_member.rank - 1):
		var y := -4.0 - i * 4.6
		_pen.draw_line(Vector2(-6.5, y), Vector2(6.5, y), INK, 4.4)
		_pen.draw_line(Vector2(-5.5, y), Vector2(5.5, y), GOLD, 2.4)

# Het hoofd ligt rond (0, 0) en is ongeveer 22 breed

func _draw_head(skin: Color, hurt: bool, open_mouth: bool) -> void:
	var hair := _pick(HAIR_COLORS, "hair_color")
	var hair_style: int = _member.look.get("hair", 0)
	var beard: int = _member.look.get("beard", 0)
	var hat: int = 3 if _member.is_don else _member.look.get("hat", 0)   # een Don draagt altijd een gleufhoed
	var bare := hat == 0 or hat == 5

	# Haar achter het hoofd
	if hair_style == 3:      # lang
		_box(Rect2(-13.5, -5, 24, 19), hair)
	elif hair_style == 4 and bare:   # afro
		_ball(Vector2(-1, -4), 18, hair)
	elif hair_style == 5 and bare:   # knotje
		_ball(Vector2(-5, -16), 6, hair)

	_shape(_face, skin)
	for part in _face_shade:
		_pen.draw_colored_polygon(part, _shade(skin, 0.2))

	if beard == 2:   # volle baard
		var points := PackedVector2Array([Vector2(-11, 1)])
		_curve(points, Vector2(-10, 15), Vector2(1, 15))
		_curve(points, Vector2(11, 13), Vector2(11, 1))
		_curve(points, Vector2(3, 6), Vector2(-10.9, 1.1))
		_shape(points, hair, 1.9)
	_draw_face(skin, hair, hurt, open_mouth)
	if beard == 1:   # snor
		_box(Rect2(-2, 5, 10, 2.7), hair, 0)

	if hair_style in [1, 3, 4, 5]:
		_cap(12.5 if hair_style == 4 and bare else 11.8, hair)
	elif hair_style == 2 and bare:   # hanenkam
		_shape(PackedVector2Array([Vector2(-9, -8), Vector2(-8, -20), Vector2(-2, -17), Vector2(2, -22),
			Vector2(5, -16), Vector2(9, -17), Vector2(6, -9)]), hair)
	_draw_hat(hat)
	if _member.is_don:   # sigaar
		_stroke(PackedVector2Array([Vector2(6, 8), Vector2(15, 7)]), INK, 3.8)
		_pen.draw_line(Vector2(6, 8), Vector2(13, 7.2), Color("8a5a2b"), 2)
		_pen.draw_circle(Vector2(15, 7), 1.6, Color("ff8a3a"))

func _draw_face(skin: Color, hair: Color, hurt: bool, open_mouth: bool) -> void:
	if _member.look.get("glasses", 0) == 1:   # zonnebril
		_pen.draw_rect(Rect2(-5, -3.5, 7, 5.5), INK)
		_pen.draw_rect(Rect2(4, -3.5, 7, 5.5), INK)
		_pen.draw_line(Vector2(-10, -3), Vector2(10, -3), INK, 1.6)
	elif hurt:   # kruisjes
		for x in [-1.0, 7.0]:
			_pen.draw_line(Vector2(x - 1.8, -2.8), Vector2(x + 1.8, 0.8), INK, 1.6)
			_pen.draw_line(Vector2(x - 1.8, 0.8), Vector2(x + 1.8, -2.8), INK, 1.6)
	else:
		var brow := HAIR_COLORS[2] if _member.look.get("hair_color", 0) == 3 else hair
		for x in [-1.0, 7.0]:
			_oval(Vector2(x, -1.6), Vector2(2.9, 3.3), Color.WHITE, 1.4)
			_pen.draw_circle(Vector2(x + 1, -1.2), 1.5, INK)
		_pen.draw_line(Vector2(-4.5, -6.4), Vector2(1.5, -5), brow, 2.3)
		_pen.draw_line(Vector2(4.5, -5), Vector2(10, -6.4), brow, 2.3)
	_oval(Vector2(4.5, 3), Vector2(3.4, 2.4), _shade(skin, 0.1), 1.6)
	if open_mouth:
		_oval(Vector2(3, 8), Vector2(3.6, 2.4), Color("5a1418"), 1.6)
		_pen.draw_rect(Rect2(0.6, 6.2, 4.8, 1.3), Color.WHITE)
	else:
		_pen.draw_line(Vector2(0, 8), Vector2(6, 7.4), INK, 1.3)

## Haar of muts dat de bovenkant van het hoofd bedekt
func _cap(radius: float, color: Color, y := -2.5) -> void:
	var points := PackedVector2Array()
	for i in range(13):
		points.append(Vector2(0, y) + Vector2.LEFT.rotated(PI * i / 12) * radius)
	_curve(points, Vector2(0, y - 4), Vector2(-radius + 0.1, y - 0.1))
	_shape(points, color)

func _draw_hat(hat: int) -> void:
	var color := HAT_COLORS[0] if _member.is_don else _pick(HAT_COLORS, "hat_color")
	match hat:
		1:   # pet
			_cap(12.8, color)
			_box(Rect2(1, -6, 18, 3.4), _shade(color))
		2:   # muts
			_cap(13, color, -3)
			_box(Rect2(-13.5, -8, 27, 5), _shade(color, 0.15))
		3:   # gleufhoed
			var crown := PackedVector2Array([Vector2(-10, -8), Vector2(-9, -19)])
			_curve(crown, Vector2(-4, -22), Vector2(0, -18))
			_curve(crown, Vector2(5, -22), Vector2(9, -18))
			crown.append(Vector2(10, -8))
			_shape(crown, color)
			_pen.draw_rect(Rect2(-9.6, -12, 19.2, 3.8), _color)
			_oval(Vector2(0, -7), Vector2(18, 3.6), color)
		4:   # bandana
			_shape(PackedVector2Array([Vector2(-11, -7), Vector2(-20, -9), Vector2(-18, -3)]), color)
			_box(Rect2(-12, -9, 24, 5), color)

# ---------- Klappen ----------

## Gele ster bij een klap. Alleen bij een knock-out is hij groot en staat er een woord in.
## Hij heeft een eigen laag, zodat hij boven de andere figuurtjes komt.
func _draw_burst() -> void:
	var knockout := _fall_time < KNOCKOUT_TIME
	if not knockout and _hit_time >= BURST_TIME:
		return
	var grow := minf(1, (_fall_time if knockout else _hit_time) / 0.07)
	_burst.draw_set_transform(Vector2(_facing * 6, 2), -0.12, Vector2.ONE * grow * (1.15 if knockout else 0.42))
	var points := PackedVector2Array()
	for i in range(18):
		points.append(Vector2.from_angle(TAU * i / 18) * (14.0 if i % 2 else 23.0) * Vector2(1.25, 1))
	_burst.draw_polyline(points + points.slice(0, 2), INK, 4, true)
	_burst.draw_colored_polygon(points, Color("fff04a"))
	if knockout:
		var font := ThemeDB.fallback_font
		_burst.draw_string(font, Vector2(-25, 5), _word, HORIZONTAL_ALIGNMENT_CENTER, 50, 14, INK)
		_burst.draw_string(font, Vector2(-25.6, 4.4), _word, HORIZONTAL_ALIGNMENT_CENTER, 50, 14, Color("e2392e"))
