class_name HomeRules
extends RefCounted

## Wat de onderdelen van een thuisbasis tijdens het spel doen: bouwen, geld, leden en gevechten.
## Welke onderdelen er zijn, staat per gang in GangDesign, en de getallen staan in HomeBase.
## MapController en Battle vragen hier wat er geldt.

const REVIVED_HEALTH := 10       # wie de dood ontloopt, heeft nog zoveel levenspunten
const ESCAPED_HEALTH := 0.2      # wie door de tunnel ontsnapt, heeft nog zo'n deel
const POACHED_HEALTH := 0.3      # en wie door een andere bende wordt aangenomen zo'n deel
const RESALE := 0.5              # zoveel van de prijs leveren wapens op die niemand nodig heeft
const AI_EXPECTED := 3            # met zoveel groepen of gebouwen rekent de computer minstens
const NEIGHBOR_PART := 0.5         # zoveel van de troepen op een eigen blok ernaast komt helpen verdedigen...
const MAX_NEIGHBORS := 6          # ...met samen hoogstens zoveel...
const NEIGHBOR_HEALTH := 0.5      # ...en wie zwaarder gewond is, blijft staan
const GUARD_WEAPON := "bat"

var map: MapController

func _init(controller: MapController) -> void:
	map = controller

func homes_of(gang: Gang) -> Array:
	return map.nodes.values().filter(func(n): return n.is_home and n.owner == gang)

## De hoogste waarde van een effect dat voor de hele bende geldt, uit al haar thuisbasissen
func best(gang: Gang, effect: String) -> float:
	var highest := 0.0
	for node in homes_of(gang):
		highest = maxf(highest, HomeBase.total(node, effect))
	return highest

# ---------- Bouwen ----------

## Waarom dit onderdeel nu niet gebouwd kan worden, ook met genoeg geld, of "" als het wel kan
func why_not(node: MapNode, part: Dictionary, gang: Gang) -> String:
	match node.design().growth():
		HomeBase.PATHS:
			return _why_not_yet(node, part)
		HomeBase.CREW:
			var members := map._members_of(gang).size()
			if members < part.get("needs", 0):
				return "You need %d members. You have %d." % [part.needs, members]
		HomeBase.LAND:
			var blocks := _blocks_of(gang)
			if blocks < part.get("needs", 0):
				return "You need %d blocks. You have %d." % [part.needs, blocks]
		HomeBase.SPOTS:
			if node.parts.size() >= HomeBase.MAX_PARTS:
				return "There is no room left. Tear something down first."
	return ""

func _why_not_yet(node: MapNode, part: Dictionary) -> String:
	var options: Array = part.get("after", [])
	if options.is_empty() or options.any(func(ids): return ids.all(func(id): return id in node.parts)):
		return ""
	if options.size() > 1:
		return "Finish one of the two paths first."
	var first: Array = options[0].filter(func(id): return id not in node.parts)
	return "Build this first: %s." % node.design().part(first[0]).name

## Wat de bende nu betaalt om dit te bouwen
func price(node: MapNode, part: Dictionary, gang: Gang) -> int:
	var cost := HomeBase.cost(part, gang)
	match node.design().growth():
		HomeBase.WINS:
			return maxi(roundi(cost * HomeBase.MAX_WIN_DISCOUNT), cost - HomeBase.WIN_DISCOUNT * node.tallies.get(HomeBase.WON, 0))
		HomeBase.LABOR:
			return roundi(cost * HomeBase.LABOR_PRICE)
		HomeBase.CREDIT:
			return ceili(cost / 2.0)
	return cost

## Wat een termijn kost van een onderdeel dat nog niet is afbetaald
func term(part: Dictionary, gang: Gang) -> int:
	return ceili(HomeBase.cost(part, gang) / 2.0 * (1.0 + HomeBase.CREDIT_INTEREST) / HomeBase.CREDIT_TURNS)

## Wat deze basis deze beurt nog aan termijnen kost
func debts_of(node: MapNode, gang: Gang) -> int:
	return HomeBase.built(node).reduce(func(total, part): return total + (term(part, gang) if node.tallies.has(HomeBase.DEBT + part.id) else 0), 0) if node.is_home else 0

