class_name AiPosts
extends RefCounted

## Waar de computer grote groepen neerzet als afschrikking. Een groep in een doorgang beschermt alles wat
## erachter ligt, ook als daar niemand staat. Daarom telt niet wat een blok zelf opbrengt, maar wat de
## vijand er allemaal zou kunnen pakken als er niemand stond.

const REACH := 6               # zoveel stappen in eigen gebied kijkt hij vooruit
const THREAT := 4              # binnen zoveel stappen moeten er vijanden staan, anders is een post niet nodig
const LEAST_WORTH := 6.0       # een post moet minstens zoveel beschermen, de blokken ernaast tellen mee
const BUILDING_WORTH := 3.0    # een gewoon blok telt als 1, een zaak als zoveel...
const LANDMARK_WORTH := 5.0    # ...een haven of casino als zoveel...
const HOME_WORTH := 6.0        # ...en een thuisbasis als zoveel
const TROOPS_PER_POST := 12    # een post voor elke zoveel leden...
const MAX_POSTS := 2           # ...tot dit maximum
const MOST_TROOPS := 0.15      # hoogstens dit deel van de bende blijft op één post, anders valt er niemand meer aan
const LEAST_TROOPS := 3
const DETER := 0.9             # zo sterk als de sterkste groep in de buurt, met dit erbij vindt de computer het genoeg
const GO := 4.0                # zo graag gaat een groep naar een post die nog te zwak is

var map: MapController
var posts := {}                # positie -> hoe sterk de groep daar moet zijn
var _steps := {}               # stappen naar de dichtstbijzijnde post die nog te zwak is
var _gang: Gang
var _may_send := true          # hoogstens één groep per beurt gaat naar een post, de rest valt aan

func _init(controller: MapController) -> void:
	map = controller

## Kiest aan het begin van de beurt van deze bende de posten
func plan(gang: Gang) -> void:
	_gang = gang
	posts.clear()
	_may_send = true
	var members := map._members_of(gang).size()
	var amount := mini(MAX_POSTS, members / TROOPS_PER_POST)
	if map.gangs.all(func(g): return g == gang or map._members_of(g).size() < members):
		amount = mini(amount, 1)   # wie het grootste leger heeft, moet durven aanvallen
	var threats := map.nodes.values().filter(func(n): return n.owner != null and n.owner != gang and n.troop_count > 0 and not map._has_truce(n.owner, gang))
	if amount > 0 and not threats.is_empty():
		var near := map._steps_from(threats.map(func(n): return n.position))
		var closed := {}
		for i in range(amount):
			var best := _best_post(near, closed)
			if best == Vector2i(-1, -1):
				break
			_close(closed, best)
			posts[best] = _needed(best, threats)
	find_way()

## Een post houdt ook de eigen blokken ernaast dicht, want daar komt de groep helpen. Zie HomeRules.helpers_of.
func _close(closed: Dictionary, post: Vector2i) -> void:
	closed[post] = true
	for pos: Vector2i in map._links[post]:
		if map.nodes[pos].owner == _gang:
			closed[pos] = true

## Waar vijanden het verst binnen kunnen komen als deze posten bezet zijn: positie -> true
func _exposed(closed: Dictionary) -> Dictionary:
	var steps := {}
	var todo: Array[Vector2i] = []
	for pos: Vector2i in map.nodes:
		if map.nodes[pos].owner == _gang and not closed.has(pos) and map._links[pos].any(_is_foreign):
			steps[pos] = 1
			todo.append(pos)
	var next := 0
	while next < todo.size():
		var pos := todo[next]
		next += 1
		if steps[pos] >= REACH:
			continue
		for other: Vector2i in map._links[pos]:
			if map.nodes[other].owner == _gang and not closed.has(other) and not steps.has(other):
				steps[other] = steps[pos] + 1
				todo.append(other)
	return steps

func _is_foreign(pos: Vector2i) -> bool:
	return map._can_enter(pos) and map.nodes[pos].owner != _gang

func _worth(places: Dictionary) -> float:
	var total := 0.0
	for pos in places:
		var node: MapNode = map.nodes[pos]
		total += HOME_WORTH if node.is_home else 1.0 if node.building == "" or node.is_plot \
			else LANDMARK_WORTH if node.building in Building.landmarks() else BUILDING_WORTH
	return total

## De plek die samen met de posten die er al zijn het meeste beschermt
func _best_post(near: Dictionary, closed: Dictionary) -> Vector2i:
	var open := _exposed(closed)
	var worth := _worth(open)
	var best := Vector2i(-1, -1)
	var most := LEAST_WORTH
	for pos: Vector2i in open:
		var node: MapNode = map.nodes[pos]
		if node.is_home or near.get(pos, INF) > THREAT:
			continue   # een thuisbasis heeft haar eigen bewakers, zie MapController._ai_pick_move
		var more := closed.duplicate()
		_close(more, pos)
		var saved := worth - _worth(_exposed(more))
		# Wie er al staat blijft liever staan, anders lopen ze elke beurt heen en weer
		saved += minf(2.0, node.troop_count * 0.3)
		if saved > most:
			most = saved
			best = pos
	return best

## Zo sterk moet de groep zijn om de sterkste groep in de buurt af te schrikken
func _needed(post: Vector2i, threats: Array) -> float:
	var steps := map._steps_from([post])
	var strongest := 0.0
	for node: MapNode in threats:
		if steps.get(node.position, INF) <= THREAT:
			strongest = maxf(strongest, map._fighting_power(node.troops))
	return strongest * DETER

## De weg naar de posten die nog te zwak zijn. Aanroepen voor elke zet, want elke zet kan er een sterk genoeg maken.
func find_way() -> void:
	var weak := posts.keys().filter(func(pos): return not is_strong(pos))
	_steps = {} if weak.is_empty() else map._steps_from(weak)

func _most_troops() -> int:
	return maxi(LEAST_TROOPS, floori(map._members_of(_gang).size() * MOST_TROOPS))

func is_strong(pos: Vector2i) -> bool:
	var node: MapNode = map.nodes[pos]
	return node.owner == _gang and node.troop_count >= LEAST_TROOPS \
		and (node.troop_count >= _most_troops() or map._fighting_power(node.troops) >= posts[pos])

## Wie er van deze groep weg mag. Op een post blijft genoeg staan om af te schrikken.
func free_to_go(node: MapNode, movable: Array[GangMember]) -> Array[GangMember]:
	if not posts.has(node.position):
		return movable
	var staying := node.troops.filter(func(m): return m not in movable)
	var going := movable.duplicate()
	while not going.is_empty() and (staying.size() < LEAST_TROOPS or map._fighting_power(staying) < posts[node.position]) and staying.size() < _most_troops():
		staying.append(going.pop_back())
	return going

## Aanroepen als deze zet is gekozen
func has_chosen(from: Vector2i, to: Vector2i, amount: int) -> void:
	if worth_going(from, to, amount) > 0:
		_may_send = false

## Hoe graag deze groep van de ene naar de andere plek gaat om een post te versterken
func worth_going(from: Vector2i, to: Vector2i, amount: int) -> float:
	if not _may_send or _steps.is_empty() or map.nodes[to].owner != _gang or amount < LEAST_TROOPS and _steps.get(to, INF) > 0:
		return 0.0
	return GO if _steps.get(to, INF) < _steps.get(from, INF) and _steps.get(from, INF) <= REACH else 0.0
