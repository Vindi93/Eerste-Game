class_name Room
extends RefCounted

## De binnenkant van een gebouw waar gevochten wordt: waar de meubels staan, waar je kunt lopen
## en hoe je ergens komt. Elk gevecht krijgt een andere inrichting, behalve in een GangArena. Alle plekken zijn plekken op
## de vloer, dus waar iemands voeten staan. Vechten ze buiten, dan is dat een Outside.
##
## Een nieuw soort gebouw inrichten: zet in LAYOUTS wat er achterin staat ("back") en welke
## groepjes meubels er in de zaak kunnen staan ("groups"). Met "center" staat er iets in het midden
## met wat ruimte eromheen, en met "straight" staat het stuk achterin precies in het midden.
## Met "widest" wordt dat stuk op een breed scherm niet verder uitgerekt. Maten zijn in de schaal van de
## figuurtjes, die ongeveer 44 breed en 64 hoog zijn.

const SLOT := Vector2(168, 142)   # ruimte per groepje, inclusief gangpad
const BACK_SPACE := 128.0      # ruimte voor wat er achterin staat
const DOOR_SPACE := 105.0      # bij de ingang staat niets
const BODY := Vector2(12, 8)   # zoveel afstand houdt iemand van een meubel
const CELL := 20.0
const EMPTY_CHANCE := 0.12     # kans dat een plek leeg blijft
# Een grote groep past niet in één keer door de deur
const CROWD := 5               # tot zoveel mensen komen ze vlot na elkaar binnen
const CROWD_DELAY := 1.0       # seconden extra, keer hoeveel de wortel van de groep groter is
const CENTER_LIFT := 70.0      # zoveel staat dat stuk naar achteren, dan is er vooraan plaats om te vechten
const CENTER_GAP := 18.0       # zoveel ruimte is er rond het stuk in het midden
const PAIR_CHANCE := 0.4       # zo vaak gaan er twee tegelijk door de deur
const SIDE_DEPTH := 60.0       # zo dicht langs de kant moet vloer vrij zijn waar een groep van opzij binnenkomt...
const SIDE_GAP := 60.0         # ...en zo ver lopen ze achter elkaar
const STANDING_SPACE := 66.0   # zoveel ruimte houdt een groepje dat staat te wachten rond zich
# Hoe groot de groepjes zijn die in een zaak rondhangen, als [van, tot]. Elke regel komt even vaak voor.
const GROUP_SIZES := [[1, 1], [1, 1], [2, 3], [2, 3], [4, 7]]
const RANK_SPACE := Vector2(62, 62)   # afstand tussen wie in formatie staat
const FRONT_SPACE := 270.0     # zo ver van de ingang staat de voorste rij
const ROUTES_PER_FRAME := 4    # meer routes zoeken per beeld wordt te zwaar voor een telefoon

# Een groepje is een lijst van [meubel, plek ten opzichte van het midden]
const TABLE_SET := [["round_table", Vector2.ZERO], ["chair_right", Vector2(-44, 2)], ["chair_left", Vector2(44, 2)]]
const LONG_TABLE_SET := [["table", Vector2.ZERO], ["stool", Vector2(-24, -30)], ["stool", Vector2(24, -30)],
	["stool", Vector2(-24, 32)], ["stool", Vector2(24, 32)]]
const LOUNGE := [["sofa", Vector2(0, -20)], ["coffee_table", Vector2(0, 20)]]
const PLANTS := [["plant", Vector2.ZERO]]
const HIGH_TABLE_SET := [["high_table", Vector2.ZERO], ["stool", Vector2(-32, 6)], ["stool", Vector2(32, 6)]]