## Zet het onderdeel neer. Er is al betaald.
func build(node: MapNode, part: Dictionary) -> void:
	match node.design().growth():
		HomeBase.LABOR:
			node.tallies[HomeBase.WORK + part.id] = HomeBase.LABOR_TURNS
			return
		HomeBase.CREDIT:
			node.tallies[HomeBase.DEBT + part.id] = HomeBase.CREDIT_TURNS
		HomeBase.WINS:
			node.tallies.erase(HomeBase.WON)
	node.parts.append(part.id)

func can_tear_down(node: MapNode) -> bool:
	return node.design().growth() == HomeBase.SPOTS

func scrap_value(part: Dictionary, gang: Gang) -> int:
	return roundi(HomeBase.cost(part, gang) * HomeBase.SCRAP_VALUE)

func tear_down(node: MapNode, part: Dictionary, gang: Gang) -> void:
	if can_tear_down(node) and part.id in node.parts:
		node.parts.erase(part.id)
		gang.money += scrap_value(part, gang)
		map.game_stats.earned(gang, scrap_value(part, gang))

## Hoe het met de basis gaat, als korte zinnen: wat er in aanbouw is en wat er nog betaald moet worden
func progress_of(node: MapNode, gang: Gang) -> Array[String]:
	var lines: Array[String] = []
	for part in node.design().parts():
		if node.tallies.has(HomeBase.WORK + part.id):
			var turns: int = node.tallies[HomeBase.WORK + part.id]
			lines.append("%s: %s to go%s." % [part.name, _turns(turns),
				"" if node.troop_count >= HomeBase.LABOR_CREW else ", but you need %d people here" % HomeBase.LABOR_CREW])
		if node.tallies.has(HomeBase.DEBT + part.id):
			lines.append("%s: $%d per turn, %s to go%s." % [part.name, term(part, gang), _turns(node.tallies[HomeBase.DEBT + part.id]),
				". Closed until you pay" if node.tallies.has(HomeBase.SHUT + part.id) else ""])
	if HomeBase.total(node, "flight_turns") > 0:
		var wait: int = node.tallies.get(HomeBase.FLIGHT, 0)
		lines.append("The plane is ready." if wait == 0 else "The plane is back in %s." % _turns(wait))
	return lines

func _turns(count: int) -> String:
	return "1 turn" if count == 1 else "%d turns" % count

# ---------- Geld ----------

## Wat een effect deze bende gemiddeld per beurt oplevert, voor de sterke en zwakke punten van de bende
func money_of(node: MapNode, gang: Gang, effect: String, value: float) -> float:
	match effect:
		"income", "gamble":
			return value
		"interest":
			var others: int = node.parts.size() - 1
			return clampf(gang.money * value, 0, HomeBase.INTEREST_MAX + HomeBase.INTEREST_STEP * maxi(0, others))
		"per_building":
			return value * map.nodes.values().filter(func(n): return n.owner == gang and n.building != "" and not n.is_plot and not n.is_home).size()
		"smuggling":
			return value * (2 if map._owns_building(gang, Building.HARBOR) else 1)
		"patience":
			return minf(HomeBase.PATIENCE_MAX, value * node.tallies.get(HomeBase.PATIENCE, 0))
		"per_member":
			return minf(HomeBase.PER_MEMBER_MAX, value * map._members_of(gang).size())
		"workers":
			return minf(HomeBase.WORKERS_MAX, value * node.troop_count)
		"per_group":
			return minf(HomeBase.GROUPS_MAX, value * map.nodes.values().filter(func(n): return n.owner == gang and not n.is_home and n.troop_count > 0).size())
		"per_star":
			return value * map._members_of(gang).filter(func(m): return m.reputation > 0).size()
		"per_block":
			return minf(HomeBase.LAND_MAX, value * _blocks_of(gang))
		"shipment":
			return value / HomeBase.SHIPMENT_TURNS
	return 0.0

func _blocks_of(gang: Gang) -> int:
	return map._count_blocks(map.nodes.values().filter(func(n): return n.owner == gang))

## Wat deze basis haar eigenaar gemiddeld per beurt oplevert
func income(node: MapNode, gang: Gang) -> int:
	var amount := float(HomeBase.START_INCOME)
	for part in HomeBase.working(node):
		for effect in part:
			if HomeBase.EFFECTS.has(effect):
				amount += money_of(node, gang, effect, part[effect])
	return roundi(amount * gang.factor("income"))

