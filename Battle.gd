extends Node2D
class_name Battle

## Gevecht tussen twee bendes. De kaart maakt dit gevecht aan, wacht op
## battle_finished en verwerkt dan zelf de uitslag. Het gevecht ruimt zichzelf op.

## attacker_remaining en defender_remaining zijn de personages die het overleefden.
## Hun levenspunten zijn tijdens het gevecht al bijgewerkt.
signal battle_finished(winner: Gang, attacker_remaining: Array[GangMember], defender_remaining: Array[GangMember])

const TOP := 180.0             # ruimte voor de titel
const BOTTOM := 160.0          # ruimte voor de snelheidsknoppen
const CELL := Vector2(66, 90)  # ruimte per eenheid in de beginopstelling

# Een bende die ver in de minderheid is, houdt samen de linie vast in plaats van aan te vallen
const HOLD_BELOW := 0.6        # vanaf zo weinig mensen vergeleken met de vijand...
const CHARGE_ABOVE := 0.85     # ...tot het weer bijna gelijk is
const TACTICS_TIME := 0.5
const MAX_PROP_PAIRS := 7
const THROW_SPEED := 700.0
const SHOUT_PAUSE := 0.7       # niet te veel geroep door elkaar

const SPEEDS: Array[int] = [1, 2, 4]
const SPEED_BUTTON := Vector2(68, 64)
# Het gevecht rekent in kleine stapjes. Zo verandert versnellen of een trage telefoon niets
# aan het verloop, en schiet niemand in één keer ergens doorheen.
const MAX_STEP := 0.02
const MAX_STEPS := 12          # per beeld. Haalt een telefoon dat niet, dan gaat het gevecht trager

static var speed := 1          # blijft staan voor het volgende gevecht

var attacker_gang: Gang
var defender_gang: Gang
var units: Array[Unit] = []   # iedereen die nog leeft
var _attackers: Array[GangMember] = []
var _defenders: Array[GangMember] = []
var _start_levels: Dictionary = {}   # personage -> level aan het begin van het gevecht
var _start_reputations: Dictionary = {}   # personage -> aanzien aan het begin
var _finished := false
var _cover := 0.0            # zoveel minder schade krijgen de verdedigers (0.25 = een kwart minder)
var _cover_label: Label
var _title: Label
var _speed_bar: HBoxContainer
var _tactic_label: Label
var _holding: Gang = null    # de bende die de linie vasthoudt
var _leader: Unit = null     # bij wie de linie zich verzamelt
var _rally := Vector2.ZERO   # de plek waar dat gebeurt
var _line_radius := 0.0
var _tactics_wait := 0.0
var _shout_wait := 0.0
var _unit_scale := 1.0
var props: Array[Prop] = []   # voorwerpen die nog op de grond liggen

var unit_scene = preload("res://Unit.tscn")

func start_battle(attacker: Gang, defender: Gang, attackers: Array[GangMember], defenders: Array[GangMember], cover := 0.0, place := "") -> void:
	_cover = cover
	attacker_gang = attacker
	defender_gang = defender
	_attackers = attackers
	_defenders = defenders
	for m in attackers + defenders:
		_start_levels[m] = m.level
		_start_reputations[m] = m.reputation

	var screen := get_viewport_rect().size

	add_child(BattleGround.new(screen, TOP - 70, place))
	y_sort_enabled = true   # wie lager op het scherm staat, staat vooraan

	_title = Label.new()
	_title.text = attacker.gang_name + "  vs  " + defender.gang_name
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(screen.x, 60)
	_title.position = Vector2(0, 30)
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 8)
	add_child(_title)

	if _cover > 0:
		_cover_label = _make_summary_label("The villa protects the %s: %d%% less damage" % [
			defender.gang_name, roundi(_cover * 100)], Color("ffd76a"))
		_cover_label.position = Vector2(20, 82)
		_cover_label.size.x = screen.x - 40
		add_child(_cover_label)

	_tactic_label = _make_summary_label("", Color.WHITE)
	_tactic_label.position = Vector2(20, 114 if _cover > 0 else 82)
	_tactic_label.size.x = screen.x - 40
	add_child(_tactic_label)

	_add_speed_bar()
	Engine.time_scale = speed   # animaties en vliegende voorwerpen gaan zo even snel mee

	_unit_scale = _fitting_scale(maxi(attackers.size(), defenders.size()))
	_spawn_side(attacker, attackers, true, _unit_scale)
	_spawn_side(defender, defenders, false, _unit_scale)
	# Wie eerder in de lijst staat, beweegt net iets eerder. Door elkaar is dat eerlijk voor beide kanten.
	units.shuffle()
	for unit in units:
		move_child(unit, -1)
	_scatter_props(place)

	print("Battle started: ", attacker.gang_name, " vs ", defender.gang_name)

