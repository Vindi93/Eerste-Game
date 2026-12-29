class_name FightSetupScreen
extends ListScreen

## Hier stelt de speler een eigen gevecht of toernooi in: welke bendes, waar, en met welke regels.
## Een bende zelf stel je in met CrewScreen.

signal start_pressed
signal simulate_pressed
signal crew_pressed(crew: FightCrew)

const GRAY := MenuTheme.DIM
const TILE_COLUMNS := 4
const VS := Vector2(150, 116)
const ARENAS := 10             # zoveel arena's staan er meteen op het scherm

var setup: FightSetup
var _actions: HBoxContainer

func _init(fight_setup: FightSetup, screen: Vector2, on_close: Callable) -> void:
	super("Custom fight", Figure.GOLD, screen, on_close)
	setup = fight_setup
	split([1.75, 1])
	_fill()

func _fill() -> void:
	var places := scrolled()
	use_column(0)
	clear_list()
	if setup.is_tournament or setup.crews.size() > 2:
		_add_tiles()
	else:
		_add_versus()
	_add_crew_buttons()
	_add_places()

	use_column(1)
	clear_list()
	var kinds := make_segments([_option("Single fight", "is_tournament", false), _option("Tournament", "is_tournament", true)])
	for button: Button in kinds.get_children():
		button.custom_minimum_size.y = 64
		button.add_theme_font_size_override("font_size", 22)
	list.add_child(kinds)
	if setup.is_tournament:
		_add_format()
	_add_rules()
	if _actions:
		_actions.get_parent().remove_child(_actions)
		_actions.queue_free()
	_actions = add_actions([["Start tournament", start_pressed.emit, true]] if setup.is_tournament
		else [["Simulate", simulate_pressed.emit, false], ["Fight!", start_pressed.emit, true]])
	setup.save()
	if is_inside_tree():
		scroll_to(places)

## Een vakje dat deze instelling zo zet
func _option(text: String, key: String, value: Variant, enabled := true) -> Array:
	return [text, setup.get(key) == value, func():
		setup.set(key, value)
		_fill(), enabled]

# ---------- Bendes ----------

## Twee bendes groot tegenover elkaar
func _add_versus() -> void:
	var frame := MarginContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(row)
	for crew in setup.crews:
		var tile := _make_tile(crew, clampf(size.y - 560, 420, 800))
		tile.add_title(_short_name(crew), 52, GangType.INFO[crew.type].color.lightened(0.35))
		tile.add_line("%d fighters  ·  %s" % [crew.count(), crew.weapons_text()], 23)
		if _extras(crew) != "":
			tile.add_line(_extras(crew), 20, GRAY)
		tile.add_line("Change", 22, MenuTheme.GOLD)
		row.add_child(tile)
	var versus := Control.new()
	versus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	versus.draw.connect(func():
		var area := Rect2(versus.size * Vector2(0.5, 0.45) - VS / 2, VS)
		var style := MenuTheme.slanted(MenuTheme.EDGE, MenuTheme.CREAM)
		style.border_width_left = 3
		versus.draw_style_box(style, area)
		versus.draw_string(TitleLogo.FONT, area.position + Vector2(0, 86), "VS", HORIZONTAL_ALIGNMENT_CENTER, VS.x, 74, Color.WHITE))
	frame.add_child(versus)

## Meer bendes als vakjes, met een kruisje om er een weg te halen
func _add_tiles() -> void:
	add_section("Gangs", "%d of %d, click to change" % [setup.crews.size(), setup.most_crews])
	start_grid(clampi(setup.crews.size(), 1, TILE_COLUMNS))
	for crew in setup.crews:
		var tile := _make_tile(crew, 200 if setup.is_tournament else 300)
		if setup.is_tournament:
			tile.add_line("%s · %d" % [_short_name(crew), crew.count()])
		else:
			tile.add_title(_short_name(crew), 27, GangType.INFO[crew.type].color.lightened(0.35))
			tile.add_line("%d fighters" % crew.count())
			tile.add_line(crew.weapons_text(), 17, GRAY)
		if setup.crews.size() > FightSetup.MIN_GANGS:
			tile.add_remove(func():
				setup.crews.erase(crew)
				_fill())
		put(tile)

func _make_tile(crew: FightCrew, height: float) -> GangTile:
	var tile := GangTile.new(crew.type, crew.don, GangType.INFO[crew.type].color, height)
	var cover := make_cover(func(): crew_pressed.emit(crew))
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	tile.add_child(cover)
	return tile

func _add_crew_buttons() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var frame := MarginContainer.new()
	frame.add_theme_constant_override("margin_right", 5)   # de schuine kant steekt iets uit
	frame.add_child(row)
	list.add_child(frame)
	if setup.crews.size() < setup.most_crews:
		row.add_child(make_button("Add a gang", func():
			setup.add_crew()
			_fill()))
	row.add_child(make_button("Surprise me", func():
		setup.shuffle_crews()
		_fill()))