## Wat ze deze beurt echt oplevert, met geluk, een lading of een wedstrijd
func _earnings(node: MapNode, gang: Gang) -> int:
	var extra := 0.0
	if HomeBase.total(node, "gamble") > 0:
		extra += randi_range(-HomeBase.GAMBLE_SPREAD, HomeBase.GAMBLE_SPREAD)
	var shipment := HomeBase.total(node, "shipment")
	if shipment > 0:
		extra += (shipment if node.progress % HomeBase.SHIPMENT_TURNS == 0 else 0.0) - shipment / HomeBase.SHIPMENT_TURNS
	if is_match_day(node):
		extra += money_of(node, gang, "per_member", HomeBase.total(node, "per_member"))
	return income(node, gang) + roundi(extra * gang.factor("income"))

func is_match_day(node: MapNode) -> bool:
	return HomeBase.total(node, "match") > 0 and node.progress > 0 and node.progress % HomeBase.MATCH_TURNS == 0

func description(node: MapNode, gang: Gang) -> String:
	var text := "Earns its owner about $%d per turn. Defenders take %d%% less damage." % [income(node, gang), roundi(map._cover_at(node) * 100)]
	var names := HomeBase.built(node).map(func(p): return p.name)
	return text + (" Built: %s." % ", ".join(names) if not names.is_empty() else "")

# ---------- Een nieuwe beurt ----------

## Alles wat een thuisbasis aan het begin van de beurt van haar eigenaar doet. Geeft een tekst terug om te laten zien.
func new_turn(node: MapNode, gang: Gang) -> String:
	node.progress += 1
	if node.tallies.get(HomeBase.FLIGHT, 0) > 0:
		node.tallies[HomeBase.FLIGHT] -= 1
	if HomeBase.total(node, "patience") > 0:
		node.tallies[HomeBase.PATIENCE] = node.tallies.get(HomeBase.PATIENCE, 0) + 1
	var earned := _earnings(node, gang)
	gang.money += earned
	map.game_stats.earned(gang, earned)
	var lines: Array[String] = ["+$%d" % earned]
	if is_match_day(node):
		lines.append("Match day!")
	lines.append_array(_pay_debts(node, gang))
	lines.append_array(_work(node))
	lines.append_array(_improve_people(node, gang))

	var amount := map.villa_troops
	for part in HomeBase.working(node):
		if part.has("recruit_turns") and node.progress % int(part.recruit_turns) == 0:
			amount += 1
		if part.has("cousin_turns") and node.progress % int(part.cousin_turns) == 0 and map._is_outnumbered(gang):
			amount += 1
	if amount > 0:
		node.add_troops(map._recruit(gang, amount))
		lines.append("+%s" % map._new_troops_text(amount))
	if _is_time(node, "veteran_turns"):
		var veteran := map._recruit(gang, 1)
		veteran[0].start_as(GangMember.Rank.SOLDIER)
		node.add_troops(veteran)
		lines.append("+1 Soldier")

	for effect in ["courage", "bull"]:
		var value := HomeBase.total(node, effect)
		if value > 0:
			for m in node.troops:
				m.boost[effect] = value
	return "\n".join(lines)

## Of iets dat om de zoveel beurten gebeurt, nu aan de beurt is
func _is_time(node: MapNode, effect: String) -> bool:
	var turns := int(HomeBase.total(node, effect))
	return turns > 0 and node.progress % turns == 0

func _pay_debts(node: MapNode, gang: Gang) -> Array[String]:
	var lines: Array[String] = []
	var paid := 0
	for part in HomeBase.built(node):
		var debt: String = HomeBase.DEBT + part.id
		if not node.tallies.has(debt):
			continue
		var amount := term(part, gang)
		if gang.money < amount:
			if not node.tallies.has(HomeBase.SHUT + part.id):
				lines.append("%s is closed!" % part.name)
			node.tallies[HomeBase.SHUT + part.id] = 1
			continue
		gang.money -= amount
		map.game_stats.spent(gang, amount, GameStats.HOME)
		paid += amount
		node.tallies.erase(HomeBase.SHUT + part.id)
		node.tallies[debt] -= 1
		if node.tallies[debt] <= 0:
			node.tallies.erase(debt)
	if paid > 0:
		lines.append("-$%d for loans" % paid)
	return lines

