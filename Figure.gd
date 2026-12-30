class_name Figure
extends Node2D

## Tekent een personage als stripfiguur en laat het bewegen. De bouw volgt de waarden:
## breder = meer leven, dikkere armen = sterker, een vest = goede verdediging, gele
## schoenen = snel. De trui heeft de bendekleur. De Don draagt een pak met hoed en sigaar.
##
## Wie gewond is, ziet er ook zo uit, zie _draw_face_wounds. Na genezing is dat weer weg.
##
## Sommige gangs hebben eigen kleding, zie _outfit. Gezicht, haar, baard, bril en bouw horen bij
## het personage en blijven gelijk, alleen de kleding en het hoofddeksel volgen de gang.
##
## Zonder animated staat het figuurtje stil (voor een portret). In een gevecht stuurt Unit
## het aan met walking, guard, look_towards(), punch(), take_hit(), dodge(), fall() en taunt().
##
## In de stijl Style.GRITTY komt de tekening uit een plaatje, zie GrittyLook. Hier staat dan alleen
## welke houding erbij hoort. De rest van dit bestand is de klassieke stijl.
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

# Kleding van de Skinheads
const BOMBER_BLACK := Color("26252e")
const LIGHT_JEANS := [Color("6d8cb3"), Color("8fabc9"), Color("5b7599"), Color("6d8cb3"), Color("7d8894")]
const BOOTS := [Color("7b2a26"), Color("1d1b22"), Color("7b2a26")]
enum Shave { BALD, STUBBLE, STRIPE, CROP, LINE }
const SHAVES := [Shave.BALD, Shave.STUBBLE, Shave.STRIPE, Shave.CROP, Shave.STUBBLE, Shave.LINE]   # per hair uit look

# Kleding van de Bikers
const LEATHER := Color("24232b")
const STEEL := Color("cfd4de")
const CREAM := Color("f1ead8")
const JEANS := [Color("36507a"), Color("2f4468"), Color("4d6a94"), Color("33323c"), Color("26304a")]
const SHIRTS := [Color("e9e4d6"), Color("3b3a45"), Color("8b8a93")]
enum BikerHat { NONE, CAP, BEANIE, BANDANA }
const BIKER_HATS := [BikerHat.NONE, BikerHat.CAP, BikerHat.BEANIE, BikerHat.BANDANA, BikerHat.BANDANA, BikerHat.NONE]   # per hat uit look

# Kleding van de Yakuza
const KIMONO_BLACK := Color("2a2932")
const LINEN := Color("f4f1ea")
const WOOD := Color("8a5a2b")
const TATTOO_INKS := [Color("34688c"), Color("34688c"), Color("3a4a86")]
const TATTOO_RED := Color("ee6a5c")
const TATTOO_FOAM := Color("dfeaf0")
enum YakuzaCoat { RED_JACKET, BLACK_JACKET, KIMONO, DON }

# Kleding van de Hooligans
const CLUB_WHITE := Color("f4f1ea")
const CLUB_NAVY := Color("2c3350")
const CLUB_PANTS := [Color("2c3350"), Color("4d6a94"), Color("2c3350"), Color("36507a"), Color("3a3a42")]
enum FanHat { NONE, CAP, BEANIE, BUCKET }
const FAN_HATS := [FanHat.NONE, FanHat.CAP, FanHat.BEANIE, FanHat.BUCKET, FanHat.BUCKET, FanHat.NONE]   # per hat uit look

const FEET := 29.0   # afstand van het midden tot de grond
const BED_FEET := Vector2(33, 12)   # de voeten van wie op bed ligt
const BLANKET := Rect2(-6, -2, 42, 24)
const BED_MIDDLE := Vector2(8, 10)   # het midden van het matras voor wie op bed ligt, zie lie_like
const WIDE_BLANKET := Rect2(-6, -6, 52, 32)   # die bedden zijn breder


const DRAW_SCALE := 0.88
const LINE := 3.2             # dikte van de inktlijn, de helft valt buiten de vorm
const HIP := 21.0             # hoogte van de heup
const SHOULDER := 22.0        # van heup tot schouder

const GHOST_BEFORE := 0.11      # zo lang voor een klap zijn er schimmen te zien, en zo lang erna
const GHOST_AFTER := 0.05
const GHOSTS := [[0.06, 0.22], [0.03, 0.38]]   # hoeveel seconden een schim achterloopt, en hoe goed hij te zien is
const PUNCH_TIME := 0.32
const HIT_TIME := 0.3
const DODGE_TIME := 0.35
const FALL_TIME := 0.4
const GRITTY_HITS := ["punch", "hook", "kick"]   # klappen zonder slagwapen
const WALK_FRAMES := 6
const GET_UP_TIME := 0.6
const HIT_ZONES := {"mid": "r_body", "low": "r_leg"}   # hoe iemand op een klap reageert, bij het hoofd is dat "r_head"
const SHAKE_TIME := 0.13      # zo lang trilt iemand na een klap

var animated := false: set = _set_animated
var frame_time := 1.0 / 24   # tijd tussen twee tekeningen, langer kost minder rekenkracht
var walking := false
var held := ""        # voorwerp in de hand, zie Prop
var guard := false   # vuisten omhoog
var own_shadow := true   # tekent zijn schaduw zelf. In een gevecht doet FightShadows dat meestal.
var _bed_turn := Transform2D.IDENTITY    # hoe hij op bed ligt, zie lie_like
var _blanket_color := Color.TRANSPARENT   # doorzichtig = de gewone deken
var in_bed := false  # ligt op zijn rug op een bed, onder de deken

var _member: GangMember
var _color: Color
var _gritty: GrittyLook = null   # alleen in die stijl
var _attack := "punch"          # hoe de laatste klap eruitziet, alleen in die stijl
var _outfit := ""   # gangtype met eigen kleding, "" = gewone trui
var _facing := 1.0
var facing: float:   # 1 = naar rechts, -1 = naar links
	get: return _facing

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
var _cheering := false          # alleen voor het publiek

# Wie gewonnen heeft daagt uit, zie Taunt
var _taunting := false
var _taunt := ""
var _taunt_time := 0.0          # onder nul wacht hij nog even

# Vechtstijl, zie FightStyle. Leeg = geen, bijvoorbeeld op een portret.
var style := ""
var _anim := ""                 # de beweging die nu te zien is
var _anim_time := 0.0
var _anim_holds := false        # blijft op het laatste beeld staan
var _hit_zone := ""
var _down_time := INF           # ligt even op de grond
var _down_total := 0.0

var _walk: float
var _punch: float
var _hit: float
var _dodge: float
var _fall: float

func _init() -> void:
	set_process(false)

func show_member(member: GangMember, gang_color: Color, gang_type := "") -> void:
	_member = member
	_gritty = GrittyLook.create(member, gang_type) if Style.is_gritty() else null
	_outfit = gang_type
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
	if _gritty:
		_attack = "swing" if _swings() else GRITTY_HITS.pick_random()

## zone is waar een beweging van een vechtstijl raakt, zie FightStyle.move()
func take_hit(zone := "") -> void:
	_hit_time = 0.0
	_hit_zone = zone

## Leunt naar achteren, de klap gaat ernaast
func dodge() -> void:
	_dodge_time = 0.0

func fall() -> void:
	_hit_time = 0.0
	if _anim not in FightStyle.LYING:   # wie net tegen de grond gegooid wordt, valt al
		_anim = ""
	if is_finite(_down_time):   # lag al
		_fall_time = FALL_TIME
		return
	_fall_time = 0.0

## Waar het midden van iemand die gevallen is op de grond ligt, vanaf de voeten
func fallen_middle() -> Vector2:
	if _gritty and _gritty.can_fight():
		return Vector2(_facing * _gritty.style_middle(_gritty.frame(FightStyle.anim_for(style, _anim if _anim != "" else "ko"), INF)) * scale.x, 2)
	if _gritty:
		return Vector2(_facing * _gritty.lying_middle() * scale.x, 2)
	return Vector2(-_facing * 28 * scale.x, 5)

## Maakt dit figuurtje klaar om met deze stijl te vechten, zie FightStyle.of()
func fight_with(new_style: String) -> void:
	style = new_style
	if _gritty and style != "":
		_gritty.prepare_fight(style)
		queue_redraw()

## Laat een beweging van een vechtstijl zien, "" breekt hem af. In de klassieke stijl zijn dat gewone klappen.
func play(anim: String) -> void:
	_anim = anim
	_anim_time = 0.0
	_anim_holds = anim in FightStyle.LYING
	_down_time = INF
	if _anim_holds and _gritty == null:
		_down_time = 0.0
		_down_total = INF

## Gaat zolang op de grond liggen en staat dan weer op. was_lying: hij ligt er al.
func lie_down(time: float, was_lying := false) -> void:
	_anim = ""
	_down_time = FALL_TIME if was_lying else 0.0
	_down_total = time + _down_time

func cheer(on := true) -> void:
	play("")
	_cheering = on
	walking = false

## Daagt de verliezers uit, de ene beweging na de andere tot on false is
func taunt(on := true) -> void:
	play("")
	walking = false
	_taunting = on
	if not on:
		return
	if _gritty:
		_gritty.prepare_taunts()
	_next_taunt(randf_range(0, Taunt.LONGEST_START))

func _next_taunt(wait: float) -> void:
	_taunt = Taunt.pick(_gritty.gang_type() if _gritty else "", is_armed(), held != "", _taunt)
	_taunt_time = -wait

func _process(delta: float) -> void:
	_time += delta
	_punch_time += delta
	_hit_time += delta
	_dodge_time += delta
	_fall_time += delta
	_down_time += delta
	if _taunting:
		_taunt_time += delta
		if _taunt_time > Taunt.length(_taunt):
			_next_taunt(randf_range(Taunt.SHORTEST_PAUSE, Taunt.LONGEST_PAUSE))
	if _anim != "":
		_anim_time += delta
		if _gritty == null and not _anim_holds:
			for hit in FightStyle.move(_anim).hits:
				if _anim_time >= hit and _anim_time - delta < hit:
					_punch_time = 0.0
		if not _anim_holds and _anim_time >= FightStyle.length(_anim):
			_anim = ""
	if _down_time > _down_total:
		_down_time = INF
	if walking:
		_step += delta * (7.0 + _member.speed * 0.4)
	_guard_amount = move_toward(_guard_amount, 1.0 if guard and not _cheering and not _taunting else 0.0, delta * 6)
	_since_draw += delta / Engine.time_scale   # versneld niet vaker tekenen
	if _since_draw >= frame_time:
		_since_draw = fmod(_since_draw, frame_time)
		queue_redraw()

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

