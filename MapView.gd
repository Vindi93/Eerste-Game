class_name MapView
extends Control

## Het venster waardoor je de kaart ziet. Knijpen met twee vingers of het muiswiel zoomt,
## slepen verschuift de kaart en tikken geeft het aangetikte blok door.

signal tapped(pos: Vector2i, spot: Vector2)   # spot is de precieze plek, gemeten in blokken
signal tapped_water
signal zoomed   # ook als je alleen schuift

const MAX_ZOOM := 3.0          # zoveel kun je altijd inzoomen, en op een grote kaart tot een blok MAX_BLOCK is
const BUTTON_STEP := 1.6       # zoveel zoomt een tik op een knop
const FAR_STEP := 1.3          # zoveel kleiner is de stad minstens als je helemaal uitzoomt
const BUTTON_TIME := 0.2
const EASY_BLOCK := 64.0       # een blok van deze grootte raak je makkelijk met een vinger
const SMALL_BLOCK := 44.0      # zijn de blokken kleiner dan dit, dan begint de kaart ingezoomd
const WHEEL_STEP := 1.1
const DRAG_START := 14.0   # zover mag je vinger verschuiven voordat tikken slepen wordt
const MIN_BLOCK := 24.0
const MAX_BLOCK := 160.0
const COAST := 0.5         # zoveel blokken blijven er samen aan twee kanten vrij voor de kust
const FAR_COAST := 3.0     # hetzelfde als je helemaal uitzoomt, dan ligt er rondom water
const FAR_GAP := 12.0      # en zoveel water blijft er dan tussen de stad en de knoppen
const FAR_MIN_BLOCK := 8.0
const FIT_STEPS := 10      # op zoveel plekken naast en onder elkaar past best_fit de stad
const MOUSE := -1          # de muis telt als een extra vinger met dit nummer

var zoom := 1.0
var city_map: CityMap
var _tile := 0.0                # grootte van een blok zonder zoom
var _sea := Rect2()             # wat er zonder zoom te zien is, verder kun je niet schuiven
var _far_zoom := 1.0            # verder kun je niet uitzoomen, dan ligt de hele stad in het water
var _far_center := Vector2.ZERO # het midden van het venster als je helemaal uitgezoomd bent
var _center := Vector2.ZERO     # het punt in het midden van het venster, op de kaart zonder zoom
var _fingers: Dictionary = {}   # nummer -> plek in het venster
var _pressed_at := Vector2.ZERO
var _is_tap := false
var _zooming: Tween             # loopt na een tik op een zoomknop

## Zonder zoom staat de linkerbovenhoek van de stad op origin in dit venster. Op de vakken in covers
## liggen knoppen, daar komt de stad niet achter als je helemaal uitzoomt.
func _init(map: CityMap, window: Vector2, origin: Vector2, covers: Array[Rect2]) -> void:
	clip_contents = true
	city_map = map
	city_map.mouse_filter = MOUSE_FILTER_IGNORE
	_tile = map.tile_size
	add_child(map)
	_measure(window, origin, covers)
	_center = _sea.get_center()
	_place_map()

func _measure(window: Vector2, origin: Vector2, covers: Array[Rect2]) -> void:
	size = window
	_sea = Rect2(-origin, size)
	var far := far_fit(city_map, window, covers)
	_far_zoom = far.block / _tile
	_far_center = (size / 2 - far.origin) / _far_zoom
	city_map.sea = _sea.merge(Rect2(_far_center - size / 2 / _far_zoom, size / _far_zoom))
	city_map.queue_redraw()

## Voor als het venster een andere vorm krijgt. De stad past daar dan weer precies in.
func change_window(window: Vector2, covers: Array[Rect2]) -> void:
	_stop_zooming()
	var city := Vector2i((city_map.size / city_map.tile_size).round())
	var fit := best_fit(city.x, city.y, city_map.cells(), window, covers)
	_tile = fit.block
	zoom = 1.0
	city_map.resize_blocks(_tile)
	_measure(window, fit.origin, covers)
	_center = _sea.get_center()
	_place_map()
	zoomed.emit()

