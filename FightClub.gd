class_name FightClub
extends RefCounted

## De fight club: neutraal terrein waar bendes hun ruzie uitvechten. Een bende daagt een andere uit
## met evenveel vechters, blote vuisten en een inzet. Per gevecht kies je of het tot de dood is of
## tot iemand nog maar KNOCKOUT van zijn gezondheid heeft. Tegen de speler kiest de speler dat altijd.
## MapController maakt er één en roept new_turn(), open() en ai_turn() aan.

const SIZES := [1, 3, 5, 9, 20]
const KNOCKOUT := 0.1          # bij dit deel van zijn gezondheid ligt iemand eruit, als het niet tot de dood is
const FIT := 0.5               # wie minder gezond is, mag niet meedoen
const REST := 3                # beurten voor een bende weer mag uitdagen, en weer uitgedaagd mag worden
const TRUCE_TURNS := 5
const WIN_AURA := 2            # voor elke winnaar die nog staat...
const LEADER_AURA := 4         # ...en voor de winnaar van een duel tussen leiders
const LOSE_AURA := 1           # kost verliezen iedereen die meedeed...
const LEADER_LOSE_AURA := 2    # ...en de verliezer van een duel tussen leiders
const REFUSE_AURA := 2         # kost weigeren de Don
const GUARDS := 3              # zoveel winnaars bewaken hoogstens een gewonnen gebouw
const MONEY := [50, 100, 250]
const LEADER_MONEY := [250, 500, 1000]   # leiders vechten om meer, en ook om villa's
const LEADER_RANK := GangMember.Rank.CAPO

const AI_FIRST_TURN := 5       # eerder daagt de computer niemand uit
# Hoeveel van zijn bende de computer hoogstens riskeert, en in de eerste beurten de helft daarvan
const AI_RISK := 0.5
const AI_RISK_DEADLY := 0.33
const AI_CAREFUL_UNTIL := 10
const AI_MONEY_RISK := 0.5     # zoveel van zijn geld zet de computer hoogstens zelf in
const AI_CHANCE := 0.3         # kans per beurt dat de computer iemand uitdaagt als dat mag
const AI_MIN_ODDS := 0.85      # zo sterk moet de computer minstens zijn vergeleken met de ander
const AI_SIZES := [1, 1, 1, 3, 3, 5, 5, 9, 20]   # wat hier vaker staat, kiest de computer vaker
const AI_SURE_ODDS := 1.2      # voor een dodelijk gevecht of een gebouw wil hij sterker zijn
const AI_DEADLY_CHANCE := 0.25 # tussen twee computerbendes

enum Stake { MONEY, BUILDING, TRUCE }

## Een afgesproken gevecht
class Deal:
	var challenger: Gang
	var opponent: Gang
	var size := 1
	var leaders := false          # 1 tegen 1 tussen Capo's of hoger, met hoge inzet
	var deadly := false
	var stake := Stake.MONEY
	var amount := 0
	var buildings := {}           # bende -> het gebouw dat ze inzet
	var teams := {}               # bende -> haar vechters

	func other(gang: Gang) -> Gang:
		return opponent if gang == challenger else challenger

var map: MapController

func _init(controller: MapController) -> void:
	map = controller

# ---------- Beurten ----------

func new_turn(gang: Gang) -> void:
	gang.challenge_wait = maxi(0, gang.challenge_wait - 1)
	gang.challenged_wait = maxi(0, gang.challenged_wait - 1)
	for other in gang.truces.keys():
		gang.truces[other] -= 1
		if gang.truces[other] <= 0:
			gang.truces.erase(other)

## De tegel van de fight club, of null als deze stad er geen heeft
func place() -> MapNode:
	for node in map.nodes.values():
		if node.building == Building.FIGHT_CLUB:
			return node
	return null

## Tegen wie deze bende nu mag vechten
func opponents(gang: Gang) -> Array[Gang]:
	return map.gangs.filter(func(g): return g != gang and map._gang_is_alive(g) and g.challenged_wait == 0)

# ---------- Wie en waarom ----------

