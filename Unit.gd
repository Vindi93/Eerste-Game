class_name Unit
extends Node2D

## Een personage in een gevecht. De positie is het midden van het figuurtje.

const ATTACK_RANGE := 76.0
const PERSONAL_SPACE := 60.0   # binnen deze afstand duwen eenheden elkaar opzij
const HEIGHT_FACTOR := 0.62     # figuurtjes zijn hoger dan breed, dus boven elkaar is meer ruimte nodig
const PUSH_SPEED := 200.0
const KNOCK_BRAKE := 600.0      # zo snel stopt iemand weer na een duw
const CIRCLE_SPEED := 2.5        # draaien om de vijand, per punt agility
const BAR_WIDTH := 44.0
# Vechtstijlen, zie FightStyle en FightMove
const BESIDE := 52.0              # wie gaat slaan, staat het liefst zo ver naast zijn vijand...
const BESIDE_NEAR := 34.0         # ...en niet dichterbij dan dit...
const SAME_LINE := 9.0            # ...of zoveel hoger of lager
const LINE_UP_TIME := 0.9         # maar zo lang zoekt hij daar hoogstens naar
const ARMED_MOVE_CHANCE := 0.35   # met een wapen in de hand is soms toch een trap of kopstoot
const MOVE_PAUSE := 0.45          # deel van de gewone pauze na een beweging, want die duurt zelf ook even
const TOO_BIG := 1.3              # wie zoveel groter is, is niet op te tillen
const LOW_LEVEL := Color.WHITE
const LEVEL_COLORS := {3: Color("ffe23d"), 5: Color("ff8a1f"), 7: Color("ff4a3d")}   # vanaf dit level
const DON_SCALE := 1.4

# Gedrag
const THINK_TIME := 0.25          # zo vaak kijkt iemand opnieuw om zich heen
const ALONE_RANGE := 75.0          # zonder vriend binnen deze afstand staat iemand er alleen voor
const AURA_DAMAGE := 0.01         # extra schade per punt aura van de sterkste vriend in de buurt
const GUARD_TAKEN := 0.65         # deel van de schade dat aankomt bij wie voorzichtig vecht
const LOYALTY_DAMAGE := 0.03      # verschil in schade per punt loyaliteit in de minderheid
const FALL_BACK_HEALTH := 0.3     # onder dit deel van zijn gezondheid deinst iemand één keer terug
const FALL_BACK_TIME := 2.0
const REVENGE_RANGE := 160.0       # wie zo dichtbij een vriend ziet vallen, wil wraak (zie GangType)
const REVENGE_FLAME := 2           # de vlammen van wraak zijn zo hoog als bij deze trap van rage
const NEVER_BACKS_OFF := 14       # vanaf deze loyaliteit blijft iemand altijd staan
const PROP_RANGE := 170.0         # zo ver loopt iemand om voor een voorwerp
const PROP_RANGE_FAR := 320.0     # of als er nog geen vijand in de buurt is
const PROP_RANGE_HOLDING := 130.0  # of als hij voorzichtig vecht
const PICK_UP_RANGE := 22.0
const GRAB_RANGE := 45.0          # zo dichtbij grijpt iemand ook midden in een gevecht iets
const GRAB_TIME := 0.2
const THROW_CHANCE := 0.4         # kans dat iemand gooit met iets waar hij ook mee kan slaan
const THROW_RANGE := 260.0
const GIANT_SCALE := 1.25
# Rage: na een kill, of als iemand voelt dat hij eraan gaat
const RAGE_CHANCE := [0.3, 0.55, 0.8]       # bij de eerste, tweede en elke volgende kill in dit gevecht
const RAGE_DAMAGE := [0.15, 0.25, 0.35]     # zoveel harder slaan, per trap
const RAGE_SPEED := [0.1, 0.2, 0.3]         # zoveel sneller slaan en lopen, per trap
const RAGE_TIME := 6.0
const RAGE_SHOWN := 1.0       # zo lang zijn de vlammen te zien, de rage of wraak zelf duurt langer
const HEAD_HIT := 59.0          # zo hoog boven de voeten komt een klap op het hoofd aan
const HIT_HEIGHTS := {"mid": 40.0, "low": 17.0}   # en een klap ergens anders, zie FightStyle.move()
const LAND_TIME := 0.38         # zo lang na de klap raakt wie valt de grond
const HEAD_HEIGHT := 70.0     # van de voeten tot net boven het hoofd
const LAST_STAND_HEALTH := 0.25             # onder dit deel van zijn gezondheid is iemand in levensgevaar
const LAST_STAND_CHANCE := 0.3              # hoogstens één keer per gevecht
const STUMBLE_CHANCE := 0.4       # in het gedrang over de drempel struikelen
const STUMBLE_SPEED := 260.0
const STUMBLE_TIME := 0.7         # zo lang kan iemand daarna niet slaan
const RUSH_TAKEN := 0.35          # deel van de schade dat aankomt bij de eersten binnen, anders vallen die een voor een
const WAIT_RANGE := 150.0         # wie op de rest wacht, gaat alleen af op vijanden die zo dichtbij zijn
const DOORWAY := 110.0
# Voorzichtig vechten in de minderheid
const SIGHT := 300.0              # op vijanden binnen deze afstand let iemand dan
const TOGETHER := 130.0           # wie zo dichtbij staat, vecht samen
const FEW_FRIENDS := 2            # met minder vrienden om zich heen zoekt iemand gezelschap
const HELP_RANGE := 260.0         # zo ver gaat iemand een vriend helpen
const MOB_RANGE := 100.0          # vijanden zo dicht bij elkaar zijn samen een groep
const TOO_MANY := 2               # hoogstens zoveel vijanden meer dan vrienden durft iemand aan
const LONELY := 1                 # met hoogstens zoveel vrienden bij zich is een vijand een buitenkans
const LONELY_BONUS := 110.0       # zoveel verder loopt iemand voor zo'n buitenkans
const CROWD_FEAR := 22.0          # en zoveel minder ver per vriend die een vijand bij zich heeft
const GANG_UP := 3                # met zoveel tegelijk pakken ze een vijand die alleen staat
const WAY_WIDTH := 65.0           # zoveel ruimte moet er zijn naast vijanden waar iemand langs loopt
const WAY_AHEAD := 230.0          # zo ver kijkt iemand vooruit op zijn weg
const DODGE_STEP := 110.0         # zo'n stap zet iemand om ruimte te maken
const DODGE_TIME := 1.0           # zo lang maakt iemand hoogstens ruimte...
const BRAVE_TIME := 2.0           # ...en dan vecht hij zo lang door, met hoeveel ze ook zijn
const PATIENCE := 1.2             # zo lang wacht iemand op een opening voor hij zelf aanvalt
const PROWL_RANGE := 150.0        # op deze afstand loopt hij intussen om de vijand heen
const STEP_BACK := 0.55           # zo snel stapt iemand weg na een klap, als deel van zijn loopsnelheid
const WALL_SPACE := 70.0          # staat er zo dichtbij een muur achter hem, dan stapt hij niet achteruit
# De Don beschermen
const GUARD_REACH := 150.0        # wie in de kring staat, gaat alleen af op vijanden die zo dichtbij zijn
const GUARD_SLACK := 22.0         # zo ver naast zijn plek is goed genoeg
const DON_PACE := 0.6             # zo snel loopt de Don, als deel van zijn loopsnelheid, zodat de rest hem bijhoudt
# Omsingelen met overmacht
const FLANK_UNTIL := 80.0         # komt een vijand zo dichtbij, dan stopt iemand met omlopen
const STUCK_TIME := 1.0           # wie zo lang loopt maar niet vooruitkomt, staat vast...
const CHASE_TIME := 15.0         # zo lang mogen twee vechters achter elkaar aan lopen, daarna wacht er één
const STUCK_RANGE := 30.0         # ...als hij binnen deze afstand blijft
const SQUEEZE_TIME := 1.0         # zo lang loopt hij daarna dwars door zijn vrienden heen
const ROUTE_TIME := 0.3           # zo vaak zoekt iemand opnieuw een weg om de meubels heen
const GET_UP_TIME := 0.25
const BED_LAST := 250.0           # zoveel verder loopt iemand voor een vijand die staat dan voor een in bed
const MOST_BED_SCALE := 1.1       # een grotere past niet op het bed
# Heuvels en kuilen, zie Furniture.TERRAIN
const HIGH_GROUND := 0.15         # zoveel harder slaat wie hoger staat dan zijn vijand...
const HIGHER := 8.0               # ...als dat minstens zoveel scheelt
const CLIMB_SPEED := 260.0
const ENTER_SPEED := 200.0        # iedereen komt even snel binnen, anders lopen ze door elkaar

