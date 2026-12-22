class_name Unit
extends Node2D

## Een personage in een gevecht. De positie is het midden van het figuurtje.

const ATTACK_RANGE := 62.0
const PERSONAL_SPACE := 50.0   # binnen deze afstand duwen eenheden elkaar opzij
const HEIGHT_FACTOR := 0.62     # figuurtjes zijn hoger dan breed, dus boven elkaar is meer ruimte nodig
const PUSH_SPEED := 200.0
const KNOCK_BRAKE := 600.0      # zo snel stopt iemand weer na een duw
const CIRCLE_SPEED := 2.5        # draaien om de vijand, per punt agility
const BAR_WIDTH := 44.0
const DON_SCALE := 1.4

# Gedrag
const THINK_TIME := 0.25          # zo vaak kijkt iemand opnieuw om zich heen
const ALONE_RANGE := 75.0          # zonder vriend binnen deze afstand staat iemand er alleen voor
const AURA_DAMAGE := 0.01         # extra schade per punt aura van de sterkste vriend in de buurt
const GUARD_TAKEN := 0.65         # deel van de schade dat aankomt bij wie de linie vasthoudt
const LOYALTY_DAMAGE := 0.03      # verschil in schade per punt loyaliteit in de minderheid
const FALL_BACK_HEALTH := 0.3     # onder dit deel van zijn gezondheid deinst iemand één keer terug
const FALL_BACK_TIME := 2.0
const NEVER_BACKS_OFF := 14       # vanaf deze loyaliteit blijft iemand altijd staan
const PROP_RANGE := 170.0         # zo ver loopt iemand om voor een voorwerp
const PROP_RANGE_HOLDING := 80.0  # of als hij de linie vasthoudt
const PICK_UP_RANGE := 22.0
const THROW_RANGE := 260.0
const GIANT_SCALE := 1.25
const STUMBLE_CHANCE := 0.4       # in het gedrang over de drempel struikelen
const STUMBLE_SPEED := 260.0
const STUMBLE_TIME := 0.7         # zo lang kan iemand daarna niet slaan
const RUSH_TAKEN := 0.35          # deel van de schade dat aankomt bij de eersten binnen, anders vallen die een voor een
const WAIT_RANGE := 150.0         # wie op de rest wacht, gaat alleen af op vijanden die zo dichtbij zijn
const DOORWAY := 110.0
# Samen verdedigen in de minderheid
const HELP_RANGE := 120.0         # zo dicht bij zijn staplek valt iemand vijanden aan
const AT_POST := 16.0             # zo dichtbij staat iemand op zijn plek
const ROUTE_TIME := 0.3           # zo vaak zoekt iemand opnieuw een weg om de meubels heen
const ENTER_SPEED := 200.0        # iedereen komt even snel binnen, anders lopen ze door elkaar

var member: GangMember
var gang: Gang
var battle: Battle
var attack_cooldown := 0.0
var target: Unit = null
var pursuers := 0                 # hoeveel vijanden op deze eenheid afgaan
var post := Vector2.INF           # staplek als de bende in de minderheid is, INF = geen
var inside := true                # nog buiten voor de deur doet iemand niet mee

var _think_wait := 0.0
var _near: Array[Unit] = []       # wie er zo dichtbij staan dat ze kunnen duwen
var _aura := 0                    # sterkste aura van een vriend in de buurt
var _alone := false
var _knock := Vector2.ZERO        # snelheid waarmee een klap de eenheid wegduwt
var _circle := 1.0 if randf() < 0.5 else -1.0   # kant op waar het om de vijand heen draait
var _fall_back_left := 0.0
var _has_fallen_back := false
var _has_shouted := false
var _held: Prop = null            # voorwerp in de hand
var _wanted: Prop = null          # voorwerp waar deze eenheid naartoe loopt
var _streak := 0                  # kills in dit gevecht
var _surprise := 0.0              # zo lang duurt het na het alarm nog voor deze eenheid meedoet
var _route_goal := Vector2.INF    # waar de huidige route naartoe gaat
var _route_point := Vector2.ZERO  # het eerste punt op die route
var _route_wait := 0.0

var is_alive: bool:
	get: return member.health > 0

@onready var figure: Figure = $Figure
@onready var name_label: Label = $Name
@onready var hp_bar: ColorRect = $HpBar

