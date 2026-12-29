class_name Taunt
extends RefCounted

## De uitdagende bewegingen van wie een gevecht wint, zoals een duim langs de keel of een langzaam applausje.
## Ze maken geen geluid. Elke gang heeft een eigen selectie, en wie een wapen vast heeft, doet iets met dat wapen.
##
## In res://gritty/styles/taunts.json staat per beweging welk beeld er wanneer te zien is ("anims", om en om
## een tijd en een beeld), wat elke gang doet ("gangs") en wat er met een wapen kan ("armed"). De beelden zelf
## staan per lichaam in <nummer>_taunt.webp en .json, zie GrittyLook. Figure.taunt() speelt ze af.

const PATH := "res://gritty/styles/taunts.json"
const LONGEST_START := 0.3     # niet iedereen begint tegelijk
const SHORTEST_PAUSE := 0.2    # tussen twee bewegingen
const LONGEST_PAUSE := 1.0
const OVER_SHOULDER := "w_beckon"   # niet met een stoel of een vuilnisbak, dan zie je zijn gezicht niet

# De klassieke stijl heeft geen plaatjes, daar bewegen alleen de armen
const CLASSIC := ["arms_beckon", "arms_jab", "arms_chest"]
const CLASSIC_TIME := 1.6
const CLASSIC_BEATS := 3.0     # zo vaak gaat de hand heen en weer

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = load(PATH).data
	return _data

## Een beweging voor iemand van deze gang, liefst een andere dan de vorige. Zonder gang is het de klassieke stijl.
## carries_prop: hij heeft iets uit de omgeving vast in plaats van een wapen.
static func pick(gang_type: String, armed: bool, carries_prop: bool, last := "") -> String:
	var options: Array = CLASSIC
	if gang_type != "" and data().gangs.has(gang_type):
		options = data().armed if armed else data().gangs[gang_type]
	return options.filter(func(taunt): return taunt != last and not (carries_prop and taunt == OVER_SHOULDER)).pick_random()

static func length(taunt: String) -> float:
	return CLASSIC_TIME if taunt in CLASSIC else data().anims[taunt].len

## Welk beeld er na zoveel seconden te zien is
static func frame(taunt: String, time: float) -> int:
	if taunt in CLASSIC:   # bij de politie
		return 0
	var frames: Array = data().anims[taunt].frames
	var at := frames.size() - 2
	while at > 0 and frames[at] > time:
		at -= 2
	return int(frames[at + 1])

## Waar de achterste en de voorste hand zijn in de klassieke stijl, vanaf de schouders. half is de halve breedte.
static func classic_hands(taunt: String, time: float, half: float) -> Array[Vector2]:
	var rest: Array[Vector2] = [Vector2(-half - 3, 23.5), Vector2(half + 3, 23.5)]
	var beat := 0.5 - 0.5 * cos(TAU * CLASSIC_BEATS * time / CLASSIC_TIME)
	var hands: Array[Vector2] = [rest[0], Vector2(24, 6).lerp(Vector2(14, -7), beat)]
	match taunt:
		"arms_jab":
			hands[1] = Vector2(17, 4).lerp(Vector2(29, 0), beat)
		"arms_chest":
			hands = [Vector2(-half - 6, 10).lerp(Vector2(0, 9), beat), Vector2(4, 9).lerp(Vector2(half + 10, 8), beat)]
	# In het begin en aan het eind hangen de armen langs het lichaam
	var up := clampf(minf(time, CLASSIC_TIME - time) / 0.2, 0, 1)
	return [rest[0].lerp(hands[0], up), rest[1].lerp(hands[1], up)]