const LAYOUTS := {
	Building.VILLA: {"back": "dining_table", "seats": "chair_back", "groups": [
		LOUNGE, [["piano", Vector2.ZERO], ["stool", Vector2(0, 38)]], TABLE_SET, PLANTS, [["pool_table", Vector2.ZERO]]]},
	HomeArena.MAFIA: {"back": "dining_table", "seats": "chair_back", "center": "rose_fountain", "groups": [
		[["rose_bed", Vector2.ZERO]], [["citrus_pot", Vector2(-40, 0)], ["citrus_pot", Vector2(40, 0)]], TABLE_SET,
		[["wine_casks", Vector2.ZERO]], [["rose_bed", Vector2(-14, 0)], ["citrus_pot", Vector2(56, 0)]], [["car", Vector2.ZERO]], TABLE_SET]},
	HomeArena.YAKUZA: {"back": "taiko_stage", "widest": 360, "center": "koi_pond", "groups": [
		[["sword_rack", Vector2.ZERO]], [["training_dummy", Vector2(-38, -12)], ["training_dummy", Vector2(34, 14)]],
		[["tea_table", Vector2.ZERO]], [["cherry_tree", Vector2.ZERO]],
		[["folding_screen", Vector2(0, -14)], ["paper_lantern", Vector2(-44, 22)]], [["tea_table", Vector2.ZERO]],
		[["paper_lantern", Vector2(-48, 0)], ["training_dummy", Vector2(16, 4)]]]},
	HomeArena.BIKERS: {"back": "workbench", "widest": 360, "groups": [
		[["bike_lift", Vector2.ZERO]], [["chopper", Vector2(-10, -24)], ["chopper", Vector2(12, 26)]],
		[["tyre_stack", Vector2(-34, 8)], ["tyre_stack", Vector2(24, -8)]], [["engine_hoist", Vector2.ZERO]],
		[["pool_table", Vector2.ZERO]], [["chopper", Vector2.ZERO]], LOUNGE, [["barrels", Vector2(-30, 0)], ["tyre_stack", Vector2(30, 6)]]]},
	HomeArena.SKINHEADS: {"back": "ska_stage", "widest": 360, "straight": true, "open_center": true, "groups": [
		[["amp_stack", Vector2.ZERO]], HIGH_TABLE_SET, [["crowd_fence", Vector2.ZERO]], [["merch_stand", Vector2.ZERO]],
		[["cocktail_bar", Vector2.ZERO], ["stool", Vector2(-28, 28)], ["stool", Vector2(28, 28)]], HIGH_TABLE_SET,
		[["crates", Vector2(-24, 0)], ["crates", Vector2(20, 10)]], [["crowd_fence", Vector2.ZERO]]]},
	HomeArena.MIAMI: {"back": "neon_bar", "widest": 360, "seats": "stool", "center": "flamingo", "groups": [
		[["lounger", Vector2.ZERO]], [["palm", Vector2(-30, 0)]], [["speedboat", Vector2.ZERO]], LOUNGE,
		[["lounger", Vector2(0, 0)]], [["speaker", Vector2(-34, 0)], ["palm", Vector2(34, 6)]], [["sports_car", Vector2.ZERO]]]},
	HomeArena.IRISH: {"back": "still_row", "widest": 360, "groups": [
		[["cask_stack", Vector2.ZERO]], [["mash_tub", Vector2.ZERO]], [["bottling_line", Vector2.ZERO]],
		[["whiskey_barrel", Vector2(-34, 6)], ["whiskey_barrel", Vector2(18, -10)]], [["grain_sacks", Vector2.ZERO]],
		[["copper_still", Vector2.ZERO]], [["whiskey_barrel", Vector2.ZERO], ["stool", Vector2(-36, 6)], ["stool", Vector2(36, 6)]],
		[["crates", Vector2(-24, 0)], ["crates", Vector2(20, 10)]]]},
	HomeArena.HOOLIGANS: {"back": "goal", "widest": 360, "straight": true, "open_center": true, "groups": [
		[["crowd_fence", Vector2.ZERO]], [["dugout", Vector2.ZERO]], [["corner_flag", Vector2(-30, 0)], ["fire_barrel", Vector2(24, 0)]],
		[["ale_stand", Vector2(-14, 0)], ["trash_can", Vector2(52, 6)]], [["crowd_fence", Vector2(0, 0)]], [["tyre_stack", Vector2(-20, 0)], ["corner_flag", Vector2(34, 8)]]]},
	HomeArena.CARTELS: {"back": "cantina", "widest": 360, "seats": "stool", "center": "tiled_fountain", "groups": [
		[["fiesta_table", Vector2.ZERO], ["stool", Vector2(-34, 32)], ["stool", Vector2(0, 32)], ["stool", Vector2(34, 32)]],
		[["cactus", Vector2(-36, 0)], ["agave_pot", Vector2(30, 10)]], [["car", Vector2.ZERO]],
		[["agave_pot", Vector2.ZERO]], [["citrus_pot", Vector2(-36, 0)], ["whiskey_barrel", Vector2(26, 4)]],
		[["fiesta_table", Vector2.ZERO], ["stool", Vector2(-34, 32)], ["stool", Vector2(34, 32)]], [["cactus", Vector2.ZERO]]]},
	Building.GYM: {"back": "dumbbells", "groups": [
		[["bench_press", Vector2.ZERO]], [["treadmill", Vector2(-28, 0)], ["treadmill", Vector2(28, 0)]],
		[["punching_bag", Vector2.ZERO]], [["bench_press", Vector2.ZERO]], [["weight_stack", Vector2(-24, 0)], ["weight_stack", Vector2(24, 0)]]]},
	Building.HOSPITAL: {"back": "reception", "groups": [   # patiënten liggen op de bedden
		[["bed", Vector2(-10, 0)], ["cabinet", Vector2(38, -12)]], [["bed", Vector2(10, 0)], ["cabinet", Vector2(-38, -12)]],
		[["screen", Vector2(0, -26)], ["bed", Vector2(0, 14)]], [["waiting_chairs", Vector2.ZERO]]]},
	Building.YOUTH_CENTER: {"back": "arcade", "groups": [
		[["pool_table", Vector2.ZERO]], [["ping_pong", Vector2.ZERO]], [["foosball", Vector2.ZERO]],
		[["beanbag", Vector2(-34, 8)], ["beanbag", Vector2(34, 8)], ["coffee_table", Vector2(0, -20)]], LOUNGE]},
	Building.CAFE: {"back": "bar", "seats": "stool", "groups": [
		TABLE_SET, LONG_TABLE_SET, TABLE_SET, PLANTS, TABLE_SET]},
	Building.SHOP: {"back": "checkout", "groups": [
		[["shelf", Vector2.ZERO]], [["shelf", Vector2.ZERO]], [["freezer", Vector2.ZERO]], [["shelf", Vector2.ZERO]],
		[["crates", Vector2(-24, 0)], ["crates", Vector2(20, 10)]]]},
	Building.NIGHTCLUB: {"back": "dj_booth", "open_center": true, "groups": [
		HIGH_TABLE_SET, LOUNGE, [["speaker", Vector2.ZERO]], HIGH_TABLE_SET]},
	Building.HARBOR: {"back": "crane", "groups": [
		[["container", Vector2.ZERO]], [["crates", Vector2(-34, 6)], ["crates", Vector2(12, -8)], ["barrels", Vector2(46, 14)]],
		[["container_stack", Vector2.ZERO]], [["forklift", Vector2(-14, 0)], ["crates", Vector2(44, 8)]], [["container", Vector2.ZERO]],
		[["barrels", Vector2(-26, 0)], ["barrels", Vector2(22, 8)]]]},
	Building.CASINO: {"back": "vault", "groups": [
		[["roulette", Vector2.ZERO], ["stool", Vector2(-26, 38)], ["stool", Vector2(26, 38)]],
		[["slot_machines", Vector2.ZERO]],
		[["card_table", Vector2.ZERO], ["stool", Vector2(-30, 32)], ["stool", Vector2(0, 38)], ["stool", Vector2(30, 32)]],
		[["cocktail_bar", Vector2.ZERO], ["stool", Vector2(-28, 28)], ["stool", Vector2(28, 28)]], [["slot_machines", Vector2.ZERO]], PLANTS]},
}

