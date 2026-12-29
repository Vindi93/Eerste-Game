class_name Tactic
extends RefCounted

## Hoe een bende een gevecht aanpakt. De speler kiest het in TacticScreen, de computer met pick().
## Het bepaalt alleen hoe iedereen beweegt en waar hij op let: geen enkele tactiek wint vanzelf van een andere.
## Battle regelt waar iedereen binnenkomt en wie waar hoort te staan, Unit wat iemand daarmee doet.

enum { NONE, STORM, SURROUND, PROTECT }

const ALL := [STORM, SURROUND, PROTECT]
const LEAST := {STORM: 1, SURROUND: 4, PROTECT: 3}   # met minder mensen kan het niet
const ASK_FROM := 4            # met minder mensen aan een van beide kanten telt wat de speler het laatst koos

const NAMES := {STORM: "Storm", SURROUND: "Surround", PROTECT: "Protect the Don"}
const NO_DON := "Stay together"   # PROTECT zonder Don: dan staat de hoogste in rang in het midden

# Per tactiek: wat er gebeurt, wat er goed en slecht aan is, en wanneer het handig is
const ATTACK_TEXTS := {
	STORM: ["Straight at them. Nobody waits at the door for the rest.", "A hard first blow", "Open to hits", "You are with more, or they are spread out"],
	SURROUND: ["Half take the front. The others go round and come in from the side.", "Hits from behind", "Split up at first", "You have enough people to split up"],
	PROTECT: ["%s stays in the middle. The others keep a ring around them.", "Take less damage", "Slow, no chasing", "You are with fewer, or cannot afford to lose them"],
}
const DEFEND_TEXTS := {
	STORM: ["Go straight at them before they are all here.", "A hard first blow", "Open to hits", "They come in bit by bit"],
	SURROUND: ["Spread out and close in on them from all sides.", "Hits from behind", "Nobody stands together", "You are with more"],
	PROTECT: ["%s stays in the middle. The others keep a ring around them.", "Take less damage", "Slow, no chasing", "You are with fewer, or cannot afford to lose them"],
}
# Wat er in beeld komt als het gevecht begint
const NEWS := {STORM: "%s go straight at them", SURROUND: "%s close in from all sides", PROTECT: "%s stay close together"}

# ---------- Wat het in een gevecht doet ----------

const FIRST_BLOW := 1.4        # zoveel harder is de eerste klap van wie bestormt...
const OPEN_TAKEN := 1.08       # ...maar hij krijgt zelf ook meer schade
const BEHIND := 1.5            # zoveel harder slaat wie omsingelt op een vijand die met een ander bezig is
const RING_TAKEN := 0.88       # deel van de schade dat aankomt bij wie in de kring staat

static func fits(tactic: int, count: int) -> bool:
	return count >= LEAST[tactic]

static func title(tactic: int, has_don: bool) -> String:
	return NO_DON if tactic == PROTECT and not has_don else NAMES[tactic]

## Wat de computer kiest. Dat past meestal bij hoe hij ervoor staat, maar je weet het nooit zeker.
static func pick(members: Array[GangMember], enemies: int) -> int:
	var ratio := float(members.size()) / maxi(1, enemies)
	var chances := {
		STORM: 3.0 if ratio > 1.3 else 1.5,
		SURROUND: 2.5 if ratio > 1.0 else 1.0,
		PROTECT: (3.0 if ratio < 0.9 else 1.0) + (1.0 if members.any(func(m): return m.is_don) else 0.0),
	}
	var able := ALL.filter(func(tactic): return fits(tactic, members.size()))
	var left: float = randf() * able.reduce(func(sum, tactic): return sum + chances[tactic], 0.0)
	for tactic in able:
		left -= chances[tactic]
		if left <= 0:
			return tactic
	return STORM
