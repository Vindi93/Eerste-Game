class_name InfoCard
extends Panel

## Het kaartje dat verschijnt als je iets op de kaart aantikt, en uitlegt wat het is.
## Bij een gebouw opent een tik op het kaartje een scherm met alles erover. Met het kruisje, of bij een
## kaartje zonder gebouw met een tik waar je wilt, haal je het weg.

signal opened   # het gebouw op het kaartje is aangetikt, het kaartje blijft dan staan

const PICTURE := 60.0
const PADDING := 16.0
const TITLE_SIZE := 26
const TEXT_SIZE := 20
const CROSS := 72.0                  # zo groot is de hoek waarin een tik het kruisje raakt
const LINK := Color("1f7a8c")
const NOBODY := Color("8a8496")

var _scale := 1.0
var _type := ""
var _face := []                   # het type van de bende en het gezicht, zie Mugshot. Leeg = een pictogram
var _color := Color.TRANSPARENT   # doorzichtig = geen plaatje
var _opens := false               # of er iets opengaat als je op het kaartje tikt
var _labels: Array[Label] = []    # titel, eigenaar, uitleg en wat een tik doet

## Met scale maak je alles op het kaartje kleiner, behalve de breedte
func _init(width: float, scale_factor := 1.0) -> void:
	_scale = scale_factor
	size = Vector2(width, 0)
	hide()
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(roundi(22 * _scale))
	add_theme_stylebox_override("panel", style)
	for entry in [[TITLE_SIZE, CityMap.INK], [TEXT_SIZE, Color("5a5468")], [TEXT_SIZE, Color("5a5468")], [TEXT_SIZE, LINK]]:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", roundi(entry[0] * _scale))
		label.add_theme_color_override("font_color", entry[1])
		label.add_theme_constant_override("line_spacing", -2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true   # anders bepaalt het label zelf zijn hoogte, zie _show
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_labels.append(label)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var on_cross: bool = event.position.x > size.x - CROSS and event.position.y < CROSS
		if _opens and not on_cross:
			opened.emit()
		else:
			hide()

## Alleen tekst, zonder plaatje
func show_message(title: String, text: String) -> void:
	_face = []
	_opens = false
	_show([title, "", text, ""], "", Color.TRANSPARENT)

## Een plek op de kaart. Staat er een groep, dan zie je op het plaatje haar leider.
## link is wat er gebeurt als je op het kaartje tikt, of "" als er niets opengaat.
func show_place(node: MapNode, details: String, text: String, leader: GangMember = null, link := "") -> void:
	_opens = link != ""
	var title := "Bridge" if node.is_bridge else "Park" if node.is_park else "Houses" if node.building == "" else node.heading()
	_face = [node.owner.type, Mugshot.key_of(leader, node.owner.type)] if leader else []
	var icon := CityPlan.BRIDGE if node.is_bridge else GangType.icon(node.home.type) if node.home else node.building
	_show([title, details, text, link], icon, node.owner.color if node.owner else NOBODY)

func _show(texts: Array, type: String, color: Color) -> void:
	_type = type
	_color = color
	var padding := PADDING * _scale
	var picture := PICTURE * _scale
	var left := padding if color.a == 0 else padding * 2 + picture
	var y := 12.0 * _scale
	for i in range(_labels.size()):
		var label := _labels[i]
		label.text = texts[i]
		label.visible = texts[i] != ""
		if not label.visible:
			continue
		# De titel laat rechts ruimte vrij voor het kruisje
		var width := size.x - left - (44.0 * _scale if i == 0 else padding)
		var font_size := label.get_theme_font_size("font_size")
		var font := label.get_theme_font("font")
		var lines := roundi(font.get_multiline_string_size(texts[i], HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y / font.get_height(font_size))
		label.position = Vector2(left, y)
		label.size = Vector2(width, lines * (font.get_height(font_size) - 2) + 2)
		y += label.size.y
	size.y = maxf(y + 12 * _scale, 0.0 if color.a == 0 else picture + padding * 2)
	show()
	queue_redraw()

func _picture_rect() -> Rect2:
	return Rect2(Vector2.ONE * PADDING * _scale, Vector2.ONE * PICTURE * _scale)

func _draw() -> void:
	var cross := Vector2(size.x - 24 * _scale, 25 * _scale)
	for way in [Vector2(7, 7), Vector2(7, -7)]:
		draw_line(cross - way * _scale, cross + way * _scale, NOBODY, 3 * _scale, true)
	if _color.a == 0:
		return
	var rect := _picture_rect()
	var style := StyleBoxFlat.new()
	style.bg_color = _color
	style.set_corner_radius_all(roundi(14 * _scale))
	draw_style_box(style, rect)
	if not _face.is_empty():
		Mugshot.draw(self, _face[0], _face[1], rect.grow(-4 * _scale), _color)
		return
	BuildingIcon.draw(self, _type, rect.get_center(), 36 * _scale, Color.WHITE, _color)
