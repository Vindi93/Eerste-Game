class_name Street
extends Room

## Een gevecht op straat: een weg met geparkeerde auto's en aan weerskanten een voetpad met
## lantaarnpalen en wat er zoal op straat staat. Net als in een gebouw staat alles in de weg. Er is
## geen deur: de aanvallers komen van links of van rechts, over de weg en de voetpaden.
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
const SPLIT_EVERY := 8         # per zoveel aanvallers komt er een strook bij waarover ze komen
const MESSY_CHANCE := 0.6      # zo vaak komen ze rommelig aan in plaats van in rijen
const EDGE_MARGIN := 10.0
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
		safety[place] = attackers.reduce(func(sum, from): return sum + place.distance_to(from), 0.0)
	places.sort_custom(func(a, b): return safety[a] > safety[b])
	return places

## Waar de aanvallers buiten beeld klaarstaan en welke kant ze op lopen, als {place, way}.
## Ze komen allemaal van dezelfde kant, links of rechts. Een kleine groep komt samen over de weg of over
## een van de voetpaden, een grotere splitst zich op. De laatste in de lijst staat het verst achteraan.
func ways_in(count: int) -> Array[Dictionary]:
	var way: Vector2 = [Vector2.LEFT, Vector2.RIGHT].pick_random()
	var lanes := _lanes()
	lanes.shuffle()
	lanes.resize(clampi(1 + count / SPLIT_EVERY, 1, lanes.size()))
	var messy := randf() < MESSY_CHANCE
	var starts: Array[Dictionary] = []
	for i in range(lanes.size()):
		var in_lane := count / lanes.size() + int(i < count % lanes.size())
		starts.append_array(_straggle(lanes[i], way, in_lane) if messy else _line_up(lanes[i], way, in_lane))
	starts.sort_custom(func(a, b): return a.place.dot(way) > b.place.dot(way))
	return starts

## De stroken waarover ze kunnen komen, van boven naar onder: het voetpad, de weg en het andere voetpad
func _lanes() -> Array[Rect2]:
	return [
		Rect2(floor_rect.position, Vector2(floor_rect.size.x, road.position.y - floor_rect.position.y)),
		Rect2(floor_rect.position.x, road.position.y, floor_rect.size.x, road.size.y).grow_individual(0, -road.size.y * 0.2, 0, -road.size.y * 0.2),
		Rect2(floor_rect.position.x, road.end.y, floor_rect.size.x, floor_rect.end.y - road.end.y),
	]

## Een losse groep achter elkaar, buiten beeld naast deze strook
func _line_up(lane: Rect2, way: Vector2, count: int) -> Array[Dictionary]:
	var starts: Array[Dictionary] = []
	var across := _across(lane, count)
	for i in range(count):
		var row := i / across
		var in_row := mini(across, count - row * across)
		var side := (i % across - (in_row - 1) / 2.0 + randf_range(-0.25, 0.25)) * LINE_SPACE.x * _scale
		starts.append(_start(lane, way, row * LINE_SPACE.y + randf() * 30, side))
	return starts

## Dezelfde groep, maar rommelig: de een loopt voorop, een paar anderen komen erachteraan
func _straggle(lane: Rect2, way: Vector2, count: int) -> Array[Dictionary]:
	var starts: Array[Dictionary] = []
	var across := _across(lane, count)
	var width := (across + 1) * LINE_SPACE.x * _scale
	var behind := 0.0
	var side := randf_range(-0.5, 0.5) * width
	for i in range(count):
		starts.append(_start(lane, way, behind, side))
		behind += LINE_SPACE.y / across * randf_range(0.3, 2.3)
		# De volgende loopt een eind opzij van deze, anders lopen ze door elkaar
		side = wrapf(side + randf_range(0.3, 0.7) * width, -width / 2, width / 2)
	return starts

## Hoeveel er naast elkaar lopen. Er is altijd minstens een tweede rij.
func _across(lane: Rect2, count: int) -> int:
	var most := maxi(1, int(lane.size.y / (LINE_SPACE.x * _scale)))
	return clampi(ceili(sqrt(count)), 1, mini(most, maxi(1, count - 1)))

func _start(lane: Rect2, way: Vector2, behind: float, side: float) -> Dictionary:
	var edge := lane.position.x if way == Vector2.RIGHT else lane.end.x
	# Niet op de rand zelf: wie daar loopt, komt nooit op de vloer en loopt het beeld weer uit
	var margin := EDGE_MARGIN * _scale
	var y := clampf(lane.get_center().y + side, lane.position.y + margin, lane.end.y - margin)
	return {"place": Vector2(edge - way.x * (60 + behind) * _scale, y), "way": way}