var number := 0                   # vast nummer binnen dit gevecht, voor de opname
var member: GangMember
var gang: Gang
var battle: Battle
var attack_cooldown := 0.0
var target: Unit = null
var pursuers := 0                 # hoeveel vijanden op deze eenheid afgaan
var flank := Vector2.INF          # hierlangs loopt hij om de vijanden heen, INF = er recht op af
var backup := 0                   # hoeveel vrienden er vlak bij hem staan
var height := 0.0                 # hoeveel hoger (of lager) dan de gewone vloer hij nu staat, op het scherm
var guard_spot := Vector2.INF     # zijn plek in de kring om de Don, zie Battle._form_ring
var inside := true                # nog buiten voor de deur of buiten beeld doet iemand niet mee

var style := ""                    # zie FightStyle, leeg = geen
var move: FightMove = null        # de beweging waar hij mee bezig is
var held_by: Unit = null          # wie hem vastheeft en bepaalt waar hij is

var in_bed := false               # een patiënt die nog ligt, zie Battle.PATIENT_FIGHTS_FROM

var _bedside := Vector2.ZERO      # de plek op de vloer naast zijn bed
var _too_weak := false            # blijft liggen tot hij geraakt wordt
var _way_in := Vector2.ZERO       # de kant op waar deze aanvaller naar binnen loopt
var _think_wait := 0.0
var _near: Array[Unit] = []       # wie er zo dichtbij staan dat ze kunnen duwen
var _aura := 0                    # sterkste aura van een vriend in de buurt
var _alone := false
var _knock := Vector2.ZERO        # snelheid waarmee een klap de eenheid wegduwt
var _circle := 1.0 if randf() < 0.5 else -1.0   # kant op waar het om de vijand heen draait
var _fall_back_left := 0.0
var _has_fallen_back := false
var _has_shouted := false
var _has_hit := false             # de eerste klap van een lid uit de arena is harder, zie HomeBase.EFFECTS
var _revenge_left := 0.0          # zo lang slaat iemand nog harder om een gevallen vriend
var _rage := 0                    # trap van de rage, 0 = geen
var _rage_left := 0.0
var _has_feared_death := false
var _flame := RageFlame.new()
var _down_left := 0.0              # zo lang ligt hij nog op de grond
var _line_up_time := 0.0
var _last_move := ""
var _held: Prop = null            # voorwerp in de hand
var _will_throw := false          # gooit hij het, of slaat hij ermee
var _wanted: Prop = null          # voorwerp waar deze eenheid naartoe loopt
var _streak := 0                  # kills in dit gevecht
var _surprise := 0.0              # zo lang duurt het na het alarm nog voor deze eenheid meedoet
var _foes := PackedVector2Array() # waar de vijanden in zicht staan, alleen als hij voorzichtig vecht
var _friends_close := 0
var _gather_goal := Vector2.INF   # waar hij veilig bij vrienden kan komen, INF = niet nodig of te gevaarlijk
var _escape_goal := Vector2.INF   # waar hij heen stapt om ruimte te maken, INF = niet nodig
var _prowl_goal := Vector2.INF    # waar hij heen loopt terwijl hij op een opening wacht
var _dodge_time := 0.0            # zo lang maakt hij al ruimte
var _brave_left := 0.0            # zo lang vecht hij nog door zonder ruimte te maken
var _waited := 0.0                # zo lang wacht hij al op een opening
var _route_goal := Vector2.INF    # waar de huidige route naartoe gaat
var _route_point := Vector2.ZERO  # het eerste punt op die route
var _route_wait := 0.0
var _stuck_place := Vector2.INF   # hier begon iemand die misschien vaststaat
var _stuck_time := 0.0
var _squeeze_left := 0.0
var _chase_time := 0.0            # zo lang loopt hij al achter een vijand aan zonder erbij te komen

var is_alive: bool:
	get: return member.health > battle.limit_of(member)

@onready var body: Node2D = $Body   # alles wat er te zien is, schuift mee met de hoogte van de grond
@onready var figure: Figure = $Body/Figure
@onready var name_label: Label = $Body/Name
@onready var hp_bar: ColorRect = $Body/HpBar

func setup(m: GangMember, g: Gang, in_battle: Battle) -> void:
	member = m
	gang = g
	battle = in_battle
	figure.show_member(member, gang.color, gang.type)
	style = FightStyle.of(member, gang.type)
	if not battle.skipped:
		figure.fight_with(style)
	figure.animated = not battle.skipped
	figure.frame_time = battle.figure_frame_time()
	figure.guard = true
	figure.look_towards(battle.screen.x / 2 - position.x)
	if battle.shadows:
		battle.shadows.add(figure)
	_size_figure()
	body.add_child(_flame)
	body.move_child(_flame, 0)   # achter het figuurtje
	name_label.draw.connect(_draw_star)
	hp_bar.draw.connect(_draw_level)
	_think_wait = randf() * THINK_TIME   # niet iedereen denkt in dezelfde frame na
	attack_cooldown = randf() * 0.5      # anders slaat steeds dezelfde kant als eerste
	_update_name()
	_update_hp()

