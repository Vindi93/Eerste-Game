class_name BuildingArt
extends RefCounted

## Tekent een gebouw in de stijl van de gang die het bouwde. De tekeningen zitten in buildings.webp in
## de map van die gang, zie GangDesign. In buildings.json staat van elke tekening de plek in het
## plaatje (x, y, breedte, hoogte) en waar hij komt vanaf de linkerbovenhoek van de grond. De naam is
## het gebouw uit Building met een nummer: "cafe_1", "cafe_2", "cafe_3". Heeft een gang van een gebouw
## nog geen tekening, dan komt die uit res://gangs/shared of uit COMMON_PICTURE.

const GROUND := 224.0                      # zo breed en hoog is de grond van een gebouw in het plaatje
const COMMON_PICTURE := "res://gritty/map/buildings.webp"
const COMMON_CELL := Vector2(320, 400)     # één tekening in het gewone plaatje
const COMMON_CORNER := Vector2(28, 160)    # daarin de linkerbovenhoek van de grond
# De kolommen in het gewone plaatje. Van elk gebouw staan er COMMON_LOOKS onder elkaar.
const COMMON := [Building.CAFE, Building.SHOP, Building.GYM, Building.HOSPITAL, Building.YOUTH_CENTER,
	Building.NIGHTCLUB, Building.FIGHT_CLUB, Building.CASINO, Building.VILLA, Building.HARBOR]
const COMMON_LOOKS := 3

static var _common: Texture2D
static var _places := {}   # gang -> inhoud van buildings.json, leeg als ze die niet heeft

## Uit hoeveel tekeningen je kunt kiezen als deze gang dit gebouw bouwt
static func looks(gang_type: String, building: String) -> int:
	var folder := _folder(gang_type, building)
	if folder == "":
		return COMMON_LOOKS
	var count := 1
	while _places_of(folder).has("%s_%d" % [building, count + 1]):
		count += 1
	return count

## look begint bij 0 en mag hoger zijn dan het aantal tekeningen, dan begint het weer vooraan
static func draw(canvas: CanvasItem, gang_type: String, building: String, look: int, ground: Rect2, tint := Color.WHITE) -> void:
	var folder := _folder(gang_type, building)
	var number := look % looks(gang_type, building)
	var by := ground.size.x / GROUND
	if folder == "":
		if _common == null:
			_common = load(COMMON_PICTURE)   # vasthouden, anders is de tekening weg voor hij op het scherm staat
		var source := Rect2(Vector2(COMMON.find(building), number) * COMMON_CELL, COMMON_CELL)
		canvas.draw_texture_rect_region(_common, Rect2(ground.position - COMMON_CORNER * by, COMMON_CELL * by), source, tint)
		return
	var place: Array = _places_of(folder)["%s_%d" % [building, number + 1]]
	var part := Rect2(place[0], place[1], place[2], place[3])
	canvas.draw_texture_rect_region(GangDesign.of(folder).picture("buildings.webp"),
		Rect2(ground.position + Vector2(place[4], place[5]) * by, part.size * by), part, tint)

## De map met tekeningen van dit gebouw, of "" als het in het gewone plaatje staat
static func _folder(gang_type: String, building: String) -> String:
	for folder: String in [gang_type, GangDesign.SHARED]:
		if _places_of(folder).has(building + "_1"):
			return folder
	return ""

static func _places_of(folder: String) -> Dictionary:
	if not _places.has(folder):
		var path := GangDesign.FOLDER + folder + "/buildings.json"
		_places[folder] = load(path).data if folder != "" and ResourceLoader.exists(path) else {}
	return _places[folder]
