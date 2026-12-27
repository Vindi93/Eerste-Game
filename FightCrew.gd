class_name FightCrew
extends RefCounted

## Hoe de speler een bende instelt voor een eigen gevecht: welke gang, hoeveel mensen van elke rang en
## waarmee ze vechten. Met recruit() worden dat echte personages.

const MAX_SIZE := 30
const MAX_EXTRA_LEVELS := 10
const MIN_HEALTH := 0.3        # onder de grens voor een knock-out zou iemand meteen al uitgeschakeld zijn
const FISTS := ""
const RANDOM := "random"       # iedereen krijgt een willekeurig wapen, of niets
const RANKS: Array[int] = [GangMember.Rank.DON, GangMember.Rank.UNDERBOSS, GangMember.Rank.CAPO, GangMember.Rank.SOLDIER, GangMember.Rank.RUNNER]
# Welk deel van de bende welke rang heeft
const MIXES := {
	"runners": {"name": "Runners", "ranks": {GangMember.Rank.RUNNER: 1.0}},
	"mixed": {"name": "Mixed", "ranks": {GangMember.Rank.DON: 0.05, GangMember.Rank.UNDERBOSS: 0.05, GangMember.Rank.CAPO: 0.1,
		GangMember.Rank.SOLDIER: 0.25, GangMember.Rank.RUNNER: 0.55}},
	"veterans": {"name": "Veterans", "ranks": {GangMember.Rank.CAPO: 0.3, GangMember.Rank.SOLDIER: 0.7}},
	"leaders": {"name": "Leaders", "ranks": {GangMember.Rank.DON: 0.1, GangMember.Rank.UNDERBOSS: 0.3, GangMember.Rank.CAPO: 0.6}},
}
const OWN_MIX := ""            # de speler koos zelf hoeveel er van elke rang zijn

# Onderdelen van de thuisbasis die in elk gevecht meetellen, zie HomeBase.EFFECTS
const HOME_PERKS := ["steel_toes", "luck", "vendetta", "tattoo"]
const HOME_BOOSTS := ["courage", "bull"]

var type := GangType.MAFIA
var mix := "mixed"
var ranks := {}                # rang -> aantal
var weapons := {}              # rang -> wapen, FISTS of RANDOM
var extra_levels := 0          # bovenop het level dat bij de rang hoort
var health := 1.0              # deel van de levenspunten bij het begin
var don := ""                  # welke Don, zie GangDesign.dons

func _init(gang_type := GangType.MAFIA, count := 10) -> void:
	for rank in RANKS:
		ranks[rank] = 0
		weapons[rank] = FISTS
	choose_gang(gang_type)
	use_mix("mixed", count)

func choose_gang(gang_type: String) -> void:
	type = gang_type
	don = GangDesign.of(type).dons()[0].id

# ---------- Hoeveel ----------

func count() -> int:
	return ranks.values().reduce(func(sum, n): return sum + n, 0)

func use_mix(new_mix: String, amount: int) -> void:
	mix = new_mix
	var parts: Dictionary = MIXES[mix].ranks
	for rank in RANKS:
		ranks[rank] = floori(parts.get(rank, 0.0) * amount)
	# Wat er door het afronden nog mist, gaat naar wie het meeste tekortkomt
	while count() < amount:
		var neediest: int = parts.keys().reduce(func(a, b): return b if _short(b, amount) > _short(a, amount) else a)
		ranks[neediest] += 1
	while ranks[GangMember.Rank.DON] > 1:
		ranks[GangMember.Rank.DON] -= 1
		ranks[GangMember.Rank.UNDERBOSS] += 1

func _short(rank: int, amount: int) -> float:
	return MIXES[mix].ranks[rank] * amount - ranks[rank]

## Verandert het aantal, met zoveel mogelijk dezelfde verdeling
func resize(amount: int) -> void:
	if mix != OWN_MIX:
		use_mix(mix, amount)
		return
	while count() != amount:
		var biggest: int = RANKS.reduce(func(a, b): return b if ranks[b] >= ranks[a] else a)
		if count() < amount and biggest == GangMember.Rank.DON:
			biggest = GangMember.Rank.RUNNER
		ranks[biggest] += signi(amount - count())

func can_change(rank: int, by: int) -> bool:
	var most := 1 if rank == GangMember.Rank.DON else MAX_SIZE
	return ranks[rank] + by >= 0 and ranks[rank] + by <= most and count() + by >= 1 and count() + by <= MAX_SIZE

