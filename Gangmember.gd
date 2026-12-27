class_name GangMember
extends Resource

## Eén personage uit een bende, met een eigen naam, uiterlijk en waarden.
## Een personage staat altijd op precies één tegel. Sterft het, dan is het voorgoed weg.

# Voor wie niet bij een gang hoort. De gangs hebben eigen namen, zie GangDesign.
const MEN_NAMES := [
	"Vito", "Rico", "Sal", "Enzo", "Dante", "Marco", "Nico", "Tony", "Luca", "Bruno",
	"Carlo", "Gino", "Franco", "Aldo", "Milo", "Otto", "Boris", "Ivan", "Dimitri", "Viktor",
	"Jamal", "Tyrone", "Malik", "Andre", "Diego", "Pablo", "Hector", "Javier", "Ramon", "Mateo",
	"Karim", "Samir", "Yusuf", "Omar", "Kenji", "Hiro", "Chen", "Kees", "Joop", "Sjaak",
	"Pietro", "Fabio", "Silvio", "Rocco", "Stefan", "Igor", "Sergei", "Pavel", "Darnell", "Marcus",
	"Carlos", "Miguel", "Rafael", "Hassan", "Bilal", "Emre", "Takeshi", "Ryu", "Wei", "Henk",
]
const WOMEN_NAMES := [
	"Rosa", "Carmen", "Bianca", "Gina", "Sofia", "Lola", "Nina", "Vera", "Olga", "Tanya",
	"Keisha", "Jada", "Yara", "Leila", "Mei", "Yuki", "Roxy", "Ruby", "Greet", "Mira",
]
const LAST_NAMES := [
	"Moretti", "Romano", "Falcone", "Greco", "Bianchi", "Conti", "Ricci", "Marino", "Costa", "Ferrara",
	"Volkov", "Petrov", "Sokolov", "Orlov", "Novak", "Kovac", "Jackson", "Brooks", "Carter", "Stone",
	"Vargas", "Mendoza", "Castillo", "Reyes", "Santos", "Cruz", "Haddad", "Aziz", "Demir", "Kaya",
	"Tanaka", "Mori", "Wong", "Lin", "de Wit", "Bakker", "de Boer", "Visser", "van Dam", "Smit",
]

# Onder dit deel van de gezondheid zie je zware, gewone en lichte verwondingen
const WOUNDED_BELOW := [0.25, 0.5, 0.8]
const MAX_WOUNDS := 3

# De eigenschappen van het uiterlijk, met het aantal keuzes per eigenschap (zie Figure.gd)
const LOOK_OPTIONS := {
	"skin": 6, "hair": 6, "hair_color": 7, "hat": 6, "hat_color": 6, "pants": 5, "glasses": 4, "beard": 4,
}

# Aan het haar en de baard zie je of iemand een man of een vrouw is
const LONG_HAIR := [3, 5]       # lang haar en een knotje
const FULL_BEARD := 2           # mannen met lang haar hebben altijd een volle baard

# Hoogstens 1 op de MEMBERS_PER_WOMAN leden van een bende is een vrouw
const MEMBERS_PER_WOMAN := 10

const MAX_LEVEL := 20

# De hiërarchie. De Don staat bovenaan en wordt niet bevorderd, maar opgevolgd.
enum Rank { RUNNER = 1, SOLDIER, CAPO, UNDERBOSS, DON }
const RANK_NAMES := {
	Rank.RUNNER: "Runner", Rank.SOLDIER: "Soldier", Rank.CAPO: "Capo",
	Rank.UNDERBOSS: "Underboss", Rank.DON: "Don",
}
const RANK_LEVELS := {Rank.SOLDIER: 2, Rank.CAPO: 4, Rank.UNDERBOSS: 7}   # level dat nodig is
# Wat een rang in totaal extra geeft: levenspunten, en punten kracht, snelheid, verdediging en behendigheid
const RANK_HEALTH := {Rank.RUNNER: 0, Rank.SOLDIER: 10, Rank.CAPO: 20, Rank.UNDERBOSS: 35, Rank.DON: 80}
const RANK_STATS := {Rank.RUNNER: 0, Rank.SOLDIER: 1, Rank.CAPO: 2, Rank.UNDERBOSS: 3, Rank.DON: 5}
# Wie hoger staat, heeft meer uitstraling en is trouwer aan de bende
const RANK_AURA := {Rank.RUNNER: 0, Rank.SOLDIER: 1, Rank.CAPO: 3, Rank.UNDERBOSS: 5, Rank.DON: 10}
const RANK_LOYALTY := {Rank.RUNNER: 0, Rank.SOLDIER: 1, Rank.CAPO: 2, Rank.UNDERBOSS: 4, Rank.DON: 6}
const DON_START_LEVEL := 5
const OLD_DON := "don"          # character van een Don uit een spel van voor de karakters
const HEIR_RANK := Rank.CAPO   # vanaf deze rang kan iemand een gevallen Don opvolgen

