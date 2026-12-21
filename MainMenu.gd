extends Control

@onready var width_slider: HSlider = $VBox/WidthSlider
@onready var height_slider: HSlider = $VBox/HeightSlider
@onready var ai_slider: HSlider = $VBox/AISlider
@onready var width_label: Label = $VBox/WidthLabel
@onready var height_label: Label = $VBox/HeightLabel
@onready var ai_label: Label = $VBox/AILabel
@onready var troops_slider: HSlider = $VBox/TroopsSlider
@onready var troops_label: Label = $VBox/TroopsLabel
@onready var reinforce_slider: HSlider = $VBox/ReinforceSlider
@onready var reinforce_label: Label = $VBox/ReinforceLabel

func _ready() -> void:
	width_slider.value_changed.connect(_update_labels)
	height_slider.value_changed.connect(_update_labels)
	ai_slider.value_changed.connect(_update_labels)
	troops_slider.value_changed.connect(_update_labels)
	reinforce_slider.value_changed.connect(_update_labels)
	_update_labels(0)

func _update_labels(_value: float) -> void:
	width_label.text = "Breedte: " + str(int(width_slider.value))
	height_label.text = "Hoogte: " + str(int(height_slider.value))
	ai_label.text = "Aantal AI: " + str(int(ai_slider.value))
	troops_label.text = "Starttroepen: " + str(int(troops_slider.value))
	reinforce_label.text = "Nieuwe troepen per beurt: " + str(int(reinforce_slider.value))

func _on_start_pressed() -> void:
	var tree = get_tree()
	tree.set_meta("grid_width", int(width_slider.value))
	tree.set_meta("grid_height", int(height_slider.value))
	tree.set_meta("ai_count", int(ai_slider.value))
	tree.set_meta("start_troops", int(troops_slider.value))
	tree.set_meta("reinforcements", int(reinforce_slider.value))
	
	print("Menu waarden: ", int(width_slider.value), "x", int(height_slider.value), " AI:", int(ai_slider.value))
	tree.change_scene_to_file("res://Map.tscn")

