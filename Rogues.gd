class_name Rogues
extends RefCounted

## Wat er met een bende gebeurt als haar Don valt en niemand hem kan opvolgen. De bende bestaat dan
## niet meer, maar haar leden staan nog op straat. Ieder kiest voor zichzelf: overlopen naar de
## dichtstbijzijnde bende, vluchten, of rogue gaan en wraak nemen op de bende die de Don doodde.
##
## Wie rogue is, houdt het vakje vast waar hij staat, maar verdient niets en krijgt er niemand bij. Rogues
## tellen niet meer mee voor wie het spel wint. Ze gaan door tot ze gevallen zijn of tot de Don van hun
## vijand valt.

const ROGUE_CHANCE := 0.4        # kans dat iemand met gewone trouw wraak zweert...
const PER_LOYALTY := 0.04        # ...plus dit voor elk punt trouw boven de 10
const MIN_CHANCE := 0.1
const MAX_CHANCE := 0.8
const JOIN_CHANCE := 0.5         # van de rest loopt dit deel over, de anderen vluchten
const ATTACK_RATIO := 0.7        # zoveel van de kracht van hun vijand vinden ze al genoeg om aan te vallen
const DETOUR := 2                # zoveel stappen lopen ze liever om dan door het gebied van een ander

var map: MapController

func _init(controller: MapController) -> void:
	map = controller

# ---------- De bende valt uiteen ----------

func rogue_chance(member: GangMember) -> float:
	return clampf(ROGUE_CHANCE + (member.loyalty - 10) * PER_LOYALTY, MIN_CHANCE, MAX_CHANCE)

## Laat een bende zonder leider uiteenvallen. killer is de bende die de Don doodde. Geeft een zin terug
## over wie waarheen ging.
func break_up(gang: Gang, killer: Gang) -> String:
	gang.is_defeated = true
	gang.money = 0
	gang.truces.clear()
	for other in map.gangs:
		other.truces.erase(gang)

	# Eerst voor elk vakje kijken welke bende het dichtst bij is, want zo meteen veranderen de vakjes
	var places := map.nodes.values().filter(func(n): return n.owner == gang)
	var havens := {}
	for node: MapNode in places:
		if not node.defenders().is_empty():
			havens[node] = _haven_near(node)

	var can_avenge := killer != null and _has_leader(killer)
	var joined := {}   # bende -> hoeveel er naar haar overlopen
	var rogue_count := 0
	var fled := 0
	for node: MapNode in places:
		var staying: Array[GangMember] = []
		var leaving: Array[GangMember] = []
		var haven: MapNode = havens.get(node)
		for m in node.defenders():
			m.has_moved = true
			if can_avenge and randf() < rogue_chance(m):
				staying.append(m)
			elif haven and randf() < JOIN_CHANCE:
				m.turned_from = gang.type
				leaving.append(m)
			else:
				fled += 1
		node.patients = []
		node.troops = staying
		rogue_count += staying.size()
		if not leaving.is_empty():
			joined[haven.owner] = joined.get(haven.owner, 0) + leaving.size()
			map.game_stats.switched_sides(gang, haven.owner, leaving.size())
		if staying.is_empty():
			# Zonder rogues nemen de overlopers hun vakje mee, anders gaan ze naar hun nieuwe bende toe
			map._change_owner(node, null if leaving.is_empty() else haven.owner)
			node.add_troops(leaving)
		elif not leaving.is_empty():
			haven.add_troops(leaving)
	var summary := _summary(joined, rogue_count, fled, killer)
	map.event_log.gang_defeated(gang, "The Don has fallen and there was no Capo to take over. " + summary)
	if rogue_count > 0:
		gang.go_rogue(killer)
	return summary

## Of deze bende blijft bestaan. Vielen in één gevecht beide Dons, dan kan ook de andere bende zo uiteenvallen.
func _has_leader(gang: Gang) -> bool:
	return map._gang_is_alive(gang) and map._members_of(gang).any(func(m): return m.is_don or m.is_heir)

## Het dichtstbijzijnde vakje van een bende die blijft bestaan, of null
func _haven_near(from: MapNode) -> MapNode:
	var steps := map._steps_from([from.position])
	var best: MapNode = null
	for pos in steps:
		var node: MapNode = map.nodes[pos]
		if node.owner != null and _has_leader(node.owner) and (best == null or steps[pos] < steps[best.position]):
			best = node
	return best