## Lijn met ronde uiteinden en hoeken. In een scherpe bocht zou er een punt uitsteken,
## zoals bij de elleboog van geheven vuisten, dus dan wordt het een lijn per stuk.
func _stroke(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() == 3 and (points[1] - points[0]).dot(points[2] - points[1]) < 0:
		_pen.draw_round_line(points.slice(0, 2), color, width)
		_pen.draw_round_line(points.slice(1), color, width)
	else:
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
	if _gritty:
		_draw_gritty()
		return
	# In een gevecht kan iemand een level stijgen
	var look := [_member.is_don, _member.rank, _member.weapon, _member.speed >= 12, _member.defense >= 12]
	if look != _parts_look:
		_parts_look = look
		_forget_parts()
	_pen.clear()
	_walk = 1.0 if walking else 0.0
	_punch = _pulse(_punch_time, PUNCH_TIME)
	_hit = _pulse(_hit_time, HIT_TIME)
	_dodge = _pulse(_dodge_time, DODGE_TIME)
	_fall = pow(clampf(_fall_time / FALL_TIME, 0, 1), 2) if is_finite(_fall_time) else 0.0
	if is_finite(_down_time):
		_fall = maxf(_fall, pow(clampf(minf(_down_time / FALL_TIME, (_down_total - _down_time) / GET_UP_TIME), 0, 1), 2))
	if in_bed:
		_draw_body(_on_bed(DRAW_SCALE))
		_draw_blanket()
		_pen.flush(self)
		return

	var ground := Transform2D(0, Vector2(_facing, 1) * DRAW_SCALE, 0, Vector2(0, FEET))
	if _fall == 0:
		_stamp("ground", ground, _draw_ground)
	_draw_body(ground * Transform2D(-1.5 * _fall, Vector2(-8, -6) * _fall))
	_pen.flush(self)

## Op zijn rug op het bed uit Furniture, met zijn hoofd links op het kussen
func _on_bed(size: float) -> Transform2D:
	return _bed_turn * Transform2D(-PI / 2, Vector2.ONE * size, 0, BED_FEET)

## Ligt op een ander bed: het hoofd is "left", "right" of "up" en middle is het midden van het matras
func lie_like(head: String, middle: Vector2, blanket: Color) -> void:
	var turned: Transform2D = {"left": Transform2D.IDENTITY, "right": Transform2D.FLIP_X, "up": Transform2D(PI / 2, Vector2.ZERO)}[head]
	_bed_turn = Transform2D(0, middle) * turned * Transform2D(0, -BED_MIDDLE)
	_blanket_color = blanket
	queue_redraw()

func _draw_blanket() -> void:
	_pen.draw_set_transform_matrix(_bed_turn)
	var is_own := _blanket_color.a > 0
	var area := WIDE_BLANKET if is_own else BLANKET
	_box(area, _blanket_color if is_own else Color("4b7f96") if _gritty else Color("6fb3cf"))
	_pen.draw_rect(Rect2(area.position, Vector2(6, area.size.y)), Color("a9bcc4") if _gritty else Color("dcecf5"))

# ---------- Ruwe stijl ----------

func _draw_gritty() -> void:
	if in_bed:
		_gritty.draw(self, "stand", _on_bed(1.0), "", _member.wounds())
		draw_set_transform(Vector2.ZERO)
		_pen.clear()
		_draw_blanket()
		_pen.flush(self)
		return
	var ground := Transform2D(0, Vector2(_facing, 1), 0, Vector2(0, FEET))
	if _hit_time < SHAKE_TIME:
		ground.origin.x += sin(_hit_time * 95) * 1.6
	if own_shadow:
		draw_shadow(self)
	var carries := held if held != "" else _weapon_drawing()
	if _shows_taunt():
		_gritty.draw_taunt(self, Taunt.frame(_taunt, _taunt_time), style == FightStyle.SUMO, ground, carries, _member.wounds())
	elif _gritty.can_fight():
		var now := _moment()
		var anim: String = now[0]
		var nr := _gritty.frame(FightStyle.anim_for(style, anim), now[1])
		_draw_ghosts(anim, now[1], ground)
		_gritty.draw_style(self, nr, ground, "" if anim in FightStyle.LYING or anim in ["ko", "getup"] else carries, _member.wounds())
	else:
		if _cheering:
			ground.origin.y -= absf(sin(_time * 7)) * 5
		_gritty.draw(self, _pose(), ground, carries, _member.wounds())
	draw_set_transform(Vector2.ZERO)

## Rond het moment dat een klap raakt, zijn de vorige beelden nog even te zien in de kleur van de gang
func _draw_ghosts(anim: String, time: float, ground: Transform2D) -> void:
	if not _gritty.has_ghosts() or not FightStyle.data().moves.has(anim):
		return
	var hits: Array = FightStyle.move(anim).hits
	if not hits.any(func(hit): return time > hit - GHOST_BEFORE and time < hit + GHOST_AFTER):
		return
	for ghost: Array in GHOSTS:
		var nr := _gritty.frame(FightStyle.anim_for(style, anim), maxf(0.0, time - ghost[0]))
		_gritty.draw_ghost(self, nr, ground, Color(_color.lightened(0.35), ghost[1]))

## Zijn tekeningen in de ruwe stijl, null in de klassieke
func gritty_look() -> GrittyLook:
	return _gritty

## Tekent de schaduw, met een vlek in de bendekleur eronder. place is waar dit figuurtje op canvas staat.
func draw_shadow(canvas: CanvasItem, place := Transform2D(), alpha := 1.0) -> void:
	if _gritty == null or in_bed:
		return
	if not is_finite(_fall_time):
		canvas.draw_set_transform_matrix(place * Transform2D(0, Vector2(1, 0.27), 0, Vector2(0, FEET)))
		canvas.draw_circle(Vector2.ZERO, _half + 9, Color(_color, 0.45 * alpha), true, -1, true)
	var ground := place * Transform2D(0, Vector2(_facing, 1), 0, Vector2(0, FEET))
	if _shows_taunt():
		_gritty.draw_taunt_shadow(canvas, Taunt.frame(_taunt, _taunt_time), style == FightStyle.SUMO, ground, alpha)
	elif _gritty.can_fight():
		var now := _moment()
		_gritty.draw_style_shadow(canvas, _gritty.frame(FightStyle.anim_for(style, now[0]), now[1]), ground, alpha)
	else:
		_gritty.draw_shadow(canvas, _pose(), ground, alpha)

## De politie heeft geen uitdagende bewegingen, die blijft gewoon staan
func _shows_taunt() -> bool:
	return _taunting and _gritty.can_taunt()

## De beweging die nu te zien is en hoe lang die al bezig is, zie FightStyle
func _moment() -> Array:
	if _anim != "":
		return [_anim, _anim_time]
	if is_finite(_fall_time):
		return ["ko", _fall_time]
	if is_finite(_down_time):
		var left := _down_total - _down_time
		return ["getup", GET_UP_TIME - left] if left < GET_UP_TIME else ["ko", _down_time]
	if _cheering:
		return _looping("cheer")
	var hit: String = HIT_ZONES.get(_hit_zone, "r_head")
	if _hit_time < FightStyle.length(hit):
		return [hit, _hit_time]
	if _dodge_time < DODGE_TIME:
		return ["dodge", _dodge_time * FightStyle.length("dodge") / DODGE_TIME]
	if _punch_time < PUNCH_TIME:
		if _attack == "swing":
			return ["weapon", _punch_time]
		# De klap komt meteen aan, daarom duurt het uithalen maar heel even
		if _punch_time < 0.05 or _punch_time > 0.22:
			return ["chamber" if _attack == "kick" else "windup", 0.0]
		return ["jab" if _attack == "hook" else _attack, 0.0]
	if walking:
		return ["walk", fposmod(_step / TAU, 1.0) * FightStyle.length("walk")]
	if not guard or _taunting:
		return ["stand", 0.0]
	return _looping("idle" if style == "" or is_armed() else "stand_" + style)

func _looping(anim: String) -> Array:
	return [anim, fmod(_time, FightStyle.length(anim))]

## Met een wapen in de hand vecht iemand vooral daarmee. Een boksbeugel zit gewoon om zijn vuist.
func is_armed() -> bool:
	return held != "" or _member.weapon not in ["", Weapon.KNUCKLES]

## De houding die nu te zien is, zie GrittyLook
func _pose() -> String:
	if is_finite(_fall_time) or is_finite(_down_time):
		var time := minf(_fall_time, _down_time)
		return "fallA" if time < 0.12 else "fallB" if time < 0.28 else "down"
	if _cheering:
		return "cheer"
	if _hit_time < HIT_TIME:
		return "hit" if _hit_time < 0.16 else "stagger"
	if _dodge_time < DODGE_TIME:
		return "dodge"
	if _punch_time < PUNCH_TIME:
		# De klap komt meteen aan, daarom duurt het uithalen maar heel even
		var ready: String = {"swing": "raise", "kick": "chamber"}.get(_attack, "windup")
		if _punch_time < 0.05 or _punch_time > 0.22:
			return ready
		return "mid" if _attack == "swing" and _punch_time < 0.09 else _attack
	if walking:
		return "walk%d" % (posmod(int(_step / TAU * WALK_FRAMES), WALK_FRAMES))
	return "idle" if guard and not _taunting else "stand"

## Of een klap met dit wapen of voorwerp een zwaai is
func _swings() -> bool:
	return held != "" or _member.weapon in ["bat", "machete", Weapon.KATANA]

## Sommige gangs hebben hun eigen slagwapen
func _weapon_drawing() -> String:
	if _member.weapon == "machete" and _is_yakuza():
		return "katana"
	if _member.weapon == "bat" and _is_irish():
		return "blackthorn"
	return _member.weapon

func _draw_ground() -> void:
	# Schaduw in de bendekleur
	_oval(Vector2(0, 1), Vector2(_half + 11, 4.5), Color(_shade(_color, 0.35), 0.6), 0)

## De ster van iemand met aanzien, zie GangMember.REPUTATIONS. Alleen aanroepen vanuit _draw() van canvas.
static func draw_star(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(10):
		points.append(center + Vector2.from_angle(TAU * i / 10 - PI / 2) * radius * (0.48 if i % 2 else 1.0))
	canvas.draw_polyline(points + points.slice(0, 2), INK, 3, true)
	canvas.draw_colored_polygon(points, color)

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
	if _is_biker():
		coat = LEATHER
		pants = _pick(JEANS, "pants")
	elif _is_skinhead():
		coat = _bomber_color()
		pants = _skinhead_jeans()
	elif _is_yakuza():
		coat = _yakuza_color()
		pants = KIMONO_BLACK
	elif _is_mafia():
		coat = _mafia_sleeve()
		pants = _mafia_suit()
	elif _is_hooligan():
		coat = _club_color()
		pants = CLUB_PANTS[0] if _member.is_don else _pick(CLUB_PANTS, "pants")
	elif _is_irish():
		coat = WHITE_SHIRT
		pants = _color if _member.is_don else _pick(IRISH_PANTS, "pants")
	elif _is_miami():
		coat = _miami_sleeve()
		pants = _miami_pants()
	elif _is_cartel():
		coat = _cartel_coat()
		pants = _cartel_pants()
	elif _is_police():
		coat = _police_sleeve()
		pants = _police_pants()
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
	if _is_yakuza() and _yakuza_coat() >= YakuzaCoat.KIMONO:
		_draw_kimono_skirt(base, hip, back_foot, front_foot)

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
	if _taunting:
		var hands := Taunt.classic_hands(_taunt, _taunt_time, w)
		back_hand = Vector2(0, -SHOULDER) + hands[0]
		front_hand = Vector2(0, -SHOULDER) + hands[1]
	if _is_mafia() and _member.rank == GangMember.Rank.UNDERBOSS:
		_stamp("coat", body, _draw_coat_tails)
	if _is_police() and _member.rank == Police.Rank.INSPECTOR:
		_stamp("coat", body, _draw_inspector_tails)
	if _is_cartel() and _member.is_don:
		_stamp("coat", body, _draw_cape_back)
	_draw_arm(body, Vector2(-w * 0.75, -SHOULDER + 3 + breath), back_hand, _shade(coat), skin, -1 if _cheering else 1)
	_stamp("torso", body, _draw_torso.bind(coat))
	if _is_cartel() and _member.is_don:
		_stamp("cape", body, _draw_cape_front)
	if _is_police():
		_stamp(["label", _facing], body, _draw_police_label)
	var wounds := _member.wounds()
	if wounds > 1:
		_stamp("body wounds %d" % wounds, body, _draw_body_wounds.bind(wounds, skin))
	var hurt := _hit > 0.3 or _fall > 0
	var open_mouth := hurt or _punch > 0.2 or _cheering or _taunting
	var head := body * Transform2D(-_hit * 0.25 - lean * 0.5, Vector2(2.5, -SHOULDER - 13 + breath))
	_stamp([hurt, open_mouth], head, _draw_head.bind(skin, hurt, open_mouth))
	if wounds > 0:
		_stamp("face wounds %d" % wounds, head, _draw_face_wounds.bind(wounds, skin))
	var grip := body * Transform2D(_swing_angle(), front_hand)
	if _is_police() and held == "" and _member.weapon == "":
		_stamp("weapon", body * Transform2D(_police_gear_angle(), front_hand), _draw_police_gear)
	elif held == "":
		_stamp("weapon", grip, _draw_weapon)
	else:
		_stamp(held, grip, func(): Prop.draw_prop(_pen, held))
	_draw_arm(body, Vector2(w * 0.85, -SHOULDER + 3 + breath), front_hand, coat, skin, 1)
	if _member.weapon == "knuckles" and held == "":
		_stamp("knuckles", body * Transform2D(0, front_hand), func(): _box(Rect2(_arm * 0.3, -4, 3.5, 8), GOLD, 1.6))
	if _is_police() and _member.rank == Police.Rank.RIOT and held == "":
		_stamp(["shield", _facing], body * Transform2D(0, front_hand + Vector2(3, -1)), _draw_riot_shield)

func _swing_angle() -> float:
	return lerpf(lerpf(-0.7, -1.25, _guard_amount), -0.1, _punch)

## Het wapen steekt uit de voorste vuist en zwaait naar voren bij een klap. De hand zit op (0, 0)
## en het wapen steekt naar rechts uit, net als bij Prop.draw_prop().
func _draw_weapon() -> void:
	match _member.weapon:
		"knife":
			_draw_blade(15, 4)
		Weapon.KATANA:
			_draw_katana()
		"machete" when _is_yakuza():
			_draw_katana()
		"machete":
			_draw_blade(25, 6)
		"bat":
			var line := PackedVector2Array([Vector2(-5, 0), Vector2(12, 0)])
			var thick := PackedVector2Array([Vector2(12, 0), Vector2(25, 0)])
			if _is_irish():
				_draw_blackthorn()
				return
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
	if _is_biker():
		_draw_boot()
		return
	if _is_skinhead():
		_draw_high_boot(_pick(BOOTS, "hat_color"), Color("e9c34a"), _skinhead_jeans().lightened(0.4))
		return
	if _is_irish():
		_draw_high_boot(IRISH_BOOT, CREAM, IRISH_SOCK)
		return
	if _is_yakuza():
		_draw_sandal()
		return
	if _is_hooligan():
		_draw_trainer()
		return
	if _is_miami():
		_draw_miami_shoe()
		return
	if _is_cartel():
		_draw_cowboy_boot(SNAKESKIN if _member.is_don else Color("ffd92e") if _member.speed >= 12 else CARTEL_BOOT, _member.is_don)
		return
	if _is_police():
		_draw_police_shoe()
		return
	var shoe := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -5)])
	_curve(shoe, Vector2(3, -7), Vector2(8, -2))
	shoe.append(Vector2(8, 0))
	var fast := _member.speed >= 12
	if _is_mafia():
		_shape(shoe, Color("ffd92e") if fast else Color("15141b"))
		_draw_spat()
		return
	_shape(shoe, Color("15141b") if _member.is_don else Color("ffd92e") if fast else Color("f4f1ea"))

func _draw_arm(frame: Transform2D, shoulder: Vector2, hand: Vector2, sleeve: Color, skin: Color, side: float) -> void:
	var elbow := _joint(shoulder, hand, 11, 11, side)
	var arm := PackedVector2Array([shoulder, elbow, hand])
	_pen.draw_set_transform_matrix(frame)
	_stroke(arm, INK, _arm + LINE)
	if _is_biker():
		_draw_bare_arm(shoulder, elbow, hand, skin)
	elif _is_skinhead():
		_draw_bomber_sleeve(arm, sleeve)
	elif _is_yakuza():
		_draw_yakuza_arm(frame, shoulder, elbow, hand, sleeve, skin)
	elif _is_mafia() and _member.rank > GangMember.Rank.RUNNER:
		_stroke(arm, sleeve, _arm)
		_pen.draw_line(elbow.lerp(hand, 0.3), elbow.lerp(hand, 0.46), Color.WHITE, _arm + 0.6)   # manchet
	elif _is_hooligan():
		_draw_shirt_arm(shoulder, elbow, hand, sleeve, skin)
	elif _is_miami():
		_draw_miami_arm(shoulder, elbow, hand, sleeve, skin)
	elif _is_cartel():
		_draw_cartel_arm(arm, sleeve, skin)
	elif _is_police():
		_draw_police_arm(shoulder, elbow, hand, sleeve, skin)
	elif _member.is_don:
		_stroke(arm, sleeve, _arm)
		if _is_irish():
			_pen.draw_line(elbow.lerp(hand, 0.3), elbow.lerp(hand, 0.46), GOLD, _arm + 0.6)   # manchet
	else:
		_stroke(PackedVector2Array([elbow, hand]), skin, _arm * 0.86)
		_stroke(PackedVector2Array([shoulder, elbow, elbow.lerp(hand, 0.35)]), sleeve, _arm)
	_stamp("fist", frame * Transform2D(0, hand), _draw_fist.bind(POLICE_GLOVE if _wears_armor() else skin))

func _draw_fist(skin: Color) -> void:
	var fist := _arm * 0.55 + 2
	_ball(Vector2.ZERO, fist, skin)
	_pen.draw_line(Vector2(-1, -1), Vector2(fist * 0.6, -1), _shade(skin, 0.45), 1)

func _draw_torso(coat: Color) -> void:
	if _is_biker():
		_draw_leather_vest()
		return
	if _is_skinhead():
		_draw_bomber(coat)
		return
	if _is_yakuza():
		_draw_yakuza_torso()
		return
	if _is_mafia():
		_draw_suit()
		return
	if _is_hooligan():
		_draw_club_shirt()
		return
	if _is_irish():
		_draw_waistcoat()
		return
	if _is_miami():
		_draw_miami_torso()
		return
	if _is_cartel():
		_draw_cartel_torso(coat)
		return
	if _is_police():
		_draw_uniform(coat)
		return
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
	if _is_biker():
		hat = _biker_hat()
		bare = hat == BikerHat.NONE
	elif _is_skinhead():
		hair_style = 0   # het geschoren haar komt uit _draw_shaved_hair
		hat = 2 if hat == 2 else 0   # hooguit een muts
	elif _is_yakuza():
		bare = true
	elif _is_mafia():
		bare = not _wears_mafia_hat()
	elif _is_hooligan():
		hat = _fan_hat()
		bare = hat == FanHat.NONE
	elif _is_irish():
		bare = not _wears_tweed_cap()
	elif _is_miami():
		bare = not _wears_miami_hat()
	elif _is_cartel():
		bare = true   # de oude garde laat het haar zien, maar houdt het netjes
		if hair == HAIR_COLORS[6]:   # geen roze
			hair = HAIR_COLORS[0]
	elif _is_police():
		bare = _member.rank == Police.Rank.INSPECTOR   # die draagt nooit iets op het hoofd
		if _wears_armor():   # onder de helm is geen haar te zien
			hair_style = 0
		if _member.rank == Police.Rank.SWAT:
			beard = 0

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

	if beard == 2 and _is_biker():
		_draw_biker_beard(hair)
	elif beard == 2:   # volle baard
		var points := PackedVector2Array([Vector2(-11, 1)])
		_curve(points, Vector2(-10, 15), Vector2(1, 15))
		_curve(points, Vector2(11, 13), Vector2(11, 1))
		_curve(points, Vector2(3, 6), Vector2(-10.9, 1.1))
		_shape(points, hair, 1.9)
	_draw_face(skin, hair, hurt, open_mouth)
	if (beard == 1 and _is_biker()) or (beard == 3 and _is_cartel()):
		_draw_horseshoe(hair)
	elif beard == 1 and _is_cartel():
		_draw_thick_mustache(hair)
	elif beard == 1:   # snor
		_box(Rect2(-2, 5, 10, 2.7), hair, 0)

	if _is_skinhead():
		_draw_shaved_hair(skin, hair)
	elif hair_style in [1, 3, 4, 5]:
		_cap(12.5 if hair_style == 4 and bare else 11.8, hair)
	elif hair_style == 2 and _is_cartel():
		_draw_slick_hair(hair)
	elif hair_style == 2 and bare:   # hanenkam
		_shape(PackedVector2Array([Vector2(-9, -8), Vector2(-8, -20), Vector2(-2, -17), Vector2(2, -22),
			Vector2(5, -16), Vector2(9, -17), Vector2(6, -9)]), hair)
	if _is_biker():
		_draw_biker_hat(hat)
	elif _is_yakuza():
		_draw_headband()
	elif _is_mafia():
		_draw_mafia_hat()
	elif _is_hooligan():
		_draw_fan_hat(hat)
	elif _is_irish():
		if _wears_tweed_cap():
			_draw_tweed_cap()
	elif _is_miami():
		_draw_miami_hat()
	elif _is_cartel():
		pass
	elif _is_police():
		_draw_police_hat()
	else:
		_draw_hat(hat)
	if _member.is_don:   # sigaar
		_stroke(PackedVector2Array([Vector2(6, 8), Vector2(15, 7)]), INK, 3.8)
		_pen.draw_line(Vector2(6, 8), Vector2(13, 7.2), Color("8a5a2b"), 2)
		_pen.draw_circle(Vector2(15, 7), 1.6, Color("ff8a3a"))

