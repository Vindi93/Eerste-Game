class_name CafeArena

## Elke bende heeft haar eigen café om in te vechten. Wie het gebouwd heeft, bepaalt welk café het is, ook
## als een ander het nu bezit. Zo'n plek heet "cafe_" met het type van de bende erachter.
##
## Zo'n café is één grote tekening voor een liggend scherm, met een vaste inrichting. Daarom wordt er altijd
## in SCREEN gevochten en past Battle dat beeld in het echte scherm, zie Battle._fit_to_screen. Op een staand
## scherm of in de klassieke stijl is het gevecht in het gewone café.
##
## De tekeningen staan per bende in res://gritty/cafes:
## - floor: de vloer, de muren en de straat
## - items: alles wat in de weg staat, zie CafePiece. layout.json zegt waar het staat en hoeveel vloer het inneemt
## - light: hoe licht het waar is, dat gaat over alles heen
## - lamps: lampen en neon, die hangen boven het licht
## In layout.json staan ook de gewone meubels uit Furniture, de ingang en waar de tekening van de lampen begint.

const PREFIX := "cafe_"
const NAMES := {
	"cafe_irish": "Irish tea room",
	"cafe_bikers": "Biker roadhouse",
	"cafe_skinheads": "Scooter café",
	"cafe_mafia": "Mafia espresso",
	"cafe_hooligans": "Beer garden",
	"cafe_yakuza": "Ramen bar",
	"cafe_miami": "Tiki bar",
	"cafe_cartels": "Cantina",
}
const PICTURES := "res://gritty/cafes/%s/%s"
const SCREEN := Vector2(2275, 1280)
const PICTURE_SCALE := 1 / 1.5
const FLOOR := Rect2(40, 296, 2195, 846)   # hier kun je lopen
const DOOR_WIDTH := 320.0
const FURNITURE_SCALE := 1.5   # de meubels blijven even groot, ook als de figuurtjes kleiner worden
const LEAST_WIDTH := 1.5       # zoveel keer breder dan hoog moet het scherm minstens zijn
const FULL_EFFECT := 12.0      # tot zoveel verdedigers telt de inrichting helemaal mee, zie damage
const NO_EFFECT := 25.0        # en vanaf zoveel telt extra schade niet meer
const LIGHT_LAYER := 1         # boven iedereen, maar onder de knoppen

## Het café van de bende die het gebouwd heeft. In oude spellen is dat niet bekend, dan telt de eigenaar.
static func of(node: MapNode) -> String:
	var type := node.builder
	if type == "" and node.owner:
		type = node.owner.type
	return PREFIX + type if NAMES.has(PREFIX + type) else Building.CAFE

static func is_cafe(place: String) -> bool:
	return NAMES.has(place)

## Of deze cafés nu te gebruiken zijn, zie bovenaan
static func available() -> bool:
	var size := (Engine.get_main_loop() as SceneTree).root.get_visible_rect().size
	return Style.is_gritty() and size.x >= size.y * LEAST_WIDTH

## De plek waar het gevecht echt is
static func fitting(place: String) -> String:
	return Building.CAFE if is_cafe(place) and not available() else place

static func picture(place: String, part: String) -> Texture2D:
	return load(PICTURES % [place.trim_prefix(PREFIX), part + ".webp"])

static func layout(place: String) -> Dictionary:
	return load(PICTURES % [place.trim_prefix(PREFIX), "layout.json"]).data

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