## Een Don of een reus is groter, met de voeten op dezelfde hoogte
func _size_figure() -> void:
	var size := (DON_SCALE if member.is_don else 1.0) * (GIANT_SCALE if member.has_perk(Perk.GIANT) else 1.0)
	if in_bed:
		size = minf(size, MOST_BED_SCALE)
	figure.scale = Vector2.ONE * size
	figure.position = Vector2(0, -Figure.FEET * (size - 1.0))

## Eén stapje van het gevecht. Battle roept dit aan, op hogere snelheid vaker per beeld.
func step(delta: float) -> void:
	if not is_alive:
		return
	if not inside:
		_enter(delta)
		return
	if in_bed and _too_weak:
		return
	if held_by != null or _down_left > 0 or move != null:
		_step_move(delta)
		return
	if _surprise > 0:
		if battle.alarm:
			_surprise -= delta
			figure.guard = _surprise <= 0
			if in_bed and _surprise <= 0:
				_get_up()
		return
	attack_cooldown = maxf(0, attack_cooldown - delta)
	_route_wait -= delta
	_fall_back_left = maxf(0, _fall_back_left - delta)
	if _revenge_left > 0:
		_revenge_left -= delta
		if _revenge_left <= 0:
			show_revenge(false)
	if _rage > 0:
		_rage_left -= delta
		if _rage_left <= 0:
			_calm_down()
	_brave_left -= delta
	_think_wait -= delta
	var lost_target := target != null and (not is_instance_valid(target) or not target.is_alive)
	if _think_wait <= 0 or lost_target:
		_think()
		_think_wait = THINK_TIME

	var way := Vector2.ZERO
	if target:
		figure.look_towards(target.position.x - position.x)
		way = _choose_move(delta)
	figure.walking = way.length() > _walk_speed() * 0.5
	if _fall_back_left > 0:
		figure.look_towards(way.x)
	position = battle.step(position, position + (way + _push() + _knock) * delta)
	_knock = _knock.move_toward(Vector2.ZERO, KNOCK_BRAKE * delta)
	follow_ground(delta)
	if battle.room:
		_notice_stuck(delta)

## Twee vrienden aan weerskanten van een smalle doorgang kunnen elkaar blijven wegduwen, zodat er
## niemand doorheen komt en het gevecht nooit stopt. Wie vaststaat, wordt daarom even niet geduwd.
func _notice_stuck(delta: float) -> void:
	_squeeze_left -= delta
	if not figure.walking or position.distance_to(_stuck_place) > STUCK_RANGE * scale.x \
			or target == null or not is_instance_valid(target) or _distance_to(target) <= ATTACK_RANGE * scale.x:
		_stuck_place = position
		_stuck_time = 0
		return
	_stuck_time += delta
	if _stuck_time > STUCK_TIME:
		_stuck_time = 0
		_squeeze_left = SQUEEZE_TIME

## De plek op de vloer waar deze eenheid staat
func feet() -> Vector2:
	return position + Vector2(0, Figure.FEET * scale.y)

## Waar zijn voeten op het scherm te zien zijn. Op een heuvel is dat hoger dan feet().
func shown_feet() -> Vector2:
	return feet() - Vector2(0, height)

## Klimt of zakt mee met de grond onder zijn voeten
func follow_ground(delta: float) -> void:
	var ground := battle.height_at(feet())
	if height == ground:
		return
	height = move_toward(height, ground, CLIMB_SPEED * scale.y * delta)
	body.position.y = -height / scale.y
	if battle.shadows:
		figure.own_shadow = height != 0   # op een heuvel zou de schaduw achter de heuvel vallen

# ---------- Begin in een gebouw ----------

## Een verdediger die nog niets doorheeft, en na het alarm zo lang nodig heeft om te reageren.
## Hij kijkt naar het midden van zijn groepje.
func relax(surprise: float, middle_x: float) -> void:
	_surprise = surprise
	figure.guard = false
	var to_middle := middle_x - position.x
	figure.look_towards(to_middle if absf(to_middle) > 1 else [-100.0, 100.0].pick_random())

## Een patiënt ligt op zijn bed. Bedside is de plek ernaast, waar hij straks opstaat.
func lie_in_bed(bedside: Vector2, too_weak: bool, surprise: float) -> void:
	_bedside = bedside
	_too_weak = too_weak
	_surprise = surprise
	figure.guard = false
	show_in_bed(true)

func _get_up() -> void:
	var from := position
	position = _bedside - (feet() - position)
	show_in_bed(false)
	figure.guard = true
	_think_wait = 0
	if battle.skipped:
		return
	# Het figuurtje schuift van het bed naar de vloer
	var standing := figure.position
	figure.position += (from - position) / scale
	create_tween().tween_property(figure, "position", standing, GET_UP_TIME)

## Waar een vijand heen moet lopen om hem te kunnen slaan
func _reach_spot() -> Vector2:
	return _bedside if in_bed else feet()

## Een aanvaller die nog naar binnen moet: door de ingang, of op straat vanaf een rand van het beeld
func wait_outside(way := Vector2.UP) -> void:
	inside = false
	_way_in = way
	figure.look_towards(way.x)
	figure.walking = true

func _enter(delta: float) -> void:
	position += _way_in * ENTER_SPEED * delta
	# Waar een meubel staat loopt hij nog even door, anders zit hij daar vast
	if battle.room.floor_rect.has_point(feet()) and battle.room.is_free(feet()):
		inside = true
		if battle.comes_as_crowd() and randf() < STUMBLE_CHANCE:
			show_stumble()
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
	backup = 0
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
		if u.in_bed:
			if u.gang == gang:
				continue   # daar heeft hij nu niets aan
		elif dist < PERSONAL_SPACE * 2:
			_near.append(u)
		if u.gang == gang:
			if dist < u.member.aura_reach():
				_aura = maxi(_aura, u.member.aura)
			if dist < ALONE_RANGE:
				_alone = false
			if dist < MOB_RANGE:
				backup += 1
		else:
			var score := _target_score(u, dist)
			if score < best_score:
				best_score = score
				best = u
	if battle.perk(gang, "dazzled") > 0:
		_aura = 0
	_set_target(best)
	if _is_careful():
		_judge_danger()
	_look_for_prop()

## Hoe lager, hoe liever iemand deze vijand aanvalt. Het begint met de afstand.
func _target_score(enemy: Unit, dist: float) -> float:
	var score := dist + enemy.member.health_ratio() * 40.0
	if enemy.in_bed:
		score += BED_LAST
	var careful := _is_careful()
	if careful:
		score += enemy.backup * CROWD_FEAR
		if enemy.backup <= LONELY:
			score -= LONELY_BONUS
	if enemy == target:
		score -= 40   # niet steeds wisselen
	else:
		# Niet met zijn allen op dezelfde af, en een Lone wolf zoekt er het liefst een voor zich alleen
		score += enemy.pursuers * 60.0 if member.has_perk(Perk.LONE_WOLF) else maxi(0, enemy.pursuers - (GANG_UP - 1 if careful else 1)) * 25.0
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

