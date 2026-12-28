class_name GangPoster
extends Control

## De baas van een gang groot in beeld, met ernaast hoe de gang heet en waar ze goed en slecht in is.
## Met de pijlen onderin blader je naar de vorige of volgende.

signal turned(by: int)

const PICTURE := Vector2(640, 800)
const TEXT_WIDTH := 350.0
const ARROW := Vector2(76, 76)

var _type := ""
var _light := GradientTexture2D.new()   # een lichte plek achter het hoofd, in de kleur van de gang
var _texts := VBoxContainer.new()

func _init(height: float) -> void:
	custom_minimum_size.y = height
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_PASS
	_light.fill = GradientTexture2D.FILL_RADIAL
	_light.fill_from = Vector2(0.7, 0.4)
	_light.fill_to = Vector2(0.7, 1.1)
	_light.gradient = Gradient.new()
	_texts.position = Vector2(24, 18)
	_texts.size.x = TEXT_WIDTH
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
		resized.connect(func(): arrow.position = Vector2(6.0 if by < 0 else size.x - ARROW.x - 6, size.y - ARROW.y - 6))

func show_gang(type: String) -> void:
	_type = type
	for child in _texts.get_children():
		_texts.remove_child(child)
		child.queue_free()
	var short := GangType.short_title(type)
	var title := ListScreen.make_heading(short if short != "" else GangType.title(type), MenuTheme.CREAM, 66)
	title.add_theme_constant_override("line_spacing", 0)
	_texts.add_child(title)
	_texts.add_child(ListScreen.make_label(GangType.INFO[type].club, 24, GangType.INFO[type].color.lightened(0.4)))
	_texts.add_child(ListScreen.make_text(GangType.INFO[type].motto, 21))
	for line in GangType.strengths(type):
		_texts.add_child(ListScreen.make_text("+ " + line, 20, MenuTheme.GREEN))
	for line in GangType.weaknesses(type):
		_texts.add_child(ListScreen.make_text("− " + line, 20, MenuTheme.ORANGE))
	var color: Color = GangType.INFO[type].color
	_light.gradient.set_color(0, color.darkened(0.25))
	_light.gradient.set_color(1, color.darkened(0.82))
	queue_redraw()

func _draw() -> void:
	if _type == "":
		return
	var color: Color = GangType.INFO[_type].color
	draw_texture_rect(_light, Rect2(Vector2.ZERO, size), false)
	var poster := GangDesign.of(_type).picture("poster.webp")
	if poster:
		var tall := PICTURE * (size.y - 16) / PICTURE.y
		draw_texture_rect(poster, Rect2(Vector2(size.x - tall.x + 40, 16), tall), false)
	# Een schaduw links, zodat de tekst goed te lezen is
	var dark := MenuTheme.BACK
	var clear := Color(dark, 0)
	var solid := TEXT_WIDTH * 0.55
	var end := TEXT_WIDTH * 1.45
	draw_rect(Rect2(0, 0, solid, size.y), Color(dark, 0.9))
	draw_polygon([Vector2(solid, 0), Vector2(end, 0), Vector2(end, size.y), Vector2(solid, size.y)],
		[Color(dark, 0.9), clear, clear, Color(dark, 0.9)])
	var edge := MenuTheme.box(Color.TRANSPARENT, color, 2)
	draw_style_box(edge, Rect2(Vector2.ZERO, size))