func _draw_face(skin: Color, hair: Color, hurt: bool, open_mouth: bool) -> void:
	if _is_cartel() and (_member.is_don or _member.look.get("glasses", 0) == 1):
		_draw_aviators()
	elif _member.look.get("glasses", 0) == 1:   # zonnebril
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
			_draw_fedora(color, _color)
		4:   # bandana
			_shape(PackedVector2Array([Vector2(-11, -7), Vector2(-20, -9), Vector2(-18, -3)]), color)
			_box(Rect2(-12, -9, 24, 5), color)

func _draw_fedora(color: Color, band: Color) -> void:
	var crown := PackedVector2Array([Vector2(-10, -8), Vector2(-9, -19)])
	_curve(crown, Vector2(-4, -22), Vector2(0, -18))
	_curve(crown, Vector2(5, -22), Vector2(9, -18))
	crown.append(Vector2(10, -8))
	_shape(crown, color)
	_pen.draw_rect(Rect2(-9.2, -15, 18.4, 3.8), band)   # net boven de rand
	_oval(Vector2(0, -7), Vector2(18, 3.6), color)

# ---------- Skinheads ----------

func _is_skinhead() -> bool:
	return _outfit == GangType.SKINHEADS

## De meesten dragen een bomberjack in de bendekleur, de rest een zwarte. De Don altijd in de bendekleur.
func _bomber_color() -> Color:
	return _color if _member.is_don or _member.look.get("hat_color", 0) % 3 > 0 else BOMBER_BLACK

func _skinhead_jeans() -> Color:
	return Color("3b3f4c") if _member.is_don else _pick(LIGHT_JEANS, "pants")

## Open bomberjack over een wit shirt met bretels. Een kogelvrij vest zit onder het jack.
func _draw_bomber(coat: Color) -> void:
	var w := _half
	var sh := -SHOULDER
	var armored := _member.defense >= 12
	var accent := BOMBER_BLACK if coat == _color else _color
	_shape(_torso, Color("f4f1ea"), LINE * 1.5)
	if armored:
		_box(Rect2(-w * 0.5, sh, w * 1.1, 21), Color("4b5466"), 1.2)
		_pen.draw_line(Vector2(w * 0.05, sh), Vector2(w * 0.05, -3), Color("8a96aa"), 1.6)
		_box(Rect2(-w * 0.34, -10, w * 0.32, 6), Color("6b7688"), 1)
		_box(Rect2(w * 0.12, -10, w * 0.32, 6), Color("6b7688"), 1)
	else:
		_pen.draw_line(Vector2(-w * 0.12, sh - 2), Vector2(w * 0.12, 1), accent, 1.8)
		_pen.draw_line(Vector2(w * 0.5, sh - 2), Vector2(w * 0.32, 1), accent, 1.8)

	# De twee helften van het jack, met een kogelvrij vest eronder verder open
	var open := 0.24 if armored else 0.0
	var left := PackedVector2Array([Vector2(-w * 1.4, -30), Vector2(-w * 0.42, -30), Vector2(-w * (0.02 + open), 5), Vector2(-w * 1.4, 5)])
	var right := PackedVector2Array([Vector2(w * 1.4, -30), Vector2(w * 0.72, -30), Vector2(w * (0.36 + open), 5), Vector2(w * 1.4, 5)])
	for side: PackedVector2Array in [left, right]:
		_pen.draw_line(Vector2(side[1].x, sh - 2).lerp(side[2], 0.1), Vector2(side[2].x, 2), INK, 3)
		for part in Geometry2D.intersect_polygons(_torso, side):
			_pen.draw_colored_polygon(part, coat)
		var hem := PackedVector2Array([Vector2(side[0].x, -1.6), Vector2(side[0].x, 5), side[2], side[2] + Vector2(0, -6.6)])
		for part in Geometry2D.intersect_polygons(_torso, hem):
			_pen.draw_colored_polygon(part, _shade(coat, 0.45))
	for part in _torso_shade:
		for piece in Geometry2D.intersect_polygons(part, left):
			_pen.draw_colored_polygon(piece, Color(INK, 0.25))

	if _member.is_don:   # bontkraag
		for collar: PackedVector2Array in [PackedVector2Array([Vector2(-w * 0.44, sh - 1), Vector2(-w * 0.16, -12)]),
				PackedVector2Array([Vector2(w * 0.7, sh - 1), Vector2(w * 0.5, -12)])]:
			_stroke(collar, INK, 4.6 + 2)
			_stroke(collar, Color("d9b679"), 4.6)

	# Goud voor de rang, zoals de strepen bij andere gangs. Een Runner heeft een oranje label.
	var x := -w * 0.86
	var wide := w * 0.46
	if _member.is_don:
		_patch(Rect2(x, -15, wide, 3.4), GOLD)
	elif _member.rank <= 1:
		_pen.draw_rect(Rect2(x, -15, wide * 0.8, 2.2), Color("ff8a3a"))
	else:
		for i in range(_member.rank - 1):
			_patch(Rect2(x, -17 + i * 4.2, wide, 2.8), GOLD)

func _draw_bomber_sleeve(arm: PackedVector2Array, sleeve: Color) -> void:
	_stroke(arm, sleeve, _arm)
	_pen.draw_line(arm[1].lerp(arm[2], 0.6), arm[1].lerp(arm[2], 0.85), _shade(sleeve, 0.45), _arm)

## Hoge veterboots met een opgerolde broek of sok erboven, geel bij wie snel is
func _draw_high_boot(leather: Color, laces: Color, cuff: Color) -> void:
	var fast := _member.speed >= 12
	var boot := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -11), Vector2(3.6, -11), Vector2(4, -5.6)])
	_curve(boot, Vector2(9, -5), Vector2(9, -1.6))
	boot.append(Vector2(9, 0))
	_shape(boot, Color("ffd92e") if fast else leather)
	_pen.draw_line(Vector2(-5, -0.4), Vector2(9, -0.4), INK if fast else Color("e9c34a"), 1.5)
	for y: float in [-8.4, -6.4, -4.4]:
		_pen.draw_line(Vector2(1.4, y), Vector2(4.2, y), INK if fast else laces, 1)
	_box(Rect2(-5.2, -13.4, 9.2, 2.8), cuff, 1.2)

## Kaal of kortgeschoren, met de haarkleur van het personage
func _draw_shaved_hair(skin: Color, hair: Color) -> void:
	if _member.look.get("beard", 0) == 3:   # bakkebaarden
		_shape(PackedVector2Array([Vector2(-10.6, -3), Vector2(-10.6, 5), Vector2(-8, 9.6), Vector2(-3.8, 9.8),
			Vector2(-4.6, 6.4), Vector2(-7, 4.4), Vector2(-7, -3)]), hair, 1.4)
	var shave: Shave = SHAVES[_member.look.get("hair", 0) % SHAVES.size()]
	if shave == Shave.BALD:
		var shine := PackedVector2Array([Vector2(-2, -9.6)])
		_curve(shine, Vector2(2, -10.8), Vector2(5.4, -8.8))
		_pen.draw_polyline(shine, skin.lightened(0.55), 1.8, true)
		return
	var scalp := PackedVector2Array([Vector2(-10.6, -3)])
	for i in range(1, 9):
		scalp.append(Vector2(-10.6, -3).bezier_interpolate(Vector2(-10.4, -14.8), Vector2(10.4, -14.8), Vector2(10.6, -4.4), i / 8.0))
	_curve(scalp, Vector2(4, -9), Vector2(-3, -8.4))
	_curve(scalp, Vector2(-8, -7.4), Vector2(-8.4, -1.6))
	if shave == Shave.CROP:
		_shape(scalp, hair, 1.8)
		return
	_pen.draw_colored_polygon(scalp, skin.lerp(hair, 0.45))
	if shave == Shave.STRIPE:   # wat er overblijft van een hanenkam
		_stroke(PackedVector2Array([Vector2(-7, -8), Vector2(-2, -10), Vector2(4, -10), Vector2(7.4, -8.2)]), hair, 3)
	elif shave == Shave.LINE:   # ingeschoren streep
		_pen.draw_line(Vector2(-8, -10), Vector2(-3.6, -8.6), skin, 1.6)

# ---------- Bikers ----------

func _is_biker() -> bool:
	return _outfit == GangType.BIKERS

## Kleur van kleding die niet bij iedereen gelijk is: de meesten dragen de bendekleur, de rest zwart
func _biker_accent() -> Color:
	return _color if _member.is_don or _member.look.get("hat_color", 0) % 3 > 0 else Color("2b2b38")

## De Don draagt altijd een bandana in de bendekleur, zoals een andere Don altijd een gleufhoed draagt
func _biker_hat() -> BikerHat:
	return BikerHat.BANDANA if _member.is_don else BIKER_HATS[_member.look.get("hat", 0) % BIKER_HATS.size()]

## Open leren vest met patches over een shirt. Onder het vest zit het kogelvrije vest als iemand dat heeft.
func _draw_leather_vest() -> void:
	var w := _half
	var sh := -SHOULDER
	var armored := _member.defense >= 12
	var shirt := _pick(SHIRTS, "pants")
	_shape(_torso, shirt, LINE * 1.5)
	if armored:
		_box(Rect2(-w * 0.5, sh, w * 1.1, 21), Color("4b5466"), 1.2)
		_pen.draw_line(Vector2(w * 0.05, sh), Vector2(w * 0.05, -3), Color("8a96aa"), 1.6)
		_box(Rect2(-w * 0.34, -10, w * 0.32, 6), Color("6b7688"), 1)
		_box(Rect2(w * 0.12, -10, w * 0.32, 6), Color("6b7688"), 1)
	# Met een kogelvrij vest eronder hangt het leer verder open
	var open := 0.3 if armored else 0.0
	var left := PackedVector2Array([Vector2(-w * 1.4, -30), Vector2(-w * 0.42, -30),
		Vector2(-w * (0.05 + open), -10), Vector2(-w * (0.12 + open), 5), Vector2(-w * 1.4, 5)])
	var right := PackedVector2Array([Vector2(w * 1.4, -30), Vector2(w * 0.62, -30),
		Vector2(w * (0.42 + open * 0.6), -10), Vector2(w * (0.46 + open * 0.6), 5), Vector2(w * 1.4, 5)])
	for side: PackedVector2Array in [left, right]:
		_pen.draw_line(side[1], side[2], INK, 2)
		_pen.draw_line(side[2], side[3], INK, 2)
		for part in Geometry2D.intersect_polygons(_torso, side):
			_pen.draw_colored_polygon(part, LEATHER)
	var edge := GOLD if _member.is_don else _color
	for points: PackedVector2Array in [left, right]:
		var inward := -0.9 if points == left else 0.9
		_pen.draw_line(Vector2(points[1].x * 0.84 + points[2].x * 0.16 + inward, sh - 1), points[2] + Vector2(inward, 0), edge, 1.4)
		_pen.draw_line(points[2] + Vector2(inward, 0), Vector2(points[3].x + inward, 1), edge, 1.4)

	# Patches: de club, en goud voor de rang zoals de strepen bij andere gangs
	_patch(Rect2(w * 0.68, -16, w * 0.3, 3.6), _color)
	var x := -w * 0.86
	var wide := w * 0.48
	_patch(Rect2(x, -18, wide, 3), CREAM)
	if _member.is_don:
		_patch(Rect2(x, -13.6, wide, 3), _color)
		_patch(Rect2(x, -9.2, wide, 3), GOLD)
	else:
		for i in range(_member.rank - 1):
			_patch(Rect2(x, -13.6 + i * 4.2, wide, 2.8), GOLD)

	_pen.draw_line(Vector2(-w * 0.84, 1.5), Vector2(w * 0.86, 1.5), INK, 3.4)
	_box(Rect2(w * 0.02, 0, w * 0.3, 3), STEEL, 0.8)
	if _member.is_don or _member.look.get("glasses", 0) >= 2:   # ketting aan de riem
		var chain := PackedVector2Array([Vector2(-w * 0.3, 2.5)])
		_curve(chain, Vector2(w * 0.3, 10), Vector2(w * 0.8, 2.5))
		_pen.draw_polyline(chain, INK, 3)
		_pen.draw_polyline(chain, STEEL, 1.3)

func _patch(rect: Rect2, color: Color) -> void:
	_box(rect, color, 0.9)

## Blote arm met tattoos. Niet iedereen heeft er evenveel.
func _draw_bare_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, skin: Color) -> void:
	_stroke(PackedVector2Array([shoulder, elbow]), skin, _arm * 0.94)
	_stroke(PackedVector2Array([elbow, hand]), skin, _arm * 0.94)
	var tattoo := Color("2b5a78").lerp(Color("0f2230"), 0.0 if skin.get_luminance() > 0.35 else 0.75)
	var amount: int = 2 if _member.is_don else (_member.look.get("skin", 0) + _member.look.get("hair_color", 0)) % 3
	if amount >= 1:
		_band(shoulder.lerp(elbow, 0.78), elbow - shoulder, tattoo, 2)
	if amount == 2:
		for f: float in [0.2, 0.45, 0.68]:
			_band(elbow.lerp(hand, f), hand - elbow, tattoo, 1.7)

## Streep dwars over de arm
func _band(place: Vector2, along: Vector2, color: Color, width: float) -> void:
	var side := along.orthogonal().normalized() * _arm * 0.42
	_pen.draw_line(place - side, place + side, color, width)

## Hoge laars met een riempje, geel bij wie snel is
func _draw_boot() -> void:
	var fast := _member.speed >= 12
	var boot := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -8.5), Vector2(3.6, -8.5), Vector2(4, -5.6)])
	_curve(boot, Vector2(9, -5), Vector2(9, -1.6))
	boot.append(Vector2(9, 0))
	_shape(boot, Color("ffd92e") if fast else Color("1d1b22"))
	_pen.draw_line(Vector2(-5, -0.4), Vector2(9, -0.4), INK if fast else Color("5b5964"), 1.5)
	_pen.draw_line(Vector2(-4.6, -5.4), Vector2(3.7, -5.4), INK if fast else Color("8e8c98"), 1.2)

## Lange baard bij de een, een ronde volle baard bij de ander
func _draw_biker_beard(hair: Color) -> void:
	var points := PackedVector2Array([Vector2(-11, 1)])
	if _member.look.get("skin", 0) % 2 == 0 or _member.is_don:
		_curve(points, Vector2(-11, 13), Vector2(-4, 19))
		_curve(points, Vector2(1, 26), Vector2(6, 19))
		_curve(points, Vector2(12, 12), Vector2(11, 1))
	else:
		_curve(points, Vector2(-10, 15), Vector2(1, 15))
		_curve(points, Vector2(11, 13), Vector2(11, 1))
	_curve(points, Vector2(3, 6), Vector2(-10.9, 1.1))
	_shape(points, hair, 1.9)

## Snor die langs de mond naar beneden loopt
func _draw_horseshoe(hair: Color) -> void:
	var top := PackedVector2Array([Vector2(-2, 13), Vector2(-2, 7), Vector2(0.5, 5.8), Vector2(6.5, 5.8), Vector2(8.2, 7), Vector2(8, 13)])
	_stroke(top, INK, 4.2)
	_stroke(top, hair, 2.8)

func _draw_biker_hat(hat: BikerHat) -> void:
	var color := _biker_accent()
	match hat:
		BikerHat.CAP:   # achterstevoren
			_box(Rect2(-19, -6.5, 12, 3.2), _shade(color))
			_cap(12.8, color)
		BikerHat.BEANIE:
			_cap(13, color, -3)
			_box(Rect2(-13.5, -8, 27, 5), _shade(color, 0.2))
		BikerHat.BANDANA:
			_shape(PackedVector2Array([Vector2(-10, -7), Vector2(-21, -10), Vector2(-17.6, -5), Vector2(-20, -0.6), Vector2(-10, -4)]), color, 2.4)
			_cap(12.4, color, -4)
			for dot: Vector2 in [Vector2(-6, -9.6), Vector2(0, -12.6), Vector2(6, -10.2), Vector2(2.6, -8.4)]:
				_pen.draw_circle(dot, 1, CREAM)

