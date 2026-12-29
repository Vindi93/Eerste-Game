class_name FightStyle
extends RefCounted

## De vechtstijlen. Iedereen heeft er één, die volgt uit wie hij is: elk lichaam uit res://gritty/gangs
## kan er een paar, en de eigen stijl van zijn gang komt daar het meest voor. Hij wordt dus niet opgeslagen.
##
## In res://gritty/styles/moves.json staan de lichamen met hun stijlen ("bodies"), de bewegingen ("moves"), en
## per beweging welke beelden er wanneer te zien zijn ("anims"). Tijden zijn in seconden, afstanden in de
## maat van het 3D-model, zie UNIT. FightMove voert een beweging uit, GrittyLook tekent de beelden.
## Alle stijlen zijn even sterk. Wie hier waarden aanpast, moet dat opnieuw nagaan met proefgevechten.

const SUMO := "sumo"
const BRAWLER := "brawler"
const PATH := "res://gritty/styles/moves.json"
const UNIT := 316 / 3.1 * 0.385   # één maat uit het 3D-model, in de maten van Figure
const TRACK_STEP := 0.05          # om de zoveel seconden staat in "track" hoever iemand verschoven is
const OWN_STYLE := 2              # zoveel vaker komt de eerste stijl van een lichaam voor
const LYING := ["line_b", "slam_b", "fly_b"]   # hierna ligt iemand op de grond

# moves = wat hij doet, armed = wat daarvan ook gaat met een wapen in de hand
# pause = hoe lang hij wacht tussen twee bewegingen. Wie sneller slaat, slaat vanzelf minder hard.
# damage = hoe hard zijn bewegingen aankomen, niet zijn wapen. taken = schade die hij krijgt, push = hoe ver hij iemand wegduwt, dodge = extra kans om
# te ontwijken, walk = loopsnelheid
const INFO := {
	BRAWLER: {"name": "Brawler", "text": "Wild swings, straight punches, shove kicks and headbutts.",
		"moves": ["swing", "straight", "shove", "butt"], "armed": ["shove", "butt"],
		"pause": 1.0, "damage": 1.06, "taken": 1.0, "push": 1.0, "dodge": 0.0, "walk": 1.0},
	"boxer": {"name": "Boxer", "text": "Fast jabs, hooks and uppercuts. Many punches, but none of them very hard.",
		"moves": ["combo", "hook", "upper", "butt"], "armed": ["butt"],
		"pause": 0.65, "damage": 1.04, "taken": 1.0, "push": 0.7, "dodge": 0.03, "walk": 1.08},
	"kickboxer": {"name": "Kickboxer", "text": "Low kicks, high kicks, knees and elbows.",
		"moves": ["low", "elbow", "knees", "high", "butt"], "armed": ["low", "knees", "high", "elbow"],
		"pause": 0.9, "damage": 1.07, "taken": 1.0, "push": 1.0, "dodge": 0.01, "walk": 1.0},
	"karate": {"name": "Karate", "text": "Front, side and spinning kicks that push people away.",
		"moves": ["gyaku", "mae", "yoko", "spin"], "armed": ["mae", "yoko", "spin"],
		"pause": 1.0, "damage": 0.98, "taken": 1.0, "push": 1.5, "dodge": 0.0, "walk": 1.0},
	"wrestler": {"name": "Wrestler", "text": "Lifts people up and slams them on the floor. Can take a beating.",
		"moves": ["line", "slam"], "armed": ["line"],
		"pause": 1.1, "damage": 0.72, "taken": 0.89, "push": 1.0, "dodge": 0.0, "walk": 0.96},
	"capoeira": {"name": "Capoeira", "text": "Always moving. Spinning and handstand kicks, and hard to hit.",
		"moves": ["heel", "hand"], "armed": ["heel"],
		"pause": 1.1, "damage": 1.05, "taken": 1.05, "push": 1.2, "dodge": 0.08, "walk": 1.1},
	"drunken": {"name": "Drunken Fighter", "text": "Sways out of the way, then a backfist or a headbutt out of nowhere.",
		"moves": ["back", "butt"], "armed": ["back", "butt"],
		"pause": 1.2, "damage": 1.05, "taken": 1.05, "push": 1.0, "dodge": 0.1, "walk": 0.92},
	"dirty": {"name": "Dirty Fighter", "text": "Low blows, elbows in the neck and stomps on the foot.",
		"moves": ["groin", "elneck", "stomp"], "armed": ["groin", "elneck"],
		"pause": 0.8, "damage": 1.08, "taken": 1.0, "push": 0.8, "dodge": 0.02, "walk": 1.0},
	SUMO: {"name": "Sumo", "text": "Big and slow. Palm strikes, and a belly charge that sends people flying.",
		"moves": ["palms", "belly"], "armed": ["belly"],
		"pause": 1.2, "damage": 0.98, "taken": 0.9, "push": 1.6, "dodge": -0.05, "walk": 0.85},
}

static var _data := {}

static func title(style: String) -> String:
	return INFO[style].name

static func description(style: String) -> String:
	return INFO[style].text

## De stijl van dit personage bij deze gang, of "" voor de politie
static func of(member: GangMember, gang_type: String) -> String:
	if gang_type == Police.TYPE:
		return ""
	var type := gang_type if GangType.INFO.has(gang_type) else GangType.INFO.keys()[0] as String
	var can := of_body(type, GrittyLook.number_of(member, type))
	# Wie overliep houdt zijn stijl, als hij in de kleren van zijn nieuwe gang getekend is
	var home := home_of(member)
	if home != "" and home in can:
		return home
	return _pick(member, can)

## De stijl bij de gang van zijn gezicht, "" als dat er niet is
static func home_of(member: GangMember) -> String:
	if member.character != "" or member.face <= 0 or not GangType.INFO.has(member.face_gang):
		return ""
	return _pick(member, of_body(member.face_gang, GangDesign.of(member.face_gang).figure_of(member.face)))

static func _pick(member: GangMember, styles: Array) -> String:
	var nr := hash(member.name + str(member.face)) % (styles.size() + OWN_STYLE - 1)
	return styles[maxi(0, nr - OWN_STYLE + 1)]

## Welke stijlen er voor dit lichaam getekend zijn, de eigen stijl van de gang vooraan als hij die heeft
static func of_body(gang_type: String, number: int) -> Array:
	return data().bodies[gang_type][number]

static func data() -> Dictionary:
	if _data.is_empty():
		_data = load(PATH).data
	return _data

# ---------- Bewegingen ----------

## hits = wanneer hij raakt, zone = "hi", "mid" of "low", reach = hoe ver hij dan van zijn vijand staat.
## Gaat de vijand mee in de beweging, dan is victim zijn deel ervan, van grab tot free.
static func move(id: String) -> Dictionary:
	return data().moves[id]

static func length(anim: String) -> float:
	return data().anims[anim].len

## Welk beeld er na zoveel seconden te zien is
static func frame(anim: String, time: float) -> int:
	var frames: Array = data().anims[anim].frames   # om en om een tijd en een beeld
	var at := frames.size() - 2
	while at > 0 and frames[at] > time:
		at -= 2
	return int(frames[at + 1])

## Hoever iemand na zoveel seconden naar voren is geschoven
static func track(anim: String, time: float) -> float:
	var steps: Array = data().anims[anim].get("track", [])
	if steps.is_empty():
		return 0.0
	var at := clampf(time / TRACK_STEP, 0, steps.size() - 1)
	return lerpf(steps[int(at)], steps[mini(int(at) + 1, steps.size() - 1)], fmod(at, 1.0)) * UNIT
