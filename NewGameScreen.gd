class_name NewGameScreen
extends ListScreen

## Een nieuw spel instellen: links met welke gang je speelt, in het midden wie dat zijn, en rechts hoe
## groot de stad is.

signal start_pressed
signal gang_changed(type: String)

const SETTINGS_PATH := "user://settings.cfg"
const MAP_SIZES := 2   # maak dit hoger om de bewaarde kaartgrootte één keer door de nieuwe te vervangen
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
var _tiles := {}         # gang -> haar vakje
var _cities := HBoxContainer.new()

func _init(screen: Vector2, on_close: Callable) -> void:
	super("New game", Figure.GOLD, screen, on_close)
	for key in VALUES:
		values[key] = VALUES[key][3]
	_load_settings()
	split([600, 1.3, 1])
	add_section("Choose your gang")
	start_grid(2)
	var rows := ceili(GangType.INFO.size() / 2.0)
	var height := maxf(200, (size.y - TopBar.HEIGHT - 100) / rows - 12)   # zo is de kolom vol
	for type: String in GangType.INFO:
		var tile := GangTile.new(type, don_of(type), GangType.INFO[type].color, height)
		tile.animate()
		tile.add_title(GangType.nickname(type), 27, MenuTheme.CREAM)
		var cover := make_cover(_choose_gang.bind(type))
		cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		tile.add_child(cover)
		put(tile)
		_tiles[type] = tile
	use_column(1)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_poster = GangPoster.new()
	_poster.turned.connect(_turn_gang)
	list.add_child(_poster)
	use_column(2)
	add_section("City")
	_cities.add_theme_constant_override("separation", 12)
	list.add_child(_cities)
	_add_values()
	add_styles(add_box("Look"))
	add_main_button("Start game", start_pressed.emit).custom_minimum_size.y = 116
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
	for type in _tiles:
		_tiles[type].show_chosen(type == gang_type)

# ---------- Stad ----------

func _add_values() -> void:
	var box := add_box("Fine-tune")
	for key in VALUES:
		var line := add_slider(box, VALUES[key][0], VALUES[key][1], VALUES[key][2], values[key], _on_value_changed.bind(key), 210)
		line.slider.drag_started.connect(func(): _before_drag = values.duplicate())
		line.slider.drag_ended.connect(func(_changed): _before_drag.clear())
		_sliders[key] = line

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