## Wie er mee kan doen, de sterkste eerst en de Don als laatste. In je eigen beurt telt vechten als je zet.
func fit_members(gang: Gang, leaders := false) -> Array[GangMember]:
	var fit: Array[GangMember] = []
	for node: MapNode in map.nodes.values():
		if node.owner == gang:
			fit.append_array(node.troops.filter(func(m):
				return m.health_ratio() >= FIT and (not leaders or m.rank >= LEADER_RANK) \
					and not (gang == map.current_gang and m.has_moved)))
	var strengths := {}
	for m in fit:
		strengths[m] = power([m] as Array[GangMember])
	fit.sort_custom(func(a, b): return strengths[a] > strengths[b] if a.is_don == b.is_don else b.is_don)
	return fit

## Hoe sterk een groep met blote vuisten is
func power(members: Array[GangMember]) -> float:
	var weapons := _take_weapons(members)
	var total := map._fighting_power(members)
	_give_weapons(weapons)
	return total

func _take_weapons(members: Array[GangMember]) -> Dictionary:
	var weapons := {}
	for m in members:
		weapons[m] = m.weapon
		m.weapon = ""
	return weapons

func _give_weapons(weapons: Dictionary) -> void:
	for m in weapons:
		m.weapon = weapons[m]

## Welke gebouwen een bende mag inzetten, het minst waardevolle eerst. Villa's alleen in een duel
## tussen leiders. Wie maar één tegel heeft, kan die niet missen.
func stakeable(gang: Gang, leaders: bool) -> Array[MapNode]:
	var owned := map.nodes.values().filter(func(n): return n.owner == gang)
	var found: Array[MapNode] = []
	if owned.size() > 1:
		found.assign(owned.filter(func(n): return n.building != "" and (leaders or n.building != Building.VILLA)))
	found.sort_custom(func(a, b): return _worth(a) < _worth(b))
	return found

func _worth(node: MapNode) -> int:
	return Building.income(node.building, node.level) + MapController.AI_EXTRA_WORTH.get(node.building, 0) + node.level

## De bedragen die beide bendes kunnen betalen
func amounts(deal: Deal) -> Array:
	var most := mini(deal.challenger.money, deal.opponent.money)
	return (LEADER_MONEY if deal.leaders else MONEY).filter(func(a): return a <= most)

func can_stake(deal: Deal, stake: Stake) -> bool:
	match stake:
		Stake.MONEY: return not amounts(deal).is_empty()
		Stake.BUILDING: return not stakeable(deal.challenger, deal.leaders).is_empty() and not stakeable(deal.opponent, deal.leaders).is_empty()
	return true

## Past de inzet aan als die niet (meer) kan
func fix_stake(deal: Deal) -> void:
	if not can_stake(deal, deal.stake):
		deal.stake = Stake.MONEY if can_stake(deal, Stake.MONEY) else Stake.TRUCE
	if deal.stake == Stake.MONEY and deal.amount not in amounts(deal):
		deal.amount = amounts(deal)[0]
	if deal.stake == Stake.BUILDING:
		for gang in [deal.challenger, deal.opponent]:
			var choices := stakeable(gang, deal.leaders)
			if deal.buildings.get(gang) not in choices:
				deal.buildings[gang] = choices[0]

## Wat deze bende krijgt als ze wint
func prize_text(deal: Deal, winner: Gang) -> String:
	var loser := deal.other(winner)
	match deal.stake:
		Stake.MONEY:
			return "$%d" % deal.amount
		Stake.BUILDING:
			var node: MapNode = deal.buildings[loser]
			return "%s %s, level %d" % ["your" if loser.is_player else "their", Building.title(node.building), node.level]
	return "%s cannot attack %s for %d turns" % [
		"you" if loser.is_player else loser.name_with_the, "you" if winner.is_player else winner.name_with_the, TRUCE_TURNS]

# ---------- De speler daagt uit ----------

func open() -> void:
	var player := map.current_gang
	var deal := Deal.new()
	deal.challenger = player
	var choices := opponents(player)
	if player.challenge_wait == 0 and not choices.is_empty():
		deal.opponent = choices[0]
	var screen := FightClubScreen.new(self, deal, player, map.get_viewport_rect().size)
	map._open_list(screen)
	var agreed: bool = await screen.decided
	map._hide_menu()
	if not agreed:
		return
	map.unsaved = true
	_start_rest(deal)
	if randf() >= accept_chance(deal):
		map._notify("%s refuse to fight.\nTheir Don loses %d aura." % [deal.opponent.name_with_the.capitalize(), _refuse(deal)])
		return
	await _fight(deal)

