class_name Switch
extends Button

## Een schakelaar die aan of uit staat. Bij aantikken krijgt on_change de nieuwe stand.

const SIZE := Vector2(84, 42)

var _on: bool

func _init(on: bool, on_change: Callable) -> void:
	_on = on
	flat = true
	custom_minimum_size = Vector2(SIZE.x, 56)
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook hier beginnen met scrollen
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(func():
		show_on(not _on)
		on_change.call(_on))

func show_on(on: bool) -> void:
	_on = on
	queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2(size.x - SIZE.x, (size.y - SIZE.y) / 2), SIZE)
	var back := StyleBoxFlat.new()
	back.bg_color = MenuTheme.GOLD if _on else MenuTheme.TRACK
	back.set_corner_radius_all(int(SIZE.y / 2))
	draw_style_box(back, area)
	draw_circle(Vector2(area.end.x - SIZE.y / 2 if _on else area.position.x + SIZE.y / 2, area.get_center().y), 17,
		MenuTheme.DARK_TEXT if _on else MenuTheme.CREAM, true, -1, true)