func _rows(unit_scale: float) -> int:
	return maxi(1, int((get_viewport_rect().size.y - TOP - BOTTOM) / (CELL.y * unit_scale)))

func _fitting_scale(biggest_side: int) -> float:
	# Kleine groepen staan groot in beeld. Bij grote groepen worden de eenheden kleiner, zodat elke kant op zijn eigen helft past
	var unit_scale := 1.5
	while unit_scale > 0.3:
		var columns := ceilf(float(biggest_side) / _rows(unit_scale))
		if columns * CELL.x * unit_scale <= get_viewport_rect().size.x * 0.4:
			break
		unit_scale -= 0.05
	return unit_scale

func _spawn_side(gang: Gang, members: Array[GangMember], is_attacker: bool, unit_scale: float) -> void:
	# Eenheden in kolommen zetten, de eerste kolom staat het dichtst bij de rand
	var cell := CELL * unit_scale
	var per_column := _rows(unit_scale)
	for i in range(members.size()):
		var x := cell.x * (i / per_column + 0.6)
		if not is_attacker:
			x = get_viewport_rect().size.x - x
		var unit: Unit = unit_scene.instantiate()
		unit.position = Vector2(x, TOP + cell.y * (i % per_column + 0.5))
		unit.scale = Vector2.ONE * unit_scale
		add_child(unit)                  # eerst toevoegen
		unit.setup(members[i], gang, self)   # daarna setup
		units.append(unit)

## Welk deel van de schade bij deze bende aankomt
func damage_factor(gang: Gang) -> float:
	return 1.0 - _cover if gang == defender_gang else 1.0

## In grote gevechten bewegen de figuurtjes in minder tekeningen per seconde (24 tot 12),
## zodat het op een telefoon soepel blijft lopen
func figure_frame_time() -> float:
	var count := clampf(_attackers.size() + _defenders.size(), 10, 30)
	return 1.0 / remap(count, 10, 30, 24, 12)

## Houdt een eenheid binnen het scherm
func keep_inside(pos: Vector2) -> Vector2:
	var screen := get_viewport_rect().size
	return pos.clamp(Vector2(30, TOP), Vector2(screen.x - 30, screen.y - BOTTOM))

# ---------- Snelheid ----------

func _add_speed_bar() -> void:
	_speed_bar = HBoxContainer.new()
	_speed_bar.add_theme_constant_override("separation", 6)
	_speed_bar.z_index = 3
	var group := ButtonGroup.new()
	for value in SPEEDS:
		var button := Button.new()
		button.text = "%dx" % value
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = value == speed
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = SPEED_BUTTON
		button.add_theme_font_size_override("font_size", 26)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var chosen: bool = state.ends_with("pressed")
			var style := StyleBoxFlat.new()
			style.bg_color = Color("ffd76a") if chosen else Color("2b2838")
			style.border_color = Figure.INK
			style.set_border_width_all(3)
			style.set_corner_radius_all(12)
			button.add_theme_stylebox_override(state, style)
			button.add_theme_color_override("font_%scolor" % ("" if state == "normal" else state + "_"), Figure.INK if chosen else Color.WHITE)
		button.pressed.connect(_set_speed.bind(value))
		_speed_bar.add_child(button)
	add_child(_speed_bar)
	var screen := get_viewport_rect().size
	var bar := _speed_bar.get_combined_minimum_size()
	_speed_bar.position = screen - bar - Vector2(8, 10)   # in de hoek, het midden blijft vrij

