class_name Building
extends RefCounted

## De speciale gebouwen in de stad en wat ze doen. Een nieuw gebouw toevoegen:
## 1. zet het hier in INFO (tiles_per = één per zoveel tegels, spot = één per stad, op zo'n plek,
##    neutral = niemand kan het bezitten),
## 2. geef het een tekening in BuildingIcon.draw(),
## 3. doet het meer dan geld opbrengen, voeg dat dan toe in MapController._use_buildings().
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.
##
## Een lijst met drie waarden geldt voor level 1, 2 en 3.

const VILLA := "villa"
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
const MAX_TRAINED := 8               # zoveel verbeteringen kan één personage in de gym halen
const VILLA_COVER := [0.15, 0.22, 0.30]   # zoveel minder schade voor wie de villa verdedigt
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

# costs = de prijs van level 2 en van level 3
const INFO := {
	VILLA: {"name": "Villa", "income": [50, 120, 240], "costs": [400, 900]},   # staat alleen op de startplekken
	GYM: {"name": "Gym", "tiles_per": 40, "costs": [100, 200]},
	HOSPITAL: {"name": "Hospital", "tiles_per": 40, "costs": [100, 200]},
	YOUTH_CENTER: {"name": "Youth center", "tiles_per": 40, "costs": [120, 250]},
	CAFE: {"name": "Café", "tiles_per": 30, "income": [10, 20, 35], "costs": [50, 100]},
	SHOP: {"name": "Shop", "tiles_per": 30, "income": [15, 30, 50], "costs": [70, 140]},
	NIGHTCLUB: {"name": "Nightclub", "tiles_per": 80, "income": [30, 55, 90], "costs": [120, 250]},
	FIGHT_CLUB: {"name": "Fight club", "spot": "center", "neutral": true},
	HARBOR: {"name": "Harbor", "spot": "waterside", "income": [60, 110, 180], "costs": [160, 320]},
	CASINO: {"name": "Casino", "spot": "center", "income": [50, 100, 170], "costs": [150, 300]},   # gemiddeld, zie CASINO_NIGHTS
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

static func description(type: String, level: int, gang: Gang = null) -> String:
	match type:
		VILLA:
			return "Earns its owner $%d per turn. Defenders take %d%% less damage." % [
				income(type, level, gang), roundi(at_level(VILLA_COVER, level) * 100)]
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

## De gebouwen die nu in een stad kunnen staan
static func in_city() -> Array:
	return INFO.keys().filter(func(type): return type != FIGHT_CLUB or FIGHT_CLUB_OPEN)

static func _every(turns: int) -> String:
	return "every turn" if turns == 1 else "every %d turns" % turns

## Hoeveel er van elk gewoon gebouw in een stad van deze grootte komen, minstens één
static func counts_for(tile_count: int) -> Dictionary:
	var counts := {}
	for type in INFO:
		if INFO[type].has("tiles_per"):
			counts[type] = maxi(1, roundi(float(tile_count) / INFO[type].tiles_per))
	return counts
