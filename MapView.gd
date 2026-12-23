class_name MapView
extends Control

## Het venster waardoor je de kaart ziet. Knijpen met twee vingers of het muiswiel zoomt,
## slepen verschuift de kaart en tikken geeft het aangetikte blok door.

signal tapped(pos: Vector2i)

const MAX_ZOOM := 3.0
const WHEEL_STEP := 1.1
const DRAG_START := 14.0   # zover mag je vinger verschuiven voordat tikken slepen wordt
const EDGE := 0.6          # zoveel blokken water blijven er langs de rand van de stad zichtbaar
const MOUSE := -1          # de muis telt als een extra vinger met dit nummer

var zoom := 1.0
var city_map: CityMap
var _tile := 0.0                # grootte van een blok zonder zoom
var _land := Vector2.ZERO       # grootte van de stad zonder zoom
var _center := Vector2.ZERO     # het punt in het midden van het venster, op de kaart zonder zoom
var _fingers: Dictionary = {}   # nummer -> plek in het venster
var _pressed_at := Vector2.ZERO
var _is_tap := false

## De kaart staat zonder zoom precies in het midden van dit venster
func _init(map: CityMap, area: Rect2) -> void:
	position = area.position
	size = area.size
	clip_contents = true
	city_map = map
	city_map.mouse_filter = MOUSE_FILTER_IGNORE
	_tile = map.tile_size
	_land = map.size
	_center = _land / 2
	map.sea = Rect2(_center - size / 2, size)
	add_child(map)
	_place_map()

## Waar dit punt van de kaart (in blokken) nu in het venster staat
func point_of(block: Vector2) -> Vector2:
	return size / 2 + (block * _tile - _center) * zoom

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
	_is_tap = _fingers.is_empty()   # met een tweede vinger erbij is het geen tik meer
	_pressed_at = place
	_fingers[finger] = place

func _release(finger: int, canceled: bool) -> void:
	if not _fingers.erase(finger) or not _fingers.is_empty():
		return
	_sharpen()
	if _is_tap and not canceled:
		var pos := Vector2i(((_center + (_pressed_at - size / 2) / zoom) / _tile).floor())
		if city_map.has_block(pos):
			tapped.emit(pos)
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
	zoom = clampf(zoom * factor, 1.0, MAX_ZOOM)
	_center = point - (to - size / 2) / zoom
	# De stad mag niet uit beeld. Past ze in het venster, dan staat ze in het midden.
	var reach := (_land / 2 + Vector2.ONE * _tile * EDGE).min(size / 2)   # niet voorbij het water
	var room := (reach - size / 2 / zoom).max(Vector2.ZERO)
	_center = _center.clamp(_land / 2 - room, _land / 2 + room)
	_place_map()

func _place_map() -> void:
	# Tijdens het knijpen wordt de tekening alleen vergroot, dat kost bijna niets
	city_map.scale = Vector2.ONE * zoom * _tile / city_map.tile_size
	city_map.position = point_of(Vector2.ZERO)

## Tekent de kaart opnieuw op de huidige grootte, zodat alles weer scherp is
func _sharpen() -> void:
	if not is_equal_approx(city_map.tile_size, _tile * zoom):
		city_map.resize_blocks(_tile * zoom)
		_place_map()