## In de minderheid kiest iemand zijn gevechten, behalve wie Reckless is
func _is_careful() -> bool:
	return battle.is_holding(gang) and _rage == 0 and not member.has_perk(Perk.RECKLESS) and battle.leader_of(gang) == null

## Kijkt waar de vijanden staan en waar hij heen kan
func _judge_danger() -> void:
	var from := feet()
	var size := scale.x
	_foes.clear()
	_friends_close = 0
	var friends := PackedVector2Array()
	for u in battle.units:
		if u == self or not is_instance_valid(u) or not u.is_alive or not u.inside or u.in_bed:
			continue
		var place := u.feet()
		var dist := from.distance_to(place)
		if u.gang != gang:
			if dist < SIGHT * size:
				_foes.append(place)
		else:
			friends.append(place)
			if dist < TOGETHER * size:
				_friends_close += 1

	_gather_goal = Vector2.INF
	if _friends_close < battle.friends_wanted():
		# De dichtstbijzijnde vriend waar hij niet voor door een groep vijanden heen moet
		var best := INF
		for place in friends:
			var dist := from.distance_to(place)
			if dist > TOGETHER * size and dist < best and _is_way_safe(place):
				best = dist
				_gather_goal = place
	_escape_goal = _find_escape() if _brave_left <= 0 and _is_mobbed(from) else Vector2.INF
	_prowl_goal = _find_prowl()
	# Bij het wegstappen kiest hij de kant waar de minste vijanden staan
	if target:
		var side := (target.feet() - from).normalized().orthogonal() * TOGETHER * 0.5 * size
		var difference := _foes_near(from + side, MOB_RANGE * size) - _foes_near(from - side, MOB_RANGE * size)
		if difference != 0:
			_circle = -signf(difference)

func _foes_near(place: Vector2, reach: float) -> int:
	var count := 0
	for foe in _foes:
		if foe.distance_squared_to(place) < reach * reach:
			count += 1
	return count

## Of er op deze plek te veel vijanden bij elkaar staan voor hem en de vrienden om hem heen
func _is_mobbed(place: Vector2) -> bool:
	return _foes_near(place, MOB_RANGE * scale.x) > _friends_close + TOO_MANY

## Eén vijand langs de weg is te doen, meer niet. Wie al naast hem staat, telt niet als hij ervan wegloopt.
func _is_way_safe(goal: Vector2) -> bool:
	var from := feet()
	var ahead := from + (goal - from).limit_length(WAY_AHEAD * scale.x)
	var in_the_way := 0
	for foe in _foes:
		if (foe - from).dot(ahead - from) <= 0:
			continue
		if Geometry2D.get_closest_point_to_segment(foe, from, ahead).distance_to(foe) < WAY_WIDTH * scale.x:
			in_the_way += 1
	return in_the_way <= 1

## De stap waarmee hij het minste tussen de vijanden staat, het liefst naar zijn vrienden toe
func _find_escape() -> Vector2:
	var from := feet()
	var best := Vector2.INF
	var best_danger := _danger(from, from) * 0.85   # een klein verschil is het lopen niet waard
	for i in range(8):
		var place := from + Vector2.RIGHT.rotated(i * TAU / 8) * DODGE_STEP * scale.x
		if not battle.can_walk(from, place):
			continue
		var danger := _danger(from, place)
		if danger < best_danger:
			best_danger = danger
			best = place
	return best

## Een plek op veilige afstand van de vijand, opzij van waar hij nu staat
func _find_prowl() -> Vector2:
	if target == null:
		return Vector2.INF
	var from := feet()
	var to_target := (target.feet() - from).normalized()
	var best := Vector2.INF
	var best_score := INF
	for i in range(8):
		var way := Vector2.RIGHT.rotated(i * TAU / 8)
		var place := from + way * DODGE_STEP * scale.x
		if not battle.can_walk(from, place):
			continue
		var distance := place.distance_to(target.feet()) / scale.x
		var score := _danger(from, place) + absf(distance - PROWL_RANGE) / PROWL_RANGE * 2.0
		score -= way.dot(to_target.orthogonal() * _circle) * 0.6
		if score < best_score:
			best_score = score
			best = place
	return best

func _danger(from: Vector2, to: Vector2) -> float:
	var danger := 0.0
	for foe in _foes:
		var dist := Geometry2D.get_closest_point_to_segment(foe, from.lerp(to, 0.4), to).distance_to(foe)
		danger += maxf(0, 1.0 - dist / (MOB_RANGE * 2 * scale.x))
	if _gather_goal != Vector2.INF:
		danger += to.distance_to(_gather_goal) / (SIGHT * scale.x)
	# Met een muur in de rug kan hij straks nergens meer heen
	if not battle.can_walk(to, to + (to - from).limit_length(DODGE_STEP * 0.6 * scale.x)):
		danger += 0.5
	return danger

# ---------- Voorwerpen ----------

## Zoekt een voorwerp dat dichterbij ligt dan de vijand
func _look_for_prop() -> void:
	_set_wanted(null)
	if _held != null or target == null or _fall_back_left > 0:
		return
	var best: Prop = null
	var to_target := _distance_to(target) / scale.x
	var reach := PROP_RANGE_HOLDING if _is_careful() else PROP_RANGE
	if to_target > PROP_RANGE_FAR:
		reach = PROP_RANGE_FAR
	if battle.holds_formation(gang):
		reach = GRAB_RANGE   # niet uit de rij lopen
	var best_dist := maxf(GRAB_RANGE, minf(reach, to_target))
	for prop in battle.props:
		var dist := feet().distance_to(prop.position) / scale.x
		if dist >= best_dist or not _is_useful(prop.type):
			continue
		if is_instance_valid(prop.claimed_by) and prop.claimed_by.is_alive:
			continue
		if dist > GRAB_RANGE and not battle.can_walk(feet(), prop.position):
			dist *= 2   # ligt achter een meubel, dus omlopen
			if dist >= best_dist:
				continue
		best_dist = dist
		best = prop
	_set_wanted(best)

## Gooien kan iedereen, slaan alleen als het beter is dan het eigen wapen
func _is_useful(type: String) -> bool:
	return Prop.is_throwable(type) or _is_good_club(type)

func _is_good_club(type: String) -> bool:
	return Prop.is_swingable(type) and Prop.INFO[type].strength > Weapon.strength(member.weapon)

func _set_wanted(prop: Prop) -> void:
	if _wanted != null and is_instance_valid(_wanted) and _wanted.claimed_by == self:
		_wanted.claimed_by = null
	_wanted = prop
	if prop:
		prop.claimed_by = self

func _hold(prop: Prop) -> void:
	_held = prop
	_will_throw = prop != null and Prop.is_throwable(prop.type) and (randf() < THROW_CHANCE or not _is_good_club(prop.type))
	show_held(prop.type if prop else "")

