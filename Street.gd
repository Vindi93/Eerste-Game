class_name Street
extends Outside

## Een gevecht op straat: een weg met geparkeerde auto's en aan weerskanten een voetpad met
## lantaarnpalen en wat er zoal op straat staat. De aanvallers komen over de weg en de voetpaden.
##
## Niets staat in vaste vakjes, anders lijkt het nep. Op willekeurige plekken komt een tafereel uit
## SCENES: een fietsenrek, een hoop vuilniszakken, of een hele tijd niets.

const SIDEWALK := 0.2          # deel van de vloer per voetpad
const CAR_CHANCE := 0.7
const CAR_GAP := 50.0          # er moet altijd iemand tussen twee auto's door kunnen...
const CAR_SPARE := 130.0       # ...en soms is er veel meer plaats
const LAMP_SPACE := 270.0
const POLE_BIKE_CHANCE := 0.4  # fiets tegen een lantaarnpaal
const POLE_TRASH_CHANCE := 0.1
const SCENE_SPACE := 200.0     # gemiddelde ruimte per tafereel
const FACADE_CHANCE := 0.6     # aan de overkant staat iets vaak tegen de gevel
const FACADE := 46.0           # zo ver boven de vloer is dat, in het scherm
# Hoe vaak een tafereel voorkomt, zie _scene()
const SCENES := {"rack": 3, "bikes": 4, "fallen_bike": 1, "trash": 2, "trash_can": 1, "crates": 1}

func _init(area: Rect2, unit_scale: float) -> void:
	var sidewalk := area.size.y * SIDEWALK
	road = area.grow_individual(0, -sidewalk, 0, -sidewalk)
	super(STREET, area, unit_scale)

# ---------- Inrichten ----------

func _furnish(_layout: Dictionary, _beds: int) -> void:
	# Er staat nooit iets midden op de weg, dus vandaaruit is alles te bereiken
	door = road.get_center()
	for top: bool in [true, false]:
		_park_cars(top)
		_furnish_sidewalk(top)

func _park_cars(top: bool) -> void:
	var size: Vector2 = Furniture.SIZES.car * _scale
	var y := road.position.y + size.y / 2 + 8 * _scale if top else road.end.y - size.y / 2 - 4 * _scale
	var from := floor_rect.position.x + EDGE * _scale
	var last := floor_rect.end.x - EDGE * _scale - size.x
	var parked := 0
	var x := from + CAR_SPARE * pow(randf(), 2) * _scale
	while x <= last:
		if randf() < CAR_CHANCE:
			_put("car", Vector2(x + size.x / 2, y + randf_range(-3, 3) * _scale))
			parked += 1
		x += size.x + (CAR_GAP + CAR_SPARE * pow(randf(), 2)) * _scale
	if parked == 0:   # aan elke kant staat er minstens één
		_put("car", Vector2(randf_range(from, last) + size.x / 2, y))

func _furnish_sidewalk(top: bool) -> void:
	_place_lamps(top)
	var count := roundi(floor_rect.size.x / (SCENE_SPACE * _scale) * randf_range(0.7, 1.3))
	for i in range(maxi(1, count)):
		var scene := _scene()
		for attempt in range(8):
			if _put_scene(scene, _scene_place(top)):
				break

## Lantaarnpalen staan wel ongeveer even ver uit elkaar. Soms staat er een fiets tegenaan.
func _place_lamps(top: bool) -> void:
	var y := road.position.y - 14 * _scale if top else road.end.y + 20 * _scale
	var from := floor_rect.position.x + EDGE * _scale
	var width := floor_rect.size.x - EDGE * 2 * _scale
	var count := maxi(1, roundi(width / (LAMP_SPACE * _scale)))
	var shift := randf_range(0.2, 0.8)
	for i in range(count):
		var lamp := Vector2(from + width / count * (i + shift + randf_range(-0.08, 0.08)), y)
		_put("lamp_post", lamp)
		if randf() < POLE_BIKE_CHANCE:
			# Het stuur leunt tegen de paal
			var side: float = [-1.0, 1.0].pick_random()
			_put("bike", lamp + Vector2(-13 * side, randf_range(3, 6)) * _scale).face(side)
		elif randf() < POLE_TRASH_CHANCE:
			_put("trash_can", lamp + Vector2([-24, 24].pick_random() + randf_range(-4, 4), randf_range(-3, 3)) * _scale)

func _scene_place(top: bool) -> Vector2:
	var x := randf_range(floor_rect.position.x, floor_rect.end.x)
	if not top:
		return Vector2(x, randf_range(road.end.y + 50 * _scale, floor_rect.end.y - 12 * _scale))
	if randf() < FACADE_CHANCE:
		return Vector2(x, floor_rect.position.y - FACADE)
	return Vector2(x, randf_range(floor_rect.position.y + 10 * _scale, road.position.y - 36 * _scale))

## Een tafereel als lijst van [meubel, plek ten opzichte van het midden]
func _scene() -> Array:
	match _pick(SCENES):
		"rack":
			var rack := [["bike_rack", Vector2.ZERO]]
			if randf() < 0.35:   # er kon er nog een naast
				rack.append(["bike", Vector2([-104, 104].pick_random(), randf_range(-3, 6))])
			return rack
		"bikes":
			var bikes := []
			for i in range([1, 1, 2, 3].pick_random()):
				bikes.append(["bike", Vector2(i * randf_range(16, 30), i * randf_range(4, 8))])
			return bikes
		"fallen_bike":
			return [["bike_down", Vector2.ZERO]]
		"trash":
			return _trash_heap()
		"crates":
			return [["crates", Vector2.ZERO], ["trash_bags", Vector2(randf_range(38, 46), randf_range(-3, 6))]].slice(0, randi_range(1, 2))
	return [["trash_can", Vector2.ZERO]]

## Een paar vuilbakken bij elkaar, met zakken ernaast
func _trash_heap() -> Array:
	var heap := []
	var x := 0.0
	for i in range(randi_range(2, 4)):
		var kind: String = "trash_can" if i < 2 or randf() < 0.4 else "trash_bags"
		x += Furniture.SIZES[kind].x / 2
		heap.append([kind, Vector2(x, randf_range(-6, 6))])
		x += Furniture.SIZES[kind].x / 2 + randf_range(-1, 5)
	heap.shuffle()
	return heap