var floor_rect: Rect2
var door: Vector2             # midden van de ingang
var door_width: float
var is_outside := false       # dan is er geen deur, zie Outside
var furniture: Array[Furniture] = []

var _scale: float
var _cell: float
var _grid := AStarGrid2D.new()
var _spots: Array[Vector2] = []   # alle plekken waar je kunt staan en komen
var _routes_left := ROUTES_PER_FRAME

## area loopt van de achterste muur tot de muur met de ingang. Er komen minstens zoveel bedden als beds.
func _init(place: String, area: Rect2, unit_scale: float, beds := 0) -> void:
	_scale = unit_scale
	if GangArena.has(place):
		_furnish_fixed(place)
		_build_grid()
		return
	floor_rect = _floor_in(area)
	door = Vector2(area.get_center().x, floor_rect.end.y)
	door_width = door_width_for(area.size.x)
	_furnish(LAYOUTS.get(place, {}), beds)
	_build_grid()

static func _floor_in(area: Rect2) -> Rect2:
	return area.grow_individual(-24, 0, -24, -8)

## Het stuk vloer waar de groepjes meubels staan
static func _middle_of(floor_area: Rect2, unit_scale: float) -> Rect2:
	return floor_area.grow_individual(0, -BACK_SPACE * unit_scale, 0, -DOOR_SPACE * unit_scale)

