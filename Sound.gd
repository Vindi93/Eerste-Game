class_name Sound
extends Node

## Alle muziek en geluidseffecten. Gebruik overal Sound.play("punch"), Sound.music("menu") en
## Sound.ambience("crowd"), de speler hiervoor maakt zichzelf aan. Zonder scherm (--headless) blijft
## alles stil, zodat testpotjes er niet trager van worden.
##
## De bestanden in audio/ komen uit audio/source/make_audio.py, zie audio/README.md.

const SETTINGS_PATH := "user://settings.cfg"
const STEPS := 10              # het volume gaat van 0 (uit) tot dit getal
const FADE_TIME := 0.8         # seconden waarin de muziek overgaat
const SILENT := -60.0

# files = hoeveel varianten er zijn, db = hoe hard, group = zie GROUPS
# gap = zoveel seconden zit er minstens tussen twee keer hetzelfde geluid, op 4x bijna twee keer zo lang
# vary = zoveel hoger of lager kan het klinken, chance = kans dat het klinkt (standaard altijd)
const INFO := {
	"punch": {"files": 4, "db": -7, "group": "hits", "gap": 0.08, "vary": 0.12},
	"club": {"files": 2, "db": -7, "group": "hits", "gap": 0.1, "vary": 0.1},
	"blade": {"files": 2, "db": -8, "group": "hits", "gap": 0.1, "vary": 0.1},
	"metal": {"files": 2, "db": -8, "group": "hits", "gap": 0.15, "vary": 0.08},
	"glass": {"files": 2, "db": -8, "group": "hits", "gap": 0.15, "vary": 0.1},
	"smash": {"files": 1, "db": -6, "group": "hits", "gap": 0.2, "vary": 0.12},
	"swing": {"files": 2, "db": -12, "group": "air", "gap": 0.15, "vary": 0.12},
	"throw": {"files": 1, "db": -10, "group": "air", "gap": 0.2, "vary": 0.1},
	"grunt": {"files": 4, "db": -11, "group": "voices", "gap": 0.35, "vary": 0.1, "chance": 0.3},
	"shout": {"files": 4, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.1},
	# De eigen kreten van elke gang, en hoe ze met de hele groep binnenvallen
	"shout_mafia": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_mafia": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_yakuza": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_yakuza": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_hooligans": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_hooligans": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_skinheads": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_skinheads": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_bikers": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_bikers": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_irish": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_irish": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_miami": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_miami": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"shout_cartels": {"files": 3, "db": -10, "group": "voices", "gap": 0.5, "vary": 0.08},
	"cry_cartels": {"files": 1, "db": -8, "group": "news", "gap": 1.0, "vary": 0.03},
	"fall": {"files": 2, "db": -4, "group": "falls", "gap": 0.2, "vary": 0.08},
	"groan": {"files": 2, "db": -9, "group": "falls", "gap": 0.3, "vary": 0.12},
	"door": {"files": 1, "db": -5, "group": "news", "gap": 1.0},
	"bell": {"files": 1, "db": -8, "group": "news", "gap": 1.0},
	"bell_end": {"files": 1, "db": -8, "group": "news", "gap": 1.0},
	"cheer": {"files": 2, "db": -9, "group": "crowd", "gap": 1.2, "vary": 0.05},
	"ooh": {"files": 2, "db": -10, "group": "crowd", "gap": 1.2, "vary": 0.05},
	"click": {"files": 1, "db": -8, "group": "buttons", "gap": 0.05},
	"tap": {"files": 1, "db": -6, "group": "buttons", "gap": 0.05},
	"step": {"files": 1, "db": -5, "group": "news", "gap": 0.3, "vary": 0.08},
	"buy": {"files": 1, "db": -9, "group": "news", "gap": 0.1},
	"coins": {"files": 1, "db": -10, "group": "news", "gap": 0.5},
	"level": {"files": 1, "db": -11, "group": "news", "gap": 0.6},   # alleen nog in oude opnames
	"promote": {"files": 1, "db": -9, "group": "news", "gap": 0.3},
	"turn": {"files": 1, "db": -8, "group": "news", "gap": 0.5},
	"news": {"files": 1, "db": -9, "group": "news", "gap": 0.5},
	"win": {"files": 1, "db": -6, "group": "news", "gap": 8.0},   # niet nog eens als dit gevecht ook het spel besliste
	"lose": {"files": 1, "db": -6, "group": "news", "gap": 8.0},
}

