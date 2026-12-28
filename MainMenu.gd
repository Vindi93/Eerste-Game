extends Control

## Het hoofdmenu. De andere schermen komen er los overheen, met het bewegende beeld vaag erachter.

@onready var main_panel: VBoxContainer = $Main

const SHADE := 0.88   # zo donker is de achtergrond van een scherm boven het bewegende beeld

var backdrop := TitleBackdrop.new()

static var intro_seen := false   # de intro speelt alleen als je het spel opent, niet als je uit een spel terugkomt

func _ready() -> void:
	Sound.music("menu")
	add_child(backdrop)
	move_child(backdrop, 0)
	backdrop.show_gang(NewGameScreen.saved_gang())
	main_panel.theme = MenuTheme.create()
	if intro_seen:
		return
	intro_seen = true
	backdrop.play_intro()
	main_panel.modulate.a = 0
	create_tween().tween_property(main_panel, "modulate:a", 1.0, 0.4).set_delay(0.5)

func _show_main() -> void:
	main_panel.show()
	backdrop.show()
	backdrop.set_dimmed(false)

func _open(screen: ListScreen) -> void:
	main_panel.hide()
	backdrop.set_dimmed(true)
	screen.color.a = SHADE
	screen.close_button.pressed.connect(screen.queue_free)
	add_child(screen)

func _on_settings_pressed() -> void:
	_open(SettingsScreen.new(SettingsScreen.Place.MAIN_MENU, get_viewport_rect().size, _show_main))

func _on_stats_pressed() -> void:
	_open(StatsScreen.new(get_viewport_rect().size, _show_main))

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

func _on_new_game_pressed() -> void:
	var screen := NewGameScreen.new(get_viewport_rect().size, _show_main)
	screen.gang_changed.connect(backdrop.show_gang)
	screen.start_pressed.connect(func():
		screen.save_settings()
		for key in screen.values:
			get_tree().set_meta(key, screen.values[key])
		get_tree().set_meta("gang_type", screen.gang_type)
		get_tree().change_scene_to_file("res://Map.tscn"))
	_open(screen)

func _on_load_pressed() -> void:
	_open(LoadScreen.new("Load game", SaveGame.list_saves(), "Load", get_viewport_rect().size, _show_main, _on_save_chosen, true))

func _on_save_chosen(save: Dictionary) -> void:
	var data := SaveGame.load_file(save.path)
	if data.is_empty():
		return
	get_tree().set_meta("load_game", data)
	get_tree().change_scene_to_file("res://Map.tscn")