# ---------- Yakuza ----------

func _is_yakuza() -> bool:
	return _outfit == GangType.YAKUZA

## De Don draagt een rode jas over een zwarte kimono, de anderen een open jas of een kimono
func _yakuza_coat() -> YakuzaCoat:
	return YakuzaCoat.DON if _member.is_don else (_member.look.get("pants", 0) % 3) as YakuzaCoat

func _yakuza_color() -> Color:
	return _color if _yakuza_coat() in [YakuzaCoat.RED_JACKET, YakuzaCoat.DON] else KIMONO_BLACK

func _yakuza_trim() -> Color:
	return LINEN if _yakuza_color() == _color else _color

func _tattoo_ink() -> Color:
	return _pick(TATTOO_INKS, "hat_color")

func _draw_yakuza_torso() -> void:
	var w := _half
	var top := -SHOULDER - 6
	var skin := _pick(SKINS, "skin")
	var style := _yakuza_coat()
	var coat := _yakuza_color()
	var trim := _yakuza_trim()
	_shape(_torso, skin, LINE * 1.5)

	# Tattoo op de borst, in het midden blijft een strook vrij
	if style != YakuzaCoat.DON:
		_on_torso(PackedVector2Array([Vector2(-w * 1.4, top), Vector2(-3, top), Vector2(1.5, 5), Vector2(-w * 1.4, 5)]), _tattoo_ink())
		_on_torso(PackedVector2Array([Vector2(8, top), Vector2(w * 1.4, top), Vector2(w * 1.4, 5), Vector2(4, 5)]), _tattoo_ink())
		_draw_wave(Vector2(w * 0.62, -11), w * 0.3)
		_pen.draw_set_transform(Vector2(w * 0.62, -16.5))
		_draw_flower(3.2)
		_pen.draw_set_transform(Vector2.ZERO)

	if _member.defense >= 12:   # kogelvrij vest onder de jas
		_box(Rect2(-w * 0.6, -SHOULDER, w * 1.3, 21), Color("4b5466"), 1.2)
		_pen.draw_line(Vector2(w * 0.05, -SHOULDER), Vector2(w * 0.05, -3), Color("8a96aa"), 1.6)
		_box(Rect2(-w * 0.34, -10, w * 0.32, 6), Color("6b7688"), 1)
		_box(Rect2(w * 0.12, -10, w * 0.32, 6), Color("6b7688"), 1)
	elif style < YakuzaCoat.KIMONO:   # buikwindsel
		_on_torso(PackedVector2Array([Vector2(-w * 1.4, -8.5), Vector2(w * 1.4, -8.5), Vector2(w * 1.4, 5), Vector2(-w * 1.4, 5)]), LINEN)
		for y: float in [-8.5, -5.6, -2.8]:
			_pen.draw_line(Vector2(-w * 0.8, y), Vector2(w * 0.85, y - 0.6), INK if y == -8.5 else Color("bdb7a8"), 1)

	match style:
		YakuzaCoat.RED_JACKET, YakuzaCoat.BLACK_JACKET:
			_coat_panel([Vector2(-w * 1.4, top), Vector2(-w * 0.5, top), Vector2(-w * 0.34, 5), Vector2(-w * 1.4, 5)], coat, trim)
			_coat_panel([Vector2(w * 1.4, top), Vector2(w * 0.8, top), Vector2(w * 0.6, 5), Vector2(w * 1.4, 5)], coat, trim)
		YakuzaCoat.KIMONO:   # de voorste schouder is bloot
			_coat_panel([Vector2(w * 1.4, -9), Vector2(w * 0.5, -7), Vector2(w * 0.2, 5), Vector2(w * 1.4, 5)], coat, coat)
			_coat_panel([Vector2(-w * 1.4, top), Vector2(-w * 0.5, top), Vector2(w * 0.55, -5), Vector2(w * 0.55, 5), Vector2(-w * 1.4, 5)], coat, trim)
			_draw_sash()
		YakuzaCoat.DON:
			var open := w * 0.12 if _member.defense >= 12 else 0.0   # dan is het vest in de hals te zien
			_coat_panel([Vector2(w * 1.4, top), Vector2(w * 0.65 + open, top), Vector2(w * 0.18 + open, -5), Vector2(w * 0.18, 5), Vector2(w * 1.4, 5)], KIMONO_BLACK, LINEN)
			_coat_panel([Vector2(-w * 1.4, top), Vector2(-w * 0.4 - open, top), Vector2(w * 0.4 - open, -5), Vector2(w * 0.4, 5), Vector2(-w * 1.4, 5)], KIMONO_BLACK, LINEN)
			_draw_sash()
			_coat_panel([Vector2(-w * 1.4, top), Vector2(-w * 0.62, top), Vector2(-w * 0.44, 5), Vector2(-w * 1.4, 5)], coat, GOLD)
			_coat_panel([Vector2(w * 1.4, top), Vector2(w * 0.92, top), Vector2(w * 0.7, 5), Vector2(w * 1.4, 5)], coat, GOLD)
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, Color(_shade(coat, 1.0), 0.2))
	if style < YakuzaCoat.KIMONO:
		_pen.draw_line(Vector2(-w * 0.84, 2), Vector2(w * 0.86, 2), INK, 2)

	# Gouden familietekens voor de rang, net zoveel als de strepen bij andere gangs
	for i in range(1 if _member.is_don else _member.rank - 1):
		var place := Vector2(-w * 0.72, -17 + i * 5.4)
		_pen.draw_circle(place, 2.8, INK, true)
		_pen.draw_circle(place, 2.1, GOLD, true)
		_pen.draw_circle(place, 0.7, INK, true)

## Kleurt het deel van de romp dat binnen de vorm valt
func _on_torso(shape: PackedVector2Array, color: Color) -> void:
	for part in Geometry2D.intersect_polygons(_torso, shape):
		_pen.draw_colored_polygon(part, color)

## Eén kant van een jas. De bies loopt van het tweede punt langs de open rand tot het een na laatste punt.
func _coat_panel(points: Array[Vector2], color: Color, trim: Color) -> void:
	_on_torso(PackedVector2Array(points), color)
	for i in range(1, points.size() - 2):
		var from := points[i]
		var to := points[i + 1]
		if from.y < -SHOULDER - 2:   # niet boven de schouder uitsteken
			from = from.lerp(to, (-SHOULDER - 2 - from.y) / (to.y - from.y))
		to = to.lerp(from, clampf((to.y - 2) / (to.y - from.y), 0, 1))
		_pen.draw_line(from, to, INK, 4)
		_pen.draw_line(from, to, trim, 2.4)

func _draw_sash() -> void:
	var w := _half
	var color := _color
	_pen.draw_line(Vector2(-w * 0.94, -1.4), Vector2(w * 0.96, -1.4), INK, 7.4)
	_pen.draw_line(Vector2(-w * 0.86, -1.4), Vector2(w * 0.88, -1.4), color, 5)
	_pen.draw_line(Vector2(-w * 0.86, -1.4), Vector2(w * 0.88, -1.4), GOLD, 1.2)

## Onderkant van een kimono. De zoom beweegt mee met de voeten.
func _draw_kimono_skirt(frame: Transform2D, hip: Vector2, back_foot: Vector2, front_foot: Vector2) -> void:
	var w := _half
	var left := minf(back_foot.x, front_foot.x) * 0.6 - w * 0.5
	var right := maxf(back_foot.x, front_foot.x) * 0.6 + w * 0.5
	var hem := hip.y + HIP - 8.5
	_pen.draw_set_transform_matrix(frame)
	_shape(PackedVector2Array([hip + Vector2(-w * 0.82, -1), hip + Vector2(w * 0.84, -1), Vector2(right, hem), Vector2(left, hem)]), KIMONO_BLACK)
	_pen.draw_line(Vector2(left, hem - 1.2), Vector2(right, hem - 1.2), LINEN if _member.is_don else _color, 2)
	_pen.draw_line(hip + Vector2(w * 0.25, 0), Vector2(lerpf(left, right, 0.6), hem), INK, 1.4)

## Wijde mouw over een arm met tattoos. Bij een kimono is de voorste arm bloot.
func _draw_yakuza_arm(frame: Transform2D, shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color, skin: Color) -> void:
	var front := shoulder.x > 0
	var style := _yakuza_coat()
	var ink := _tattoo_ink() if front else _shade(_tattoo_ink(), 0.16)
	_stroke(PackedVector2Array([shoulder, elbow, hand]), skin, _arm * 0.94)
	_stroke(PackedVector2Array([shoulder, elbow, elbow.lerp(hand, 0.55)]), ink, _arm * 0.94)
	var bare := style == YakuzaCoat.KIMONO and front
	var long := style == YakuzaCoat.DON or style == YakuzaCoat.KIMONO and not front
	var flowers: Array[Vector2] = []
	if bare:
		flowers.append(shoulder.lerp(elbow, 0.25))
		_draw_arm_wave(shoulder.lerp(elbow, 0.72), elbow - shoulder)
	if not long:
		_draw_arm_wave(elbow.lerp(hand, 0.5), hand - elbow)
		flowers.append(elbow.lerp(hand, 0.12))
	if not bare:
		var end := elbow.lerp(hand, 0.4) if long else shoulder.lerp(elbow, 0.8)
		var line := PackedVector2Array([shoulder, elbow, end]) if long else PackedVector2Array([shoulder, end])
		var before := elbow if long else shoulder
		var width := _arm * 1.15
		_stroke(line, INK, width + LINE)
		_stroke(line, sleeve, width)
		var side := (end - before).orthogonal().normalized() * width * 0.46
		_pen.draw_line(end - side, end + side, GOLD if style == YakuzaCoat.DON else _yakuza_trim(), 2.2)
	for place in flowers:
		_stamp("flower", frame * Transform2D(0, place), _draw_flower.bind(_arm * 0.3))

## Bloem met vijf blaadjes rond (0, 0)
func _draw_flower(size: float) -> void:
	for i in range(5):
		_pen.draw_circle(Vector2.from_angle(TAU * i / 5 - PI / 2) * size * 0.75, size * 0.62, TATTOO_RED)
	_pen.draw_circle(Vector2.ZERO, size * 0.42, GOLD)

func _draw_wave(center: Vector2, size: float) -> void:
	var points := PackedVector2Array([center + Vector2(-size, 0)])
	_curve(points, center + Vector2(-size / 2, -size), center)
	_curve(points, center + Vector2(size / 2, -size), center + Vector2(size, 0))
	_pen.draw_polyline(points, TATTOO_FOAM, 1.3)

## Golf dwars over de arm
func _draw_arm_wave(place: Vector2, along: Vector2) -> void:
	var side := along.orthogonal().normalized() * _arm * 0.42
	var bump := along.normalized() * _arm * 0.3
	_pen.draw_polyline(PackedVector2Array([place - side, place - side * 0.5 - bump, place, place + side * 0.5 - bump, place + side]), TATTOO_FOAM, 1.3)

## Houten slipper met een sok, geel bij wie snel is
func _draw_sandal() -> void:
	var sock := PackedVector2Array([Vector2(-4.4, -2), Vector2(-4.4, -6)])
	_curve(sock, Vector2(3, -7.4), Vector2(7.4, -2))
	_shape(sock, Color("ffd92e") if _member.speed >= 12 else LINEN, 2.4)
	_box(Rect2(-6, -2.2, 14.5, 2.2), WOOD, 2)

## Witte hoofdband met een rode stip, bij ongeveer de helft
func _draw_headband() -> void:
	if _member.is_don or _member.look.get("hat", 0) % 2 == 0:
		return
	_shape(PackedVector2Array([Vector2(-10, -8), Vector2(-19, -12), Vector2(-18, -6), Vector2(-21, -2), Vector2(-10, -4.6)]), LINEN, 2)
	var band := PackedVector2Array([Vector2(-11.8, -9.6)])
	_curve(band, Vector2(0, -13), Vector2(11.6, -10))
	band.append(Vector2(11.8, -5.6))
	_curve(band, Vector2(0, -8.6), Vector2(-11.8, -4.8))
	_shape(band, LINEN, 2.2)
	_pen.draw_circle(Vector2(3.6, -9), 2.1, _color, true)

func _draw_katana() -> void:
	_pen.draw_line(Vector2(-9, 0), Vector2(2, 0), INK, 5.2)
	_pen.draw_line(Vector2(-8, 0), Vector2(1, 0), Color("7d2020"), 2.8)
	var blade := PackedVector2Array([Vector2(3, -1.8)])
	_curve(blade, Vector2(18, -3.4), Vector2(31, -0.8))
	blade.append(Vector2(28.5, 1.4))
	_curve(blade, Vector2(16, 0.4), Vector2(3, 1.6))
	_shape(blade, Color("e8edf4"), 2)
	_box(Rect2(1.2, -4, 2.2, 8), GOLD, 1.4)

# ---------- Hooligans ----------

func _is_hooligan() -> bool:
	return _outfit == GangType.HOOLIGANS

## Feller dan _color, anders lijkt oranje op bruin
func _club_color() -> Color:
	return GangType.INFO[GangType.HOOLIGANS].color

## De Don draagt altijd een donker vissershoedje met een gouden band
func _fan_hat() -> FanHat:
	return FanHat.BUCKET if _member.is_don else FAN_HATS[_member.look.get("hat", 0) % FAN_HATS.size()]

func _has_scarf() -> bool:
	return _member.is_don or _member.look.get("glasses", 0) != 2

## Gestreept clubshirt met een schildje, en bij de meesten een clubsjaal
func _draw_club_shirt() -> void:
	var w := _half
	var sh := -SHOULDER
	_shape(_torso, _club_color(), LINE * 1.5)
	for i in range(-2, 3):
		var x := i * w * 0.46
		var stripe := PackedVector2Array([Vector2(x - w * 0.12, -30), Vector2(x + w * 0.12, -30), Vector2(x + w * 0.12, 5), Vector2(x - w * 0.12, 5)])
		for part in Geometry2D.intersect_polygons(_torso, stripe):
			_pen.draw_colored_polygon(part, CLUB_WHITE)
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, Color(_shade(_club_color(), 1.0), 0.22))
	if _member.defense >= 12:   # kogelvrij vest over het shirt, de strepen blijven eromheen zichtbaar
		_box(Rect2(-w * 0.6, sh + 3, w * 1.25, 16), Color("353b47"), 1.6)
		_pen.draw_line(Vector2(w * 0.05, sh + 3), Vector2(w * 0.05, -3), Color("6b7688"), 1.6)
		_box(Rect2(-w * 0.48, -10, w * 0.42, 6), Color("525c6d"), 1)
		_box(Rect2(w * 0.16, -10, w * 0.42, 6), Color("525c6d"), 1)
	else:
		_shape(PackedVector2Array([Vector2(-3.4, sh - 3), Vector2(8, sh - 3), Vector2(3, sh + 3.4)]), CLUB_NAVY, 1.2)
	var badge := Vector2(w * 0.62, -14.5)
	_shape(PackedVector2Array([badge + Vector2(-2.2, -2.4), badge + Vector2(2.2, -2.4), badge + Vector2(2.2, 0.6), badge + Vector2(0, 3), badge + Vector2(-2.2, 0.6)]),
		GOLD if _member.is_don else CLUB_NAVY, 1)
	_pen.draw_line(Vector2(-w * 0.82, 1.5), Vector2(w * 0.85, 1.5), INK, 3)
	if _has_scarf():
		_draw_scarf()
	if not _member.is_don:
		_draw_rank_mark()

