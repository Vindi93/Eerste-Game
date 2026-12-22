class_name ListScreen
extends ColorRect

## Schermvullende lijst met een titel erboven en een knop Close eronder.

var list := VBoxContainer.new()
var scroll := ScrollContainer.new()

func _init(title: String, title_color: Color, screen: Vector2, on_close: Callable) -> void:
	color = Color(0.08, 0.08, 0.1)
	size = screen

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var heading := make_label(title, 34, title_color)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(heading)

	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 100)
	close.add_theme_font_size_override("font_size", 30)
	close.pressed.connect(on_close)
	vbox.add_child(close)

## Zet de lijst terug op een eerdere plek, bijvoorbeeld na een aankoop
func scroll_to(value: int) -> void:
	# Pas na twee frames is bekend hoe lang de lijst is
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = value

static func make_label(text: String, font_size: int, text_color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	return label

## Tekst die over meerdere regels mag lopen
static func make_text(text: String, font_size: int, text_color := Color.WHITE) -> Label:
	var label := make_label(text, font_size, text_color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

static func make_button(text: String, action: Callable, enabled := true, text_color := Color.WHITE) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(0, 70)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een knop beginnen met scrollen
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", text_color)
	button.pressed.connect(action)
	return button

## Achtergrond van één regel in de lijst
static func make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS   # zodat je overal kunt scrollen
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.17, 0.22)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	return panel
