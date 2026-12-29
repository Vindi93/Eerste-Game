class_name CrewScreen
extends ListScreen

## Hier stelt de speler één bende in voor een eigen gevecht: welke gang, hoeveel mensen van elke rang,
## hun wapens, hun level en hoe gezond ze zijn.

const GRAY := MenuTheme.DIM
const BADGE_WIDTH := 132.0

var crew: FightCrew
var _actions: HBoxContainer
var _on_copy: Callable
var _updates: Array[Callable] = []   # zetten de teksten goed zonder de hele lijst opnieuw te maken

## on_copy geeft deze instellingen ook aan de andere bendes
func _init(of_crew: FightCrew, screen: Vector2, on_close: Callable, on_copy: Callable) -> void:
	super("Change gang", Figure.GOLD, screen, on_close)
	crew = of_crew
	_on_copy = on_copy
	split([1, 1.25, 1])
	use_column(2)
	_actions = add_actions([["Copy to all", _copy, false], ["Done", _go_back, true]])
	_fill()

func _fill() -> void:
	_updates.clear()
	var places := scrolled()
	for i in columns.size():
		use_column(i)
		clear_list()
	use_column(0)
	_add_gang()
	use_column(1)
	_add_size()
	_add_ranks()
	use_column(2)
	_add_strength()
	_update()
	if is_inside_tree():
		scroll_to(places)

func _update() -> void:
	for update in _updates:
		update.call()
	_actions.get_child(0).text = "COPY TO ALL"   # er is iets veranderd, dus het kan opnieuw

func _copy() -> void:
	_on_copy.call()
	_actions.get_child(0).text = "COPIED"

func _add_gang() -> void:
	var faces := GangFaces.new()
	faces.show_chosen(crew.type)
	faces.chosen.connect(func(type):
		crew.choose_gang(type)
		_fill())
	list.add_child(faces)
	var box := add_gang_box(GangType.title(crew.type), crew.type, GangType.INFO[crew.type].color, crew.don)
	box.add_theme_constant_override("separation", 0)
	var fighters := make_label("", 21)
	box.add_child(fighters)
	_updates.append(func(): fighters.text = "%d fighter%s" % [crew.count(), "" if crew.count() == 1 else "s"])
	for line in GangType.strengths(crew.type).filter(_counts_in_fight):
		box.add_child(make_text("+ " + line, 20, MenuTheme.GREEN))
	for line in GangType.weaknesses(crew.type).filter(_counts_in_fight):
		box.add_child(make_text("− " + line, 20, MenuTheme.ORANGE))

## Geld en rekruten tellen hier niet mee
func _counts_in_fight(line: String) -> bool:
	return line.begins_with("Everyone") or line.begins_with("When someone")

func _add_size() -> void:
	var box := add_box("Size")
	var line := add_slider(box, "Fighters", 1, FightCrew.MAX_SIZE, crew.count(), func(value):
		crew.resize(value)
		_update())
	_updates.append(func(): line.show_value(crew.count()))
	box.add_child(make_segments(FightCrew.MIXES.keys().map(func(mix): return [FightCrew.MIXES[mix].name, mix == crew.mix, func():
		crew.use_mix(mix, crew.count())
		_fill()])))

func _add_ranks() -> void:
	var box := add_box("Ranks and weapons")
	for rank in FightCrew.RANKS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		var badge := Roster.make_badge(GangMember.RANK_NAMES[rank], Roster.RANK_COLORS[rank])
		badge.custom_minimum_size.x = BADGE_WIDTH
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var stepper := Stepper.new(_step.bind(rank))
		row.add_child(stepper)
		row.add_child(_make_weapon_choice(crew.weapons[rank], func(weapon): crew.weapons[rank] = weapon))
		_updates.append(func():
			stepper.show_value(crew.ranks[rank], crew.can_change(rank, -1), crew.can_change(rank, 1))
			row.modulate.a = 1.0 if crew.ranks[rank] > 0 else 0.6)
	var everyone := HBoxContainer.new()
	everyone.add_theme_constant_override("separation", 14)
	box.add_child(everyone)
	var label := make_label("Same weapon for everyone", 20, GRAY)
	label.custom_minimum_size.x = BADGE_WIDTH + 14 + Stepper.WIDTH
	everyone.add_child(label)
	var weapons := crew.weapons.values()
	everyone.add_child(_make_weapon_choice(weapons[0] if weapons.count(weapons[0]) == weapons.size() else null, func(weapon):
		for rank in FightCrew.RANKS:
			crew.weapons[rank] = weapon))
	if GangDesign.of(crew.type).dons().size() > 1:
		box.add_child(make_text("Which Don?", 20, GRAY))
		box.add_child(make_segments(GangDesign.of(crew.type).dons().map(func(option):
			return [option.name, option.id == crew.don, func():
				crew.don = option.id
				_fill()])))

func _step(by: int, rank: int) -> void:
	var had_mix := crew.mix != FightCrew.OWN_MIX
	crew.change(rank, by)
	if had_mix:
		_fill()   # geen van de verdelingen is nog gekozen
	else:
		_update()

## chosen is null als er niet één keuze is
func _make_weapon_choice(chosen: Variant, on_choose: Callable) -> OptionButton:
	var choice := OptionButton.new()
	choice.custom_minimum_size = Vector2(0, 54)
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.clip_text = true
	choice.mouse_filter = Control.MOUSE_FILTER_PASS
	choice.add_theme_font_size_override("font_size", 20)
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
	var box := add_box("Strength")
	add_slider(box, "Extra levels", 0, FightCrew.MAX_EXTRA_LEVELS, crew.extra_levels, func(value):
		crew.extra_levels = value
		_update(), 130)
	add_slider(box, "Health %", roundi(FightCrew.MIN_HEALTH * 100), 100, roundi(crew.health * 100), func(value):
		crew.health = value / 100.0
		_update(), 130, 10)
	box.add_child(make_text("Everyone starts at the level that goes with their rank: a Runner at 1, a Capo at %d, a Don at %d. Extra levels come on top of that." % [
		GangMember.RANK_LEVELS[GangMember.Rank.CAPO], GangMember.DON_START_LEVEL], 19, GRAY))
