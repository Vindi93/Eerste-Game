class_name CityPlan
extends RefCounted

## Bedenkt de vorm van een nieuwe stad: een eiland met een grillige kust, en als er plaats voor is
## een rivier met een paar bruggen. Zoekt ook startplekken die voor elke bende ongeveer even goed zijn.
## Wat hier geen tegel krijgt, is water. Water heeft dus ook geen MapNode.

const BRIDGE := "bridge"        # pictogram en naam van een brug
const SIDES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const RIVER_MIN_TILES := 60     # een kleinere stad krijgt geen rivier
const RIVER_MIN_LENGTH := 9     # zoveel tegels moet de stad lang zijn, dwars op de rivier
const TILES_PER_BRIDGE := 5     # één brug per zoveel tegels rivier, maar minstens twee
const MIN_LAND := 0.72          # zoveel van het veld blijft minstens land
const MIN_BANK := 0.3           # zoveel van het land ligt minstens aan elke kant van de rivier
const START_CANDIDATES := 40    # zoveel willekeurige plekken vergelijken we als startplek
const START_ATTEMPTS := 400
const RANDOM_ATTEMPTS := 50     # na zoveel losse pogingen verbeteren we alleen nog de beste
const GOOD_DISTANCE := 6        # verder uit elkaar dan dit hoeven bendes niet te beginnen
const DISTANCE_WEIGHT := 2.0    # een stap meer afstand telt zwaarder dan een iets eerlijker gebied
const ALWAYS_FIT := 5           # zoveel bendes passen in elke stad...
const TILES_PER_GANG := 16      # ...en met meer moet het veld zoveel tegels per bende hebben

var tiles: Dictionary = {}      # positie -> true als het een brug is, anders false
var _size: Vector2i

## Hoeveel bendes er hoogstens in een stad van deze grootte kunnen beginnen
static func max_gangs(columns: int, rows: int) -> int:
	return maxi(ALWAYS_FIT, columns * rows / TILES_PER_GANG)

func _init(columns: int, rows: int) -> void:
	_size = Vector2i(columns, rows)
	for attempt in range(60):
		_fill()
		_erode_coast()
		if _add_river() and tiles.size() >= columns * rows * MIN_LAND and _is_connected():
			return
	_fill()   # komt bijna nooit voor: een gewone rechthoek is altijd goed

func _fill() -> void:
	tiles.clear()
	for x in range(_size.x):
		for y in range(_size.y):
			tiles[Vector2i(x, y)] = false

# ---------- Kust ----------

## Haalt langs elke kant hier en daar een stukje weg, met baaien en afgeronde hoeken
func _erode_coast() -> void:
	var deepest := 1 if mini(_size.x, _size.y) < 10 else 2
	for side in range(4):
		var out: Vector2i = SIDES[side]
		var length := _size.y if out.x != 0 else _size.x
		var start := Vector2i(_size.x - 1 if out.x > 0 else 0, _size.y - 1 if out.y > 0 else 0)
		var along := Vector2i(out.y, out.x).abs()
		var depth := randi_range(0, 1)
		for i in range(length):
			if randf() < 0.45:
				depth = clampi(depth + (1 if randf() < 0.45 else -1), 0, deepest)
			var bite := maxi(depth, 1) if i == 0 or i == length - 1 else depth
			for d in range(bite):
				tiles.erase(start + along * i - out * d)

# ---------- Rivier ----------

## Laat een rivier door de stad kronkelen, dwars op de langste kant, met bruggen erover.
## Geeft false als het niet mooi lukt, dan beginnen we opnieuw.
func _add_river() -> bool:
	var upright := _size.x >= _size.y   # stroomt van boven naar beneden
	var across := maxi(_size.x, _size.y)
	var length := mini(_size.x, _size.y)
	if _size.x * _size.y < RIVER_MIN_TILES or across < RIVER_MIN_LENGTH:
		return true

	var at := roundi(across * randf_range(0.36, 0.64))
	var river: Array[Vector2i] = []
	for i in range(length):
		river.append(_turn(Vector2i(at, i), upright))
		if i > 0 and i < length - 2 and randf() < 0.4:
			at = clampi(at + (1 if randf() < 0.5 else -1), int(across * 0.3), int(across * 0.7))
			river.append(_turn(Vector2i(at, i), upright))   # zo blijft het water aan elkaar
	for pos in river:
		tiles.erase(pos)

	# Een brug ligt op een recht stuk: water aan twee kanten en land aan de andere twee
	var flow := _turn(Vector2i(0, 1), upright)
	var over := _turn(Vector2i(1, 0), upright)
	var places := river.filter(func(pos):
		return pos + flow in river and pos - flow in river and tiles.has(pos + over) and tiles.has(pos - over))
	places.shuffle()
	var wanted := maxi(2, roundi(float(length) / TILES_PER_BRIDGE))
	var bridges: Array[Vector2i] = []
	for pos: Vector2i in places:
		if bridges.size() < wanted and bridges.all(func(other): return _steps(pos, other) >= 3):
			bridges.append(pos)
	if bridges.size() < 2:
		return false

	# Aan elke kant moet genoeg stad liggen
	var bank := distances(tiles, [bridges[0] + over]).size()
	if bank < tiles.size() * MIN_BANK or bank > tiles.size() * (1 - MIN_BANK):
		return false
	for pos in bridges:
		tiles[pos] = true
	return true

