class_name InfoCard
extends Panel

## Het kaartje dat verschijnt als je iets op de kaart aantikt, en uitlegt wat het is.
## Tik op het kaartje om het weg te halen.

const PICTURE := 76.0
const PADDING := 16.0
const NOBODY := Color("8a8496")

var _type := ""
var _color := Color.TRANSPARENT   # doorzichtig = geen plaatje
var _labels: Array[Label] = []    # titel, eigenaar en uitleg

func _init(width: float) -> void:
	size = Vector2(width, 0)
	hide()
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(22)
	add_theme_stylebox_override("panel", style)
	for entry in [[26, CityMap.INK], [20, Color("5a5468")], [20, Color("5a5468")]]:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", entry[0])
		label.add_theme_color_override("font_color", entry[1])
		label.add_theme_constant_override("line_spacing", -2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true   # anders bepaalt het label zelf zijn hoogte, zie _show
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_labels.append(label)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hide()

## Alleen tekst, zonder plaatje
func show_message(title: String, text: String) -> void:
	_show([title, "", text], "", Color.TRANSPARENT)

## Een plek op de kaart. type is een gebouw uit Building, CityPlan.BRIDGE of "" voor gewone huizen.
func show_place(type: String, level: int, owner_color: Color, details: String, text: String) -> void:
	var title := "Houses" if type == "" else "Bridge" if type == CityPlan.BRIDGE \
		else Building.title(type) if Building.is_neutral(type) \
		else "%s, level %d" % [Building.title(type), level]
	_show([title, details, text], type, owner_color if owner_color.a > 0 else NOBODY)

func _show(texts: Array, type: String, color: Color) -> void:
	_type = type
	_color = color
	var left := PADDING if color.a == 0 else PADDING * 2 + PICTURE
	var y := 12.0
	for i in range(_labels.size()):
		var label := _labels[i]
		label.text = texts[i]
		label.visible = texts[i] != ""
		if not label.visible:
			continue
		# De titel laat rechts ruimte vrij voor het kruisje
		var width := size.x - left - (44.0 if i == 0 else PADDING)
		var font_size := label.get_theme_font_size("font_size")
		var font := label.get_theme_font("font")
		var lines := roundi(font.get_multiline_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y / font.get_height(font_size))
		label.position = Vector2(left, y)
		label.size = Vector2(width, lines * (font.get_height(font_size) - 2) + 2)
		y += label.size.y
	size.y = maxf(y + 12, 0.0 if color.a == 0 else PICTURE + PADDING * 2)
	show()
	queue_redraw()

func _draw() -> void:
	var cross := Vector2(size.x - 24, 25)
	for way in [Vector2(7, 7), Vector2(7, -7)]:
		draw_line(cross - way, cross + way, NOBODY, 3, true)
	if _color.a == 0:
		return
	var rect := Rect2(PADDING, PADDING, PICTURE, PICTURE)
	var style := StyleBoxFlat.new()
	style.bg_color = _color
	style.set_corner_radius_all(18)
	draw_style_box(style, rect)
	BuildingIcon.draw(self, _type, rect.get_center(), 46, Color.WHITE, _color)
