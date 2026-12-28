class_name FightSettingsScreen
extends ListScreen

## De instellingen die er voor eigen gevechten toe doen, om tussen twee gevechten door te veranderen.

func _init(screen: Vector2, on_close: Callable) -> void:
	super("Settings", Figure.GOLD, screen, on_close)
	close_button.text = "Back"
	add_box("Sound").add_child(SoundPanel.new())
	add_box("Names in fights").add_child(NamesPanel.new(true))
	var look := add_box("Fight style")
	var style_button := make_button("", func(): pass)
	var update := func(): style_button.text = Style.FIGHTS[Style.fights]
	update.call()
	style_button.custom_minimum_size.y = 90
	style_button.pressed.connect(func():
		var styles := StyleScreen.new("fights", screen, update)
		styles.close_button.pressed.connect(styles.queue_free)
		add_child(styles))
	look.add_child(style_button)