func _pick_up() -> void:
	var prop := _wanted
	_set_wanted(null)
	battle.take_prop(prop)
	_hold(prop)

func _throw() -> void:
	show_punch()
	battle.play_sound("throw")
	var prop := _held
	_hold(null)
	battle.throw_prop(prop, self, target)
	attack_cooldown = _attack_pause()

## Een geworpen voorwerp komt aan
func hit_with_throw(enemy: Unit, power: int, from: Vector2) -> void:
	if enemy.dodges():
		enemy.dodge(from)
	else:
		_strike(enemy, power, from, GameStats.OBJECT)

func _exit_tree() -> void:
	# Een voorwerp in de hand hoort niet bij de scène en moet apart worden opgeruimd
	if _held != null and is_instance_valid(_held):
		_held.queue_free()

# ---------- Bewegen ----------

func _choose_move(delta: float) -> Vector2:
	var to_target := target.position - position
	var in_range := _distance_to(target) <= ATTACK_RANGE * scale.x
	if _wanted != null and _fall_back_left <= 0:
		var to_prop := feet().distance_to(_wanted.position)
		if to_prop <= (GRAB_RANGE if in_range else PICK_UP_RANGE) * scale.x:
			_pick_up()
			attack_cooldown = maxf(attack_cooldown, GRAB_TIME)
		elif not in_range:
			return _walk_to(_wanted.position)
	if _will_throw and attack_cooldown <= 0 and _fall_back_left <= 0 and _distance_to(target) < THROW_RANGE * scale.x:
		_throw()
	if _fall_back_left > 0:
		# Weg van de vijand en richting de eigen kant
		return (_way_back() - to_target.normalized() * 0.6).normalized() * _walk_speed()
	if in_range:
		_chase_time = 0
		if style != "" and not target.in_bed:
			if target.held_by != null or target.lies_down():
				return Vector2.ZERO   # even wachten tot hij weer staat
			var beside := _line_up(to_target, delta)
			if beside != Vector2.ZERO:
				return beside
		if attack_cooldown <= 0:
			_line_up_time = 0
			_start_attack(target)
			if move != null:
				return Vector2.ZERO
		if _is_careful():
			return _make_room(delta) if _escape_goal != Vector2.INF else _step_around(to_target)
		if style != "":
			return Vector2.ZERO
		# Tussen twee klappen om de vijand heen draaien
		return to_target.normalized().orthogonal() * _circle * member.agility * CIRCLE_SPEED
	_chase_time += delta
	if _chase_time > CHASE_TIME and target.target == self and target._chase_time > CHASE_TIME and number < target.number:
		return Vector2.ZERO   # lopen ze allebei om dezelfde kast heen, dan wacht er één tot de ander er is
	if battle.holds_formation(gang) and _distance_to(target) > WAIT_RANGE * scale.x:
		return Vector2.ZERO
	if _is_careful():
		return _careful_move(delta)
	if battle.waits_for_others(gang) and _distance_to(target) > WAIT_RANGE * scale.x:
		# Een stukje doorlopen, zodat de deur vrij blijft
		var door := battle.room.door
		var too_close := door.y - feet().y < DOORWAY * scale.x
		return (feet() - door + Vector2(0, -60)).normalized() * _walk_speed() if too_close else Vector2.ZERO
	if battle.leader_of(gang) != null and _rage == 0:
		return _stay_close(battle.leader_of(gang))
	if flank != Vector2.INF and _distance_to(target) > FLANK_UNTIL * scale.x:
		return _walk_to(flank)
	return _walk_to(target._reach_spot())

## In een kring om de Don. De bende van de aanvaller loopt samen langzaam naar de vijand toe, die van de
## verdediger wacht hem op.
func _stay_close(leader: Unit) -> Vector2:
	if leader == self:
		return _walk_to(target._reach_spot()) * DON_PACE if gang == battle.attacker_gang else Vector2.ZERO
	if _distance_to(target) < GUARD_REACH * scale.x:
		return _walk_to(target._reach_spot())
	if guard_spot == Vector2.INF or feet().distance_to(guard_spot) < GUARD_SLACK * scale.x:
		return Vector2.ZERO
	return _walk_to(guard_spot)

## Eerst naast de vijand gaan staan, dan is de beweging goed te zien. Geeft ZERO als hij goed staat.
func _line_up(to_target: Vector2, delta: float) -> Vector2:
	if absf(to_target.y) <= SAME_LINE * scale.y and absf(to_target.x) >= BESIDE_NEAR * scale.x:
		return Vector2.ZERO
	_line_up_time += delta
	if _line_up_time > LINE_UP_TIME:
		return Vector2.ZERO
	var side := signf(-to_target.x) if absf(to_target.x) > 3 else 1.0 if number > target.number else -1.0
	if _is_taken(side):
		side = -side
		if _is_taken(side):
			return Vector2.ZERO   # aan beide kanten staat al een vriend, dan maar van hier
	var way := to_target + Vector2(side * BESIDE * scale.x, 0)
	if way.length() < 5 or not battle.can_walk(feet(), feet() + way):
		_line_up_time = LINE_UP_TIME
		return Vector2.ZERO
	return way.normalized() * _walk_speed()

## Of er al een vriend aan deze kant van de vijand staat, dichterbij dan hij
func _is_taken(side: float) -> bool:
	var spot := target.position + Vector2(side * BESIDE * scale.x, 0)
	for u in _near:
		if is_instance_valid(u) and u.is_alive and u.gang == gang and u.target == target \
				and u.position.distance_to(spot) < minf(position.distance_to(spot), BESIDE_NEAR * scale.x):
			return true
	return false

## De kant op waar het veilig is. Buiten gaat een aanvaller terug naar waar hij vandaan kwam.
func _way_back() -> Vector2:
	return -_way_in if battle.room and battle.room.is_outside else battle.home_direction(gang)

## Zoekt een opening, en blijft intussen in beweging
func _careful_move(delta: float) -> Vector2:
	if _escape_goal != Vector2.INF:
		return _make_room(delta)
	if _sees_opening():
		_waited = 0
		if target.backup == 0 and target.pursuers >= 2:
			shout("Get him!")
		return _walk_to(target._reach_spot())
	if _gather_goal != Vector2.INF:
		return _walk_to(_gather_goal)
	_waited += delta
	if _waited > PATIENCE:
		_waited = 0
		_brave_left = BRAVE_TIME
	return _walk_to(_prowl_goal) if _prowl_goal != Vector2.INF else _walk_to(target._reach_spot())

## Een vijand die alleen staat of met een vriend vecht, of gewoon genoeg van het wachten
func _sees_opening() -> bool:
	if _brave_left > 0:
		return true
	var dist := _distance_to(target) / scale.x
	if target.backup <= LONELY:
		return dist < SIGHT
	var helps := is_instance_valid(target.target) and target.target != self
	return helps and dist < HELP_RANGE and not _is_mobbed(target.feet())

