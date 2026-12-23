class_name Cage
extends Node2D

## De kooi in de fight club: een achthoek met gaas eromheen en publiek dat meeleeft. De kooi zelf
## tekent de mat en het achterste gaas, front() en crowd() maken wat er voor en achter staat.

const TOP := 345.0             # de vloer van de kooi begint hier...
const BOTTOM := 215.0          # ...en eindigt zo ver boven de onderrand
const SIDE := 34.0
const CORNER := 0.2            # zo groot zijn de schuine hoeken, als deel van de breedte
const FENCE := 96.0            # hoogte van het gaas achter
const FRONT_FENCE := 40.0      # aan de voorkant lager, zodat je alles kunt zien
const POST := Color("39404f")
const PAD := Color("c2473f")
const WIRE := Color(0.82, 0.86, 0.93, 0.5)
const EXCITED_TIME := 1.3

var rect: Rect2                # waar voeten kunnen staan
var _corner: float
var _people: Array[Figure] = []
var _rows: Array[Node2D] = []  # deze rijen wippen op en neer
var _time := 0.0
var _excited := 0.0
var _pad := PAD            # kleur van de rand en de palen
var _picture: Texture2D = null   # de mat, alleen in de stijl Style.GRITTY

func _init(screen: Vector2) -> void:
	rect = Rect2(SIDE, TOP, screen.x - SIDE * 2, screen.y - TOP - BOTTOM)
	_corner = minf(rect.size.x, rect.size.y) * CORNER
	if Style.is_gritty():
		_pad = Color("8a2018")
		_picture = load("res://gritty/arena/mat.webp")
	_add_crowd(screen)

## De dichtstbijzijnde plek op de mat
func clamp_inside(feet: Vector2, margin := 14.0) -> Vector2:
	var area := rect.grow(-margin)
	feet = feet.clamp(area.position, area.end)
	var middle := area.get_center()
	var side := Vector2(1 if feet.x >= middle.x else -1, 1 if feet.y >= middle.y else -1)
	var from_corner := area.size / 2 - (feet - middle).abs()
	var missing := _corner - from_corner.x - from_corner.y
	return feet - side * maxf(0, missing) / 2

func has_point(feet: Vector2) -> bool:
	return clamp_inside(feet).is_equal_approx(feet)

## Het publiek juicht, bijvoorbeeld als er iemand neergaat
func excite() -> void:
	_excited = EXCITED_TIME
	Sound.play("cheer" if randf() < 0.6 else "ooh")
	for person in _people:
		if randf() < 0.6:
			person.cheer()
			person.queue_redraw()

func _process(delta: float) -> void:
	_time += delta / Engine.time_scale
	if _excited > 0:
		_excited -= delta / Engine.time_scale
		if _excited <= 0:
			for person in _people:
				person.cheer(false)
				person.queue_redraw()
	var height := 9.0 if _excited > 0 else 2.5
	for i in range(_rows.size()):
		_rows[i].position.y = -absf(sin(_time * (7.0 if _excited > 0 else 2.6) + i * 1.3)) * height

# ---------- Publiek ----------

func _add_crowd(screen: Vector2) -> void:
	# Achter de kooi staan ze met hun gezicht naar het gevecht, vooraan zie je hun ruggen
	for y in range(3):
		var row := Node2D.new()
		row.show_behind_parent = true
		add_child(row)
		_rows.append(row)
		var gap := 54.0
		var count := ceili(screen.x / gap) + 1
		for i in range(count):
			var person := Figure.new()
			var x := (i + 0.5 * (y % 2)) * gap + randf_range(-9, 9)
			person.position = Vector2(x, 196 + y * 42 - Figure.FEET + randf_range(-5, 5))
			var colors := GangType.INFO.values().map(func(info): return info.color)
			person.show_member(GangMember.recruit([] as Array[String], randf() < 0.3), colors.pick_random())
			person.modulate = (Color(0.7, 0.66, 0.8) if Style.is_gritty() else Color(0.62, 0.6, 0.74)).lerp(Color.WHITE, y * 0.12)   # in het halfdonker
			person.look_towards(screen.x / 2 - x)
			row.add_child(person)
			_people.append(person)
	for y in range(2):
		var row := Backs.new(screen, screen.y - 128 + y * 62)
		row.z_index = 2
		if Style.is_gritty():
			row.modulate = Color(0.55, 0.5, 0.6)
		add_child(row)
		_rows.append(row)

## Een rij toeschouwers van achteren gezien, vooraan in beeld
class Backs extends Node2D:
	var _pen := Pen.new()
	var _screen: Vector2
	var _y: float
	var _seed := randi()

	func _init(screen: Vector2, y: float) -> void:
		_screen = screen
		_y = y

	func _draw() -> void:
		_pen.clear()
		var random := RandomNumberGenerator.new()
		random.seed = _seed
		var x := random.randf_range(-20, 20)
		while x < _screen.x + 40:
			var head := Vector2(x, _y + random.randf_range(-8, 8))
			var shirt := Color("2f2a40").lerp(GangType.INFO.values()[random.randi() % GangType.INFO.size()].color, 0.28)
			var hair: Color = Figure.HAIR_COLORS[random.randi() % 5].darkened(0.3)
			var skin: Color = Figure.SKINS[random.randi() % Figure.SKINS.size()].darkened(0.4)
			if random.randf() < 0.35:   # vuist in de lucht
				var side := 1 if random.randf() < 0.5 else -1
				var fist := head + Vector2(38 * side, -30)
				_pen.draw_line(head + Vector2(26 * side, 44), fist, Figure.INK, 18)
				_pen.draw_line(head + Vector2(26 * side, 44), fist, shirt, 12)
				_pen.draw_circle(fist, 12, Figure.INK, true)
				_pen.draw_circle(fist, 9, skin, true)
			_pen.draw_circle(head + Vector2(0, 58), 41, Figure.INK, true)
			_pen.draw_circle(head + Vector2(0, 58), 38, shirt, true)
			_pen.draw_rect(Rect2(head + Vector2(-41, 58), Vector2(82, 100)), Figure.INK)
			_pen.draw_rect(Rect2(head + Vector2(-38, 58), Vector2(76, 100)), shirt)
			for side in [-1, 1]:
				_pen.draw_circle(head + Vector2(21 * side, 4), 6, skin, true)
			_pen.draw_circle(head, 24, Figure.INK, true)
			_pen.draw_circle(head, 21, hair, true)
			x += random.randf_range(74, 92)
		_pen.flush(self)

