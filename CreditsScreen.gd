class_name CreditsScreen
extends ListScreen

## Waar het spel mee gemaakt is. Godot mag je zonder logo gebruiken, maar de licentietekst moet wel
## ergens in het spel staan. Dat geldt ook voor het lettertype.

func _init(screen: Vector2, on_close: Callable) -> void:
	super("Credits", Figure.GOLD, screen, on_close)
	split([1, 1, 1])
	_add("Godot Engine", "This game is made with Godot Engine, version %s." % Engine.get_version_info().string, Engine.get_license_text())
	use_column(1)
	_add("Anton", "The typeface of the title and the menu buttons.", FileAccess.get_file_as_string("res://menu/Anton-OFL.txt"))
	use_column(2)
	var parts := PackedStringArray()
	for part in Engine.get_copyright_info():
		parts.append(part.name)
	_add("Parts of Godot Engine", "Godot Engine uses software by others, each with its own license.", "\n".join(parts))

func _add(title: String, about: String, license: String) -> void:
	var box := add_box(title)
	box.add_child(make_text(about, 22))
	box.add_child(make_text(license, 18, MenuTheme.DIM))
