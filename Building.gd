class_name Building
extends RefCounted

## De speciale gebouwen in de stad en wat ze doen. Een nieuw gebouw toevoegen:
## 1. zet het hier in INFO (tiles_per = één per zoveel tegels),
## 2. geef het een tekening in CityTile._draw_building(),
## 3. doet het meer dan geld opbrengen, voeg dat dan toe in MapController._use_buildings().
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.

const VILLA := "villa"
const GYM := "gym"
const HOSPITAL := "hospital"
const YOUTH_CENTER := "youth_center"
const CAFE := "cafe"
const SHOP := "shop"
const NIGHTCLUB := "nightclub"

const GYM_SPOTS := 4            # zoveel personages kunnen tegelijk trainen
const TRAINING_TURNS := 3       # beurten training voor één verbetering
const MAX_TRAINED := 8          # zoveel verbeteringen kan één personage in de gym halen
const HOSPITAL_MIN := 25        # herstel per beurt in het ziekenhuis
const HOSPITAL_MAX := 35
const RECRUIT_TURNS := 3        # het jeugdhuis levert om de zoveel beurten iemand
const VILLA_COVER := 0.25       # zoveel minder schade voor wie de villa verdedigt

const INFO := {
	VILLA: {"name": "Villa"},   # staat alleen op de startplekken
	GYM: {"name": "Gym", "tiles_per": 40},
	HOSPITAL: {"name": "Hospital", "tiles_per": 40},
	YOUTH_CENTER: {"name": "Youth center", "tiles_per": 40},
	CAFE: {"name": "Café", "tiles_per": 30, "income": 10},
	SHOP: {"name": "Shop", "tiles_per": 30, "income": 15},
	NIGHTCLUB: {"name": "Nightclub", "tiles_per": 80, "income": 30},
}

static func title(type: String) -> String:
	return INFO[type].name

## Wat het gebouw de eigenaar per beurt oplevert
static func income(type: String) -> int:
	return INFO[type].get("income", 0) if type != "" else 0

static func description(type: String) -> String:
	match type:
		VILLA:
			return "A Don's home. Whoever defends it takes %d%% less damage." % roundi(VILLA_COVER * 100)
		GYM:
			return "Up to %d people here train. Every %d turns they gain a stat point." % [GYM_SPOTS, TRAINING_TURNS]
		HOSPITAL:
			return "Your troops here recover %d to %d health per turn." % [HOSPITAL_MIN, HOSPITAL_MAX]
		YOUTH_CENTER:
			return "Brings its owner a new recruit every %d turns." % RECRUIT_TURNS
	return "Earns its owner $%d per turn." % income(type)

## Hoeveel er van elk gebouw in een stad van deze grootte komen, minstens één
static func counts_for(tile_count: int) -> Dictionary:
	var counts := {}
	for type in INFO:
		if INFO[type].has("tiles_per"):
			counts[type] = maxi(1, roundi(float(tile_count) / INFO[type].tiles_per))
	return counts