func _short_name(crew: FightCrew) -> String:
	return GangType.nickname(crew.type)

func _extras(crew: FightCrew) -> String:
	var parts := []
	if crew.extra_levels > 0:
		parts.append("+%d level%s" % [crew.extra_levels, "" if crew.extra_levels == 1 else "s"])
	if crew.health < 1:
		parts.append("%d%% health" % roundi(crew.health * 100))
	return ", ".join(parts)

# ---------- Regels ----------

func _add_format() -> void:
	var box := add_box("Format")
	box.add_theme_constant_override("separation", 2)
	add_choice_line(box, "Type", [_option("Knockout", "league", false), _option("League", "league", true)])
	if setup.league:
		_add_note(box, "Everyone fights everyone once. Most wins takes it.")
	else:
		add_choice_line(box, "Gangs per fight", range(2, FightSetup.MAX_GANGS + 1).map(func(n): return _option(str(n), "per_fight", n)))
		add_choice_line(box, "Between fights", [
			_option("Fresh", "between", FightSetup.Between.FRESH),
			_option("Healed", "between", FightSetup.Between.HEALED),
			_option("Wounded", "between", FightSetup.Between.WOUNDED)])
		_add_note(box, {
			FightSetup.Between.FRESH: "Everyone is back for the next fight, also those who fell.",
			FightSetup.Between.HEALED: "Whoever fell stays gone. The others recover and keep their experience.",
			FightSetup.Between.WOUNDED: "Whoever fell stays gone. The others keep their experience, and their wounds.",
		}[setup.between])
	if setup.league or setup.between == FightSetup.Between.FRESH:
		add_choice_line(box, "Wins needed", [1, 2, 3].map(func(n): return _option(str(n), "wins_needed", n)))

## Willekeurig, de gekozen arena en nog een paar. De rest staat op een eigen scherm.
func _add_places() -> void:
	var places := FightSetup.places()
	add_section("Arena", "All %d" % places.size(), func():
		var screen := ArenaScreen.new(setup.place, size, func(): pass, _choose_place)
		open_over(screen))
	var shown := [FightSetup.RANDOM_PLACE]
	if setup.place != FightSetup.RANDOM_PLACE:
		shown.append(setup.place)
	for place in places:
		if shown.size() < ARENAS and place not in shown:
			shown.append(place)
	list.add_child(ArenaScreen.make_arenas(shown, setup.place, _choose_place))
	if setup.place == Building.FIGHT_CLUB:
		list.add_child(make_text("In the cage there is nothing to pick up. Weapons they bring along do count.", 19, GRAY))

func _choose_place(place: String) -> void:
	setup.place = place
	for child in get_children():
		if child is ArenaScreen:
			child.queue_free()
	_fill()

func _add_rules() -> void:
	var box := add_box("Rules")
	box.add_theme_constant_override("separation", 6)
	if not setup.is_tournament:
		var can_raid := setup.can_raid()
		var choices := [_option("Own corners", "raid", false), _option("Raid", "raid", true, can_raid)]
		if not can_raid:
			choices[0][1] = true
			choices[1][1] = false
		add_choice_line(box, "Start", choices)
		_add_note(box, "A raid is for two gangs, and not in the fight club." if not can_raid
			else "The %s come in, and the %s do not see it coming." % [_name(0), _name(1)] if setup.raid
			else "Every gang starts on its own side and knows the other is coming.")
	add_choice_line(box, "Ends", [_option("To the death", "deadly", true), _option("Knocked out", "deadly", false)])
	_add_note(box, "The fight goes on until one gang is left." if setup.deadly
		else "Whoever drops to %d%% health is out, but nobody dies." % roundi(FightClub.KNOCKOUT * 100))
	add_choice_line(box, "Objects", [
		_option("None", "things", FightSetup.Things.NONE), _option("Normal", "things", FightSetup.Things.NORMAL),
		_option("Lots", "things", FightSetup.Things.LOTS)])
	_add_note(box, "Things on the ground to pick up and hit with.")
	add_choice_line(box, "Home bonuses", [_option("Off", "at_home", false), _option("On", "at_home", true)])
	_add_note(box, "Every gang fights as if its home base is finished, with bonuses like those of the Bullring or the Steel foundry."
		if setup.at_home else "Nobody gets a bonus from a home base.")

func _add_note(box: Container, text: String) -> void:
	box.add_child(make_text(text, 19, GRAY))

func _name(index: int) -> String:
	return GangType.title(setup.crews[index].type).trim_prefix("The ")
