class_name CityRules
extends RefCounted

## Wie de stad in handen heeft. Wie lang genoeg een groot deel houdt, wint. En wordt één bende veel sterker
## dan de rest, dan richten alle andere zich eerst op haar.

const WIN_SHARE := 0.6         # zoveel van de stad moet een bende houden...
const WIN_SHARE_CROWDED := 0.5   # ...of zoveel als er met veel bendes begonnen is...
const CROWDED := 6             # ...en dat is vanaf zoveel
const WIN_TURNS := 5           # zoveel beurten lang
# De grens waarop de anderen zich tegen de sterkste keren: zoveel keer een eerlijk deel met drie bendes...
const LIMIT_TIMES := 1.5
const LIMIT_STEP := 0.2        # ...en zoveel meer voor elke bende extra. Met twee bendes geldt de regel niet.
const LEAST_GANGS := 3
const FROM_TURN := 10          # eerder zijn alle bendes nog zo klein dat een toevallige voorsprong niets zegt
const BUILT_FROM := 0.9        # zaken tellen pas mee als zoveel van alle plekken voor een zaak bebouwd is, eerder is één winkel al een groot deel
const AI_HUNT := 4.0           # zoveel liever valt de computer die bende aan...
const AI_SPARE := 2.0          # ...en zoveel minder graag een ander
const AI_DARE := 0.8           # tegen die bende durft hij ook met minder overmacht aan te vallen, zie MapController.AI_ATTACK_RATIO

var map: MapController
var strongest: Gang = null     # tegen wie de anderen samenspannen, of null
var _told: Gang = null         # over wie de speler het al weet, zie news

func _init(controller: MapController) -> void:
	map = controller

func playing() -> Array:
	return map.gangs.filter(func(g): return not g.is_rogue and map._gang_is_alive(g))

# ---------- De stad houden ----------

func win_share() -> float:
	return WIN_SHARE_CROWDED if map.gangs.size() >= CROWDED else WIN_SHARE

## Welk deel van de stad van deze bende is. Waar niemand mag komen, telt niet mee.
func share_of(gang: Gang) -> float:
	var places := map.nodes.values().filter(func(n): return map._can_enter(n.position))
	return float(map._count_blocks(places.filter(func(n): return n.owner == gang))) / maxi(1, map._count_blocks(places))

func holds_city(gang: Gang) -> bool:
	return not gang.is_rogue and share_of(gang) >= win_share()

## Telt aan het begin van haar beurt of deze bende de stad nog in handen heeft
func new_turn(gang: Gang) -> void:
	gang.city_turns = gang.city_turns + 1 if holds_city(gang) else 0
	if gang.city_turns == 1:
		map.event_log.city_held(gang, share_of(gang))
	update_strongest()

## Wie te veel blokken kwijtraakt, moet opnieuw beginnen met tellen
func check_holders() -> void:
	for gang in map.gangs:
		if gang.city_turns > 0 and not holds_city(gang):
			gang.city_turns = 0

## De bende die de stad lang genoeg heeft gehouden, of null
func winner() -> Gang:
	for gang in map.gangs:
		if gang.city_turns >= WIN_TURNS:
			return gang
	return null

# ---------- De sterkste ----------

## Vanaf welk deel van alle kracht de anderen zich tegen een bende keren, met zoveel bendes over
static func limit(count: int) -> float:
	return (LIMIT_TIMES + LIMIT_STEP * (count - LEAST_GANGS)) / count if count >= LEAST_GANGS else INF

## Of er genoeg zaken gebouwd zijn om ze mee te tellen
func counts_businesses() -> bool:
	var places := map.nodes.values().filter(func(n): return n.building != "" and not n.is_home and map._can_enter(n.position))
	return not places.is_empty() and places.filter(func(n): return not n.is_plot).size() >= places.size() * BUILT_FROM

## Welk deel van het totaal elke bende heeft, als bende -> {income, businesses, troops, all}. all is het
## gemiddelde, zonder de zaken zolang die nog niet meetellen.
func strengths() -> Dictionary:
	var amounts := {}
	var totals := {"income": 0.0, "businesses": 0.0, "troops": 0.0}
	for gang in playing():
		amounts[gang] = {
			"income": maxf(0, map._income_of(gang)),
			"businesses": float(map.nodes.values().filter(func(n): return n.owner == gang and n.building != "" and not n.is_plot and not n.is_home).size()),
			"troops": float(map._members_of(gang).size()),
		}
		for key in totals:
			totals[key] += amounts[gang][key]
	var counted := totals.keys().filter(func(key): return totals[key] > 0 and (key != "businesses" or counts_businesses()))
	for gang in amounts:
		var parts: Dictionary = amounts[gang]
		for key in totals:
			parts[key] /= maxf(1, totals[key])
		parts.all = counted.reduce(func(sum, key): return sum + parts[key], 0.0) / maxi(1, counted.size())
	return amounts

func update_strongest() -> void:
	strongest = null
	if map.turn_number < FROM_TURN:
		return
	var parts := strengths()
	for gang in parts:
		if parts[gang].all >= limit(parts.size()) and (strongest == null or parts[gang].all > parts[strongest].all):
			strongest = gang

## Op wie de andere bendes het nu gemunt hebben. Wie bijna wint gaat voor.
func hunted() -> Gang:
	var best: Gang = null
	for gang in map.gangs:
		if gang.city_turns > (best.city_turns if best else 0):
			best = gang
	return best if best else strongest

## Hoe graag deze computerbende iets van die ander aanvalt, bovenop wat de plek waard is
func ai_hunt(gang: Gang, other: Gang) -> float:
	var target := hunted()
	if target == null or gang == target or gang.is_rogue or other.is_rogue:
		return 0.0
	return AI_HUNT if other == target else -AI_SPARE

func ai_dare(gang: Gang, other: Gang) -> float:
	return AI_DARE if ai_hunt(gang, other) > 0 else 1.0

# ---------- Wat de speler ervan ziet ----------

## Wat er sinds de vorige beurt van de speler is veranderd, als {gang, title, text}, of leeg
func news() -> Dictionary:
	var item := {}
	var holder := hunted()
	if holder and holder.city_turns > 0:
		var left := WIN_TURNS - holder.city_turns
		var turns := "1 more turn" if left == 1 else "%d more turns" % left
		item = {"gang": holder, "title": "You hold the city" if holder.is_player else "%s hold the city" % capital(holder),
			"text": "Keep at least %d%% of it for %s and you win." % [roundi(win_share() * 100), turns] if holder.is_player
				else "They have %d%% of it. Bring them below %d%% within %s, or they win." % [
					floori(share_of(holder) * 100), roundi(win_share() * 100), turns]}
	elif strongest and _told != strongest:
		item = {"gang": strongest, "title": "You are taking over" if strongest.is_player else "%s are taking over" % capital(strongest),
			"text": "You are the strongest gang by far. All other gangs now go for you first." if strongest.is_player
				else "They are the strongest gang by far. All other gangs now go for them first."}
	if strongest:
		_told = strongest   # wie even onder de grens zakt, is daarna geen nieuws meer
	return item

func capital(gang: Gang) -> String:
	return map.event_log.capital(gang.name_with_the)
