class_name EventLog
extends RefCounted

## Wat er in dit spel is gebeurd: veroveringen, de fight club, gevallen leiders en grote gevechten.
## MapController en FightClub melden hier wat er gebeurt, EventLogScreen laat het zien. Alles gaat
## mee in het opgeslagen spel. Van grote gevechten en gevechten in de fight club is er een opname,
## zie BattleRecording.

const LEADER_RANK := GangMember.Rank.CAPO   # vanaf deze rang krijgt iemand die valt een vermelding
const MAX_ENTRIES := 500       # daarna verdwijnen de oudste

# Waar een vermelding bij hoort, het kunnen er meer zijn. Deze namen staan ook in opgeslagen spellen.
const CONQUEST := "conquest"
const CLUB := "club"
const LEADER := "leader"
const BIG := "big"

## Elke vermelding: turn, tags, title, text, gang (plek in MapController.gangs, voor de kleur) en
## replay (de naam van de opname, "" = geen). De oudste staat vooraan.
var entries: Array[Dictionary] = []

var map: MapController

func _init(controller: MapController) -> void:
	map = controller

func add(tags: Array, gang: Gang, title: String, text := "", replay := "") -> void:
	entries.append({"turn": map.turn_number, "tags": tags, "gang": map.gangs.find(gang),
		"title": capital(title), "text": text, "replay": replay})
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()

func load_entries(saved: Array) -> void:
	for entry in saved:
		entry.turn = int(entry.turn)   # JSON kent alleen kommagetallen
		entry.gang = int(entry.gang)
		entries.append(entry)

# ---------- Wat er kan gebeuren ----------

## Een gebouw of een tegel van een ander is ingenomen zonder dat er iemand stond. Een gewone lege
## tegel innemen is geen nieuws.
func block_taken(gang: Gang, node: MapNode, previous: Gang) -> void:
	if previous != null:
		add([CONQUEST], gang, "%s took %s from %s" % [who(gang), place_name(node), who(previous)], "Nobody was there to defend it.")
	elif node.building != "":
		add([CONQUEST], gang, "%s took %s" % [who(gang), place_name(node)], "It had no owner yet.")

func area_enclosed(gang: Gang, blocks: String) -> void:
	add([CONQUEST], gang, "%s closed off %s" % [who(gang), blocks], "Everything inside became theirs." if not gang.is_player else "Everything inside became yours.")

func area_surrounded(gang: Gang, blocks: String) -> void:
	add([CONQUEST], gang, "%s got %s" % [who(gang), blocks], "Most of the tiles around it were %s." % ("yours" if gang.is_player else "theirs"))

func area_cut_off(gang: Gang, blocks: String) -> void:
	add([CONQUEST], gang, "%s lost %s" % [who(gang), blocks], "It was cut off from the rest, with no troops in it.")

## Een gevecht om een tegel. Kleine gevechten die niets veranderden, krijgen geen vermelding.
func battle_fought(attacker: Gang, defender: Gang, node: MapNode, attackers: Array[GangMember], defenders: Array[GangMember],
		attacker_won: bool, killers: Dictionary, replay: String) -> void:
	var is_big := attackers.size() + defenders.size() >= Battle.BIG_FIGHT
	var tags := []
	if is_big:
		tags.append(BIG)
	if attacker_won:
		tags.append(CONQUEST)
	if not tags.is_empty():
		var title := "%s took %s from %s" if attacker_won else "%s failed to take %s from %s"
		add(tags, attacker if attacker_won else defender, title % [who(attacker), place_name(node), who(defender)],
			"%s attacked with %d and lost %d. %s defended with %d and lost %d." % [
				capital(who(attacker)), attackers.size(), _fallen(attackers).size(),
				capital(who(defender)), defenders.size(), _fallen(defenders).size()], replay)
	leaders_fallen(attacker, attackers, defender, killers)
	leaders_fallen(defender, defenders, attacker, killers)