# Zoveel geluiden van een groep klinken hoogstens tegelijk. Zo blijft een gevecht met 40 mensen op
# 4x verstaanbaar: wat er niet meer bij past, wordt overgeslagen.
const GROUPS := {"hits": 3, "air": 1, "voices": 2, "falls": 2, "crowd": 2, "buttons": 2, "news": 3}
const CROWDED := -2.0          # zoveel db zachter per geluid van dezelfde groep dat al klinkt

const MUSIC := {"menu": -6.0, "city": -8.0, "fight": -7.0, "cage": -8.0,
	"mafia": -3.0, "yakuza": -3.0, "hooligans": -3.0, "skinheads": -3.0, "bikers": -3.0, "irish": -3.0, "miami": -3.0, "cartels": -3.0}
# Het thema van een gang heeft drie lagen die tegelijk lopen, zie make_gangs.py. Op de kaart klinkt alleen de
# eerste, in een gevecht ook de tweede, en hoe spannender het wordt hoe harder de derde.
const LAYERS := ["calm", "fight", "hot"]
const LAYER_TIME := 1.5        # seconden waarin een laag helemaal opkomt of wegsterft
const AMBIENCE := {"crowd": -13.0}

# Hoe een klap of worp met dit wapen of voorwerp klinkt. Wat hier niet staat, klinkt als hout.
const OBJECTS := {
	"": "punch", "knuckles": "punch", "basketball": "punch", "knife": "blade", "machete": "blade", "katana": "blade",
	"sharp_stick": "blade", "broken_bottle": "blade", "glass": "glass", "plant": "glass",
	"bottle": "glass", "vase": "glass", "medicine": "glass", "plate": "metal", "barbell": "metal",
	"wrench": "metal", "crowbar": "metal", "iron_bar": "metal", "shovel": "metal", "pipe": "metal", "trash_can": "metal", "drip_stand": "metal", "can": "metal", "chips": "coins",
	"football": "punch", "tyre": "punch", "coconut": "punch", "shuriken": "blade", "sake": "glass", "jug": "glass", "clay_pot": "glass",
	"candelabra": "metal", "chain": "metal", "cymbal": "metal", "mic_stand": "metal",
}

static var music_volume := 7
static var effects_volume := 8
static var muted := false
static var skipping := false     # er wordt een gevecht uitgerekend dat niemand ziet of hoort
static var _settings_loaded := false

static var _node: Sound = null
static var _wanted_music := ""
static var _wanted_ambience := ""
static var _city_gang := ""      # van wie het thema op de kaart klinkt
static var _is_fight := false
static var _heat := 0.0          # hoe spannend het gevecht is, van 0 tot 1

var _streams := {}             # bestandsnaam -> geluid
var _voices := {}              # groep -> spelers
var _busy_until := {}          # speler -> tijdstip waarop hij klaar is
var _last_played := {}         # geluid -> tijdstip
var _last_file := {}           # geluid -> laatst gekozen variant
var _loops: Array[Loop] = []   # muziek en achtergrond die nu klinken of wegsterven
var _positions := {}           # waar elk muziekstuk de vorige keer was gebleven

## Een stuk dat blijft rondlopen en in of uit kan faden
class Loop:
	var name: String
	var player: AudioStreamPlayer
	var db: float
	var level := 0.0           # 0 = stil, 1 = op volle sterkte
	var stopping := false
	var started: float         # tijdstip waarop het stuk aan het begin stond
	var layers: AudioStreamSynchronized = null   # alleen bij het thema van een gang
	var levels := [1.0, 0.0, 0.0]                # hoe hard elke laag nu klinkt

# ---------- Vanuit het spel ----------

## Speelt een effect uit INFO. pitch maakt het hoger of lager, zoals bij stemmen.
static func play(sound: String, pitch := 1.0) -> void:
	if _node and _node.is_inside_tree() and not skipping:
		_node._play(sound, pitch)

## De klap van een wapen of voorwerp, "" is een vuist
static func hit(object: String) -> void:
	play(OBJECTS.get(object, "club"))

