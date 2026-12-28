class_name TitleBackdrop
extends Control

## Het bewegende beeld achter het hoofdmenu: de bazen van alle gangs boven de stad bij nacht, met
## regen, bliksem, brandende huizen en een straatgevecht op de kade, zie TitleBrawl. De baas van de gang waarmee je speelt staat
## vooraan. Elke baas is poster.webp in de map van zijn gang, 4 breed en 5 hoog. Heeft een gang geen
## poster, dan doet ze hier niet mee.

const CITY_FAR := preload("res://menu/city_far.webp")
const CITY_NEAR := preload("res://menu/city_near.webp")
const CITY_SCALE := 1.0 / 1.5              # de plaatjes zijn groter getekend, voor scherpe telefoons
const BLOOD := preload("res://menu/blood.webp")
const QUAY := 40.0                         # hoogte van de kade in het plaatje
const POSTER := Vector2(400, 500)
const HAZE := Color("2a0f22")
## Waar het brandt: hoever van het midden, de hoogte van het dak in het plaatje, en de breedte
const FIRES := [[-292.0, 240.0, 230.0], [308.0, 236.0, 210.0], [-560.0, 270.0, 260.0], [600.0, 290.0, 270.0], [-880.0, 230.0, 240.0], [900.0, 240.0, 260.0]]

## Per plek: hoever van het midden, hoe hoog boven het water, de grootte, en hoeveel licht erop valt.
## Van voor naar achter.
const SPOTS := [
	[0.0, 326.0, 0.92, 1.0],
	[-186.0, 384.0, 0.76, 0.86], [186.0, 384.0, 0.76, 0.86],
	[-98.0, 500.0, 0.6, 0.62], [98.0, 500.0, 0.6, 0.62],
	[-268.0, 486.0, 0.6, 0.58], [268.0, 486.0, 0.6, 0.58],
	[0.0, 562.0, 0.55, 0.46],
]

var logo := TitleLogo.new()
var light := 1.0                           # 0 = alles donker, zoals het laadscherm
var _flash := 0.0
var _until_flash := 4.0
var _time := 0.0
var _water_y := 0.0
var _group_scale := 1.0
var _gang := ""
var _sky := ColorRect.new()
var _beams := Node2D.new()
var _far := TextureRect.new()
var _bosses := Control.new()
var _near := TextureRect.new()
var _fires := Control.new()
var _cars := Node2D.new()
var _car_fire := ColorRect.new()
var _brawl := TitleBrawl.new()
var _embers := Node2D.new()
var _water := ColorRect.new()
var _rain := ColorRect.new()
var _shade := ColorRect.new()

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.material = _material("sky")
	_water.material = _material("water")
	_water.material.set_shader_parameter("city", CITY_NEAR)
	_rain.material = _material("rain")
	_shade.color = Color(0.02, 0.02, 0.05, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	for row in [_far, _near]:
		row.stretch_mode = TextureRect.STRETCH_TILE
		row.scale = Vector2.ONE * CITY_SCALE
	_far.texture = CITY_FAR
	_near.texture = CITY_NEAR
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beams.material = add
	_beams.draw.connect(_draw_beams)
	_cars.draw.connect(_draw_cars)
	_embers.material = add
	_embers.draw.connect(_draw_embers)
	for i in range(FIRES.size()):
		var fire := ColorRect.new()
		fire.material = _material("fire")
		fire.material.set_shader_parameter("seed", i * 13.7)
		fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fires.add_child(fire)
	_car_fire.material = _material("fire")
	_car_fire.material.set_shader_parameter("smoke", 0.6)
	for layer in [_sky, _beams, _far, _bosses, _fires, _near, _water, _embers, logo, _cars, _car_fire, _brawl, _rain, _shade]:
		if layer is Control:
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)

func _ready() -> void:
	resized.connect(_arrange)
	_arrange()

