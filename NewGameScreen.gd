class_name NewGameScreen
extends ListScreen

## Een nieuw spel instellen: met welke gang je speelt en hoe groot de stad is. Alle losse instellingen
## staan onder Advanced.

signal start_pressed
signal gang_changed(type: String)

const SETTINGS_PATH := "user://settings.cfg"
const MAP_SIZES := 2   # maak dit hoger om de bewaarde kaartgrootte één keer door de nieuwe te vervangen
const FACE := Vector2(78, 84)
# Naam, laagste, hoogste en gewone waarde. Onder deze namen worden de keuzes bewaard en aan de kaart doorgegeven.
const VALUES := {
	"ai_count": ["Rival gangs", 1, 7, 2],
	"grid_width": ["Map width", 6, 22, 10],
	"grid_height": ["Map height", 6, 22, 8],
	"start_troops": ["Starting troops", 3, 30, 10],
	"villa_troops": ["New troops per turn", 0, 5, 1],
}
const CITIES := {"Small": 3, "Normal": 5, "Big": 8}   # met zoveel gangs, jij meegeteld

var values := {}
var gang_type := GangType.MAFIA
var _before_drag := {}   # de stand van alles toen je een schuif vastpakte
var _sliders := {}       # naam -> de regel met de schuif
var _poster: GangPoster
var _faces := HBoxContainer.new()
var _cities := HBoxContainer.new()
var _advanced := VBoxContainer.new()

func _init(screen: Vector2, on_close: Callable) -> void:
	super("New game", Figure.GOLD, screen, on_close)
	for key in VALUES:
		values[key] = VALUES[key][3]
	_load_settings()
	_poster = GangPoster.new(clampf(screen.y - 760, 480, 560))
	_poster.turned.connect(_turn_gang)
	list.add_child(_poster)
	_faces.add_theme_constant_override("separation", 8)
	list.add_child(_faces)
	add_section("City")
	_cities.add_theme_constant_override("separation", 12)
	list.add_child(_cities)
	_add_advanced()
	add_main_button("Start game", start_pressed.emit)
	_show_gang()
	_show_values()

# ---------- Gang ----------

func _turn_gang(by: int) -> void:
	var types := GangType.INFO.keys()
	_choose_gang(types[posmod(types.find(gang_type) + by, types.size())])

func _choose_gang(type: String) -> void:
	gang_type = type
	save_settings()
	_show_gang()
	gang_changed.emit(type)

func _show_gang() -> void:
	_poster.show_gang(gang_type)
	for child in _faces.get_children():
		_faces.remove_child(child)
		child.queue_free()
	for type: String in GangType.INFO:
		var face := make_cover(_choose_gang.bind(type))
		face.custom_minimum_size = Vector2(0, FACE.y)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var chosen := type == gang_type
		face.draw.connect(func():
			var width := minf(face.size.x, FACE.x)
			var area := Rect2((face.size.x - width) / 2, 0, width, FACE.y)
			Mugshot.draw(face, type, GangDesign.of(type).dons()[0].id, area, GangType.INFO[type].color)
			if not chosen:
				face.draw_rect(area, Color(MenuTheme.BACK, 0.4))
			face.draw_style_box(MenuTheme.box(Color.TRANSPARENT, MenuTheme.GOLD if chosen else MenuTheme.INK, 4 if chosen else 2), area))
		_faces.add_child(face)

# ---------- Stad ----------

func _add_advanced() -> void:
	var panel := make_panel(MenuTheme.EDGE)
	list.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var link := MarginContainer.new()
	box.add_child(link)
	link.add_child(make_link("Advanced", "Map size, troops, style", _toggle_advanced.bind(link), "down"))
	_advanced.visible = false
	box.add_child(_advanced)
	for key in VALUES:
		var line := add_slider(_advanced, VALUES[key][0], VALUES[key][1], VALUES[key][2], values[key], _on_value_changed.bind(key), 210)
		line.slider.drag_started.connect(func(): _before_drag = values.duplicate())
		line.slider.drag_ended.connect(func(_changed): _before_drag.clear())
		_sliders[key] = line
	add_styles(_advanced)

func _toggle_advanced(link: Container) -> void:
	_advanced.visible = not _advanced.visible
	link.get_child(0).queue_free()
	link.add_child(make_link("Advanced", "Map size, troops, style", _toggle_advanced.bind(link), "up" if _advanced.visible else "down"))
	if _advanced.visible:
		scroll_to(100000)

func _on_value_changed(value: int, key: String) -> void:
	values[key] = value
	if key == "ai_count":
		_make_room()
	elif key in ["grid_width", "grid_height"]:
		_limit_gangs()
	save_settings()
	_show_values()

func _choose_city(gangs: int) -> void:
	values.ai_count = gangs - 1
	_make_room()
	save_settings()
	_show_values()

## Geeft de kaart de grootte die past bij het aantal gangs. Daarna kun je haar nog zelf veranderen.
func _make_room() -> void:
	var good := CityPlan.good_size(values.ai_count + 1, size)
	values.grid_width = good.x
	values.grid_height = good.y

## Laat gangs weg die niet meer passen als je de kaart kleiner maakt
func _limit_gangs() -> void:
	values.ai_count = mini(_before_drag.get("ai_count", values.ai_count), CityPlan.max_gangs(values.grid_width, values.grid_height) - 1)

func _show_values() -> void:
	for key in _sliders:
		_sliders[key].show_value(values[key])
	for child in _cities.get_children():
		_cities.remove_child(child)
		child.queue_free()
	var here := Vector2i(values.grid_width, values.grid_height)
	for city in CITIES:
		var gangs: int = CITIES[city]
		var button := make_button("%s\n%d gangs" % [city, gangs], _choose_city.bind(gangs))
		style_choice(button, values.ai_count + 1 == gangs and here == CityPlan.good_size(gangs, size))
		button.custom_minimum_size.y = 84
		_cities.add_child(button)

# ---------- Bewaren ----------

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		_make_room()
		return   # nog nooit iets ingesteld: de standaardwaarden gelden
	for key in VALUES:
		values[key] = clampi(int(config.get_value("game", key, values[key])), VALUES[key][1], VALUES[key][2])
	if not config.has_section_key("game", "ai_count") or config.get_value("game", "map_sizes", 1) < MAP_SIZES:
		_make_room()   # deze grootte is nog gekozen toen kleine kaarten normaal waren
	gang_type = saved_gang()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # het geluid staat in hetzelfde bestand en blijft staan
	for key in values:
		config.set_value("game", key, values[key])
	config.set_value("game", "gang_type", gang_type)
	config.set_value("game", "map_sizes", MAP_SIZES)
	config.save(SETTINGS_PATH)

## De gang waar de speler de vorige keer mee begon
static func saved_gang() -> String:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	var type: String = config.get_value("game", "gang_type", GangType.MAFIA)
	return type if GangType.INFO.has(type) else GangType.MAFIA
