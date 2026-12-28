class_name SaveGame
extends RefCounted

## Bewaart spellen als losse bestanden in user://saves. In de webversie is dat de
## opslag van de browser, die blijft bestaan na het sluiten en na een update.

const SAVE_DIR := "user://saves"
const AUTOSAVE_DIR := "user://autosaves"   # apart, zodat autosave nooit een eigen opgeslagen spel overschrijft
const MAX_NAME := 24   # zoveel letters mag de naam van een opgeslagen spel hebben
const MAX_AUTOSAVES := 5   # van zoveel spellen blijft de autosave bewaard
const SETTINGS_PATH := "user://settings.cfg"
const VERSION := 7   # ophogen als oude opgeslagen spellen omgezet moeten worden
# Versie 1: troepen waren alleen levenspunten. Versie 2: troepen zijn personages.
# Versie 3: elke bende heeft een Don.
# Versie 4: de kaart is een stad met gebouwen.
# Versie 5: alleen een Capo of Underboss volgt de Don op, dus elke bende heeft er minstens één.
# Versie 6: de stad heeft een haven en een casino. Nieuwe steden hebben ook water en bruggen.
# MapController zet oudere versies om bij het laden.

static func _path(id: int) -> String:
	return "%s/spel_%d.json" % [SAVE_DIR, id]

static func _autosave_path(city_seed: int) -> String:
	return "%s/auto_%d.json" % [AUTOSAVE_DIR, city_seed]

static func _files(dir: String) -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(dir):
		return PackedStringArray()   # er is nog nooit iets opgeslagen
	return DirAccess.get_files_at(dir)

## Alle opgeslagen spellen en autosaves, het nieuwste eerst. Onder "path" staat het bestand.
static func list_saves() -> Array[Dictionary]:
	var saves := _read_all(SAVE_DIR, "spel_") + _read_all(AUTOSAVE_DIR, "auto_")
	saves.sort_custom(_is_newer)
	return saves

static func _is_newer(a: Dictionary, b: Dictionary) -> bool:
	return a.saved_at > b.saved_at

static func _read_all(dir: String, prefix: String) -> Array[Dictionary]:
	var saves: Array[Dictionary] = []
	for file in _files(dir):
		if file.begins_with(prefix) and file.ends_with(".json"):
			var data := load_file(dir.path_join(file))
			if not data.is_empty():
				saves.append(data)
	saves.sort_custom(_is_newer)
	return saves

## Eerste vrije nummer na het hoogste bestaande nummer. Kijkt naar de bestandsnamen,
## zodat ook een onleesbaar bestand nooit wordt overschreven.
static func next_id() -> int:
	var highest := 0
	for file in _files(SAVE_DIR):
		highest = maxi(highest, file.trim_prefix("spel_").to_int())
	return highest + 1

## name is de eigen naam van de speler, leeg = geen. Een spel dat al onder dit nummer staat wordt
## overschreven, en de opnames van zijn gevechten verdwijnen als er geen ander bestand van is.
static func write_save(id: int, data: Dictionary, name: String) -> bool:
	var old_city := _city_of(load_file(_path(id)))
	data["name"] = name
	if not _write(_path(id), id, data):
		return false
	_forget_city(old_city)
	return true

## Verandert alleen de naam. Het opgeslagen spel zelf en het tijdstip blijven zoals ze waren.
static func rename(id: int, name: String) -> bool:
	var data := load_file(_path(id))
	if data.is_empty():
		return false
	data["name"] = name
	data.erase("path")
	data.erase("is_autosave")
	return _store(_path(id), data)

## De eigen naam van een opgeslagen spel, of leeg
static func name_of(id: int) -> String:
	return str(load_file(_path(id)).get("name", ""))

## Hoe een opgeslagen spel in de menu's heet
static func title(id: int, name: String) -> String:
	return name if name != "" else "Game %d" % id

## Hetzelfde voor een spel uit list_saves. Een autosave heet naar het spel waar hij bij hoort.
static func title_of(data: Dictionary) -> String:
	if not data.is_autosave:
		return title(int(data.id), str(data.get("name", "")))
	var id := id_of(data)
	return "Autosave" if id == 0 else "Autosave of %s" % title(id, name_of(id))

## Elk spel heeft één eigen autosave, herkenbaar aan het begingetal van de stad. id is het
## opgeslagen spel waar het bij hoort, 0 = geen.
static func write_autosave(id: int, data: Dictionary) -> bool:
	var path := _autosave_path(int(data.city_seed))
	var is_new := not FileAccess.file_exists(path)
	if not _write(path, id, data):
		return false
	if is_new:
		for old in _read_all(AUTOSAVE_DIR, "auto_").slice(MAX_AUTOSAVES):
			delete_file(old.path)
	return true

static func _write(path: String, id: int, data: Dictionary) -> bool:
	data["version"] = VERSION
	data["id"] = id
	data["saved_at"] = Time.get_unix_time_from_system()
	var now := Time.get_datetime_dict_from_system()
	data["saved_text"] = "%02d-%02d-%d %02d:%02d" % [now.day, now.month, now.year, now.hour, now.minute]
	return _store(path, data)

static func _store(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	# Eerst apart wegschrijven, zodat een mislukte poging het oude spel niet beschadigt
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(JSON.stringify(data))
	file.close()
	return ok and DirAccess.rename_absolute(temp, path) == OK

## Geeft een lege Dictionary terug als het bestand ontbreekt of onleesbaar is
static func load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if int(data.get("version", 0)) not in range(1, VERSION + 1) or not data.has_all(["id", "saved_at", "saved_text", "turn", "grid_width", "grid_height", "gangs", "nodes"]):
		return {}
	data["path"] = path
	data["is_autosave"] = path.begins_with(AUTOSAVE_DIR)
	return data

## Wist een opgeslagen spel, en de opnames van zijn gevechten als er geen ander bestand van is
static func delete_file(path: String) -> void:
	var city := _city_of(load_file(path))
	DirAccess.remove_absolute(path)
	_forget_city(city)

static func _forget_city(city: int) -> void:
	if city >= 0 and not list_saves().any(func(data): return _city_of(data) == city):
		BattleRecording.delete_city(city)

static func _city_of(data: Dictionary) -> int:
	return int(data.get("city_seed", -1))

## Het nummer van het opgeslagen spel waar deze gegevens bij horen. Een autosave kan verwijzen
## naar een spel dat gewist is, of waarvan het nummer nu van een ander spel is. Dan is het 0.
static func id_of(data: Dictionary) -> int:
	var id := int(data.id)
	if not data.get("is_autosave", false):
		return id
	var original := load_file(_path(id))
	if original.is_empty() or int(original.get("city_seed", id)) != int(data.city_seed):
		return 0
	return id

# ---------- Autosave aan of uit ----------

static func autosave_on() -> bool:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	return bool(config.get_value("game", "autosave", true))

static func set_autosave(on: bool) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen in dit bestand blijven staan
	config.set_value("game", "autosave", on)
	config.save(SETTINGS_PATH)

static func autosave_text() -> String:
	return "Autosave: on" if autosave_on() else "Autosave: off"
