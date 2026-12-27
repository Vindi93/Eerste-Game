class_name Mugshot
extends RefCounted

## Tekent het gezicht van een personage, voor de meetlat van een politiebureau. Elke gang kan eigen
## tekeningen hebben, zie GangDesign. Wie hetzelfde personage op de kaart, in de lijst met troepen of
## in een kaartje tegenkomt, ziet dus overal hetzelfde gezicht.

const WALL := Color("d9d6cc")
const LINES := Color("a7a294")
const ROUND_STEPS := 40
const ROUND_ZOOM := 1.6      # zoveel dichterbij zie je een gezicht uit de gevechtstekening in een ronde foto
const GANG_TINT := 0.35      # zoveel krijgt de muur de kleur van de bende

## Wiens foto dit is: de id van een Don of het nummer van een gezicht, zie GangDesign. Voor wie uit een
## andere gang kwam staat die ervoor, zoals "yakuza/12".
static func key_of(member: GangMember, gang_type: String) -> String:
	if member.character != "":
		return member.character
	if member.face == 0:
		return str(GrittyLook.number_of(member, gang_type))
	return str(member.face) if member.face_gang == gang_type else "%s/%d" % [member.face_gang, member.face]

## Een foto die target helemaal vult. Heeft target een andere verhouding dan MUG_SIZE, dan valt er iets af.
static func draw(canvas: CanvasItem, gang_type: String, key: String, target: Rect2, color: Color) -> void:
	var corners := PackedVector2Array([target.position, Vector2(target.end.x, target.position.y), target.end, Vector2(target.position.x, target.end.y)])
	_draw_wall(canvas, target, corners, color)
	_draw_face(canvas, gang_type, key, target, corners)

## Een ronde foto met een rand in de kleur van de bende, als icoon op de kaart
static func draw_round(canvas: CanvasItem, gang_type: String, key: String, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_circle(center, radius * 1.2, CityMap.INK, true, -1, true)
	canvas.draw_circle(center, radius * 1.13, color, true, -1, true)
	var circle := PackedVector2Array()
	for i in range(ROUND_STEPS):
		circle.append(center + Vector2.from_angle(TAU * i / ROUND_STEPS) * radius)
	var target := Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2)
	_draw_wall(canvas, target, circle, color)
	_draw_face(canvas, gang_type, key, target, circle, ROUND_ZOOM)
	circle.append_array([circle[0], circle[1]])
	canvas.draw_polyline(circle, CityMap.INK, radius * 0.07, true)

## De muur met de meetlat, binnen deze vorm
static func _draw_wall(canvas: CanvasItem, target: Rect2, shape: PackedVector2Array, color: Color) -> void:
	canvas.draw_colored_polygon(shape, WALL.lerp(color, GANG_TINT))
	var step := target.size.x / 5
	for i in range(1, ceili(target.size.y / step)):
		var y := target.position.y + step * i
		for line in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(target.position.x, y), Vector2(target.end.x, y)]), shape):
			canvas.draw_polyline(line, LINES.lerp(color, GANG_TINT), maxf(1, target.size.x * 0.02))

## Het gezicht, afgesneden langs deze vorm
static func _draw_face(canvas: CanvasItem, gang_type: String, key: String, target: Rect2, shape: PackedVector2Array, zoom := 1.0) -> void:
	if key.contains("/"):
		gang_type = key.get_slice("/", 0)
		key = key.get_slice("/", 1)
	var design := GangDesign.of(gang_type)
	var picture := design.picture("mug_%s.webp" % key)
	var source: Rect2   # het deel van het plaatje dat precies in target past
	var used: Rect2     # het deel van het plaatje dat bij deze persoon hoort
	if picture:
		var by := maxf(target.size.x / GangDesign.MUG_SIZE.x, target.size.y / GangDesign.MUG_SIZE.y)
		used = Rect2(Vector2.ZERO, picture.get_size())
		var scale := picture.get_size() / GangDesign.MUG_SIZE
		source = Rect2(Vector2((GangDesign.MUG_SIZE.x - target.size.x / by) / 2, 0) * scale, target.size / by * scale)
	else:
		var figure: int = design.figure_of(int(key)) if key.is_valid_int() else int(design.don(key).figure)
		var look := GrittyLook.pick(gang_type, figure)
		picture = look.picture()
		used = look.place_in_picture()
		source = look.face(target.size, zoom)
	var to_picture := Transform2D(0, source.size / target.size, 0, source.position) * Transform2D(0, -target.position)
	var visible := Rect2(to_picture.affine_inverse() * used)
	var frame := PackedVector2Array([visible.position, Vector2(visible.end.x, visible.position.y), visible.end, Vector2(visible.position.x, visible.end.y)])
	for piece in Geometry2D.intersect_polygons(shape, frame):
		var uvs := PackedVector2Array()
		for point in piece:
			uvs.append(to_picture * point / picture.get_size())
		canvas.draw_colored_polygon(piece, Color.WHITE, uvs, picture)
