class_name Weapon
extends RefCounted

## Slagwapens die je voor een personage kunt kopen, van goedkoop naar duur.
## strength telt op bij elke klap, speed laat het personage sneller slaan (niet sneller lopen).
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.

const INFO := {
	"knuckles": {"name": "Brass knuckles", "price": 15, "strength": 3, "speed": 0},
	"knife": {"name": "Knife", "price": 30, "strength": 3, "speed": 5},
	"bat": {"name": "Baseball bat", "price": 45, "strength": 8, "speed": 0},
	"machete": {"name": "Machete", "price": 75, "strength": 9, "speed": 4},
}

static func title(type: String) -> String:
	return INFO[type].name

## Prijs van een wapen, of 0 zonder wapen
static func price(type: String) -> int:
	return INFO[type].price if type != "" else 0

static func strength(type: String) -> int:
	return INFO[type].strength if type != "" else 0

static func speed(type: String) -> int:
	return INFO[type].speed if type != "" else 0

static func bonus_text(type: String) -> String:
	var text := "+%d strength" % strength(type)
	if speed(type) > 0:
		text += ", +%d attack speed" % speed(type)
	return text

## Welke wapens beter zijn dan dit, de goedkoopste eerst
static func better_than(type: String) -> Array:
	return INFO.keys().filter(func(other): return price(other) > price(type))