const XP_PER_LEVEL := 50       # het volgende level kost zoveel keer het level dat iemand nu heeft
const FIGHT_XP := 40            # voor iedereen die een gevecht overleeft, ook zonder kill
const DAMAGE_PER_XP := 4       # zoveel schade, uitgedeeld of geïncasseerd, is 1 ervaring
const MIN_ODDS := 0.1          # in een grote overmacht levert een gevecht hoogstens zoveel minder op...
const MAX_ODDS := 2.0          # ...en tegen een overmacht hoogstens zoveel meer
const KNOCKOUT_XP := 0.5       # een gevecht dat niet tot de dood is, levert de helft op
const MAX_AURA := 40
const AURA_PER_RANK := 2        # aura voor elke rang die een verslagen vijand hoger stond
const KILLS_PER_STREAK := 3     # elke zoveelste kill in één gevecht levert ook aura op
const STREAK_AURA := 1
const KILLS_PER_FAME := 5       # elke zoveelste kill in een heel leven ook
const FAME_AURA := 1
# Hoe anderen iemand zien. softer = zoveel zachter durven vijanden te slaan, color = de ster naast de naam
const REPUTATIONS := [
	{"aura": 10, "title": "Respected", "softer": 0.05, "color": Color("ffe23d")},
	{"aura": 20, "title": "Feared", "softer": 0.12, "color": Color("ff8a1f")},
	{"aura": 30, "title": "Legend", "softer": 0.2, "color": Color("ec2b2b")},
]
const AVERAGE_CHARISMA := 10
const HIGH_CHARISMA := 13       # vanaf hier valt iemand in de nachtclub dubbel zo snel op
const REACH_BASE := 50.0        # zo ver reikt aura in een gevecht...
const REACH_PER_CHARISMA := 12.0 # ...plus dit per punt charisma
const RECRUIT_DISCOUNT := 0.03  # korting op rekruten per punt charisma boven het gemiddelde
const MAX_RECRUIT_DISCOUNT := 0.3
const DODGE_PER_AGILITY := 0.02
const MAX_DODGE := 0.5

@export var name: String = "Unknown"
@export var rank: int = Rank.RUNNER
@export var level: int = 1
@export var xp: int = 0           # ervaring sinds het laatste level
@export var kills: int = 0        # hoeveel vijanden dit personage versloeg
@export var max_health: int = 100
@export var health: int = 100
@export var strength: int = 10    # hoe hard elke klap aankomt
@export var speed: int = 10       # hoe snel het personage loopt en slaat
@export var defense: int = 10     # hoeveel schade het tegenhoudt
@export var agility: int = 10     # hoe vaak het een klap ontwijkt
@export var loyalty: int = 10     # hoe goed het vrienden helpt en standhoudt in de minderheid
@export var aura: int = 3         # hoeveel harder vrienden in de buurt slaan, groeit door opvallende kills
@export var charisma: int = AVERAGE_CHARISMA   # aangeboren: hoe ver de aura reikt en hoe goed het nieuwe leden overhaalt
@export var perks: Array[String] = []   # zie Perk
@export var character: String = ""   # welke Don van de gang dit is, zie GangDesign.dons. Leeg = een gewoon lid, ook als hij later Don wordt
@export var weapon: String = ""   # zie Weapon, leeg = blote vuisten
@export var look: Dictionary = {}
@export var face: int = 0         # nummer van de mugshot, zie GangDesign. 0 = volgens de tekening voor gevechten
@export var face_gang: String = ""   # de gang van dat gezicht: wie overloopt, houdt zijn eigen gezicht
@export var has_moved: bool = false   # heeft deze beurt al bewogen
@export var turned_from: String = ""   # type van de bende waar het uit overliep (zie GangType), leeg = nooit overgelopen
@export var boost: Dictionary = {}    # wat de thuisbasis meegeeft voor het volgende gevecht: "courage" en "bull", zie HomeBase.EFFECTS
@export var training: int = 0     # beurten in de gym sinds de laatste verbetering
@export var trained: int = 0      # verbeteringen die in de gym zijn gehaald
@export var cred: int = 0
@export var fear: int = 0
@export var lore_entries: Array[String] = []

