class_name GangDesign
extends RefCounted

## Wat een gang herkenbaar maakt: haar Dons, de mugshots van haar leden, en haar thuisbasis met de
## onderdelen die je erbij kunt bouwen. Elke gang heeft hiervoor een eigen map in res://gangs, met
## de naam uit GangType. Aan een gang werken kan dus zonder iets aan de andere te veranderen.
##
## In die map staat:
## design.gd        past de functies hieronder aan. Alles wat er niet in staat, blijft zoals hier.
## mug_<naam>.webp  een mugshot van MUG_SIZE, met een doorzichtige achtergrond. De naam is het
##                  nummer van het gezicht of de id van een Don. Gezicht 1 tot en met 7 horen bij de
##                  lichamen in res://gritty/gangs, daarna komen de extra gezichten uit people.json.
##                  Bij elk gezicht hoort ook een hoofd voor in een gevecht, zie "heads" in GrittyLook.
## scene.gd         wat er rond de Don gebeurt op het scherm waar je een gang kiest, zie DonScene.
## poster.webp      de Don van DonScene.POSTER groot, met een doorzichtige achtergrond.
## people.json      "men", "women" en "last" zijn de namen voor nieuwe leden. Een voornaam is één woord en
##                  staat in geen enkele gang bij allebei, want aan de naam zie je of iemand een vrouw is.
##                  "faces" zijn de extra gezichten vanaf nummer 8: bij elk staat welk
##                  lichaam uit res://gritty/gangs het in een gevecht heeft. Nieuwe achteraan toevoegen.
## base.webp en base.json  de tekeningen van de thuisbasis, zie HomeArt.
## buildings.webp en buildings.json  hoe een café, haven of ander gebouw eruitziet als deze gang het
##                  op een bouwplot zet, zie BuildingArt.

const FOLDER := "res://gangs/"
const SHARED := "shared"             # voor wat een gang zelf nog niet heeft
const MUG_SIZE := Vector2(240, 300)  # het gezicht staat in het vierkant bovenin, met wat ruimte eromheen

static var _designs := {}
static var _pictures := {}
static var _women := {}               # alle vrouwennamen van alle gangs

var type := ""
var _people := {}

# ---------- Voor design.gd ----------

## De Dons waarmee deze gang kan beginnen, elk met een ander karakter. De speler krijgt de eerste, de
## computer een willekeurige. Voorbeeld met alles erin:
## {"id": "tommy", "name": "Tommy Byrne", "figure": 0, "story": "Never raises his voice."}
## id = staat in opgeslagen spellen, dus niet meer veranderen. Een getal kan niet.
## name = voornaam en achternaam, leeg = een willekeurige naam
## figure = welk lichaam in res://gritty/gangs hij in een gevecht heeft
## story = korte zin voor in het scherm met gangs (hoeft niet)
func dons() -> Array[Dictionary]:
	return [{"id": "don", "name": "", "figure": GrittyLook.DON}]

## Wat haar Don zegt na een gevecht: "win", "lose" of "betrayed" als iemand naar de winnaar overliep.
## Korte zinnen zonder namen, want ook een opvolger zegt ze. Zie DonQuote.
func quotes() -> Dictionary:
	return {"win": ["This block is ours."], "lose": ["We will be back."], "betrayed": ["A traitor. I will remember that face."]}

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

## Namen voor nieuwe leden: "men", "women" of "last"
func names(kind: String) -> Array:
	return _people_data()[kind]

## Of dit in een van de gangs een vrouwennaam is
static func is_womans_name(first_name: String) -> bool:
	if _women.is_empty():
		for gang_type in GangType.INFO:
			for name in of(gang_type).names("women"):
				_women[name] = true
	return _women.has(first_name)

func face_count() -> int:
	return GrittyLook.WOMAN + _people_data().faces.size()

## Welk lichaam uit res://gritty/gangs bij dit gezicht hoort
func figure_of(face: int) -> int:
	return face if face <= GrittyLook.WOMAN else int(_people_data().faces[face - GrittyLook.WOMAN - 1])

## Een gezicht voor een nieuw lid, een dat zo min mogelijk in used voorkomt. Is er een figure
## opgegeven, dan liefst een gezicht dat bij dat lichaam hoort.
func pick_face(woman: bool, used: Array[int], figure := 0) -> int:
	var faces := range(1, face_count() + 1).filter(func(face): return (figure_of(face) == GrittyLook.WOMAN) == woman)
	var least: int = faces.map(func(face): return used.count(face)).min()
	var free := faces.filter(func(face): return used.count(face) == least)
	var alike := free.filter(func(face): return figure_of(face) == figure)
	return (free if alike.is_empty() else alike).pick_random()

func _people_data() -> Dictionary:
	if _people.is_empty():
		_people = load(FOLDER + type + "/people.json").data
	return _people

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
