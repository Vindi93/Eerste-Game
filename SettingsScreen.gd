class_name SettingsScreen
extends ListScreen

## Alle instellingen op één scherm. Welke erbij staan, hangt af van waar je bent: in het hoofdmenu, tijdens
## een spel of tussen twee eigen gevechten.

enum Place { MAIN_MENU, GAME, FIGHTS }

const SETTINGS_PATH := "user://settings.cfg"

var _place: Place

func _init(place: Place, screen: Vector2, on_close: Callable) -> void:
	super("Settings", Figure.GOLD, screen, on_close)
	Sound.load_settings()
	_place = place
	_fill()

func _fill() -> void:
	clear_list()
	_add_sound()
	var fights := _add_section("Fights")
	if _place != Place.FIGHTS:
		add_line(fights, "Skip fights of other gangs", Switch.new(skips_fights(), set_skip_fights))
		_add_names(fights, "Names in the city", FightNames.fights, func(choice): FightNames.fights = choice)
	_add_names(fights, "Names in custom fights", FightNames.custom_fights, func(choice): FightNames.custom_fights = choice)
	_add_fight_styles()
	# De kaart van een spel dat bezig is, verandert niet meer van stijl
	if _place != Place.GAME:
		add_styles(_add_section("Look"), _place == Place.MAIN_MENU)
	if _place != Place.FIGHTS:
		var game := _add_section("Game")
		add_line(game, "Autosave every turn", Switch.new(SaveGame.autosave_on(), SaveGame.set_autosave))
		game.add_child(make_link("How to play", "", func(): open_over(HowToPlay.new(size, func(): pass))))
		if _place == Place.MAIN_MENU:
			game.add_child(make_link("Credits", "", func(): open_over(CreditsScreen.new(size, func(): pass))))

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
	var place := scroll.scroll_vertical
	_fill()
	scroll_to(place)

# ---------- Bewaren ----------

static func skips_fights() -> bool:
	var config := ConfigFile.new()
	return config.load(SETTINGS_PATH) == OK and bool(config.get_value("game", "skip_fights", false))

static func set_skip_fights(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen in dit bestand blijven staan
	config.set_value("game", "skip_fights", on)
	config.save(SETTINGS_PATH)