func _set_speed(value: int) -> void:
	speed = value
	Engine.time_scale = value

func _exit_tree() -> void:
	Engine.time_scale = 1.0   # de kaart loopt altijd op gewone snelheid

# ---------- Voorwerpen ----------

## Voorwerpen die bij de plek passen, in spiegelbeeld zodat beide kanten er evenveel aan hebben
func _scatter_props(place: String) -> void:
	var pairs := clampi((_attackers.size() + _defenders.size()) / 8, 1, MAX_PROP_PAIRS)
	var screen := get_viewport_rect().size
	var kinds: Array = Prop.PLACES[place]
	var first := randi()
	for i in range(pairs):
		var type: String = kinds[(first + i) % kinds.size()]
		var x := screen.x * randf_range(0.27, 0.42)
		var y := lerpf(TOP + 20, screen.y - BOTTOM, (i + randf_range(0.2, 0.8)) / pairs)
		if pairs <= 2:
			y = lerpf(TOP, y, 0.5)   # kleine groepen staan bovenaan
		drop_prop(Prop.new(type), Vector2(x, y))
		drop_prop(Prop.new(type), Vector2(screen.x - x, y))

func drop_prop(prop: Prop, place: Vector2) -> void:
	prop.position = place
	prop.scale = Vector2.ONE * _unit_scale
	prop.claimed_by = null
	add_child(prop)
	props.append(prop)

## Haalt een voorwerp van de grond. Wie het pakt, bewaart het zelf.
func take_prop(prop: Prop) -> void:
	props.erase(prop)
	remove_child(prop)

## Laat een voorwerp met een boog van hand naar hand vliegen
func throw_prop(prop: Prop, from: Unit, target: Unit) -> void:
	add_child(prop)
	prop.scale = Vector2.ONE * _unit_scale
	prop.z_index = 2
	var start := from.position
	var flight := clampf(start.distance_to(target.position) / THROW_SPEED, 0.15, 0.8)
	var tween := prop.create_tween()
	tween.tween_method(func(f: float):
		if is_instance_valid(target):
			var place := start.lerp(target.position, f)
			prop.position = place + Vector2(0, -sin(f * PI) * 50 * _unit_scale)
		prop.rotation = f * TAU * 1.5, 0.0, 1.0, flight)
	tween.tween_callback(func():
		prop.queue_free()
		if is_instance_valid(from) and is_instance_valid(target) and target.is_alive and not _finished:
			from.hit_with_throw(target, Prop.INFO[prop.type].throw, start))

# ---------- Tactiek ----------

func is_holding(gang: Gang) -> bool:
	return gang == _holding

## De leider blijft altijd bij de linie, ook als hij Reckless is
func is_leader(unit: Unit) -> bool:
	return unit == _leader

func rally_point() -> Vector2:
	return _rally

func line_radius() -> float:
	return _line_radius

## Aan welke kant van het scherm deze bende begon: -1 is links, 1 is rechts
func home_direction(gang: Gang) -> float:
	return -1.0 if gang == attacker_gang else 1.0

func may_shout() -> bool:
	if _shout_wait > 0:
		return false
	_shout_wait = SHOUT_PAUSE
	return true

func _update_tactics() -> void:
	var sides := {attacker_gang: 0, defender_gang: 0}
	for u in units:
		sides[u.gang] += 1
	var smallest := attacker_gang if sides[attacker_gang] < sides[defender_gang] else defender_gang
	var biggest := defender_gang if smallest == attacker_gang else attacker_gang
	var ratio: float = float(sides[smallest]) / sides[biggest]
	if _holding != null and (_holding != smallest or ratio > CHARGE_ABOVE):
		_holding = null
		_tactic_label.text = ""
	if _holding == null and ratio <= HOLD_BELOW:
		_holding = smallest
		_tactic_label.text = "Outnumbered! %s: hold the line!" % smallest.gang_name
		_tactic_label.add_theme_color_override("font_color", smallest.color.lightened(0.45))
		_choose_rally_point()
	if _holding != null:
		_line_radius = 26.0 * _unit_scale * sqrt(sides[_holding])

