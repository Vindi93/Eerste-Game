class_name CustomBattle
extends Battle

## Een gevecht dat de speler zelf instelt, met twee tot vier bendes die allemaal tegen elkaar vechten.
## Het verloopt net als een gewoon gevecht. Zijn er nog twee bendes over, dan gelden ook de tactieken
## van een gewoon gevecht: die twee zijn dan attacker_gang en defender_gang.

## stopped = de speler brak het gevecht af, dan is er geen winnaar
signal fight_finished(winner: FightSide, stopped: bool)

const MAX_TIME := 600.0        # duurt het langer, dan wint wie de meeste levenspunten over heeft
# Waar de bendes beginnen, als deel van de vloer: eerst langs de lange kant, dan langs de korte
const CORNERS := {
	2: [Vector2(0.14, 0.5), Vector2(0.86, 0.5)],
	3: [Vector2(0.14, 0.15), Vector2(0.14, 0.85), Vector2(0.86, 0.5)],
	4: [Vector2(0.14, 0.15), Vector2(0.14, 0.85), Vector2(0.86, 0.15), Vector2(0.86, 0.85)],
}

var sides: Array[FightSide] = []
var things := FightSetup.Things.NORMAL
var time := 0.0
var _raid := false
var _in_play: Array[FightSide] = []   # wie er nog mensen heeft staan
var _corner_of := {}                  # bende -> de kant op waar haar hoek ligt, vanaf het midden
var _careful := {}                    # bendes die voorzichtig vechten zolang er meer dan twee zijn
var _somebody_out := false
var _counters := {}                   # bende -> haar vakje boven in beeld

## In een raid valt de eerste bende de tweede aan, zoals op de kaart. Anders begint elke bende in een eigen hoek.
func start_fight(fighting: Array[FightSide], place: String, raid := false) -> void:
	sides = fighting
	_in_play = sides.duplicate()
	_raid = raid and sides.size() == 2 and place != Building.FIGHT_CLUB
	var others: Array[GangMember] = []
	for side in sides:
		perks[side.gang] = side.perks
		if side != sides[0]:
			others.append_array(side.members)
	start_battle(sides[0].gang, sides[1].gang, sides[0].members, others, 0.0, place)
	recording = null   # deze gevechten worden niet bewaard
	if skipped:
		return
	_add_counters()
	for entry in [["Skip", _skip], ["Stop", _stop]]:
		_speed_bar.add_child(_make_text_button(entry[0], entry[1]))
		_speed_bar.move_child(_speed_bar.get_child(-1), 0)
	_place_speed_bar()

func names_shown() -> String:
	return FightNames.custom_fights

func _title_text() -> String:
	if sides.size() > 2:
		return "%d gangs, one winner" % sides.size()
	return "%s  %s  %s" % [sides[0].gang.gang_name, "raid" if _raid else "vs", sides[1].gang.gang_name]

func _make_text_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(84, SPEED_BUTTON.y)
	button.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _button_style(false))
	button.pressed.connect(action)
	return button

## Rekent de rest van het gevecht uit zonder het te laten zien
func _skip() -> void:
	skipped = true
	hide()
	Engine.time_scale = 1.0
	Sound.ambience("")

func _stop() -> void:
	if _finished:
		return
	_finished = true
	Sound.ambience("")
	fight_finished.emit(null, true)
	queue_free()

# ---------- Beginplekken ----------

func _spawn_in_cage(_gang: Gang, _members: Array[GangMember], is_attacker: bool) -> void:
	if not is_attacker:
		return   # iedereen staat er al
	var spots: Array[Vector2] = []
	var gap := Room.CELL * _unit_scale
	for y in range(int(cage.rect.size.y / gap)):
		for x in range(int(cage.rect.size.x / gap)):
			var spot := cage.rect.position + Vector2(x + 0.5, y + 0.5) * gap
			if cage.has_point(spot):
				spots.append(spot)
	_spawn_in_corners(spots, cage.rect)

