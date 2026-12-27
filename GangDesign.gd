class_name GangDesign
extends RefCounted

## Wat een gang herkenbaar maakt: haar Dons, de mugshots van haar leden, en haar thuisbasis met de
## onderdelen die je erbij kunt bouwen. Elke gang heeft hiervoor een eigen map in res://gangs, met
## de naam uit GangType. Aan een gang werken kan dus zonder iets aan de andere te veranderen.
##
## In die map staat:
## design.gd        past de functies hieronder aan. Alles wat er niet in staat, blijft zoals hier.
## mug_<naam>.webp  een mugshot van MUG_SIZE, met een doorzichtige achtergrond. De naam is het
##                  nummer van het lid in res://gritty/gangs (1 tot en met 7) of de id van een Don.
##                  Zonder bestand komt het gezicht uit de tekening voor de gevechten.
## base.webp en base.json  de tekeningen van de thuisbasis, zie HomeArt.
## buildings.webp en buildings.json  hoe een café, haven of ander gebouw eruitziet als deze gang het
##                  op een bouwplot zet, zie BuildingArt.

const FOLDER := "res://gangs/"
const SHARED := "shared"             # voor wat een gang zelf nog niet heeft
const MUG_SIZE := Vector2(240, 300)  # het gezicht staat in het vierkant bovenin, met wat ruimte eromheen

static var _designs := {}
static var _pictures := {}

var type := ""

# ---------- Voor design.gd ----------

## De Dons waarmee deze gang kan beginnen, elk met een ander karakter. De speler krijgt de eerste, de
## computer een willekeurige. Voorbeeld met alles erin:
## {"id": "tommy", "name": "Tommy Byrne", "figure": 0, "story": "Never raises his voice."}
## id = staat in opgeslagen spellen, dus niet meer veranderen. Een getal kan niet.
## name = voornaam en achternaam, leeg = een willekeurige naam
## figure = welke tekening in res://gritty/gangs hij in een gevecht heeft
## story = korte zin voor in het scherm met gangs (hoeft niet)
func dons() -> Array[Dictionary]:
	return [{"id": "don", "name": "", "figure": GrittyLook.DON}]

## Hoe de thuisbasis heet, midden in een zin en zonder lidwoord: "garage" of "social club"
func base_name() -> String:
	return "home base"

## Hoe de thuisbasis groeit: een van de manieren uit HomeBase.GROWTH
func growth() -> String:
	return HomeBase.FREE

## Wat je aan de thuisbasis kunt bouwen. Elk onderdeel kan één keer. Voorbeeld:
## {"id": "workshop", "name": "Workshop", "cost": 300, "weapon_discount": 0.15}
## id = staat in opgeslagen spellen en in base.json, dus niet meer veranderen
## cost = de gewone prijs. "upgrade_cost" uit GangType telt daar nog overheen.
## after = alleen bij HomeBase.PATHS: wat er al moet staan. Elke lijst met id's is genoeg.
## needs = alleen bij HomeBase.CREW en HomeBase.LAND: zoveel leden of blokken zijn er nodig
## Verder één of meer effecten uit HomeBase.EFFECTS.
func parts() -> Array[Dictionary]:
	return [
		{"id": "wall", "name": "Wall and gate", "cost": 200, "cover": 0.07},
		{"id": "vault", "name": "Vault", "cost": 700, "income": 120, "cover": 0.05},
		{"id": "bunks", "name": "Bunkhouse", "cost": 350, "recruit_turns": 4},
		{"id": "office", "name": "Back office", "cost": 400, "income": 70},
		{"id": "sickroom", "name": "Sickroom", "cost": 200, "heal": 10},
	]

# ---------- Voor de rest van het spel ----------

## Het ontwerp van deze gang. Een bende uit een oud spel zonder type krijgt het gewone ontwerp.
static func of(gang_type: String) -> GangDesign:
	if not _designs.has(gang_type):
		var path := FOLDER + gang_type + "/design.gd"
		var design: GangDesign = load(path).new() if GangType.INFO.has(gang_type) and ResourceLoader.exists(path) else GangDesign.new()
		design.type = gang_type
		_designs[gang_type] = design
	return _designs[gang_type]

## De Don met deze id. Bestaat die niet meer, dan de eerste.
func don(id: String) -> Dictionary:
	for option in dons():
		if option.id == id:
			return option
	return dons()[0]

## Het onderdeel met deze id, of een lege Dictionary als het niet meer bestaat
func part(id: String) -> Dictionary:
	for option in parts():
		if option.id == id:
			return option
	return {}

## Een bestand uit de map van deze gang, of null als ze dat niet heeft
func picture(file: String) -> Texture2D:
	var path := FOLDER + type + "/" + file
	if not _pictures.has(path):
		_pictures[path] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[path]
