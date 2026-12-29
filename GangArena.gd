class_name GangArena

## Elke bende heeft van sommige gebouwen een eigen arena om in te vechten. Wie het gebouwd heeft, bepaalt welke
## dat is, ook als een ander het nu bezit. Zo'n plek heet naar het gebouw en het type van de bende, zoals "cafe_irish".
##
## Zo'n arena is één grote tekening voor een liggend scherm, met een vaste inrichting. Daarom wordt er altijd
## in SCREEN gevochten en past Battle dat beeld in het echte scherm, zie Battle._fit_to_screen. Op een staand
## scherm of in de klassieke stijl is het gevecht in het gewone gebouw.
##
## Een nieuw gebouw erbij: zet het in ARENAS, met de map in res://gritty waar de tekeningen per bende staan:
## - floor: de vloer, de muren en de straat
## - items: alles wat in de weg staat, zie GangPiece. layout.json zegt waar het staat en hoeveel vloer het inneemt
## - light: hoe licht het waar is, dat gaat over alles heen
## - lamps: lampen en neon, die hangen boven het licht
## - preview: het kleine plaatje om een arena te kiezen
## In layout.json staan ook de gewone meubels uit Furniture, de ingang en waar de tekening van de lampen begint.

const ARENAS := {
	Building.CAFE: {"folder": "cafes", "names": {
		"irish": "Irish tea room",
		"bikers": "Biker roadhouse",
		"skinheads": "Scooter café",
		"mafia": "Mafia espresso",
		"hooligans": "Beer garden",
		"yakuza": "Ramen bar",
		"miami": "Tiki bar",
		"cartels": "Cantina",
	}},
	Building.NIGHTCLUB: {"folder": "nightclubs", "names": {
		"irish": "The Barrel",
		"bikers": "V-Twin club",
		"skinheads": "Ska club",
		"mafia": "Rosa Nera",
		"hooligans": "Extra Time",
		"yakuza": "Dragon club",
		"miami": "Mojito club",
		"cartels": "Templo",
	}},
	Building.HOSPITAL: {"folder": "hospitals", "names": {
		"irish": "St. Brigid's",
		"bikers": "Body shop",
		"skinheads": "Doctor's bus",
		"mafia": "Private clinic",
		"hooligans": "Dock vet",
		"yakuza": "Lotus clinic",
		"miami": "Beauty clinic",
		"cartels": "Farmacia",
	}},
	Building.CASINO: {"folder": "casinos", "names": {
		"irish": "Pot of Gold",
		"bikers": "Lucky 13",
		"skinheads": "Top Hat",
		"mafia": "Il Padrino",
		"hooligans": "Lucky Dog",
		"yakuza": "Cho-Han",
		"miami": "Casino boat",
		"cartels": "El Sol",
	}},
	Building.SHOP: {"folder": "shops", "names": {
		"irish": "Caps & Coats",
		"bikers": "Spare parts",
		"skinheads": "Boots & Braces",
		"mafia": "Alimentari",
		"hooligans": "Casuals",
		"yakuza": "24H Konbini",
		"miami": "Ocean Mall",
		"cartels": "Mercado",
	}},
	Building.GYM: {"folder": "gyms", "names": {
		"irish": "The Forge",
		"bikers": "Scrap gym",
		"skinheads": "Strongman gym",
		"mafia": "Palestra",
		"hooligans": "Bare Knuckle",
		"yakuza": "Sumo hall",
		"miami": "Gold Pump",
		"cartels": "El Toro",
	}},
	Building.YOUTH_CENTER: {"folder": "youth_centers", "names": {
		"irish": "Music school",
		"bikers": "Mini MX",
		"skinheads": "The Jungle",
		"mafia": "Chess club",
		"hooligans": "Table Kings",
		"yakuza": "Arcade",
		"miami": "Skate Bay",
		"cartels": "Lowriders",
	}},
	Building.HARBOR: {"folder": "harbors", "names": {
		"irish": "Smugglers' cove",
		"bikers": "Raven ferry",
		"skinheads": "Shipyard",
		"mafia": "Palazzo Rosa",
		"hooligans": "Dock Dogs",
		"yakuza": "Fish market",
		"miami": "Seaplane bay",
		"cartels": "Submarine base",
	}},
}
const PICTURES := "res://gritty/%s/%s/%s"
const SCREEN := Vector2(2275, 1280)
const PICTURE_SCALE := 1 / 1.5
const FLOOR := Rect2(40, 296, 2195, 846)   # hier kun je lopen
const DOOR_WIDTH := 320.0
const FURNITURE_SCALE := 1.5   # de meubels blijven even groot, ook als de figuurtjes kleiner worden
const LEAST_WIDTH := 1.5       # zoveel keer breder dan hoog moet het scherm minstens zijn
const FULL_EFFECT := 12.0      # tot zoveel verdedigers telt de inrichting helemaal mee, zie damage
const NO_EFFECT := 25.0        # en vanaf zoveel telt extra schade niet meer
const LIGHT_LAYER := 1         # boven iedereen, maar onder de knoppen

