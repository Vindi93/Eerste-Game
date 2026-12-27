class_name FightSetupScreen
extends ListScreen

## Hier stelt de speler een eigen gevecht of toernooi in: welke bendes, waar, en met welke regels.
## Een bende zelf stel je in met CrewScreen.

signal start_pressed
signal simulate_pressed
signal crew_pressed(crew: FightCrew)

const GRAY := Color(0.75, 0.75, 0.8)
const TINT := Color("8d5fd3")
const FACE := Vector2(72, 90)

var setup: FightSetup
var _start: Button

func _init(fight_setup: FightSetup, screen: Vector2, on_close: Callable) -> void:
	super("Custom fight", Figure.GOLD, screen, on_close)
	setup = fight_setup
	close_button.text = "Back"
	_start = add_main_button("", start_pressed.emit)
	_fill()

func _fill() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	list.add_child(make_choices([_option("Single fight", "is_tournament", false), _option("Tournament", "is_tournament", true)], 2, TINT))
	_add_crews()
	if setup.is_tournament:
		_add_tournament()
	_add_places()
	_add_rules()
	if not setup.is_tournament:
		var box := add_box("Who would win?")
		box.add_child(make_text("Let the game work out this fight many times and see how often each gang wins.", 20, GRAY))
		box.add_child(make_button("Simulate", simulate_pressed.emit))
	_start.text = "Start the tournament" if setup.is_tournament else "Fight!"
	setup.save()

## Een knop voor _fill die deze instelling zo zet
func _option(text: String, key: String, value: Variant, enabled := true) -> Array:
	return [text, setup.get(key) == value, enabled, func():
		setup.set(key, value)
		_fill()]

func _add_crews() -> void:
	var most := setup.most_crews
	list.add_child(make_text("Gangs: %d of at most %d. Tap a gang to change it." % [setup.crews.size(), most], 22, GRAY))
	for crew in setup.crews:
		_add_crew(crew)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	row.add_child(make_button("Add a gang", func():
		setup.add_crew()
		_fill(), setup.crews.size() < most))
	row.add_child(make_button("Surprise me", func():
		setup.shuffle_crews()
		_fill()))

## Eén bende: haar gezicht, wie er meedoen, en een kruisje om haar weg te halen. De rest opent CrewScreen.
func _add_crew(crew: FightCrew) -> void:
	var color: Color = GangType.INFO[crew.type].color
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	list.add_child(row)
	var panel := make_panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel")
	style.border_color = color
	style.border_width_left = 6
	row.add_child(panel)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var face := Control.new()
	face.custom_minimum_size = FACE
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func(): Mugshot.draw(face, crew.type, crew.don, Rect2(Vector2.ZERO, FACE), color))
	content.add_child(face)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	content.add_child(texts)
	texts.add_child(make_text("%s: %d" % [GangType.title(crew.type), crew.count()], 26, color.lightened(0.35)))
	texts.add_child(make_text(crew.ranks_text(), 20))
	var extras := crew.weapons_text()
	if crew.extra_levels > 0:
		extras += ", +%d level%s" % [crew.extra_levels, "" if crew.extra_levels == 1 else "s"]
	if crew.health < 1:
		extras += ", %d%% health" % roundi(crew.health * 100)
	texts.add_child(make_text(extras, 20, GRAY))
	var open := Button.new()
	open.flat = true
	open.focus_mode = Control.FOCUS_NONE
	open.mouse_filter = Control.MOUSE_FILTER_PASS
	open.pressed.connect(func(): crew_pressed.emit(crew))
	panel.add_child(open)
	if setup.crews.size() > FightSetup.MIN_GANGS:
		var remove := make_button("×", func():
			setup.crews.erase(crew)
			_fill())
		remove.custom_minimum_size.x = 64
		remove.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		remove.add_theme_font_size_override("font_size", 34)
		row.add_child(remove)

func _add_tournament() -> void:
	var box := add_box("Tournament")
	box.add_child(make_choices([_option("Knockout", "league", false), _option("League", "league", true)], 2, TINT))
	box.add_child(make_text("Everyone fights everyone once. Most wins takes it." if setup.league
		else "The winner of every fight goes on to the next round, until one gang is left.", 20, GRAY))
	if not setup.league:
		box.add_child(make_text("Gangs in one fight", 22))
		box.add_child(make_choices(range(2, FightSetup.MAX_GANGS + 1).map(func(n): return _option(str(n), "per_fight", n)), 3, TINT))
		box.add_child(make_text("Between fights", 22))
		box.add_child(make_choices([
			_option("Fresh", "between", FightSetup.Between.FRESH),
			_option("Healed", "between", FightSetup.Between.HEALED),
			_option("Wounded", "between", FightSetup.Between.WOUNDED)], 3, TINT))
		box.add_child(make_text({
			FightSetup.Between.FRESH: "Everyone is back for the next fight, also those who fell.",
			FightSetup.Between.HEALED: "Whoever fell stays gone. The others recover and keep their experience.",
			FightSetup.Between.WOUNDED: "Whoever fell stays gone. The others keep their experience, and their wounds.",
		}[setup.between], 20, GRAY))
	if setup.league or setup.between == FightSetup.Between.FRESH:
		box.add_child(make_text("Wins needed to beat someone", 22))
		box.add_child(make_choices([1, 2, 3].map(func(n): return _option(str(n), "wins_needed", n)), 3, TINT))

func _add_places() -> void:
	var box := add_box("Arena")
	box.add_child(make_choices(([FightSetup.RANDOM_PLACE] + FightSetup.places()).map(func(place):
		return _option(FightSetup.place_title(place), "place", place)), 3, TINT))
	if setup.place == Building.FIGHT_CLUB:
		box.add_child(make_text("In the cage there is nothing to pick up. Weapons they bring along do count.", 20, GRAY))

func _add_rules() -> void:
	var box := add_box("Rules")
	if not setup.is_tournament:
		var can_raid := setup.can_raid()
		box.add_child(make_text("How it starts", 22))
		var choices := [_option("Own corners", "raid", false), _option("Raid", "raid", true, can_raid)]
		if not can_raid:
			choices[0][1] = true
			choices[1][1] = false
		box.add_child(make_choices(choices, 2, TINT))
		box.add_child(make_text("A raid is for two gangs, and not in the fight club." if not can_raid
			else "The %s come in, and the %s do not see it coming." % [_name(0), _name(1)] if setup.raid
			else "Every gang starts together in its own part of the arena.", 20, GRAY))
	box.add_child(make_text("When someone is out", 22))
	box.add_child(make_choices([_option("To the death", "deadly", true), _option("Knocked out", "deadly", false)], 2, TINT))
	if not setup.deadly:
		box.add_child(make_text("Whoever drops to %d%% health is out, but nobody dies." % roundi(FightClub.KNOCKOUT * 100), 20, GRAY))
	box.add_child(make_text("Things to pick up and throw", 22))
	box.add_child(make_choices([
		_option("None", "things", FightSetup.Things.NONE), _option("Normal", "things", FightSetup.Things.NORMAL),
		_option("Lots", "things", FightSetup.Things.LOTS)], 3, TINT))
	box.add_child(make_text("Home base bonuses", 22))
	box.add_child(make_choices([_option("Off", "at_home", false), _option("On", "at_home", true)], 2, TINT))
	box.add_child(make_text("Some gangs fight better thanks to what they build at home, like the Bullring or the Steel foundry. On means that they have all of it.", 20, GRAY))

func _name(index: int) -> String:
	return GangType.title(setup.crews[index].type).trim_prefix("The ")
