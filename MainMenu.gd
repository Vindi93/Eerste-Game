extends Control

const SETTINGS_PATH := "user://settings.cfg"
const MAP_SIZES := 2   # maak dit hoger om de bewaarde kaartgrootte één keer door de nieuwe te vervangen

@onready var main_panel: VBoxContainer = $Main
@onready var load_panel: VBoxContainer = $Load
@onready var new_game_panel: VBoxContainer = $NewGame
@onready var settings_panel: VBoxContainer = $Settings
@onready var names_panel: VBoxContainer = $Names
@onready var save_list: VBoxContainer = $Load/Scroll/List

@onready var autosave_button: Button = $Settings/AutosaveButton

@onready var gang_button: Button = $NewGame/GangButton
@onready var gang_text: Label = $NewGame/GangText
@onready var width_slider: HSlider = $NewGame/WidthSlider
@onready var height_slider: HSlider = $NewGame/HeightSlider
@onready var ai_slider: HSlider = $NewGame/AISlider
@onready var width_label: Label = $NewGame/WidthLabel
@onready var height_label: Label = $NewGame/HeightLabel
@onready var ai_label: Label = $NewGame/AILabel
@onready var troops_slider: HSlider = $NewGame/TroopsSlider
@onready var troops_label: Label = $NewGame/TroopsLabel
@onready var villa_slider: HSlider = $NewGame/VillaSlider
@onready var villa_label: Label = $NewGame/VillaLabel

# Onder deze namen worden de keuzes voor een nieuw spel bewaard en aan de kaart doorgegeven
@onready var sliders := {
	"grid_width": width_slider,
	"grid_height": height_slider,
	"ai_count": ai_slider,
	"start_troops": troops_slider,
	"villa_troops": villa_slider,
}

var before_drag := {}   # de stand van alle schuiven toen je er één vastpakte
var gang_screen: GangScreen
var gang_type := GangType.MAFIA   # de gang waarmee je een nieuw spel begint
var backdrop := TitleBackdrop.new()

static var intro_seen := false   # de intro speelt alleen als je het spel opent, niet als je uit een spel terugkomt

func _ready() -> void:
	Sound.music("menu")
	_dress_up()
	ai_slider.max_value = GangType.INFO.size() - 1   # elke gang doet hoogstens één keer mee
	_load_settings()
	for slider: HSlider in sliders.values():
		slider.drag_started.connect(_remember_sliders)
		slider.value_changed.connect(_update_labels)
		slider.drag_ended.connect(func(_changed):
			before_drag.clear()
			_save_settings())
	ai_slider.value_changed.connect(func(_value): _make_room())
	for slider: HSlider in [width_slider, height_slider]:
		slider.value_changed.connect(func(_value): _limit_gangs())
	_update_labels(0)
	_update_gang()

## Het bewegende beeld achter het menu en de stijl van de knoppen
func _dress_up() -> void:
	add_child(backdrop)
	move_child(backdrop, 0)
	var style := MenuTheme.create()
	for panel in get_children():
		if panel is VBoxContainer:
			panel.theme = style
			if panel.has_node("Title"):
				panel.get_node("Title").theme_type_variation = "Heading"
	if intro_seen:
		return
	intro_seen = true
	backdrop.play_intro()
	main_panel.modulate.a = 0
	create_tween().tween_property(main_panel, "modulate:a", 1.0, 0.4).set_delay(0.5)

func _show_panel(panel: Control) -> void:
	for p in [main_panel, new_game_panel, load_panel, settings_panel, names_panel]:
		p.visible = p == panel
	backdrop.show()
	backdrop.set_dimmed(panel != main_panel)

func _show_main() -> void:
	_show_panel(main_panel)

func _on_settings_pressed() -> void:
	autosave_button.text = SaveGame.autosave_text()
	_show_panel(settings_panel)

func _on_autosave_pressed() -> void:
	SaveGame.set_autosave(not SaveGame.autosave_on())
	autosave_button.text = SaveGame.autosave_text()

func _on_credits_pressed() -> void:
	settings_panel.hide()
	var screen := CreditsScreen.new(get_viewport_rect().size, func(): _show_panel(settings_panel))
	screen.close_button.pressed.connect(screen.queue_free)
	add_child(screen)

func _on_stats_pressed() -> void:
	main_panel.hide()
	var screen := StatsScreen.new(get_viewport_rect().size, _show_main)
	screen.close_button.pressed.connect(screen.queue_free)
	add_child(screen)

func _on_names_pressed() -> void:
	_show_panel(names_panel)

func _on_how_to_play_pressed() -> void:
	main_panel.hide()
	backdrop.set_dimmed(true)
	var help := HowToPlay.create()
	help.closed.connect(func():
		help.queue_free()
		_show_main())
	add_child(help)

func _on_custom_fight_pressed() -> void:
	main_panel.hide()
	backdrop.hide()   # tijdens een gevecht hoeft de telefoon dit niet ook nog te tekenen
	var fights := CustomFight.new()
	fights.closed.connect(func():
		fights.queue_free()
		_show_main())
	add_child(fights)

# ---------- Nieuw spel ----------

func _on_new_game_pressed() -> void:
	_show_panel(new_game_panel)

func _on_new_game_back_pressed() -> void:
	_save_settings()
	_show_main()

