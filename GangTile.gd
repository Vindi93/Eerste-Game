class_name GangTile
extends Control

## Een vlak in de kleur van een gang met haar Don erin en onderaan tekst, zoals op een affiche. Met
## animate() speelt er een bewegende scène om hem heen, zie DonPicture.

const POSTER := Vector2(640, 800)
const TITLE_ROOM := 16.0
const SCENE_TOP := 110.0       # zoveel van de scène valt er boven af, zodat zijn gezicht boven de tekst staat
const SCENE_RATE := 12.0

var _type: String
var _don: String
var _edge: Color
var _light: Texture2D
var _chosen := false
var _scene: DonPicture
var _shade := Control.new()   # het donker achter de tekst en de rand, over de Don heen
var _texts := VBoxContainer.new()

func _init(type: String, don: String, color: Color, height: float) -> void:
	_type = type
	_don = don
	_edge = color
	_light = make_light(color, Vector2(0.5, 0.4))
	custom_minimum_size.y = height
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_texts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_texts.alignment = BoxContainer.ALIGNMENT_END
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.add_theme_constant_override("separation", -2)
	_texts.resized.connect(_shade.queue_redraw)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	add_child(_texts)

## Vervangt het stilstaande plaatje door de scène van deze gang
func animate() -> void:
	_scene = DonPicture.new(SCENE_TOP, SCENE_RATE)
	add_child(_scene)
	move_child(_scene, 0)
	_scene.show_gang(_type)

func add_title(text: String, font_size: int, color: Color) -> void:
	_add(ListScreen.make_heading(text, color, font_size))

func add_line(text: String, font_size := 19, color := MenuTheme.CREAM) -> void:
	_add(ListScreen.make_text(text, font_size, color))

func _add(label: Label) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.max_lines_visible = 2
	_texts.add_child(label)

func show_chosen(chosen: bool) -> void:
	_chosen = chosen
	_shade.queue_redraw()

## Een kruisje in de hoek om de bende weg te halen
func add_remove(action: Callable) -> void:
	var button := ListScreen.make_cover(action)
	button.size = Vector2.ONE * 54
	button.draw.connect(func():
		button.draw_circle(Vector2(32, 22), 17, Color(MenuTheme.BACK, 0.65), true, -1, true)
		MenuIcon.draw(button, "close", Vector2(32, 22), 24, MenuTheme.CREAM))
	add_child(button)
	resized.connect(func(): button.position.x = size.x - button.size.x)

## Een lichte plek achter het hoofd, in de kleur van de gang
static func make_light(color: Color, at: Vector2) -> Texture2D:
	var light := GradientTexture2D.new()
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = at
	light.fill_to = at + Vector2(0, 0.7)
	light.gradient = Gradient.new()
	light.gradient.set_color(0, color.darkened(0.25))
	light.gradient.set_color(1, color.darkened(0.82))
	return light

func _draw() -> void:
	if _scene:
		return
	draw_texture_rect(_light, Rect2(Vector2.ZERO, size), false)
	var design := GangDesign.of(_type)
	# Alleen van de eerste Don is er een affiche, van een andere is er wel een foto
	var picture := design.picture("poster.webp" if _don == design.dons()[0].id else "mug_%s.webp" % _don)
	if picture:
		var tall := picture.get_size() * (size.y * 0.96) / picture.get_size().y
		draw_texture_rect(picture, Rect2(Vector2((size.x - tall.x) / 2, size.y * 0.04), tall), false)

func _draw_shade() -> void:
	# Onderaan donker, zodat de tekst goed te lezen is
	var used := _texts.get_combined_minimum_size().y + TITLE_ROOM
	var top := maxf(0, size.y - used * 1.3)
	var solid := size.y - used * 0.65
	var dark := Color(MenuTheme.BACK, 0.88)
	var clear := Color(MenuTheme.BACK, 0)
	_shade.draw_polygon([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, solid), Vector2(0, solid)], [clear, clear, dark, dark])
	_shade.draw_rect(Rect2(0, solid, size.x, size.y - solid), dark)
	_shade.draw_style_box(MenuTheme.box(Color.TRANSPARENT, MenuTheme.GOLD if _chosen else _edge, 5 if _chosen else 2), Rect2(Vector2.ZERO, size))
