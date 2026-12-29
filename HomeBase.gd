class_name HomeBase
extends RefCounted

## Wat er over een thuisbasis vastligt. Ze begint klein en krijgt geen levels: je bouwt er losse onderdelen
## bij. Welke dat zijn en hoe de basis groeit, staat per gang in GangDesign. Verovert een andere bende
## de basis, dan blijven de onderdelen staan en werken ze voor haar. Wat de onderdelen tijdens het spel
## doen, staat in HomeRules.

const SIZE := 2                # een thuisbasis is zoveel blokken breed en hoog
const START_INCOME := 50
const START_COVER := 0.15      # zoveel minder schade voor wie de thuisbasis verdedigt
const MAX_COVER := 0.5
const TRAINING_TURNS := 3      # zo lang duurt een verbetering bij het trainen in een thuisbasis

# De manieren waarop een basis kan groeien, zie GangDesign.growth, met de uitleg voor de speler
const FREE := "free"       # alles in elke volgorde
const PATHS := "paths"     # een onderdeel kan pas na andere, zie "after" in GangDesign.parts
const CREW := "crew"       # een onderdeel kan pas bij genoeg leden, zie "needs"
const LAND := "land"       # een onderdeel kan pas bij genoeg blokken, zie "needs"
const WINS := "wins"       # gewonnen gevechten maken het volgende onderdeel goedkoper
const SPOTS := "spots"     # er past maar een deel, maar slopen kan
const CREDIT := "credit"   # de helft meteen betalen, de rest later met rente
const LABOR := "labor"     # goedkoop, maar het duurt even en er moeten genoeg leden thuis zijn

const WIN_DISCOUNT := 50        # zoveel dollar scheelt een gewonnen gevecht...
const MAX_WIN_DISCOUNT := 0.5   # ...tot dit deel van de prijs
const MAX_PARTS := 5            # zoveel onderdelen passen er bij SPOTS
const SCRAP_VALUE := 0.75       # zoveel van de prijs krijg je terug als je iets sloopt
const CREDIT_TURNS := 5
const CREDIT_INTEREST := 0.2
const LABOR_PRICE := 0.7
const LABOR_TURNS := 3
const LABOR_CREW := 4           # zoveel leden moeten er thuis zijn, anders ligt het werk stil

const GROWTH := {
	FREE: "Build the parts in any order you like.",
	PATHS: "There are two paths, and the parts of a path go in order.",
	CREW: "The more members you have, the more you can build. Once built, a part stays.",
	LAND: "The more blocks you own, the more you can build. Once built, a part stays.",
	WINS: "Every battle you win makes the next part $%d cheaper, down to half the price. Then you start counting again." % WIN_DISCOUNT,
	SPOTS: "There is room for %d parts. Tear one down and you get %d%% of its price back." % [MAX_PARTS, roundi(SCRAP_VALUE * 100)],
	CREDIT: "Pay half now and the rest in %d turns, with %d%% interest. If you cannot pay, the part closes until you can." % [CREDIT_TURNS, roundi(CREDIT_INTEREST * 100)],
	LABOR: "Your own people build it: %d%% cheaper, but it takes %d turns and at least %d of them have to be home." % [
		roundi((1 - LABOR_PRICE) * 100), LABOR_TURNS, LABOR_CREW],
}

# Getallen die bij een effect horen maar niet per onderdeel verschillen
const INTEREST_MAX := 60        # hoogste rente per beurt...
const INTEREST_STEP := 15       # ...en zoveel meer voor elk ander onderdeel
const GAMBLE_SPREAD := 60       # zoveel meer of minder kan een gok opleveren
const PATIENCE_MAX := 60
const PER_MEMBER_MAX := 120
const WORKERS_MAX := 140
const GROUPS_MAX := 125
const LAND_MAX := 130
const SHIPMENT_TURNS := 4
const MATCH_TURNS := 5
const GROUP_SIZE := 5           # zoveel leden tegelijk is een groep
const NURSE_BEDS := 5
const SPAR_SPOTS := 4
const SPAR_LEVEL := 4           # vanaf dit level leer je niets meer van sparren
const POOL_AURA := 15
const FEW_DEFENDERS := 10       # met minder verdedigers helpt few_cover
const CROWD_STEP := 5
const CROWD_COVER_MAX := 0.14
const KILLS_PER_TATTOO := 5
const VENDETTA_TIME := 8.0
const FLIGHT_SEATS := 6
const MAX_PERKS := 3            # wie er zoveel heeft, krijgt er in een schrijn geen meer bij