func _on_start_pressed() -> void:
	_save_settings()
	for key in sliders:
		get_tree().set_meta(key, int(sliders[key].value))
	get_tree().set_meta("gang_type", gang_type)
	get_tree().change_scene_to_file("res://Map.tscn")

func _on_gang_pressed() -> void:
	new_game_panel.hide()
	gang_screen = GangScreen.new("Choose your gang", Figure.GOLD, get_viewport_rect().size, _close_gangs)
	for type in GangType.INFO:
		gang_screen.add_gang(type, "Chosen now" if type == gang_type else "", _on_gang_chosen.bind(type))
	add_child(gang_screen)

func _on_gang_chosen(type: String) -> void:
	gang_type = type
	_save_settings()
	_update_gang()
	_close_gangs()

func _close_gangs() -> void:
	gang_screen.queue_free()
	_show_panel(new_game_panel)

func _update_gang() -> void:
	gang_button.text = "Gang: %s" % GangType.title(gang_type)
	gang_button.add_theme_color_override("font_color", GangType.INFO[gang_type].color.lightened(0.3))
	gang_text.text = GangType.INFO[gang_type].motto
	backdrop.show_gang(gang_type)

func _remember_sliders() -> void:
	for key in sliders:
		before_drag[key] = sliders[key].value

func _gangs_fit(ai_count: int) -> bool:
	return ai_count + 1 <= CityPlan.max_gangs(int(width_slider.value), int(height_slider.value))

## Geeft de kaart de grootte die past bij het aantal gangs. Daarna kun je haar nog zelf veranderen.
func _make_room() -> void:
	var good := CityPlan.good_size(int(ai_slider.value) + 1, get_viewport_rect().size)
	width_slider.set_value_no_signal(good.x)
	height_slider.set_value_no_signal(good.y)
	_update_labels(0)

## Laat gangs weg die niet meer passen als je de kaart kleiner maakt
func _limit_gangs() -> void:
	var ai_count := int(before_drag.get("ai_count", ai_slider.value))
	while not _gangs_fit(ai_count):
		ai_count -= 1
	ai_slider.set_value_no_signal(ai_count)
	_update_labels(0)

func _update_labels(_value: float) -> void:
	width_label.text = "Width: " + str(int(width_slider.value))
	height_label.text = "Height: " + str(int(height_slider.value))
	ai_label.text = "AI gangs: " + str(int(ai_slider.value))
	troops_label.text = "Starting troops: " + str(int(troops_slider.value))
	villa_label.text = "New troops per home base each turn: " + str(int(villa_slider.value))

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		_make_room()
		return   # nog nooit iets ingesteld: de standaardwaarden gelden
	for key in sliders:
		sliders[key].value = config.get_value("game", key, sliders[key].value)
	if config.get_value("game", "map_sizes", 1) < MAP_SIZES:
		_make_room()   # deze grootte is nog gekozen toen kleine kaarten normaal waren
	var saved_type: String = config.get_value("game", "gang_type", gang_type)
	if GangType.INFO.has(saved_type):
		gang_type = saved_type

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # het geluid staat in hetzelfde bestand en blijft staan
	for key in sliders:
		config.set_value("game", key, int(sliders[key].value))
	config.set_value("game", "gang_type", gang_type)
	config.set_value("game", "map_sizes", MAP_SIZES)
	config.save(SETTINGS_PATH)

# ---------- Laad spel ----------

func _on_load_pressed() -> void:
	_fill_save_list()
	_show_panel(load_panel)

func _fill_save_list() -> void:
	for child in save_list.get_children():
		child.queue_free()
	var saves := SaveGame.list_saves()
	if saves.is_empty():
		save_list.add_child(_make_text("You have no saved games yet.\nOpen the menu while playing to save,\nor turn on autosave in Settings."))
	for data in saves:
		save_list.add_child(_make_save_row(data))

func _make_text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 26)
	return label

func _make_button(text: String, font_size: int, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 130)
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een knop beginnen met scrollen
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(action)
	return button

func _make_save_row(data: Dictionary) -> HBoxContainer:
	var title := SaveGame.title_of(data)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var player: Dictionary = data.gangs[0]
	var played_as := ", as " + str(player.name) if player.get("type", "") != "" else ""
	var text := "  %s\n  Turn %d%s\n  %s, map %d x %d, %d AI" % [
		title, int(data.turn), played_as, data.saved_text, int(data.grid_width), int(data.grid_height), data.gangs.size() - 1]
	var load_button := _make_button(text, 26, _on_save_chosen.bind(data.path))
	load_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	load_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(load_button)
	row.add_child(_make_button(" Delete ", 24, _ask_delete.bind(row, title, data.path)))
	return row

func _on_save_chosen(path: String) -> void:
	var data := SaveGame.load_file(path)
	if data.is_empty():
		_fill_save_list()
		return
	get_tree().set_meta("load_game", data)
	get_tree().change_scene_to_file("res://Map.tscn")

func _ask_delete(row: HBoxContainer, title: String, path: String) -> void:
	# De regel verandert in een vraag, zodat je niet per ongeluk een spel wist
	for child in row.get_children():
		child.queue_free()
	var question := _make_text("Delete %s?" % title)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(question)
	row.add_child(_make_button(" Yes, delete ", 24, func():
		SaveGame.delete_file(path)
		_fill_save_list()))
	row.add_child(_make_button(" No ", 24, _fill_save_list))