func _work(node: MapNode) -> Array[String]:
	var lines: Array[String] = []
	if node.troop_count < HomeBase.LABOR_CREW:
		return lines
	for part in node.design().parts():
		var work: String = HomeBase.WORK + part.id
		if not node.tallies.has(work):
			continue
		node.tallies[work] -= 1
		if node.tallies[work] <= 0:
			node.tallies.erase(work)
			node.parts.append(part.id)
			lines.append("%s is ready!" % part.name)
	return lines

## Trainen, sparren, opvallen, verzorgen en wat er verder met de leden op de basis gebeurt
func _improve_people(node: MapNode, gang: Gang) -> Array[String]:
	var lines: Array[String] = []
	for member in node.trainees():
		var gain: String = member.train(HomeBase.TRAINING_TURNS)
		if gain != "":
			lines.append("%s %s" % [member.first_name, gain])
	var sparring := int(HomeBase.total(node, "sparring"))
	if sparring > 0:
		for member in node.troops.filter(func(m): return m.level < HomeBase.SPAR_LEVEL).slice(0, HomeBase.SPAR_SPOTS):
			member.gain_xp(sparring)
	var pool := int(HomeBase.total(node, "pool"))
	for member in node.troops.filter(func(m): return m.aura < HomeBase.POOL_AURA).slice(0, pool):
		member.gain_aura(1)
		lines.append("%s +1 aura" % member.first_name)
	var nurse := int(HomeBase.total(node, "nurse"))
	if nurse > 0:
		var wounded := node.troops.filter(func(m): return m.is_wounded)
		wounded.sort_custom(func(a, b): return a.health_ratio() < b.health_ratio())
		for member in wounded.slice(0, HomeBase.NURSE_BEDS):
			member.heal(nurse)
	if _is_time(node, "perk_turns"):
		var pupil := _first(node.troops.filter(func(m): return m.perks.size() < HomeBase.MAX_PERKS and not Perk.available(m.perks).is_empty()))
		if pupil:
			pupil._gain_perk()
			lines.append("%s: %s" % [pupil.first_name, Perk.title(pupil.perks[-1])])
	if _is_time(node, "katana_turns") and gang.is_player:
		gang.store(Weapon.KATANA, 1)
		lines.append("+1 katana in your inventory")
	elif _is_time(node, "katana_turns"):
		var fighter := _first(node.troops.filter(func(m): return m.weapon != Weapon.KATANA))
		if fighter == null:
			fighter = _first(map._members_of(gang).filter(func(m): return m.weapon != Weapon.KATANA))
		if fighter:
			fighter.weapon = Weapon.KATANA
			lines.append("%s gets a katana" % fighter.first_name)
	return lines

## Wie als eerste iets krijgt: de hoogste in rang en dan in level, of null
func _first(members: Array) -> GangMember:
	return members.reduce(func(a, b): return b if a == null or b.rank * 100 + b.level > a.rank * 100 + a.level else a, null)

## Hoeveel iemand op deze plek per beurt extra herstelt
func extra_healing(node: MapNode, gang: Gang) -> int:
	return int(HomeBase.total(node, "heal") if node.is_home else best(gang, "road_heal"))

# ---------- Nieuwe leden en verplaatsen ----------

## Waarmee de prijs van een nieuw lid wordt vermenigvuldigd, naast de vaste korting
func recruit_factor(gang: Gang, amount: int) -> float:
	var factor := 1.0
	if amount >= HomeBase.GROUP_SIZE:
		factor -= best(gang, "group_discount")
	for node in homes_of(gang):
		if is_match_day(node):
			return factor * (1.0 - HomeBase.total(node, "match"))
	return factor

func shape_recruit(gang: Gang, member: GangMember) -> void:
	var tough := int(best(gang, "tough"))
	if tough > 0:
		member.max_health += tough
		member.health += tough
		member.strength += 1

## Of nieuwe leden op deze plek kunnen aankomen, ook al is het geen thuisbasis
func can_arrive_at(gang: Gang, node: MapNode) -> bool:
	return node.owner == gang and best(gang, "nomads") > 0

## Waar de computer nieuwe leden het liefst laat aankomen: bij haar grootste groep aan de rand van haar gebied
func front_of(gang: Gang) -> Vector2i:
	var front := Vector2i(-1, -1)
	if best(gang, "nomads") <= 0:
		return front
	for pos in map.nodes:
		var node: MapNode = map.nodes[pos]
		if node.owner == gang and node.troop_count > (0 if front.x < 0 else map.nodes[front].troop_count) \
				and map._links[pos].any(func(side): return map._can_enter(side) and map.nodes[side].owner != gang):
			front = pos
	return front