# Wat een onderdeel kan doen: de uitleg, wat er op de plek van elk getal komt, en hoeveel dollar per beurt
# het de computer ongeveer waard is (0 = het geld zelf, zie HomeRules.money_of).
# In het lijstje met getallen is een tekst de waarde van het onderdeel ("$" = een bedrag, "%" = een deel,
# "" = zoals het is). Een getal staat er altijd hetzelfde bij, en een getal tussen [] is een bedrag.
const EFFECTS := {
	# Geld, elke beurt
	"income": ["earns $%d per turn", ["$"], 0],
	"interest": ["earns %d%% interest on your savings every turn, up to $%d. Every other part raises that limit by $%d", ["%", [INTEREST_MAX], INTEREST_STEP], 0],
	"per_building": ["earns $%d per turn for every building you own", ["$"], 0],
	"smuggling": ["earns $%d per turn, or twice that if you own a harbor", ["$"], 0],
	"gamble": ["a gamble that earns about $%d per turn, sometimes much more and sometimes much less", ["$"], 0],
	"patience": ["earns $%d more every turn that you keep it, up to $%d", ["$", [PATIENCE_MAX]], 0],
	"per_member": ["earns $%d per turn for every member, up to $%d", ["$", [PER_MEMBER_MAX]], 0],
	"workers": ["earns $%d per turn for everyone who is home, up to $%d", ["$", [WORKERS_MAX]], 0],
	"per_group": ["earns $%d per turn for every group away from a home base, up to $%d", ["$", [GROUPS_MAX]], 0],
	"per_star": ["$%d more for every member with a star next to their name", ["$"], 0],
	"per_block": ["earns $%d per turn for every block you own, up to $%d", ["$", [LAND_MAX]], 0],
	"shipment": ["brings in $%d every %d turns", ["$", SHIPMENT_TURNS], 0],
	# Geld, als er iets gebeurt
	"win_money": ["earns $%d for every battle you win", ["$"], 35],
	"scrap": ["earns $%d for every block you take from another gang", ["$"], 48],
	"collection": ["collects $%d for every member who falls", ["$"], 30],
	"blood_money": ["whoever attacks this place and loses pays you $%d", ["$"], 8],
	# Leden
	"recruit_turns": ["brings a new troop every %d turns", [""], 13],
	"veteran_turns": ["brings a Soldier every %d turns", [""], 16],
	"cousin_turns": ["brings a new troop every %d turns, as long as another gang is bigger", [""], 13],
	"recruit_discount": ["recruits cost you %d%% less", ["%"], 6],
	"group_discount": ["recruits cost %d%% less if you buy %d at once", ["%", GROUP_SIZE], 10],
	"match": ["match day every %d turns: the earnings per member double, and recruits cost %d%% less", [MATCH_TURNS, "%"], 26],
	"nomads": ["recruits can also arrive at any other block you own. Click that block first", [], 15],
	"tough": ["new members start with %d more health and 1 more strength", [""], 12],
	"poach": ["after a battle you win, %d%% chance that one of the losers joins you", ["%"], 13],
	"loyalty_gifts": ["the chance that one of yours joins the winner is %d%% smaller", ["%"], 10],
	# Beter worden en herstellen
	"train": ["%d people here can train, like in a gym", [""], 9],
	"sparring": ["%d people here gain %d experience per turn, up to level %d", [SPAR_SPOTS, "", SPAR_LEVEL], 15],
	"perk_turns": ["someone here gets an extra perk every %d turns", [""], 13],
	"pool": ["%d people here gain 1 aura per turn, up to %d", ["", POOL_AURA], 10],
	"tattoo": ["everyone gets 1 defense for every %d kills, up to %d", [KILLS_PER_TATTOO, ""], 10],
	"nurse": ["the %d worst wounded here recover %d more health per turn", [NURSE_BEDS, ""], 8],
	"heal": ["everyone here recovers %d more health per turn", [""], 8],
	"road_heal": ["everyone away from home recovers %d more health per turn", [""], 12],
	"party": ["whoever wins a battle recovers %d health", [""], 15],
	"wake": ["for every friend who fell, the others recover %d health after the battle", [""], 12],
	"underdog_xp": ["whoever survives a battle while outnumbered gets %d%% more experience", ["%"], 12],
	# Wapens
	"weapon_discount": ["weapons cost you %d%% less", ["%"], 12],
	"katana_turns": ["forges a katana every %d turns. Nobody else has those", [""], 22],
	"steel_toes": ["everyone without a weapon gets %d more strength", [""], 25],
	"salvage": ["after a battle you win, you keep the weapons of fallen enemies", [], 28],
	# Vechten in de hele stad
	"oyabun": ["as long as your Don is here, everyone in the city hits %d%% harder", ["%"], 20],
	"courage": ["whoever starts a turn here hits %d%% harder in the next battle", ["%"], 12],
	"bull": ["whoever starts a turn here deals %d%% more damage with the first hit of the next battle", ["%"], 10],
	"luck": ["everyone in the city dodges %d%% more hits", ["%"], 15],
	"vendetta": ["after a death, friends close by hit %d%% harder for %d seconds", ["%", VENDETTA_TIME], 15],
	"second_life": ["%d%% chance that the first of yours to fall in a battle survives", ["%"], 20],
	# De basis verdedigen
	"cover": ["defenders take %d%% less damage", ["%"], 10],
	"few_cover": ["with fewer than %d defenders, they take %d%% less damage", [FEW_DEFENDERS, "%"], 8],
	"crowd_cover": ["defenders take %d%% less damage for every %d of them, up to %d%%", ["%", CROWD_STEP, CROWD_COVER_MAX * 100], 10],
	"turf_cover": ["your troops on the blocks around this place take %d%% less damage", ["%"], 8],
	"don_cover": ["your Don takes %d%% less damage here", ["%"], 6],
	"underdog_hit": ["outnumbered defenders hit %d%% harder", ["%"], 10],
	"snipers": ["attackers start the battle with %d%% less health", ["%"], 12],
	"dazzle": ["the aura of attackers does not work here", [], 5],
	"guards": ["%d hired guards help to defend this place", [""], 12],
	"alarm": ["all your troops on the blocks around this place come to help when it is attacked, not just half of them", [], 10],
	"tunnel": ["if this place falls, your Don and %d others escape to your nearest block", [""], 8],
	# Verplaatsen
	"ride": ["a group that leaves from here can go %d blocks far through your own area", [""], 15],
	"flight_turns": ["every %d turns, up to %d people can fly from here to any block you own", ["", FLIGHT_SEATS], 15],
}