## Kiest de vechters van de computer. De Don vecht alleen in een duel tussen leiders dat niet dodelijk is.
func pick_team(deal: Deal, gang: Gang, may_send_don := false) -> void:
	var fit := fit_members(gang, deal.leaders)
	if not may_send_don or not deal.leaders or deal.deadly:
		var others := fit.filter(func(m): return not m.is_don)
		if others.size() >= deal.size:
			fit = others
	elif power(fit.slice(-1)) > power(fit.slice(0, 1)):
		fit.push_front(fit.pop_back())
	deal.teams[gang] = fit.slice(0, deal.size)

## Hoeveel mensen een bende verstandig kan missen voor één gevecht. De computer stuurt nooit meer.
func most_at_risk(gang: Gang, deadly: bool) -> int:
	var share := AI_RISK_DEADLY if deadly else AI_RISK
	if map.turn_number < AI_CAREFUL_UNTIL:
		share /= 2
	return maxi(1, int(map._members_of(gang).size() * share))

## Kans dat de uitgedaagde computerbende ja zegt
func accept_chance(deal: Deal) -> float:
	if deal.size > most_at_risk(deal.opponent, deal.deadly):
		return 0.0
	pick_team(deal, deal.opponent, true)
	var odds := power(deal.teams[deal.opponent]) / maxf(1, power(deal.teams[deal.challenger]))
	var chance := clampf(remap(odds, 0.3, 1.0, 0.1, 0.95), 0.05, 0.95)
	if deal.deadly:
		chance *= 0.75
	if deal.stake == Stake.BUILDING:
		var risk: MapNode = deal.buildings[deal.opponent]
		var gain: MapNode = deal.buildings[deal.challenger]
		if risk.building == Building.VILLA:
			chance *= 0.3
		elif _worth(risk) > _worth(gain) * 1.5:
			chance *= 0.4   # een slechte ruil
		else:
			chance *= 0.85
	elif deal.stake == Stake.MONEY and deal.amount > deal.opponent.money * AI_MONEY_RISK:
		chance *= 0.4
	if deal.size > 1 and map._threatened_villa(deal.opponent) != null:
		chance *= 0.3   # die mensen zijn thuis nodig
	return chance

func _start_rest(deal: Deal) -> void:
	deal.challenger.challenge_wait = REST
	deal.opponent.challenged_wait = REST

## De uitgedaagde bende weigert. Dat kost de Don aanzien, geeft terug hoeveel.
func _refuse(deal: Deal) -> int:
	var lost := 0
	for m in map._members_of(deal.opponent):
		if m.is_don:
			lost = m.lose_aura(REFUSE_AURA)
	map.event_log.club_refused(deal.challenger, deal.opponent, lost)
	return lost

# ---------- De computer daagt uit ----------

func ai_turn(gang: Gang) -> void:
	if place() == null or gang.challenge_wait > 0 or map.turn_number < AI_FIRST_TURN or randf() >= AI_CHANCE:
		return
	if map._threatened_villa(gang) != null:
		return   # eerst de eigen villa verdedigen
	var deal := _ai_deal(gang)
	if deal == null:
		return
	_start_rest(deal)
	if deal.opponent.is_player:
		await _challenge_player(deal)
	elif randf() < accept_chance(deal):
		_simulate(deal)
	else:
		_refuse(deal)
		_show_club_news("%s refuse!" % deal.opponent.name_with_the.capitalize())

## Een uitdaging waar de computer kans in ziet, of null
func _ai_deal(gang: Gang) -> Deal:
	var targets := opponents(gang)
	targets.shuffle()
	for target in targets:
		var sizes := AI_SIZES.duplicate()
		sizes.shuffle()
		for size in sizes:
			var deal := Deal.new()
			deal.challenger = gang
			deal.opponent = target
			deal.size = size
			deal.deadly = not target.is_player and randf() < AI_DEADLY_CHANCE
			# De speler mag er altijd een gevecht tot de dood van maken, dus daar rekent hij op
			var worst := deal.deadly or target.is_player
			if size > mini(most_at_risk(gang, worst), most_at_risk(target, worst)):
				continue
			deal.leaders = size == 1 and randf() < 0.5 \
				and fit_members(gang, true).any(func(m): return not m.is_don) and not fit_members(target, true).is_empty()
			pick_team(deal, gang)
			pick_team(deal, target)
			if deal.teams[gang].size() < size or deal.teams[target].size() < size \
					or deal.teams[gang].any(func(m): return m.is_don):
				continue
			var odds := power(deal.teams[gang]) / maxf(1, power(deal.teams[target]))
			if odds < (AI_SURE_ODDS if deal.deadly else AI_MIN_ODDS):
				continue
			var affordable := amounts(deal).filter(func(a): return a <= gang.money * AI_MONEY_RISK)
			var stakes: Array = [Stake.TRUCE]
			if not affordable.is_empty():
				stakes.append(Stake.MONEY)
			if odds >= AI_SURE_ODDS and can_stake(deal, Stake.BUILDING):
				stakes.append(Stake.BUILDING)
			deal.stake = stakes.pick_random()
			if deal.stake == Stake.MONEY:
				deal.amount = affordable.pick_random()
			fix_stake(deal)
			return deal
	return null

