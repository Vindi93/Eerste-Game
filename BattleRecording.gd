class_name BattleRecording
extends RefCounted

## De opname van een groot gevecht of een gevecht in de fight club, om later terug te kijken met BattleReplay. Er staat in waar
## iedereen steeds was en wat er wanneer te zien en te horen was. Het gevecht wordt dus niet opnieuw
## uitgerekend, daarom blijft een opname kloppen als de regels van het spel veranderen.
##
## Elke opname is een los bestand. In het opgeslagen spel staat alleen de naam ervan, bij de
## vermelding in EventLog. Oude opnames worden gewist, dan blijft alleen de vermelding over.

# Wat er kan gebeuren, met erachter wat er in values staat. fighter en target zijn Unit.number,
# prop is Prop.number en piece is de plek in furniture. Achteraan toevoegen, niet hernummeren.
enum Event {
	PUNCH,       # fighter
	DODGE,       # fighter
	STUMBLE,     # fighter
	HEALTH,      # fighter, levenspunten, en soms waar de klap raakte
	BLEED,       # fighter, richting, deel van de gezondheid
	GROW,        # fighter, level, max_health, levenspunten, aura
	HOLD,        # fighter, soort voorwerp
	RAGE,        # fighter, trap
	REVENGE,     # fighter, aan of uit
	TEXT,        # fighter, tekst, kleur, lettergrootte
	DROP,        # prop, soort, plek
	TAKE,        # prop
	UNSTOCK,     # piece, soort, plek op het meubel
	THROW,       # soort, fighter, target
	BREAK,       # plek, kleur
	TACTIC,      # tekst, kleur
	HIT_SOUND,   # wapen of voorwerp
	SOUND,       # geluid, toonhoogte
	MOVE,        # fighter, beweging uit FightStyle, kant op waar hij kijkt
	DOWN,        # fighter, tijd, of hij al lag
}

const DIR := "user://replays"
const FORMAT := 1              # ophogen als oude opnames niet meer af te spelen zijn
# Zoveel opnames blijven er bewaard. De fight club telt apart, anders verdringt die de grote gevechten.
const MAX_PER_CITY := 10       # per spel...
const MAX_FILES := 40          # ...en van alle spellen samen
const MAX_CLUB_PER_CITY := 20
const MAX_CLUB_FILES := 80
const CLUB_MARK := "_club"     # staat achter de naam van een opname uit de fight club
const FRAME_TIME := 0.1        # zo vaak wordt opgeschreven waar iedereen staat
const BYTES := 5               # per personage per keer: x, y en deze vlaggen:
const WALKING := 1
const GUARD := 2
const LEFT := 4
const PRESENT := 8
const IN_BED := 16

var stage := {}                # waar er gevochten werd en door welke bendes, zie Battle._record_stage
var fighters: Array = []       # elk personage zoals het aan het gevecht begon
var furniture: Array = []
var times := PackedFloat32Array()
var places := PackedByteArray()
var events: Array = []         # elk [tijdstip, Event, values]
var clock := 0.0
var _next_frame := 0.0

var length: float:
	get: return times[-1] if not times.is_empty() else 0.0

# ---------- Opnemen ----------

func add(event: Event, values: Array) -> void:
	events.append([clock, event, values])

## Aanroepen voor elk stapje van het gevecht
func advance(units: Array[Unit], delta: float) -> void:
	if clock >= _next_frame:
		_next_frame += FRAME_TIME
		add_frame(units)
	clock += delta

func add_frame(units: Array[Unit]) -> void:
	var start := places.size()
	places.resize(start + fighters.size() * BYTES)   # wie er niet meer is, blijft op 0 staan
	times.append(clock)
	for u in units:
		if not is_instance_valid(u) or not u.is_alive:
			continue
		var at := start + u.number * BYTES
		places.encode_s16(at, clampi(roundi(u.position.x), -32768, 32767))
		places.encode_s16(at + 2, clampi(roundi(u.position.y), -32768, 32767))
		places[at + 4] = PRESENT | (WALKING if u.figure.walking else 0) | (GUARD if u.figure.guard else 0) | (LEFT if u.figure.facing < 0 else 0) \
			| (IN_BED if u.in_bed else 0)

# ---------- Afspelen ----------

func flags_at(frame: int, fighter: int) -> int:
	return places[(frame * fighters.size() + fighter) * BYTES + 4]

func place_at(frame: int, fighter: int) -> Vector2:
	var at := (frame * fighters.size() + fighter) * BYTES
	return Vector2(places.decode_s16(at), places.decode_s16(at + 2))

# ---------- Bestanden ----------

static func _path(id: String) -> String:
	return "%s/%s.replay" % [DIR, id]

static func exists(id: String) -> bool:
	return id != "" and FileAccess.file_exists(_path(id))

## Bewaart de opname bij het spel in deze stad. Geeft de naam terug, of "" als het niet lukte.
func save(city_seed: int, in_club := false) -> String:
	DirAccess.make_dir_recursive_absolute(DIR)
	var id := "%d_%d%s" % [city_seed, int(Time.get_unix_time_from_system() * 1000), CLUB_MARK if in_club else ""]
	var file := FileAccess.open_compressed(_path(id), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return ""
	file.store_var({
		"format": FORMAT, "stage": stage, "fighters": fighters, "furniture": furniture,
		"times": times, "places": places, "events": events,
	})
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		DirAccess.remove_absolute(_path(id))
		return ""
	var same_kind := func(file: String): return file.get_basename().ends_with(CLUB_MARK) == in_club
	_delete_oldest(_names(city_seed).filter(same_kind), MAX_CLUB_PER_CITY if in_club else MAX_PER_CITY)
	_delete_oldest(_names().filter(same_kind), MAX_CLUB_FILES if in_club else MAX_FILES)
	return id

## Geeft null terug als de opname weg is of niet meer af te spelen
static func load_from(id: String) -> BattleRecording:
	if not exists(id):
		return null
	var file := FileAccess.open_compressed(_path(id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return null
	var data: Variant = file.get_var()
	if not data is Dictionary or data.get("format", 0) != FORMAT:
		return null
	var recording := BattleRecording.new()
	for key in ["stage", "fighters", "furniture", "times", "places", "events"]:
		recording.set(key, data[key])
	return recording

## De opnames van een spel, of van alle spellen, de oudste eerst
static func _names(city_seed := -1) -> Array:
	if not DirAccess.dir_exists_absolute(DIR):
		return []
	var names := Array(DirAccess.get_files_at(DIR)).filter(func(file):
		return file.ends_with(".replay") and (city_seed < 0 or file.begins_with("%d_" % city_seed)))
	names.sort_custom(func(a, b): return _made_at(a) < _made_at(b))
	return names

static func _made_at(file: String) -> int:
	return file.get_basename().get_slice("_", 1).to_int()

static func _delete_oldest(names: Array, most: int) -> void:
	for file in names.slice(0, maxi(0, names.size() - most)):
		DirAccess.remove_absolute(DIR.path_join(file))

## Wist alle opnames van een spel dat niet meer bestaat
static func delete_city(city_seed: int) -> void:
	_delete_oldest(_names(city_seed), 0)
