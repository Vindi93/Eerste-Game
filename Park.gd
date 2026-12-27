class_name Park
extends Outside

## Een gevecht in een stadspark: een pad met lantaarns en bankjes, een rij bomen langs het hek en op
## het gras een blikvanger, zoals een vijver of een speeltuin. Een heuveltje geeft wie erop staat een
## voordeel, zie Unit.HIGH_GROUND.

const PATH := 0.15             # deel van de vloer dat pad is...
const NARROWEST := 74.0        # ...maar er passen altijd een paar mensen naast elkaar
const TREE_SPACE := 104.0      # langs het hek
const TREE_CHANCE := 0.75
const PATH_SPACE := 190.0      # tussen wat er langs het pad staat
const SCENE_SPACE := 190.0     # gemiddeld één tafereel per vierkant van deze grootte
const HILL_SPACE := 460.0      # één heuvel per vierkant van deze grootte
const SIGHT_SPACE := 760.0     # en één blikvanger

# De blikvangers, elke keer andere
const SIGHTS := [
	[["pond", Vector2.ZERO]],
	[["fountain", Vector2.ZERO]],
	[["statue", Vector2.ZERO], ["flower_bed", Vector2(-86, 6)], ["flower_bed", Vector2(86, 6)]],
	[["swing", Vector2(-72, 0)], ["slide", Vector2(72, 4)]],
]
const SCENES := ["picnic", "bush", "hedge", "flowers", "young_tree", "seesaw", "log", "bike", "trash", "picnic", "bush", "young_tree", "young_tree"]
const BESIDE_PATH := {"lamp_post": 4, "park_bench": 5, "trash_can": 2}

func _init(area: Rect2, unit_scale: float) -> void:
	var width := maxf(area.size.y * PATH, NARROWEST * unit_scale)
	road = Rect2(area.position.x, area.get_center().y - width / 2 + randf_range(-0.05, 0.05) * area.size.y, area.size.x, width)
	super(PARK, area, unit_scale)

func _furnish(_layout: Dictionary, _beds: int) -> void:
	# Op het pad staat nooit iets, dus vandaaruit is alles te bereiken
	door = road.get_center()
	_keep_free = road
	_plant_trees()
	_line_path()
	var lawns := [
		Rect2(floor_rect.position, Vector2(floor_rect.size.x, road.position.y - floor_rect.position.y)),
		Rect2(floor_rect.position.x, road.end.y, floor_rect.size.x, floor_rect.end.y - road.end.y),
	]
	lawns.shuffle()
	var size := _scale * _scale
	var sights := SIGHTS.duplicate()
	sights.shuffle()
	for i in range(clampi(roundi(floor_rect.get_area() / (SIGHT_SPACE * SIGHT_SPACE * size)), 1, sights.size())):
		if not _put_somewhere(sights[i], lawns[i % 2], 30):
			_put_somewhere(sights[i], lawns[(i + 1) % 2], 30)
	for i in range(maxi(1, roundi(floor_rect.get_area() / (HILL_SPACE * HILL_SPACE * size)))):
		_put_somewhere([["grass_hill", Vector2.ZERO]], lawns[(i + 1) % 2], 20)
	for i in range(roundi(floor_rect.get_area() / (SCENE_SPACE * SCENE_SPACE * size) * randf_range(0.8, 1.2))):
		_put_somewhere(_scene(), lawns[i % 2])

## Bomen langs het hek. Verderop staan alleen jonge boompjes, want een grote kroon verbergt wie erachter vecht.
func _plant_trees() -> void:
	var from := floor_rect.position.x + EDGE * 0.4 * _scale
	var width := floor_rect.size.x - EDGE * 0.8 * _scale
	var count := maxi(2, roundi(width / (TREE_SPACE * _scale)))
	for i in range(count):
		var kind := "tree" if randf() < TREE_CHANCE else "bush"
		_put(kind, Vector2(from + width / count * (i + randf_range(0.3, 0.7)), floor_rect.position.y + randf_range(4, 16) * _scale))

func _line_path() -> void:
	for top: bool in [true, false]:
		var from := floor_rect.position.x + EDGE * _scale
		var width := floor_rect.size.x - EDGE * 2 * _scale
		var count := maxi(1, roundi(width / (PATH_SPACE * _scale)))
		var shift := randf_range(0.3, 0.7)
		for i in range(count):
			var kind := "lamp_post" if i % 2 == int(top) else _pick(BESIDE_PATH)
			var away: float = Furniture.SIZES[kind].y / 2 + 6
			var y := road.position.y - away * _scale if top else road.end.y + away * _scale
			_put_scene([[kind, Vector2.ZERO]], Vector2(from + width / count * (i + shift + randf_range(-0.15, 0.15)), y), WALK_GAP)

func _scene() -> Array:
	match _next(SCENES):
		"picnic":
			return [["picnic_table", Vector2.ZERO]]
		"bush":
			return [["bush", Vector2.ZERO], ["bush", Vector2(randf_range(38, 48), randf_range(-8, 8))]].slice(0, randi_range(1, 2))
		"hedge":
			return [["hedge", Vector2.ZERO]]
		"flowers":
			return [["flower_bed", Vector2.ZERO]]
		"seesaw":
			return [["seesaw", Vector2.ZERO]]
		"log":
			return [["log", Vector2.ZERO]]
		"bike":
			return [["bike_down", Vector2.ZERO]]
		"trash":
			return [["trash_can", Vector2.ZERO], ["trash_bags", Vector2(34, 3)]]
	return [["young_tree", Vector2.ZERO]]