func setup(m: GangMember, g: Gang, in_battle: Battle) -> void:
	member = m
	gang = g
	battle = in_battle
	figure.show_member(member, gang.color)
	figure.animated = true
	figure.frame_time = battle.figure_frame_time()
	figure.guard = true
	figure.look_towards(get_viewport_rect().size.x / 2 - position.x)
	var size := (DON_SCALE if member.is_don else 1.0) * (GIANT_SCALE if member.has_perk(Perk.GIANT) else 1.0)
	# Groter, met de voeten op dezelfde hoogte
	figure.scale = Vector2.ONE * size
	figure.position.y = -Figure.FEET * (size - 1.0)
	_think_wait = randf() * THINK_TIME   # niet iedereen denkt in dezelfde frame na
	attack_cooldown = randf() * 0.5      # anders slaat steeds dezelfde kant als eerste
	_update_name()
	_update_hp()

## Eén stapje van het gevecht. Battle roept dit aan, op hogere snelheid vaker per beeld.
func step(delta: float) -> void:
	if not is_alive:
		return
	if not inside:
		_enter(delta)
		return
	if _surprise > 0:
		if battle.alarm:
			_surprise -= delta
			figure.guard = _surprise <= 0
		return
	attack_cooldown = maxf(0, attack_cooldown - delta)
	_route_wait -= delta
	_fall_back_left = maxf(0, _fall_back_left - delta)
	_think_wait -= delta
	var lost_target := target != null and (not is_instance_valid(target) or not target.is_alive)
	if _think_wait <= 0 or lost_target:
		_think()
		_think_wait = THINK_TIME

	var move := Vector2.ZERO
	if target:
		figure.look_towards(target.position.x - position.x)
		move = _choose_move()
	figure.walking = move.length() > _walk_speed() * 0.5
	if _fall_back_left > 0:
		figure.look_towards(move.x)
	position = battle.step(position, position + (move + _push() + _knock) * delta)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_BRAKE * delta)

## De plek op de vloer waar deze eenheid staat
func feet() -> Vector2:
	return position + Vector2(0, Figure.FEET * scale.y)

# ---------- Begin in een gebouw ----------

## Een verdediger die nog niets doorheeft, en na het alarm zo lang nodig heeft om te reageren
func relax(surprise: float) -> void:
	_surprise = surprise
	figure.guard = false
	figure.look_towards([-100.0, 100.0].pick_random())

## Een aanvaller die nog door de ingang naar binnen moet
func wait_outside() -> void:
	inside = false
	figure.walking = true

func _enter(delta: float) -> void:
	position.y -= ENTER_SPEED * delta
	if feet().y < battle.room.door.y:
		inside = true
		if battle.comes_as_crowd() and randf() < STUMBLE_CHANCE:
			figure.take_hit()
			_knock = Vector2.UP.rotated(randf_range(-1, 1)) * STUMBLE_SPEED
			attack_cooldown = STUMBLE_TIME
		battle.has_entered(self)

# ---------- Nadenken ----------

func _distance_to(other: Unit) -> float:
	var away := position - other.position
	return Vector2(away.x, away.y * HEIGHT_FACTOR).length()

## Kiest een vijand en onthoudt wie er in de buurt zijn
func _think() -> void:
	_near.clear()
	_aura = 0
	_alone = true
	var best: Unit = null
	var best_score := INF
	var place := position
	var size := scale.x
	for u in battle.units:
		if u == self or not is_instance_valid(u) or not u.is_alive or not u.inside:
			continue
		var away := place - u.position
		var dist := Vector2(away.x, away.y * HEIGHT_FACTOR).length() / size
		if dist < PERSONAL_SPACE * 2:
			_near.append(u)
		if u.gang == gang:
			if dist < u.member.aura_reach():
				_aura = maxi(_aura, u.member.aura)
			if dist < ALONE_RANGE:
				_alone = false
		else:
			var score := _target_score(u, dist)
			if score < best_score:
				best_score = score
				best = u
	_set_target(best)
	_look_for_prop()

## Hoe lager, hoe liever iemand deze vijand aanvalt. Het begint met de afstand.
func _target_score(enemy: Unit, dist: float) -> float:
	var score := dist + enemy.member.health_ratio() * 40.0
	if enemy == target:
		score -= 40   # niet steeds wisselen
	else:
		# Niet met zijn allen op dezelfde af, en een Lone wolf zoekt er het liefst een voor zich alleen
		score += enemy.pursuers * 60.0 if member.has_perk(Perk.LONE_WOLF) else maxi(0, enemy.pursuers - 1) * 25.0
	if member.has_perk(Perk.OPPORTUNIST):
		score += enemy.member.health_ratio() * 150.0 - (60.0 if _is_distracted(enemy) else 0.0)
	var victim := enemy.target
	if victim != null and is_instance_valid(victim) and victim != self and victim.is_alive:
		# Een vriend te hulp schieten
		if victim.member.is_don or victim.member.health_ratio() < 0.4:
			score -= member.loyalty * (16.0 if member.has_perk(Perk.LOYAL_DOG) else 6.0)
	return score