## Zoekt de grootste blokken waarmee de hele stad in het venster past zonder dat er een blok achter een
## van deze vakken ligt. Water mag er wel achter liggen. Geeft de grootte en de linkerbovenhoek terug.
static func best_fit(columns: int, rows: int, tiles: Array, window: Vector2, covers: Array[Rect2], coast := COAST, smallest := MIN_BLOCK, biggest := MAX_BLOCK) -> Dictionary:
	var land := {}
	for pos in tiles:
		land[pos] = true
	var block := minf(biggest, minf(window.x / (columns + coast), window.y / (rows + coast)))
	while block > smallest:
		var room := window - Vector2(columns, rows) * block
		var edge := Vector2.ONE * block * coast / 2
		var best := Vector2.INF
		for x in range(FIT_STEPS + 1):
			for y in range(FIT_STEPS + 1):
				var origin := edge + (room - edge * 2) * Vector2(x, y) / FIT_STEPS
				# Het liefst zo dicht mogelijk bij het midden
				if origin.distance_to(room / 2) < best.distance_to(room / 2) and _is_uncovered(land, block, origin, covers):
					best = origin
		if best != Vector2.INF:
			return {"block": floorf(block), "origin": best}
		block *= 0.97
	return {"block": smallest, "origin": (window - Vector2(columns, rows) * smallest) / 2}

## Hetzelfde voor helemaal uitgezoomd: een stap verder weg, met rondom water
static func far_fit(map: CityMap, window: Vector2, covers: Array[Rect2]) -> Dictionary:
	var wide: Array[Rect2] = []
	for cover in covers:
		wide.append(cover.grow(FAR_GAP))
	var city := Vector2i((map.size / map.tile_size).round())
	return best_fit(city.x, city.y, map.cells(), window, wide, FAR_COAST, FAR_MIN_BLOCK, map.tile_size / FAR_STEP)

static func _is_uncovered(land: Dictionary, block: float, origin: Vector2, covers: Array[Rect2]) -> bool:
	for cover in covers:
		var from := Vector2i(((cover.position - origin) / block).floor())
		var to := Vector2i(((cover.end - origin) / block).floor())
		for x in range(from.x, to.x + 1):
			for y in range(from.y, to.y + 1):
				if land.has(Vector2i(x, y)):
					return false
	return true

## Waar dit punt van de kaart (in blokken) nu in het venster staat
func point_of(block: Vector2) -> Vector2:
	return size / 2 + (block * _tile - _center) * zoom

## Hoe breed een blok nu in het venster is
func tile() -> float:
	return _tile * zoom

## Zoomt met een knop, naar het midden van het venster of naar around (in blokken) als dat in beeld is
func zoom_step(zoom_in: bool, around := Vector2.INF) -> void:
	_stop_zooming()
	var place := size / 2
	if around != Vector2.INF and Rect2(Vector2.ZERO, size).has_point(point_of(around)):
		place = point_of(around)
	# De knoppen stoppen altijd eerst bij de stand zonder zoom. Daaronder is er alleen nog helemaal
	# uitgezoomd. Ben je er al bijna, dan telt dat als die stand, anders lijkt een tik niets te doen.
	var goal := minf(zoom * BUTTON_STEP, _max_zoom()) if zoom_in else maxf(zoom / BUTTON_STEP, 1.0)
	if zoom_in and zoom < 0.95:
		goal = 1.0
	elif not zoom_in and zoom < 1.1:
		goal = _far_zoom
	_zooming = create_tween()
	_zooming.tween_method(func(value: float): _zoom_at(place, place, value / zoom), zoom, goal, BUTTON_TIME).set_trans(Tween.TRANS_SINE)
	_zooming.tween_callback(_sharpen)

func can_zoom(zoom_in: bool) -> bool:
	return zoom < _max_zoom() - 0.01 if zoom_in else zoom > _far_zoom * 1.01

## Zet deze plek (in blokken) in het midden, met blokken die groot genoeg zijn om aan te tikken. Doet
## niets als ze dat al zijn terwijl de hele stad in beeld is.
func start_at(block: Vector2) -> void:
	if _tile < SMALL_BLOCK:
		_zoom_at(point_of(block), size / 2, EASY_BLOCK / _tile)
		_sharpen()

