class_name Building
extends RefCounted

## De speciale gebouwen in de stad en wat ze doen. Een nieuwe stad heeft alleen thuisbasissen en lege
## bouwplots. Wie een plot bezit, kiest zelf wat erop komt, zie MapController._build. Een nieuw gebouw
## toevoegen:
## 1. zet het hier in INFO (build = wat het kost om te bouwen, limit = zoveel mag een bende er hoogstens
##    hebben om er nog een te bouwen, waterside = alleen aan het water, spot = één per stad op zo'n plek
##    en niet te bouwen, neutral = niemand kan het bezitten),
## 2. geef het een pictogram in BuildingIcon.draw() en een tekening, zie BuildingArt,
## 3. doet het meer dan geld opbrengen, voeg dat dan toe in MapController._use_buildings().
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.
##
## Een lijst met drie waarden geldt voor level 1, 2 en 3.

const VILLA := "villa"             # een thuisbasis, met eigen regels in HomeBase
const PLOT := "plot"               # een lege bouwplot
const GYM := "gym"
const HOSPITAL := "hospital"
const YOUTH_CENTER := "youth_center"
const CAFE := "cafe"
const SHOP := "shop"
const NIGHTCLUB := "nightclub"
const FIGHT_CLUB := "fight_club"   # neutraal: niemand kan haar bezitten of erop staan, zie FightClub
const FIGHT_CLUB_OPEN := false     # voorlopig dicht: ze komt niet in de stad en niet in de uitleg
const HARBOR := "harbor"
const CASINO := "casino"

const MAX_LEVEL := 3
const TILES_PER_PLOT := 6           # één bouwplot per zoveel tegels
const WATER_PLOTS := 0.35           # zoveel daarvan ligt ongeveer aan het water
const SAME_EXTRA := 0.5             # elk gebouw dat je al van een soort hebt, maakt het volgende zoveel duurder
const MAX_TRAINED := 8               # zoveel verbeteringen kan één personage in de gym halen
const GYM_SPOTS := [4, 5, 6]         # zoveel personages kunnen tegelijk trainen
const TRAINING_TURNS := [3, 2, 1]    # beurten training voor één verbetering
const HOSPITAL_BEDS := [4, 7, 10]    # zoveel personages worden tegelijk verzorgd
const HOSPITAL_MIN := [25, 40, 60]   # herstel per beurt in een bed
const HOSPITAL_MAX := [35, 50, 70]
const CLUB_SPOTS := [1, 2, 3]        # zoveel personages krijgen per beurt aura in de nachtclub
const CLUB_MAX_AURA := [15, 20, 25]  # meer aura moet je in gevechten verdienen
const HARBOR_DISCOUNT := [0.2, 0.3, 0.4]   # zoveel goedkoper zijn wapens voor de eigenaar
# Een avond in het casino: [kans, deel van de gemiddelde opbrengst, wat erbij staat].
# Gemiddeld komt dit precies uit op het bedrag bij income.
const CASINO_NIGHTS := [[0.3, 0.2, "Bad night"], [0.6, 0.9, ""], [0.1, 4.0, "Jackpot!"]]
const RECRUIT_TURNS := [3, 2, 1]     # het jeugdhuis levert om de zoveel beurten iemand

# build = de prijs om het te bouwen, costs = de prijs van level 2 en van level 3
const INFO := {
	VILLA: {"name": "Home base"},   # staat alleen op de startplekken
	PLOT: {"name": "Empty plot"},
	GYM: {"name": "Gym", "build": 40, "costs": [60, 120]},
	HOSPITAL: {"name": "Hospital", "build": 40, "costs": [60, 120]},
	YOUTH_CENTER: {"name": "Youth center", "build": 90, "costs": [130, 260]},
	CAFE: {"name": "Café", "build": 30, "income": [12, 26, 45], "costs": [50, 100]},
	SHOP: {"name": "Shop", "build": 45, "income": [16, 33, 54], "costs": [70, 140]},
	NIGHTCLUB: {"name": "Nightclub", "build": 80, "income": [22, 40, 62], "costs": [100, 200]},
	FIGHT_CLUB: {"name": "Fight club", "spot": "center", "neutral": true},
	HARBOR: {"name": "Harbor", "build": 200, "limit": 1, "waterside": true, "income": [60, 110, 180], "costs": [160, 320]},
	CASINO: {"name": "Casino", "build": 180, "limit": 1, "income": [50, 100, 170], "costs": [150, 300]},   # gemiddeld, zie CASINO_NIGHTS
}

