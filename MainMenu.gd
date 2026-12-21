extends Control

@onready var width_slider: HSlider = $VBox/WidthSlider
@onready var height_slider: HSlider = $VBox/HeightSlider
@onready var ai_slider: HSlider = $VBox/AISlider
@onready var width_label: Label = $VBox/WidthLabel
@onready var height_label: Label = $VBox/HeightLabel
@onready var ai_label: Label = $VBox/AILabel

func _ready() -> void:
	width_slider.value_changed.connect(_update_labels)
	height_slider.value_changed.connect(_update_labels)
	ai_slider.value_changed.connect(_update_labels)
	_update_labels(0)

func _update_labels(_value: float) -> void:
	width_label.text = "Breedte: " + str(int(width_slider.value))
	height_label.text = "Hoogte: " + str(int(height_slider.value))
	ai_label.text = "Aantal AI: " + str(int(ai_slider.value))

func _on_start_pressed() -> void:
	var tree = get_tree()
	tree.set_meta("grid_width", int(width_slider.value))
	tree.set_meta("grid_height", int(height_slider.value))
	tree.set_meta("ai_count", int(ai_slider.value))
	
	print("Menu waarden: ", int(width_slider.value), "x", int(height_slider.value), " AI:", int(ai_slider.value))
	tree.change_scene_to_file("res://Map.tscn")


func _on_start_button_pressed() -> void:
	pass # Replace with function body.
