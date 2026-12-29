class_name GangPiece
extends Furniture

## Een stuk uit een GangArena, zoals de bar of een pooltafel. De tekening komt uit items.webp van die arena.

const BED_STEP := 3.0   # zoveel staan twee patiënten in hetzelfde meubel uit elkaar, om ze te herkennen

var _place: String
var _number: int
var _region: Rect2
var _at: Vector2   # de linkerbovenhoek in het scherm
var _beds: Array   # wie hier kan liggen: het midden van het matras (x en y), de kant van het hoofd en de kleur van de deken

func _init(place: String, number: int, unit_scale: float) -> void:
	var data: Dictionary = GangArena.layout(place).items[number]
	var floor_area := Rect2(data.floor[0] - data.floor[2] / 2, data.floor[1] - data.floor[3] / 2, data.floor[2], data.floor[3])
	super(data.type, floor_area.get_center(), unit_scale, 0.0, GangArena.FURNITURE_SCALE)
	_place = place
	_number = number
	_region = Rect2(data.region[0], data.region[1], data.region[2], data.region[3])
	_at = Vector2(data.at[0], data.at[1])
	footprint = floor_area
	_beds = data.get("beds", [])
	stock.clear()   # de glazen en flessen horen bij de tekening

func to_record() -> Dictionary:
	return {"arena": _place, "number": _number}

## Een stapelbed heeft er twee, en sommige bedden hier staan met het voeteneind naar voren
func beds() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in range(_beds.size()):
		var bed: Array = _beds[i]
		found.append({"place": footprint.get_center() + Vector2(0, i * BED_STEP),
			"look": {"middle": Vector2(bed[0], bed[1]), "head": bed[2], "blanket": Color(bed[3])}})
	return found

## Deze tekening komt pas als het gevecht in beeld is
func _load_picture() -> void:
	pass

func _draw() -> void:
	if _picture == null:
		_picture = GangArena.picture(_place, "items")
	draw_set_transform_matrix(get_transform().affine_inverse())
	draw_texture_rect_region(_picture, Rect2(_at, _region.size * GangArena.PICTURE_SCALE), _region)