func _draw_scarf() -> void:
	var sh := -SHOULDER
	var tail := PackedVector2Array([Vector2(-4.6, sh + 2), Vector2(-6, -7)])
	_stroke(tail, INK, 5.2 + LINE)
	_stroke(tail, _club_color(), 5.2)
	for y: float in [-15.0, -11.4, -7.8]:
		_pen.draw_line(Vector2(-8.4, y), Vector2(-2.8, y), CLUB_WHITE, 1.8)
	var around := PackedVector2Array([Vector2(-8.5, sh - 1.5)])
	_curve(around, Vector2(1, sh + 3.6), Vector2(9.5, sh - 1.5))
	_stroke(around, INK, 5 + LINE)
	_stroke(around, _club_color(), 5)
	for x: float in [-5.6, 0.2, 5.8]:
		_pen.draw_line(Vector2(x, sh - 1.4), Vector2(x + 0.2, sh + 3.2), CLUB_WHITE, 2.2)

## Korte mouw met witte rand. Vanaf Capo zit er een gouden aanvoerdersband om de voorste arm.
func _draw_shirt_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color, skin: Color) -> void:
	_stroke(PackedVector2Array([shoulder, elbow, hand]), skin, _arm * 0.9)
	_stroke(PackedVector2Array([shoulder, shoulder.lerp(elbow, 0.7)]), sleeve, _arm)
	var captain := _member.is_don or _member.rank >= GangMember.Rank.CAPO
	# De voorste arm begint rechts van het midden
	if captain and shoulder.x > 0:
		_band(shoulder.lerp(elbow, 0.72), elbow - shoulder, INK, 6)
		_band(shoulder.lerp(elbow, 0.72), elbow - shoulder, GOLD, 3.6)
	else:
		_band(shoulder.lerp(elbow, 0.86), elbow - shoulder, CLUB_WHITE, 1.8)

## Sportschoen met clubstrepen, geel bij wie snel is
func _draw_trainer() -> void:
	var fast := _member.speed >= 12
	var shoe := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -5)])
	_curve(shoe, Vector2(3, -7), Vector2(8, -2))
	shoe.append(Vector2(8, 0))
	_shape(shoe, Color("ffd92e") if fast else CLUB_WHITE)
	for x: float in [-1.0, 1.7]:
		_pen.draw_line(Vector2(x, -4.7), Vector2(x + 2.4, -1.2), CLUB_NAVY if fast else _club_color(), 1.2)

func _draw_fan_hat(hat: FanHat) -> void:
	var white: bool = _member.look.get("hat_color", 0) % 3 == 0
	var color := CLUB_NAVY if _member.is_don else CLUB_WHITE if white else _club_color()
	var trim := GOLD if _member.is_don else _club_color() if white else CLUB_WHITE
	match hat:
		FanHat.CAP:
			_cap(12.8, color)
			_box(Rect2(1, -6, 18, 3.4), trim)
		FanHat.BEANIE:
			_cap(13, color, -3)
			_box(Rect2(-13.5, -8, 27, 5), trim)
			_ball(Vector2(0, -17.5), 3, trim, 2.4)
		FanHat.BUCKET:
			var crown := PackedVector2Array([Vector2(-9.6, -9), Vector2(-8, -18.6)])
			_curve(crown, Vector2(0, -21), Vector2(8, -18.6))
			crown.append(Vector2(10, -9))
			_shape(crown, color)
			var brim := PackedVector2Array([Vector2(-10, -10), Vector2(10.4, -10), Vector2(16, -3.4)])
			_curve(brim, Vector2(0, -7.6), Vector2(-15, -3.4))
			_shape(brim, _shade(color, 0.12))
			_pen.draw_line(Vector2(-9.4, -11.2), Vector2(9.8, -11.2), trim, 2.4)

# ---------- Verwondingen ----------

const BRUISE := Color("7a3f78")
const SCRATCH := Color("a8433f")
const PLASTER := Color("f3dcc0")

## Bij de een zit een verwonding links, bij de ander rechts. Dat blijft bij het personage zo.
func _wound_side() -> bool:
	return (_member.look.get("hair", 0) + _member.look.get("skin", 0) + _member.look.get("hair_color", 0)) % 2 == 0

## Licht: schrammen. Gewoon: ook een blauw oog. Zwaar: ook een pleister en een bloedneus.
func _draw_face_wounds(wounds: int, skin: Color) -> void:
	var left := _wound_side()
	var eye := Vector2(-1, -1.4) if left else Vector2(7, -1.4)
	for i in range(2):   # schrammen op de wang
		_pen.draw_line(Vector2(-8.5 + i * 2.6, 3.5), Vector2(-7 + i * 2.6, 6.5), SCRATCH, 1.2)
	if wounds > 1:
		if _member.look.get("glasses", 0) == 1:   # barst in de zonnebril
			_pen.draw_line(eye + Vector2(-2.5, -2), eye + Vector2(1, 0.5), Color.WHITE, 0.9)
			_pen.draw_line(eye + Vector2(1, 0.5), eye + Vector2(2.6, -1.6), Color.WHITE, 0.9)
			_pen.draw_line(eye + Vector2(1, 0.5), eye + Vector2(0.6, 2.6), Color.WHITE, 0.9)
		else:   # dichtgeslagen oog
			_oval(eye, Vector2(4.2, 4), BRUISE, 1)
			_oval(eye + Vector2(0, -0.8), Vector2(3, 2), skin.lerp(BRUISE, 0.45), 0)
			_pen.draw_line(eye + Vector2(-3, 0.9), eye + Vector2(3, 0.9), INK, 1.6)
	if wounds > 2:
		# Pleister over de neus
		_pen.draw_line(Vector2(0, 1.6), Vector2(9, 3), INK, 4)
		_pen.draw_line(Vector2(0.7, 1.7), Vector2(8.3, 2.9), PLASTER, 2.6)
		_pen.draw_line(Vector2(5.4, 4.8), Vector2(5.4, 7), Blood.FRESH, 1.6)   # bloedneus

## Een scheur in de kleren, bij zware verwondingen een tweede met een beetje bloed
func _draw_body_wounds(wounds: int, skin: Color) -> void:
	var w := _half
	_torso_tear(Vector2(-w * 0.45, -14), skin)
	if wounds > 2:
		_torso_tear(Vector2(w * 0.1, -6), skin)
		_pen.draw_line(Vector2(w * 0.1 - 2.6, -5), Vector2(w * 0.1 + 2.6, -7), Blood.DRIED, 1.5)

## Gerafeld gat waar de huid doorheen komt
func _torso_tear(center: Vector2, skin: Color) -> void:
	var edge := PackedVector2Array([Vector2(-5, 2.4), Vector2(-2, -0.8), Vector2(0, -0.4), Vector2(5, -3.2),
		Vector2(2.6, 0.6), Vector2(0.6, 0.8), Vector2(-1, 2.6)])
	_on_torso(Transform2D(0, Vector2.ONE * 1.35, 0, center) * edge, INK)
	_on_torso(Transform2D(0, center) * edge, skin)

# ---------- Mafia ----------

const SUITS := [Color("33323f"), Color("3d3b4c"), Color("2b2a35"), Color("2e3448"), Color("454250")]
const WHITE_SHIRT := Color("f4f1ea")
const OVERCOAT := Color("222129")
const ROSE := Color("d8362f")

func _is_mafia() -> bool:
	return _outfit == GangType.MAFIA

## Alleen de Don draagt een pak in de bendekleur
func _mafia_suit() -> Color:
	return _color if _member.is_don else _pick(SUITS, "pants")

## Een Runner loopt in hemdsmouwen, een Underboss draagt een lange jas over zijn pak
func _mafia_sleeve() -> Color:
	match _member.rank:
		GangMember.Rank.RUNNER: return WHITE_SHIRT
		GangMember.Rank.UNDERBOSS: return OVERCOAT
	return _mafia_suit()

## Pak met das. De rang zie je aan de kleding: gilet, pak, krijtstreep, lange jas, paars pak.
## Bij een goede verdediging hangt het jasje open over een kogelvrij vest.
func _draw_suit() -> void:
	var w := _half
	var sh := -SHOULDER
	var rank := _member.rank
	var suit := _mafia_suit()
	var runner := rank == GangMember.Rank.RUNNER
	_shape(_torso, suit, LINE * 1.5)
	if rank >= GangMember.Rank.CAPO:
		var x := -w * 1.1
		while x < w * 1.1:
			for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, sh - 6), Vector2(x, 4)]), _torso):
				_pen.draw_line(line[0], line[1], suit.lightened(0.35), 0.7)
			x += 2.8
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, Color(_shade(suit, 1), 0.24))

	# Overhemd met das: de meesten dragen een paarse das, sommigen een paars hemd
	var purple_shirt: bool = not runner and _member.look.get("hat_color", 0) % 3 == 0
	var shirt := INK.lightened(0.08) if _member.is_don else _color if purple_shirt else WHITE_SHIRT
	var tie := WHITE_SHIRT if _member.is_don else OVERCOAT if purple_shirt else _color
	if _member.defense >= 12:
		_box(Rect2(-w * 0.42, sh + 1, w * 1.05, 19.4), Color("4b5466"), 1.4)
		_pen.draw_line(Vector2(w * 0.1, sh + 8), Vector2(w * 0.1, -2), Color("8a96aa"), 1.4)
		_box(Rect2(-w * 0.3, -9, w * 0.32, 5.4), Color("6b7688"), 1)
		_box(Rect2(w * 0.2, -9, w * 0.32, 5.4), Color("6b7688"), 1)
		_shape(PackedVector2Array([Vector2(-4, sh - 2.5), Vector2(8, sh - 2.5), Vector2(3, sh + 7)]), shirt, 1.2)
		_shape(PackedVector2Array([Vector2(1, sh - 2), Vector2(5, sh - 2), Vector2(3.4, sh + 5)]), tie, 0.8)
	else:
		_shape(PackedVector2Array([Vector2(-5, sh - 2.5), Vector2(8, sh - 2.5), Vector2(3, -6)]), shirt, 1.4)
		_shape(PackedVector2Array([Vector2(1, sh - 2), Vector2(5, sh - 2), Vector2(6, -13), Vector2(3.2, -9), Vector2(0.6, -13)]), tie, 1)
		if not runner:
			var lapel := _color if rank == GangMember.Rank.UNDERBOSS else suit.lightened(0.14)
			_shape(PackedVector2Array([Vector2(-5, sh - 2.5), Vector2(-8, -17), Vector2(-4.8, -15.4), Vector2(3, -5.4)]), lapel, 1.2)
			_shape(PackedVector2Array([Vector2(8, sh - 2.5), Vector2(10.6, -17), Vector2(7.6, -15.4), Vector2(3, -5.4)]), lapel, 1.2)
		for y: float in ([-4.4, -1.0] if runner else [-2.4]):
			_ball(Vector2(3, y), 1.1, INK if runner else GOLD, 0.6)
	_pen.draw_line(Vector2(-w * 0.82, 2), Vector2(w * 0.85, 2), INK, 2)

	if _member.is_don:   # roos in het knoopsgat
		_ball(Vector2(-w * 0.62, -15.5), 2.7, ROSE, 1.2)
		_pen.draw_arc(Vector2(-w * 0.62, -15.5), 1.2, 0, PI * 1.4, 8, ROSE.lightened(0.6), 0.8)
	else:   # gouden speldjes, evenveel als de strepen bij andere gangs
		for i in range(rank - 1):
			_box(Rect2(-w * 0.88, -15.4 + i * 4.4, w * 0.34, 2.4), GOLD, 1.2)

## Panden van de lange jas, achter het bovenlijf en voor de benen
func _draw_coat_tails() -> void:
	var w := _half
	_shape(PackedVector2Array([Vector2(-w * 0.9, -4), Vector2(-w * 1.22, 13), Vector2(-w * 0.05, 14), Vector2(w * 0.2, 0)]), OVERCOAT)
	_shape(PackedVector2Array([Vector2(w * 0.9, -4), Vector2(w * 1.2, 13), Vector2(w * 0.55, 14), Vector2(w * 0.35, 0)]), OVERCOAT)

## Witte slobkous over de schoen, vanaf Soldier
func _draw_spat() -> void:
	if _member.rank == GangMember.Rank.RUNNER:
		return
	_shape(PackedVector2Array([Vector2(-5, -2.8), Vector2(-4.8, -7), Vector2(3.2, -6.8), Vector2(4.4, -3.2)]), WHITE_SHIRT, 1.6)

## Wie van zichzelf niets op het hoofd draagt, doet dat ook hier niet. De Don draagt altijd een hoed.
func _wears_mafia_hat() -> bool:
	return _member.is_don or _member.look.get("hat", 0) in [1, 2, 3, 4]

func _draw_mafia_hat() -> void:
	if not _wears_mafia_hat():
		return
	if _member.is_don:
		_draw_fedora(WHITE_SHIRT, _color)
	elif _member.rank == GangMember.Rank.RUNNER:   # platte pet
		var tweed := _mafia_suit().lightened(0.2)
		var cap := PackedVector2Array([Vector2(-13, -5)])
		_curve(cap, Vector2(-14, -14), Vector2(-2, -16))
		_curve(cap, Vector2(12, -16.4), Vector2(17, -7))
		_curve(cap, Vector2(17, -4.6), Vector2(13, -5))
		_curve(cap, Vector2(0, -8.6), Vector2(-12.9, -5.1))
		_shape(cap, tweed)
		_pen.draw_line(Vector2(4, -8.2), Vector2(14, -6.8), _shade(tweed, 0.5), 1.2)
	else:
		_draw_fedora(_mafia_suit(), _color)

# ---------- The Irish ----------

const TWEEDS := [Color("c09a6b"), Color("5a6b45"), Color("4a3a30"), Color("c09a6b"), Color("6f7480"), Color("9c5f35")]
const IRISH_GREEN := Color("2d5a41")
const IRISH_PANTS := [Color("4a3a30"), Color("55483a"), Color("3f3a38"), Color("4a3a30"), Color("4d4f45")]
const IRISH_BOOT := Color("5e2f22")
const IRISH_SOCK := Color("9a948c")

func _is_irish() -> bool:
	return _outfit == GangType.IRISH

## De rang zie je aan het gilet: zandkleur, bendekleur, olijf, donker met das, en groen voor de Don
func _waistcoat_color() -> Color:
	match _member.rank:
		GangMember.Rank.RUNNER: return TWEEDS[0]
		GangMember.Rank.SOLDIER: return _color
		GangMember.Rank.CAPO: return TWEEDS[1]
		GangMember.Rank.UNDERBOSS: return TWEEDS[2]
	return IRISH_GREEN

## Tweed gilet over een wit hemd, met een halsdoek of das.
## Bij een goede verdediging hangt het gilet open over een kogelvrij vest.
func _draw_waistcoat() -> void:
	var w := _half
	var sh := -SHOULDER
	var rank := _member.rank
	var armored := _member.defense >= 12
	var tweed := _waistcoat_color()
	var tie := _color if _member.is_don else IRISH_GREEN
	var has_tie := rank >= GangMember.Rank.UNDERBOSS
	_shape(_torso, WHITE_SHIRT, LINE * 1.5)
	if armored:
		_box(Rect2(-w * 0.5, sh + 1, w * 1.1, 20), Color("4b5466"), 1.2)
		_pen.draw_line(Vector2(w * 0.05, sh + 1), Vector2(w * 0.05, -2), Color("8a96aa"), 1.6)
		_box(Rect2(-w * 0.34, -9, w * 0.32, 5.4), Color("6b7688"), 1)
		_box(Rect2(w * 0.12, -9, w * 0.32, 5.4), Color("6b7688"), 1)
	if has_tie:
		_shape(PackedVector2Array([Vector2(1, sh - 2), Vector2(5, sh - 2), Vector2(6, -13), Vector2(3.2, -9), Vector2(0.6, -13)]), tie, 1)

	# De twee helften van het gilet, met een kogelvrij vest eronder verder open
	var open := w * 0.24 if armored else 0.0
	var left := PackedVector2Array([Vector2(-w * 1.4, -30), Vector2(-w * 0.5, -30), Vector2(2.6 - open, -10), Vector2(2.6 - open, 5), Vector2(-w * 1.4, 5)])
	var right := PackedVector2Array([Vector2(w * 1.4, -30), Vector2(w * 0.74, -30), Vector2(2.6 + open, -10), Vector2(2.6 + open, 5), Vector2(w * 1.4, 5)])
	for side: PackedVector2Array in [left, right]:
		_on_torso(side, tweed)
		for part in Geometry2D.intersect_polygons(_torso, side):
			_draw_tweed(part, tweed, rank % 2 == 0)
		var top := side[1].lerp(side[2], 0.2)
		_pen.draw_line(top, side[2], INK, 1.4)
		_pen.draw_line(side[2], Vector2(side[2].x, 2), INK, 1.4)
		var out := -1.0 if side == left else 1.0
		_shape(PackedVector2Array([top, top + Vector2(out * w * 0.2, 6), side[2] + Vector2(out * 3.6, -2.6), side[2]]), tweed.lightened(0.14), 1.1)
	for part in _torso_shade:
		for piece in Geometry2D.intersect_polygons(part, left):
			_pen.draw_colored_polygon(piece, Color(INK, 0.22))
	for y: float in [-7.0, -3.6]:
		_ball(Vector2(4.6 + open, y), 1.0, GOLD, 0.6)
	_pen.draw_line(Vector2(-w * 0.82, 2), Vector2(w * 0.85, 2), INK, 2)

	if rank >= GangMember.Rank.CAPO:   # horlogeketting
		var chain := PackedVector2Array([Vector2(3 - open, -4.6)])
		_curve(chain, Vector2(-w * 0.3, 2), Vector2(-w * 0.72, -4.6))
		_pen.draw_polyline(chain, INK, 2.8, true)
		_pen.draw_polyline(chain, GOLD, 1.4, true)
	if not has_tie:
		_draw_neckerchief(IRISH_GREEN if rank != GangMember.Rank.CAPO else _color)
	if not _member.is_don:   # gouden speldjes, evenveel als de strepen bij andere gangs
		for i in range(rank - 1):
			_box(Rect2(-w * 0.88, -15.4 + i * 3.8, w * 0.34, 2.2), GOLD, 1.2)

