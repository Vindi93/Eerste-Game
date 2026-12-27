class_name BattleReplay
extends Battle

## Laat een BattleRecording zien. De arena, de figuurtjes en de effecten zijn die van een gewoon
## gevecht, maar niemand denkt of vecht: alles volgt de opname.

## again: de speler wil de opname nog een keer zien, vanaf het begin
signal closed(again: bool)

const END_TIME := 4.0          # zo lang blijft de uitslag staan
const MOST_AT_ONCE := 0.25     # hapert een telefoon, dan gaat de opname niet verder vooruit dan dit

var _recording: BattleRecording
var _fighters: Array[Unit] = []   # op Unit.number. Wie gevallen is, kan al zijn opgeruimd
var _lying := {}               # Prop.number -> voorwerp op de grond
var _clock := 0.0
var _frame := 0
var _next_event := 0
var _end_wait := END_TIME
var _pause_button: Button

func start_replay(from: BattleRecording) -> void:
	_recording = from
	var stage := from.stage
	screen = stage.screen
	_cover = stage.cover
	knockout = stage.knockout
	attacker_gang = _gang_from(stage.gangs[0])
	defender_gang = _gang_from(stage.gangs[1])
	for fighter in from.fighters:
		(_attackers if fighter.attacks else _defenders).append(GangMember.from_save_data(fighter.member))

	_fit_to_screen()
	_build_arena(stage.place)
	_pause_button = _make_button("Pause", 100, _toggle_pause)
	for button in [_pause_button, _make_button("Restart", 116, _close.bind(true)), _make_button("Stop", 84, _close)]:
		_speed_bar.add_child(button)
		_speed_bar.move_child(button, 0)
	_speed_bar.process_mode = Node.PROCESS_MODE_ALWAYS   # de knoppen werken ook als de rest stilstaat
	_place_speed_bar()
	if stage.place == Building.FIGHT_CLUB:
		_add_cage()
	_unit_scale = stage.scale
	_add_floor_layers()
	_ground.road = stage.road
	for piece in from.furniture:
		_pieces.append(Furniture.restore(piece, _unit_scale))
	_place_furniture()

	var next := {true: 0, false: 0}
	for i in range(from.fighters.size()):
		var attacks: bool = from.fighters[i].attacks
		var member := (_attackers if attacks else _defenders)[next[attacks]]
		next[attacks] += 1
		_fighters.append(_spawn_unit(member, attacker_gang if attacks else defender_gang, from.place_at(0, i)))
	_show_frame()
	Engine.time_scale = speed * PACE
	_start_sound()

static func _gang_from(data: Dictionary) -> Gang:
	var gang := Gang.new()
	gang.gang_name = data.name
	gang.type = data.type
	gang.color = data.color
	return gang

## De opname kan op een ander scherm gemaakt zijn. Dan past het beeld zich aan, met zwarte randen.
func _fit_to_screen() -> void:
	var now := get_viewport_rect().size
	var by := minf(now.x / screen.x, now.y / screen.y)
	scale = Vector2.ONE * by
	position = (now - screen * by) / 2
	var bar := position / by + Vector2.ONE
	for rect: Rect2 in [Rect2(-bar.x, 0, bar.x, screen.y), Rect2(screen.x, 0, bar.x, screen.y),
			Rect2(0, -bar.y, screen.x, bar.y), Rect2(0, screen.y, screen.x, bar.y)]:
		if rect.size.x <= 2 or rect.size.y <= 2:
			continue
		var edge := ColorRect.new()
		edge.color = Color.BLACK
		edge.position = rect.position
		edge.size = rect.size
		edge.z_index = 10
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(edge)

func _make_button(text: String, width: float, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, SPEED_BUTTON.y)
	button.add_theme_font_size_override("font_size", 26)
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _button_style(false))
	button.pressed.connect(action)
	return button

## Zet alles in de arena stil, of laat het weer verder gaan
func _toggle_pause() -> void:
	var pausing := process_mode != Node.PROCESS_MODE_DISABLED
	process_mode = Node.PROCESS_MODE_DISABLED if pausing else Node.PROCESS_MODE_INHERIT
	_pause_button.text = "Play" if pausing else "Pause"

func _close(again := false) -> void:
	if is_queued_for_deletion():
		return
	if not again:
		Sound.ambience("")
		Sound.music("city")
	get_parent().remove_child(self)   # meteen, anders zet dit einde de snelheid van een nieuwe herhaling terug
	closed.emit(again)
	queue_free()

# ---------- Afspelen ----------

