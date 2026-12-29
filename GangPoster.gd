class_name GangPoster
extends Control

## De baas van een gang groot in beeld, met eronder hoe de gang heet en waar ze goed en slecht in is.
## Met de pijlen aan de zijkant blader je naar de vorige of volgende.

signal turned(by: int)

const PICTURE := Vector2(640, 800)
const TEXT_MARGIN := 32
const ARROW := Vector2(76, 76)

var _type := ""
var _light: Texture2D   # een lichte plek achter het hoofd, in de kleur van de gang
var _texts := VBoxContainer.new()

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_PASS
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, TEXT_MARGIN)
	_texts.alignment = BoxContainer.ALIGNMENT_END
	_texts.resized.connect(queue_redraw)
	_texts.add_theme_constant_override("separation", 7)
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_texts)
	for by in [-1, 1]:
		var arrow := ListScreen.make_cover(turned.emit.bind(by))
		arrow.size = ARROW
		arrow.draw.connect(func():
			arrow.draw_style_box(MenuTheme.box(Color(MenuTheme.BACK, 0.6), Color.TRANSPARENT), Rect2(Vector2.ZERO, ARROW).grow(-10))
			MenuIcon.draw(arrow, "back" if by < 0 else "next", ARROW / 2, 44, MenuTheme.CREAM))
		add_child(arrow)
		resized.connect(func(): arrow.position = Vector2(6.0 if by < 0 else size.x - ARROW.x - 6, size.y * 0.36))

func show_gang(type: String) -> void:
	_type = type
	for child in _texts.get_children():
		_texts.remove_child(child)
		child.queue_free()
	var title := ListScreen.make_heading(GangType.nickname(type), MenuTheme.CREAM, 78)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texts.add_child(title)
	_texts.add_child(ListScreen.make_label(GangType.INFO[type].club, 27, GangType.INFO[type].color.lightened(0.4)))
	_texts.add_child(ListScreen.make_text(GangType.INFO[type].motto, 22))
	for line in GangType.strengths(type):
		_texts.add_child(ListScreen.make_text("+ " + line, 21, MenuTheme.GREEN))
	for line in GangType.weaknesses(type):
		_texts.add_child(ListScreen.make_text("− " + line, 21, MenuTheme.ORANGE))
	_light = GangTile.make_light(GangType.INFO[type].color, Vector2(0.7, 0.4))
	queue_redraw()

func _draw() -> void:
	if _type == "":
		return
	var color: Color = GangType.INFO[_type].color
	draw_texture_rect(_light, Rect2(Vector2.ZERO, size), false)
	var poster := GangDesign.of(_type).picture("poster.webp")
	if poster:
		var tall := PICTURE * maxf(size.y * 0.88 / PICTURE.y, size.x * 0.8 / PICTURE.x)
		draw_texture_rect(poster, Rect2(Vector2((size.x - tall.x) / 2, size.y * 0.02), tall), false)
	# Onderaan donker, zodat de tekst goed te lezen is
	var used := _texts.get_combined_minimum_size().y + TEXT_MARGIN
	var top := maxf(0, size.y - used - 180)
	var solid := size.y - used + 40
	var dark := Color(MenuTheme.BACK, 0.92)
	var clear := Color(MenuTheme.BACK, 0)
	draw_polygon([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, solid), Vector2(0, solid)], [clear, clear, dark, dark])
	draw_rect(Rect2(0, solid, size.x, size.y - solid), dark)
	var edge := MenuTheme.box(Color.TRANSPARENT, color, 2)
	draw_style_box(edge, Rect2(Vector2.ZERO, size))