func _draw_neckerchief(color: Color) -> void:
	var cloth := PackedVector2Array([Vector2(-6, -25)])
	_curve(cloth, Vector2(2, -20), Vector2(10, -25))
	cloth.append_array([Vector2(8.6, -20.6), Vector2(4.8, -14), Vector2(1.4, -17), Vector2(-6, -21)])
	_shape(cloth, color, 1.8)

## Stof met een ruit of visgraat, uitgeknipt op de vorm van area
func _draw_tweed(area: PackedVector2Array, color: Color, checked: bool) -> void:
	var lines: Array[PackedVector2Array] = []
	if checked:
		for i in range(-3, 4):
			lines.append(PackedVector2Array([Vector2(i * 6.0, -32), Vector2(i * 6.0, 6)]))
			lines.append(PackedVector2Array([Vector2(-24, i * 6.0 - 12), Vector2(24, i * 6.0 - 12)]))
	else:
		for row in range(8):
			var zigzag := PackedVector2Array()
			for i in range(-6, 7):
				zigzag.append(Vector2(i * 3.0, -26 + row * 4.0 + (i & 1) * 2.0))
			lines.append(zigzag)
	for line in lines:
		for part in Geometry2D.intersect_polyline_with_polygon(line, area):
			_pen.draw_polyline(part, _shade(color, 0.32) if checked else color.lightened(0.24), 0.9)

## Wie van zichzelf niets op het hoofd draagt, doet dat ook hier niet. De Don draagt altijd een pet.
func _wears_tweed_cap() -> bool:
	return _member.is_don or _member.look.get("hat", 0) in [1, 2, 3, 4]

## Ruime platte pet van acht banen, met een knoopje bovenop
func _draw_tweed_cap() -> void:
	var tweed := _color if _member.is_don else _pick(TWEEDS, "hat_color")
	var peak := PackedVector2Array([Vector2(2, -9.4)])
	_curve(peak, Vector2(14, -11.6), Vector2(21, -4.6))
	_curve(peak, Vector2(20, -2.6), Vector2(16, -3.4))
	_curve(peak, Vector2(9, -5.6), Vector2(2, -5.4))
	_shape(peak, _shade(tweed, 0.28), 2.4)
	var crown := PackedVector2Array([Vector2(-14, -5.4)])
	_curve(crown, Vector2(-17.6, -15.4), Vector2(-7, -18.8))
	_curve(crown, Vector2(3, -21.6), Vector2(12, -16.6))
	_curve(crown, Vector2(18, -12.6), Vector2(16.4, -7))
	_curve(crown, Vector2(8, -10.4), Vector2(0, -9.6))
	_curve(crown, Vector2(-8, -9), Vector2(-13.9, -5.5))
	_shape(crown, tweed)
	_draw_tweed(crown, tweed, _member.is_don or _member.look.get("pants", 0) % 2 == 0)
	for x: float in [-7.4, 7.4]:
		var seam := PackedVector2Array([Vector2(0, -19.4)])
		_curve(seam, Vector2(x * 0.8, -15.6), Vector2(x, -9.6))
		_pen.draw_polyline(seam, _shade(tweed, 0.5), 1.1, true)
	_oval(Vector2(0, -19.8), Vector2(1.9, 1.4), _shade(tweed, 0.2), 1.6)

## Knuppel van sleedoorn met een dikke knop
func _draw_blackthorn() -> void:
	var stick := PackedVector2Array([Vector2(-6, 0), Vector2(8, -0.6), Vector2(22, 0.4)])
	_pen.draw_round_line(stick, INK, 3.4 + LINE)
	_pen.draw_round_line(stick, Color("4a2f1e"), 3.4)
	_oval(Vector2(25, 0), Vector2(5.2, 4.6), Color("4a2f1e"), 2.4)
	_pen.draw_line(Vector2(23.4, -2), Vector2(26.4, -2), Color("8a6040"), 1.2)

# ---------- Miami Gangsters ----------

const MIAMI_WHITE := Color("fbf6ec")
const MIAMI_LEAF := Color("5fb3a8")
const MIAMI_BLACK := Color("24232b")
const BOOT_BROWN := Color("7a4a28")
const SNAKESKIN := Color("d9a94a")

func _is_miami() -> bool:
	return _outfit == GangType.MIAMI

## Feller dan _color, anders wordt roze te dof
func _miami_pink() -> Color:
	return GangType.INFO[GangType.MIAMI].color

## Vanaf Capo een wit pak, daaronder een los bloemenhemd
func _wears_white_suit() -> bool:
	return _member.is_don or _member.rank >= GangMember.Rank.CAPO

func _miami_sleeve() -> Color:
	return _miami_pink() if _member.rank == GangMember.Rank.RUNNER and not _member.is_don else MIAMI_WHITE

func _miami_pants() -> Color:
	return _miami_pink() if _member.rank == GangMember.Rank.SOLDIER and not _member.is_don else MIAMI_WHITE

func _draw_miami_torso() -> void:
	var w := _half
	_shape(_torso, _miami_sleeve(), LINE * 1.5)
	if _wears_white_suit():
		_draw_open_jacket()
	else:
		_draw_flower_shirt()
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, Color(_shade(_miami_sleeve(), 1), 0.22))
	_draw_gold_chain()
	if not _member.is_don:   # gouden speldjes, evenveel als de strepen bij andere gangs
		for i in range(_member.rank - 1):
			_box(Rect2(-w * 0.88, -14.4 + i * 4.4, w * 0.34, 2.4), GOLD, 1.2)

## Hemd met open kraag: roze met witte bloemen voor een Runner, wit met roze voor een Soldier
func _draw_flower_shirt() -> void:
	var w := _half
	var sh := -SHOULDER
	var shirt := _miami_sleeve()
	var pink := shirt == _miami_pink()
	for leaf: Vector2 in [Vector2(-0.62, -4), Vector2(-0.2, -9), Vector2(0.62, -11), Vector2(0.42, -1)]:
		var root := Vector2(leaf.x * w, leaf.y)
		_on_torso(PackedVector2Array([root, root + Vector2(-2.4, -3), root + Vector2(-1.4, -6.4), root + Vector2(1.2, -3)]),
			_shade(shirt, 0.36) if pink else MIAMI_LEAF)
	for place: Vector2 in [Vector2(-0.5, -11), Vector2(-0.36, -2.4), Vector2(0.7, -6), Vector2(0.72, -15.5)]:
		_draw_hibiscus(Vector2(place.x * w, place.y), 1.2, MIAMI_WHITE if pink else _miami_pink())
	if _member.defense >= 12:
		_draw_miami_vest()
	else:
		_pen.draw_line(Vector2(3.2, -14), Vector2(3.2, 2), _shade(shirt, 0.45), 1.1)
	_shape(PackedVector2Array([Vector2(-3, sh - 2.8), Vector2(8.2, sh - 2.8), Vector2(3.4, -14)]), _pick(SKINS, "skin"), 1.1)
	var collar := shirt.lightened(0.22)
	_shape(PackedVector2Array([Vector2(-4, sh - 2.8), Vector2(-7, -20), Vector2(2, -14)]), collar, 1.2)
	_shape(PackedVector2Array([Vector2(8.2, sh - 2.8), Vector2(11, -20), Vector2(4.4, -14)]), collar, 1.2)
	_pen.draw_line(Vector2(-w * 0.82, 2), Vector2(w * 0.85, 2), INK, 2)

func _draw_hibiscus(center: Vector2, size: float, color: Color) -> void:
	for i in range(5):
		_pen.draw_circle(center + Vector2.from_angle(TAU * i / 5 - PI / 2) * 1.7 * size, 1.15 * size, color)
	_pen.draw_circle(center, 0.8 * size, GOLD)

## Wit jasje dat openhangt over een roze hemd, bij een Underboss over een zwart bloemenhemd
func _draw_open_jacket() -> void:
	var w := _half
	var sh := -SHOULDER
	var underboss := not _member.is_don and _member.rank == GangMember.Rank.UNDERBOSS
	_on_torso(PackedVector2Array([Vector2(-5, -30), Vector2(10, -30), Vector2(7, 5), Vector2(-1, 5)]), MIAMI_BLACK if underboss else _miami_pink())
	if _member.defense >= 12:
		_draw_miami_vest()
	elif underboss:
		for place: Vector2 in [Vector2(1.4, -9.6), Vector2(4.8, -3.4), Vector2(5.4, -12)]:
			_draw_hibiscus(place, 0.85, _miami_pink())
	_shape(PackedVector2Array([Vector2(-2, sh - 2.8), Vector2(8, sh - 2.8), Vector2(3.4, -14.4)]), _pick(SKINS, "skin"), 1.1)
	var lapel := _miami_pink() if underboss else Color.WHITE
	_shape(PackedVector2Array([Vector2(-4.4, sh - 2.8), Vector2(-9, -18.6), Vector2(-6, -16.6), Vector2(-1.2, -7)]), lapel, 1.2)
	_shape(PackedVector2Array([Vector2(8.6, sh - 2.8), Vector2(12, -18.6), Vector2(10, -16.6), Vector2(7, -7)]), lapel, 1.2)
	_pen.draw_line(Vector2(-1.2, -7), Vector2(-1, 2), INK, 1.6)
	_pen.draw_line(Vector2(7, -7), Vector2(6.8, 2), INK, 1.6)
	if _member.is_don:   # roze pochet
		_shape(PackedVector2Array([Vector2(-w * 0.8, -11.4), Vector2(-w * 0.72, -14.4), Vector2(-w * 0.58, -12.6), Vector2(-w * 0.46, -14.6), Vector2(-w * 0.4, -11.4)]), _miami_pink(), 1)
	_pen.draw_line(Vector2(-w * 0.82, 2), Vector2(w * 0.85, 2), INK, 2)

## Kogelvrij vest, onder het jasje of over het hemd
func _draw_miami_vest() -> void:
	if _wears_white_suit():
		_draw_vest_under(-2.4, 7.4)
	else:
		_draw_vest_under(-_half * 0.6, _half * 0.65)

func _draw_vest_under(left: float, right: float) -> void:
	_box(Rect2(left, -17, right - left, 16), Color("353b47"), 1.4)
	_pen.draw_line(Vector2(3, -13), Vector2(3, -2), Color("6b7688"), 1.5)
	_box(Rect2(left + 1.2, -8.6, right - left - 2.4, 5), Color("525c6d"), 1)

## Hoe hoger de rang, hoe dikker de ketting
func _draw_gold_chain() -> void:
	var size := 5 if _member.is_don else _member.rank
	var chain := PackedVector2Array([Vector2(-3, -24)])
	_curve(chain, Vector2(3, -21 + size * 2.4), Vector2(8.4, -24))
	_pen.draw_polyline(chain, INK, 2.2 + size * 0.45, true)
	_pen.draw_polyline(chain, GOLD, 0.9 + size * 0.36, true)
	if size >= GangMember.Rank.CAPO:   # hanger, op het laagste punt van de ketting
		_ball(Vector2(2.9, -21.6 + size * 1.2), 0.9 + size * 0.2, GOLD, 1.3)

## Korte mouwen, een Capo heeft de mouwen opgestroopt en de Don draagt gouden manchetten
func _draw_miami_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color, skin: Color) -> void:
	_stroke(PackedVector2Array([shoulder, elbow, hand]), skin, _arm * 0.9)
	if not _wears_white_suit():
		_stroke(PackedVector2Array([shoulder, shoulder.lerp(elbow, 0.72)]), sleeve, _arm)
		return
	var length := 0.2 if _member.rank == GangMember.Rank.CAPO and not _member.is_don else 0.45
	_stroke(PackedVector2Array([shoulder, elbow, elbow.lerp(hand, length)]), sleeve, _arm)
	if _member.is_don:
		_pen.draw_line(elbow.lerp(hand, 0.34), elbow.lerp(hand, 0.52), GOLD, _arm + 0.6)

## Sportschoenen onder een bloemenhemd, cowboylaarzen onder een pak. Geel bij wie snel is.
func _draw_miami_shoe() -> void:
	var fast := _member.speed >= 12
	if not _wears_white_suit():
		var shoe := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -5)])
		_curve(shoe, Vector2(3, -7), Vector2(8, -2))
		shoe.append(Vector2(8, 0))
		_shape(shoe, Color("ffd92e") if fast else MIAMI_WHITE)
		for x: float in [-1.0, 1.7]:
			_pen.draw_line(Vector2(x, -4.7), Vector2(x + 2.4, -1.2), _miami_pink(), 1.2)
		return
	_draw_cowboy_boot(SNAKESKIN if _member.is_don else Color("ffd92e") if fast else BOOT_BROWN, _member.is_don)

func _draw_cowboy_boot(color: Color, snakeskin: bool) -> void:
	var boot := PackedVector2Array([Vector2(-1.8, 0), Vector2(-5, 0), Vector2(-5.4, -13.4)])
	_curve(boot, Vector2(-0.8, -9.6), Vector2(4, -13.4))
	boot.append(Vector2(4.2, -6))
	_curve(boot, Vector2(8, -5), Vector2(11.4, -1.6))
	boot.append(Vector2(10.6, 0))
	boot.append(Vector2(1.4, 0))
	boot.append(Vector2(-0.2, -1.4))
	_shape(boot, color)
	if snakeskin:   # schubben van slangenleer
		for scale_at: Vector2 in [Vector2(-2.6, -8.6), Vector2(1.4, -8.4), Vector2(-0.6, -5.8), Vector2(-3.2, -3.4), Vector2(2.4, -3.4), Vector2(6, -2.2)]:
			_pen.draw_colored_polygon(PackedVector2Array([scale_at + Vector2(-1.5, 0), scale_at + Vector2(0, -1.7), scale_at + Vector2(1.5, 0), scale_at + Vector2(0, 1.7)]), color.lightened(0.6))
	else:
		var stitch := INK if color.get_luminance() > 0.6 else color.lightened(0.4)
		for y: float in [-8.8, -5.6]:   # stiksel
			_pen.draw_line(Vector2(-3.2, y), Vector2(-0.6, y + 1.7), stitch, 1.1)
			_pen.draw_line(Vector2(-0.6, y + 1.7), Vector2(2, y), stitch, 1.1)

## Wie van zichzelf niets op het hoofd draagt, doet dat ook hier niet. De Don draagt altijd een cowboyhoed.
func _wears_miami_hat() -> bool:
	return _member.is_don or _member.look.get("hat", 0) in [1, 2, 3, 4]

