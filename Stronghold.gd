class_name Stronghold
extends RefCounted

## Zoekt een plek waar een bende in de minderheid moeilijk te omsingelen is: een hoek, een muur of
## een smalle doorgang tussen de meubels. Dit gebeurt één keer als een bende gaat verdedigen,
## niet elk beeld, zodat grote gevechten er niet trager van worden.
##
## Er ligt een raster van staplekken over de vloer. Voor een aantal plekken kijken we hoe de groep
## daar zou staan, en van hoeveel open plekken eromheen vijanden zouden kunnen aanvallen.

const SPACING := Vector2(46, 50)   # afstand tussen twee staplekken, in de schaal van de figuurtjes
const TRIES := 36
# Hoe zwaar dingen tellen: open plekken rondom, en ver lopen (1 = de hele zaal door)
const OPEN_WEIGHT := 1.0
const WALK_WEIGHT := 1.2
const TOO_LATE_WEIGHT := 2.5       # als de vijand er eerder is

var _area: Rect2
var _step: Vector2
var _size: Vector2i
var _links: Array[PackedInt32Array] = []   # vanaf elke staplek: naar welke je direct kunt lopen
var _free: Array[int] = []

## is_free(plek) zegt of je ergens kunt staan
func _init(area: Rect2, unit_scale: float, is_free: Callable) -> void:
	_area = area
	_step = SPACING * unit_scale
	_size = Vector2i((area.size / _step).floor()) + Vector2i.ONE
	var open := PackedByteArray()
	for i in range(_size.x * _size.y):
		open.append(1 if is_free.call(_place(i)) else 0)
	for i in range(open.size()):
		var links := PackedInt32Array()
		if open[i]:
			_free.append(i)
			var x := i % _size.x
			for next in [i - 1 if x > 0 else -1, i + 1 if x < _size.x - 1 else -1, i - _size.x, i + _size.x]:
				if next >= 0 and next < open.size() and open[next] and is_free.call((_place(i) + _place(next)) / 2):
					links.append(next)
		_links.append(links)

func _place(index: int) -> Vector2:
	var spare := _area.size - _step * Vector2(_size - Vector2i.ONE)
	return _area.position + spare / 2 + _step * Vector2(index % _size.x, index / _size.x)

## De beste staplekken voor zoveel mensen, de best beschermde eerst.
## friends en enemies zijn de plekken waar iedereen nu staat.
func find(count: int, friends: PackedVector2Array, enemies: PackedVector2Array) -> PackedVector2Array:
	var middle := _average(friends)
	var best := PackedInt32Array()
	var best_score := INF
	for core in _candidates():
		var group := PackedInt32Array()
		var open_sides := _gather(core, count, group)
		if group.size() < count:
			continue   # past niet
		var center := Vector2.ZERO
		for i in group:
			center += _place(i) / count
		var walk := middle.distance_to(center)
		var enemy_walk := INF
		for enemy in enemies:
			enemy_walk = minf(enemy_walk, enemy.distance_to(center))
		var across := _area.size.length()
		var score := OPEN_WEIGHT * open_sides / (3.0 * sqrt(count)) + WALK_WEIGHT * walk / across
		score += TOO_LATE_WEIGHT * maxf(0, walk - enemy_walk) / across
		if score < best_score:
			best_score = score
			best = group
	var places := PackedVector2Array()
	for i in best:
		places.append(_place(i))
	return places

func _average(places: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for place in places:
		sum += place
	return sum / places.size()

## De hoeken doen altijd mee, de rest is willekeurig
func _candidates() -> Array[int]:
	var picked: Array[int] = []
	for corner in [0, _size.x - 1, _size.x * (_size.y - 1), _size.x * _size.y - 1]:
		if not _links[corner].is_empty():
			picked.append(corner)
	for i in range(TRIES):
		if not _free.is_empty():
			picked.append(_free.pick_random())
	return picked

## Vult group met de plekken het dichtst bij de kern. Geeft terug hoeveel plekken eromheen open zijn.
func _gather(core: int, count: int, group: PackedInt32Array) -> int:
	var seen := {core: true}
	var todo := PackedInt32Array([core])
	var next := 0
	while next < todo.size() and next < count:
		group.append(todo[next])
		for link in _links[todo[next]]:
			if not seen.has(link):
				seen[link] = true
				todo.append(link)
		next += 1
	return todo.size() - next