## Stapt uit een groep vijanden weg, maar blijft niet vluchten
func _make_room(delta: float) -> Vector2:
	_dodge_time += delta
	if _dodge_time > DODGE_TIME:
		_dodge_time = 0
		_brave_left = BRAVE_TIME
		_escape_goal = Vector2.INF
		return Vector2.ZERO
	return _walk_to(_escape_goal)

## Na een klap schuin naar achteren, en voor de volgende weer erop af
func _step_around(to_target: Vector2) -> Vector2:
	var forward := to_target.normalized()
	var steps_back := attack_cooldown > _attack_pause() * 0.4
	var way := forward.orthogonal() * _circle
	# Met een muur in de rug glipt hij langs de vijand, anders staat hij klem
	if steps_back and battle.can_walk(feet(), feet() - forward * WALL_SPACE * scale.x):
		way -= forward * 0.8
	else:
		way += forward * 0.8
	return way.normalized() * _walk_speed() * STEP_BACK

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
	for u in _near:
		if not is_instance_valid(u) or not u.is_alive or (u.gang == gang and _squeeze_left > 0):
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
	return (100.0 + member.speed * 6.0) * _style_value("walk") * (1.0 + _rage_bonus(RAGE_SPEED))

func _attack_pause() -> float:
	return clampf(1.4 - member.hit_speed * 0.04, 0.4, 1.4) / (1.0 + _rage_bonus(RAGE_SPEED))

## Een waarde uit FightStyle.INFO die ergens mee vermenigvuldigd wordt
func _style_value(value: String) -> float:
	return FightStyle.INFO[style][value] if style != "" else 1.0

## Kracht van een klap, met het voorwerp in de hand of anders het eigen wapen
func _power() -> int:
	if _is_swinging():
		return member.strength + Prop.INFO[_held.type].strength
	return member.hit_strength + (int(battle.perk(gang, "steel_toes")) if member.weapon == "" else 0)

func _is_swinging() -> bool:
	return _held != null and not _will_throw

func _roll_damage(enemy: Unit, power: int, factor: float) -> int:
	var hit := power * randf_range(1.7, 2.7) * factor * _damage_dealt(enemy)
	return maxi(1, roundi(hit / (1.0 + enemy._defense() * 0.05) * enemy._damage_taken()))

## Tatoeages tellen mee, die krijgt iemand voor zijn kills
func _defense() -> int:
	return member.defense + mini(int(battle.perk(gang, "tattoo")), member.kills / HomeBase.KILLS_PER_TATTOO)

## Hoeveel harder of zachter deze eenheid nu slaat
func _damage_dealt(enemy: Unit) -> float:
	var factor: float = 1.0 + battle.perk(gang, "harder") + battle.boost(member, "courage")
	if not _has_hit:
		factor *= 1.0 + battle.boost(member, "bull")
		if battle.uses(gang, Tactic.STORM):
			factor *= Tactic.FIRST_BLOW
	if battle.uses(gang, Tactic.SURROUND) and _is_distracted(enemy):
		factor *= Tactic.BEHIND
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
	# Wraak en rage tellen niet bij elkaar op, alleen de sterkste geldt
	factor *= 1.0 + maxf(battle.revenge(gang) if _revenge_left > 0 else 0.0, _rage_bonus(RAGE_DAMAGE))
	if height - enemy.height > HIGHER * scale.y:
		factor *= 1.0 + HIGH_GROUND
	if battle.is_holding(gang):
		factor *= clampf(1.0 + (member.loyalty - 10) * LOYALTY_DAMAGE, 0.7, 1.4)
	return factor

## Welk deel van een klap nu bij deze eenheid aankomt
func _damage_taken() -> float:
	var factor := battle.damage_factor(gang) * _style_value("taken")
	if member.is_don:
		factor *= 1.0 - battle.perk(gang, "don_cover")
	if member.has_perk(Perk.RECKLESS):
		factor *= Perk.RECKLESS_TAKEN
	if member.has_perk(Perk.DIE_HARD) and member.health_ratio() < Perk.DIE_HARD_HEALTH:
		factor *= Perk.DIE_HARD_TAKEN
	if _is_careful() and _fall_back_left <= 0:
		factor *= GUARD_TAKEN
	elif battle.is_coming_in(gang):
		factor *= RUSH_TAKEN
	if battle.uses(gang, Tactic.STORM):
		factor *= Tactic.OPEN_TAKEN
	elif battle.leader_of(gang) != null:
		factor *= Tactic.RING_TAKEN
	return factor

## Een beweging van zijn vechtstijl, of een klap met zijn wapen
func _start_attack(enemy: Unit) -> void:
	var next := _choose_style_move(enemy)
	if next == "":
		_attack(enemy)
		attack_cooldown = _attack_pause()
		return
	_last_move = next
	figure.walking = false
	var wait := _attack_pause() * MOVE_PAUSE * _style_value("pause")
	# Hoe langer een beweging duurt, hoe harder die aankomt. Zo maakt het niet uit welke hij kiest.
	var hits: int = FightStyle.move(next).hits.size()
	move = FightMove.new(next, self, enemy, wait, (FightStyle.length(next) + wait) / hits / _attack_pause())

func _choose_style_move(enemy: Unit) -> String:
	if style == "" or enemy.in_bed:
		return ""
	# Over een meubel heen kan hij niet dichtbij genoeg komen voor een beweging. Zonder dit slaan ze eeuwig mis.
	if battle.room and not battle.room.is_clear(feet(), enemy.feet()):
		return ""
	var armed := figure.is_armed()
	if armed and randf() > ARMED_MOVE_CHANCE:
		return ""
	var can: Array = FightStyle.INFO[style]["armed" if armed else "moves"].filter(func(id):
		return enemy.can_be_grabbed(self) or not FightMove.grabs_at_once(id))
	if can.size() > 1:
		can.erase(_last_move)   # niet twee keer hetzelfde
	return can.pick_random() if not can.is_empty() else ""

## Terwijl hij een beweging maakt, vastgehouden wordt of op de grond ligt
func _step_move(delta: float) -> void:
	figure.walking = false
	if held_by != null:
		return   # wie hem vastheeft, beweegt hem
	if _down_left > 0:
		_down_left -= delta
		position = battle.step(position, position + _knock * delta)
		_knock = _knock.move_toward(Vector2.ZERO, KNOCK_BRAKE * delta)
	else:
		move.step(delta)
	follow_ground(delta)

## Een klap uit een beweging komt aan. zone is waar, zie FightStyle.move().
func strike_with_move(enemy: Unit, damage: float, push: float, zone: String) -> void:
	_strike(enemy, _power(), position, "", damage * _style_value("damage"), push, zone)

func end_move() -> void:
	attack_cooldown = move.pause
	move = null
	if is_alive:
		show_anim("", figure.facing)

func lies_down() -> bool:
	return _down_left > 0