## Laat dit muziekstuk uit MUSIC horen, "" is stilte. Wat er nu speelt, sterft weg.
static func music(track: String) -> void:
	_wanted_music = track
	_wake_up()

## Het thema van de gang van de speler, voor op de kaart. Zonder gang die van de vorige keer.
## Spellen van voor de gangtypes hebben geen thema, die houden de gewone muziek.
static func city(gang_type := _city_gang) -> void:
	_city_gang = gang_type
	_is_fight = false
	music(gang_type if gang_type in GangType.INFO else "city")

## Het thema van deze gang voor een gevecht
static func fight(gang_type: String) -> void:
	_is_fight = true
	_heat = 0.0
	music(gang_type if gang_type in GangType.INFO else "fight")

## Hoe spannend het gevecht nu is, van 0 tot 1
static func set_heat(heat: float) -> void:
	_heat = clampf(heat, 0, 1)

## De kreet van deze gang, zie INFO
static func shout_of(gang_type: String) -> String:
	return "shout_" + gang_type if gang_type in GangType.INFO else "shout"

## Een groep van deze gang roept samen
static func war_cry(gang_type: String) -> void:
	if gang_type in GangType.INFO:
		play("cry_" + gang_type)

## Achtergrondgeluid dat blijft doorgaan, "" is stilte
static func ambience(track: String) -> void:
	_wanted_ambience = track
	_wake_up()

## Haalt het volume van de vorige keer op, als dat nog niet was gebeurd
static func load_settings() -> void:
	if _settings_loaded:
		return
	_settings_loaded = true
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		music_volume = clampi(int(config.get_value("sound", "music", music_volume)), 0, STEPS)
		effects_volume = clampi(int(config.get_value("sound", "effects", effects_volume)), 0, STEPS)
		muted = bool(config.get_value("sound", "muted", muted))

static func set_volumes(new_music: int, new_effects: int, is_muted: bool) -> void:
	music_volume = clampi(new_music, 0, STEPS)
	effects_volume = clampi(new_effects, 0, STEPS)
	muted = is_muted
	_apply_volumes()
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)   # de andere instellingen in dit bestand blijven staan
	config.set_value("sound", "music", music_volume)
	config.set_value("sound", "effects", effects_volume)
	config.set_value("sound", "muted", muted)
	config.save(SETTINGS_PATH)

# ---------- Opbouw ----------

static func _wake_up() -> void:
	if _node:
		_node._update_loops()
	elif DisplayServer.get_name() != "headless":
		_node = Sound.new()
		# Zo gaat het toevoegen ook goed als er net een scherm wordt opgebouwd
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_node)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	load_settings()
	_apply_volumes()

	for group in GROUPS:
		_voices[group] = []
		for i in range(GROUPS[group]):
			_voices[group].append(_make_player("Effects"))
	for sound in INFO:
		for i in range(INFO[sound].files):
			var file := "%s_%d" % [sound, i + 1]
			_streams[file] = load("res://audio/sfx/%s.ogg" % file)

	# Elke knop in het spel klikt, ook de knoppen die er later bij komen
	get_tree().node_added.connect(_on_node_added)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_on_node_added(button)
	_update_loops()

func _make_player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed):
		node.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	_play("click", 1.0)

static func _apply_volumes() -> void:
	for entry in [["Music", music_volume], ["Effects", effects_volume]]:
		var bus := AudioServer.get_bus_index(entry[0])
		if bus < 0:
			continue
		AudioServer.set_bus_mute(bus, muted or entry[1] == 0)
		# Het oor hoort verschillen niet gelijkmatig, met deze macht voelt elke stap even groot
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.001, pow(float(entry[1]) / STEPS, 1.6))))

## Klok die niet versnelt met het gevecht, in seconden
static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

# ---------- Effecten ----------

