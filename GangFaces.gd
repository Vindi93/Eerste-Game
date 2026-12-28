class_name GangFaces
extends HBoxContainer

## Een rij met het gezicht van elke gang, om er een te kiezen.

signal chosen(type: String)

const FACE_SIZE := Vector2(78, 84)

var _type := ""

func _init() -> void:
	add_theme_constant_override("separation", 8)
	for type: String in GangType.INFO:
		var face := ListScreen.make_cover(chosen.emit.bind(type))
		face.custom_minimum_size.y = FACE_SIZE.y
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		face.draw.connect(_draw_face.bind(face, type))
		add_child(face)

func show_chosen(type: String) -> void:
	_type = type
	for face: Control in get_children():
		face.queue_redraw()

func _draw_face(face: Control, type: String) -> void:
	var is_chosen := type == _type
	var width := minf(face.size.x, FACE_SIZE.x)
	var area := Rect2((face.size.x - width) / 2, 0, width, FACE_SIZE.y)
	Mugshot.draw(face, type, ListScreen.don_of(type), area, GangType.INFO[type].color)
	if not is_chosen:
		face.draw_rect(area, Color(MenuTheme.BACK, 0.4))
	face.draw_style_box(MenuTheme.box(Color.TRANSPARENT, MenuTheme.GOLD if is_chosen else MenuTheme.INK, 4 if is_chosen else 2), area)
