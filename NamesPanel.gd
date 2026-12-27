class_name NamesPanel
extends VBoxContainer

## Knoppen om te kiezen van wie je in gevechten de naam ziet, zie FightNames.

const TINT := Color("8d5fd3")

func _init() -> void:
	add_theme_constant_override("separation", 14)
	_fill()

func _fill() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_add_choices("Fights in the city", FightNames.fights, func(choice): FightNames.fights = choice)
	var space := Control.new()
	space.custom_minimum_size.y = 10
	add_child(space)
	_add_choices("Custom fights", FightNames.custom_fights, func(choice): FightNames.custom_fights = choice)

func _add_choices(title: String, chosen: String, choose: Callable) -> void:
	add_child(ListScreen.make_label(title, 30))
	add_child(ListScreen.make_choices(FightNames.TITLES.keys().map(func(choice):
		return [FightNames.TITLES[choice], choice == chosen, true, func():
			choose.call(choice)
			FightNames.save_settings()
			_fill()]), 2, TINT))