func _set_target(enemy: Unit) -> void:
	if enemy == target:
		return
	if target != null and is_instance_valid(target):
		target.pursuers -= 1
	target = enemy
	if target:
		target.pursuers += 1

func _is_distracted(enemy: Unit) -> bool:
	return enemy.target != self

## Wie de linie vasthoudt, gaat niet achter vijanden aan maar wacht ze op bij zijn bende
func _holds_line() -> bool:
	return battle.is_holding(gang) and post != Vector2.INF and (not member.has_perk(Perk.RECKLESS) or battle.is_leader(self))

# ---------- Voorwerpen ----------

## Zoekt een voorwerp dat dichterbij ligt dan de vijand
func _look_for_prop() -> void:
	_set_wanted(null)
	if _held != null or target == null or _fall_back_left > 0:
		return
	var best: Prop = null
	var best_dist := minf(PROP_RANGE_HOLDING if _holds_line() else PROP_RANGE, _distance_to(target) / scale.x)
	for prop in battle.props:
		var dist := feet().distance_to(prop.position) / scale.x
		if dist >= best_dist or not _is_useful(prop.type):
			continue
		if not is_instance_valid(prop.claimed_by) or not prop.claimed_by.is_alive:
			best_dist = dist
			best = prop
	_set_wanted(best)

## Gooien kan iedereen, slaan alleen als het beter is dan het eigen wapen
func _is_useful(type: String) -> bool:
	return Prop.is_throwable(type) or Prop.INFO[type].strength > Weapon.strength(member.weapon)

func _set_wanted(prop: Prop) -> void:
	if _wanted != null and is_instance_valid(_wanted) and _wanted.claimed_by == self:
		_wanted.claimed_by = null
	_wanted = prop
	if prop:
		prop.claimed_by = self

func _hold(prop: Prop) -> void:
	_held = prop
	figure.held = prop.type if prop else ""

func _pick_up() -> void:
	var prop := _wanted
	_set_wanted(null)
	battle.take_prop(prop)
	_hold(prop)

func _throw() -> void:
	figure.punch()
	battle.throw_prop(_held, self, target)
	_hold(null)
	attack_cooldown = _attack_pause()

## Een geworpen voorwerp komt aan
func hit_with_throw(enemy: Unit, power: int, from: Vector2) -> void:
	if randf() < enemy.member.dodge_chance():
		enemy.dodge(from)
	else:
		_strike(enemy, power, from)

func _exit_tree() -> void:
	# Een voorwerp in de hand hoort niet bij de scène en moet apart worden opgeruimd
	if _held != null and is_instance_valid(_held):
		_held.queue_free()

# ---------- Bewegen ----------

func _choose_move() -> Vector2:
	var to_target := target.position - position
	var in_range := _distance_to(target) <= ATTACK_RANGE * scale.x
	if _wanted != null and not in_range and _fall_back_left <= 0:
		if feet().distance_to(_wanted.position) > PICK_UP_RANGE * scale.x:
			return _walk_to(_wanted.position)
		_pick_up()
	if _held != null and Prop.is_throwable(_held.type) and attack_cooldown <= 0 and _fall_back_left <= 0 and _distance_to(target) < THROW_RANGE * scale.x:
		_throw()
	if _fall_back_left > 0:
		# Weg van de vijand en richting de eigen kant
		return (battle.home_direction(gang) - to_target.normalized() * 0.6).normalized() * _walk_speed()
	if in_range:
		if attack_cooldown <= 0:
			_attack(target)
			attack_cooldown = _attack_pause()
		if _holds_line():
			# Onderweg naar de groep al vechtend doorlopen
			return _walk_to(post) if _is_far_from_post() else Vector2.ZERO
		# Tussen twee klappen om de vijand heen draaien
		return to_target.normalized().orthogonal() * _circle * member.agility * CIRCLE_SPEED
	if _holds_line():
		# Een vijand die bij de groep komt, pakken ze samen aan. Anders blijven ze bij elkaar.
		if _is_far_from_post() or target.feet().distance_to(post) > HELP_RANGE * scale.x:
			return _walk_to(post) if not _is_at_post() else Vector2.ZERO
	if battle.waits_for_others(gang) and _distance_to(target) > WAIT_RANGE * scale.x:
		# Een stukje doorlopen, zodat de deur vrij blijft
		var door := battle.room.door
		var too_close := door.y - feet().y < DOORWAY * scale.x
		return (feet() - door + Vector2(0, -60)).normalized() * _walk_speed() if too_close else Vector2.ZERO
	return _walk_to(target.feet())