static func title(type: String) -> String:
	return INFO[type].name

## Of niemand dit gebouw kan bezitten
static func is_neutral(type: String) -> bool:
	return type != "" and INFO[type].get("neutral", false)

## De waarde uit een lijst hierboven die bij dit level hoort
static func at_level(values: Array, level: int) -> Variant:
	return values[level - 1]

## Wat het gebouw deze bende per beurt oplevert. Zonder bende krijg je het gewone bedrag.
static func income(type: String, level: int, gang: Gang = null) -> int:
	if type == "" or not INFO[type].has("income"):
		return 0
	var amount: int = at_level(INFO[type].income, level)
	return gang.adjusted(amount, "income") if gang else amount

## Prijs van het volgende level. Vraag dit alleen onder MAX_LEVEL.
static func upgrade_cost(type: String, level: int, gang: Gang) -> int:
	return gang.adjusted(INFO[type].costs[level - 1], "upgrade_cost")

## Wat het deze bende kost om dit te bouwen, als ze er al zoveel van heeft
static func build_cost(type: String, owned: int, gang: Gang) -> int:
	return gang.adjusted(roundi(INFO[type].build * (1.0 + SAME_EXTRA * owned)), "upgrade_cost")

static func description(type: String, level: int, gang: Gang = null) -> String:
	match type:
		PLOT:
			return "Whoever owns this can put up a building here."
		GYM:
			return "Up to %d people here train. They gain a stat point %s." % [
				at_level(GYM_SPOTS, level), _every(at_level(TRAINING_TURNS, level))]
		HOSPITAL:
			return "%d beds. Whoever is in one recovers %d to %d health per turn." % [
				at_level(HOSPITAL_BEDS, level), at_level(HOSPITAL_MIN, level), at_level(HOSPITAL_MAX, level)]
		YOUTH_CENTER:
			return "Brings its owner a new recruit %s." % _every(at_level(RECRUIT_TURNS, level))
		NIGHTCLUB:
			var spots: int = at_level(CLUB_SPOTS, level)
			return "Earns its owner $%d per turn. %s here gain%s aura every turn, up to %d." % [
				income(type, level, gang), "One person" if spots == 1 else "%d people" % spots, "s" if spots == 1 else "",
				at_level(CLUB_MAX_AURA, level)]
		FIGHT_CLUB:
			return "Nobody owns this place. Settle your beef here: challenge a gang to a fair fight with bare fists, for money, a building or a truce."
		HARBOR:
			return "Earns its owner $%d per turn. Weapons cost them %d%% less." % [
				income(type, level, gang), roundi(at_level(HARBOR_DISCOUNT, level) * 100)]
		CASINO:
			var average := income(type, level, gang)
			return "Earns its owner about $%d per turn: $%d on a bad night, $%d with a jackpot." % [
				average, roundi(average * CASINO_NIGHTS[0][1]), roundi(average * CASINO_NIGHTS[-1][1])]
	return "Earns its owner $%d per turn." % income(type, level, gang)

## Wat het casino deze beurt opbrengt: het bedrag en wat erbij staat
static func casino_night(level: int, gang: Gang) -> Array:
	var luck := randf()
	for night in CASINO_NIGHTS:
		luck -= night[0]
		if luck < 0 or night == CASINO_NIGHTS[-1]:
			return [roundi(income(CASINO, level, gang) * night[1]), night[2]]
	return []

## De gebouwen waar er precies één van in de stad staat
static func landmarks() -> Array:
	return in_city().filter(func(type): return INFO[type].has("spot"))

## De gebouwen die nu in een stad kunnen staan, naast de thuisbasissen en de lege plots
static func in_city() -> Array:
	return INFO.keys().filter(func(type): return type not in [VILLA, PLOT] and (type != FIGHT_CLUB or FIGHT_CLUB_OPEN))

## Wat je op een lege plot kunt bouwen
static func buildable() -> Array:
	return INFO.keys().filter(func(type): return INFO[type].has("build"))

## Waar een gevecht om dit blok is: in het gebouw, op de lege bouwplot, in het park of op straat, zie Outside
static func arena(node: MapNode) -> String:
	if node.building == VILLA:
		return HomeArena.of(node)
	if node.building == CAFE:
		return CafeArena.of(node)
	return Outside.PARK if node.is_park else node.building

static func _every(turns: int) -> String:
	return "every turn" if turns == 1 else "every %d turns" % turns