## Of iemand hem kan optillen of omver kan slaan
func can_be_grabbed(by: Unit) -> bool:
	return is_alive and inside and not in_bed and style != "" and move == null and held_by == null and not lies_down() \
			and not member.has_perk(Perk.GIANT) and figure.scale.x < by.figure.scale.x * TOO_BIG

## Ligt even op de grond
func knock_down(time: float, was_lying := false) -> void:
	_down_left = time
	show_down(time, was_lying)
	if not was_lying:
		battle.play_sound("fall")

func let_go() -> void:
	held_by = null
	if is_alive:
		knock_down(FightMove.GET_UP_TIME, true)

func _attack(enemy: Unit) -> void:
	show_punch()
	if enemy.dodges():
		enemy.dodge(position)
		return
	battle.play_hit(_held.type if _is_swinging() else member.weapon)
	if member.has_perk(Perk.LOYAL_DOG) and enemy.target != null and _is_distracted(enemy):
		shout("Leave my friend!")
	elif member.has_perk(Perk.RECKLESS):
		shout("Come on!")
	_strike(enemy, _power(), position, GameStats.OBJECT if _is_swinging() else member.weapon)
	if _is_swinging():
		_wear_out_held(enemy)

## Na elke klap slijt het voorwerp. Breekt het, dan valt er soms iets bruikbaars van af.
func _wear_out_held(enemy: Unit) -> void:
	var keeps: bool = Prop.INFO[_held.type].get("keeps", false)
	var before := _held
	var left := battle.wear_out(before, enemy.feet())
	if left == before:
		return
	_hold(null)
	if left == null:
		return
	if keeps and _is_good_club(left.type):
		_hold(left)
	else:
		battle.drop_near(left, enemy.feet())

## tool is waarmee, zie Battle.kill_tools
## De laatste drie zijn voor een beweging van een vechtstijl: hoeveel de klap telt, hoe ver hij duwt en waar hij raakt
func _strike(enemy: Unit, power: int, from: Vector2, tool: String, factor := 1.0, push := 1.0, zone := "") -> void:
	var damage := _roll_damage(enemy, power, factor)
	_has_hit = true
	enemy.bleed(from, damage)
	battle.count_damage(member, enemy.member, enemy.take_damage(damage, zone))
	if enemy.is_alive:
		enemy.knock_back(from, power * push)
		battle.play_sound("grunt", enemy.voice_pitch())
	else:
		battle.killers[enemy.member] = member
		battle.kill_tools[enemy.member] = tool
		if is_alive:   # een worp kan nog raak zijn nadat de werper viel
			_register_kill(enemy)

func _register_kill(enemy: Unit) -> void:
	_streak += 1
	var aura := member.aura
	var factor := battle.xp_factor(gang)
	var levels := member.register_knockout(enemy.member, factor) if battle.knockout > 0 else member.register_kill(enemy.member, _streak, factor)
	# Wie er een level steeg, staat na het gevecht in de uitslag
	if levels > 0 or member.aura > aura:
		show_growth()
	if is_alive and randf() < RAGE_CHANCE[mini(_streak, RAGE_CHANCE.size()) - 1]:
		_fly_into_rage()

# ---------- Rage ----------

## Een trap erbij en weer de volle tijd. Zo loopt het op bij wie blijft winnen.
func _fly_into_rage() -> void:
	_rage = mini(_rage + 1, RAGE_DAMAGE.size())
	_rage_left = RAGE_TIME
	_fall_back_left = 0
	show_rage(_rage)
	battle.play_sound("shout", voice_pitch() * 0.8)

func _calm_down() -> void:
	if _rage > 0:
		_rage = 0
		show_rage(0)

func _rage_bonus(steps: Array) -> float:
	return steps[_rage - 1] if _rage > 0 else 0.0

## Wat er nog over is tot iemand eruit ligt, van 1 (gezond) tot 0. In de fight club telt de grens voor een knock-out.
func _life_left() -> float:
	var limit := battle.limit_of(member)
	return float(member.health - limit) / (member.max_health - limit)

## Roept iets, hoogstens één keer per gevecht
func shout(text: String) -> void:
	if not _has_shouted and battle.may_shout():
		_has_shouted = true
		battle.play_sound("shout", voice_pitch())
		show_text(text, Color.WHITE, 17)

## Hoe hoog deze stem klinkt
func voice_pitch() -> float:
	return 1.3 if member.is_woman else 0.88 if member.has_perk(Perk.GIANT) else 1.0

## Tekst die boven het hoofd omhoog zweeft
func show_text(text: String, color: Color, font_size: int) -> void:
	battle.note(BattleRecording.Event.TEXT, [number, text, color, font_size])
	if battle.skipped:
		return
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.size = Vector2(160, 75)
	var edge := 80.0 + 4 / scale.x   # aan de zijkant van het scherm schuift de tekst naar binnen
	var middle := clampf(0, edge - position.x / scale.x, (battle.screen.x - position.x) / scale.x - edge)
	label.position = Vector2(middle - 80, -113)
	label.z_index = 2
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", -4)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	body.add_child(label)
	var tween := label.create_tween()
	tween.set_speed_scale(1.0 / sqrt(Engine.time_scale))   # versneld blijft de tekst iets langer leesbaar
	tween.tween_property(label, "position:y", -141.0, 1.4)
	tween.tween_callback(label.queue_free)

func _update_name() -> void:
	name_label.text = member.short_name
	name_label.visible = is_alive and FightNames.shows(battle.names_shown(), member)
	name_label.queue_redraw()   # de aura of het level kan veranderd zijn
	hp_bar.queue_redraw()

## Wie aanzien heeft, krijgt een ster vlak achter zijn naam
func _draw_star() -> void:
	if member.reputation == 0:
		return
	var font_size := name_label.get_theme_font_size("font_size")
	var width := name_label.get_theme_font("font").get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	Figure.draw_star(name_label, Vector2((name_label.size.x + width) / 2 + 8, name_label.size.y / 2), 6, member.reputation_color)

## Het level staat als gekleurd cijfer links van de levensbalk
func _draw_level() -> void:
	var color := LOW_LEVEL
	for from_level: int in LEVEL_COLORS:
		if member.level >= from_level:
			color = LEVEL_COLORS[from_level]
	var font := name_label.get_theme_font("font")
	var text := str(member.level)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var place := Vector2(-width - 4, hp_bar.size.y / 2 + 5.8)   # eindigt vlak voor de balk
	hp_bar.draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color.BLACK)
	hp_bar.draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)