func club_fight(deal: FightClub.Deal, winner: Gang, killers: Dictionary, replay: String) -> void:
	var loser := deal.other(winner)
	var tags := [CLUB]
	if deal.size * 2 >= Battle.BIG_FIGHT:
		tags.append(BIG)
	var prize := "a truce of %d turns" % FightClub.TRUCE_TURNS
	if deal.stake == FightClub.Stake.MONEY:
		prize = "$%d" % deal.amount
	elif deal.stake == FightClub.Stake.BUILDING:
		prize = place_name(deal.buildings[loser])
		tags.append(CONQUEST)
	var text := "%dv%d, %s. The prize was %s." % [deal.size, deal.size,
		"to the death" if deal.deadly else "until %d%% health" % roundi(FightClub.KNOCKOUT * 100), prize]
	if deal.size == 1:
		text = "%s beat %s. " % [_full_name(deal.teams[winner][0]), _full_name(deal.teams[loser][0])] + text
	elif deal.deadly:
		text += " %s lost %d, %s lost %d." % [capital(who(winner)), _fallen(deal.teams[winner]).size(), who(loser), _fallen(deal.teams[loser]).size()]
	add(tags, winner, "%s beat %s in the fight club" % [who(winner), who(loser)], text, replay)
	for gang in [loser, winner]:
		leaders_fallen(gang, deal.teams[gang], deal.other(gang), killers)

func club_refused(challenger: Gang, refuser: Gang, lost_aura: int) -> void:
	add([CLUB], refuser, "%s refused to fight %s" % [who(refuser), who(challenger)],
		"%s Don lost %d aura." % ["Your" if refuser.is_player else "Their", lost_aura])

## killers komt uit Battle. Wie er niet in staat, viel door de hele bende.
func leaders_fallen(gang: Gang, members: Array[GangMember], enemy: Gang, killers: Dictionary) -> void:
	for m in _fallen(members):
		if m.rank < LEADER_RANK:
			continue
		var killer := who(enemy)
		if killers.has(m):
			killer = "%s of %s" % [_full_name(killers[m]), "your gang" if enemy.is_player else who(enemy)]
		add([LEADER], gang, "%s of %s has fallen" % [_full_name(m), "your gang" if gang.is_player else who(gang)],
			"Level %d, %s. Defeated by %s." % [m.level, m.kills_text(), killer])

## Een bende heeft genoeg van de stad om te winnen, als ze het vasthoudt
func city_held(gang: Gang, share: float) -> void:
	add([CONQUEST], gang, "%s hold %d%% of the city" % [who(gang), floori(share * 100)], "If %s keep it for %d turns, %s win." % [
		"you" if gang.is_player else "they", CityRules.WIN_TURNS, "you" if gang.is_player else "they"])

func new_don(gang: Gang, don: GangMember) -> void:
	add([LEADER], gang, "%s is the new Don of %s" % [don.name, "your gang" if gang.is_player else who(gang)])

func gang_defeated(gang: Gang, text: String) -> void:
	add([LEADER, CONQUEST], gang, "%s are defeated" % who(gang), text)

## De rogues van een gevallen bende doen niet meer mee, zie Rogues
func rogues_gone(gang: Gang, title: String, text: String) -> void:
	add([LEADER], gang, title, text)

# ---------- Hulpjes ----------

func who(gang: Gang) -> String:
	return "you" if gang.is_player else gang.name_with_the

func place_name(node: MapNode) -> String:
	if node.building == "":
		return "a bridge" if node.is_bridge else "a park" if node.is_park else "a block"
	if node.is_home:
		return "the " + node.title()
	if node.is_plot:
		return "an empty plot"
	return ("the " if node.building in Building.landmarks() else "a ") + Building.title(node.building).to_lower()

func _full_name(m: GangMember) -> String:
	return "%s %s" % [m.rank_name, m.name]

func _fallen(members: Array[GangMember]) -> Array[GangMember]:
	return members.filter(func(m): return m.health <= 0)

func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)