## Hoeveel groepjes meubels er naast en achter elkaar passen
static func _slots_in(middle: Rect2, unit_scale: float) -> Vector2i:
	return Vector2i(maxi(2, int(middle.size.x / (SLOT.x * unit_scale))), maxi(1, int(middle.size.y / (SLOT.y * unit_scale))))

## Zoveel bedden passen er als de figuurtjes zo groot zijn
static func most_beds(area: Rect2, unit_scale: float) -> int:
	var slots := _slots_in(_middle_of(_floor_in(area), unit_scale), unit_scale)
	return slots.x * slots.y

static func door_width_for(screen_width: float) -> float:
	return clampf(screen_width * 0.36, 220, 420)

# ---------- Inrichten ----------

func _put(type: String, place: Vector2, width := 0.0) -> Furniture:
	var piece := Furniture.new(type, place, _scale, width)
	furniture.append(piece)
	return piece

func _furnish(layout: Dictionary, beds: int) -> void:
	_furnish_back(layout)
	var area := _middle_of(floor_rect, _scale)
	var slots := _slots_in(area, _scale)
	var columns := slots.x
	var rows := slots.y
	var slot := area.size / Vector2(columns, rows)
	var spare := (slot - SLOT * _scale).max(Vector2.ZERO) / 2 + Vector2(6, 6) * _scale
	var groups: Array = layout.groups
	var bed_groups := groups.filter(func(group): return group.any(func(piece): return piece[0] == "bed"))
	var bed_slots := range(columns * rows)   # hier moet een bed komen
	bed_slots.shuffle()
	bed_slots.resize(mini(beds, bed_slots.size()))
	var center := Rect2()
	if layout.has("center"):
		var place := area.get_center() - Vector2(0, minf(CENTER_LIFT * _scale, area.size.y * 0.2))
		center = _put(layout.center, place).footprint.grow(CENTER_GAP * _scale)
	var next := randi()
	for y in range(rows):
		for x in range(columns):
			next += 1
			var needs_bed := y * columns + x in bed_slots
			if not needs_bed and (randf() < EMPTY_CHANCE or (layout.has("open_center") and _is_center(x, columns) and _is_center(y, rows))):
				continue
			var middle := area.position + slot * Vector2(x + 0.5, y + 0.5)
			if center.intersects(Rect2(middle - SLOT * _scale / 2, SLOT * _scale)):
				continue
			middle += Vector2(randf_range(-spare.x, spare.x), randf_range(-spare.y, spare.y))
			var group: Array = groups[next % groups.size()]
			if needs_bed and group not in bed_groups:
				group = bed_groups.pick_random()
			for piece in group:
				_put(piece[0], middle + piece[1] * _scale)
		next += randi() % 2   # anders staan er in elke kolom dezelfde meubels

## Een arena van een bende heeft een vaste inrichting, zie GangArena
func _furnish_fixed(place: String) -> void:
	var layout := GangArena.layout(place)
	floor_rect = GangArena.FLOOR
	door = Vector2(layout.door, floor_rect.end.y)
	door_width = GangArena.DOOR_WIDTH
	for i in range(layout.items.size()):
		furniture.append(GangPiece.new(place, i, _scale))
	for piece in layout.furniture:
		furniture.append(Furniture.new(piece[0], Vector2(piece[1], piece[2]), _scale, 0.0, GangArena.FURNITURE_SCALE))

func _is_center(index: int, count: int) -> bool:
	return absf(index + 0.5 - count / 2.0) <= count / 5.0