## Verzamelen bij de Don of anders bij wie de meeste aura heeft, een stuk naar de eigen kant toe
func _choose_rally_point() -> void:
	_leader = null
	for u in units:
		if u.gang == _holding and (_leader == null or u.member.is_don or (not _leader.member.is_don and u.member.aura > _leader.member.aura)):
			_leader = u
	var width := get_viewport_rect().size.x
	var home := width * (0.5 + home_direction(_holding) * 0.32)
	_rally = keep_inside(Vector2(lerpf(_leader.position.x, home, 0.6), _leader.position.y))
	_leader.shout("Hold the line!")

func _process(delta: float) -> void:
	delta = minf(delta, MAX_STEP * MAX_STEPS)   # delta is al versneld
	var steps := ceili(delta / MAX_STEP)
	for i in range(steps):
		if _finished:
			return
		_step(delta / steps)

func _step(delta: float) -> void:
	_shout_wait -= delta
	_tactics_wait -= delta
	units = units.filter(func(u): return is_instance_valid(u) and u.is_alive)
	if _survivors(_attackers).is_empty() or _survivors(_defenders).is_empty():
		_end_battle()
		return
	if _tactics_wait <= 0:
		_tactics_wait = TACTICS_TIME
		_update_tactics()
	for unit in units:
		unit.step(delta)

func _survivors(members: Array[GangMember]) -> Array[GangMember]:
	return members.filter(func(m): return m.health > 0)

func _end_battle() -> void:
	_finished = true   # zorgt dat het einde maar één keer gebeurt
	Engine.time_scale = 1.0   # de uitslag moet leesbaar blijven
	_speed_bar.hide()
	var att_rem := _survivors(_attackers)
	var def_rem := _survivors(_defenders)
	var winner := attacker_gang if not att_rem.is_empty() else defender_gang

	print("Winner: ", winner.gang_name)
	_title.text = "Winner: " + winner.gang_name

	# Overgebleven eenheden laten stoppen met vechten en juichen
	for u in units:
		u.celebrate()

	if _cover_label:
		_cover_label.hide()   # hier komt de samenvatting
	_tactic_label.hide()
	var has_news := _show_summary()
	await get_tree().create_timer(3.0 if has_news else 1.5).timeout
	battle_finished.emit(winner, att_rem, def_rem)
	queue_free()

## Laat zien wie de speler voorgoed kwijt is en wie er een level steeg.
## Geeft terug of er iets te melden was.
func _show_summary() -> bool:
	if not attacker_gang.is_player and not defender_gang.is_player:
		return false
	var own := _attackers if attacker_gang.is_player else _defenders
	var fallen := own.filter(func(m): return m.health <= 0)
	var risen := _survivors(own).filter(func(m): return m.level > _start_levels[m])

	var box := VBoxContainer.new()
	box.position = Vector2(20, 82)
	box.size.x = get_viewport_rect().size.x - 40
	box.z_index = 3
	add_child(box)
	if not fallen.is_empty():
		var names := fallen.map(func(m): return m.short_name)
		box.add_child(_make_summary_label("Fallen: " + ", ".join(names), Color(1, 0.6, 0.55)))
	if not risen.is_empty():
		var names := risen.map(func(m): return "%s (%d)" % [m.short_name, m.level])
		box.add_child(_make_summary_label("Leveled up: " + ", ".join(names), Color("ffd76a")))
	var famous := _survivors(own).filter(func(m): return m.reputation > _start_reputations[m])
	if not famous.is_empty():
		var names := famous.map(func(m): return "%s (%s)" % [m.short_name, m.reputation_title])
		box.add_child(_make_summary_label("New reputation: " + ", ".join(names), Color("ffd76a")))
	var enemy := defender_gang if attacker_gang.is_player else attacker_gang
	var enemies := _defenders if attacker_gang.is_player else _attackers
	if enemies.any(func(m): return m.is_don and m.health <= 0):
		box.add_child(_make_summary_label("The Don of the %s has fallen!" % enemy.gang_name, Color.WHITE))
	return box.get_child_count() > 0

func _make_summary_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label
