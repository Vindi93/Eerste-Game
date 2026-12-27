class_name FightNames
extends RefCounted

## Van wie je tijdens een gevecht de naam ziet. De speler kiest dat in de instellingen, apart voor de
## gevechten op de kaart en voor de eigen gevechten (CustomBattle). Het verandert niets aan het gevecht.

const SETTINGS_PATH := "user://settings.cfg"
const ALL := "all"
const LEADERS := "leaders"
const DONS := "dons"
const NOBODY := "nobody"
const LEADER_LEVEL: int = GangMember.RANK_LEVELS[GangMember.Rank.CAPO]

const TITLES := {
	ALL: "Everyone",
	LEADERS: "Level %d and up" % LEADER_LEVEL,
	DONS: "Only Dons",
	NOBODY: "Nobody",
}

static var fights := ALL
static var custom_fights := ALL

static func _static_init() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		fights = _known(config.get_value("names", "fights", fights))
		custom_fights = _known(config.get_value("names", "custom_fights", custom_fights))

static func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen staan in hetzelfde bestand en blijven staan
	config.set_value("names", "fights", fights)
	config.set_value("names", "custom_fights", custom_fights)
	config.save(SETTINGS_PATH)

## Of je met deze keuze de naam van dit personage ziet
static func shows(choice: String, member: GangMember) -> bool:
	match choice:
		LEADERS:
			return member.is_don or member.level >= LEADER_LEVEL
		DONS:
			return member.is_don
		NOBODY:
			return false
	return true

static func _known(choice: Variant) -> String:
	return choice if TITLES.has(choice) else ALL