static func place_of(building: String, type: String) -> String:
	return building + "_" + type

## Van welk gebouw deze plek is, zoals "cafe" voor "cafe_irish". Een andere plek blijft wat hij is.
static func building_of(place: String) -> String:
	return place.left(place.rfind("_")) if has(place) else place

static func _gang_of(place: String) -> String:
	return place.get_slice("_", place.get_slice_count("_") - 1)

static func has(place: String) -> bool:
	var building := place.left(maxi(0, place.rfind("_")))
	return ARENAS.has(building) and ARENAS[building].names.has(_gang_of(place))

static func title(place: String) -> String:
	return ARENAS[building_of(place)].names[_gang_of(place)]

static func all() -> Array:
	var places := []
	for building in ARENAS:
		for type in ARENAS[building].names:
			places.append(place_of(building, type))
	return places

## De arena van de bende die dit gebouw gebouwd heeft, of het gewone gebouw als die er niet is.
## In oude spellen is de bouwer niet bekend, dan telt de eigenaar.
static func of(node: MapNode) -> String:
	var type := node.builder
	if type == "" and node.owner:
		type = node.owner.type
	var place := place_of(node.building, type)
	return place if has(place) else node.building

## Of deze arena's nu te gebruiken zijn, zie bovenaan
static func available() -> bool:
	var size := (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size
	return Style.is_gritty() and size.x >= size.y * LEAST_WIDTH

## De plek waar het gevecht echt is
static func fitting(place: String) -> String:
	return place if available() else building_of(place)

static func _path(place: String, file: String) -> String:
	return PICTURES % [ARENAS[building_of(place)].folder, _gang_of(place), file]

## Het pakketje met de tekeningen van deze plek, zie Packs. Leeg voor een gewoon gebouw.
static func packs_of(place: String) -> Array:
	return [Packs.name_of(_path(place, "floor.webp"))] if has(place) else []

static func picture(place: String, part: String) -> Texture2D:
	return load(_path(place, part + ".webp"))

static func layout(place: String) -> Dictionary:
	return load(_path(place, "layout.json")).data

## Welk deel van de schade bij de verdedigers aankomt. De inrichting is altijd dezelfde, en waar de deur en de
## bar staan maakt veel uit. Zonder dit wint de verdediger in de ene zaak veel vaker dan in de andere.
## Extra schade weegt in grote gevechten veel zwaarder, daarom neemt die af als er meer verdedigers zijn.
static func damage(place: String, defenders: int) -> float:
	var normal: float = layout(place).damage
	if normal <= 1:
		return normal
	return lerpf(normal, 1.0, clampf(inverse_lerp(FULL_EFFECT, NO_EFFECT, defenders), 0, 1))

## Het licht en de lampen, om over het gevecht heen te leggen
static func light(place: String) -> Array[Sprite2D]:
	var layers: Array[Sprite2D] = []
	for part in ["light", "lamps"]:
		var layer := Sprite2D.new()
		layer.texture = picture(place, part)
		layer.centered = false
		layer.z_index = LIGHT_LAYER
		layer.scale = Vector2.ONE * PICTURE_SCALE
		layers.append(layer)
	layers[0].scale = SCREEN / layers[0].texture.get_size()
	var shade := CanvasItemMaterial.new()
	shade.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	layers[0].material = shade
	var at: Array = layout(place).lamps_at
	layers[1].position = Vector2(at[0], at[1])
	return layers
