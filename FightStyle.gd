class_name FightStyle
extends RefCounted

## De vechtstijlen. Iedereen heeft er één, die volgt uit wie hij is: bij elk lichaam uit res://gritty/gangs
## horen er een paar, en de eigen stijl van zijn gang komt daar het meest voor. Hij wordt dus niet opgeslagen.
## In de instellingen kan de speler stijlen uitzetten. Wie zo'n stijl had, krijgt er dan een die nog aan staat.
## Elk lichaam is daarom in alle stijlen getekend.
##
## In res://gritty/styles/moves.json staan de lichamen met hun stijlen ("bodies"), de bewegingen ("moves"), en
## per beweging welke beelden er wanneer te zien zijn ("anims"). Onder "parts" staat bij welke stijl elk beeld
## hoort. Een sumoworstelaar is breder, dus die heeft van de gewone bewegingen zijn eigen beelden: "walk_wide". Tijden zijn in seconden, afstanden in de
## maat van het 3D-model, zie UNIT. FightMove voert een beweging uit, GrittyLook tekent de beelden.
## Elke uitvoering van GrittyLook heeft zijn eigen beelden, de rest is voor allemaal hetzelfde. Style.COMIC heeft zijn
## "anims" en "parts" in PICTURES.
## Alle stijlen zijn even sterk. Wie hier waarden aanpast, moet dat opnieuw nagaan met proefgevechten.

const SETTINGS_PATH := "user://settings.cfg"
const SUMO := "sumo"
const BRAWLER := "brawler"
const PATH := "res://gritty/styles/moves.json"
const PICTURES := {Style.GRITTY: PATH, Style.COMIC: "res://gritty/comic/styles/moves.json"}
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
static var _pictures := {}    # uitvoering -> welke beelden er bij de bewegingen horen, zie PICTURES
static var _off: Array = []   # de stijlen die de speler heeft uitgezet

static func _static_init() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var off: Variant = config.get_value("game", "styles_off", [])
		if off is Array:
			_off = off.filter(func(style): return INFO.has(style))
		if _off.size() >= INFO.size():
			_off = []

## Of deze stijl in het spel voorkomt
static func is_on(style: String) -> bool:
	return style not in _off

## Zet een stijl aan of uit. De laatste kan niet uit, dan gebeurt er niets.
static func set_on(style: String, on: bool) -> void:
	if on == is_on(style) or (not on and _off.size() == INFO.size() - 1):
		return
	if on:
		_off.erase(style)
	else:
		_off.append(style)
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen in dit bestand blijven staan
	config.set_value("game", "styles_off", _off)
	config.save(SETTINGS_PATH)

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
	var own := home if home != "" and home in can else _pick(member, can)
	return own if is_on(own) else _replacement(member, can)

## Een stijl die nog aan staat, voor wie zijn eigen stijl niet mag gebruiken. Liefst een die bij zijn lichaam hoort.
static func _replacement(member: GangMember, can: Array) -> String:
	var on := can.filter(is_on)
	if on.is_empty():
		on = INFO.keys().filter(is_on)
		if on.size() > 1:
			on.erase(SUMO)   # daar moet je voor gebouwd zijn
	return on[hash(member.name) % on.size()]

## De stijl bij de gang van zijn gezicht, "" als dat er niet is
static func home_of(member: GangMember) -> String:
	if member.character != "" or member.face <= 0 or not GangType.INFO.has(member.face_gang):
		return ""
	return _pick(member, of_body(member.face_gang, GangDesign.of(member.face_gang).figure_of(member.face)))

static func _pick(member: GangMember, styles: Array) -> String:
	var nr := hash(member.name + str(member.face)) % (styles.size() + OWN_STYLE - 1)
	return styles[maxi(0, nr - OWN_STYLE + 1)]

## Welke stijlen er bij dit lichaam horen, ook als ze uit staan. De eigen stijl van de gang vooraan als hij die heeft
static func of_body(gang_type: String, number: int) -> Array:
	return data().bodies[gang_type][number]

static func data() -> Dictionary:
	if _data.is_empty():
		_data = load(PATH).data
	return _data

static func _pictures_of(look: String) -> Dictionary:
	if not _pictures.has(look):
		_pictures[look] = load(PICTURES[look]).data
	return _pictures[look]

# ---------- Bewegingen ----------

## hits = wanneer hij raakt, zone = "hi", "mid" of "low", reach = hoe ver hij dan van zijn vijand staat.
## Gaat de vijand mee in de beweging, dan is victim zijn deel ervan, van grab tot free.
static func move(id: String) -> Dictionary:
	return data().moves[id]

## Bij welke stijl dit beeld hoort, GrittyLook.BASIS als iedereen het gebruikt
static func part_of(nr: int, look := Style.GRITTY) -> String:
	return _pictures_of(look).parts[nr]

## De naam van deze beweging voor wie zo vecht
static func anim_for(style: String, anim: String) -> String:
	return anim + "_wide" if style == SUMO and data().anims.has(anim + "_wide") else anim

static func length(anim: String) -> float:
	return data().anims[anim].len

## Welk beeld er na zoveel seconden te zien is
static func frame(anim: String, time: float, look := Style.GRITTY) -> int:
	var frames: Array = _pictures_of(look).anims[anim].frames   # om en om een tijd en een beeld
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
