extends Node2D
class_name Battle

## Gevecht tussen twee bendes. De kaart maakt dit gevecht aan, wacht op
## battle_finished en verwerkt dan zelf de uitslag. Het gevecht ruimt zichzelf op.

## attacker_remaining en defender_remaining zijn de levenspunten van de overlevenden
signal battle_finished(winner: Gang, attacker_remaining: Array[int], defender_remaining: Array[int])

var attacker_gang: Gang
var defender_gang: Gang
var attacker_units: Array[Node2D] = []
var defender_units: Array[Node2D] = []
var _finished := false
var _title: Label

var unit_scene = preload("res://Unit.tscn")

func start_battle(attacker: Gang, defender: Gang, attacker_hp: Array[int], defender_hp: Array[int]) -> void:
	attacker_gang = attacker
	defender_gang = defender

	var screen := get_viewport_rect().size

	# Donkere achtergrond over het hele scherm
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.1)
	bg.size = screen
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_title = Label.new()
	_title.text = attacker.gang_name + "  vs  " + defender.gang_name
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(screen.x, 60)
	_title.position = Vector2(0, 30)
	_title.add_theme_font_size_override("font_size", 36)
	add_child(_title)

	_spawn_side(attacker, attacker_hp, true)
	_spawn_side(defender, defender_hp, false)

	print("Gevecht gestart: ", attacker.gang_name, " vs ", defender.gang_name)

func _spawn_side(gang: Gang, hp_list: Array[int], is_attacker: bool) -> void:
	# Eenheden in kolommen zetten, zodat ze altijd binnen het scherm passen
	var screen := get_viewport_rect().size
	var top := 120.0
	var spacing := 60.0
	var per_column := maxi(1, int((screen.y - top - 60) / spacing))
	for i in range(hp_list.size()):
		var unit = unit_scene.instantiate()
		var column := i / per_column
		var row := i % per_column
		var x := 40.0 + column * 55.0
		if not is_attacker:
			x = screen.x - 80.0 - column * 55.0
		unit.position = Vector2(x, top + row * spacing)
		add_child(unit)               # eerst toevoegen
		unit.setup(gang, is_attacker, hp_list[i]) # daarna setup, met de huidige levenspunten
		if is_attacker:
			attacker_units.append(unit)
		else:
			defender_units.append(unit)

func _process(_delta: float) -> void:
	if _finished:
		return
	# Check of er nog units leven
	attacker_units = attacker_units.filter(func(u): return is_instance_valid(u) and u.health > 0)
	defender_units = defender_units.filter(func(u): return is_instance_valid(u) and u.health > 0)

	if attacker_units.is_empty() or defender_units.is_empty():
		_end_battle()

func _end_battle() -> void:
	_finished = true   # zorgt dat het einde maar één keer gebeurt
	var winner = attacker_gang if not attacker_units.is_empty() else defender_gang
	var att_rem: Array[int] = []
	for u in attacker_units:
		att_rem.append(u.health)
	var def_rem: Array[int] = []
	for u in defender_units:
		def_rem.append(u.health)

	print("Winnaar: ", winner.gang_name)
	_title.text = "Winnaar: " + winner.gang_name

	# Overgebleven eenheden laten stoppen met vechten
	for u in attacker_units + defender_units:
		u.set_process(false)

	await get_tree().create_timer(1.5).timeout
	battle_finished.emit(winner, att_rem, def_rem)
	queue_free()