## Achterin staat iets breeds waar je omheen kunt, zoals de bar met krukken ervoor
func _furnish_back(layout: Dictionary) -> void:
	var width := clampf(floor_rect.size.x / _scale * 0.52, 200, layout.get("widest", INF))
	var middle := Vector2(floor_rect.get_center().x, floor_rect.position.y + 52 * _scale)
	if not layout.has("straight"):
		middle.x += randf_range(-0.1, 0.1) * floor_rect.size.x
	_put(layout.back, middle, width)
	if layout.has("seats"):
		var seats := int(width / 46)
		for i in range(seats):
			if randf() < 0.85:
				_put(layout.seats, middle + Vector2((i + 0.5 - seats / 2.0) * width / seats, 32) * _scale)

# ---------- Lopen ----------

func _build_grid() -> void:
	_cell = CELL * _scale
	var size := Vector2i((floor_rect.size / _cell).ceil())
	_grid.region = Rect2i(Vector2i.ZERO, size)
	_grid.cell_size = Vector2(_cell, _cell)
	_grid.offset = floor_rect.position + Vector2(_cell, _cell) / 2
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for piece in furniture:
		if piece.is_terrain():
			continue   # daar loop je overheen
		for cell in _cells_under(piece):
			_grid.set_point_solid(cell)
	_close_off_corners(size)

## De vakjes waar niemand kan staan vanwege dit meubel
func _cells_under(piece: Furniture) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var blocked := piece.footprint.grow_individual(BODY.x * _scale, BODY.y * _scale, BODY.x * _scale, BODY.y * _scale)
	var from := _cell_at(blocked.position)
	var to := _cell_at(blocked.end)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if blocked.has_point(_grid.get_point_position(Vector2i(x, y))):
				cells.append(Vector2i(x, y))
	return cells

## Haalt een meubel weg, iemand pakte het op. Waar het stond kun je daarna lopen.
func remove(piece: Furniture) -> void:
	furniture.erase(piece)
	var opened := _cells_under(piece)
	for other in furniture:
		if other.footprint.grow(BODY.x * 2 * _scale).intersects(piece.footprint):
			var still_blocked := _cells_under(other)
			opened = opened.filter(func(cell): return cell not in still_blocked)
	# Alleen vakjes waar je vanaf de vrije vloer bij kunt
	var found := true
	while found:
		found = false
		for cell in opened:
			if not _grid.is_point_solid(cell):
				continue
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _grid.is_in_boundsv(cell + step) and not _grid.is_point_solid(cell + step):
					_grid.set_point_solid(cell, false)
					_spots.append(_grid.get_point_position(cell).min(floor_rect.end))
					found = true
					break

## Zoekt vanaf de ingang waar je kunt komen. Hoekjes waar niemand bij kan, gaan dicht.
func _close_off_corners(size: Vector2i) -> void:
	var start := _cell_at(door)
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var cell: Vector2i = todo.pop_back()
		_spots.append(_grid.get_point_position(cell).min(floor_rect.end))
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if _grid.is_in_boundsv(next) and not seen.has(next) and not _grid.is_point_solid(next):
				seen[next] = true
				todo.append(next)
	for y in range(size.y):
		for x in range(size.x):
			if not seen.has(Vector2i(x, y)):
				_grid.set_point_solid(Vector2i(x, y))

func _cell_at(place: Vector2) -> Vector2i:
	return Vector2i((place - floor_rect.position) / _cell).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)

func is_free(place: Vector2) -> bool:
	return not _grid.is_point_solid(_cell_at(place))

## Waar iemand uitkomt die deze stap zet. Langs een meubel glijdt hij opzij.
func step(from: Vector2, to: Vector2) -> Vector2:
	to = to.clamp(floor_rect.position, floor_rect.end)
	for place in [to, Vector2(to.x, from.y), Vector2(from.x, to.y)]:
		if is_free(place):
			return place
	return from

func nearest_free(place: Vector2) -> Vector2:
	place = place.clamp(floor_rect.position, floor_rect.end)   # buiten de vloer kan niemand erbij
	if is_free(place):
		return place
	var best := _spots[0]
	for spot in _spots:
		if spot.distance_squared_to(place) < best.distance_squared_to(place):
			best = spot
	return best

## Of je in een rechte lijn van de ene naar de andere plek kunt lopen
func is_clear(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / (_cell * 0.7))
	for i in range(1, steps + 1):
		if not is_free(from.lerp(to, float(i) / steps)):
			return false
	return true