## Hoeveel blokken ver een groep van hier komt door eigen gebied
func ride_of(node: MapNode) -> int:
	return maxi(2, int(HomeBase.total(node, "ride")) if node.is_home else 0)

func has_plane(node: MapNode) -> bool:
	return node.is_home and HomeBase.total(node, "flight_turns") > 0 and node.tallies.get(HomeBase.FLIGHT, 0) == 0

func use_plane(node: MapNode) -> void:
	node.tallies[HomeBase.FLIGHT] = int(HomeBase.total(node, "flight_turns"))

# ---------- Gevechten ----------

## Hoeveel minder schade verdedigers op deze plek krijgen
func cover_at(node: MapNode) -> float:
	if not node.is_home:
		if node.owner == null:
			return 0.0
		var turf := 0.0
		for side in map._links[node.position]:
			if map.nodes[side].is_home and map.nodes[side].owner == node.owner:
				turf = maxf(turf, HomeBase.total(map.nodes[side], "turf_cover"))
		return turf
	var cover := HomeBase.START_COVER + HomeBase.total(node, "cover")
	if node.troop_count < HomeBase.FEW_DEFENDERS:
		cover += HomeBase.total(node, "few_cover")
	cover += minf(HomeBase.CROWD_COVER_MAX, HomeBase.total(node, "crowd_cover") * (node.troop_count / HomeBase.CROWD_STEP))
	return minf(HomeBase.MAX_COVER, cover)

## Leden op de eigen blokken ernaast die komen helpen als deze plek wordt aangevallen. Een thuisbasis met
## een alarm krijgt ze allemaal, elke andere plek de helft. De Don blijft waar hij is.
func helpers_of(node: MapNode) -> Array[GangMember]:
	var helpers: Array[GangMember] = []
	if node.owner == null or node.owner.is_rogue:
		return helpers
	var has_alarm := node.is_home and HomeBase.total(node, "alarm") > 0
	for side in map._links[node.position]:
		var other: MapNode = map.nodes[side]
		if other.owner != node.owner:
			continue
		var able := other.troops.filter(func(m): return not m.is_don and (has_alarm or m.health_ratio() >= NEIGHBOR_HEALTH))
		if not has_alarm:
			able.sort_custom(_is_healthier)
			able = able.slice(0, floori(other.troop_count * NEIGHBOR_PART))
		helpers.append_array(able)
	if not has_alarm:
		helpers.sort_custom(_is_healthier)
		helpers = helpers.slice(0, MAX_NEIGHBORS)
	return helpers

func _is_healthier(a: GangMember, b: GangMember) -> bool:
	return a.health > b.health

## Iedereen die deze plek verdedigt, zonder de ingehuurde bewakers
func defenders_of(node: MapNode) -> Array[GangMember]:
	return node.defenders() + helpers_of(node)

## Ingehuurde bewakers. Ze zijn er alleen voor dit gevecht en horen niet bij de bende.
func hire_guards(node: MapNode) -> Array[GangMember]:
	var guards: Array[GangMember] = []
	for i in range(int(HomeBase.total(node, "guards")) if node.is_home else 0):
		var guard := GangMember.recruit([] as Array[String], false, node.owner.type)
		guard.weapon = GUARD_WEAPON
		guards.append(guard)
	return guards

## Hoeveel sterker de verdediging is door de ingehuurde bewakers: ze houden het langer vol en slaan vaker
func guard_factor(node: MapNode) -> float:
	var guards := HomeBase.total(node, "guards") if node.is_home else 0.0
	return pow(1.0 + guards / maxi(1, node.troop_count), 2) if guards > 0 else 1.0

## Wat er voor deze bende in dit gevecht geldt, voor Battle.perks
func battle_perks(gang: Gang, target: MapNode, attacks: bool, own: int, enemies: int) -> Dictionary:
	var perks := {}
	for effect in ["steel_toes", "luck", "vendetta", "tattoo", "underdog_xp", "loyalty_gifts"]:
		perks[effect] = best(gang, effect)
	var harder := 0.0
	for node in homes_of(gang):
		if node.troops.any(func(m): return m.is_don):
			harder = maxf(harder, HomeBase.total(node, "oyabun"))
	if attacks:
		perks.dazzled = HomeBase.total(target, "dazzle") if target.is_home else 0.0
	elif target.is_home:
		perks.don_cover = HomeBase.total(target, "don_cover")
		if own < enemies:
			harder += HomeBase.total(target, "underdog_hit")
	perks.harder = harder
	return perks