# ---------- Kooi ----------

func _corners(area: Rect2, corner: float) -> PackedVector2Array:
	var a := area.position
	var b := area.end
	return PackedVector2Array([Vector2(a.x, b.y - corner), Vector2(a.x, a.y + corner), Vector2(a.x + corner, a.y),
		Vector2(b.x - corner, a.y), Vector2(b.x, a.y + corner), Vector2(b.x, b.y - corner), Vector2(b.x - corner, b.y), Vector2(a.x + corner, b.y)])

func _draw() -> void:
	var pen := Pen.new()
	pen.draw_colored_polygon(_corners(rect.grow(10), _corner + 6), Figure.INK)
	pen.draw_colored_polygon(_corners(rect.grow(6), _corner + 4), _pad)
	if _picture:
		pen.flush(self)
		var mat := _corners(rect.grow(-5), _corner - 2)
		var on_picture := PackedVector2Array()
		for point in mat:
			on_picture.append((point - rect.position) / rect.size)
		draw_colored_polygon(mat, Color.WHITE, on_picture, _picture)
	else:
		_draw_mat(pen)
	_draw_back_fence()

func _draw_mat(pen: Pen) -> void:
	pen.draw_colored_polygon(_corners(rect.grow(-5), _corner - 2), Color("d9d2c3"))
	# Vuile plekken en het logo op de mat
	for i in range(9):
		var spot := rect.position + rect.size * Vector2(fmod(i * 0.37 + 0.2, 0.7) + 0.15, fmod(i * 0.53 + 0.1, 0.76) + 0.12)
		pen.draw_set_transform(spot, 0, Vector2(1, 0.45))
		pen.draw_circle(Vector2.ZERO, 20 + i * 5 % 21, Color("cdc5b4"))
	var middle := rect.get_center()
	pen.draw_set_transform(middle, 0, Vector2(1, 0.7))
	pen.draw_arc(Vector2.ZERO, rect.size.x * 0.24, 0, TAU, 48, Color(PAD, 0.55), 9)
	pen.draw_arc(Vector2.ZERO, rect.size.x * 0.21, 0, TAU, 48, Color(PAD, 0.35), 3)
	pen.draw_set_transform(Vector2.ZERO)
	pen.flush(self)
	BuildingIcon.draw(self, Building.FIGHT_CLUB, middle, rect.size.x * 0.24, Color("cb8f80"), Color("d9d2c3"))

func _draw_back_fence() -> void:
	var pen := Pen.new()
	var points := _corners(rect.grow(6), _corner + 4)
	for i in range(5):
		_fence(pen, points[i], points[i + 1], FENCE)
	for i in range(6):
		_post(pen, points[i], FENCE)
	pen.flush(self)

## Het gaas aan de voorkant, dat voor de vechters langs komt
func front() -> Node2D:
	var node := Node2D.new()
	node.z_index = 1
	node.draw.connect(func():
		var pen := Pen.new()
		var points := _corners(rect.grow(6), _corner + 4)
		for i in range(5, 8):
			_fence(pen, points[i], points[(i + 1) % 8], FRONT_FENCE)
		for i in range(5, 9):
			_post(pen, points[i % 8], FRONT_FENCE)
		pen.flush(node))
	return node

func _post(pen: Pen, foot: Vector2, height: float) -> void:
	pen.draw_rect(Rect2(foot.x - 7, foot.y - height - 8, 14, height + 12), Figure.INK)
	pen.draw_rect(Rect2(foot.x - 4.5, foot.y - height - 5.5, 9, height + 7), _pad)

func _fence(pen: Pen, a: Vector2, b: Vector2, height: float) -> void:
	var up := Vector2(0, -height)
	var length := absf(b.x - a.x)
	var cell := 17.0
	var steps := int(length / cell)
	# Kruisdraad: elke draad loopt schuin omhoog tot de bovenrand of de volgende paal
	for i in range(-ceili(height / cell), steps + 1):
		for flip in [false, true]:
			var from_x := i * cell
			var to_x := from_x + height
			var start := maxf(0, -from_x)
			var end := minf(height, length - from_x)
			if end <= start:
				continue
			var from_f := (from_x + start) / length
			var to_f := (from_x + end) / length
			if flip:
				from_f = 1 - from_f
				to_f = 1 - to_f
			pen.draw_line(a.lerp(b, from_f) + Vector2(0, -start), a.lerp(b, to_f) + Vector2(0, -end), WIRE, 1.6)
	pen.draw_line(a + up, b + up, Figure.INK, 11)
	pen.draw_line(a + up, b + up, POST, 6)
	pen.draw_line(a, b, Figure.INK, 7)
	pen.draw_line(a, b, POST, 3)