static func describe(part: Dictionary, gang: Gang) -> String:
	var lines: Array[String] = []
	for effect in EFFECTS:
		if part.has(effect):
			var values := []
			for kind in EFFECTS[effect][1]:
				if kind is Array:
					values.append(gang.adjusted(kind[0], "income"))
				elif kind is String:
					values.append(gang.adjusted(part[effect], "income") if kind == "$" else roundi(part[effect] * (100 if kind == "%" else 1)))
				else:
					values.append(roundi(kind))
			lines.append(EFFECTS[effect][0] % values)
	var text := ", ".join(lines)
	return text.left(1).to_upper() + text.substr(1) + "."

## De gewone prijs voor deze bende. Wat ze er nu voor betaalt, hangt af van hoe de basis groeit, zie HomeRules.price.
static func cost(part: Dictionary, gang: Gang) -> int:
	return gang.adjusted(part.cost, "upgrade_cost")

## De waarde van een effect van alle onderdelen die nu werken bij elkaar
static func total(node: MapNode, effect: String) -> float:
	var sum := 0.0
	for part in working(node):
		sum += part.get(effect, 0)
	return sum

static func built(node: MapNode) -> Array[Dictionary]:
	return node.design().parts().filter(func(p): return p.id in node.parts)

## Wat er staat en niet dicht is omdat het niet betaald werd
static func working(node: MapNode) -> Array[Dictionary]:
	return node.design().parts().filter(func(p): return p.id in node.parts and not node.tallies.has(SHUT + p.id))

static func missing(node: MapNode) -> Array[Dictionary]:
	return node.design().parts().filter(func(p): return p.id not in node.parts and not node.tallies.has(WORK + p.id))

# ---------- Wat een basis onthoudt ----------

# De sleutels in MapNode.tallies. Ze staan ook in opgeslagen spellen. Achter de laatste drie komt de id van het onderdeel.
const WON := "wins"            # gewonnen gevechten sinds het laatste onderdeel
const PATIENCE := "patience"   # beurten dat de koivijver groeit
const FLIGHT := "flight"       # beurten tot het vliegtuig weer kan
const WORK := "work:"          # beurten tot dit klaar is
const DEBT := "debt:"          # termijnen die nog betaald moeten worden
const SHUT := "shut:"          # dicht, want de laatste termijn is niet betaald

## Wat er overblijft als een andere bende de basis overneemt: alleen het bouwwerk zelf gaat door
static func after_capture(tallies: Dictionary) -> Dictionary:
	var kept := {}
	for key: String in tallies:
		if key.begins_with(WORK):
			kept[key] = tallies[key]
	return kept
