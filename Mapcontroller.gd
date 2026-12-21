extends Node2D
class_name MapController

@export var grid_width: int = 14
@export var grid_height: int = 10
@export var tile_size: int = 48

var nodes: Dictionary = {}
var gangs: Array[Gang] = []
var current_gang_index: int = 0
var current_gang: Gang:
	get: return gangs[current_gang_index] if gangs.size() > 0 else null

var tile_nodes: Dictionary = {}
var selected_pos: Vector2i = Vector2i(-1, -1)
var moved_this_turn: Dictionary = {}   # pos -> hoeveel al verplaatst van deze tegel
var move_ui: PanelContainer
var amount_slider: HSlider
var amount_label: Label
var confirm_button: Button
var _pending_move = {}
var end_turn_button: Button

signal turn_started(gang: Gang)
signal encounter_triggered(attacker: Gang, defender: Gang, position: Vector2i)

func _ready() -> void:
	_create_end_turn_button()
	
	var tree = get_tree()
	
	if tree.has_meta("grid_width"):
		grid_width = tree.get_meta("grid_width")
		print("Grid width gelezen: ", grid_width)
	else:
		print("Geen grid_width meta gevonden, gebruik default")
	
	if tree.has_meta("grid_height"):
		grid_height = tree.get_meta("grid_height")
		print("Grid height gelezen: ", grid_height)
	
	_create_gangs()
	_generate_grid()
	_start_turn()

func _create_end_turn_button() -> void:
	end_turn_button = Button.new()
	end_turn_button.text = "Beurt beëindigen"
	end_turn_button.custom_minimum_size = Vector2(200, 80)
	end_turn_button.position = Vector2(20, 500)  # linksboven, pas aan als je wilt
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	add_child(end_turn_button)
	end_turn_button.visible = false

func _reset_unmoved_troops() -> void:
	for pos in nodes.keys():
		var node: MapNode = nodes[pos]
		if node.owner == current_gang:
			node.unmoved_count = node.troop_count
		else:
			node.unmoved_count = 0

func _on_end_turn_pressed() -> void:
	if current_gang and current_gang.is_player:
		print("Beurt beëindigd via knop")
		_end_turn()

func _create_gangs() -> void:
	var player = Gang.new()
	player.gang_name = "Speler"
	player.color = Color.CYAN
	player.is_player = true
	player.base_position = Vector2i(2, 2)
	gangs.append(player)

	var ai1 = Gang.new()
	ai1.gang_name = "Rivalen"
	ai1.color = Color.RED
	ai1.base_position = Vector2i(grid_width - 3, grid_height - 3)
	gangs.append(ai1)

	var ai2 = Gang.new()
	ai2.gang_name = "Schaduwen"
	ai2.color = Color.PURPLE
	ai2.base_position = Vector2i(grid_width - 3, 2)
	gangs.append(ai2)

func _generate_grid() -> void:
	for x in range(grid_width):
		for y in range(grid_height):
			var pos = Vector2i(x, y)
			var map_node = MapNode.new()
			map_node.position = pos

			if randf() < 0.12:
				map_node.is_crucial = true
				map_node.bonus_type = ["money", "recruits", "weapons"].pick_random()
				map_node.bonus_value = randi_range(5, 20)

			nodes[pos] = map_node

			var tile = ColorRect.new()
			tile.size = Vector2(tile_size - 2, tile_size - 2)
			tile.position = Vector2(x * tile_size, y * tile_size)
			tile.color = Color(0.15, 0.15, 0.2)
			tile.gui_input.connect(_on_tile_input.bind(pos))
			add_child(tile)
			tile_nodes[pos] = tile

	for gang in gangs:
		var base_node = nodes[gang.base_position]
		base_node.owner = gang
		base_node.troop_count = 10
		_update_tile_visual(gang.base_position)



func _on_tile_input(event: InputEvent, pos: Vector2i) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if not current_gang or not current_gang.is_player:
		return

	var node = nodes[pos]

	# Selecteer eigen tegel
	if node.owner == current_gang and node.unmoved_count > 0:
		selected_pos = pos
		_highlight_selection()
		print("Geselecteerd: ", pos, " | Nog verplaatsbaar: ", node.unmoved_count)
		return

	# Verplaatsen
	if selected_pos != Vector2i(-1, -1) and _is_adjacent(selected_pos, pos):
		_ask_and_move(selected_pos, pos)
	elif selected_pos != Vector2i(-1, -1):
		print("Alleen aanliggende tegels!")

func _ask_and_move(from: Vector2i, to: Vector2i) -> void:
	var from_node = nodes[from]
	var available = from_node.unmoved_count   # ← alleen onbewogen
	if available <= 0:
		return

	_pending_move = {"from": from, "to": to, "max": available}
	_show_move_ui(available)

func _show_move_ui(max_amount: int) -> void:
	# Verwijder oude UI als die er al is
	if move_ui:
		move_ui.queue_free()

	# Maak het paneel
	move_ui = PanelContainer.new()
	move_ui.set_anchors_preset(Control.PRESET_CENTER)
	move_ui.position = Vector2(400, 300)  # pas aan naar wens
	move_ui.custom_minimum_size = Vector2(280, 140)
	add_child(move_ui)

	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 10)
	move_ui.add_child(vbox)

	var title = Label.new()
	title.text = "Hoeveel troepen verplaatsen?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	amount_label = Label.new()
	amount_label.text = "1"
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(amount_label)

	amount_slider = HSlider.new()
	amount_slider.min_value = 1
	amount_slider.max_value = max_amount
	amount_slider.value = 1
	amount_slider.step = 1
	amount_slider.custom_minimum_size = Vector2(240, 30)
	amount_slider.value_changed.connect(_on_slider_changed)
	vbox.add_child(amount_slider)

	confirm_button = Button.new()
	confirm_button.text = "Verplaats"
	confirm_button.pressed.connect(_on_confirm_move)
	vbox.add_child(confirm_button)

	# Optioneel: annuleren
	var cancel = Button.new()
	cancel.text = "Annuleren"
	cancel.pressed.connect(_hide_move_ui)
	vbox.add_child(cancel)