func _is_at_post() -> bool:
	return feet().distance_to(post) < AT_POST * scale.x

func _is_far_from_post() -> bool:
	return feet().distance_to(post) > HELP_RANGE * scale.x

## Loopt naar een plek op de vloer, zo nodig om de meubels heen
func _walk_to(goal: Vector2) -> Vector2:
	var from := feet()
	if battle.room == null:
		return (goal - from).normalized() * _walk_speed()
	if _route_wait <= 0 or goal.distance_to(_route_goal) > 60 * scale.x or from.distance_to(_route_point) < 8 * scale.x:
		var point := battle.room.next_point(from, goal)
		if point != Vector2.INF:   # anders volgend beeld nog eens proberen
			_route_point = point
			_route_goal = goal
			_route_wait = ROUTE_TIME
	return (_route_point - from).normalized() * _walk_speed()

## Afstand houden van iedereen die te dichtbij staat
func _push() -> Vector2:
	var push := Vector2.ZERO
	var space := PERSONAL_SPACE * scale.x
	var place := position
	var settled := _holds_line() and _is_at_post()   # wie op zijn plek staat, wordt niet door vrienden weggeduwd
	for u in _near:
		if not is_instance_valid(u) or not u.is_alive or (settled and u.gang == gang):
			continue
		# Hetzelfde als _distance_to(), maar dit wordt het vaakst van alles uitgerekend
		var away := place - u.position
		var dist := Vector2(away.x, away.y * HEIGHT_FACTOR).length()
		if dist < space:
			var dir := away.normalized() if dist > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)
			push += dir * (1.0 - dist / space)
	return push.limit_length(1.0) * PUSH_SPEED

# ---------- Vechten ----------

# Een gemiddeld personage (alles 10) doet ongeveer 15 schade per seconde

func _walk_speed() -> float:
	return 100.0 + member.speed * 6.0

func _attack_pause() -> float:
	return clampf(1.4 - member.hit_speed * 0.04, 0.4, 1.4)

## Kracht van een klap, met het voorwerp in de hand of anders het eigen wapen
func _power() -> int:
	return member.strength + Prop.INFO[_held.type].strength if _is_swinging() else member.hit_strength

func _is_swinging() -> bool:
	return _held != null and not Prop.is_throwable(_held.type)

func _roll_damage(enemy: Unit, power: int) -> int:
	var hit := power * randf_range(1.7, 2.7) * _damage_dealt(enemy)
	return maxi(1, roundi(hit / (1.0 + enemy.member.defense * 0.05) * enemy._damage_taken()))

## Hoeveel harder of zachter deze eenheid nu slaat
func _damage_dealt(enemy: Unit) -> float:
	var factor := 1.0
	if member.has_perk(Perk.LONE_WOLF):
		if _alone:
			factor *= Perk.LONE_WOLF_DAMAGE
	else:
		factor += _aura * AURA_DAMAGE
	if member.has_perk(Perk.RECKLESS):
		factor *= Perk.RECKLESS_DAMAGE
	else:
		factor *= 1.0 - enemy.member.intimidation()
	if member.has_perk(Perk.LOYAL_DOG) and _is_distracted(enemy) and enemy.target != null:
		factor *= Perk.LOYAL_DAMAGE
	if member.has_perk(Perk.OPPORTUNIST) and (_is_distracted(enemy) or enemy.member.health_ratio() < 0.5):
		factor *= Perk.OPPORTUNIST_DAMAGE
	if battle.is_holding(gang):
		factor *= clampf(1.0 + (member.loyalty - 10) * LOYALTY_DAMAGE, 0.7, 1.4)
	return factor

## Welk deel van een klap nu bij deze eenheid aankomt
func _damage_taken() -> float:
	var factor := battle.damage_factor(gang)
	if member.has_perk(Perk.RECKLESS):
		factor *= Perk.RECKLESS_TAKEN
	if member.has_perk(Perk.DIE_HARD) and member.health_ratio() < Perk.DIE_HARD_HEALTH:
		factor *= Perk.DIE_HARD_TAKEN
	if _holds_line() and _fall_back_left <= 0:
		factor *= GUARD_TAKEN
	elif battle.waits_for_others(gang):
		factor *= RUSH_TAKEN
	return factor

