class_name CrewScreen
extends ListScreen

## Hier stelt de speler één bende in voor een eigen gevecht: welke gang, hoeveel mensen van elke rang,
## hun wapens, hun level en hoe gezond ze zijn.

const GRAY := Color(0.75, 0.75, 0.8)
const ROW := 66.0

var crew: FightCrew
var _on_copy: Callable
var _updates: Array[Callable] = []   # zetten de teksten goed zonder de hele lijst opnieuw te maken

## on_copy geeft deze instellingen ook aan de andere bendes
func _init(of_crew: FightCrew, screen: Vector2, on_close: Callable, on_copy: Callable) -> void:
	super("", Color.WHITE, screen, on_close)
	crew = of_crew
	_on_copy = on_copy
	close_button.text = "Done"
	_fill()

func _fill() -> void:
	_updates.clear()
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	heading.text = GangType.title(crew.type)
	heading.add_theme_color_override("font_color", _color().lightened(0.3))
	_add_gang()
	_add_size()
	_add_ranks()
	_add_strength()
	list.add_child(make_button("Give every other gang this same setup", func():
		_on_copy.call()
		_note.text = "Done. The other gangs now have the same numbers, weapons, levels and health."))
	_note = make_text("", 22, GangScreen.GOOD)
	list.add_child(_note)
	_update()

var _note: Label

func _color() -> Color:
	return GangType.INFO[crew.type].color

func _update() -> void:
	for update in _updates:
		update.call()

func _add_gang() -> void:
	var box := add_box("Gang", GangType.icon(crew.type), _color())
	var choices := []
	for type: String in GangType.INFO:
		var short := GangType.short_title(type)
		choices.append([short if short != "" else GangType.title(type), type == crew.type, true, func():
			crew.choose_gang(type)
			_fill(), GangType.INFO[type].color])
	box.add_child(make_choices(choices, 3, _color()))
	for line in GangType.strengths(crew.type).filter(_counts_in_fight):
		box.add_child(make_text("+  " + line, 20, GangScreen.GOOD))
	for line in GangType.weaknesses(crew.type).filter(_counts_in_fight):
		box.add_child(make_text("–  " + line, 20, GangScreen.BAD))

## Geld en rekruten tellen hier niet mee
func _counts_in_fight(line: String) -> bool:
	return line.begins_with("Everyone") or line.begins_with("When someone")

func _add_size() -> void:
	var box := add_box("")
	var title: Label = box.get_child(0)
	_updates.append(func(): title.text = "Fighters: %d" % crew.count())
	box.add_child(_make_slider(1, FightCrew.MAX_SIZE, crew.count, func(value): crew.resize(value)))
	var choices := []
	for mix: String in FightCrew.MIXES:
		choices.append([FightCrew.MIXES[mix].name, mix == crew.mix, true, func():
			crew.use_mix(mix, crew.count())
			_fill()])
	box.add_child(make_choices(choices, 4, _color()))

func _add_ranks() -> void:
	var box := add_box("Ranks and weapons")
	for rank in FightCrew.RANKS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var title := make_label(GangMember.RANK_NAMES[rank], 23)
		title.custom_minimum_size.x = 122
		row.add_child(title)
		var less := _make_step("−", rank, -1)
		var amount := make_label("", 28)
		amount.custom_minimum_size.x = 40
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var more := _make_step("+", rank, 1)
		for part in [less, amount, more]:
			row.add_child(part)
		row.add_child(_make_weapon_choice(crew.weapons[rank], func(weapon): crew.weapons[rank] = weapon))
		_updates.append(func():
			amount.text = str(crew.ranks[rank])
			less.disabled = not crew.can_change(rank, -1)
			more.disabled = not crew.can_change(rank, 1)
			row.modulate.a = 1.0 if crew.ranks[rank] > 0 else 0.6)
	var everyone := HBoxContainer.new()
	everyone.add_theme_constant_override("separation", 8)
	box.add_child(everyone)
	var label := make_label("Same weapon for everyone", 21, GRAY)
	label.custom_minimum_size.x = 122 + 40 + ROW * 2 + 24
	everyone.add_child(label)
	var weapons := crew.weapons.values()
	everyone.add_child(_make_weapon_choice(weapons[0] if weapons.count(weapons[0]) == weapons.size() else null, func(weapon):
		for rank in FightCrew.RANKS:
			crew.weapons[rank] = weapon))
	if GangDesign.of(crew.type).dons().size() > 1:
		box.add_child(make_text("Which Don?", 22, GRAY))
		box.add_child(make_choices(GangDesign.of(crew.type).dons().map(func(option):
			return [option.name, option.id == crew.don, true, func():
				crew.don = option.id
				_fill()]), 2, _color()))

func _make_step(text: String, rank: int, by: int) -> Button:
	var button := make_button(text, func():
		var had_mix := crew.mix != FightCrew.OWN_MIX
		crew.change(rank, by)
		if had_mix:
			_fill()   # geen van de verdelingen is nog gekozen
		else:
			_update())
	button.custom_minimum_size = Vector2(ROW, ROW)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 32)
	return button

## chosen is null als er niet één keuze is
func _make_weapon_choice(chosen: Variant, on_choose: Callable) -> OptionButton:
	var choice := OptionButton.new()
	choice.custom_minimum_size = Vector2(0, ROW)
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.clip_text = true
	choice.mouse_filter = Control.MOUSE_FILTER_PASS
	choice.add_theme_font_size_override("font_size", 22)
	var popup := choice.get_popup()
	popup.add_theme_font_size_override("font_size", 28)
	popup.add_theme_constant_override("v_separation", 22)
	var options := [FightCrew.FISTS] + Weapon.INFO.keys() + [FightCrew.RANDOM]
	for option in options:
		choice.add_item(FightCrew.weapon_title(option))
	choice.select(options.find(chosen) if chosen != null else -1)
	if chosen == null:
		choice.text = "Choose"
	choice.item_selected.connect(func(index):
		on_choose.call(options[index])
		_fill())
	return choice

func _add_strength() -> void:
	var box := add_box("")
	var title: Label = box.get_child(0)
	_updates.append(func(): title.text = "Extra levels: %s" % ("none" if crew.extra_levels == 0 else "+%d" % crew.extra_levels))
	box.add_child(_make_slider(0, FightCrew.MAX_EXTRA_LEVELS, func(): return crew.extra_levels, func(value): crew.extra_levels = value))
	box.add_child(make_text("Everyone starts at the level that goes with their rank: a Runner at 1, a Capo at %d, a Don at %d. This comes on top of that." % [
		GangMember.RANK_LEVELS[GangMember.Rank.CAPO], GangMember.DON_START_LEVEL], 20, GRAY))
	var health := make_label("", 28)
	_updates.append(func(): health.text = "Health at the start: %d%%" % roundi(crew.health * 100))
	box.add_child(health)
	box.add_child(_make_slider(roundi(FightCrew.MIN_HEALTH * 10), 10, func(): return roundi(crew.health * 10), func(value): crew.health = value / 10.0))

func _make_slider(from: int, to: int, read: Callable, write: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.custom_minimum_size = Vector2(0, 56)
	slider.set_value_no_signal(read.call())
	slider.value_changed.connect(func(value):
		write.call(int(value))
		_update())
	_updates.append(func(): slider.set_value_no_signal(read.call()))
	return slider
