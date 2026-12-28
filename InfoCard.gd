class_name InfoCard
extends Panel

## Het kaartje dat verschijnt als je iets op de kaart aantikt, en uitlegt wat het is.
## Bij een gebouw opent een tik op het kaartje een scherm met alles erover. Met het kruisje, of bij een
## kaartje zonder gebouw met een tik waar je wilt, haal je het weg.

signal opened   # het gebouw op het kaartje is aangetikt, het kaartje blijft dan staan

const FACE := Vector2(88, 110)
const ICON := 88.0
const PADDING := 16.0
const TITLE_SIZE := 29
const OWNER_SIZE := 21
const TEXT_SIZE := 19
const CROSS := 56.0                  # zo groot is de hoek waarin een tik het kruisje raakt
const OPEN_BUTTON := Vector2(124, 66)
const NOBODY := Color("8a8496")

var _type := ""
var _face := []                   # het type van de bende en het gezicht, zie Mugshot. Leeg = een pictogram
var _color := Color.TRANSPARENT   # doorzichtig = geen plaatje
var _tags: Array = []             # korte feiten in een vakje: [tekst, kleur]
var _tags_at := Vector2.ZERO
var _labels: Array[Label] = []    # titel, eigenaar en uitleg
var _open := Button.new()

func _init(width: float) -> void:
	size = Vector2(width, 0)
	theme = MenuTheme.create()
	hide()
	add_theme_stylebox_override("panel", MenuTheme.box(Color(MenuTheme.BAR, 0.97), MenuTheme.CARD_EDGE))
	for entry in [[TITLE_SIZE, MenuTheme.GOLD], [OWNER_SIZE, MenuTheme.CREAM], [TEXT_SIZE, MenuTheme.DIM]]:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", entry[0])
		label.add_theme_color_override("font_color", entry[1])
		label.add_theme_constant_override("line_spacing", -2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true   # anders bepaalt het label zelf zijn hoogte, zie _show
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		_labels.append(label)
	_labels[0].add_theme_font_override("font", TitleLogo.FONT)
	_open.theme_type_variation = MenuTheme.GOLD_BUTTON
	_open.add_theme_font_size_override("font_size", 25)
	_open.focus_mode = Control.FOCUS_NONE
	_open.size = OPEN_BUTTON
	_open.pressed.connect(opened.emit)
	add_child(_open)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var on_cross: bool = event.position.x > size.x - CROSS and event.position.y < CROSS
		if _open.visible and not on_cross:
			opened.emit()
		else:
			hide()

## Alleen tekst, zonder plaatje
func show_message(title: String, text: String) -> void:
	_face = []
	_open.hide()
	_show([title, "", text], [], "", Color.TRANSPARENT)

## Een plek op de kaart. Staat er een groep, dan zie je op het plaatje haar leider.
## button is wat er op de knop staat, of "" als er niets opengaat.
func show_place(node: MapNode, details: String, text: String, tags: Array, leader: GangMember = null, button := "") -> void:
	_open.visible = button != ""
	_open.text = button
	_face = [node.owner.type, Mugshot.key_of(leader, node.owner.type)] if leader else []
	var icon := CityPlan.BRIDGE if node.is_bridge else GangType.icon(node.home.type) if node.home else node.building
	_show([node.place_name(), details, text], tags, icon, node.owner.color if node.owner else NOBODY)

func _show(texts: Array, tags: Array, type: String, color: Color) -> void:
	_type = type
	_color = color
	_tags = tags
	var picture := Vector2.ZERO if color.a == 0 else FACE if not _face.is_empty() else Vector2.ONE * ICON
	var left := PADDING + 6 + (0.0 if color.a == 0 else picture.x + PADDING)
	var right := size.x - PADDING - (OPEN_BUTTON.x + PADDING if _open.visible else 0.0)
	var y := PADDING - 6
	for i in range(_labels.size()):
		var label := _labels[i]
		label.text = texts[i].to_upper() if i == 0 else texts[i]
		if i == 2 and not tags.is_empty():   # de vakjes komen boven de uitleg
			_tags_at = Vector2(left, y + 6)
			y += 42
		label.visible = texts[i] != ""
		if not label.visible:
			continue
		# Naast het kruisje blijft ruimte vrij
		var width := minf(right, size.x - CROSS) - left if i == 0 else right - left
		var font_size := label.get_theme_font_size("font_size")
		var font := TitleLogo.FONT if i == 0 else ThemeDB.fallback_font
		var lines := roundi(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y / font.get_height(font_size))
		label.position = Vector2(left, y)
		label.size = Vector2(width, lines * (font.get_height(font_size) - 2) + 2)
		y += label.size.y
	size.y = maxf(y + PADDING - 4, picture.y + PADDING * 2 if color.a > 0 else 0.0)
	_open.position = Vector2(size.x - PADDING - OPEN_BUTTON.x, maxf((size.y - OPEN_BUTTON.y) / 2, CROSS - 8))
	show()
	queue_redraw()

func _draw() -> void:
	MenuIcon.draw(self, "close", Vector2(size.x - 26, 26), 24, NOBODY)
	MenuTheme.draw_stripe(self, size.y, _color if _color.a > 0 else MenuTheme.GOLD)
	if _color.a == 0:
		return
	var place := Vector2(PADDING + 6, PADDING)
	if _face.is_empty():
		var rect := Rect2(place, Vector2.ONE * ICON)
		draw_style_box(MenuTheme.box(_color, _color), rect)
		BuildingIcon.draw(self, _type, rect.get_center(), 54, Color.WHITE, _color)
	else:
		Mugshot.draw(self, _face[0], _face[1], Rect2(place, FACE), _color)
	var x := _tags_at.x
	for tag in _tags:
		var width := ThemeDB.fallback_font.get_string_size(tag[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x + 20
		draw_style_box(MenuTheme.box(Color("28213f"), Color("28213f")), Rect2(x, _tags_at.y, width, 31))
		draw_string(ThemeDB.fallback_font, Vector2(x + 10, _tags_at.y + 22), tag[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, tag[1])
		x += width + 8
