class_name Stronghold
extends RefCounted

## Zoekt een plek waar een verliezende bende kan samentrekken: dicht bij waar de meesten al staan, niet
## tussen de vijanden, en liefst moeilijk te omsingelen, zoals bij een muur of een smalle doorgang.
## Dit gebeurt één keer als een bende gaat samentrekken,
## niet elk beeld, zodat grote gevechten er niet trager van worden.
##
## Er ligt een raster van staplekken over de vloer. Voor een aantal plekken kijken we hoe de groep
## daar zou staan, en van hoeveel open plekken eromheen vijanden zouden kunnen aanvallen.

const SPACING := Vector2(46, 50)   # afstand tussen twee staplekken, in de schaal van de figuurtjes
const TRIES := 36
const MAX_WALK := 260.0            # verder weg zoeken ze niet, een hoek aan de andere kant is vluchten
const CLUSTER := 170.0             # wie zo dicht bij elkaar staan, horen bij hetzelfde groepje
# Hoe zwaar dingen tellen: open plekken rondom, vijanden op die plek, en lopen (1 = MAX_WALK)
const OPEN_WEIGHT := 1.0
const CROWD_WEIGHT := 1.5
const WALK_WEIGHT := 0.8

var _scale: float
var _area: Rect2
var _step: Vector2
var _size: Vector2i
var _links: Array[PackedInt32Array] = []   # vanaf elke staplek: naar welke je direct kunt lopen
var _free: Array[int] = []

## is_free(plek) zegt of je ergens kunt staan
func _init(area: Rect2, unit_scale: float, is_free: Callable) -> void:
	_scale = unit_scale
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
	var middle := _best_cluster(friends, enemies)
	var best := PackedInt32Array()
	var best_score := INF
	for core in _candidates(middle):
		var group := PackedInt32Array()
		var open_sides := _gather(core, count, group)
		if group.size() < count:
			continue   # past niet
		var center := Vector2.ZERO
		for i in group:
			center += _place(i) / count
		var walk := middle.distance_to(center) / (MAX_WALK * _scale)
		if walk > 1:
			continue
		var score := OPEN_WEIGHT * open_sides / (3.0 * sqrt(count)) + WALK_WEIGHT * walk
		score += CROWD_WEIGHT * _count_near(center, enemies) / count
		if score < best_score:
			best_score = score
			best = group
	var places := PackedVector2Array()
	for i in best:
		places.append(_place(i))
	return places

func _count_near(place: Vector2, others: PackedVector2Array) -> int:
	var reach := pow(CLUSTER * _scale, 2)
	var count := 0
	for other in others:
		if place.distance_squared_to(other) < reach:
			count += 1
	return count

## Waar de meeste vrienden bij elkaar staan, met zo weinig mogelijk vijanden ertussen
func _best_cluster(friends: PackedVector2Array, enemies: PackedVector2Array) -> Vector2:
	var best := friends[0]
	var best_score := -INF
	for place in friends:
		var score := _count_near(place, friends) - 0.5 * _count_near(place, enemies)
		if score > best_score:
			best_score = score
			best = place
	return best

func _candidates(middle: Vector2) -> Array[int]:
	var picked := _free.filter(func(i): return _place(i).distance_to(middle) < MAX_WALK * _scale)
	picked.shuffle()
	return picked.slice(0, TRIES)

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