## Waar iemand die nu nog buiten is, straks binnenkomt
func way_in(_outside: Vector2) -> Vector2:
	return door

func new_frame() -> void:
	_routes_left = ROUTES_PER_FRAME

## Het verste punt op de route naar dit doel waar je rechtdoor heen kunt lopen.
## Geeft Vector2.INF als er dit beeld al genoeg routes zijn gezocht.
func next_point(from: Vector2, goal: Vector2) -> Vector2:
	if is_clear(from, goal):
		return goal
	if _routes_left <= 0:
		return Vector2.INF
	_routes_left -= 1
	var route := _grid.get_point_path(_cell_at(from), _cell_at(goal), true)
	if route.size() < 2:
		return goal
	var best := route[1]
	for i in range(3, route.size(), 2):
		if not is_clear(from, route[i]):
			break
		best = route[i]
	return best

# ---------- Beginplekken ----------

## Alle plekken waar je kunt staan en komen
func free_spots() -> Array[Vector2]:
	return _spots

## Willekeurige plek op de vloer, niet vlak bij de ingang
func random_spot() -> Vector2:
	var best: Vector2 = _spots.pick_random()
	for i in range(8):
		if best.distance_to(door) > floor_rect.size.y * 0.3:
			break
		best = _spots.pick_random()
	return best

## Plekken in losse groepjes door de hele zaak, als {place, middle}: middle is het midden van het groepje.
## De een staat alleen, anderen met een paar samen of in een grotere groep. De eerste is het
## verst van de ingang.
func in_groups(count: int) -> Array[Dictionary]:
	var sizes := _group_sizes(count)
	var places: Array[Vector2] = []
	var found: Array[Dictionary] = []
	for middle in _spread_out(sizes.size()):
		for place in _around(middle, sizes.pop_back(), places):
			places.append(place)
			found.append({"place": place, "middle": middle})
	found.sort_custom(func(a, b): return a.place.distance_squared_to(door) > b.place.distance_squared_to(door))
	return found

func _group_sizes(count: int) -> Array[int]:
	var sizes: Array[int] = []
	var left := count
	while left > 0:
		var limits: Array = GROUP_SIZES.pick_random()
		sizes.append(mini(left, randi_range(limits[0], limits[1])))
		left -= sizes[-1]
	sizes.shuffle()
	return sizes

## Plekken die ver uit elkaar liggen
func _spread_out(count: int) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i in range(count):
		var best := Vector2.ZERO
		var best_room := -1.0
		for attempt in range(10):
			var spot := random_spot()
			var space := INF
			for other in places:
				space = minf(space, spot.distance_squared_to(other))
			if space > best_room:
				best_room = space
				best = spot
		places.append(best)
	return places

## Plekken los bij elkaar rond een punt. Bij taken staat al iemand.
func _around(middle: Vector2, count: int, taken: Array[Vector2] = []) -> Array[Vector2]:
	return pick_around(_spots, middle, count, _scale, taken)

## Hetzelfde, maar alleen uit deze plekken. Dat moeten er minstens zoveel zijn als count.
static func pick_around(spots: Array[Vector2], middle: Vector2, count: int, unit_scale: float, taken: Array[Vector2] = []) -> Array[Vector2]:
	var order: Array = spots.map(func(spot): return [spot.distance_to(middle) + randf() * 60 * unit_scale, spot])
	order.sort_custom(func(a, b): return a[0] < b[0])
	var places: Array[Vector2] = []
	var space := STANDING_SPACE * unit_scale
	while places.size() < count:
		for entry in order:
			if places.size() == count:
				break
			if (places + taken).all(func(other): return other.distance_to(entry[1]) >= space):
				places.append(entry[1])
		space *= 0.7   # past het niet, dan staan ze dichter op elkaar
	return places

