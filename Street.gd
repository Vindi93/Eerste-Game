class_name Street
extends Room

## Een gevecht op straat: een weg met geparkeerde auto's en aan weerskanten een voetpad met
## lantaarnpalen en wat er zoal op straat staat. Net als in een gebouw staat alles in de weg. Er is
## geen deur: de aanvallers komen samen van links, van rechts of van onderaan.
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
const SCENE_GAP := 26.0        # zo ver blijven taferelen van elkaar
const FACADE_CHANCE := 0.6     # aan de overkant staat iets vaak tegen de gevel
const FACADE := 46.0           # zo ver boven de vloer is dat, in het scherm
# Hoe vaak een tafereel voorkomt, zie _scene()
const SCENES := {"rack": 3, "bikes": 4, "fallen_bike": 1, "trash": 2, "trash_can": 1, "crates": 1}
const EDGE := 50.0             # aan de zijkanten staat niets, daar komen de aanvallers binnen
const FLANK_FROM := 6          # vanaf zoveel aanvallers komen er soms een paar van een andere kant...
const MOST_FLANKERS := 0.25    # ...hoogstens dit deel
const LINE_SPACE := Vector2(52, 66)   # afstand tussen aanvallers naast en achter elkaar

var road: Rect2

func _init(area: Rect2, unit_scale: float) -> void:
	is_street = true
	var sidewalk := area.size.y * SIDEWALK
	road = area.grow_individual(0, -sidewalk, 0, -sidewalk)
	super("", area, unit_scale)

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
	var bag: Array[String] = []
	for kind in SCENES:
		for i in range(SCENES[kind]):
			bag.append(kind)
	match bag.pick_random():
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

## Zet een tafereel neer, als het daar past
func _put_scene(scene: Array, place: Vector2) -> bool:
	var space := Rect2()
	for piece in scene:
		var size: Vector2 = Furniture.SIZES[piece[0]] * _scale
		var taken := Rect2(place + piece[1] * _scale - size / 2, size)
		space = space.merge(taken) if space.has_area() else taken
	if space.position.x < floor_rect.position.x + EDGE * _scale or space.end.x > floor_rect.end.x - EDGE * _scale:
		return false
	var around := space.grow(SCENE_GAP * _scale)
	if furniture.any(func(other): return other.footprint.intersects(around)):
		return false
	for piece in scene:
		_put(piece[0], place + piece[1] * _scale)
	return true

# ---------- Beginplekken ----------

func random_spot() -> Vector2:
	return _spots.pick_random()

func way_in(outside: Vector2) -> Vector2:
	return outside.clamp(floor_rect.position, floor_rect.end)

## Plekken los bij elkaar rond het midden van de straat, de eerste het verst van waar de aanvallers vandaan komen
func around_middle(count: int, attackers: Array) -> Array[Vector2]:
	var places := _around(road.get_center(), count)
	var safety := {}
	for place in places:
		# De som, zodat de grote groep zwaarder telt dan de paar die van opzij komen
		safety[place] = attackers.reduce(func(sum, from): return sum + place.distance_to(from), 0.0)
	places.sort_custom(func(a, b): return safety[a] > safety[b])
	return places

## Waar de aanvallers buiten beeld klaarstaan en welke kant ze op lopen, als {place, way}.
## Bijna iedereen komt samen uit één richting. Van een grotere bende komen er soms een paar van een
## andere kant. De laatste staat achteraan in de grote groep.
func ways_in(count: int) -> Array[Dictionary]:
	var gates := _gates()
	var flankers := roundi(count * randf_range(0, MOST_FLANKERS)) if count >= FLANK_FROM else 0
	return _line_up(gates[1], flankers) + _line_up(gates[0], count - flankers)

## Een losse groep achter elkaar bij deze kant van het beeld
func _line_up(gate: Dictionary, count: int) -> Array[Dictionary]:
	var starts: Array[Dictionary] = []
	var way: Vector2 = gate.way
	var across := clampi(ceili(sqrt(count)), 1, maxi(1, int(gate.width / (LINE_SPACE.x * _scale))))
	across = mini(across, maxi(1, count - 1))   # altijd minstens een tweede rij
	for i in range(count):
		var row := i / across
		var in_row := mini(across, count - row * across)
		var side := (i % across - (in_row - 1) / 2.0 + randf_range(-0.25, 0.25)) * LINE_SPACE.x
		var place: Vector2 = gate.place - way * (60 + row * LINE_SPACE.y + randf() * 30) * _scale
		place += way.orthogonal() * side * _scale
		if way == Vector2.UP:
			place.x = _open_edge(place.x)
		starts.append({"place": place, "way": way})
	return starts

## De dichtstbijzijnde plek aan de onderrand waar geen fiets of vuilbak staat
func _open_edge(x: float) -> float:
	for i in range(_grid.region.size.x * 2):
		var other := x + ceili(i / 2.0) * (_cell if i % 2 == 0 else -_cell)
		if other > floor_rect.position.x and other < floor_rect.end.x and is_free(Vector2(other, floor_rect.end.y)):
			return other
	return x

## De kanten waar ze vandaan kunnen komen, in willekeurige volgorde
func _gates() -> Array[Dictionary]:
	var middle := floor_rect.get_center()
	var gates: Array[Dictionary] = [
		{"place": Vector2(floor_rect.position.x, middle.y), "way": Vector2.RIGHT, "width": floor_rect.size.y * 0.7},
		{"place": Vector2(floor_rect.end.x, middle.y), "way": Vector2.LEFT, "width": floor_rect.size.y * 0.7},
		{"place": Vector2(middle.x, floor_rect.end.y), "way": Vector2.UP, "width": floor_rect.size.x * 0.8},
	]
	gates.shuffle()
	return gates
