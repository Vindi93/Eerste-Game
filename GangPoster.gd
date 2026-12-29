class_name GangPoster
extends Control

## De baas van een gang groot in beeld, in zijn eigen bewegende scène, met eronder hoe de gang heet en waar ze goed en slecht in is.
## Met de pijlen aan de zijkant blader je naar de vorige of volgende.

signal turned(by: int)

const TEXT_MARGIN := 32
const ARROW := Vector2(76, 76)

var _type := ""
var _scene := DonPicture.new(GangTile.SCENE_TOP)
var _shade := Control.new()   # het donker achter de tekst en de rand, over de scène heen
var _texts := VBoxContainer.new()

func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, TEXT_MARGIN)
	_texts.alignment = BoxContainer.ALIGNMENT_END
	_texts.resized.connect(_shade.queue_redraw)
	_texts.add_theme_constant_override("separation", 7)
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	for layer in [_scene, _shade, _texts]:
		add_child(layer)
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
	_scene.show_gang(type)
	_shade.queue_redraw()

func _draw_shade() -> void:
	if _type == "":
		return
	var color: Color = GangType.INFO[_type].color
	# Onderaan donker, zodat de tekst goed te lezen is
	var used := _texts.get_combined_minimum_size().y + TEXT_MARGIN
	var top := maxf(0, size.y - used - 180)
	var solid := size.y - used + 40
	var dark := Color(MenuTheme.BACK, 0.88)
	var clear := Color(MenuTheme.BACK, 0)
	_shade.draw_polygon([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, solid), Vector2(0, solid)], [clear, clear, dark, dark])
	_shade.draw_rect(Rect2(0, solid, size.x, size.y - solid), dark)
	var edge := MenuTheme.box(Color.TRANSPARENT, color, 2)
	_shade.draw_style_box(edge, Rect2(Vector2.ZERO, size))