func _spawn_outside(field: Outside) -> void:
	if _raid:
		super(field)
	else:
		_spawn_in_corners(room.free_spots(), room.floor_rect)

func _spawn_in_room() -> void:
	if _raid:
		super()
	else:
		_spawn_in_corners(room.free_spots(), room.floor_rect)

func _spawn_in_corners(spots: Array[Vector2], area: Rect2) -> void:
	alarm = true
	_is_prepared = false
	var corners: Array = CORNERS[sides.size()].map(func(at: Vector2):
		return area.position + area.size * (at if area.size.x > area.size.y else Vector2(at.y, at.x)))
	corners.shuffle()   # niet elke hoek is even gunstig
	var closest := {}   # hoek -> de plekken die daar het dichtst bij liggen
	for corner in corners:
		closest[corner] = [] as Array[Vector2]
	for spot in spots:
		closest[corners.reduce(func(a, b): return b if spot.distance_squared_to(b) < spot.distance_squared_to(a) else a)].append(spot)
	var middle := area.get_center()
	for i in range(sides.size()):
		var side := sides[i]
		var own: Array[Vector2] = closest[corners[i]]
		if own.size() < side.members.size():
			own = spots
		_corner_of[side.gang] = middle.direction_to(corners[i])
		var places := Room.pick_around(own, corners[i], side.members.size(), _unit_scale)
		# De hoogste rangen staan achteraan
		places.sort_custom(func(a, b): return a.distance_squared_to(middle) > b.distance_squared_to(middle))
		var members := _by_rank(side.members)
		for m in range(members.size()):
			_spawn_unit(members[m], side.gang, keep_inside(places[m] - Vector2(0, Figure.FEET * _unit_scale)) if cage
				else places[m] - Vector2(0, Figure.FEET * _unit_scale))

## Met meer bendes door elkaar zie je aan de kleur van de naam wie bij wie hoort
func _spawn_unit(member: GangMember, gang: Gang, place: Vector2) -> Unit:
	var unit := super(member, gang, place)
	unit.name_label.add_theme_color_override("font_color", gang.color.lightened(0.35))
	return unit

func _scatter_props(place: String) -> void:
	if things == FightSetup.Things.NONE:
		return
	super(place)
	if things == FightSetup.Things.LOTS:
		var kinds: Array = Prop.PLACES[place]
		for i in range(_attackers.size() + _defenders.size()):
			drop_prop(Prop.new(kinds.pick_random()), room.random_spot())

# ---------- Verloop ----------

func damage_factor(gang: Gang) -> float:
	return super(gang) if _raid else 1.0

func xp_factor(gang: Gang) -> float:
	var own := side_of(gang).members.size()
	return GangMember.xp_factor(own, _start_levels.size() - own, knockout == 0)

func side_of(gang: Gang) -> FightSide:
	for side in sides:
		if side.gang == gang:
			return side
	return null

func home_direction(gang: Gang) -> Vector2:
	return super(gang) if _raid else _corner_of[gang]

func call_for_revenge(fallen: Unit) -> void:
	_somebody_out = true
	super(fallen)

func _step(delta: float) -> void:
	time += delta
	if _somebody_out:
		_somebody_out = false
		_count_sides()
	super(delta)

func _is_decided() -> bool:
	if time > MAX_TIME:
		return true
	var left := 0
	for side in sides:
		if _anyone_left(side.members):
			left += 1
	return left < 2

func _count_sides() -> void:
	_update_counters()
	var left := _in_play.filter(func(side): return _anyone_left(side.members))
	if left.size() == _in_play.size() or left.size() < 2:
		return
	for side in _in_play:
		if side not in left:
			_careful.erase(side.gang)
			show_tactic("%s are out!" % side.gang.gang_name, side.gang.color.lightened(0.45))
	_in_play.assign(left)
	if left.size() == 2:
		# Vanaf nu is het een gewoon gevecht
		_careful.clear()
		attacker_gang = left[0].gang
		defender_gang = left[1].gang
		_attackers = _survivors(left[0].members)
		_defenders = _survivors(left[1].members)