static func _material(name: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://menu/%s.gdshader" % name)
	return made

## Zet de baas van deze gang vooraan, de anderen erachter
func show_gang(gang_type: String) -> void:
	if gang_type == _gang:
		return
	_gang = gang_type
	for child in _bosses.get_children():
		_bosses.remove_child(child)
		child.queue_free()
	var types := GangType.INFO.keys()
	types.erase(gang_type)
	types.push_front(gang_type)
	for type: String in types:
		var poster := GangDesign.of(type).picture("poster.webp")
		if poster == null or _bosses.get_child_count() == SPOTS.size():
			continue
		var boss := TextureRect.new()
		boss.texture = poster
		boss.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		boss.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss.size = POSTER
		boss.pivot_offset = Vector2(POSTER.x / 2, POSTER.y)
		boss.material = _material("boss")
		boss.material.set_shader_parameter("haze", HAZE)
		boss.material.set_shader_parameter("blood", BLOOD)
		# Iedereen is anders toegetakeld
		var place := _bosses.get_child_count()
		boss.material.set_shader_parameter("blood_place", Vector3(-1 if place % 2 else 1, [0.0, 0.1, -0.12, 0.05][place % 4], [0.0, -0.06, 0.05, 0.1][place % 4]))
		if type == gang_type:   # hij staat het dichtst bij, dus van zijn kleren is meer te zien
			boss.material.set_shader_parameter("fade_from", 0.87)
		_bosses.add_child(boss)
		_bosses.move_child(boss, 0)   # wie later komt, staat verder naar achteren
	_sky.material.set_shader_parameter("glow", GangType.INFO[gang_type].color)
	_arrange()

## Maakt het beeld donker als er een ander menu voor staat
func set_dimmed(dimmed: bool) -> void:
	logo.visible = not dimmed
	create_tween().tween_property(_shade, "color:a", 0.78 if dimmed else 0.0, 0.2)

## Bij het openen van het spel: van het donkere laadscherm naar het volle licht
func play_intro() -> void:
	light = 0.0
	logo.power = 0.0
	var tween := create_tween()
	tween.tween_interval(0.15)
	tween.tween_callback(_strike)
	tween.tween_property(self, "light", 1.0, 0.7)
	var neon := create_tween()
	for step in [[0.4, 1.0], [0.07, 0.1], [0.12, 0.8], [0.05, 0.0], [0.22, 1.0]]:
		neon.tween_interval(step[0])
		neon.tween_callback(func(): logo.power = step[1])

func _strike() -> void:
	_flash = 1.0
	_until_flash = randf_range(6, 14)

func _arrange() -> void:
	if size.x < 1 or size.y < 1:
		return
	_water_y = size.y - 346.0
	# Op een hoog scherm mag de groep groter worden, zolang hij in de breedte nog past
	_group_scale = clampf((_water_y - 60) / 790.0, 1.0, 1.25)
	_sky.size = Vector2(size.x, _water_y)
	_sky.material.set_shader_parameter("area", _sky.size)
	_sky.material.set_shader_parameter("horizon", _water_y)
	_sky.material.set_shader_parameter("glow_at", Vector2(size.x / 2, _water_y - 520 * _group_scale))
	var tile := CITY_NEAR.get_width() * CITY_SCALE
	# Het midden van het plaatje komt in het midden van het scherm
	var left := size.x / 2 - tile / 2 - ceilf(maxf(0, size.x - tile) / 2 / tile) * tile
	for row in [_far, _near]:
		var height: float = row.texture.get_height()
		row.size = Vector2((size.x - left) / CITY_SCALE, height)
		row.position = Vector2(left, _water_y - height * CITY_SCALE)
	_far.position.y -= QUAY
	_water.position = Vector2(0, _water_y - 2)   # de onderste rand van het plaatje is leeg
	_water.size = Vector2(size.x, size.y - _water_y + 2)
	_water.material.set_shader_parameter("area", _water.size)
	_water.material.set_shader_parameter("city_left", left)
	_rain.size = size
	_rain.material.set_shader_parameter("area", size)
	logo.position = Vector2(size.x / 2, _water_y - 134)
	logo.scale = Vector2.ONE * 0.9
	for i in range(FIRES.size()):
		var fire: ColorRect = _fires.get_child(i)
		fire.size = Vector2(FIRES[i][2], FIRES[i][2] * 2.1)
		fire.position = Vector2(size.x / 2 + FIRES[i][0] - fire.size.x / 2, _water_y - FIRES[i][1] - fire.size.y)
		fire.visible = fire.position.x < size.x and fire.position.x + fire.size.x > 0
	_car_fire.size = Vector2(170, 260)
	_car_fire.position = Vector2(size.x / 2 - _car_distance() - 92, _water_y - QUAY - 38 - _car_fire.size.y)
	_brawl.position = Vector2(0, _water_y - 20)
	_brawl.arrange(size.x)
	_place_bosses()

func _place_bosses() -> void:
	var spread := clampf(size.x / 720, 1.0, 1.75) if size.x > size.y else _group_scale
	var count := _bosses.get_child_count()
	for i in range(count):
		var boss: TextureRect = _bosses.get_child(count - 1 - i)
		var spot: Array = SPOTS[i]
		var breath := sin(_time * (0.9 + i * 0.07) + i * 1.9)
		boss.scale = Vector2.ONE * spot[2] * _group_scale * (1 + 0.006 * breath)
		var ground := Vector2(size.x / 2 + spot[0] * spread + sin(_time * 0.35) * 5 * (1.3 - spot[2]), _water_y - spot[1] * _group_scale + 2 * breath)
		boss.position = ground - boss.pivot_offset
		boss.material.set_shader_parameter("lit", spot[3] * light)
		boss.material.set_shader_parameter("flash", _flash * spot[3])

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_until_flash -= delta
	if _until_flash < 0:
		_strike()
	_flash = maxf(0, _flash - delta * 1.9)
	# Bliksem flitst vaak twee keer kort na elkaar
	var flash := _flash if _flash > 0.72 or _flash < 0.55 else _flash * 0.3
	_sky.material.set_shader_parameter("flash", flash)
	_water.material.set_shader_parameter("flash", flash)
	var lit := Color(0.36, 0.34, 0.5).lerp(Color.WHITE, light)
	_near.modulate = lit
	_far.modulate = lit
	_place_bosses()
	_beams.queue_redraw()
	_embers.queue_redraw()
	_cars.queue_redraw()
	_cars.modulate = lit
	_brawl.modulate = lit

# ---------- Zoeklichten, vonken en auto's ----------

func _draw_beams() -> void:
	for side in [-1.0, 1.0]:
		var from := Vector2(size.x / 2 + side * minf(size.x * 0.46, 620), _water_y - 190)
		var angle: float = -PI / 2 - side * (0.28 + 0.3 * sin(_time * 0.23 + side))
		var to := from + Vector2.from_angle(angle) * 1300
		var wide := Vector2.from_angle(angle + PI / 2)
		var bright := Color(0.75, 0.7, 0.9, 0.26 * light)
		var out := Color(bright, 0)
		for width in [150.0, 80.0]:
			for edge in [-width, width]:   # vanuit het midden naar beide randen zwakker
				_beams.draw_polygon(PackedVector2Array([from, from + wide * edge * 0.05, to + wide * edge, to]), PackedColorArray([bright, out, out, out]))

## Gloeiende vonken van de branden, die steeds opnieuw opstijgen
func _draw_embers() -> void:
	for i in range(int(size.x / 16)):
		var own := fmod(i * 0.618034, 1.0)
		var life := fmod(_time * (0.09 + own * 0.1) + i * 0.377, 1.0)
		var at := Vector2(size.x * fmod(i * 0.754877, 1.0) + life * 90 + sin(_time * 2 + i) * 14, _water_y - 60 - life * (_water_y - 90) * (0.6 + own * 0.4))
		_embers.draw_circle(at, 1.4 + own * 2.2, Color(1, 0.45 + own * 0.3, 0.12, sin(life * PI) * 0.9))

## Links een uitgebrande auto, rechts een politiewagen met zwaailicht
func _draw_cars() -> void:
	var from_middle := _car_distance()
	_draw_car(Vector2(size.x / 2 - from_middle, _water_y - QUAY + 4), 1, Color("3a2320"), false)
	_draw_car(Vector2(size.x / 2 + from_middle, _water_y - QUAY + 4), -1, Color("dfe4ee"), true)

func _car_distance() -> float:
	return minf(size.x / 2 - 66, 560)

func _draw_car(at: Vector2, facing: float, paint: Color, police: bool) -> void:
	var ink := TitleLogo.INK
	_cars.draw_set_transform(at, 0, Vector2(facing, 1) * 2.3)
	var body := PackedVector2Array([Vector2(-36, -4), Vector2(-37, -15), Vector2(-20, -18), Vector2(-12, -28), Vector2(10, -28), Vector2(20, -18), Vector2(36, -14), Vector2(37, -4)])
	_cars.draw_colored_polygon(body, paint)
	if police:
		_cars.draw_rect(Rect2(-36, -14, 73, 5), Color("24457e"))
	_cars.draw_colored_polygon(PackedVector2Array([Vector2(-15, -18), Vector2(-9, -26), Vector2(8, -26), Vector2(15, -18)]), Color("10192c") if police else Color("ff8a2a"))
	_cars.draw_line(Vector2(-1, -27), Vector2(-1, -5), ink, 1.4)
	body.append(body[0])
	_cars.draw_polyline(body, ink, 2, true)
	for x in [-21, 21]:
		_cars.draw_circle(Vector2(x, -4), 7, ink)
		_cars.draw_circle(Vector2(x, -4), 3, Color("8b9098") if police else Color("3a3238"))
	if not police:
		return
	_cars.draw_circle(Vector2(35, -11), 2.5, Color("fff0c0"))
	var red := fmod(_time, 0.5) < 0.25
	var color := Color("ff2a2a") if red else Color("3a7aff")
	_cars.draw_rect(Rect2(-7, -32, 14, 4), ink)
	_cars.draw_rect(Rect2(-6 if red else 0, -31.5, 6, 3), color)
	for radius in [58.0, 38.0, 20.0]:
		_cars.draw_circle(Vector2(-3 if red else 3, -30), radius, Color(color, 0.1 * light))
