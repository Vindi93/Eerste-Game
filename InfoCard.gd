class_name InfoCard
extends Panel

## Het kaartje onder de kaart: legt uit wat je hebt aangetikt, of wat je kunt doen.

const HEIGHT := 156.0
const PICTURE := 100.0
const NOBODY := Color("8a8496")

var _type := ""
var _color := Color.TRANSPARENT   # doorzichtig = geen plaatje
var _title := Label.new()
var _details := Label.new()
var _text := Label.new()
var _column := VBoxContainer.new()

func _init(width: float) -> void:
	size = Vector2(width, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(24)
	add_theme_stylebox_override("panel", style)

	_column.add_theme_constant_override("separation", 0)
	add_child(_column)
	for entry in [[_title, 28, CityMap.INK], [_details, 22, Color("5a5468")], [_text, 22, Color("5a5468")]]:
		var label: Label = entry[0]
		label.add_theme_font_size_override("font_size", entry[1])
		label.add_theme_color_override("font_color", entry[2])
		label.add_theme_constant_override("line_spacing", -2)
		_column.add_child(label)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Alleen tekst, zonder plaatje
func show_message(title: String, text: String) -> void:
	_show(title, "", text, "", Color.TRANSPARENT)

## Een plek op de kaart. type is een gebouw uit Building, CityPlan.BRIDGE of "" voor gewone huizen.
func show_place(type: String, level: int, owner_color: Color, details: String, text: String) -> void:
	_show("Houses" if type == "" else "Bridge" if type == CityPlan.BRIDGE
		else Building.title(type) if Building.is_neutral(type)
		else "%s, level %d" % [Building.title(type), level], details, text, type,
		owner_color if owner_color.a > 0 else NOBODY)

func _show(title: String, details: String, text: String, type: String, color: Color) -> void:
	_type = type
	_color = color
	_title.text = title
	_details.text = details
	_details.visible = details != ""
	_text.text = text
	_text.visible = text != ""
	var left := 24.0 if color.a == 0 else PICTURE + 48.0
	_column.position = Vector2(left, 14)
	_column.size = Vector2(size.x - left - 20, HEIGHT - 40)
	queue_redraw()

func _draw() -> void:
	if _color.a == 0:
		return
	var rect := Rect2(24, (HEIGHT - PICTURE) / 2, PICTURE, PICTURE)
	var style := StyleBoxFlat.new()
	style.bg_color = _color
	style.set_corner_radius_all(20)
	draw_style_box(style, rect)
	BuildingIcon.draw(self, _type, rect.get_center(), 60, Color.WHITE, _color)