var is_hired := false   # een ingehuurde bewaker, die hoort niet bij de bende, zie HomeRules.hire_guards

var first_name: String:
	get: return name.get_slice(" ", 0)

var is_woman: bool:
	get: return first_name in WOMEN_NAMES or GangDesign.is_womans_name(first_name)

var is_turncoat: bool:
	get: return turned_from != ""

## Of het volgende lid van een bende een vrouw wordt. Dat kan alleen als er daarna nog steeds
## hoogstens 1 op de MEMBERS_PER_WOMAN een vrouw is, en ook dan is het toeval.
static func next_is_woman(members: int, women: int) -> bool:
	return (women + 1) * MEMBERS_PER_WOMAN <= members + 1 and randi() % MEMBERS_PER_WOMAN == 0

## Maakt een nieuw, gezond personage met een naam en gezicht die bij gang_type passen, leeg = van geen gang.
## Voornamen uit used_names en gezichten uit used_faces worden vermeden zolang dat kan.
static func recruit(used_names: Array[String] = [], woman := false, gang_type := "", used_faces: Array[int] = []) -> GangMember:
	var m := GangMember.new()
	var design := GangDesign.of(gang_type) if GangType.INFO.has(gang_type) else null
	var names: Array = WOMEN_NAMES if woman else MEN_NAMES
	var last_names: Array = LAST_NAMES
	if design:
		names = design.names("women" if woman else "men")
		last_names = design.names("last")
	var free := names.filter(func(n): return n not in used_names)
	m.name = (names if free.is_empty() else free).pick_random() + " " + last_names.pick_random()

	# De meesten zitten rond het gemiddelde, uitschieters zijn zeldzaam
	m.max_health = roundi(randfn(100, 8))
	m.strength = roundi(randfn(10, 1.2))
	m.speed = roundi(randfn(10, 1.2))
	m.defense = roundi(randfn(10, 1.2))
	# Iedereen is ergens goed in en ergens minder goed in
	var talents := ["max_health", "strength", "speed", "defense"]
	talents.shuffle()
	m._adjust(talents[0], 3)
	m._adjust(talents[1], -2)
	m.max_health = clampi(m.max_health, 70, 140)
	m.strength = clampi(m.strength, 5, 16)
	m.speed = clampi(m.speed, 5, 16)
	m.defense = clampi(m.defense, 5, 16)
	m._roll_character()
	m.health = m.max_health

	for key in LOOK_OPTIONS:
		m.look[key] = randi() % LOOK_OPTIONS[key]
	if woman:
		m.look.hair = LONG_HAIR.pick_random()
		m.look.beard = 0
	elif m.look.hair in LONG_HAIR:
		m.look.beard = FULL_BEARD
	if design:
		m.set_face(gang_type, design.pick_face(woman, used_faces))
	return m

func set_face(gang_type: String, number: int) -> void:
	face_gang = gang_type
	face = number
	look.skin = GrittyLook.skin_of(gang_type, GangDesign.of(gang_type).figure_of(number))

func _roll_character() -> void:
	agility = clampi(roundi(randfn(10, 2)), 4, 16)
	loyalty = clampi(roundi(randfn(10, 2.5)), 4, 16)
	aura = clampi(roundi(randfn(3, 2)), 0, 8)
	_roll_charisma()
	if randf() < Perk.START_CHANCE:
		_gain_perk()

