class_name Street
extends Room

## Een gevecht op straat: een weg met geparkeerde auto's en aan weerskanten een voetpad met
## lantaarnpalen en wat er zoal op straat staat. Net als in een gebouw staat alles in de weg. Er is
## geen deur: de aanvallers komen van links, van rechts en van onderaan.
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
const STANDING_SPACE := 66.0   # zoveel ruimte houden de verdedigers rond zich
const SQUAD := 3               # vanaf zoveel mensen per kant komt er een kant bij...
const MOST_GATES := 5          # ...tot zoveel
const LINE_SPACE := Vector2(46, 50)   # afstand tussen aanvallers naast en achter elkaar

# Het ene groepje komt wat later dan het andere, hoe groter hoe later. Kwamen ze allemaal tegelijk,
# dan won een grote aanvallende bende bijna altijd.
const SQUAD_DELAY := 40.0
const SMALL_GANG := 8          # tot zoveel mensen komen ze wel tegelijk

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

## Plekken los bij elkaar rond het midden van de straat, de eerste in het midden
func around_middle(count: int) -> Array[Vector2]:
	var middle := road.get_center()
	var order: Array = _spots.map(func(spot): return [spot.distance_to(middle) + randf() * 60 * _scale, spot])
	order.sort_custom(func(a, b): return a[0] < b[0])
	var places: Array[Vector2] = []
	var space := STANDING_SPACE * _scale
	while places.size() < count:
		for entry in order:
			if places.size() == count:
				break
			if places.all(func(other): return other.distance_to(entry[1]) >= space):
				places.append(entry[1])
		space *= 0.7   # past het niet, dan staan ze dichter op elkaar
	return places

## Waar de aanvallers buiten beeld klaarstaan en welke kant ze op lopen, als {place, way}.
## Ze zijn verdeeld in groepjes die samen aankomen. De laatste staat achteraan.
func ways_in(count: int) -> Array[Dictionary]:
	var gates := _gates()
	var used := clampi(count / SQUAD, 1, MOST_GATES)
	var delays: Array = gates.map(func(_gate): return randf() * SQUAD_DELAY * maxf(0, count - SMALL_GANG) / used * _scale)
	var starts: Array[Dictionary] = []
	for i in range(count):
		var gate: Dictionary = gates[i % used]
		var in_squad := i / used
		var squad := count / used + (1 if i % used < count % used else 0)
		var across := maxi(1, mini(int(gate.width / (LINE_SPACE.x * _scale)), ceili(sqrt(squad))))
		var row := in_squad / across
		var in_row := mini(across, squad - row * across)
		var side := (in_squad % across - (in_row - 1) / 2.0) * LINE_SPACE.x * _scale
		var way: Vector2 = gate.way
		var place: Vector2 = gate.place - way * ((60 + row * LINE_SPACE.y + randf() * 20) * _scale + delays[i % used])
		place += way.orthogonal() * side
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

## De plekken waar een groepje binnenkomt, in de volgorde waarin ze gebruikt worden: eerst van
## twee kanten tegenover elkaar, dan ook van onderaan en schuin
func _gates() -> Array[Dictionary]:
	var side: float = [-1.0, 1.0].pick_random()
	var middle := floor_rect.get_center()
	var gates: Array[Dictionary] = []
	for gate in [[side, 0.0], [-side, 0.0], [0.0, 0.0], [side, -1.0], [-side, 1.0], [-side, -1.0], [side, 1.0]]:
		if gate[0] == 0:
			gates.append({"place": Vector2(middle.x, floor_rect.end.y), "way": Vector2.UP, "width": floor_rect.size.x * 0.5})
			continue
		var y: float = middle.y + gate[1] * floor_rect.size.y * 0.33
		gates.append({"place": Vector2(middle.x + gate[0] * floor_rect.size.x / 2, y), "way": Vector2(-gate[0], 0),
			"width": floor_rect.size.y * 0.28})
	return gates
