class_name Packs
extends Node

## In de browser zitten grote tekeningen en de muziek niet in het spel zelf, maar in losse pakketjes die pas
## worden opgehaald als ze nodig zijn. Zo start het spel snel. Buiten de browser zit alles er gewoon in.
##
## Welke bestanden in een pakketje gaan, staat in export_presets.cfg bij exclude_filter: die komen niet in
## index.pck. name_of() bepaalt in welk pakketje ze horen, en pwa/make_packs.gd maakt ze. In LIST staat van elk
## pakketje de naam van het bestand. Die verandert mee met de inhoud, dus na een update haalt de browser alleen
## op wat echt anders is, zie pwa/service_worker.js.
##
## Wie zo'n bestand gebruikt, kijkt eerst met is_ready() of het er is. need() wacht erop en laat dat zien.
## Lukt het ophalen niet, dan gaat het spel door: vechters bewegen dan eenvoudiger en een gevecht is in het
## gewone gebouw.

const LIST := "res://packs.json"
const FOLDER := "packs/"          # naast index.html
const SAVED := "/tmp/"            # in het geheugen van de browser
const AT_ONCE := 6                # zoveel pakketjes tegelijk als erop gewacht wordt
const QUIETLY := 2                # en zoveel als het alvast op de achtergrond gebeurt
const TRIES := 3
const PATIENCE := 0.3             # pas na zoveel seconden komt er een laadscherm

static var _list := {}            # pakketje -> naam van het bestand, leeg buiten de browser
static var _loaded := {}
static var _failed := {}
static var _node: Packs = null

signal _arrived

var _wanted: Array[String] = []   # hier wacht iemand op
var _later: Array[String] = []    # dit mag op de achtergrond
var _busy := {}                   # pakketje -> wat de browser moet terugroepen
var _tries := {}

static func _static_init() -> void:
	if OS.has_feature("web") and FileAccess.file_exists(LIST):
		_list = JSON.parse_string(FileAccess.get_file_as_string(LIST))

## In welk pakketje dit bestand hoort
static func name_of(path: String) -> String:
	var parts := path.trim_prefix("res://").get_basename().split("/")
	if parts[1] == "comic":            # gritty/comic, met daarin dezelfde mappen
		return "comic_" + (parts[3] if parts[2] == "gangs" else name_of("gritty/" + "/".join(parts.slice(2)) + ".webp"))
	if path.contains("/styles/"):      # gritty/styles/mafia/3_sumo, met 3.json bij de gewone bewegingen
		return "style_%s_%s" % [parts[2], parts[3] if "_" in parts[3] else parts[3] + "_" + GrittyLook.BASIS]
	if path.contains("/music/"):       # audio/music/mafia_calm, de lagen van een thema blijven samen
		return "music_" + parts[2].get_slice("_", 0)
	return "arena_%s_%s" % [parts[1], parts[2]]   # gritty/cafes/mafia/floor

static func is_ready(pack: String) -> bool:
	return not _list.has(pack) or _loaded.has(pack)

## Haalt deze pakketjes alvast op, zonder dat iemand erop wacht
static func prepare(packs: Array) -> void:
	_ask(packs, false)

## Wacht tot deze pakketjes er zijn, of tot blijkt dat het niet lukt
static func need(packs: Array) -> void:
	var missing := _ask(packs, true)
	if missing.is_empty():
		return
	var screen := WaitScreen.new()
	_node.add_child(screen)
	while true:
		var left := missing.filter(func(pack): return not is_ready(pack) and not _failed.has(pack))
		screen.part = 1.0 - float(left.size()) / missing.size()
		if left.is_empty():
			break
		await _node._arrived
	screen.queue_free()

## Zet in de rij wat er nog niet is, en geeft dat terug
static func _ask(packs: Array, hurry: bool) -> Array[String]:
	var missing: Array[String] = []
	for pack: String in packs:
		if not is_ready(pack) and pack not in missing:
			missing.append(pack)
	if missing.is_empty():
		return missing
	if _node == null:
		_node = Packs.new()
		_node.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_node)
	for pack in missing:
		if hurry:
			_failed.erase(pack)   # misschien is er nu wel internet
		if _node._busy.has(pack) or _failed.has(pack):
			continue
		if hurry:
			_node._later.erase(pack)
			if pack not in _node._wanted:
				_node._wanted.append(pack)
		elif pack not in _node._wanted and pack not in _node._later:
			_node._later.append(pack)
	_node._fetch_next()
	return missing

func _fetch_next() -> void:
	while not _wanted.is_empty() and _busy.size() < AT_ONCE:
		_fetch(_wanted.pop_front())
	while _wanted.is_empty() and not _later.is_empty() and _busy.size() < QUIETLY:
		_fetch(_later.pop_front())

func _fetch(pack: String) -> void:
	var done := JavaScriptBridge.create_callback(func(args): _on_fetched.call_deferred(pack, args[0]))
	_busy[pack] = done
	JavaScriptBridge.get_interface("window").fetchPack(FOLDER + _list[pack], done)

func _on_fetched(pack: String, buffer: Variant) -> void:
	_busy.erase(pack)
	if buffer != null and _open(pack, JavaScriptBridge.js_buffer_to_packed_byte_array(buffer)):
		_loaded[pack] = true
	else:
		_tries[pack] = _tries.get(pack, 0) + 1
		if _tries[pack] < TRIES:
			_wanted.append(pack)
		else:
			_tries.erase(pack)
			_failed[pack] = true
			push_warning("Could not load " + pack)
	_fetch_next()
	_arrived.emit()

static func _open(pack: String, bytes: PackedByteArray) -> bool:
	var path := SAVED + pack + ".pck"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(bytes)
	file.close()
	return ProjectSettings.load_resource_pack(path, false)

## Een laadscherm over alles heen, dat pas verschijnt als het wachten echt even duurt
class WaitScreen extends CanvasLayer:
	var part := 0.0:
		set(value):
			part = value
			_bar.queue_redraw()
	var _bar := Control.new()

	func _init() -> void:
		layer = 100

	func _ready() -> void:
		var cover := ColorRect.new()   # hier kun je intussen niet doorheen tikken
		cover.color = Color.TRANSPARENT
		cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(cover)
		_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.hide()
		_bar.draw.connect(_draw_bar)
		add_child(_bar)
		var tween := create_tween().set_ignore_time_scale()
		tween.tween_interval(PATIENCE)
		tween.tween_callback(func():
			cover.color = Color(MenuTheme.BACK, 0.92)
			_bar.show())

	func _draw_bar() -> void:
		var middle := _bar.size / 2
		_bar.draw_string(TitleLogo.FONT, Vector2(0, middle.y - 30), "Loading fight...", HORIZONTAL_ALIGNMENT_CENTER, _bar.size.x, 44, MenuTheme.GOLD)
		var area := Rect2(middle - Vector2(260, 0), Vector2(520, 16))
		_bar.draw_rect(area, MenuTheme.FIELD)
		_bar.draw_rect(Rect2(area.position, Vector2(area.size.x * part, area.size.y)), MenuTheme.GOLD)
		_bar.draw_rect(area, Color("e3202b"), false, 2)