func _roll_charisma() -> void:
	charisma = clampi(roundi(randfn(AVERAGE_CHARISMA, 2.5)), 4, 16)

## Geeft een willekeurige perk die bij de andere past
func _gain_perk() -> void:
	var type: String = Perk.available(perks).pick_random()
	perks.append(type)
	var changes: Dictionary = Perk.INFO[type].get("stats", {})
	for stat in changes:
		set(stat, maxi(1, get(stat) + changes[stat]))
	health += changes.get("max_health", 0)

func has_perk(type: String) -> bool:
	return type in perks

## Kans om een klap te ontwijken
func dodge_chance() -> float:
	return clampf(agility * DODGE_PER_AGILITY, 0, MAX_DODGE)

## Maakt de baas waarmee een bende begint. option komt uit GangDesign.dons.
static func create_don(used_names: Array[String] = [], option := {}) -> GangMember:
	var don := recruit(used_names)
	don.character = option.get("id", OLD_DON)   # het gezicht komt hieruit, niet uit face
	if option.get("name", "") != "":
		don.name = option.name
	don.start_as(Rank.DON)
	return don

## Laat een nieuw lid meteen met deze rang beginnen, op het level dat daarbij hoort
func start_as(start_rank: int) -> void:
	var start_level: int = DON_START_LEVEL if start_rank == Rank.DON else RANK_LEVELS[start_rank]
	while level < start_level:
		_level_up()
	set_rank(start_rank)

func _adjust(stat: String, points: int) -> void:
	# Eén punt van een andere waarde weegt ongeveer even zwaar als 6 levenspunten
	set(stat, get(stat) + points * (6 if stat == "max_health" else 1))

## Kracht en snelheid van een klap, met het wapen erbij
var hit_strength: int:
	get: return strength + Weapon.strength(weapon)

var hit_speed: int:
	get: return speed + Weapon.speed(weapon)

var is_wounded: bool:
	get: return health < max_health

func health_ratio() -> float:
	return float(health) / max_health

## Hoe zwaar iemand zichtbaar gewond is: 0 = niet, MAX_WOUNDS = er slecht aan toe
func wounds() -> int:
	var ratio := health_ratio()
	for i in range(MAX_WOUNDS):
		if ratio < WOUNDED_BELOW[i]:
			return MAX_WOUNDS - i
	return 0

func heal(amount: int) -> void:
	health = mini(max_health, health + amount)

# ---------- Rangen ----------

var is_don: bool:
	get: return rank == Rank.DON

var rank_name: String:
	get: return RANK_NAMES[rank]

## Of dit personage een gevallen Don mag opvolgen
var is_heir: bool:
	get: return rank >= HEIR_RANK and not is_don

## Korte naam voor in het gevecht en in meldingen
var short_name: String:
	get: return "Don " + first_name if is_don else first_name

## Of het level hoog genoeg is voor de volgende rang
func is_ready_for_promotion() -> bool:
	return rank < Rank.UNDERBOSS and level >= RANK_LEVELS[rank + 1]

func set_rank(new_rank: int) -> void:
	var extra_health: int = RANK_HEALTH[new_rank] - RANK_HEALTH[rank]
	var extra_stats: int = RANK_STATS[new_rank] - RANK_STATS[rank]
	var old_rank := rank
	rank = new_rank
	max_health += extra_health
	health += extra_health
	strength += extra_stats
	speed += extra_stats
	defense += extra_stats
	agility += extra_stats
	aura = mini(MAX_AURA, aura + RANK_AURA[new_rank] - RANK_AURA[old_rank])
	loyalty += RANK_LOYALTY[new_rank] - RANK_LOYALTY[old_rank]

# ---------- Aanzien ----------

## Hoeveel treden van REPUTATIONS iemand heeft bereikt, 0 = nog onbekend
var reputation: int:
	get: return REPUTATIONS.filter(func(r): return aura >= r.aura).size()

## "Respected", "Feared" of "Legend", of "" voor wie nog niemand kent
var reputation_title: String:
	get: return REPUTATIONS[reputation - 1].title if reputation > 0 else ""

