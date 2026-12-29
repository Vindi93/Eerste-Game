class_name CafePiece
extends Furniture

## Een stuk uit een CafeArena, zoals de bar of een pooltafel. De tekening komt uit items.webp van dat café.

var _place: String
var _number: int
var _region: Rect2
var _at: Vector2   # de linkerbovenhoek in het scherm

func _init(place: String, number: int, unit_scale: float) -> void:
	var data: Dictionary = CafeArena.layout(place).items[number]
	var floor_area := Rect2(data.floor[0] - data.floor[2] / 2, data.floor[1] - data.floor[3] / 2, data.floor[2], data.floor[3])
	super(data.type, floor_area.get_center(), unit_scale, 0.0, CafeArena.FURNITURE_SCALE)
	_place = place
	_number = number
	_region = Rect2(data.region[0], data.region[1], data.region[2], data.region[3])
	_at = Vector2(data.at[0], data.at[1])
	footprint = floor_area
	stock.clear()   # de glazen en flessen horen bij de tekening

func to_record() -> Dictionary:
	return {"cafe": _place, "number": _number}

## Deze tekening komt pas als het gevecht in beeld is
func _load_picture() -> void:
	pass

func _draw() -> void:
	if _picture == null:
		_picture = CafeArena.picture(_place, "items")
	draw_set_transform_matrix(get_transform().affine_inverse())
	draw_texture_rect_region(_picture, Rect2(_at, _region.size * CafeArena.PICTURE_SCALE), _region)