## Rijen in het midden van de zaak, met het gezicht naar de ingang. De eerste plek is midden achteraan,
## de laatste vooraan. Waar een meubel staat, blijft een gat in de rij.
func in_formation(count: int) -> Array[Vector2]:
	var gap := RANK_SPACE * _scale
	var per_row := clampi(ceili(sqrt(count * 2.0)), 1, int(floor_rect.size.x * 0.9 / gap.x))
	per_row = mini(per_row, maxi(1, count - 1))   # altijd minstens een tweede rij
	var front := door.y - FRONT_SPACE * _scale
	var places: Array[Vector2] = []
	var row := 0
	while places.size() < count and front - row * gap.y > floor_rect.position.y:
		var ranks: Array[Vector2] = []
		for i in range(per_row):
			var offset := ceili(i / 2.0) * (1 if i % 2 == 0 else -1)   # vanuit het midden naar buiten
			var place := Vector2(door.x + (offset + 0.5 * (row % 2)) * gap.x, front - row * gap.y)
			if floor_rect.has_point(place) and is_free(place):
				ranks.append(place)
		places.append_array(ranks.slice(0, count - places.size()))
		row += 1
	if places.size() < count:   # de zaak staat te vol voor nette rijen
		places.append_array(_around(Vector2(door.x, front - row * gap.y / 2), count - places.size(), places))
	places.sort_custom(func(a, b): return a.y + absf(a.x - door.x) * 0.1 < b.y + absf(b.x - door.x) * 0.1)
	return places

## Plekken achter de bar, tussen de glazen en flessen. Leeg als er geen bar is.
func behind_bar(count: int) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for piece in furniture:
		if piece.type == "bar":
			for i in range(count):
				places.append(nearest_free(piece.reach_from((i + 0.5) / count, true)))
	return places

## De bedden waar je naast kunt staan om bij iemand te komen die erin ligt, in willekeurige volgorde.
## Zie Furniture.beds voor wat er in elk bed staat.
func beds_in_reach(reach: float) -> Array[Dictionary]:
	var beds: Array[Dictionary] = []
	for piece in furniture:
		var middle := piece.footprint.get_center()
		var found := piece.beds()
		if not found.is_empty() and nearest_free(middle).distance_to(middle) < reach:
			beds.append_array(found)
	beds.shuffle()
	return beds

## Waar een groep klaarstaat die omgelopen is en van opzij binnenkomt, als {place, way}, een voor een achter
## elkaar
func side_way_in(count: int) -> Array[Dictionary]:
	var way: Vector2 = [Vector2.LEFT, Vector2.RIGHT].pick_random()
	var edge := floor_rect.position.x if way == Vector2.RIGHT else floor_rect.end.x
	# Het liefst achterin, waar ze langs de kant meteen kunnen lopen
	var spots := free_spots().filter(func(spot): return absf(spot.x - edge) < SIDE_DEPTH * _scale and spot.y < floor_rect.get_center().y)
	if spots.is_empty():
		spots = [Vector2(edge, floor_rect.get_center().y)]
	var y: float = spots.pick_random().y
	var ways: Array[Dictionary] = []
	var behind := 0.0
	for i in range(count):
		behind += SIDE_GAP * _scale * randf_range(0.8, 1.5)
		ways.append({"place": Vector2(edge - way.x * behind, y), "way": way})
	return ways

## Plekken op straat voor de deur, onder het beeld. De eerste staat vooraan en de laatste loopt
## alleen achteraan. Door de deur kunnen ze maar met een of twee tegelijk, en niet mooi in de maat.
## Hoe groter de groep, hoe langer het duurt.
func queue_outside(count: int, screen_bottom: float) -> Array[Vector2]:
	var rows: Array[int] = []
	var left := count
	while left > 0:
		rows.append(2 if left > 2 and randf() < PAIR_CHANCE else 1)
		left -= rows[-1]
	var row_gap := 50 * _scale
	var delay := CROWD_DELAY * maxf(0, sqrt(count) - sqrt(CROWD))
	var extra := maxf(0, delay * Unit.ENTER_SPEED - row_gap * rows.size()) / rows.size()
	var side := maxf(0, door_width / 2 - 30 * _scale)
	var places: Array[Vector2] = []
	var y := screen_bottom + 100 * _scale
	for in_row in rows:
		var x := randf_range(-side, side)
		for i in range(in_row):
			# De tweede loopt schuin achter de eerste, aan de kant waar plaats is
			var beside := -signf(x) * randf_range(44, 70) * _scale * i
			places.append(Vector2(door.x + x + beside, y + i * randf_range(0.2, 0.6) * row_gap))
		y += row_gap * randf_range(0.8, 1.5) + extra * randf_range(0.2, 1.8)
	return places