## Geeft terug hoeveel levenspunten het echt kostte
func take_damage(amount: int, zone := "") -> int:
	var health := maxi(battle.limit_of(member), member.health - amount)
	var lost := member.health - health
	if _surprise > 0:   # wie geraakt wordt, is meteen wakker
		_surprise = 0
		figure.guard = true
	show_health(health, zone)
	if not is_alive:
		if move != null:
			move.finish()
		_set_target(null)
		_set_wanted(null)
		if _held != null:
			var prop := _held
			_hold(null)
			battle.drop_prop(prop, position + Vector2(0, Figure.FEET * scale.y))
		_calm_down()
		battle.call_for_revenge(self)
		return lost
	if in_bed:
		_get_up()
		_has_fallen_back = true   # hij kwam net uit bed om te vechten
		shout("I'm not dead yet!")
	if not _has_feared_death and _life_left() < LAST_STAND_HEALTH:
		_has_feared_death = true
		if randf() < LAST_STAND_CHANCE:
			_fly_into_rage()
	if _rage == 0 and member.health_ratio() < FALL_BACK_HEALTH:
		if member.has_perk(Perk.DIE_HARD):
			shout("Not today!")
		elif not _has_fallen_back and _wants_to_fall_back():
			_has_fallen_back = true
			_fall_back_left = FALL_BACK_TIME
			shout("Cover me!")
	return lost

## Er viel een vriend. Wie dat van dichtbij ziet, slaat een tijdje harder. Je ziet het aan blauwe vlammen.
func seek_revenge(fallen: Unit) -> void:
	if not inside or in_bed or _distance_to(fallen) > REVENGE_RANGE * scale.x:
		return
	_revenge_left = battle.revenge_time(gang)
	show_revenge(true)
	shout("You will pay for %s!" % fallen.member.first_name)

func _wants_to_fall_back() -> bool:
	return member.loyalty < NEVER_BACKS_OFF and not member.has_perk(Perk.RECKLESS) and not battle.is_holding(gang) and not _alone

## Of een klap mist. In bed kan niemand opzij.
func dodges() -> bool:
	var extra: float = FightStyle.INFO[style].dodge if style != "" else 0.0
	return not in_bed and randf() < member.dodge_chance() + battle.perk(gang, "luck") + extra

func dodge(from: Vector2) -> void:
	show_dodge()
	_knock += (position - from).normalized().orthogonal() * _circle * 90 * scale.x

## Bij een harde klap vliegen er een paar druppels bloed weg
func bleed(from: Vector2, damage: int) -> void:
	show_blood((position - from).normalized(), float(damage) / member.max_health)

## Een harde klap duwt iemand een stukje weg
func knock_back(from: Vector2, power: float) -> void:
	if not member.has_perk(Perk.GIANT):
		_knock += (position - from).normalized() * power * 7 * scale.x

## Valt om, blijft even liggen en verdwijnt dan
func _fall_down() -> void:
	figure.fall()
	Sound.play("fall")
	Sound.play("groan", voice_pitch())
	if battle.cage:
		battle.cage.excite()
	name_label.hide()
	hp_bar.hide()
	$Body/HpBack.hide()
	if battle.knockout > 0:
		return   # knock-out: blijft op de mat liggen
	if battle.skipped:
		return   # wordt samen met het gevecht opgeruimd
	battle.blood.pool(shown_feet() + figure.fallen_middle() * scale)
	var tween := create_tween()
	if battle.effects:
		tween.tween_interval(LAND_TIME)
		tween.tween_callback(func(): battle.effects.land(shown_feet() + figure.fallen_middle() * scale, scale.x))
	tween.tween_interval(1.4 - LAND_TIME if battle.effects else 1.4)
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)

func celebrate() -> void:
	if in_bed:
		return
	move = null
	held_by = null
	_down_left = 0
	figure.modulate = Color.WHITE
	_calm_down()
	figure.cheer()

# ---------- Wat er te zien is ----------

# Deze functies veranderen niets aan het verloop van het gevecht. BattleReplay roept ze ook aan.

func show_punch() -> void:
	battle.note(BattleRecording.Event.PUNCH, [number])
	figure.punch()

func show_dodge() -> void:
	battle.note(BattleRecording.Event.DODGE, [number])
	figure.dodge()
	Sound.play("swing")

## Een beweging uit FightStyle, met zijn gezicht naar links (-1) of rechts (1). "" breekt hem af.
func show_anim(anim: String, side: float) -> void:
	battle.note(BattleRecording.Event.MOVE, [number, anim, side])
	figure.look_towards(side * 100)
	figure.play(anim)

func show_down(time: float, was_lying: bool) -> void:
	battle.note(BattleRecording.Event.DOWN, [number, time, was_lying])
	figure.lie_down(time, was_lying)

func show_stumble() -> void:
	battle.note(BattleRecording.Event.STUMBLE, [number])
	figure.take_hit()

## Er kwam een klap aan, dit is wat er over is. zone is waar hij raakte, als het van een vechtstijl was.
func show_health(health: int, zone := "") -> void:
	battle.note(BattleRecording.Event.HEALTH, [number, health, zone])
	if battle.effects and health < member.health:
		var place := shown_feet() + Vector2(figure.facing * 7, -HIT_HEIGHTS.get(zone, HEAD_HIT)) * scale * figure.scale
		battle.effects.hit(place, -figure.facing, member.health - health, gang.color.lightened(0.25), scale.x * figure.scale.x)
	member.health = health
	_update_hp()
	if is_alive:
		figure.take_hit(zone)
	else:
		_fall_down()

func show_blood(direction: Vector2, part: float) -> void:
	battle.note(BattleRecording.Event.BLEED, [number, direction, part])
	if not battle.skipped:
		battle.blood.splash(shown_feet(), direction, part)

## Er kwam een level of aura bij
func show_growth() -> void:
	battle.note(BattleRecording.Event.GROW, [number, member.level, member.max_health, member.health, member.aura])
	_update_name()
	_update_hp()

## Ligt op bed of niet meer. De opname leest dit elke keer opnieuw, zie BattleRecording.
func show_in_bed(on: bool) -> void:
	if on == in_bed:
		return
	in_bed = on
	figure.in_bed = on
	_size_figure()
	if not on:
		return
	var look := battle.bed_look(feet())
	if not look.is_empty():
		figure.lie_like(look.head, (look.middle - position - figure.position * scale) / (scale * figure.scale), look.blanket)

func show_held(type: String) -> void:
	battle.note(BattleRecording.Event.HOLD, [number, type])
	figure.held = type

func show_rage(step_nr: int) -> void:
	battle.note(BattleRecording.Event.RAGE, [number, step_nr])
	if step_nr > 0:
		_show_flame(step_nr, false)
	elif not _flame.revenge:
		_flame.hide()

func show_revenge(on: bool) -> void:
	battle.note(BattleRecording.Event.REVENGE, [number, on])
	if on:
		_show_flame(REVENGE_FLAME, true)
	elif _flame.revenge:
		_flame.hide()

func _show_flame(height: int, for_revenge: bool) -> void:
	_flame.burn(height, RAGE_SHOWN, for_revenge)
	if not battle.skipped:
		_flame.pop(height, HEAD_HEIGHT * figure.scale.y)

func _update_hp() -> void:
	var ratio := member.health_ratio()
	hp_bar.size.x = BAR_WIDTH * ratio
	hp_bar.color = Color.RED.lerp(Color.GREEN, ratio)