func _draw_miami_hat() -> void:
	if not _wears_miami_hat():
		return
	if _member.is_don:
		_draw_cowboy_hat(MIAMI_WHITE, _miami_pink())
	elif not _wears_white_suit() and _member.look.hat in [1, 2]:   # pet
		var white := _miami_sleeve() == _miami_pink()
		_cap(12.8, MIAMI_WHITE if white else _miami_pink())
		_box(Rect2(1, -6, 18, 3.4), _miami_pink() if white else MIAMI_WHITE)
	else:   # zomerhoed
		var crown := PackedVector2Array([Vector2(-10, -8), Vector2(-9, -17.4)])
		_curve(crown, Vector2(-4, -20.6), Vector2(0, -17.6))
		_curve(crown, Vector2(5, -20.6), Vector2(9.4, -17.4))
		crown.append(Vector2(10.4, -8))
		_shape(crown, MIAMI_WHITE)
		_pen.draw_rect(Rect2(-9.6, -13.6, 19.6, 3.6), _miami_pink())
		_oval(Vector2(0, -7), Vector2(16.4, 3.3), MIAMI_WHITE)

func _draw_cowboy_hat(color: Color, band: Color) -> void:
	var crown := PackedVector2Array([Vector2(-10, -7), Vector2(-8.6, -19.6)])
	_curve(crown, Vector2(-5, -23.6), Vector2(0, -20))
	_curve(crown, Vector2(5, -23.6), Vector2(9, -19.6))
	crown.append(Vector2(10.4, -7))
	_shape(crown, color)
	_pen.draw_line(Vector2(0.2, -19.4), Vector2(0.6, -14.6), _shade(color, 0.35), 1.3)
	_pen.draw_rect(Rect2(-9.6, -12, 19.6, 3.6), band)
	var brim := PackedVector2Array([Vector2(-20.2, -12.2)])   # omgekrulde rand
	_curve(brim, Vector2(-16, -5.6), Vector2(0, -5.4))
	_curve(brim, Vector2(14, -5.6), Vector2(20.4, -11.8))
	brim.append(Vector2(21.6, -10.4))
	_curve(brim, Vector2(20.6, -4.6), Vector2(12, -3.2))
	_curve(brim, Vector2(0, -0.8), Vector2(-12, -3.4))
	_curve(brim, Vector2(-20, -5), Vector2(-21.4, -10.8))
	_shape(brim, color)

# ---------- Mexican Cartels ----------

const CARTEL_POLO := Color("d8c08a")
const CARTEL_LEATHER := Color("4a2f22")
const CARTEL_SUEDE := Color("a8743f")
const CARTEL_BLACK := Color("2b2a33")
const CARTEL_WINE := Color("6e1f2a")
const CARTEL_BOOT := Color("6b3f22")
const CAMEL := Color("b08a58")
const FUR := Color("5a3d26")
const SHEARLING := Color("cdb58a")
const CARTEL_SHIRTS := [Color("5a1f24"), Color("f3efe4"), Color("2b4a4a")]

func _is_cartel() -> bool:
	return _outfit == GangType.CARTELS

## Een polo voor een Runner, daarboven een jas die per rang verschilt. De Don draagt een zijden hemd.
func _cartel_coat() -> Color:
	if _member.is_don:
		return CARTEL_WINE
	match _member.rank:
		GangMember.Rank.RUNNER: return CARTEL_POLO
		GangMember.Rank.SOLDIER: return CARTEL_LEATHER
		GangMember.Rank.CAPO: return CARTEL_SUEDE
	return CARTEL_BLACK

func _cartel_pants() -> Color:
	return CARTEL_BLACK if _member.is_don or _member.rank == GangMember.Rank.UNDERBOSS else _pick(JEANS, "pants")

func _draw_cartel_torso(coat: Color) -> void:
	var w := _half
	var jacket := not _member.is_don and _member.rank > GangMember.Rank.RUNNER
	_shape(_torso, coat, LINE * 1.5)
	if jacket:
		_draw_cartel_jacket(coat)
	else:
		_draw_cartel_shirt(coat)
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, Color(_shade(coat, 1), 0.22))
	if _member.is_don or _member.rank >= GangMember.Rank.CAPO:
		_draw_gold_chain()
	if jacket:   # gouden speldjes, evenveel als de strepen bij andere gangs
		for i in range(_member.rank - 1):
			_box(Rect2(-w * 0.88, -15.4 + i * 4, w * 0.34, 2.2), GOLD, 1.2)

## Riem met een gouden gesp, bij de Don een grote
func _draw_buckle(left: float, right: float) -> void:
	_pen.draw_line(Vector2(left, 1.2), Vector2(right, 1.2), Color("3a2415"), 3.8)
	_oval(Vector2(3, 0.8), Vector2(4.2, 3) if _member.is_don else Vector2(3.2, 2.3), GOLD, 1.2)

## Hemd met open kraag
func _draw_cartel_shirt(shirt: Color) -> void:
	var w := _half
	var top := -SHOULDER - 2.8
	var opening := -12.0 if _member.is_don else -16.0
	if _member.defense >= 12:
		_draw_vest_under(-w * 0.6, w * 0.65)
	else:
		_pen.draw_line(Vector2(3.3, opening), Vector2(3.3, 1), _shade(shirt, 0.45), 1.1)
	_shape(PackedVector2Array([Vector2(-3, top), Vector2(8.4, top), Vector2(3.4, opening)]), _pick(SKINS, "skin"), 1.1)
	var collar := shirt.lightened(0.2)
	_shape(PackedVector2Array([Vector2(-3.6, top), Vector2(-7, -19.4), Vector2(1.6, opening)]), collar, 1.2)
	_shape(PackedVector2Array([Vector2(8.4, top), Vector2(11, -19.4), Vector2(4.8, opening)]), collar, 1.2)
	_draw_buckle(-w * 0.82, w * 0.85)

## Leren of suède jas die openhangt over een hemd
func _draw_cartel_jacket(coat: Color) -> void:
	var w := _half
	var top := -SHOULDER - 2.8
	var shirt := _pick(CARTEL_SHIRTS, "hat_color")
	var collar := coat.lightened(0.2)
	match _member.rank:
		GangMember.Rank.SOLDIER:
			shirt = Color("c9b48a")
		GangMember.Rank.UNDERBOSS:
			shirt = GangType.INFO[GangType.CARTELS].color
			collar = SHEARLING
	_on_torso(PackedVector2Array([Vector2(-3.6, -30), Vector2(9.4, -30), Vector2(8, 5), Vector2(-2.4, 5)]), shirt)
	if _member.defense >= 12:
		_draw_vest_under(-2.4, 7.8)
	else:
		if _member.rank == GangMember.Rank.SOLDIER:
			for x: float in [-1, 1.8, 4.6, 7.2]:
				_pen.draw_line(Vector2(x, -21), Vector2(x, 0), Color("8a5a3a"), 1)
		for y: float in [-10, -6]:
			_pen.draw_circle(Vector2(3.2, y), 0.8, INK)
	_shape(PackedVector2Array([Vector2(-1.8, top), Vector2(8, top), Vector2(3.4, -14.4)]), _pick(SKINS, "skin"), 1.1)
	_draw_buckle(-2.4, 8)
	_pen.draw_line(Vector2(-3.4, -14), Vector2(-2.4, 2), INK, 1.7)
	_pen.draw_line(Vector2(9, -14), Vector2(8, 2), INK, 1.7)
	_shape(PackedVector2Array([Vector2(-3.6, top), Vector2(-9, -20.6), Vector2(-7.8, -16), Vector2(-3, -13)]), collar, 1.3)
	_shape(PackedVector2Array([Vector2(8.8, top), Vector2(12.4, -20.6), Vector2(11.6, -16), Vector2(8.6, -13)]), collar, 1.3)
	_box(Rect2(-w * 0.8, -6.6, w * 0.34, 4.8), coat.lightened(0.1), 1.1)   # zak

func _draw_cartel_arm(arm: PackedVector2Array, sleeve: Color, skin: Color) -> void:
	if _member.is_don or _member.rank > GangMember.Rank.RUNNER:
		_stroke(arm, sleeve, _arm)
		return
	_stroke(arm, skin, _arm * 0.9)
	_stroke(PackedVector2Array([arm[0], arm[0].lerp(arm[1], 0.72)]), sleeve, _arm)

## De Don draagt een lange jas los over de schouders
func _draw_cape_back() -> void:
	var w := _half
	_shape(PackedVector2Array([Vector2(-w * 1.05, -23), Vector2(-w * 1.5, 12), Vector2(0, 14.6), Vector2(w * 1.45, 12), Vector2(w * 1.15, -23)]), _shade(CAMEL, 0.4))

func _draw_cape_front() -> void:
	var w := _half
	_shape(PackedVector2Array([Vector2(-w * 0.36, -24.6), Vector2(-w * 0.9, -24), Vector2(-w * 1.28, -18), Vector2(-w * 1.6, 12.4), Vector2(-w * 0.98, 14), Vector2(-w * 0.72, -8)]), CAMEL)
	_shape(PackedVector2Array([Vector2(w * 0.8, -24), Vector2(w * 1.1, -23.4), Vector2(w * 1.36, -18), Vector2(w * 1.6, 12.4), Vector2(w * 1.1, 14), Vector2(w * 0.98, -9)]), CAMEL)
	_shape(PackedVector2Array([Vector2(-w * 0.3, -25), Vector2(-w * 0.72, -23.6), Vector2(-w * 0.86, -9), Vector2(-w * 0.48, -13)]), FUR, 1.5)
	_shape(PackedVector2Array([Vector2(w * 0.74, -24.4), Vector2(w * 1.06, -23), Vector2(w * 1.1, -9), Vector2(w * 0.82, -13)]), FUR, 1.5)

## Strak naar achteren gekamd
func _draw_slick_hair(hair: Color) -> void:
	var points := PackedVector2Array([Vector2(-12, -1)])
	_curve(points, Vector2(-14, -15), Vector2(-2, -16))
	_curve(points, Vector2(8, -17), Vector2(11, -8.6))
	_curve(points, Vector2(4, -8), Vector2(-2, -9.4))
	_curve(points, Vector2(-8, -8), Vector2(-8.6, -1))
	_shape(points, hair)
	var shine := PackedVector2Array([Vector2(-8.6, -10)])
	_curve(shine, Vector2(-2, -15), Vector2(6, -12.6))
	_pen.draw_polyline(shine, hair.lightened(0.25), 1, true)

func _draw_thick_mustache(hair: Color) -> void:
	var points := PackedVector2Array([Vector2(-4.6, 9.4)])
	_curve(points, Vector2(-1, 4), Vector2(3.4, 5.2))
	_curve(points, Vector2(8, 4), Vector2(11, 9))
	_curve(points, Vector2(7, 9), Vector2(3.4, 7.8))
	_curve(points, Vector2(0, 9.4), Vector2(-4.5, 9.5))
	_shape(points, hair, 1.2)

## Pilotenbril met een gouden rand
func _draw_aviators() -> void:
	_pen.draw_line(Vector2(-10, -3.2), Vector2(-4, -3.2), INK, 1.4)
	for x: float in [-5, 3.9]:
		var glass := PackedVector2Array([Vector2(x, -4), Vector2(x + 7.3, -4)])
		_curve(glass, Vector2(x + 7.4, 2.6), Vector2(x + 3.7, 2.8))
		_curve(glass, Vector2(x + 0.2, 2.6), Vector2(x, -3.9))
		_shape(glass, Color("5b3550"), 1.6)
		_pen.draw_line(Vector2(x + 1.8, -2.2), Vector2(x + 3.4, -2.2), Color("f3b8d2"), 1)
	_pen.draw_line(Vector2(-5, -4.2), Vector2(11.2, -4.2), GOLD, 1.2)

# ---------- Politie ----------

const POLICE_NAVY := Color("25355c")
const POLICE_BLUE := Color("2f62b8")
const POLICE_SHIRT := Color("9cc4ee")
const POLICE_COAT := Color("33508f")
const POLICE_CHECK := Color("2459b0")
const POLICE_VEST := Color("1f2b4a")
const POLICE_GLOVE := Color("2c2b35")
const POLICE_BOOT := Color("1d1b22")
const HI_VIS := Color("e4ec3c")
const VISOR := Color("bfe6ee")
# De letters voor op vest en schild, als lijnen in een vak van 1 bij 1. De pen kan geen tekst tekenen.
const LETTERS := {
	"P": [[0, 1, 0, 0, 0.9, 0, 0.9, 0.55, 0, 0.55]],
	"O": [[0, 0, 0.9, 0, 0.9, 1, 0, 1, 0, 0]],
	"L": [[0, 0, 0, 1, 0.8, 1]],
	"I": [[0.45, 0, 0.45, 1]],
	"C": [[0.9, 0, 0, 0, 0, 1, 0.9, 1]],
	"E": [[0.9, 0, 0, 0, 0, 1, 0.9, 1], [0, 0.5, 0.7, 0.5]],
	"S": [[0.9, 0, 0, 0, 0, 0.5, 0.9, 0.5, 0.9, 1, 0, 1]],
	"W": [[0, 0, 0.2, 1, 0.45, 0.4, 0.7, 1, 0.9, 0]],
	"A": [[0, 1, 0, 0, 0.9, 0, 0.9, 1], [0, 0.6, 0.9, 0.6]],
	"T": [[0, 0, 0.9, 0], [0.45, 0, 0.45, 1]],
}

func _is_police() -> bool:
	return _outfit == Police.TYPE

## Riot politie en SWAT dragen bepantsering, een helm en handschoenen
func _wears_armor() -> bool:
	return _is_police() and _member.rank >= Police.Rank.RIOT

func _police_sleeve() -> Color:
	match _member.rank:
		Police.Rank.OFFICER: return POLICE_SHIRT
		Police.Rank.INSPECTOR: return POLICE_COAT
		Police.Rank.RIOT: return POLICE_NAVY
	return Color("3a4a72")

func _police_pants() -> Color:
	return Color("5b6470") if _member.rank == Police.Rank.INSPECTOR else POLICE_NAVY

func _draw_uniform(coat: Color) -> void:
	_shape(_torso, coat, LINE * 1.5)
	match _member.rank:
		Police.Rank.OFFICER: _draw_hi_vis_vest()
		Police.Rank.INSPECTOR: _draw_inspector_coat()
		Police.Rank.RIOT: _draw_riot_armor()
		_: _draw_swat_vest()
	for part in _torso_shade:
		_pen.draw_colored_polygon(part, Color(_shade(coat, 1), 0.2))

## Geel fluovest met een blauw-wit geblokte band, open over een blauw hemd
func _draw_hi_vis_vest() -> void:
	var w := _half
	_shape(PackedVector2Array([Vector2(-1.6, -24.6), Vector2(7, -24.6), Vector2(3, -19.6)]), CLUB_WHITE, 1.1)
	var left := PackedVector2Array([Vector2(-w * 1.4, -30), Vector2(-5.6, -30), Vector2(2.4, -16), Vector2(2.4, 5), Vector2(-w * 1.4, 5)])
	var right := PackedVector2Array([Vector2(w * 1.4, -30), Vector2(9, -30), Vector2(3.6, -16), Vector2(3.6, 5), Vector2(w * 1.4, 5)])
	for side: PackedVector2Array in [left, right]:
		_on_torso(side, HI_VIS)
		_pen.draw_line(Vector2(side[1].x, -30).lerp(side[2], 0.4), side[2], INK, 1.2)
	_on_torso(PackedVector2Array([Vector2(-w * 1.4, -5.8), Vector2(w * 1.4, -5.8), Vector2(w * 1.4, -3.4), Vector2(-w * 1.4, -3.4)]), Color("d8dbe2"))
	_draw_checks(-w * 1.4, -13.4, w * 2.8, 2.8, _torso)
	_pen.draw_line(Vector2(3, -16), Vector2(3, 1), INK, 1.2)
	_draw_badge(Vector2(w * 0.66, -17.2), 0.85)
	_stroke(PackedVector2Array([Vector2(-w * 0.62, -20), Vector2(-w * 0.62, -25)]), INK, 1.4)   # portofoon
	_box(Rect2(-w * 0.62 - 1.8, -21.4, 4, 6), POLICE_BOOT, 1.2)
	_draw_police_belt()