func _challenge_player(deal: Deal) -> void:
	# Eerst mag de speler ander nieuws rustig wegtikken
	while map.menu_ui:
		await map.get_tree().process_frame
	var player := deal.opponent
	var screen := FightClubScreen.new(self, deal, player, map.get_viewport_rect().size)
	map._open_list(screen)
	var agreed: bool = await screen.decided
	map._hide_menu()
	if agreed:
		await _fight(deal)
	else:
		_refuse(deal)

# ---------- Het gevecht ----------

func _fight(deal: Deal) -> void:
	map.in_battle = true
	map.visible = false
	var attackers: Array[GangMember] = deal.teams[deal.challenger]
	var defenders: Array[GangMember] = deal.teams[deal.opponent]
	var weapons := _take_weapons(attackers + defenders)
	var battle: Battle = load("res://Battle.tscn").instantiate()
	map.get_parent().add_child(battle)
	battle.title_space = map.money_badge.space()
	battle.knockout = 0.0 if deal.deadly else KNOCKOUT
	battle.start_battle(deal.challenger, deal.opponent, attackers, defenders, 0.0, Building.FIGHT_CLUB)
	var result = await battle.battle_finished
	_give_weapons(weapons)
	map.visible = true
	map.in_battle = false
	_settle(deal, result[0], result[1] if result[0] == deal.challenger else result[2], battle.killers,
		battle.recording.save(map.city_seed) if battle.recording else "")
	map._check_game_over()

## Twee computerbendes vechten zonder dat de speler hoeft te kijken
func _simulate(deal: Deal) -> void:
	var strengths := {}
	for gang in deal.teams:
		strengths[gang] = power(deal.teams[gang])
	var wins: bool = randf() * (strengths[deal.challenger] + strengths[deal.opponent]) < strengths[deal.challenger]
	var winner := deal.challenger if wins else deal.opponent
	var loser := deal.other(winner)
	var toughness := clampf(strengths[loser] / strengths[winner], 0.3, 0.8)
	var before := {}
	for m in deal.teams[winner] + deal.teams[loser]:
		before[m] = m.health
	for m in deal.teams[loser]:
		m.health = 0 if deal.deadly else ceili(m.max_health * KNOCKOUT)
	var standing: Array[GangMember] = []
	for m in deal.teams[winner]:
		if deal.size > 1 and randf() < toughness * 0.6:
			m.health = 0 if deal.deadly else ceili(m.max_health * KNOCKOUT)
		else:
			m.health = maxi(ceili(m.max_health * KNOCKOUT) + 1, roundi(m.health * (1.0 - toughness)))
			standing.append(m)
	if standing.is_empty():   # er blijft altijd iemand staan
		var last: GangMember = deal.teams[winner][0]
		last.health = ceili(last.max_health * KNOCKOUT) + 1
		standing.append(last)
	_share_xp(deal, before)
	_show_club_news("%s beat %s!" % [winner.name_with_the.capitalize(), loser.name_with_the])
	_settle(deal, winner, standing)

## Ervaring na een gevecht dat niemand zag. Wie wie raakte is niet bekend, dus een team deelt
## de schade die het uitdeelde. before is de gezondheid van iedereen voor het gevecht.
func _share_xp(deal: Deal, before: Dictionary) -> void:
	var lost := {}
	for m in before:
		lost[m] = maxi(0, before[m] - m.health)
	for gang in deal.teams:
		var team: Array = deal.teams[gang]
		var enemies: Array = deal.teams[deal.other(gang)]
		var dealt: int = enemies.reduce(func(total, m): return total + lost[m], 0)
		for m in team:
			if m.health > 0:
				m.finish_fight(float(dealt) / team.size(), lost[m], GangMember.xp_factor(team.size(), enemies.size(), deal.deadly))

