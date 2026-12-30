class_name Style
extends RefCounted

## Hoe het spel eruitziet. De speler kiest de stijl van de gevechten en die van de speelmap elk
## apart, bij een nieuw spel of in de instellingen. De keuze verandert niets aan het spel zelf.
##
## Versie 1.0 van het uiterlijk is CLASSIC, alle andere stijlen horen bij versie 2.0.
##
## CLASSIC is de eerste stijl van het spel: stripfiguren die Figure, Furniture en BattleGround zelf
## tekenen. Die blijft bestaan en kan gewoon verder groeien. GRITTY gebruikt de tekeningen in
## res://gritty, zie GrittyLook. COMIC is hetzelfde met andere vechters, uit res://gritty/comic. Een nieuwe stijl toevoegen: zet hem in FIGHTS of MAPS.

const SETTINGS_PATH := "user://settings.cfg"
const CLASSIC := "classic"
const GRITTY := "gritty"
const COMIC := "comic"

const FIGHTS := {
	GRITTY: "Gritty night 2.0",
	COMIC: "Comic hero 2.0",
	CLASSIC: "Classic 1.0",
}

const MAPS := {
	"day": "City by day 2.0",
	"crime": "Crime board 2.0",
	"metro": "Metro map 2.0",
	CLASSIC: "Classic 1.0",
}

static var fights := GRITTY
static var map := "day"

static func _static_init() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		fights = _known(config.get_value("style", "fights", fights), FIGHTS)
		map = _known(config.get_value("style", "map", map), MAPS)

static func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen staan in hetzelfde bestand en blijven staan
	config.set_value("style", "fights", fights)
	config.set_value("style", "map", map)
	config.save(SETTINGS_PATH)

## Of de getekende plekken en vechters te zien zijn, in GRITTY of in COMIC
static func is_gritty() -> bool:
	return fights in [GRITTY, COMIC]

## Een lege kaart in de gekozen stijl, zie CityMap
static func new_map(columns: int, rows: int, block_size: float, tiles := []) -> CityMap:
	match map:
		"day":
			return CityMapDay.new(columns, rows, block_size, tiles)
		"crime":
			return CityMapCrime.new(columns, rows, block_size, tiles)
		"metro":
			return CityMapMetro.new(columns, rows, block_size, tiles)
	return CityMap.new(columns, rows, block_size, tiles)

## Een stijl die niet meer bestaat, wordt de eerste uit de lijst
static func _known(style: String, options: Dictionary) -> String:
	return style if options.has(style) else options.keys()[0]