## Brengt deze plek (in blokken) in beeld, zo dicht mogelijk bij het midden. Zoomt alleen in als de
## blokken nu te klein zijn om makkelijk aan te tikken.
func go_to(block: Vector2) -> void:
	_stop_zooming()
	_zoom_at(point_of(block), size / 2, maxf(1.0, EASY_BLOCK / tile()))
	_sharpen()

func _max_zoom() -> float:
	return maxf(MAX_ZOOM, MAX_BLOCK / _tile)

func _stop_zooming() -> void:
	if _zooming:
		_zooming.kill()

func _gui_input(event: InputEvent) -> void:
	# Bij aanraken stuurt Godot ook een nagemaakte muisklik, die telt niet nog een keer mee
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press(MOUSE, event.position)
				else:
					_release(MOUSE, event.canceled)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var steps: float = event.factor if event.factor > 0 else 1.0
					if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
						steps = -steps
					_zoom_at(event.position, event.position, pow(WHEEL_STEP, steps))
					_sharpen()
	elif event is InputEventMouseMotion:
		_drag(MOUSE, event.position)
	elif event is InputEventMagnifyGesture:   # knijpen op een touchpad
		_zoom_at(event.position, event.position, event.factor)
		_sharpen()

func _notification(what: int) -> void:
	# Bij een gevecht of een andere app komt het loslaten van je vingers soms niet meer aan
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_fingers.clear()
		_is_tap = false

func _press(finger: int, place: Vector2) -> void:
	_stop_zooming()
	_is_tap = _fingers.is_empty()   # met een tweede vinger erbij is het geen tik meer
	_pressed_at = place
	_fingers[finger] = place

func _release(finger: int, canceled: bool) -> void:
	if not _fingers.erase(finger) or not _fingers.is_empty():
		return
	_sharpen()
	if _is_tap and not canceled:
		var spot := (_center + (_pressed_at - size / 2) / zoom) / _tile
		var pos := Vector2i(spot.floor())
		if city_map.has_block(pos):
			tapped.emit(city_map.place_of(pos), spot)
		else:
			tapped_water.emit()
	_is_tap = false

func _drag(finger: int, place: Vector2) -> void:
	if not _fingers.has(finger):
		return
	if _is_tap:
		if place.distance_to(_pressed_at) < DRAG_START:
			return
		_is_tap = false
	# Het punt tussen de eerste twee vingers blijft onder die vingers
	var before := _grip()
	_fingers[finger] = place
	var after := _grip()
	var factor := 1.0
	if before.spread > 0 and after.spread > 0:
		factor = after.spread / before.spread
	_zoom_at(before.middle, after.middle, factor)

## Het midden tussen de eerste twee vingers en hun afstand, die is 0 bij één vinger
func _grip() -> Dictionary:
	var places := _fingers.values()
	if places.size() == 1:
		return {"middle": places[0], "spread": 0.0}
	return {"middle": (places[0] + places[1]) / 2, "spread": places[0].distance_to(places[1])}

## Zoomt, en zet het punt van de kaart dat op from stond op to
func _zoom_at(from: Vector2, to: Vector2, factor: float) -> void:
	var point := _center + (from - size / 2) / zoom
	zoom = clampf(zoom * factor, _far_zoom, _max_zoom())
	_center = point - (to - size / 2) / zoom
	if zoom < 1.0:
		# De hele stad is in beeld, dus er valt niets te schuiven
		_center = _sea.get_center().lerp(_far_center, inverse_lerp(1.0, 1 / _far_zoom, 1 / zoom))
	else:
		# Niet voorbij het water. Zo kun je elk blok onder de knoppen vandaan schuiven.
		var half := size / 2 / zoom
		_center = _center.clamp(_sea.position + half, _sea.end - half)
	_place_map()
	zoomed.emit()

func _place_map() -> void:
	# Tijdens het knijpen wordt de tekening alleen vergroot, dat kost bijna niets
	city_map.scale = Vector2.ONE * zoom * _tile / city_map.tile_size
	city_map.position = point_of(Vector2.ZERO)

## Tekent de kaart opnieuw op de huidige grootte, zodat alles weer scherp is
func _sharpen() -> void:
	if not is_equal_approx(city_map.tile_size, _tile * zoom):
		city_map.resize_blocks(_tile * zoom)
		_place_map()