func _on_slider_changed(value: float) -> void:
	amount_label.text = str(int(value))

func _on_confirm_move() -> void:
	if _pending_move.is_empty():
		return

	var amount = int(amount_slider.value)
	_move_troops(_pending_move.from, _pending_move.to, amount)
	_hide_move_ui()
	selected_pos = Vector2i(-1, -1)
	_clear_highlight()

func _hide_move_ui() -> void:
	if move_ui:
		move_ui.queue_free()
		move_ui = null
	_pending_move.clear()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		if current_gang and current_gang.is_player:
			print("Beurt beëindigd")
			_end_turn()

func _is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return (a - b).abs().length_squared() == 1

func _move_troops(from: Vector2i, to: Vector2i, amount: int) -> void:
	var from_node = nodes[from]
	var to_node = nodes[to]

	amount = min(amount, from_node.unmoved_count)
	if amount <= 0:
		return

	# Eigen of lege tegel → gewoon verplaatsen
	if to_node.owner == null or to_node.owner == current_gang:
		from_node.troop_count -= amount
		from_node.unmoved_count -= amount

		to_node.owner = current_gang
		to_node.troop_count += amount

		_update_tile_visual(from)
		_update_tile_visual(to)
		print("Verplaatst ", amount, " troepen naar ", to)

	# Vijandige tegel → start gevecht
	else:
		print("Aanval op ", to, " met ", amount, " troepen")
		_start_battle(current_gang, to_node.owner, amount, to_node.troop_count, to)

func _start_battle(attacker: Gang, defender: Gang, attacker_troops: int, defender_troops: int, battle_pos: Vector2i) -> void:
	# Sla data op voor de Battle-scene
	get_tree().set_meta("battle_attacker", attacker)
	get_tree().set_meta("battle_defender", defender)
	get_tree().set_meta("battle_att_count", attacker_troops)
	get_tree().set_meta("battle_def_count", defender_troops)
	get_tree().set_meta("battle_position", battle_pos)

	# Ga naar de battle scene
	get_tree().change_scene_to_file("res://Battle.tscn")

func _highlight_selection() -> void:
	_clear_highlight()
	if selected_pos != Vector2i(-1, -1):
		tile_nodes[selected_pos].modulate = Color(1.4, 1.4, 1.4)

func _clear_highlight() -> void:
	for tile in tile_nodes.values():
		tile.modulate = Color.WHITE

func _update_tile_visual(pos: Vector2i) -> void:
	var tile: ColorRect = tile_nodes[pos]
	var node: MapNode = nodes[pos]

	tile.color = node.owner.color if node.owner else Color(0.15, 0.15, 0.2)
	if node.is_crucial:
		tile.color = tile.color.lightened(0.25)

	var label = tile.get_node_or_null("TroopLabel")
	if not label:
		label = Label.new()
		label.name = "TroopLabel"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		tile.add_child(label)

	if node.owner == current_gang and node.unmoved_count > 0:
		label.text = str(node.troop_count) + " (" + str(node.unmoved_count) + ")"
	elif node.troop_count > 0:
		label.text = str(node.troop_count)
	else:
		label.text = ""
	label.visible = node.troop_count > 0

func _start_turn() -> void:
	current_gang = gangs[current_gang_index]
	moved_this_turn.clear()
	_reset_unmoved_troops()
	turn_started.emit(current_gang)
	print("=== Beurt: ", current_gang.gang_name, " ===")

	# Knop alleen tonen bij speler
	if end_turn_button:
		end_turn_button.visible = current_gang.is_player

	if not current_gang.is_player:
		_do_ai_turn()

func _end_turn() -> void:
	_hide_move_ui()
	selected_pos = Vector2i(-1, -1)
	_clear_highlight()
	if end_turn_button:
		end_turn_button.visible = false

	current_gang_index = (current_gang_index + 1) % gangs.size()
	await get_tree().create_timer(0.4).timeout
	_start_turn()

func _on_encounter(attacker: Gang, defender: Gang, pos: Vector2i) -> void:
	# Voorlopig vaste aantallen (later de echte troop_count gebruiken)
	var att_count = 5
	var def_count = 4
	
	# Sla de battle data op en wissel van scene
	get_tree().set_meta("battle_attacker", attacker)
	get_tree().set_meta("battle_defender", defender)
	get_tree().set_meta("battle_att_count", att_count)
	get_tree().set_meta("battle_def_count", def_count)
	
	get_tree().change_scene_to_file("res://Battle.tscn")

func _do_ai_turn() -> void:
	await get_tree().create_timer(0.6).timeout
	# AI doet voorlopig 1–2 simpele bewegingen
	for i in range(2):
		var own_tiles: Array[Vector2i] = []
		for pos in nodes.keys():
			var n = nodes[pos]
			if n.owner == current_gang and n.troop_count > 0:
				own_tiles.append(pos)
		if own_tiles.is_empty():
			break
		var from = own_tiles.pick_random()
		var dirs = [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]
		dirs.shuffle()
		for d in dirs:
			var to = from + d
			if nodes.has(to):
				_move_troops(from, to, max(1, nodes[from].troop_count / 2))
				break
	_end_turn()
