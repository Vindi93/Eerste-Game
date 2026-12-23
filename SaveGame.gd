class_name SaveGame
extends RefCounted

## Bewaart spellen als losse bestanden in user://saves. In de webversie is dat de
## opslag van de browser, die blijft bestaan na het sluiten en na een update.

const SAVE_DIR := "user://saves"
const VERSION := 7   # ophogen als oude opgeslagen spellen omgezet moeten worden
# Versie 1: troepen waren alleen levenspunten. Versie 2: troepen zijn personages.
# Versie 3: elke bende heeft een Don.
# Versie 4: de kaart is een stad met gebouwen.
# Versie 5: alleen een Capo of Underboss volgt de Don op, dus elke bende heeft er minstens één.
# Versie 6: de stad heeft een haven en een casino. Nieuwe steden hebben ook water en bruggen.
# MapController zet oudere versies om bij het laden.

static func _path(id: int) -> String:
	return "%s/spel_%d.json" % [SAVE_DIR, id]

static func _files() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		return PackedStringArray()   # er is nog nooit iets opgeslagen
	return DirAccess.get_files_at(SAVE_DIR)

## Alle opgeslagen spellen, het nieuwste eerst
static func list_saves() -> Array[Dictionary]:
	var saves: Array[Dictionary] = []
	for file in _files():
		if file.begins_with("spel_") and file.ends_with(".json"):
			var data := load_save(file.trim_prefix("spel_").trim_suffix(".json").to_int())
			if not data.is_empty():
				saves.append(data)
	saves.sort_custom(func(a, b): return a.saved_at > b.saved_at)
	return saves

## Eerste vrije nummer na het hoogste bestaande nummer. Kijkt naar de bestandsnamen,
## zodat ook een onleesbaar bestand nooit wordt overschreven.
static func next_id() -> int:
	var highest := 0
	for file in _files():
		highest = maxi(highest, file.trim_prefix("spel_").to_int())
	return highest + 1

static func write_save(id: int, data: Dictionary) -> bool:
	data["version"] = VERSION
	data["id"] = id
	data["saved_at"] = Time.get_unix_time_from_system()
	var now := Time.get_datetime_dict_from_system()
	data["saved_text"] = "%02d-%02d-%d %02d:%02d" % [now.day, now.month, now.year, now.hour, now.minute]

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	# Eerst apart wegschrijven, zodat een mislukte poging het oude spel niet beschadigt
	var temp := _path(id) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(JSON.stringify(data))
	file.close()
	return ok and DirAccess.rename_absolute(temp, _path(id)) == OK

## Geeft een lege Dictionary terug als het bestand ontbreekt of onleesbaar is
static func load_save(id: int) -> Dictionary:
	if not FileAccess.file_exists(_path(id)):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path(id))) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if int(data.get("version", 0)) not in range(1, VERSION + 1) or not data.has_all(["id", "saved_at", "saved_text", "turn", "grid_width", "grid_height", "gangs", "nodes"]):
		return {}
	return data

static func delete_save(id: int) -> void:
	DirAccess.remove_absolute(_path(id))
