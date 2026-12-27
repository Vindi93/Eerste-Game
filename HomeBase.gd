class_name HomeBase
extends RefCounted

## De regels van een thuisbasis. Ze begint klein en krijgt geen levels: je bouwt er losse onderdelen
## bij, in de volgorde die je wilt. Welke dat zijn, staat per gang in GangDesign.parts(). Verovert
## een andere bende de basis, dan blijven de onderdelen staan en kan die er verder aan bouwen.

const SIZE := 2                # een thuisbasis is zoveel blokken breed en hoog
const START_INCOME := 50
const START_COVER := 0.15      # zoveel minder schade voor wie de thuisbasis verdedigt
const MAX_COVER := 0.5
const TRAINING_TURNS := 3      # zo lang duurt een verbetering bij het trainen in een thuisbasis

# Wat een onderdeel kan doen: de uitleg, met wat je met de waarde vermenigvuldigt voor in de tekst, en
# hoeveel dollar per beurt een waarde van 1 de computer waard is
const EFFECTS := {
	"income": ["earns $%d per turn", 1, 1.0],
	"cover": ["defenders take %d%% less damage", 100, 100.0],
	"recruit_turns": ["brings a new troop every %d turns", 1, 0.0],   # zie _worth
	"heal": ["everyone here recovers %d more health per turn", 1, 0.8],
	"train": ["%d people here can train, like in a gym", 1, 3.0],
	"weapon_discount": ["weapons cost you %d%% less", 100, 60.0],
	"recruit_discount": ["recruits cost you %d%% less", 100, 60.0],
}

static func describe(part: Dictionary, gang: Gang) -> String:
	var lines: Array[String] = []
	for effect in EFFECTS:
		if part.has(effect):
			var value: float = gang.adjusted(part[effect], "income") if effect == "income" else part[effect]
			lines.append(EFFECTS[effect][0] % roundi(value * EFFECTS[effect][1]))
	var text := ", ".join(lines)
	return text.left(1).to_upper() + text.substr(1) + "."

static func cost(part: Dictionary, gang: Gang) -> int:
	return gang.adjusted(part.cost, "upgrade_cost")

## Hoeveel dit onderdeel de computer per beurt ongeveer waard is
static func worth(part: Dictionary, gang: Gang) -> float:
	var total := 0.0
	for effect in EFFECTS:
		if part.has(effect):
			total += part[effect] * EFFECTS[effect][2] * (gang.factor("income") if effect == "income" else 1.0)
	if part.has("recruit_turns"):
		total += float(MapController.RECRUIT_PRICE) / part.recruit_turns
	return total

## De waarde van een effect van alle gebouwde onderdelen bij elkaar
static func total(node: MapNode, effect: String) -> float:
	var sum := 0.0
	for part in built(node):
		sum += part.get(effect, 0)
	return sum

static func built(node: MapNode) -> Array[Dictionary]:
	return node.design().parts().filter(func(p): return p.id in node.parts)

static func missing(node: MapNode) -> Array[Dictionary]:
	return node.design().parts().filter(func(p): return p.id not in node.parts)

static func income(node: MapNode, gang: Gang = null) -> int:
	var amount := START_INCOME + int(total(node, "income"))
	return gang.adjusted(amount, "income") if gang else amount

static func cover(node: MapNode) -> float:
	return minf(MAX_COVER, START_COVER + total(node, "cover"))

## Hoeveel nieuwe leden de onderdelen opleveren in deze beurt, als de eigenaar haar zoveel beurten heeft
static func recruits(node: MapNode, turns: int) -> int:
	return built(node).filter(func(p): return p.has("recruit_turns") and turns % int(p.recruit_turns) == 0).size()

static func description(node: MapNode, gang: Gang) -> String:
	var text := "Earns its owner $%d per turn. Defenders take %d%% less damage." % [income(node, gang), roundi(cover(node) * 100)]
	var names := built(node).map(func(p): return p.name)
	return text + (" Built: %s." % ", ".join(names) if not names.is_empty() else "")
