class_name SettingsScreen
extends ListScreen

## Alle instellingen op één scherm. Welke erbij staan, hangt af van waar je bent: in het hoofdmenu, tijdens
## een spel of tussen twee eigen gevechten.

enum Place { MAIN_MENU, GAME, FIGHTS }

const SETTINGS_PATH := "user://settings.cfg"

# Welke toetsen er zijn, voor in de lijst
const KEYS := [
	["Space", "End your turn"], ["1 to 5", "Map, Troops, Inventory, Money, Log"], ["Esc", "Go back, or open the menu"],
	["Mouse wheel", "Zoom in and out"], ["Drag", "Move the map"],
]

var _place: Place

func _init(place: Place, screen: Vector2, on_close: Callable) -> void:
	super("Settings", Figure.GOLD, screen, on_close)
	Sound.load_settings()
	_place = place
	split([1, 1, 1])
	_fill()

func _fill() -> void:
	for i in columns.size():
		use_column(i)
		clear_list()
	use_column(0)
	_add_sound()
	_add_screen()
	if _place != Place.FIGHTS:
		var game := _add_section("Game")
		add_line(game, "Autosave every turn", Switch.new(SaveGame.autosave_on(), SaveGame.set_autosave))
		game.add_child(make_link("How to play", "", func(): open_over(HowToPlay.new(size, func(): pass))))
		if _place == Place.MAIN_MENU:
			game.add_child(make_link("Credits", "", func(): open_over(CreditsScreen.new(size, func(): pass))))
	use_column(1)
	var fights := _add_section("Fights")
	if _place != Place.FIGHTS:
		add_line(fights, "Skip fights of other gangs", Switch.new(skips_fights(), set_skip_fights))
		_add_names(fights, "Names in the city", FightNames.fights, func(choice): FightNames.fights = choice)
	_add_names(fights, "Names in custom fights", FightNames.custom_fights, func(choice): FightNames.custom_fights = choice)
	_add_fight_styles()
	# De kaart van een spel dat bezig is, verandert niet meer van stijl
	if _place != Place.GAME:
		add_styles(_add_section("Look"), _place == Place.MAIN_MENU)
	use_column(2)
	var keys := _add_section("Keys")
	for key in KEYS:
		add_line(keys, key[0], make_label(key[1], 20, MenuTheme.DIM))

func _add_section(title: String) -> VBoxContainer:
	var box := add_box(title)
	box.add_theme_constant_override("separation", 2)
	return box

func _add_sound() -> void:
	var box := _add_section("Sound")
	var toggle := Switch.new(not Sound.muted, func(on): Sound.set_volumes(Sound.music_volume, Sound.effects_volume, not on))
	add_line(box, "Sound", toggle)
	# Wie schuift, wil iets horen
	add_slider(box, "Music", 0, Sound.STEPS, Sound.music_volume, func(value):
		Sound.set_volumes(value, Sound.effects_volume, false)
		toggle.show_on(true))
	add_slider(box, "Effects", 0, Sound.STEPS, Sound.effects_volume, func(value):
		Sound.set_volumes(Sound.music_volume, value, false)
		toggle.show_on(true)
		Sound.play("punch"))   # zo hoor je meteen hoe hard het is

func _add_screen() -> void:
	var is_full := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	add_line(_add_section("Screen"), "Full screen", Switch.new(is_full, set_full_screen))

func _add_names(box: VBoxContainer, title: String, chosen: String, choose: Callable) -> void:
	var label := make_label(title, 22)
	label.custom_minimum_size.y = 46
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	box.add_child(label)
	box.add_child(make_segments(FightNames.TITLES.keys().map(func(choice): return [FightNames.TITLES[choice], choice == chosen, func():
		choose.call(choice)
		FightNames.save_settings()
		_refill()])))

## Welke vechtstijlen er in het spel voorkomen. Er blijft er altijd één aan.
func _add_fight_styles() -> void:
	var box := _add_section("Fighting styles")
	box.add_child(make_text("Choose which styles you want to see. If you turn one off, the people who used it switch to another style.", 19, MenuTheme.DIM))
	for style in FightStyle.INFO:
		add_line(box, FightStyle.title(style), Switch.new(FightStyle.is_on(style), func(on):
			FightStyle.set_on(style, on)
			_refill()))   # de laatste springt weer aan

## Bouwt de lijst opnieuw op, op dezelfde plek
func _refill() -> void:
	var places := scrolled()
	_fill()
	scroll_to(places)

# ---------- Bewaren ----------

static func skips_fights() -> bool:
	var config := ConfigFile.new()
	return config.load(SETTINGS_PATH) == OK and bool(config.get_value("game", "skip_fights", false))

static func set_skip_fights(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen in dit bestand blijven staan
	config.set_value("game", "skip_fights", on)
	config.save(SETTINGS_PATH)

static func set_full_screen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("screen", "full", on)
	config.save(SETTINGS_PATH)

## Zet het scherm bij het opstarten zoals de speler het had
static func restore_screen() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK and config.get_value("screen", "full", false) and not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
