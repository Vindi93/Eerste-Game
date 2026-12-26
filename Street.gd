class_name Street
extends Room

## Een gevecht op straat: een weg met geparkeerde auto's en aan weerskanten een voetpad met
## lantaarnpalen, fietsen en vuilbakken. Net als in een gebouw staat alles in de weg en is het elke
## keer anders. Er is geen deur: de aanvallers komen van links, van rechts en van onderaan.

const SIDEWALK := 0.2          # deel van de vloer per voetpad
const CAR_SPACE := 200.0       # ruimte per parkeerplaats, er moet altijd iemand tussendoor kunnen
const CAR_CHANCE := 0.7
const LAMP_SPACE := 250.0
const TRASH_CHANCE := 0.7
const BIKE_CHANCE := 0.8
const EDGE := 50.0             # aan de randen staat niets, daar komen de aanvallers binnen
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
	var half: float = Furniture.SIZES.car.y / 2
	var y := road.position.y + (half + 8) * _scale if top else road.end.y - (half + 4) * _scale
	var from := floor_rect.position.x + EDGE * _scale
	var width := floor_rect.size.x - EDGE * 2 * _scale
	var count := maxi(1, int(width / (CAR_SPACE * _scale)))
	var spare := width / count - CAR_SPACE * _scale
	var always := randi() % count   # aan elke kant staat er minstens één
	for i in range(count):
		if i == always or randf() < CAR_CHANCE:
			_put("car", Vector2(from + width * (i + 0.5) / count + randf_range(-0.5, 0.5) * maxf(0, spare), y))

## Lantaarnpalen langs de stoeprand, met daartussen fietsen en vuilbakken tegen de gevel
func _furnish_sidewalk(top: bool) -> void:
	var curb := road.position.y - 14 * _scale if top else road.end.y + 20 * _scale
	var far := floor_rect.position.y + 14 * _scale if top else floor_rect.end.y - 12 * _scale
	var from := floor_rect.position.x + EDGE * _scale
	var width := floor_rect.size.x - EDGE * 2 * _scale
	var count := maxi(1, roundi(width / (LAMP_SPACE * _scale)))
	var slot := width / count
	for i in range(count):
		var lamp := Vector2(from + slot * (i + (0.25 if top else 0.75)), curb)
		_put("lamp_post", lamp)
		if randf() < TRASH_CHANCE:
			_put("trash_can", lamp + Vector2([-28, 28].pick_random() * _scale, 0))
		if randf() < BIKE_CHANCE:
			_put("bike", Vector2(from + slot * (i + randf_range(0.2, 0.4)), far))
		if randf() < TRASH_CHANCE:
			_put("trash_can", Vector2(from + slot * (i + randf_range(0.7, 0.9)), far))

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
