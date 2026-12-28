class_name HomeArt
extends RefCounted

## Tekent een thuisbasis met de onderdelen die er al staan. De tekeningen zitten in base.webp in de map
## van de gang, zie GangDesign. In base.json staat van elke tekening de plek in het plaatje (x, y,
## breedte, hoogte) en waar hij komt vanaf de linkerbovenhoek van de grond, in de volgorde waarin ze
## over elkaar gaan. "base" is hoe ze begint, de andere namen zijn die van de onderdelen. Een onderdeel
## kan meer tekeningen hebben, dan staat er iets achter een @: "fence" en "fence@front". Heeft een gang
## nog geen tekeningen, dan komen ze uit res://gangs/shared.

const GROUND := 448.0     # zo breed en hoog is de grond van een thuisbasis in het plaatje
const GROUND_SPOT := Vector2(400, 420)   # hier ligt bij elke gang kale grond

static var _places := {}  # gang -> inhoud van base.json

##
## Met trim valt de rand van de grond er zoveel af, voor als er met draw_ground meer grond omheen ligt.
static func draw(canvas: CanvasItem, gang_type: String, parts: Array, ground: Rect2, tint := Color.WHITE, trim := 0.0) -> void:
	var picture := GangDesign.of(gang_type).picture("base.webp")
	var folder := gang_type
	if picture == null:
		folder = GangDesign.SHARED
		picture = GangDesign.of(folder).picture("base.webp")
	var places := _places_of(folder)
	var by := ground.size.x / GROUND
	for name: String in places:
		var part := name.get_slice("@", 0)
		if part != "base" and part not in parts:
			continue
		var place: Array = places[name]
		var source := Rect2(place[0], place[1], place[2], place[3])
		var target := Rect2(ground.position + Vector2(place[4], place[5]) * by, source.size * by)
		if part == "base" and trim > 0:
			source = source.grow(-trim)
			target = target.grow(-trim * by)
		canvas.draw_texture_rect_region(picture, target, source, tint)

## Vult een vlak met de kleur van de grond, voor om een onderdeel dat van dichtbij te zien is
static func draw_ground(canvas: CanvasItem, gang_type: String, area: Rect2) -> void:
	var folder := gang_type if GangDesign.of(gang_type).picture("base.webp") else GangDesign.SHARED
	var base: Array = _places_of(folder)["base"]
	var corner := Rect2(base[0] + GROUND_SPOT.x - base[4], base[1] + GROUND_SPOT.y - base[5], 3, 3)
	canvas.draw_texture_rect_region(GangDesign.of(folder).picture("base.webp"), area, corner)

## Waar een onderdeel op de grond van de basis staat, van 0 tot 1. Leeg als het niet te zien is.
static func area_of(gang_type: String, id: String) -> Rect2:
	var folder := gang_type if GangDesign.of(gang_type).picture("base.webp") else GangDesign.SHARED
	var area := Rect2()
	for name: String in _places_of(folder):
		if name.get_slice("@", 0) == id:
			var place: Array = _places_of(folder)[name]
			var piece := Rect2(place[4], place[5], place[2], place[3])
			area = area.merge(piece) if area.has_area() else piece
	return Rect2(area.position / GROUND, area.size / GROUND)

static func _places_of(folder: String) -> Dictionary:
	if not _places.has(folder):
		_places[folder] = load(GangDesign.FOLDER + folder + "/base.json").data
	return _places[folder]
