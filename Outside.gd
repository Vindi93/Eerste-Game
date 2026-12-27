class_name Outside
extends Room

## Een gevecht in de open lucht: op straat (Street), in een park (Park) of op een lege bouwplot
## (BuildingSite). Net als in een gebouw staat er van alles in de weg. Er is geen deur: de aanvallers
## komen van links of van rechts. Door het midden loopt een strook, road, van de ene kant naar de andere.
##
## Een nieuwe plek toevoegen: maak een klasse zoals Park, zet hem in PLACES en create(), en geef hem
## een vloer in BattleGround en voorwerpen in Prop.PLACES.

const STREET := ""
const PARK := "park"
const PLACES := [STREET, PARK, Building.PLOT]

const SCENE_GAP := 26.0        # zo ver blijven taferelen van elkaar
const WALK_GAP := 46.0         # ...en zo ver als er altijd iemand tussendoor moet kunnen
const TERRAIN_GAP := 6.0       # naast een heuvel of kuil hoeft geen ruimte te zijn
const EDGE := 50.0             # aan de zijkanten staat niets, daar komen de aanvallers binnen
const SPLIT_EVERY := 8         # per zoveel aanvallers komt er een strook bij waarover ze komen
const MESSY_CHANCE := 0.6      # zo vaak komen ze rommelig aan in plaats van in rijen
const EDGE_MARGIN := 10.0
const LINE_SPACE := Vector2(52, 66)   # afstand tussen aanvallers naast en achter elkaar

var road: Rect2
var _todo := {}                # zie _next
var _keep_free := Rect2()      # hier mag wel een heuvel of kuil, maar niets waar je omheen moet

func _init(place: String, area: Rect2, unit_scale: float) -> void:
	is_outside = true
	super(place, area, unit_scale)

static func create(place: String, area: Rect2, unit_scale: float) -> Outside:
	match place:
		PARK:
			return Park.new(area, unit_scale)
		Building.PLOT:
			return BuildingSite.new(area, unit_scale)
	return Street.new(area, unit_scale)

# ---------- Inrichten ----------

## Hoeveel vloer een tafereel inneemt als het midden op (0, 0) staat
func _space_of(scene: Array) -> Rect2:
	var space := Rect2()
	for piece in scene:
		var size: Vector2 = Furniture.SIZES[piece[0]] * _scale
		var taken := Rect2(piece[1] * _scale - size / 2, size)
		space = space.merge(taken) if space.has_area() else taken
	return space

## Zet een tafereel neer, als het daar past. Een tafereel is een lijst van [meubel, plek ten opzichte
## van het midden].
func _put_scene(scene: Array, place: Vector2, gap := SCENE_GAP) -> bool:
	var space := _space_of(scene)
	space.position += place
	if space.position.x < floor_rect.position.x + EDGE * _scale or space.end.x > floor_rect.end.x - EDGE * _scale:
		return false
	var flat: bool = scene.all(func(piece): return Furniture.TERRAIN.has(piece[0]))
	if not flat and space.intersects(_keep_free):
		return false
	for other in furniture:
		var between := TERRAIN_GAP if flat or other.is_terrain() else gap
		if other.footprint.intersects(space.grow(between * _scale)):
			return false
	for piece in scene:
		_put(piece[0], place + piece[1] * _scale)
	return true

## Probeert een tafereel ergens in dit gebied neer te zetten, er helemaal binnen
func _put_somewhere(scene: Array, area: Rect2, attempts := 12) -> bool:
	var space := _space_of(scene)
	var from := area.position - space.position
	var to := area.end - space.end
	if to.x < from.x or to.y < from.y:
		return false
	for i in range(attempts):
		if _put_scene(scene, Vector2(randf_range(from.x, to.x), randf_range(from.y, to.y)), WALK_GAP):
			return true
	return false

## De volgende uit deze lijst, in willekeurige volgorde. Pas als alles geweest is, begint het opnieuw.
func _next(kinds: Array) -> String:
	if _todo.get(kinds, []).is_empty():
		_todo[kinds] = kinds.duplicate()
		_todo[kinds].shuffle()
	return _todo[kinds].pop_back()

## Een willekeurige naam uit een lijst van naam -> hoe vaak die voorkomt
func _pick(chances: Dictionary) -> String:
	var left := randi() % int(chances.values().reduce(func(sum, chance): return sum + chance, 0))
	for kind: String in chances:
		left -= chances[kind]
		if left < 0:
			return kind
	return ""

# ---------- Beginplekken ----------

func random_spot() -> Vector2:
	return _spots.pick_random()

func way_in(outside: Vector2) -> Vector2:
	return outside.clamp(floor_rect.position, floor_rect.end)

## Plekken los bij elkaar rond het midden, de eerste het verst van waar de aanvallers vandaan komen
func around_middle(count: int, attackers: Array) -> Array[Vector2]:
	var places := _around(door, count)
	var safety := {}
	for place in places:
		safety[place] = attackers.reduce(func(sum, from): return sum + place.distance_to(from), 0.0)
	places.sort_custom(func(a, b): return safety[a] > safety[b])
	return places

## Waar de aanvallers buiten beeld klaarstaan en welke kant ze op lopen, als {place, way}.
## Ze komen allemaal van dezelfde kant, links of rechts. Een kleine groep komt samen over één strook,
## een grotere splitst zich op. De laatste in de lijst staat het verst achteraan.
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

## De stroken waarover ze kunnen komen, van boven naar onder: boven de weg, de weg zelf en eronder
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