func _turn(pos: Vector2i, upright: bool) -> Vector2i:
	return pos if upright else Vector2i(pos.y, pos.x)

func _steps(a: Vector2i, b: Vector2i) -> int:
	var d := (a - b).abs()
	return d.x + d.y

func _is_connected() -> bool:
	return distances(tiles, [tiles.keys()[0]]).size() == tiles.size()

# ---------- Lopen ----------

## Hoeveel stappen het vanaf elke tegel is naar de dichtstbijzijnde van deze plekken, om het water
## heen. extra is wat een tegel meer kost dan één stap. Onbereikbare tegels ontbreken.
static func distances(land: Dictionary, places: Array, extra := {}) -> Dictionary:
	var steps := {}
	var todo: Array[Vector2i] = []
	for pos in places:
		steps[pos] = 0
		todo.append(pos)
	var next := 0
	while next < todo.size():
		var pos := todo[next]
		next += 1
		var cost: int = steps[pos] + 1 + extra.get(pos, 0)
		for side in SIDES:
			var other: Vector2i = pos + side
			if land.has(other) and cost < steps.get(other, INF):
				steps[other] = cost
				todo.append(other)
	return steps

# ---------- Startplekken ----------

## Startplekken die ver genoeg uit elkaar liggen en ongeveer evenveel stad om zich heen hebben
func pick_starts(count: int) -> Array[Vector2i]:
	var candidates: Array = tiles.keys().filter(func(pos):
		return not tiles[pos] and SIDES.filter(func(side): return tiles.has(pos + side)).size() >= 3)
	candidates.shuffle()
	candidates = candidates.slice(0, START_CANDIDATES)
	var steps := {}
	for pos in candidates:
		steps[pos] = distances(tiles, [pos])

	var best: Array[Vector2i] = []
	var best_score := -INF
	for attempt in range(START_ATTEMPTS):
		var starts: Array[Vector2i] = []
		if attempt < RANDOM_ATTEMPTS:
			candidates.shuffle()
			starts.assign(candidates.slice(0, count))
		else:   # met veel bendes vind je door loten zelden iets goeds: verplaats er steeds één
			starts.assign(best)
			var other: Vector2i = candidates.pick_random()
			if other in starts:
				continue
			starts[randi() % count] = other
		var nearest := GOOD_DISTANCE
		for i in range(count):
			for j in range(i):
				nearest = mini(nearest, steps[starts[i]][starts[j]])
				if maxi(absi(starts[i].x - starts[j].x), absi(starts[i].y - starts[j].y)) < 2:
					nearest = 0
		# Meer dan dit kan de score niet worden, dus dan hoeven we het gebied niet te tellen
		if nearest * DISTANCE_WEIGHT + GOOD_DISTANCE <= best_score:
			continue
		var score := nearest * DISTANCE_WEIGHT + _smallest_share(starts, steps) * GOOD_DISTANCE
		if score > best_score:
			best_score = score
			best = starts
	return best

## Het kleinste gebied dat een bende als eerste kan bereiken, als deel van een eerlijk gebied
func _smallest_share(starts: Array[Vector2i], steps: Dictionary) -> float:
	var areas := PackedFloat32Array()
	areas.resize(starts.size())
	for pos in tiles:
		var closest: Array[int] = []
		var least := 1000000
		for i in range(starts.size()):
			var distance: int = steps[starts[i]][pos]
			if distance < least:
				least = distance
				closest.clear()
			if distance == least:
				closest.append(i)
		for i in closest:
			areas[i] += 1.0 / closest.size()
	var smallest := INF
	for area in areas:
		smallest = minf(smallest, area)
	return smallest * starts.size() / tiles.size()
