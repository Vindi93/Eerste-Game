class_name TickBox
extends Button

## Een vakje om aan te vinken, met tekst ernaast, groot genoeg voor een vinger.

const BOX := 30.0

func _init(label: String, ticked: bool, area: Vector2) -> void:
	text = label
	size = area
	toggle_mode = true
	button_pressed = ticked
	focus_mode = Control.FOCUS_NONE
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_size_override("font_size", 17)
	add_theme_constant_override("line_spacing", -3)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.WHITE
		style.set_corner_radius_all(16)
		style.content_margin_left = BOX + 20
		add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, CityMap.INK)

func _draw() -> void:
	var box := Rect2(11, (size.y - BOX) / 2, BOX, BOX)
	var style := StyleBoxFlat.new()
	style.bg_color = CityMap.INK if button_pressed else Color.WHITE
	style.border_color = CityMap.INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	draw_style_box(style, box)
	if button_pressed:
		draw_polyline([box.position + Vector2(7, 15), box.position + Vector2(13, 21), box.position + Vector2(23, 9)], Color.WHITE, 4, true)
