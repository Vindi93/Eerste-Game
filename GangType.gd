class_name GangType
extends RefCounted

## De soorten bendes, elk met eigen sterktes en zwaktes. Een nieuw type toevoegen kan door
## het hier in INFO te zetten: de uitleg in het spel wordt uit deze getallen gemaakt.
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.
##
## stats = punten die elk nieuw lid erbij krijgt (een naam uit GangMember)
## club = eigen naam van de bende, met een eigen pictogram in BuildingIcon (hoeft niet)
## short = naam voor waar weinig plaats is (hoeft niet)
## defect = kans (0 tot 1) dat na een verloren gevecht iemand overloopt naar de winnaar (hoeft niet)
## revenge = zoveel harder slaan vrienden in de buurt als er iemand valt (0.3 = 30%), REVENGE_TIME lang (hoeft niet)
## factors = waarmee prijzen, inkomsten en aantallen worden vermenigvuldigd, zie FACTORS

const MAFIA := "mafia"
const BIKERS := "bikers"
const SKINHEADS := "skinheads"
const YAKUZA := "yakuza"
const HOOLIGANS := "hooligans"
const IRISH := "irish"
const MIAMI := "miami"
const CARTELS := "cartels"

const REVENGE_TIME := 5.0   # seconden

const INFO := {
	MAFIA: {
		"name": "Mafia", "club": "La Rosa Nera", "color": Color("8d5fd3"),
		"motto": "Money is power. They own the city before anyone throws a punch.",
		"stats": {},
		"factors": {"income": 1.15, "upgrade_cost": 0.85, "recruit_cost": 1.25},
	},
	YAKUZA: {
		"name": "Yakuza", "club": "Iron Koi", "color": Color("df4a42"),
		"motto": "Few in number, but trained and well armed.",
		"stats": {"speed": 2, "defense": 2},
		"factors": {"weapon_cost": 0.75, "start_troops": 0.8, "recruit_cost": 1.15},
	},
	HOOLIGANS: {
		"name": "Hooligans", "club": "Dock Dogs", "color": Color("ee9a2b"),
		"motto": "There is always another one. They win by numbers.",
		"stats": {"defense": -2},
		"factors": {"start_troops": 1.2, "recruit_cost": 0.75},
	},
	SKINHEADS: {
		"name": "Skins", "club": "Steel Toes Crew", "color": Color("6cb644"),
		"motto": "Hard hitters who can take a beating, but bad at business.",
		"stats": {"strength": 3, "max_health": 10, "speed": -1},
		"factors": {"income": 0.95},
	},
	BIKERS: {
		"name": "Bikers", "club": "Rust Ravens MC", "color": Color("28b3c4"),
		"motto": "Always armed, always on the road, never at home.",
		"stats": {"strength": 1},
		"factors": {"weapon_cost": 0.5, "upgrade_cost": 1.2},
	},
	IRISH: {
		"name": "The Irish", "club": "Copper Foxes", "color": Color("9c5f35"),
		"motto": "Broke and outnumbered, and that is when they fight hardest.",
		"stats": {"loyalty": 4, "max_health": 10},
		"factors": {"start_money": 0.75},
	},
	MIAMI: {
		"name": "Miami Gangsters", "short": "Miami", "club": "Flamingo Bay", "color": Color("f0609e"),
		"motto": "The best earners in the city, but nobody is loyal for long.",
		"stats": {"loyalty": -4}, "defect": 0.5,
		"factors": {"income": 1.25},
	},
	CARTELS: {
		"name": "Mexican Cartels", "short": "Cartels", "club": "Hueso Blanco", "color": Color("f5cf2a"),
		"motto": "The old guard from the border. Hurt one of them and the rest come for you.",
		"stats": {"strength": 1}, "revenge": 0.3,
		"factors": {"upgrade_cost": 1.05},
	},
}

# Per factor: de uitleg bij meer en bij minder, en of meer gunstig is
const FACTORS := {
	"income": ["Buildings earn %d%% more", "Buildings earn %d%% less", true],
	"recruit_cost": ["Recruits cost %d%% more", "Recruits cost %d%% less", false],
	"weapon_cost": ["Weapons cost %d%% more", "Weapons cost %d%% less", false],
	"upgrade_cost": ["Building and upgrading cost %d%% more", "Building and upgrading cost %d%% less", false],
	"start_troops": ["Starts with %d%% more troops", "Starts with %d%% fewer troops", true],
	"start_money": ["Starts with %d%% more money", "Starts with %d%% less money", true],
}
const STAT_NAMES := {"max_health": "health"}   # de andere waarden heten in het spel hetzelfde

static func title(type: String) -> String:
	return INFO[type].name

static func short_title(type: String) -> String:
	return INFO.get(type, {}).get("short", "")

## De korte naam als die er is, anders de hele
static func nickname(type: String) -> String:
	var short := short_title(type)
	return short if short != "" else title(type)

## Pictogram voor BuildingIcon
static func icon(type: String) -> String:
	return type if INFO.get(type, {}).has("club") else Building.VILLA

## Kans dat er na een verloren gevecht iemand overloopt. Oude spellen kunnen een bende zonder type hebben.
static func defect_chance(type: String) -> float:
	return INFO.get(type, {}).get("defect", 0.0)

## Hoeveel harder iemand slaat nadat er vlakbij een vriend viel
static func revenge(type: String) -> float:
	return INFO.get(type, {}).get("revenge", 0.0)

static func strengths(type: String) -> Array[String]:
	return _effects(type, true)

static func weaknesses(type: String) -> Array[String]:
	return _effects(type, false)

## De gunstige of juist de ongunstige eigenschappen, als korte zinnen
static func _effects(type: String, good: bool) -> Array[String]:
	var lines: Array[String] = []
	var stats: Dictionary = INFO[type].stats
	for stat in stats:
		if (stats[stat] > 0) == good:
			lines.append("Everyone has %+d %s" % [stats[stat], STAT_NAMES.get(stat, stat)])
	var factors: Dictionary = INFO[type].factors
	for key in factors:
		var more: bool = factors[key] > 1.0
		if (more == FACTORS[key][2]) == good:
			lines.append(FACTORS[key][0 if more else 1] % roundi(absf(factors[key] - 1.0) * 100))
	if good and revenge(type) > 0:
		lines.append("When someone falls, friends close by hit %d%% harder for %d seconds" % [roundi(revenge(type) * 100), roundi(REVENGE_TIME)])
	if not good and defect_chance(type) > 0:
		lines.append("After a lost fight, %d%% chance that someone joins the winner" % roundi(defect_chance(type) * 100))
	return lines
