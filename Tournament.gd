class_name Tournament
extends RefCounted

## Het schema en de uitslagen van een toernooi. Bij een afvaltoernooi gaat van elk gevecht de winnaar
## door naar de volgende ronde. In een competitie vecht iedereen één keer tegen iedereen.

class Match:
	var round: int
	var who: Array[int]        # plekken in Tournament.entrants
	var wins := {}             # wie -> hoeveel gevechten gewonnen
	var winner := -1
	var note := ""             # hoeveel er nog stonden

var entrants: Array[FightSide] = []
var setup: FightSetup
var matches: Array[Match] = []
var rounds := 0
var table: Array[Dictionary] = []   # per bende: won, lost, standing en kills over alle gevechten
var _kills := {}               # "bende/naam" -> [personage, bende, hoeveel]

func _init(from: FightSetup) -> void:
	setup = from
	entrants = setup.recruit()
	for i in range(entrants.size()):
		table.append({"won": 0, "lost": 0, "standing": 0, "kills": 0})
	var order: Array[int] = []
	order.assign(range(entrants.size()))
	order.shuffle()
	if setup.league:
		_plan_league(order)
	else:
		_plan_round(order)

# ---------- Schema ----------

func _add_match(who: Array[int]) -> void:
	var fight := Match.new()
	fight.round = rounds
	fight.who = who
	for i in who:
		fight.wins[i] = 0
	if who.size() == 1:   # niemand over om tegen te vechten
		fight.winner = who[0]
	matches.append(fight)

## Verdeelt iedereen zo eerlijk mogelijk. Wie overschiet, mag zonder gevecht door.
func _plan_round(order: Array[int]) -> void:
	rounds += 1
	for group in _split(order):
		var who: Array[int] = []
		who.assign(group)
		_add_match(who)

func _split(order: Array) -> Array:
	var groups := []
	var count := ceili(float(order.size()) / setup.per_fight)
	for i in range(count):
		var size := order.size() / count + int(i < order.size() % count)
		var from := i * (order.size() / count) + mini(i, order.size() % count)
		groups.append(order.slice(from, from + size))
	return groups

## Het hele schema van een afvaltoernooi, ook de rondes die nog moeten komen. Elke ronde is een lijst
## met per gevecht: match (null = nog niet bekend), size (hoeveel bendes) en from (de gevechten uit de
## ronde ervoor waarvan de winnaars hier tegen elkaar vechten).
func bracket() -> Array:
	var plan := [matches_in(1).map(func(m): return {"match": m, "size": m.who.size(), "from": []})]
	while plan[-1].size() > 1:
		var known := matches_in(plan.size() + 1)
		var groups := _split(_next_order(plan[-1].map(func(spot): return spot.size)))
		var next := []
		for i in range(groups.size()):
			next.append({"match": known[i] if i < known.size() else null, "size": groups[i].size(), "from": groups[i]})
		plan.append(next)
	return plan

## In welke volgorde de winnaars van een ronde de volgende in gaan. Alleen het laatste gevecht kan er
## een zonder tegenstander zijn. Wie daar vrij was, komt dan vooraan en vecht dus zeker.
func _next_order(sizes: Array) -> Array:
	var order := range(sizes.size())
	if sizes[-1] == 1:
		order.reverse()
	return order

## Iedereen schuift elke ronde een plek op rond de eerste, dan komt elk paar precies één keer voor
func _plan_league(order: Array[int]) -> void:
	if order.size() % 2 == 1:
		order.append(-1)   # wie tegen -1 moet, heeft een ronde vrij
	for turn in range(order.size() - 1):
		rounds += 1
		for i in range(order.size() / 2):
			var pair: Array[int] = [order[i], order[-1 - i]]
			if -1 not in pair:
				_add_match(pair)
		order.insert(1, order.pop_back())

func matches_in(round: int) -> Array[Match]:
	return matches.filter(func(m): return m.round == round)

func round_title(round: int) -> String:
	return round_name(round, matches_in(round).size())

## fights is hoeveel gevechten er in die ronde zijn
func round_name(round: int, fights: int) -> String:
	if not setup.league:
		match fights:
			1: return "Final"
			2: return "Semi-finals"
			4: return "Quarter-finals"
	return "Round %d" % round

## Het gevecht dat nu aan de beurt is, of null als het toernooi voorbij is
func next_match() -> Match:
	for fight in matches:
		if fight.winner < 0:
			return fight
	return null

# ---------- Uitslagen ----------

## Wie er meedoen aan dit gevecht, klaar om te beginnen
func sides_for(fight: Match) -> Array[FightSide]:
	var sides: Array[FightSide] = []
	for i in fight.who:
		sides.append(entrants[i].copy())
	return sides

## Verwerkt een gevecht. sides zijn dezelfde als die van sides_for, in dezelfde volgorde.
func report(fight: Match, sides: Array[FightSide], winner: FightSide) -> void:
	var won := fight.who[sides.find(winner)]
	fight.wins[won] += 1
	fight.note = "%s won with %d of %d still standing" % [winner.gang.gang_name, winner.standing.size(), winner.members.size()]
	for i in range(sides.size()):
		table[fight.who[i]].kills += sides[i].total_kills()
		table[fight.who[i]].standing += sides[i].standing.size()
		_count_kills(fight.who[i], sides[i])
	if fight.wins[won] < wins_needed():
		return
	fight.winner = won
	for i in fight.who:
		table[i]["won" if i == won else "lost"] += 1
	if not setup.league:
		_carry_over(entrants[won], winner)
		if next_match() == null and fight.who.size() > 0 and matches_in(rounds).size() > 1:
			_plan_next()

## In een afvaltoernooi waar niemand terugkomt, is er na één gevecht niemand over voor een tweede
func wins_needed() -> int:
	return 1 if setup.between != FightSetup.Between.FRESH and not setup.league else setup.wins_needed

func _plan_next() -> void:
	var last := matches_in(rounds)
	var order: Array[int] = []
	order.assign(_next_order(last.map(func(m): return m.who.size())).map(func(i): return last[i].winner))
	_plan_round(order)

## Met wie een winnaar verdergaat
func _carry_over(entrant: FightSide, after: FightSide) -> void:
	if setup.between == FightSetup.Between.FRESH:
		return
	var healed := setup.between == FightSetup.Between.HEALED
	entrant.members = after.members.filter(func(m): return m in after.standing or (healed and m.health > 0))
	if healed:
		for m in entrant.members:
			m.health = m.max_health

func _count_kills(entrant: int, side: FightSide) -> void:
	for m: GangMember in side.kills:
		var key := "%d/%s" % [entrant, m.name]
		var before: int = _kills[key][2] if _kills.has(key) else 0
		_kills[key] = [m, side.gang, before + side.kills[m]]

## [personage, bende, aantal], of leeg als er nog niet gevochten is
func top_fighter() -> Array:
	return [] if _kills.is_empty() else _kills.values().reduce(func(a, b): return b if b[2] > a[2] else a)

## Alle bendes, de beste bovenaan
func ranking() -> Array:
	var order := range(entrants.size())
	order.sort_custom(func(a, b):
		for key in ["won", "standing", "kills"]:
			if table[a][key] != table[b][key]:
				return table[a][key] > table[b][key]
		return a < b)
	return order

## De winnaar van het toernooi, of null als het nog bezig is
func champion() -> FightSide:
	if next_match() != null:
		return null
	return entrants[ranking()[0] if setup.league else matches[-1].winner]