func _process(delta: float) -> void:
	if _finished:
		_end_wait -= delta
		if _end_wait <= 0:
			_close()
		return
	_clock += minf(delta, MOST_AT_ONCE)   # delta is al versneld
	while _next_event < _recording.events.size() and _recording.events[_next_event][0] <= _clock:
		var entry: Array = _recording.events[_next_event]
		_next_event += 1
		_perform(entry[1], entry[2])
	_show_frame()
	if _clock >= _recording.length:
		_show_end()

## Zet iedereen waar hij nu hoort, tussen twee opgeschreven plekken in
func _show_frame() -> void:
	var times := _recording.times
	while _frame < times.size() - 2 and times[_frame + 1] <= _clock:
		_frame += 1
	var after := mini(_frame + 1, times.size() - 1)
	var part := 1.0 if after == _frame else clampf(inverse_lerp(times[_frame], times[after], _clock), 0, 1)
	for i in range(_fighters.size()):
		if not is_instance_valid(_fighters[i]):
			continue
		var unit := _fighters[i]
		var flags := _recording.flags_at(_frame, i)
		if not unit.is_alive or not flags & BattleRecording.PRESENT:
			continue
		var place := _recording.place_at(_frame, i)
		if _recording.flags_at(after, i) & BattleRecording.PRESENT:
			place = place.lerp(_recording.place_at(after, i), part)
		unit.position = place
		unit.follow_ground(get_process_delta_time())
		unit.show_in_bed(flags & BattleRecording.IN_BED != 0)
		unit.figure.walking = flags & BattleRecording.WALKING != 0
		unit.figure.guard = flags & BattleRecording.GUARD != 0
		unit.figure.look_towards(-100.0 if flags & BattleRecording.LEFT else 100.0)

func _perform(event: int, values: Array) -> void:
	const Event = BattleRecording.Event
	match event:
		Event.DROP:
			var prop := Prop.new(values[1])
			drop_prop(prop, values[2])
			_lying[values[0]] = prop
			return
		Event.TAKE:
			if _lying.has(values[0]):
				_lying[values[0]].queue_free()
				_lying.erase(values[0])
			return
		Event.UNSTOCK:
			_use_up(_pieces[values[0]], values[1], values[2])
			return
		Event.THROW:
			if is_instance_valid(_fighters[values[1]]) and is_instance_valid(_fighters[values[2]]):
				var prop := Prop.new(values[0])
				fly_prop(prop, _fighters[values[1]].position, _fighters[values[2]], func(_landing): prop.queue_free())
			return
		Event.BREAK:
			show_break(values[0], values[1])
			return
		Event.TACTIC:
			show_tactic(values[0], values[1])
			return
		Event.HIT_SOUND:
			play_hit(values[0])
			return
		Event.SOUND:
			play_sound(values[0], values[1])
			return
	# De rest gaat over een personage
	if not is_instance_valid(_fighters[values[0]]):
		return
	var unit := _fighters[values[0]]
	match event:
		Event.PUNCH: unit.show_punch()
		Event.DODGE: unit.show_dodge()
		Event.STUMBLE: unit.show_stumble()
		Event.HEALTH: unit.show_health(values[1])
		Event.BLEED: unit.show_blood(values[1], values[2])
		Event.GROW:
			unit.member.level = values[1]
			unit.member.max_health = values[2]
			unit.member.health = values[3]
			unit.member.aura = values[4]
			unit.show_growth()
		Event.HOLD: unit.show_held(values[1])
		Event.RAGE: unit.show_rage(values[1])
		Event.REVENGE: unit.show_revenge(values[1])
		Event.TEXT:
			if values[2] == Color.WHITE:   # oude opnames hebben ook nog gekleurde meldingen over rage en levels
				unit.show_text(values[1], values[2], values[3])

func _show_end() -> void:
	_finished = true
	Engine.time_scale = 1.0
	var stage := _recording.stage
	var winner := attacker_gang if stage.attacker_won else defender_gang
	_title.text = "Winner: " + winner.gang_name
	for unit in _fighters:
		if is_instance_valid(unit) and unit.is_alive:
			unit.show_rage(0)
			unit.celebrate()
	if cage:
		play_sound("bell_end")
		play_sound("cheer")
	if _cover_label:
		_cover_label.hide()
	_tactic_label.position.y = 82
	var standing := _survivors(_attackers if stage.attacker_won else _defenders).size()
	show_tactic("%d of their %d still standing" % [standing, (_attackers if stage.attacker_won else _defenders).size()], Color("ffd76a"))