## Twee rijen blokjes, uitgeknipt op de vorm van area
func _draw_checks(x: float, y: float, width: float, size: float, area: PackedVector2Array) -> void:
	for row in range(2):
		var columns := ceili(width / size)
		for column in range(columns):
			var corner := Vector2(x + column * size, y + row * size)
			var check := PackedVector2Array([corner, corner + Vector2(size, 0), corner + Vector2(size, size), corner + Vector2(0, size)])
			for part in Geometry2D.intersect_polygons(area, check):
				_pen.draw_colored_polygon(part, CLUB_WHITE if (row + column) % 2 == 0 else POLICE_CHECK)
	for edge: float in [y, y + size * 2]:
		for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x, edge), Vector2(x + width, edge)]), area):
			_pen.draw_line(line[0], line[1], INK, 0.8)

func _draw_badge(center: Vector2, size: float) -> void:
	_shape(PackedVector2Array([center + Vector2(-2.6, -3) * size, center + Vector2(2.6, -3) * size, center + Vector2(2.6, 0.8) * size,
		center + Vector2(0, 3.6) * size, center + Vector2(-2.6, 0.8) * size]), GOLD, 1.1)

func _draw_police_belt() -> void:
	var w := _half
	_pen.draw_line(Vector2(-w * 0.9, 0.8), Vector2(w * 0.92, 0.8), Color("15141b"), 4.6)
	for x: float in [-w * 0.7, w * 0.5]:
		_box(Rect2(x, -1, 3.4, 4), Color("33323c"), 0.9)
	_box(Rect2(0.8, -0.8, 4.4, 3.4), GOLD, 0.9)

## Lange blauwe jas over hemd en das, met een penning aan een koord
func _draw_inspector_coat() -> void:
	var w := _half
	var sh := -SHOULDER
	_shape(PackedVector2Array([Vector2(-5, sh - 2.5), Vector2(8, sh - 2.5), Vector2(3, -6)]), WHITE_SHIRT, 1.4)
	_shape(PackedVector2Array([Vector2(1, sh - 2), Vector2(5, sh - 2), Vector2(6, -13), Vector2(3.2, -9), Vector2(0.6, -13)]), Color("c9443f"), 1)
	var lapel := POLICE_COAT.lightened(0.12)
	_shape(PackedVector2Array([Vector2(-5, sh - 2.5), Vector2(-8, -17), Vector2(-4.8, -15.4), Vector2(3, -5.4)]), lapel, 1.2)
	_shape(PackedVector2Array([Vector2(8, sh - 2.5), Vector2(10.6, -17), Vector2(7.6, -15.4), Vector2(3, -5.4)]), lapel, 1.2)
	_pen.draw_line(Vector2(-w * 0.9, -0.4), Vector2(w * 0.92, -0.4), INK, 5.4)
	_pen.draw_line(Vector2(-w * 0.86, -0.4), Vector2(w * 0.88, -0.4), _shade(POLICE_COAT, 0.3), 3.2)
	_box(Rect2(0.8, -2.4, 4.4, 4), GOLD, 1)
	for from: Vector2 in [Vector2(-3, sh - 2), Vector2(6.6, sh - 2)]:
		_pen.draw_line(from, Vector2(-3.6, -11), Police.COLOR.lightened(0.2), 1.4)
	_draw_badge(Vector2(-3.6, -8.4), 1.0)

## Panden van de jas, voor de benen
func _draw_inspector_tails() -> void:
	var w := _half
	var tails := PackedVector2Array([Vector2(-w * 0.9, 0), Vector2(-w * 1.26, 12.4)])
	_curve(tails, Vector2(-w * 0.4, 15), Vector2(w * 0.1, 12))
	tails.append(Vector2(1.2, 4))
	tails.append(Vector2(w * 0.42, 12.2))
	_curve(tails, Vector2(w * 0.8, 14.4), Vector2(w * 1.2, 12))
	tails.append(Vector2(w * 0.9, 0))
	_shape(tails, _shade(POLICE_COAT, 0.1))

func _draw_riot_armor() -> void:
	var w := _half
	var chest := PackedVector2Array([Vector2(-w * 0.94, -20.6)])
	_curve(chest, Vector2(0, -24), Vector2(w * 0.98, -20.6))
	chest.append(Vector2(w * 0.9, -9.6))
	_curve(chest, Vector2(0, -7), Vector2(-w * 0.84, -9.6))
	_shape(chest, POLICE_BLUE.lightened(0.14), 1.8)
	var belly := PackedVector2Array([Vector2(-w * 0.84, -8)])
	_curve(belly, Vector2(0, -5.6), Vector2(w * 0.88, -8))
	belly.append(Vector2(w * 0.86, -3.4))
	_curve(belly, Vector2(0, -1.4), Vector2(-w * 0.8, -3.4))
	_shape(belly, POLICE_BLUE, 1.5)
	_draw_police_belt()

func _draw_swat_vest() -> void:
	var w := _half
	for x: float in [-w * 0.6, w * 0.74]:
		_pen.draw_line(Vector2(x, -23.4), Vector2(x, -18), INK, 5.6)
		_pen.draw_line(Vector2(x, -23.4), Vector2(x, -18), POLICE_VEST, 3.4)
	_box(Rect2(-w * 0.86, -20, w * 1.78, 20), POLICE_VEST, 1.8)
	for i in range(3):   # zakken voor op het vest
		var pouch := Rect2(w * (-0.72 + i * 0.52), -9.4, w * 0.44, 7.4)
		_box(pouch, POLICE_VEST.lightened(0.14), 1.1)
		_pen.draw_line(Vector2(pouch.position.x, -6.8), Vector2(pouch.end.x, -6.8), INK, 0.9)
	_draw_police_belt()

## De tekst op het vest. Die staat op het deel dat niet achter de voorste arm zit.
func _draw_police_label() -> void:
	if not _wears_armor():
		return
	var swat := _member.rank == Police.Rank.SWAT
	var label := Rect2(-_half * 0.8, -18.4, _half * 1.16, 6.2)
	_box(label, HI_VIS if swat else CLUB_WHITE, 1.1)
	_draw_letters("SWAT" if swat else "POLICE", label.grow(-1.3), INK if swat else Color("1b2f5c"), 1.0)

## Tekst die het vak vult. Kijkt het figuurtje naar links, dan is alles gespiegeld,
## dus worden de letters nog eens gespiegeld en blijven ze leesbaar.
func _draw_letters(text: String, area: Rect2, color: Color, width: float) -> void:
	var narrow := 0.5   # een I is smaller dan de rest
	var step := area.size.x / (text.length() - text.count("I") * narrow)
	var start := 0.0
	for letter in text:
		if letter == "I":
			start -= narrow / 2
		for stroke: Array in LETTERS[letter]:
			var points := PackedVector2Array()
			for p in range(0, stroke.size(), 2):
				var x: float = (start + 0.12 + stroke[p] * 0.84) * step
				points.append(Vector2(area.position.x + x if _facing > 0 else area.end.x - x, area.position.y + stroke[p + 1] * area.size.y))
			for p in range(1, points.size()):
				_pen.draw_line(points[p - 1], points[p], color, width)
		start += 1 - narrow / 2 if letter == "I" else 1.0

func _draw_police_arm(shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color, skin: Color) -> void:
	if _member.rank == Police.Rank.OFFICER:   # korte mouw
		_stroke(PackedVector2Array([shoulder, elbow, hand]), skin, _arm * 0.9)
		_stroke(PackedVector2Array([shoulder, shoulder.lerp(elbow, 0.72)]), sleeve, _arm)
		return
	_stroke(PackedVector2Array([shoulder, elbow, hand]), sleeve, _arm)
	if _member.rank == Police.Rank.RIOT and shoulder.x > 0:   # schouderstuk op de voorste arm
		var pad := PackedVector2Array([shoulder + Vector2(-6, 2.6)])
		_curve(pad, shoulder + Vector2(-6.6, -6.4), shoulder + Vector2(1, -6.6))
		_curve(pad, shoulder + Vector2(7.6, -6), shoulder + Vector2(6.6, 2.6))
		_curve(pad, shoulder + Vector2(0, 5.6), shoulder + Vector2(-5.9, 2.7))
		_shape(pad, POLICE_BLUE, 2.2)

func _draw_police_shoe() -> void:
	if _member.rank == Police.Rank.INSPECTOR:   # nette schoen
		var shoe := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -5)])
		_curve(shoe, Vector2(3, -7), Vector2(8, -2))
		shoe.append(Vector2(8, 0))
		_shape(shoe, Color("5a3320"))
		return
	var boot := PackedVector2Array([Vector2(-5, 0), Vector2(-5, -8.5), Vector2(3.6, -8.5), Vector2(4, -5.6)])
	_curve(boot, Vector2(9, -5), Vector2(9, -1.6))
	boot.append(Vector2(9, 0))
	_shape(boot, POLICE_BOOT)
	_pen.draw_line(Vector2(-5, -0.4), Vector2(9, -0.4), Color("5b5964"), 1.5)
	_pen.draw_line(Vector2(-4.6, -5.4), Vector2(3.7, -5.4), Color("8e8c98"), 1.2)

func _draw_police_hat() -> void:
	match _member.rank:
		Police.Rank.OFFICER: _draw_peaked_cap()
		Police.Rank.RIOT: _draw_riot_helmet()
		Police.Rank.SWAT: _draw_swat_helmet()

func _draw_peaked_cap() -> void:
	var crown := PackedVector2Array([Vector2(-12.4, -8)])
	_curve(crown, Vector2(-18.6, -15), Vector2(-9, -18.4))
	_curve(crown, Vector2(4, -22.4), Vector2(15.6, -17))
	_curve(crown, Vector2(19, -12), Vector2(12.4, -8))
	_shape(crown, POLICE_NAVY)
	var band := Rect2(-12.4, -10.6, 24.8, 5.5)
	_box(band, CLUB_WHITE, 1.4)
	_draw_checks(band.position.x, band.position.y, band.size.x, 2.75, PackedVector2Array([
		band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)]))
	var peak := PackedVector2Array([Vector2(1, -6.4)])
	_curve(peak, Vector2(13, -8.6), Vector2(19.6, -2.2))
	_curve(peak, Vector2(11, -4.6), Vector2(2, -3))
	_shape(peak, Color("17161d"), 1.8)
	_draw_badge(Vector2(5.4, -13.8), 1.05)

## Blauwe helm met een doorzichtig vizier voor het gezicht
func _draw_riot_helmet() -> void:
	var dome := PackedVector2Array([Vector2(-14.6, 8), Vector2(-15, -5)])
	_curve(dome, Vector2(-14, -19), Vector2(0, -19))
	_curve(dome, Vector2(14.6, -18), Vector2(14.6, -6))
	_curve(dome, Vector2(0, -10), Vector2(-8.6, -6))
	dome.append(Vector2(-9.4, 9))
	_shape(dome, Color("3474d4"))
	var stripe := PackedVector2Array([Vector2(-14.4, -8.4)])
	_curve(stripe, Vector2(0, -14.6), Vector2(14, -9.6))
	_pen.draw_polyline(stripe, HI_VIS, 3)
	var visor := PackedVector2Array([Vector2(-9, -7)])
	_curve(visor, Vector2(3, -11), Vector2(15.6, -6.6))
	visor.append(Vector2(15.4, 9))
	_curve(visor, Vector2(4, 14.4), Vector2(-8.6, 9.6))
	_pen.draw_colored_polygon(visor, Color(VISOR, 0.36))
	_pen.draw_polyline(visor + visor.slice(0, 2), INK, 1.4, true)
	_pen.draw_line(Vector2(10.6, -5.4), Vector2(6.6, 9), Color(Color.WHITE, 0.7), 1.7)
	_ball(Vector2(-9.6, -5), 2.2, Color("d8dbe2"), 1.2)

## Bivakmuts tot onder de ogen, met een helm en een bril erop
func _draw_swat_helmet() -> void:
	var cloth := Color("1b2338")
	var mask := PackedVector2Array([Vector2(-11, 1.4), Vector2(-6, 2.6)])
	_curve(mask, Vector2(3, 4), Vector2(11, 1.8))
	mask.append(Vector2(10, 7))
	_curve(mask, Vector2(8, 13), Vector2(0, 13))
	_curve(mask, Vector2(-9, 12), Vector2(-10.9, 1.5))
	_shape(mask, cloth, 1.4)
	_oval(Vector2(4.5, 3.8), Vector2(3.4, 2.4), cloth, 1.6)
	var dome := PackedVector2Array([Vector2(-13.6, 3), Vector2(-14, -5)])
	_curve(dome, Vector2(-13.4, -18.6), Vector2(0, -18.6))
	_curve(dome, Vector2(13.6, -18), Vector2(13.6, -6.4))
	_curve(dome, Vector2(3, -10), Vector2(-6, -7))
	dome.append(Vector2(-7, 3.4))
	_shape(dome, Color("2a3a63"))
	_pen.draw_line(Vector2(-13.6, -8.4), Vector2(-2, -11.4), INK, 3.4)
	_box(Rect2(-4, -14.6, 16.6, 6.4), Color("33323c"), 1.6)
	_box(Rect2(-2.4, -13.2, 13.4, 3.6), HI_VIS, 0)
	_oval(Vector2(-9.2, 1.6), Vector2(3.2, 3.8), Color("33323c"), 1.6)   # oortje

## De wapenstok zwaait mee zoals andere wapens, het notitieboekje en de stormram blijven recht
func _police_gear_angle() -> float:
	return _swing_angle() if _member.rank == Police.Rank.OFFICER else 0.0

func _draw_police_gear() -> void:
	match _member.rank:
		Police.Rank.OFFICER:
			var baton := PackedVector2Array([Vector2(-5, 0), Vector2(22, 0)])
			_stroke(baton, INK, 3.4 + LINE)
			_stroke(baton, Color("33323c"), 3.4)
			_pen.draw_line(Vector2(8, -0.8), Vector2(21, -0.8), Color("5b5964"), 0.9)
		Police.Rank.INSPECTOR:   # notitieboekje
			_box(Rect2(0, -17, 10, 14), CLUB_WHITE, 2)
			_box(Rect2(0, -17, 10, 3), Color("3b3a45"), 1)
			for y: float in [-11.0, -8.6, -6.2]:
				_pen.draw_line(Vector2(2, y), Vector2(8, y), Color("8e8c98"), 0.9)
		Police.Rank.SWAT:   # stormram
			_box(Rect2(-7, -5, 26, 10), Color("33323c"), 2.6)
			_box(Rect2(19, -7, 5, 14), STEEL, 2.4)
			_pen.draw_line(Vector2(13, -5), Vector2(13, 5), GOLD, 2.4)

## Doorzichtig schild, voor de voorste hand
func _draw_riot_shield() -> void:
	var corners := PackedVector2Array([Vector2(-11.5, -20)])
	_curve(corners, Vector2(-11.5, -25), Vector2(-6.5, -25))
	corners.append(Vector2(6.5, -25))
	_curve(corners, Vector2(11.5, -25), Vector2(11.5, -20))
	corners.append(Vector2(11.5, 12))
	_curve(corners, Vector2(11.5, 17), Vector2(6.5, 17))
	corners.append(Vector2(-6.5, 17))
	_curve(corners, Vector2(-11.5, 17), Vector2(-11.5, 12))
	_pen.draw_colored_polygon(corners, Color(Color("cfeaf5"), 0.5))
	_pen.draw_polyline(corners + corners.slice(0, 2), INK, 2.6, true)
	for shine: PackedVector2Array in [PackedVector2Array([Vector2(-6, -18), Vector2(-2, -21.6)]), PackedVector2Array([Vector2(-7, -11), Vector2(4, -21)])]:
		_pen.draw_line(shine[0], shine[1], Color(Color.WHITE, 0.85), 1.8)
	_pen.draw_rect(Rect2(-10.2, 8, 20.4, 3.4), HI_VIS)
	var label := Rect2(-10.6, -6.4, 21.2, 8.6)
	_box(label, POLICE_CHECK, 1.4)
	_draw_letters("POLICE", label.grow_individual(-1.4, -2, -1.4, -2), Color.WHITE, 1.3)
