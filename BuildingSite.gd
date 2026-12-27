class_name BuildingSite
extends Outside

## Een gevecht op een lege bouwplot. Het is er één grote bende: hopen zand, kuilen met modder, stapels
## buizen en balken, brokken beton met ijzer eruit. Over een hoop zand, een kuil of een vlonder loop je
## heen. Wie hoger staat dan zijn vijand slaat harder, zie Unit.HIGH_GROUND.

const BAND := 0.34             # deel van de hoogte dat de middelste strook is waarover aanvallers komen
const OPEN := Vector2(120, 70) # in het midden blijft een stukje vrij, daar begint de verdediging
const TERRAIN_SPACE := 215.0   # gemiddeld één heuvel, kuil of vlonder per vierkant van deze grootte
const SCENE_SPACE := 135.0     # en één tafereel per vierkant van deze grootte
const LIGHT_SPACE := 420.0     # tussen de bouwlampen achteraan

const TERRAIN := ["mound", "pit", "platform", "small_mound", "pit"]
# Van deze staat er hoogstens één, daarna komt de rest
const BIG := ["digger", "shaft", "container", "site_hut"]
const SCENES := ["rocks", "rubble", "pipes", "beams", "rebar", "bricks", "mixer", "barrier", "wheelbarrow", "barrels", "crates", "toilet"]

func _init(area: Rect2, unit_scale: float) -> void:
	road = area.grow_individual(0, -area.size.y * (1 - BAND) / 2, 0, -area.size.y * (1 - BAND) / 2)
	super(Building.PLOT, area, unit_scale)

func _furnish(_layout: Dictionary, _beds: int) -> void:
	door = road.get_center()
	_keep_free = Rect2(door - OPEN * _scale / 2, OPEN * _scale)
	var size := floor_rect.get_area() / (_scale * _scale)
	_place_lights()
	for kind in BIG.slice(0, 2) if randf() < 0.6 else BIG.slice(2):
		_put_somewhere([[kind, Vector2.ZERO]], floor_rect, 20)
	for i in range(maxi(3, roundi(size / (TERRAIN_SPACE * TERRAIN_SPACE)))):
		_put_somewhere([[_next(TERRAIN), Vector2.ZERO]], floor_rect, 20)
	for i in range(roundi(size / (SCENE_SPACE * SCENE_SPACE) * randf_range(0.9, 1.2))):
		_put_somewhere(_scene(), floor_rect)

func _place_lights() -> void:
	var count := maxi(1, roundi(floor_rect.size.x / (LIGHT_SPACE * _scale)))
	for i in range(count):
		var x := floor_rect.position.x + floor_rect.size.x / count * (i + randf_range(0.25, 0.75))
		_put("site_light", Vector2(x, floor_rect.position.y + randf_range(8, 20) * _scale))

func _scene() -> Array:
	var kind := _next(SCENES)
	if kind == "bricks" and randf() < 0.4:
		return [["bricks", Vector2.ZERO], ["wheelbarrow", Vector2(56, 8)]]
	if kind == "rocks" and randf() < 0.4:
		return [["rocks", Vector2.ZERO], ["rubble", Vector2(70, 10)]]
	return [[kind, Vector2.ZERO]]
