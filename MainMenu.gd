extends Control

const SETTINGS_PATH := "user://settings.cfg"

@onready var main_panel: VBoxContainer = $Main
@onready var load_panel: VBoxContainer = $Load
@onready var new_game_panel: VBoxContainer = $NewGame
@onready var settings_panel: VBoxContainer = $Settings
@onready var save_list: VBoxContainer = $Load/Scroll/List

@onready var width_slider: HSlider = $NewGame/WidthSlider
@onready var height_slider: HSlider = $NewGame/HeightSlider
@onready var ai_slider: HSlider = $NewGame/AISlider
@onready var width_label: Label = $NewGame/WidthLabel
@onready var height_label: Label = $NewGame/HeightLabel
@onready var ai_label: Label = $NewGame/AILabel
@onready var troops_slider: HSlider = $NewGame/TroopsSlider
@onready var troops_label: Label = $NewGame/TroopsLabel
@onready var reinforce_slider: HSlider = $NewGame/ReinforceSlider
@onready var reinforce_label: Label = $NewGame/ReinforceLabel

# Onder deze namen worden de keuzes voor een nieuw spel bewaard en aan de kaart doorgegeven
@onready var sliders := {
	"grid_width": width_slider,
	"grid_height": height_slider,
	"ai_count": ai_slider,
	"start_troops": troops_slider,
	"reinforcements": reinforce_slider,
}

func _ready() -> void:
	_load_settings()
	for slider: HSlider in sliders.values():
		slider.value_changed.connect(_update_labels)
		slider.drag_ended.connect(func(_changed): _save_settings())
	_update_labels(0)

func _show_panel(panel: Control) -> void:
	for p in [main_panel, new_game_panel, load_panel, settings_panel]:
		p.visible = p == panel

func _show_main() -> void:
	_show_panel(main_panel)

func _on_settings_pressed() -> void:
	_show_panel(settings_panel)   # de inhoud van dit scherm komt later

func _on_how_to_play_pressed() -> void:
	main_panel.hide()
	var help := HowToPlay.create()
	help.closed.connect(func():
		help.queue_free()
		_show_main())
	add_child(help)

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
	get_tree().change_scene_to_file("res://Map.tscn")

func _update_labels(_value: float) -> void:
	width_label.text = "Width: " + str(int(width_slider.value))
	height_label.text = "Height: " + str(int(height_slider.value))
	ai_label.text = "AI gangs: " + str(int(ai_slider.value))
	troops_label.text = "Starting troops: " + str(int(troops_slider.value))
	reinforce_label.text = "New troops per turn: " + str(int(reinforce_slider.value))

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return   # nog nooit iets ingesteld: de standaardwaarden gelden
	for key in sliders:
		sliders[key].value = config.get_value("game", key, sliders[key].value)

func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in sliders:
		config.set_value("game", key, int(sliders[key].value))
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
		save_list.add_child(_make_text("You have no saved games yet.\nTap Menu while playing to save."))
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
	var id := int(data.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var text := "  Game %d, turn %d\n  %s\n  Map %d x %d, %d AI" % [
		id, int(data.turn), data.saved_text, int(data.grid_width), int(data.grid_height), data.gangs.size() - 1]
	var load_button := _make_button(text, 26, _on_save_chosen.bind(id))
	load_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(load_button)
	row.add_child(_make_button(" Delete ", 24, _ask_delete.bind(row, id)))
	return row

func _on_save_chosen(id: int) -> void:
	var data := SaveGame.load_save(id)
	if data.is_empty():
		_fill_save_list()
		return
	get_tree().set_meta("load_game", data)
	get_tree().change_scene_to_file("res://Map.tscn")

func _ask_delete(row: HBoxContainer, id: int) -> void:
	# De regel verandert in een vraag, zodat je niet per ongeluk een spel wist
	for child in row.get_children():
		child.queue_free()
	var question := _make_text("Delete game %d?" % id)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(question)
	row.add_child(_make_button(" Yes, delete ", 24, func():
		SaveGame.delete_save(id)
		_fill_save_list()))
	row.add_child(_make_button(" No ", 24, _fill_save_list))
