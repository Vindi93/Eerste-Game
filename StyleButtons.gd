class_name StyleButtons
extends HBoxContainer

## Twee knoppen met de gekozen stijl van de speelmap en van de gevechten. Aantikken opent een
## scherm met voorbeelden, zie StyleScreen.

var _map := _make_button("map")
var _fights := _make_button("fights")

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(_map)
	add_child(_fights)
	# De keuze kan ook in een ander menu veranderd zijn
	visibility_changed.connect(_update)
	_update()

func _make_button(part: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 84)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = 1.0
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(_open.bind(part))
	return button

func _update() -> void:
	_map.text = "Map style\n" + Style.MAPS[Style.map]
	_fights.text = "Fight style\n" + Style.FIGHTS[Style.fights]

func _open(part: String) -> void:
	# Op een eigen laag, zodat het scherm boven het hele menu staat
	var layer := CanvasLayer.new()
	var screen := StyleScreen.new(part, get_viewport_rect().size, func():
		layer.queue_free()
		_update())
	layer.add_child(screen)
	add_child(layer)
