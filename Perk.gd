class_name Perk
extends RefCounted

## Karaktertrekken van personages. Een perk toevoegen: zet hem hier in INFO en verwerk wat hij
## doet in Unit. Een perk die alleen waarden verandert heeft aan "stats" genoeg.
## De namen links worden ook in opgeslagen spellen gebruikt, dus die niet meer veranderen.

const RECKLESS := "reckless"
const LOYAL_DOG := "loyal_dog"
const GIANT := "giant"
const OPPORTUNIST := "opportunist"
const SLIPPERY := "slippery"
const DIE_HARD := "die_hard"
const LONE_WOLF := "lone_wolf"
const SHOWMAN := "showman"
const SMOOTH_TALKER := "smooth_talker"

const START_CHANCE := 0.5     # kans dat een nieuw personage meteen een perk heeft
const LEVEL := 5              # op dit level krijgt iedereen er een bij
const RECKLESS_DAMAGE := 1.3
const RECKLESS_TAKEN := 1.2
const LOYAL_DAMAGE := 1.25
const OPPORTUNIST_DAMAGE := 1.15
const LONE_WOLF_DAMAGE := 1.35
const DIE_HARD_HEALTH := 0.3  # onder dit deel van zijn gezondheid...
const DIE_HARD_TAKEN := 0.7   # ...krijgt een Die hard nog maar dit deel van de schade

# excludes = gaat niet samen met deze perk
const INFO := {
	RECKLESS: {"name": "Reckless", "text": "Hits 30% harder but takes 20% more damage. Always charges, never backs off and is not impressed by a reputation."},
	LOYAL_DOG: {"name": "Loyal like a dog", "text": "Rushes to protect the Don and friends in trouble. Hits their attackers 25% harder.",
		"stats": {"loyalty": 5}, "excludes": LONE_WOLF},
	GIANT: {"name": "Giant", "text": "Big and strong, but slow and easy to hit. Cannot be knocked back.",
		"stats": {"max_health": 20, "strength": 2, "speed": -3, "agility": -5}, "excludes": SLIPPERY},
	OPPORTUNIST: {"name": "Opportunist", "text": "Picks weak or distracted enemies and hits them 15% harder."},
	SLIPPERY: {"name": "Slippery", "text": "Very hard to hit.", "stats": {"agility": 6}, "excludes": GIANT},
	DIE_HARD: {"name": "Die hard", "text": "Takes 30% less damage when badly wounded, and never backs off."},
	LONE_WOLF: {"name": "Lone wolf", "text": "Hits 35% harder with no friends close by, but gets nothing from their aura.",
		"excludes": LOYAL_DOG},
	SHOWMAN: {"name": "Showman", "text": "Earns double aura in fights.", "stats": {"aura": 3}},
	SMOOTH_TALKER: {"name": "Smooth talker", "text": "Everyone wants to be their friend.", "stats": {"charisma": 5}},
}

static func title(type: String) -> String:
	return INFO[type].name

static func description(type: String) -> String:
	var text: String = INFO[type].text
	var changes: Array[String] = []
	for stat in INFO[type].get("stats", {}):
		changes.append("%+d %s" % [INFO[type].stats[stat], "health" if stat == "max_health" else stat])
	return text if changes.is_empty() else "%s (%s)" % [text, ", ".join(changes)]

## Welke perks iemand met deze perks er nog bij kan krijgen
static func available(current: Array[String]) -> Array:
	return INFO.keys().filter(func(type):
		return type not in current and INFO[type].get("excludes", "") not in current)