## Kleur van de ster, alleen voor wie aanzien heeft
var reputation_color: Color:
	get: return REPUTATIONS[reputation - 1].color

## Zoveel zachter slaan vijanden, uit ontzag (0.05 = 5% minder schade)
func intimidation() -> float:
	return REPUTATIONS[reputation - 1].softer if reputation > 0 else 0.0

## Geeft aura, en geeft de nieuwe titel terug als iemand daardoor meer aanzien krijgt (anders "")
func gain_aura(amount: int) -> String:
	var before := reputation
	aura = mini(MAX_AURA, aura + amount)
	return reputation_title if reputation > before else ""

## Geeft terug hoeveel aura het echt kostte
func lose_aura(amount: int) -> int:
	var lost := mini(amount, aura)
	aura -= lost
	return lost

## Tot hoe ver vrienden in een gevecht iets aan deze aura hebben
func aura_reach() -> float:
	return REACH_BASE + charisma * REACH_PER_CHARISMA

## Aura per beurt in de nachtclub
func club_aura() -> int:
	return 2 if charisma >= HIGH_CHARISMA else 1

## Korting op nieuwe troepen als dit personage ze verwelkomt
func recruit_discount() -> float:
	return clampf((charisma - AVERAGE_CHARISMA) * RECRUIT_DISCOUNT, 0, MAX_RECRUIT_DISCOUNT)

# ---------- Ervaring en levels ----------

func xp_for_next_level() -> int:
	return level * XP_PER_LEVEL

## Ervaring voor wie dit personage verslaat. Een hoger level of hogere rang levert meer op.
func xp_reward() -> int:
	return 40 + 20 * level + 20 * (rank - 1)

## Aura voor het verslaan van deze vijand, als hoeveelste kill in dit gevecht.
## Roep dit aan nadat de kill is meegeteld.
func aura_reward(enemy: GangMember, streak: int) -> int:
	var reward := maxi(0, enemy.rank - rank) * AURA_PER_RANK
	if streak % KILLS_PER_STREAK == 0:
		reward += STREAK_AURA
	if kills % KILLS_PER_FAME == 0:
		reward += FAME_AURA
	return reward * (2 if has_perk(Perk.SHOWMAN) else 1)

## Hoeveel ervaring een gevecht oplevert vergeleken met gelijke aantallen. Met 5 tegen 1 leert
## iemand minder dan met 3 tegen 1, en wie zelf in de minderheid is juist meer.
static func xp_factor(own: int, enemies: int, to_the_death := true) -> float:
	var odds := clampf(float(enemies) / maxi(1, own), MIN_ODDS, MAX_ODDS)
	return odds * (1.0 if to_the_death else KNOCKOUT_XP)

## Verwerkt een verslagen vijand, de hoeveelste in dit gevecht staat in streak.
## Geeft terug hoeveel levels het personage steeg.
func register_kill(enemy: GangMember, streak: int, factor: float) -> int:
	kills += 1
	gain_aura(aura_reward(enemy, streak))
	return register_knockout(enemy, factor)

## Iemand knock-out slaan in de fight club telt niet als kill
func register_knockout(enemy: GangMember, factor: float) -> int:
	return gain_xp(maxi(1, roundi(enemy.xp_reward() * factor)))

## Ervaring voor het meedoen aan een gevecht en voor de schade. Kills tellen al tijdens het gevecht.
func finish_fight(damage_dealt: float, damage_taken: float, factor: float) -> void:
	gain_xp(maxi(1, roundi((FIGHT_XP + (damage_dealt + damage_taken) / DAMAGE_PER_XP) * factor)))

