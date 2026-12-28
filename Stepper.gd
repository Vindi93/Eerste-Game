class_name Stepper
extends PanelContainer

## Een getal met een min en een plus ernaast. on_step krijgt -1 of 1.

const WIDTH := 150.0

var _number := ListScreen.make_heading("", MenuTheme.CREAM, 26)
var _buttons := {}   # -1 of 1 -> knop

func _init(on_step: Callable) -> void:
	custom_minimum_size = Vector2(WIDTH, 54)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_stylebox_override("panel", MenuTheme.box(MenuTheme.FIELD, MenuTheme.FIELD_EDGE, 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for by in [-1, 1]:
		var button := ListScreen.make_cover(on_step.bind(by))
		button.custom_minimum_size.x = 52
		button.draw.connect(func(): MenuIcon.draw(button, "minus" if by < 0 else "plus", button.size / 2, 24,
			MenuTheme.OFF_EDGE if button.disabled else MenuTheme.CREAM))
		_buttons[by] = button
		row.add_child(button)
	row.add_child(_number)
	row.move_child(_number, 1)

func show_value(value: int, can_less: bool, can_more: bool) -> void:
	_number.text = str(value)
	_buttons[-1].disabled = not can_less
	_buttons[1].disabled = not can_more
	for button: Button in _buttons.values():
		button.queue_redraw()