func _summary(joined: Dictionary, rogue_count: int, fled: int, killer: Gang) -> String:
	var parts: Array[String] = []
	for gang: Gang in joined:
		parts.append("%d joined %s" % [joined[gang], map.event_log.who(gang)])
	if rogue_count > 0:
		parts.append("%d went rogue and swore revenge on %s" % [rogue_count, map.event_log.who(killer)])
	if fled > 0:
		parts.append("%d fled the city" % fled)
	if parts.is_empty():
		return "Nobody was left."
	var last: String = parts.pop_back()
	return (last if parts.is_empty() else ", ".join(parts) + " and " + last) + "."

# ---------- Het einde van de wraak ----------

## De Don van deze bende is gevallen. Wie daarop uit was, heeft zijn wraak en verlaat de stad.
func don_fell(target: Gang) -> void:
	for gang in map.gangs:
		if gang.revenge_on != target:
			continue
		var who := map.event_log.who(gang)
		for node: MapNode in map.nodes.values():
			if node.owner == gang:
				node.troops = []
				map._change_owner(node, null)
		gang.end_revenge()
		var whose := "Your Don" if target.is_player else "The Don of %s" % target.name_with_the
		map.event_log.rogues_gone(gang, "%s had their revenge" % who, "%s has fallen. They left the city." % whose)
		map._notify("%s had their revenge and left the city." % map.event_log.capital(who))

## Kijkt na een gevecht of er nog rogues van deze bende over zijn
func check_left(gang: Gang) -> void:
	if gang.is_rogue and map._members_of(gang).is_empty():
		map.event_log.rogues_gone(gang, "%s are gone" % map.event_log.who(gang), "The last of them has fallen.")
		gang.end_revenge()

## Rogues hebben geen gebied: een vakje waar ze niet meer staan, is van niemand
func drop_empty() -> void:
	for node: MapNode in map.nodes.values():
		if node.owner != null and node.owner.is_rogue and node.troops.is_empty():
			map._change_owner(node, null)

# ---------- Hun beurt ----------

## Elke groep doet één zet
func take_turn(gang: Gang) -> void:
	for from in map.nodes.keys():
		if map.game_over or not gang.is_rogue:
			return
		var node: MapNode = map.nodes[from]
		if node.owner != gang:
			continue
		var group := node.movable_troops()
		if group.size() < node.troop_count:
			continue   # hier kwam net een andere groep bij, dan gaan ze volgende beurt samen verder
		var to := _next_step(gang, node, group)
		if to == from:
			continue
		await map._move_troops(from, to, group.slice(0, map._seats(gang, from, to)))
		if map._check_game_over():
			return
		await map.get_tree().create_timer(0.4).timeout

## Waar deze groep nu naartoe gaat. Het liefst valt ze de Don aan, en anders een andere groep van hun
## vijand die ze aankan. Lukt dat niet, dan zoekt ze eerst andere rogues op. Is ze alleen over, dan gaat
## ze op het dichtstbijzijnde gebied van hun vijand af, hoe slecht de kansen ook zijn.
func _next_step(gang: Gang, node: MapNode, group: Array[GangMember]) -> Vector2i:
	var power := map._fighting_power(group)
	var dons: Array[Vector2i] = []
	var beatable: Array[Vector2i] = []
	var friends: Array[Vector2i] = []
	var all: Array[Vector2i] = []
	for pos in map.nodes:
		var other: MapNode = map.nodes[pos]
		if other.owner == gang and other != node:
			friends.append(pos)
		elif other.owner == gang.revenge_on:
			all.append(pos)
			if map._is_defended(other) and power >= map._defense_at(other) * ATTACK_RATIO:
				beatable.append(pos)
				if other.defenders().any(func(m): return m.is_don):
					dons.append(pos)

	var land := {}
	var detours := {}
	for pos in map.nodes:
		var owner: Gang = map.nodes[pos].owner
		var is_other := owner != null and owner != gang and owner != gang.revenge_on
		# Met anderen hebben ze geen ruzie, dus om bewaakte vakjes van hen lopen ze heen
		if map._can_enter(pos) and not (is_other and map._is_defended(map.nodes[pos])):
			land[pos] = true
			if is_other:
				detours[pos] = DETOUR
	for goals in [dons, beatable, friends, all]:
		if goals.is_empty():
			continue
		# Onderweg naar een ander doel gaan ze niet door een groep die ze niet aankunnen
		var open := land.duplicate()
		for pos in all:
			if pos not in goals and pos not in beatable and map._is_defended(map.nodes[pos]):
				open.erase(pos)
		open[node.position] = true
		var steps := CityPlan.distances(open, goals, detours, map._links)
		if not steps.has(node.position):
			continue
		var best := node.position
		var best_steps: int = steps[best]
		for pos in map._reachable(gang, node.position):
			if open.has(pos) and steps.has(pos) and steps[pos] < best_steps:
				best = pos
				best_steps = steps[pos]
		if best != node.position:
			return best
	return node.position
