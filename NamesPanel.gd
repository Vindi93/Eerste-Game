class_name NamesPanel
extends VBoxContainer

## Knoppen om te kiezen van wie je in gevechten de naam ziet, zie FightNames.

const TINT := Color("8d5fd3")

var _only_custom: bool

## only_custom = alleen de keuze voor eigen gevechten
func _init(only_custom := false) -> void:
	_only_custom = only_custom
	add_theme_constant_override("separation", 14)
	_fill()

func _fill() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if not _only_custom:
		_add_choices("Fights in the city", FightNames.fights, func(choice): FightNames.fights = choice)
		var space := Control.new()
		space.custom_minimum_size.y = 10
		add_child(space)
	_add_choices("" if _only_custom else "Custom fights", FightNames.custom_fights, func(choice): FightNames.custom_fights = choice)

func _add_choices(title: String, chosen: String, choose: Callable) -> void:
	if title != "":
		add_child(ListScreen.make_label(title, 30))
	add_child(ListScreen.make_choices(FightNames.TITLES.keys().map(func(choice):
		return [FightNames.TITLES[choice], choice == chosen, true, func():
			choose.call(choice)
			FightNames.save_settings()
			_fill()]), 2, TINT))
