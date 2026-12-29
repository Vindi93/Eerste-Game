class_name DonPicture
extends Control

## De Don van een gang met de scène die om hem heen speelt, zie DonScene. De Don zelf is zijn gewone
## poster: hij ademt en knippert, en er kan licht op hem vallen.

const NECK := 130.0            # zoveel van de poster onder neck() rekt mee met het hoofd
const NECK_STEPS := 14
const LID := Vector2(33, 14)

## Zo vaak per seconde komt er een nieuw beeld. Kleine plaatjes hebben er minder nodig.
var rate := 30.0
var from_top := 0.0            # zoveel valt er boven af, zodat zijn gezicht boven de tekst staat

var _type := ""
var _scene: DonScene
var _poster: Texture2D
var _time := 0.0
var _wait := 0.0
var _stage := Node2D.new()
var _still := Node2D.new()
var _back := Node2D.new()
var _don := Node2D.new()
var _light := Node2D.new()
var _front := Node2D.new()
var _pens := {}

func _init(top := 0.0, times := 30.0) -> void:
	from_top = top
	rate = times
	_wait = randf() / rate   # zo tekenen niet alle vakjes in hetzelfde beeld
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_don.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW   # het licht valt alleen op de Don
	add_child(_stage)
	for layer in [_still, _back, _don, _front]:
		_stage.add_child(layer)
	_don.add_child(_light)
	_don.position = DonScene.DON
	for layer in [_still, _back, _don, _light, _front]:
		_pens[layer] = Sketch.new()
	_pens["near"] = Sketch.new()
	_still.draw.connect(_draw_still)
	_back.draw.connect(_draw_back)
	_don.draw.connect(_draw_don)
	_light.draw.connect(_draw_light)
	_front.draw.connect(_draw_front)
	resized.connect(_fit)

func show_gang(type: String) -> void:
	if type == _type:
		return
	_type = type
	_scene = DonScene.of(type)
	_poster = GangDesign.of(type).picture("poster.webp")
	_time = _scene.moment()
	for pen: Sketch in _pens.values():   # de vormen van de vorige gang zijn niet meer nodig
		pen.forget()
	_still.queue_redraw()
	_refresh()

func _process(delta: float) -> void:
	_time += delta
	_wait += delta
	if _wait >= 1 / rate:
		_wait = fmod(_wait, 1 / rate)
		_refresh()

func _refresh() -> void:
	if not is_visible_in_tree():
		return
	for layer in [_back, _don, _light, _front]:
		layer.queue_redraw()

func _fit() -> void:
	var by := maxf(size.x / DonScene.SIZE.x, size.y / DonScene.SIZE.y)
	_stage.scale = Vector2.ONE * by
	_stage.position = Vector2((size.x - DonScene.SIZE.x * by) / 2, -from_top * by)

func _pen(key: Variant) -> Sketch:
	_pens[key].start()
	return _pens[key]

func _draw_still() -> void:
	var pen := _pen(_still)
	_scene.still(pen)
	pen.flush(_still)

func _draw_back() -> void:
	var pen := _pen(_back)
	_scene.back(pen, _time)
	pen.flush(_back)
	_scene.words(_back, _time)
	pen = _pen("near")
	_scene.near(pen, _time)
	pen.flush(_back)

func _draw_front() -> void:
	var pen := _pen(_front)
	_scene.front(pen, _time)
	pen.flush(_front)

func _draw_light() -> void:
	var pen := _pen(_light)
	_scene.light(pen, _time)
	pen.flush(_light)

# ---------- De Don ----------

func _draw_don() -> void:
	var pen := _pen(_don)
	var sides := _scene.shoulders()
	if not sides.is_empty():
		pen.shape(sides[0], sides[1], sides[3])
		pen.push(DonScene.POSTER.x, 0, Vector2(-1, 1))
		pen.shape(sides[0], sides[2], sides[3])
		pen.pop()
		pen.flush(_don)
	var away := _scene.head(_time) + Vector2(1.6 * sin(_time * 0.9), 3.2 * sin(_time * 1.7))
	_draw_poster(away)
	pen.start()
	pen.push(away.x, away.y)
	_draw_lids(pen)
	for lens in _scene.lenses():
		var frame: PackedVector2Array = Sketch._pieces(lens)[0][0]
		for shine in _scene.glass(_time):
			for piece in Geometry2D.intersect_polygons(PackedVector2Array(shine[0]), frame):
				pen.draw_colored_polygon(piece, shine[1])
	_scene.on_face(pen, _time)
	pen.pop()
	pen.flush(_don)

## Het hoofd verschuift, het lijf niet, en de hals rekt mee zodat er geen naad is
func _draw_poster(away: Vector2) -> void:
	var wide := DonScene.POSTER.x
	var tall := DonScene.POSTER.y
	var points := PackedVector2Array([away, Vector2(wide, 0) + away])
	var uvs := PackedVector2Array([Vector2.ZERO, Vector2(1, 0)])
	for i in range(NECK_STEPS + 1):
		var y := _scene.neck() + NECK * i / NECK_STEPS
		var here := away * (1 - smoothstep(0, 1, float(i) / NECK_STEPS))
		points.append_array([Vector2(0, y) + here, Vector2(wide, y) + here])
		uvs.append_array([Vector2(0, y / tall), Vector2(1, y / tall)])
	points.append_array([Vector2(0, tall), Vector2(wide, tall)])
	uvs.append_array([Vector2(0, 1), Vector2.ONE])
	var triangles := PackedInt32Array()
	for i in range(0, points.size() - 2, 2):
		triangles.append_array([i, i + 1, i + 2, i + 1, i + 2, i + 3])
	RenderingServer.canvas_item_add_triangle_array(_don.get_canvas_item(), triangles, points, PackedColorArray([Color.WHITE]), uvs,
		PackedInt32Array(), PackedFloat32Array(), _poster.get_rid())

func _draw_lids(pen: Sketch) -> void:
	var blink := 1.0 if fmod(_time + _type.length() * 0.7, 4.3) < 0.14 else 0.0
	var shut := _scene.shut(_time)
	var eyes := _scene.eyes()
	for i in range(eyes.size()):
		var closed := maxf(blink, shut[i])
		if closed < 0.05:
			continue
		var at: Vector2 = eyes[i][0]
		var lid := PackedVector2Array()
		for step in range(24):
			var p := Vector2.from_angle(TAU * step / 24) * LID
			lid.append(at + Vector2(p.x, minf(p.y, -18 + 32 * closed)))
		pen.draw_colored_polygon(lid, eyes[i][1])
		var edge := PackedVector2Array()
		for step in range(9):
			var x := step / 4.0 - 1
			edge.append(at + Vector2(32 * x, -2 + 4 * closed + (1 - x * x) * (13 * closed - 6)))
		pen.draw_round_line(edge, Sketch.INK, 6)
