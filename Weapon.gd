class_name Weapon
extends RefCounted

## Slagwapens die je voor een personage kunt kopen, van goedkoop naar duur.
## strength telt op bij elke klap, speed laat het personage sneller slaan (niet sneller lopen).
## Een wapen met forged is niet te koop, dat maakt een smederij, zie HomeRules.
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.

const KNUCKLES := "knuckles"
const KATANA := "katana"

const INFO := {
	KNUCKLES: {"name": "Brass knuckles", "short": "Knuckles", "price": 15, "strength": 3, "speed": 0},
	"knife": {"name": "Knife", "price": 30, "strength": 3, "speed": 5},
	"bat": {"name": "Baseball bat", "short": "Bat", "price": 45, "strength": 8, "speed": 0},
	"machete": {"name": "Machete", "price": 75, "strength": 9, "speed": 4},
	KATANA: {"name": "Katana", "price": 110, "strength": 12, "speed": 5, "forged": true},
}

static func title(type: String) -> String:
	return INFO[type].name

## De naam zoals die in een klein vak past
static func short_title(type: String) -> String:
	return INFO[type].get("short", INFO[type].name)

## Prijs van een wapen, of 0 zonder wapen
static func price(type: String) -> int:
	return INFO[type].price if type != "" else 0

static func strength(type: String) -> int:
	return INFO[type].strength if type != "" else 0

static func speed(type: String) -> int:
	return INFO[type].speed if type != "" else 0

## Komt dit wapen alleen uit een smederij?
static func is_forged(type: String) -> bool:
	return INFO[type].has("forged")

static func bonus_text(type: String) -> String:
	var text := "+%d strength" % strength(type)
	if speed(type) > 0:
		text += ", +%d attack speed" % speed(type)
	return text

## Welke wapens je kunt kopen, de goedkoopste eerst
static func for_sale() -> Array:
	return INFO.keys().filter(func(type): return not is_forged(type))

## Welke wapens je kunt kopen die beter zijn dan dit, de goedkoopste eerst
static func better_than(type: String) -> Array:
	return for_sale().filter(func(other): return price(other) > price(type))