func _play(sound: String, pitch: float) -> void:
	if muted or effects_volume == 0:
		return
	var info: Dictionary = INFO[sound]
	var now := _now()
	# In een versneld gevecht gebeurt er meer per seconde, dan valt er ook meer weg
	var gap: float = info.gap * (0.75 + 0.25 * Engine.time_scale)
	if now - _last_played.get(sound, -INF) < gap or randf() >= info.get("chance", 1.0):
		return
	var free: AudioStreamPlayer = null
	var busy := 0
	for player in _voices[info.group]:
		if _busy_until.get(player, 0.0) > now:
			busy += 1
		elif free == null:
			free = player
	if free == null:
		return
	_last_played[sound] = now

	# Nooit twee keer achter elkaar precies dezelfde variant
	var file := randi_range(1, info.files)
	if file == _last_file.get(sound, 0):
		file = file % info.files + 1
	_last_file[sound] = file
	var vary: float = info.get("vary", 0.0)
	free.stream = _streams["%s_%d" % [sound, file]]
	free.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	free.volume_db = info.db + CROWDED * busy
	free.play()
	_busy_until[free] = now + free.stream.get_length() / free.pitch_scale

# ---------- Muziek ----------

func _update_loops() -> void:
	if not is_inside_tree():
		return   # _ready() doet het straks alsnog
	_switch(MUSIC, _wanted_music, "music", "Music")
	_switch(AMBIENCE, _wanted_ambience, "sfx", "Effects")

## Start het gewenste stuk uit deze lijst en laat de andere wegsterven
func _switch(tracks: Dictionary, wanted: String, folder: String, bus: String) -> void:
	var found := wanted == ""
	for l in _loops:
		if tracks.has(l.name):
			l.stopping = l.name != wanted
			found = found or l.name == wanted
	if found:
		return
	var new_loop := Loop.new()
	new_loop.name = wanted
	new_loop.db = tracks[wanted]
	new_loop.player = _make_player(bus)
	if not _streams.has(wanted):
		_streams[wanted] = _load_theme(wanted) if wanted in GangType.INFO else _load_loop(folder, wanted)
	new_loop.player.stream = _streams[wanted]
	if wanted in GangType.INFO:
		new_loop.layers = _streams[wanted]
		# In een browser kunnen lagen alleen zo, want een los sample heeft er geen
		new_loop.player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		new_loop.levels = _wanted_levels()
		_set_layers(new_loop)
	new_loop.player.volume_db = SILENT
	# Verder waar het stuk was gebleven, anders hoor je bij korte gevechten steeds hetzelfde begin
	var from: float = _positions.get(wanted, 0.0)
	new_loop.player.play(from)
	new_loop.started = _now() - from
	_loops.append(new_loop)

func _load_loop(folder: String, file: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load("res://audio/%s/%s.ogg" % [folder, file])
	stream.loop = true
	return stream

func _load_theme(gang_type: String) -> AudioStreamSynchronized:
	var theme := AudioStreamSynchronized.new()
	theme.stream_count = LAYERS.size()
	for i in range(LAYERS.size()):
		theme.set_sync_stream(i, _load_loop("music", "%s_%s" % [gang_type, LAYERS[i]]))
	return theme

static func _wanted_levels() -> Array:
	return [1.0, 1.0, _heat] if _is_fight else [1.0, 0.0, 0.0]

static func _set_layers(l: Loop) -> void:
	for i in range(LAYERS.size()):
		l.layers.set_sync_stream_volume(i, maxf(SILENT, linear_to_db(maxf(0.001, l.levels[i]))))

## Laat de lagen langzaam naar de gewenste sterkte gaan
func _blend(l: Loop, step: float) -> void:
	var wanted := _wanted_levels()
	if l.levels == wanted:
		return
	for i in range(LAYERS.size()):
		l.levels[i] = move_toward(l.levels[i], wanted[i], step)
	_set_layers(l)

func _process(_delta: float) -> void:
	# Eigen klok, want delta loopt mee met de snelheid van het gevecht
	var step := minf(_delta / Engine.time_scale, 0.1) / FADE_TIME
	for l in _loops.duplicate():
		if l.layers and not l.stopping:
			_blend(l, step * FADE_TIME / LAYER_TIME)
		if not l.stopping and l.level >= 1.0:
			continue
		l.level = clampf(l.level + (-step if l.stopping else step), 0, 1)
		l.player.volume_db = maxf(SILENT, l.db + linear_to_db(maxf(0.001, l.level)))
		if l.stopping and l.level <= 0:
			_positions[l.name] = fposmod(_now() - l.started, l.player.stream.get_length())
			l.player.stop()
			l.player.queue_free()
			_loops.erase(l)