## Geeft terug hoeveel levels het personage steeg
func gain_xp(amount: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	xp += amount
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_for_next_level():
		xp -= xp_for_next_level()
		_level_up()
		gained += 1
	if level >= MAX_LEVEL:
		xp = 0
	return gained

func _level_up() -> void:
	level += 1
	var extra_health := randi_range(4, 8)
	max_health += extra_health
	health += extra_health
	# Eén andere waarde stijgt ook. Waar het personage al goed in is, stijgt het vaakst.
	var stats := ["strength", "speed", "defense", "agility"]
	var weights := PackedFloat32Array(stats.map(func(stat): return float(get(stat) * get(stat))))
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var stat: String = stats[rng.rand_weighted(weights)]
	set(stat, get(stat) + 1)
	if level == Perk.LEVEL:
		_gain_perk()

## Alle ervaring van dit personage bij elkaar, ook die van eerdere levels
func total_xp() -> int:
	return xp + XP_PER_LEVEL * level * (level - 1) / 2

func xp_text() -> String:
	return "max level" if level >= MAX_LEVEL else "%d/%d" % [xp, xp_for_next_level()]

func kills_text() -> String:
	return "1 kill" if kills == 1 else "%d kills" % kills

# ---------- Training ----------

func can_train() -> bool:
	return trained < Building.MAX_TRAINED

## Eén beurt in de gym, waar een verbetering zoveel beurten duurt. Geeft terug wat er
## beter werd, of "" als het nog niet zover is.
func train(turns_needed: int) -> String:
	training += 1
	if training < turns_needed:
		return ""
	training = 0
	trained += 1
	var stat: String = ["max_health", "strength", "speed", "defense", "agility"].pick_random()
	var before: int = get(stat)
	_adjust(stat, 1)
	var gained: int = get(stat) - before
	if stat == "max_health":
		health += gained
	return "+%d %s" % [gained, "health" if stat == "max_health" else stat]

func add_lore(text: String) -> void:
	lore_entries.append(text)

# ---------- Opslaan en laden ----------

func to_save_data() -> Dictionary:
	return {
		"name": name,
		"rank": rank,
		"level": level,
		"xp": xp,
		"kills": kills,
		"max_health": max_health,
		"health": health,
		"strength": strength,
		"speed": speed,
		"defense": defense,
		"agility": agility,
		"loyalty": loyalty,
		"aura": aura,
		"charisma": charisma,
		"perks": perks,
		"boost": boost,
		"training": training,
		"trained": trained,
		"weapon": weapon,
		"turned_from": turned_from,
		"look": look,
		"face": face,
		"face_gang": face_gang,
		"character": character,
		"moved": has_moved,
	}

static func from_save_data(data: Dictionary) -> GangMember:
	# JSON kent alleen kommagetallen, daarom overal int()
	var m := GangMember.new()
	m.name = data.name
	# Spellen van voor de levels hebben deze waarden nog niet
	m.rank = int(data.get("rank", Rank.RUNNER))
	m.character = data.get("character", OLD_DON if m.is_don else "")
	m.level = int(data.get("level", 1))
	m.xp = int(data.get("xp", 0))
	m.kills = int(data.get("kills", 0))
	m.max_health = int(data.max_health)
	m.health = int(data.health)
	m.strength = int(data.strength)
	m.speed = int(data.speed)
	m.defense = int(data.defense)
	if data.has("perks"):
		m.agility = int(data.agility)
		m.loyalty = int(data.loyalty)
		m.aura = int(data.aura)
		m.perks.assign(data.perks)
		if data.has("charisma"):
			m.charisma = int(data.charisma)
		else:
			m._roll_charisma()   # spellen van voor charisma
	else:
		m._add_missing_character()
	m.boost = data.get("boost", {})
	m.training = int(data.get("training", 0))
	m.trained = int(data.get("trained", 0))
	m.weapon = data.get("weapon", "")
	m.turned_from = data.get("turned_from", "")   # wie eerder overliep, is niet meer te herkennen
	for key in data.look:
		m.look[key] = int(data.look[key])
	m.face = int(data.get("face", 0))   # wie er nog geen heeft, krijgt er een in Mapcontroller._add_missing_faces
	m.face_gang = data.get("face_gang", "")
	m.has_moved = data.moved
	return m

## Spellen van voor de perks: geeft dit personage een karakter dat past bij wat het al deed
func _add_missing_character() -> void:
	_roll_character()
	if level >= Perk.LEVEL:
		_gain_perk()
	agility += RANK_STATS[rank]
	loyalty += RANK_LOYALTY[rank]
	aura += RANK_AURA[rank] + mini(kills / KILLS_PER_STREAK, 8)