## Scherpschutters raken de aanvallers voor ze binnen zijn
func shoot_at(attackers: Array[GangMember], target: MapNode) -> void:
	var part := HomeBase.total(target, "snipers") if target.is_home else 0.0
	if part > 0:
		for m in attackers:
			m.health = maxi(1, m.health - roundi(m.max_health * part))

## Een bende heeft dit blok ingenomen
func block_taken(gang: Gang, previous: Gang) -> void:
	if previous != null:
		_earn(gang, "scrap")

func _earn(gang: Gang, effect: String, times := 1) -> int:
	var amount := gang.adjusted(int(best(gang, effect)) * times, "income")
	gang.money += amount
	map.game_stats.earned(gang, amount)
	return amount

## Wat er na een gevecht nog gebeurt, terwijl de plek nog van de verdediger is. att_left en def_left zijn wie
## er nog staan, en daar kan iemand bij komen. guards zijn de ingehuurde bewakers en killers komt uit
## Battle, in de volgorde waarin ze vielen. Geeft teksten terug om te laten zien.
func after_battle(attacker: Gang, target: MapNode, attackers: Array[GangMember], defenders: Array[GangMember], attacker_won: bool,
		att_left: Array[GangMember], def_left: Array[GangMember], guards: Array[GangMember], killers: Dictionary) -> Array[String]:
	var defender := target.owner
	var lines: Array[String] = []
	var own_defenders := defenders.filter(func(m): return m not in guards)
	for m in attackers + defenders:
		m.boost.clear()

	# Wie de dood ontloopt
	for side in [[attacker, attackers, att_left, attacker_won], [defender, own_defenders, def_left, not attacker_won]]:
		var fallen: Array = killers.keys().filter(func(m): return m in side[1] and m.health <= 0)
		if fallen.is_empty() or randf() >= best(side[0], "second_life"):
			continue
		var lucky: GangMember = fallen[0]
		var refuge: MapNode = null if side[3] else _refuge(side[0], target)
		if side[3] or refuge:
			_save(lucky, REVIVED_HEALTH)
			if side[3]:
				side[2].append(lucky)
			else:
				refuge.add_troops([lucky] as Array[GangMember])
			lines.append("%s survived!" % lucky.short_name)
	if attacker_won and target.is_home and HomeBase.total(target, "tunnel") > 0:
		var escaped := _escape(target, own_defenders, int(HomeBase.total(target, "tunnel")))
		if escaped > 0:
			lines.append("%d escaped!" % escaped)

	var winner := attacker if attacker_won else defender
	var loser := defender if attacker_won else attacker
	var winners := att_left if attacker_won else def_left
	var losers := own_defenders if attacker_won else attackers
	if not winner.is_rogue and randf() < best(winner, "poach"):
		var willing: Array = losers.filter(func(m): return m.health <= 0 and m.rank < GangMember.Rank.CAPO)
		if not willing.is_empty():
			var recruit: GangMember = willing.pick_random()
			_save(recruit, roundi(recruit.max_health * POACHED_HEALTH))
			recruit.turned_from = loser.type
			winners.append(recruit)
			lines.append("%s joins %s!" % [recruit.short_name, winner.name_with_the])

	for m in winners:
		m.heal(int(best(winner, "party")))
	for side in [[attacker, attackers, att_left], [defender, own_defenders, def_left]]:
		var lost: int = side[1].filter(func(m): return m.health <= 0).size()
		if lost > 0:
			for m in side[2]:
				m.heal(int(best(side[0], "wake")) * lost)
			_earn(side[0], "collection", lost)
	if best(winner, "salvage") > 0:
		_share_weapons(winner, winners.filter(func(m): return m not in guards), losers.filter(func(m): return m.health <= 0))
	_earn(winner, "win_money")
	if attacker_won:
		block_taken(attacker, defender)
	elif target.is_home:
		var fine := mini(attacker.money, defender.adjusted(int(HomeBase.total(target, "blood_money")), "income"))
		attacker.money -= fine
		defender.money += fine
		map.game_stats.earned(defender, fine)
		if fine > 0:
			lines.append("Blood money: $%d" % fine)
	for node in homes_of(winner):
		if node.design().growth() == HomeBase.WINS:
			node.tallies[HomeBase.WON] = node.tallies.get(HomeBase.WON, 0) + 1
	return lines