func is_holding(gang: Gang) -> bool:
	return super(gang) or _careful.has(gang)

## Met meer dan twee bendes omsingelt niemand een ander, want dan staat hij zelf met zijn rug naar de
## derde. Wel vecht een bende voorzichtig zolang er een veel grotere is.
func _update_tactics() -> void:
	if _in_play.size() <= 2:
		super()
		return
	var numbers := {}
	for side in _in_play:
		numbers[side.gang] = 0
	for u in units:
		numbers[u.gang] += 1
	var most: int = numbers.values().max()
	for gang: Gang in numbers:
		var ratio := float(numbers[gang]) / most
		if ratio > CHARGE_ABOVE:
			_careful.erase(gang)
		elif ratio <= HOLD_BELOW and not _careful.has(gang):
			_careful[gang] = true
			show_tactic("Outnumbered! %s: watch out!" % gang.gang_name, gang.color.lightened(0.45))

# ---------- De stand boven in beeld ----------

func _add_counters() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.position = Vector2(0, 80)
	bar.size.x = screen.x
	bar.z_index = 3
	add_child(bar)
	for side in sides:
		var label := ListScreen.make_label("", 22 if sides.size() < 4 else 20)
		var style := StyleBoxFlat.new()
		style.bg_color = side.gang.color.darkened(0.45)
		style.border_color = side.gang.color
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 10
		style.content_margin_right = 10
		label.add_theme_stylebox_override("normal", style)
		bar.add_child(label)
		_counters[side.gang] = label
	_tactic_label.position.y = 118
	_update_counters()

func _update_counters() -> void:
	for side in sides:
		if _counters.has(side.gang):
			var left := _survivors(side.members).size()
			var short := GangType.short_title(side.gang.type)
			var title := short if short != "" and side.gang.gang_name == GangType.title(side.gang.type) else side.gang.gang_name
			_counters[side.gang].text = "%s: %d" % [title, left]
			_counters[side.gang].modulate.a = 1.0 if left > 0 else 0.4

# ---------- Einde ----------

func _end_battle() -> void:
	_finished = true
	Engine.time_scale = 1.0
	_speed_bar.hide()
	_update_counters()
	for side in sides:
		side.standing = _survivors(side.members)
		for m in side.members:
			side.damage[m] = _damage_dealt.get(m, 0)
			side.kills[m] = killers.values().count(m)
	var winner := _pick_winner()
	for side in sides:   # wie doorgaat in een toernooi, heeft iets geleerd
		for m in side.standing:
			m.finish_fight(_damage_dealt.get(m, 0), _damage_taken.get(m, 0), xp_factor(side.gang))
	if skipped:
		Sound.skipping = false
		fight_finished.emit(winner, false)
		queue_free()
		return
	if cage:
		Sound.play("bell_end")
		Sound.play("cheer")
	Sound.music("")
	Sound.play("win")
	_title.text = "Winner: " + winner.gang.gang_name
	_tactic_label.hide()
	for u in units:
		if u.is_alive and u.gang == winner.gang:
			u.celebrate()
	await get_tree().create_timer(2.5).timeout
	Sound.ambience("")
	fight_finished.emit(winner, false)
	queue_free()

## Wie er nog staat. Vielen de laatsten tegelijk of duurde het te lang, dan telt wat ze over hebben of deden.
func _pick_winner() -> FightSide:
	var left := func(side: FightSide) -> int: return side.standing.reduce(func(sum, m): return sum + m.health, 0)
	return sides.reduce(func(a, b):
		var first: int = left.call(a)
		var second: int = left.call(b)
		return b if second > first or (second == first and b.total_damage() > a.total_damage()) else a)