func _show_club_news(text: String) -> void:
	map._show_news({place().position: text})

## Verwerkt de uitslag: doden, aanzien en de inzet. standing zijn de winnaars die nog overeind staan.
## killers en replay zijn er alleen als het gevecht echt is uitgespeeld.
func _settle(deal: Deal, winner: Gang, standing: Array[GangMember], killers := {}, replay := "") -> void:
	var loser := deal.other(winner)
	map.event_log.club_fight(deal, winner, killers, replay)
	for gang in deal.teams:
		for m in deal.teams[gang]:
			m.has_moved = true
	for node: MapNode in map.nodes.values():
		node.troops = node.troops.filter(func(m): return m.health > 0)
	var aura := LEADER_AURA if deal.leaders else WIN_AURA
	for m in standing:
		m.gain_aura(aura)
	var lost_aura := 0   # het meeste dat iemand kwijtraakt, wie bijna niets heeft verliest minder
	for m in deal.teams[loser]:
		if m.health > 0:
			lost_aura = maxi(lost_aura, m.lose_aura(LEADER_LOSE_AURA if deal.leaders else LOSE_AURA))

	var prize := prize_text(deal, winner)
	match deal.stake:
		Stake.MONEY:
			loser.money -= deal.amount
			winner.money += deal.amount
		Stake.BUILDING:
			_hand_over(deal.buildings[loser], winner, standing)
		Stake.TRUCE:
			# De beurt van de verliezer telt mee. Is hij niet aan de beurt, dan begint het pas bij zijn volgende.
			loser.truces[winner] = TRUCE_TURNS + (0 if loser == map.current_gang else 1)
	if deal.challenger.is_player or deal.opponent.is_player:
		var text := "You won the fight!\n" if winner.is_player else "You lost the fight.\n"
		match deal.stake:
			Stake.TRUCE:
				text += prize[0].to_upper() + prize.substr(1) + "."
			_:
				text += "You get %s." % prize if winner.is_player else "%s get %s." % [winner.name_with_the.capitalize(), prize]
		if winner.is_player:
			text += "\n%s still standing gains %d aura." % ["Everyone" if deal.size > 1 else "Your fighter", aura] if deal.size > 1 \
				else "\n%s gains %d aura." % [standing[0].first_name, aura]
		elif lost_aura > 0:
			text += "\n%s %d aura." % ["Your fighters lose" if deal.size > 1 else "Your fighter loses", lost_aura]
		map._notify(text)
	for gang in [loser, winner]:
		map._appoint_new_don(gang)
	map._settle_territory()
	map._update_roster_button()
	map._refresh_all_tiles()

## Het gebouw gaat naar de winnaar. Wie er stond, trekt naar de dichtstbijzijnde eigen tegel, en een
## paar winnaars komen het bewaken. De Don en de laatste bewaker van een ander gebouw blijven waar ze zijn.
func _hand_over(node: MapNode, winner: Gang, standing: Array[GangMember]) -> void:
	var loser := node.owner
	var leaving := node.troops
	node.troops = []
	map._change_owner(node, winner)
	var home: MapNode = null
	var steps := map._steps_from([node.position])
	for other: MapNode in map.nodes.values():
		if other.owner == loser and (home == null or steps.get(other.position, INF) < steps.get(home.position, INF)):
			home = other
	if home:
		home.add_troops(leaving)
	var guards := 0
	for m in standing:
		var from := map._node_of(m)
		if guards < GUARDS and not m.is_don and (from.building == "" or from.troop_count > 1):
			from.take_troops([m] as Array[GangMember])
			node.add_troops([m] as Array[GangMember])
			guards += 1
	if guards == 0:
		# Zonder bewaker vervalt een gebouw dat los ligt van de rest. Dan komt er iemand van de
		# tegel met de meeste troepen.
		var from: MapNode = null
		for other: MapNode in map.nodes.values():
			if other.owner == winner and other.troop_count > 1 and (from == null or other.troop_count > from.troop_count):
				from = other
		if from:
			var guard: Array[GangMember] = [from.troops.filter(func(m): return not m.is_don)[0]]
			from.take_troops(guard)
			node.add_troops(guard)