func _save(member: GangMember, health: int) -> void:
	member.health = clampi(health, 1, member.max_health)
	member.has_moved = true

## Waar iemand heen kan die een verloren gevecht overleeft: het dichtstbijzijnde blok van zijn bende, of null
func _refuge(gang: Gang, lost: MapNode) -> MapNode:
	var steps := map._steps_from([lost.position])
	var nearest: MapNode = null
	for node: MapNode in map.nodes.values():
		if node.owner == gang and node != lost and (nearest == null or steps.get(node.position, INF) < steps.get(nearest.position, INF)):
			nearest = node
	return nearest

## De Don en de hoogsten in rang vluchten door de tunnel. Geeft terug hoeveel het er zijn.
func _escape(home: MapNode, defenders: Array, seats: int) -> int:
	var refuge := _refuge(home.owner, home)
	if refuge == null:
		return 0
	var fallen := defenders.filter(func(m): return m.health <= 0)
	fallen.sort_custom(func(a, b): return a.rank * 100 + a.level > b.rank * 100 + b.level)
	var lucky: Array[GangMember] = []
	lucky.assign(fallen.slice(0, seats + int(fallen.any(func(m): return m.is_don))))
	for m in lucky:
		_save(m, roundi(m.max_health * ESCAPED_HEALTH))
	refuge.add_troops(lucky)
	return lucky.size()

## De wapens van gevallen vijanden gaan naar wie er het meest aan heeft. Wat niemand nodig heeft,
## legt de speler in zijn voorraad en verkoopt de computer.
func _share_weapons(gang: Gang, winners: Array, fallen: Array) -> void:
	var found: Array = fallen.map(func(m): return m.weapon).filter(func(type): return type != "")
	found.sort_custom(func(a, b): return Weapon.price(a) > Weapon.price(b))
	for type in found:
		var worst: GangMember = winners.reduce(func(a, b): return b if a == null or Weapon.price(b.weapon) < Weapon.price(a.weapon) else a, null)
		var left: String = type
		if worst and Weapon.price(worst.weapon) < Weapon.price(type):
			left = worst.weapon
			worst.weapon = type
		if gang.is_player:
			gang.store(left, 1)
		else:
			gang.money += roundi(Weapon.price(left) * RESALE)

# ---------- De computer ----------

## Hoeveel dit onderdeel de computer per beurt ongeveer waard is
func worth(node: MapNode, part: Dictionary, gang: Gang) -> float:
	var total := 0.0
	for effect in part:
		if not HomeBase.EFFECTS.has(effect):
			continue
		total += HomeBase.EFFECTS[effect][2]
		match effect:
			"patience":
				total += HomeBase.PATIENCE_MAX * 0.75 * gang.factor("income")   # die begint pas na het bouwen te tellen
			"interest":
				total += HomeBase.INTEREST_MAX * gang.factor("income")   # de computer spaart tot hij iets kan kopen
			"per_group", "per_building":
				total += maxf(part[effect] * AI_EXPECTED, money_of(node, gang, effect, part[effect])) * gang.factor("income")
			_:
				total += money_of(node, gang, effect, part[effect]) * gang.factor("income")
	return total

## In hoeveel beurten dit onderdeel zich terugverdient. Bij een pad telt ook mee wat erna komt.
func payback(node: MapNode, part: Dictionary, gang: Gang) -> float:
	var cost := 0.0
	var gain := 0.0
	var chain := [part]
	if node.design().growth() == HomeBase.PATHS:
		for other in HomeBase.missing(node):
			var after: Array = other.get("after", [])
			if after.size() == 1 and part.id in after[0]:
				chain.append(other)
	for step in chain:
		cost += price(node, step, gang) * (2 if node.design().growth() == HomeBase.CREDIT else 1)
		gain += worth(node, step, gang)
	return cost / maxf(0.1, gain)

## Hoeveel leden de computer minstens thuis houdt
func guards_needed(node: MapNode) -> int:
	for key: String in node.tallies:
		if key.begins_with(HomeBase.WORK):
			return HomeBase.LABOR_CREW
	return 0
