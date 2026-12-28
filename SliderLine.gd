class_name SliderLine
extends HBoxContainer

## Een regel met een tekst, een schuif en de waarde, zie ListScreen.add_slider.

var slider := HSlider.new()
var _number := ListScreen.make_label("", 22)

func _init(text: String, from: int, to: int, value: int, on_change: Callable, text_width: int, step: int) -> void:
	custom_minimum_size.y = 58
	add_theme_constant_override("separation", 14)
	mouse_filter = Control.MOUSE_FILTER_PASS
	var label := ListScreen.make_label(text, 22 if text_width < 200 else 20)
	label.custom_minimum_size.x = text_width
	add_child(label)
	slider.min_value = from
	slider.max_value = to
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	add_child(slider)
	_number.custom_minimum_size.x = 40
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_number)
	show_value(value)
	slider.value_changed.connect(func(new_value):
		show_value(int(new_value))
		on_change.call(int(new_value)))

func show_value(value: int) -> void:
	slider.set_value_no_signal(value)
	_number.text = str(value)
