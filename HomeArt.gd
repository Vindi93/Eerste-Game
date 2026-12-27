class_name HomeArt
extends RefCounted

## Tekent een thuisbasis met de onderdelen die er al staan. De tekeningen zitten in base.webp in de map
## van de gang, zie GangDesign. In base.json staat van elke tekening de plek in het plaatje (x, y,
## breedte, hoogte) en waar hij komt vanaf de linkerbovenhoek van de grond. "base" is hoe ze begint,
## de andere namen zijn die van de onderdelen. Heeft een gang nog geen tekeningen, dan komen ze uit
## res://gangs/shared.

const GROUND := 448.0     # zo breed en hoog is de grond van een thuisbasis in het plaatje

static var _places := {}  # gang -> inhoud van base.json

static func draw(canvas: CanvasItem, gang_type: String, parts: Array, ground: Rect2, tint := Color.WHITE) -> void:
	var design := GangDesign.of(gang_type)
	var picture := design.picture("base.webp")
	var folder := gang_type
	if picture == null:
		folder = GangDesign.SHARED
		picture = GangDesign.of(folder).picture("base.webp")
	if not _places.has(folder):
		_places[folder] = load(GangDesign.FOLDER + folder + "/base.json").data
	var by := ground.size.x / GROUND
	for name in ["base"] + design.parts().map(func(p): return p.id):
		if (name != "base" and name not in parts) or not _places[folder].has(name):
			continue
		var place: Array = _places[folder][name]
		var source := Rect2(place[0], place[1], place[2], place[3])
		canvas.draw_texture_rect_region(picture, Rect2(ground.position + Vector2(place[4], place[5]) * by, source.size * by), source, tint)