func change(rank: int, by: int) -> void:
	ranks[rank] += by
	mix = OWN_MIX

# ---------- Wat er te lezen is ----------

func ranks_text() -> String:
	var parts := []
	for rank in RANKS:
		if ranks[rank] > 0:
			parts.append("%d %s%s" % [ranks[rank], GangMember.RANK_NAMES[rank], "" if ranks[rank] == 1 else "es" if rank == GangMember.Rank.UNDERBOSS else "s"])
	return ", ".join(parts)

func weapons_text() -> String:
	var used := []
	for rank in RANKS:
		if ranks[rank] > 0 and weapon_title(weapons[rank]) not in used:
			used.append(weapon_title(weapons[rank]))
	return ", ".join(used)

static func weapon_title(weapon: String) -> String:
	return "Bare fists" if weapon == FISTS else "Random weapons" if weapon == RANDOM else Weapon.title(weapon)

# ---------- Naar het gevecht ----------

## Maakt van deze instellingen een bende met echte mensen. at_home = alsof haar thuisbasis helemaal af is.
func recruit(at_home: bool) -> FightSide:
	var side := FightSide.new()
	side.gang = Gang.create(type)
	var names: Array[String] = []
	var faces: Array[int] = []
	var women := 0
	for rank in RANKS:
		for i in range(ranks[rank]):
			var member: GangMember
			if rank == GangMember.Rank.DON:
				member = GangMember.create_don(names, GangDesign.of(type).don(don))
			else:
				member = GangMember.recruit(names, GangMember.next_is_woman(side.members.size(), women), type, faces)
				faces.append(member.face)
				if rank != GangMember.Rank.RUNNER:
					member.start_as(rank)
			women += int(member.is_woman)
			names.append(member.first_name)
			side.gang.shape_member(member)
			for level in range(extra_levels):
				member.gain_xp(member.xp_for_next_level() - member.xp)
			member.health = maxi(1, ceili(member.max_health * health))
			member.weapon = ([FISTS] + Weapon.INFO.keys()).pick_random() if weapons[rank] == RANDOM else weapons[rank]
			side.members.append(member)
	if at_home:
		_add_home(side)
	return side

func _add_home(side: FightSide) -> void:
	for part in GangDesign.of(type).parts():
		for effect in HOME_PERKS:
			if part.has(effect):
				side.perks[effect] = maxf(side.perks.get(effect, 0.0), part[effect])
		if part.has("oyabun") and ranks[GangMember.Rank.DON] > 0:
			side.perks.harder = part.oyabun
		for effect in HOME_BOOSTS:
			if part.has(effect):
				for m in side.members:
					m.boost[effect] = part[effect]

# ---------- Bewaren ----------

func copy_from(other: FightCrew) -> void:
	mix = other.mix
	ranks = other.ranks.duplicate()
	weapons = other.weapons.duplicate()
	extra_levels = other.extra_levels
	health = other.health

func to_data() -> Dictionary:
	return {
		"type": type, "mix": mix, "don": don, "extra_levels": extra_levels, "health": health,
		"ranks": RANKS.map(func(rank): return ranks[rank]), "weapons": RANKS.map(func(rank): return weapons[rank]),
	}

static func from_data(data: Dictionary) -> FightCrew:
	var crew := FightCrew.new()
	if GangType.INFO.has(data.get("type", "")):
		crew.choose_gang(data.type)
	crew.don = GangDesign.of(crew.type).don(data.get("don", "")).id
	crew.mix = data.get("mix", OWN_MIX) if MIXES.has(data.get("mix", OWN_MIX)) else OWN_MIX
	crew.extra_levels = clampi(int(data.get("extra_levels", 0)), 0, MAX_EXTRA_LEVELS)
	crew.health = clampf(data.get("health", 1.0), MIN_HEALTH, 1.0)
	var counts: Array = data.get("ranks", [])
	var arms: Array = data.get("weapons", [])
	for i in range(RANKS.size()):
		if i < counts.size():
			crew.ranks[RANKS[i]] = maxi(0, int(counts[i]))
		if i < arms.size() and (arms[i] in [FISTS, RANDOM] or Weapon.INFO.has(arms[i])):
			crew.weapons[RANKS[i]] = arms[i]
	if crew.count() < 1 or crew.count() > MAX_SIZE or crew.ranks[GangMember.Rank.DON] > 1:
		crew.use_mix("mixed", 10)
	return crew