func _attack(enemy: Unit) -> void:
	figure.punch()
	if randf() < enemy.member.dodge_chance():
		enemy.dodge(position)
		return
	if member.has_perk(Perk.LOYAL_DOG) and enemy.target != null and _is_distracted(enemy):
		shout("Leave my friend!")
	elif member.has_perk(Perk.RECKLESS):
		shout("Come on!")
	_strike(enemy, _power(), position)
	if _is_swinging():
		_held.hits_left -= 1
		if _held.hits_left <= 0:   # kapot
			_held.queue_free()
			_hold(null)

func _strike(enemy: Unit, power: int, from: Vector2) -> void:
	enemy.take_damage(_roll_damage(enemy, power))
	if enemy.is_alive:
		enemy.knock_back(from, power)
	elif is_alive:   # een worp kan nog raak zijn nadat de werper viel
		_register_kill(enemy)

func _register_kill(enemy: Unit) -> void:
	_streak += 1
	var aura := member.aura
	var reputation := member.reputation
	var levels := member.register_kill(enemy.member, _streak)
	var news: Array[String] = []
	if levels > 0:
		news.append("Level %d!" % member.level)
		_update_name()
		_update_hp()
	if member.aura > aura:
		news.append("+%d aura" % (member.aura - aura))
	if member.reputation > reputation:
		news.append("%s!" % member.reputation_title)
	if not news.is_empty():
		_float_text("\n".join(news), Color("ffd76a"), 20)

## Roept iets, hoogstens één keer per gevecht
func shout(text: String) -> void:
	if not _has_shouted and battle.may_shout():
		_has_shouted = true
		_float_text(text, Color.WHITE, 17)

## Tekst die boven het hoofd omhoog zweeft
func _float_text(text: String, color: Color, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.size = Vector2(160, 75)
	var edge := 80.0 + 4 / scale.x   # aan de zijkant van het scherm schuift de tekst naar binnen
	var middle := clampf(0, edge - position.x / scale.x, (get_viewport_rect().size.x - position.x) / scale.x - edge)
	label.position = Vector2(middle - 80, -113)
	label.z_index = 2
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", -4)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	var tween := label.create_tween()
	tween.set_speed_scale(1.0 / sqrt(Engine.time_scale))   # versneld blijft de tekst iets langer leesbaar
	tween.tween_property(label, "position:y", -141.0, 1.4)
	tween.tween_callback(label.queue_free)

func _update_name() -> void:
	name_label.text = member.short_name
	if member.level > 1:
		name_label.text += " %d" % member.level

func take_damage(amount: int) -> void:
	member.health = maxi(0, member.health - amount)
	if _surprise > 0:   # wie geraakt wordt, is meteen wakker
		_surprise = 0
		figure.guard = true
	_update_hp()
	if not is_alive:
		_set_target(null)
		_set_wanted(null)
		if _held != null:
			var prop := _held
			_hold(null)
			battle.drop_prop(prop, position + Vector2(0, Figure.FEET * scale.y))
		_fall_down()
		return
	figure.take_hit()
	if member.health_ratio() < FALL_BACK_HEALTH:
		if member.has_perk(Perk.DIE_HARD):
			shout("Not today!")
		elif not _has_fallen_back and _wants_to_fall_back():
			_has_fallen_back = true
			_fall_back_left = FALL_BACK_TIME
			shout("Cover me!")

func _wants_to_fall_back() -> bool:
	return member.loyalty < NEVER_BACKS_OFF and not member.has_perk(Perk.RECKLESS) and not battle.is_holding(gang) and not _alone

func dodge(from: Vector2) -> void:
	figure.dodge()
	_knock += (position - from).normalized().orthogonal() * _circle * 90 * scale.x

## Een harde klap duwt iemand een stukje weg
func knock_back(from: Vector2, power: int) -> void:
	if not member.has_perk(Perk.GIANT):
		_knock += (position - from).normalized() * power * 7 * scale.x

## Valt om, blijft even liggen en verdwijnt dan
func _fall_down() -> void:
	figure.fall()
	name_label.hide()
	hp_bar.hide()
	$HpBack.hide()
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func celebrate() -> void:
	figure.cheer()

func _update_hp() -> void:
	var ratio := member.health_ratio()
	hp_bar.size.x = BAR_WIDTH * ratio
	hp_bar.color = Color.RED.lerp(Color.GREEN, ratio)
