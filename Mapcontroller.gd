extends Node2D
class_name MapController

@export var grid_width: int = 14
@export var grid_height: int = 10
@export var tile_size: int = 48   # wordt automatisch aangepast aan het scherm

const TOP_MARGIN := 110.0      # ruimte voor de tekst bovenaan
const BOTTOM_MARGIN := 326.0   # ruimte voor het kaartje en de knoppen onderaan
const BUTTON_BOTTOM := 130.0    # afstand van de bovenkant van de knoppen tot de onderrand
const SIDE_MARGIN := 16.0
const REGEN_MIN := 5            # elk character krijgt per beurt willekeurig
const REGEN_MAX := 10           # tussen REGEN_MIN en REGEN_MAX levenspunten terug
const MEMBERS_PER_CAPO := 5     # een bende mag één Capo hebben per zoveel leden
const AI_MOVES := 2             # zetten per beurt voor de computer
const AI_TRAINEES := 2          # zoveel leden laat de computer in een gym trainen
const AI_WOUNDED := 0.5         # onder dit deel van zijn gezondheid gaat iemand naar het ziekenhuis
const AI_ATTACK_RATIO := 1.2    # zoveel sterker wil de computer zijn voor hij aanvalt
const DIRECTIONS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const MIN_START_DISTANCE := 3   # minimale afstand (in stappen) tussen startplekken
const BACKGROUND := Color("ece7dc")
# Ook voor opgeslagen spellen, zodat die de rustigere kleuren van de plattegrond krijgen
const GANG_COLORS := {
	"Player": Color("28b3c4"), "Rivals": Color("df4a42"), "Shadows": Color("8d5fd3"),
	"Crows": Color("ee9a2b"), "Wolves": Color("6cb644"),
}
# In spellen die zijn opgeslagen toen het spel nog Nederlands was, staan deze namen
const OLD_GANG_NAMES := {
	"Speler": "Player", "Rivalen": "Rivals", "Schaduwen": "Shadows", "Kraaien": "Crows", "Wolven": "Wolves",
}

var nodes: Dictionary = {}
var gangs: Array[Gang] = []
var current_gang_index: int = 0
var current_gang: Gang:
	get: return gangs[current_gang_index] if gangs.size() > 0 else null

var city_map: CityMap
var city_seed := 0                # bepaalt welke gewone huizen waar staan
var grid_offset: Vector2 = Vector2.ZERO
var selected_pos: Vector2i = Vector2i(-1, -1)
var viewed_pos: Vector2i = Vector2i(-1, -1)   # aangetikt om te bekijken, niet om te verplaatsen
var move_ui: PanelContainer
var amount_slider: HSlider
var amount_label: Label
var confirm_button: Button
var _pending_move = {}
var end_turn_button: Button
var info_label: Label
var info_card: InfoCard
var money_label: Label
var in_battle := false
var ending_turn := false
var game_over := false
var start_troops := 10      # troepen waarmee elke bende begint
var reinforcements := 2     # nieuwe troepen per beurt op de eigen startplek
var turn_number := 0        # hoeveelste beurt van de speler dit is
var save_id := 0            # nummer van het opgeslagen spel, 0 = nog niet opgeslagen
var unsaved := true         # is er iets veranderd sinds de laatste keer opslaan?
var menu_button: Button
var menu_ui: Control
var roster_button: Button
var move_rows: Dictionary = {}   # personage -> regel in het verplaatsscherm
var chosen: Array[GangMember] = []   # wie er bij deze zet meegaan

signal turn_started(gang: Gang)

func _ready() -> void:
	var tree = get_tree()
	if tree.has_meta("load_game"):
		var data: Dictionary = tree.get_meta("load_game")
		tree.remove_meta("load_game")
		_load_game(data)
		return

	if tree.has_meta("grid_width"):
		grid_width = tree.get_meta("grid_width")
	if tree.has_meta("grid_height"):
		grid_height = tree.get_meta("grid_height")
	var ai_count := 2
	if tree.has_meta("ai_count"):
		ai_count = tree.get_meta("ai_count")
	if tree.has_meta("start_troops"):
		start_troops = tree.get_meta("start_troops")
	if tree.has_meta("reinforcements"):
		reinforcements = tree.get_meta("reinforcements")

	city_seed = randi()
	_fit_grid_to_screen()
	_create_ui()
	_create_gangs(ai_count)
	_generate_grid()
	_start_turn()

func _exit_tree() -> void:
	# De andere schermen houden hun eigen achtergrond
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))

# ---------- Opbouw ----------

func _fit_grid_to_screen() -> void:
	# Tegels zo groot mogelijk maken zodat het hele raster op het scherm past
	var screen := get_viewport_rect().size
	var free_w := screen.x - SIDE_MARGIN * 2
	var free_h := screen.y - TOP_MARGIN - BOTTOM_MARGIN
	tile_size = int(min(free_w / grid_width, free_h / grid_height))
	tile_size = clampi(tile_size, 24, 120)
	var grid_px := Vector2(grid_width, grid_height) * tile_size
	grid_offset = Vector2((screen.x - grid_px.x) / 2.0, TOP_MARGIN + (free_h - grid_px.y) / 2.0)
	RenderingServer.set_default_clear_color(BACKGROUND)
	city_map = CityMap.new(grid_width, grid_height, tile_size)
	city_map.position = grid_offset
	city_map.tapped.connect(_on_tile_tapped)
	add_child(city_map)

func _create_ui() -> void:
	var screen := get_viewport_rect().size

	info_label = Label.new()
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.position = Vector2(0, 24)
	info_label.size = Vector2(screen.x, 50)
	info_label.add_theme_font_size_override("font_size", 34)
	add_child(info_label)

	info_card = InfoCard.new(screen.x - SIDE_MARGIN * 2)
	info_card.position = Vector2(SIDE_MARGIN, screen.y - BUTTON_BOTTOM - 16 - InfoCard.HEIGHT)
	add_child(info_card)

	money_label = Label.new()
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money_label.position = Vector2(screen.x - 216, 28)
	money_label.size = Vector2(200, 40)
	money_label.add_theme_font_size_override("font_size", 26)
	money_label.add_theme_color_override("font_color", CityMap.INK)
	add_child(money_label)

	end_turn_button = _make_button(CityMap.INK, Color.WHITE)
	end_turn_button.text = "End turn"
	end_turn_button.add_theme_font_size_override("font_size", 30)
	end_turn_button.size = Vector2(min(472.0, screen.x - 248), 100)
	end_turn_button.position = Vector2((screen.x - end_turn_button.size.x) / 2.0, screen.y - BUTTON_BOTTOM)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	add_child(end_turn_button)
	end_turn_button.visible = false

	roster_button = _make_button(CityMap.INK, Color.WHITE)
	roster_button.text = "Troops"
	roster_button.add_theme_font_size_override("font_size", 30)
	roster_button.size = Vector2(200, 100)
	roster_button.pressed.connect(_on_roster_pressed)
	add_child(roster_button)
	roster_button.visible = false

	# De twee knoppen staan samen in het midden
	var row_width := roster_button.size.x + 16 + end_turn_button.size.x
	roster_button.position = Vector2((screen.x - row_width) / 2.0, end_turn_button.position.y)
	end_turn_button.position.x = roster_button.position.x + roster_button.size.x + 16

	menu_button = _make_button(Color.WHITE, CityMap.INK)
	menu_button.text = "Menu"
	menu_button.add_theme_font_size_override("font_size", 26)
	menu_button.position = Vector2(SIDE_MARGIN, 14)
	menu_button.size = Vector2(120, 60)
	menu_button.pressed.connect(_on_menu_pressed)
	add_child(menu_button)
	menu_button.visible = false

func _make_button(color: Color, text_color: Color) -> Button:
	var button := Button.new()
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = color.lerp(Color.GRAY, 0.25) if state == "pressed" else color
		style.draw_center = state != "focus"
		style.set_corner_radius_all(22)
		button.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, text_color)
	return button

func _create_gangs(ai_count: int) -> void:
	var player = Gang.new()
	player.gang_name = "Player"
	player.color = GANG_COLORS[player.gang_name]
	player.is_player = true
	gangs.append(player)

	var ai_names := ["Rivals", "Shadows", "Crows", "Wolves"]
	for i in range(clampi(ai_count, 1, ai_names.size())):
		var ai = Gang.new()
		ai.gang_name = ai_names[i]
		ai.color = GANG_COLORS[ai.gang_name]
		gangs.append(ai)

	_pick_start_positions()

func _pick_start_positions() -> void:
	# Elke bende krijgt een willekeurige startplek, nooit vlak naast een andere.
	# Lukt dat niet op een klein veld, dan proberen we het met een iets kleinere afstand.
	var min_dist := MIN_START_DISTANCE
	while min_dist >= 2:
		for attempt in range(200):
			var chosen: Array[Vector2i] = []
			for g in gangs:
				var pos := Vector2i(randi_range(0, grid_width - 1), randi_range(0, grid_height - 1))
				var ok := true
				for other in chosen:
					var d := (pos - other).abs()
					if d.x + d.y < min_dist or max(d.x, d.y) < 2:
						ok = false
						break
				if not ok:
					break
				chosen.append(pos)
			if chosen.size() == gangs.size():
				for i in range(gangs.size()):
					gangs[i].base_position = chosen[i]
				return
		min_dist -= 1
	push_error("No valid starting positions found, map too small?")

func _generate_grid() -> void:
	for x in range(grid_width):
		for y in range(grid_height):
			var pos = Vector2i(x, y)
			var map_node = MapNode.new()
			map_node.position = pos
			nodes[pos] = map_node
	_place_buildings()

	for gang in gangs:
		var base_node = nodes[gang.base_position]
		base_node.owner = gang
		base_node.add_troops([GangMember.create_don()] as Array[GangMember])
		base_node.add_troops(_recruit(gang, start_troops))

	_refresh_all_tiles()

func _place_buildings() -> void:
	# Elke bende heeft een villa op de startplek. De andere gebouwen komen verspreid over de
	# stad, het liefst niet vlak naast een villa en ver van een gebouw van dezelfde soort.
	var free: Array[Vector2i] = []
	var villas: Array[Vector2i] = []
	for gang in gangs:
		villas.append(gang.base_position)
		nodes[gang.base_position].building = Building.VILLA
	for pos in nodes:
		if pos not in villas:
			free.append(pos)

	var counts := Building.counts_for(nodes.size())
	for type in counts:
		var same: Array[Vector2i] = []
		for i in range(counts[type]):
			if free.is_empty():
				return
			var best := free[0]
			var best_score := -INF
			for attempt in range(12):
				var pos: Vector2i = free.pick_random()
				var score := minf(_nearest_distance(pos, same), 8)
				if _nearest_distance(pos, villas) < 2:
					score -= 20
				for d in DIRECTIONS:
					if nodes.has(pos + d) and nodes[pos + d].building != "":
						score -= 2
				if score > best_score:
					best = pos
					best_score = score
			nodes[best].building = type
			free.erase(best)
			same.append(best)

## Aantal stappen naar de dichtstbijzijnde van deze plekken, of INF als er geen zijn
func _nearest_distance(from: Vector2i, places: Array[Vector2i]) -> float:
	var nearest := INF
	for place in places:
		var d := (from - place).abs()
		nearest = minf(nearest, d.x + d.y)
	return nearest

# ---------- Opslaan en laden ----------

func _to_save_data() -> Dictionary:
	var gang_list := []
	for g in gangs:
		gang_list.append({
			"name": g.gang_name,
			"color": g.color.to_html(),
			"is_player": g.is_player,
			"money": g.money,
			"base": [g.base_position.x, g.base_position.y],
		})
	var node_list := []
	for pos in nodes:
		var n: MapNode = nodes[pos]
		node_list.append({
			"pos": [pos.x, pos.y],
			"owner": gangs.find(n.owner),   # -1 = van niemand
			"troops": n.troops.map(func(m): return m.to_save_data()),
			"building": n.building,
			"progress": n.progress,
		})
	return {
		"turn": turn_number,
		"grid_width": grid_width,
		"grid_height": grid_height,
		"city_seed": city_seed,
		"start_troops": start_troops,
		"reinforcements": reinforcements,
		"current_gang": current_gang_index,
		"gangs": gang_list,
		"nodes": node_list,
	}

func _load_game(data: Dictionary) -> void:
	# JSON kent alleen kommagetallen, daarom overal int()
	save_id = int(data.id)
	turn_number = int(data.turn)
	grid_width = int(data.grid_width)
	grid_height = int(data.grid_height)
	start_troops = int(data.start_troops)
	reinforcements = int(data.reinforcements)
	current_gang_index = int(data.current_gang)
	city_seed = int(data.get("city_seed", save_id))

	for g in data.gangs:
		var gang := Gang.new()
		gang.gang_name = OLD_GANG_NAMES.get(g.name, g.name)
		gang.color = GANG_COLORS.get(gang.gang_name, Color.html(g.color))
		gang.is_player = g.is_player
		gang.money = int(g.money)
		gang.base_position = Vector2i(int(g.base[0]), int(g.base[1]))
		gangs.append(gang)

	_fit_grid_to_screen()
	_create_ui()
	for n in data.nodes:
		var map_node := MapNode.new()
		map_node.position = Vector2i(int(n.pos[0]), int(n.pos[1]))
		if int(n.owner) >= 0:
			map_node.owner = gangs[int(n.owner)]
		map_node.building = n.get("building", "")
		map_node.progress = int(n.get("progress", 0))
		nodes[map_node.position] = map_node

	# Bij het omzetten van oude spellen zorgt het vaste begingetal ervoor dat je bij
	# opnieuw laden steeds dezelfde nieuwe personages krijgt
	seed(save_id)
	if int(data.version) == 1:
		_load_troops_v1(data)
	else:
		for n in data.nodes:
			var map_node: MapNode = nodes[Vector2i(int(n.pos[0]), int(n.pos[1]))]
			for m in n.troops:
				map_node.troops.append(GangMember.from_save_data(m))
	if int(data.version) < 3:
		_add_missing_dons()
	if int(data.version) < 4:
		_place_buildings()   # spellen van voor de stad
	randomize()

	# De beurt gaat verder waar je was: geen extra herstel of nieuwe troepen
	_refresh_all_tiles()
	_show_turn()
	unsaved = false

func _load_troops_v1(data: Dictionary) -> void:
	# In oude spellen was een troep alleen een aantal levenspunten van de 100. Elke troep
	# wordt nu een personage dat even gezond is.
	for n in data.nodes:
		var map_node: MapNode = nodes[Vector2i(int(n.pos[0]), int(n.pos[1]))]
		if map_node.owner == null:
			continue
		var health_points: Array = n.troops
		health_points.sort()
		health_points.reverse()   # de gezondste gingen altijd als eerste op pad
		var recruits := _recruit(map_node.owner, health_points.size())
		for i in range(recruits.size()):
			recruits[i].health = clampi(roundi(recruits[i].max_health * health_points[i] / 100.0), 1, recruits[i].max_health)
			recruits[i].has_moved = i >= int(n.unmoved)
		map_node.add_troops(recruits)

func _add_missing_dons() -> void:
	# Spellen van voor de rangen: elke bende die nog leeft krijgt er een Don bij,
	# op de startplek of anders op de tegel met de meeste troepen
	for gang in gangs:
		var home: MapNode = nodes[gang.base_position]
		if home.owner != gang or home.troop_count == 0:
			for node in nodes.values():
				if node.owner == gang and (home.owner != gang or node.troop_count > home.troop_count):
					home = node
		if home.owner == gang and home.troop_count > 0:
			home.add_troops([GangMember.create_don(_used_names(gang))] as Array[GangMember])

func _save_game(id: int) -> void:
	if SaveGame.write_save(id, _to_save_data()):
		save_id = id
		unsaved = false
		_show_menu("Saved as Game %d." % id)
	else:
		_show_menu("Saving failed.")

# ---------- Menu tijdens het spel ----------

func _on_menu_pressed() -> void:
	if _player_can_act():
		_hide_move_ui()
		_show_menu("Turn %d" % turn_number)

func _show_menu(message: String) -> void:
	var buttons := []
	if save_id > 0:
		buttons.append(["Save to Game %d" % save_id, func(): _save_game(save_id)])
		buttons.append(["Save as new game", func(): _save_game(SaveGame.next_id())])
	else:
		buttons.append(["Save game", func(): _save_game(SaveGame.next_id())])
	buttons.append(["Main menu", _on_quit_pressed])
	buttons.append(["Keep playing", _hide_menu])
	_show_menu_panel(message, buttons)

func _on_quit_pressed() -> void:
	if not unsaved:
		_go_to_main_menu()
		return
	_show_menu_panel("You have unsaved progress. Quit anyway?", [
		["Quit without saving", _go_to_main_menu],
		["Back", func(): _show_menu("Turn %d" % turn_number)],
	])

func _go_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _hide_menu() -> void:
	if menu_ui:
		menu_ui.queue_free()
		menu_ui = null

func _show_menu_panel(message: String, buttons: Array) -> void:
	_hide_menu()
	# Donkere laag over het hele scherm, die ook het tikken op de kaart tegenhoudt
	menu_ui = ColorRect.new()
	menu_ui.color = Color(0, 0, 0, 0.6)
	menu_ui.size = get_viewport_rect().size
	add_child(menu_ui)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_ui.add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.24, 0.24, 0.3)
	style.border_color = current_gang.color
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(460, 0)
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 30)
	vbox.add_child(label)

	for entry in buttons:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(0, 90)
		button.add_theme_font_size_override("font_size", 28)
		button.pressed.connect(entry[1])
		vbox.add_child(button)

func _on_roster_pressed() -> void:
	if not _player_can_act() or move_ui:
		return
	# Met een geselecteerde tegel zie je wie daar staat, anders je hele bende
	var members := _members_of(current_gang)
	var title := "Your gang"
	if selected_pos != Vector2i(-1, -1):
		members = nodes[selected_pos].troops.duplicate()
		title = "On this tile"
	members.sort_custom(func(a, b):
		if a.rank != b.rank:
			return a.rank > b.rank
		return a.level > b.level if a.level != b.level else a.name < b.name)
	_hide_menu()
	menu_ui = Roster.create(title, members, current_gang.color, get_viewport_rect().size, _hide_menu,
		_promotion_status.bind(current_gang), _on_promote)
	add_child(menu_ui)

func _on_promote(member: GangMember) -> void:
	member.set_rank(member.rank + 1)
	unsaved = true
	_refresh_all_tiles()
	_update_roster_button()
	_hide_menu()
	_on_roster_pressed()   # opnieuw opbouwen met de nieuwe rang

func _update_roster_button() -> void:
	# Goud met een uitroepteken als je iemand kunt bevorderen
	var can_promote := _members_of(gangs[0]).any(func(m): return _promotion_status(m, gangs[0]) == "ready")
	roster_button.text = "Troops!" if can_promote else "Troops"
	roster_button.add_theme_color_override("font_color", Figure.GOLD if can_promote else Color.WHITE)

# ---------- Invoer van de speler ----------

func _on_tile_tapped(pos: Vector2i) -> void:
	if not _player_can_act() or move_ui:
		return
	var node: MapNode = nodes[pos]
	viewed_pos = Vector2i(-1, -1)

	if pos == selected_pos:
		# Nogmaals op de geselecteerde tegel tikken = selectie opheffen
		selected_pos = Vector2i(-1, -1)
	elif selected_pos != Vector2i(-1, -1) and _is_adjacent(selected_pos, pos):
		# Verplaatsen naar een buurtegel
		_ask_and_move(selected_pos, pos)
		return
	elif node.owner == current_gang and node.unmoved_count > 0:
		# Eigen tegel selecteren
		selected_pos = pos
	else:
		# Elke andere plek kun je bekijken
		viewed_pos = pos
	_highlight_selection()
	_update_info()

func _player_can_act() -> bool:
	return menu_ui == null and not in_battle and not game_over and not ending_turn and current_gang != null and current_gang.is_player

func _ask_and_move(from: Vector2i, to: Vector2i) -> void:
	var available = nodes[from].unmoved_count   # alleen troepen die nog niet bewogen hebben
	if available <= 0:
		return
	_pending_move = {"from": from, "to": to}
	_show_move_ui(nodes[from].movable_troops(), nodes[to].owner != null and nodes[to].owner != current_gang)

func _show_move_ui(movable: Array[GangMember], is_attack: bool) -> void:
	if move_ui:
		move_ui.queue_free()
	var screen := get_viewport_rect().size

	move_ui = PanelContainer.new()
	move_ui.custom_minimum_size = Vector2(min(660.0, screen.x - 40), 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.16)
	style.border_color = current_gang.color
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	move_ui.add_theme_stylebox_override("panel", style)
	add_child(move_ui)

	var margin = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	move_ui.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var title = Label.new()
	title.text = "Who will attack?" if is_attack else "Who is moving?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	var building_text := _building_text(nodes[_pending_move.to])
	if building_text != "":
		var building_label := Label.new()
		building_label.text = "%s: %s" % [Building.title(nodes[_pending_move.to].building), building_text]
		building_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		building_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		building_label.add_theme_font_size_override("font_size", 22)
		building_label.add_theme_color_override("font_color", Figure.GOLD)
		vbox.add_child(building_label)

	amount_label = Label.new()
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount_label.add_theme_font_size_override("font_size", 36)
	vbox.add_child(amount_label)

	amount_slider = HSlider.new()
	amount_slider.min_value = 0
	amount_slider.max_value = movable.size()
	amount_slider.step = 1
	amount_slider.value = movable.size()
	amount_slider.custom_minimum_size = Vector2(0, 60)
	amount_slider.value_changed.connect(_on_slider_changed)
	vbox.add_child(amount_slider)

	# Tikken op een personage zet het aan of uit
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	move_rows.clear()
	for member in movable:
		var row := Roster.make_row(member, current_gang.color)
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een regel beginnen met scrollen
		button.pressed.connect(_toggle_chosen.bind(member))
		row.add_child(button)
		list.add_child(row)
		move_rows[member] = row

	var buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	vbox.add_child(buttons)

	var cancel = Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(0, 80)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.add_theme_font_size_override("font_size", 26)
	cancel.pressed.connect(_hide_move_ui)
	buttons.add_child(cancel)

	confirm_button = Button.new()
	confirm_button.text = "Attack!" if is_attack else "Move"
	confirm_button.custom_minimum_size = Vector2(0, 80)
	confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_button.add_theme_font_size_override("font_size", 26)
	confirm_button.pressed.connect(_on_confirm_move)
	buttons.add_child(confirm_button)

	# De Don blijft standaard thuis, tenzij hij de enige is. Wil je hem mee, dan tik je hem aan.
	chosen = movable.filter(func(m): return not m.is_don)
	if chosen.is_empty():
		chosen = movable.duplicate()
	amount_slider.set_value_no_signal(chosen.size())
	_update_chosen()

	# De lijst krijgt de hoogte van zijn regels, tot ongeveer de helft van het scherm
	await get_tree().process_frame
	if not is_instance_valid(scroll):
		return
	scroll.custom_minimum_size.y = minf(list.get_combined_minimum_size().y, screen.y * 0.5)

	# Paneel midden op het scherm zetten (na één frame is de grootte bekend)
	await get_tree().process_frame
	if move_ui:
		move_ui.position = (screen - move_ui.size) / 2.0

func _on_slider_changed(value: float) -> void:
	# Snel kiezen: de gezondste personages gaan mee
	chosen = nodes[_pending_move.from].movable_troops().slice(0, int(value))
	_update_chosen()

func _toggle_chosen(member: GangMember) -> void:
	if member in chosen:
		chosen.erase(member)
	else:
		chosen.append(member)
	amount_slider.set_value_no_signal(chosen.size())
	_update_chosen()

func _update_chosen() -> void:
	amount_label.text = "%d of %d" % [chosen.size(), move_rows.size()]
	confirm_button.disabled = chosen.is_empty()
	for member in move_rows:
		var selected: bool = member in chosen
		var row: PanelContainer = move_rows[member]
		row.modulate = Color.WHITE if selected else Color(1, 1, 1, 0.45)
		var style: StyleBoxFlat = row.get_theme_stylebox("panel")
		style.border_color = current_gang.color
		style.set_border_width_all(3 if selected else 0)

func _on_confirm_move() -> void:
	if _pending_move.is_empty() or chosen.is_empty():
		return
	var moving := chosen
	var from: Vector2i = _pending_move.from
	var to: Vector2i = _pending_move.to
	_hide_move_ui()
	await _move_troops(from, to, moving)
	_check_game_over()

func _hide_move_ui(reset_selection: bool = true) -> void:
	if move_ui:
		move_ui.queue_free()
		move_ui = null
	_pending_move.clear()
	if reset_selection:
		selected_pos = Vector2i(-1, -1)
		viewed_pos = Vector2i(-1, -1)
		_clear_highlight()
		_update_info()

func _on_end_turn_pressed() -> void:
	if _player_can_act():
		_end_turn()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
		if _player_can_act():
			_end_turn()

# ---------- Spelregels ----------

func _is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return (a - b).abs().length_squared() == 1

func _move_troops(from: Vector2i, to: Vector2i, moving: Array[GangMember]) -> void:
	var from_node: MapNode = nodes[from]
	var to_node: MapNode = nodes[to]

	if moving.is_empty():
		return

	unsaved = true
	menu_button.visible = false   # niet opslaan terwijl er nog een zet bezig is
	# De characters vertrekken in beide gevallen van de begintegel
	from_node.take_troops(moving)

	# Eigen, lege of onbewaakte tegel: gewoon verplaatsen
	if to_node.owner == null or to_node.owner == current_gang or to_node.troop_count == 0:
		to_node.owner = current_gang
		to_node.add_troops(moving)
		print("Moved ", moving.size(), " troops to ", to)
	# Vijandige tegel: gevecht, en wachten tot het klaar is
	else:
		print("Attack on ", to, " with ", moving.size(), " troops")
		await _run_battle(current_gang, to_node, moving)

	menu_button.visible = current_gang.is_player
	_update_roster_button()
	_refresh_all_tiles()

func _run_battle(attacker: Gang, target: MapNode, attacker_troops: Array[GangMember]) -> void:
	in_battle = true
	var defender: Gang = target.owner
	var battle: Battle = preload("res://Battle.tscn").instantiate()

	# De kaart verbergen (niet weggooien!) zodat alles bewaard blijft
	visible = false
	get_parent().add_child(battle)
	battle.start_battle(attacker, defender, attacker_troops, target.troops, _cover_at(target))

	# De uitslag bevat de personages die het gevecht overleefden, de rest is voorgoed dood
	var result = await battle.battle_finished
	var winner: Gang = result[0]
	var att_left: Array[GangMember] = result[1]
	var def_left: Array[GangMember] = result[2]

	if winner == attacker and not att_left.is_empty():
		target.owner = attacker
		target.troops = att_left   # zij hebben al bewogen en mogen deze beurt niet nog eens
	elif not def_left.is_empty():
		target.troops = def_left
	else:
		# Iedereen is gevallen: de tegel wordt leeg
		target.owner = null
		target.troops = []

	visible = true
	in_battle = false
	for gang in [attacker, defender]:
		_appoint_new_don(gang)

func _cover_at(node: MapNode) -> float:
	return Building.VILLA_COVER if node.building == Building.VILLA else 0.0

# ---------- Gebouwen ----------

## Uitleg over het gebouw op deze tegel, of "" als er gewone huizen staan
func _building_text(node: MapNode) -> String:
	if node.building == "":
		return ""
	var text := Building.description(node.building)
	if node.owner == null:
		return text
	if node.building == Building.VILLA and node.owner.base_position == node.position:
		text += " New troops arrive here."
	elif node.building == Building.YOUTH_CENTER and node.owner.is_player:
		text += " Turns to go: %d." % (Building.RECRUIT_TURNS - node.progress)
	return text

## Van wie deze tegel is en wie er staat
func _owner_text(node: MapNode) -> String:
	if node.owner == null:
		return "Nobody owns this yet"
	var text := "Yours" if node.owner.is_player else node.owner.gang_name
	if node.troop_count > 0:
		text += ", 1 troop" if node.troop_count == 1 else ", %d troops" % node.troop_count
		if node.troops.any(func(m): return m.is_don):
			text += " with the Don"
		if node.average_health_ratio() < 1.0:
			text += ", %d%% health" % clampi(roundi(node.average_health_ratio() * 100), 1, 99)
	return text

## Alles wat gebouwen aan het begin van de beurt doen, behalve sneller herstellen (zie _regenerate).
## Geeft per tegel een tekst terug om te laten zien.
func _use_buildings(gang: Gang) -> Dictionary:
	var news := {}
	for pos in nodes:
		var node: MapNode = nodes[pos]
		if node.owner != gang or node.building == "":
			continue
		var income := Building.income(node.building)
		if income > 0:
			gang.money += income
			news[pos] = "+$%d" % income
		match node.building:
			Building.GYM:
				var lines: Array[String] = []
				for member in node.trainees():
					var gain: String = member.train()
					if gain != "":
						lines.append("%s %s" % [member.first_name, gain])
				if not lines.is_empty():
					news[pos] = "\n".join(lines)
			Building.YOUTH_CENTER:
				node.progress += 1
				if node.progress >= Building.RECRUIT_TURNS:
					node.progress = 0
					var recruits := _recruit(gang, 1)
					node.add_troops(recruits)
					news[pos] = "%s joins!" % recruits[0].first_name
	return news

func _income_of(gang: Gang) -> int:
	var total := 0
	for node in nodes.values():
		if node.owner == gang:
			total += Building.income(node.building)
	return total

func _show_news(news: Dictionary) -> void:
	# Teksten die boven de gebouwen omhoog zweven
	for pos in news:
		var label := Label.new()
		label.text = news[pos]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 24)
		label.add_theme_color_override("font_color", Color("ffd76a"))
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)
		label.size = label.get_combined_minimum_size()
		var center: Vector2 = grid_offset + (Vector2(pos) + Vector2(0.5, 0.3)) * tile_size
		label.position = center - label.size / 2
		label.position.x = clampf(label.position.x, 4, get_viewport_rect().size.x - label.size.x - 4)
		var tween := label.create_tween()
		tween.tween_property(label, "position:y", label.position.y - 36, 2.2)
		tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_delay(1.6)
		tween.tween_callback(label.queue_free)

# ---------- Rangen ----------

## Wat er met de volgende rang van dit personage kan, zie Roster
func _promotion_status(member: GangMember, gang: Gang) -> String:
	if not member.is_ready_for_promotion():
		return ""
	var next_rank := member.rank + 1
	var members := _members_of(gang)
	var taken := members.filter(func(m): return m.rank == next_rank).size()
	var places := members.size()   # soldaten mag je onbeperkt hebben
	if next_rank == GangMember.Rank.CAPO:
		places = maxi(1, members.size() / MEMBERS_PER_CAPO)
	elif next_rank == GangMember.Rank.UNDERBOSS:
		places = 1
	return "ready" if taken < places else "full"

func _promote_ai(gang: Gang) -> void:
	# De computer bevordert iedereen die dat kan, het hoogste level eerst
	var members := _members_of(gang)
	members.sort_custom(func(a, b): return a.level > b.level)
	for member in members:
		while _promotion_status(member, gang) == "ready":
			member.set_rank(member.rank + 1)

func _appoint_new_don(gang: Gang) -> void:
	# Is de Don gevallen, dan volgt de hoogste in rang hem op (bij gelijke rang het hoogste level)
	var members := _members_of(gang)
	if members.is_empty() or members.any(func(m): return m.is_don):
		return
	var heir: GangMember = members[0]
	for m in members:
		if m.rank > heir.rank or (m.rank == heir.rank and m.level > heir.level):
			heir = m
	heir.set_rank(GangMember.Rank.DON)
	print("New Don of ", gang.gang_name, ": ", heir.name)
	if gang.is_player:
		_show_menu_panel("Your Don has fallen.\n%s takes over as the new Don." % heir.name, [["Continue", _hide_menu]])

func _gang_is_alive(gang: Gang) -> bool:
	for n in nodes.values():
		if n.owner == gang and n.troop_count > 0:
			return true
	return false

func _check_game_over() -> bool:
	if in_battle:
		return false
	var player: Gang = gangs[0]
	var alive_enemies := 0
	for g in gangs:
		if not g.is_player and _gang_is_alive(g):
			alive_enemies += 1

	if not _gang_is_alive(player):
		_show_game_over("You lost!")
		return true
	if alive_enemies == 0:
		_show_game_over("You won!")
		return true
	return false

func _show_game_over(text: String) -> void:
	game_over = true
	menu_button.visible = false
	end_turn_button.visible = false
	info_label.text = text
	info_label.add_theme_color_override("font_color", CityMap.INK)
	roster_button.visible = false
	info_card.show_message(text, "The city belongs to you." if text == "You won!" else "Your gang has nobody left.")

	var screen := get_viewport_rect().size
	var again := _make_button(CityMap.INK, Color.WHITE)
	again.text = "Back to menu"
	again.add_theme_font_size_override("font_size", 30)
	again.size = Vector2(min(420.0, screen.x - 40), 100)
	again.position = Vector2((screen.x - again.size.x) / 2.0, screen.y - BUTTON_BOTTOM)
	again.pressed.connect(_go_to_main_menu)
	add_child(again)

# ---------- Weergave ----------

func _highlight_selection() -> void:
	_clear_highlight()
	if selected_pos != Vector2i(-1, -1):
		city_map.change(selected_pos, {"highlight": CityMap.Highlight.SELECTED})
		for d in DIRECTIONS:
			if nodes.has(selected_pos + d):
				city_map.change(selected_pos + d, {"highlight": CityMap.Highlight.NEIGHBOR})
	if viewed_pos != Vector2i(-1, -1):
		city_map.change(viewed_pos, {"highlight": CityMap.Highlight.VIEWED})

func _clear_highlight() -> void:
	for pos in nodes:
		city_map.change(pos, {"highlight": CityMap.Highlight.NONE})

func _refresh_all_tiles() -> void:
	for pos in nodes:
		_update_tile_visual(pos)
	money_label.text = "$%d (+%d)" % [gangs[0].money, _income_of(gangs[0])]

func _update_tile_visual(pos: Vector2i) -> void:
	var node: MapNode = nodes[pos]
	var text := str(node.troop_count) if node.troop_count > 0 else ""
	if node.owner == current_gang and current_gang.is_player and node.unmoved_count > 0 and node.unmoved_count < node.troop_count:
		text = "%d/%d" % [node.unmoved_count, node.troop_count]
	city_map.change(pos, {
		"building": node.building,
		"look": absi(hash([city_seed, pos.x, pos.y])),
		"owner": node.owner.color if node.owner else Color.TRANSPARENT,
		"text": text,
		"home": node.building == Building.VILLA and node.owner != null and node.owner.base_position == pos,
		# Kroontje: hier staat de Don
		"crown": node.troops.any(func(m): return m.is_don),
		"health": node.average_health_ratio() if node.troop_count > 0 else 1.0,
	})

static func crown_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in [Vector2(-1, 0.7), Vector2(-1, -0.6), Vector2(-0.45, 0), Vector2(0, -0.9), Vector2(0.45, 0), Vector2(1, -0.6), Vector2(1, 0.7)]:
		points.append(point * radius)
	return points

func _update_info() -> void:
	if game_over or current_gang == null:
		return
	if not current_gang.is_player:
		info_card.show_message("Please wait", "The %s are making a move." % current_gang.gang_name)
		return
	var pos := viewed_pos if viewed_pos != Vector2i(-1, -1) else selected_pos
	if pos == Vector2i(-1, -1):
		info_card.show_message("What will you do?", "Tap a block with your troops to move them, or any other place to see what it is.")
		return
	var node: MapNode = nodes[pos]
	var text := _building_text(node)
	if text == "":
		if pos == selected_pos:
			text = "Tap a block next to it to move or attack."
		elif selected_pos != Vector2i(-1, -1):
			text = "Too far. You can only move to a block directly next to you."
		elif node.owner and node.owner.is_player and node.troop_count > 0:
			text = "These troops have already moved this turn."
	info_card.show_place(node.building, node.owner.color if node.owner else Color.TRANSPARENT, _owner_text(node), text)

# ---------- Beurten ----------

func _regenerate(gang: Gang) -> void:
	# Aan het begin van de beurt herstellen de characters van deze bende een beetje
	for node in nodes.values():
		if node.owner == gang:
			if node.building == Building.HOSPITAL:
				node.regenerate(Building.HOSPITAL_MIN, Building.HOSPITAL_MAX)
			else:
				node.regenerate(REGEN_MIN, REGEN_MAX)

func _recruit(gang: Gang, amount: int) -> Array[GangMember]:
	# Nieuwe personages, zoveel mogelijk met een voornaam die de bende nog niet heeft
	var used := _used_names(gang)
	var recruits: Array[GangMember] = []
	for i in range(amount):
		var recruit := GangMember.recruit(used)
		used.append(recruit.first_name)
		recruits.append(recruit)
	return recruits

func _used_names(gang: Gang) -> Array[String]:
	var used: Array[String] = []
	for m in _members_of(gang):
		used.append(m.first_name)
	return used

func _members_of(gang: Gang) -> Array[GangMember]:
	var members: Array[GangMember] = []
	for node in nodes.values():
		if node.owner == gang:
			members.append_array(node.troops)
	return members

func _reinforce(gang: Gang) -> void:
	# Nieuwe troepen verschijnen op de startplek, zolang de bende die nog bezit
	var base: MapNode = nodes[gang.base_position]
	if base.owner == gang and reinforcements > 0:
		base.add_troops(_recruit(gang, reinforcements))

func _reset_unmoved_troops() -> void:
	for node in nodes.values():
		node.set_all_moved(node.owner != current_gang)

func _start_turn() -> void:
	if game_over:
		return
	# Bendes zonder tegels meer slaan we over
	var tries := 0
	while not _gang_is_alive(current_gang) and tries < gangs.size():
		current_gang_index = (current_gang_index + 1) % gangs.size()
		tries += 1

	_regenerate(current_gang)
	_reinforce(current_gang)
	var news := _use_buildings(current_gang)
	if current_gang.is_player:
		_show_news(news)
	if not current_gang.is_player:
		_promote_ai(current_gang)
	_reset_unmoved_troops()
	_refresh_all_tiles()
	turn_started.emit(current_gang)
	print("=== Turn: ", current_gang.gang_name, " ===")
	if current_gang.is_player:
		turn_number += 1
	unsaved = true
	_show_turn()

	if not current_gang.is_player:
		_do_ai_turn()

func _show_turn() -> void:
	_update_roster_button()
	viewed_pos = Vector2i(-1, -1)
	_highlight_selection()
	info_label.text = "Your turn" if current_gang.is_player else "Turn: " + current_gang.gang_name
	info_label.add_theme_color_override("font_color", current_gang.color.lerp(CityMap.INK, 0.4))
	end_turn_button.visible = current_gang.is_player
	roster_button.visible = current_gang.is_player
	menu_button.visible = current_gang.is_player
	_update_info()

func _end_turn() -> void:
	if ending_turn:
		return   # voorkomt dat dubbel tikken twee beurten overslaat
	ending_turn = true
	_hide_move_ui()
	end_turn_button.visible = false
	roster_button.visible = false
	menu_button.visible = false
	if _check_game_over():
		ending_turn = false
		return
	current_gang_index = (current_gang_index + 1) % gangs.size()
	await get_tree().create_timer(0.4).timeout
	ending_turn = false
	_start_turn()

func _do_ai_turn() -> void:
	await get_tree().create_timer(0.6).timeout
	for i in range(AI_MOVES):
		var move := _ai_pick_move(current_gang)
		if move.is_empty():
			break
		await _move_troops(move.from, move.to, move.members)
		if _check_game_over():
			return
		await get_tree().create_timer(0.4).timeout
	_end_turn()

## Kiest de beste zet: gebouwen veroveren, gewonden naar het ziekenhuis brengen en vijanden
## aanvallen als dat kansrijk is. Geeft een lege Dictionary als blijven staan beter is.
func _ai_pick_move(gang: Gang) -> Dictionary:
	var goals: Array[Vector2i] = []       # gebouwen om naartoe te gaan
	var enemies: Array[Vector2i] = []
	var hospitals: Array[Vector2i] = []
	for pos in nodes:
		var node: MapNode = nodes[pos]
		if node.building != "" and node.owner != gang:
			goals.append(pos)
		elif node.building == Building.GYM and node.troop_count < AI_TRAINEES:
			goals.append(pos)
		if node.owner != null and node.owner != gang and node.troop_count > 0:
			enemies.append(pos)
		if node.building == Building.HOSPITAL and node.owner == gang:
			hospitals.append(pos)
	if goals.is_empty():
		goals = enemies

	var best := {}
	var best_score := 0.0
	for from in nodes:
		var node: MapNode = nodes[from]
		if node.owner != gang:
			continue
		var movable := _ai_movable(node)
		if movable.is_empty():
			continue
		var wounded := movable.filter(func(m): return m.health_ratio() < AI_WOUNDED)
		var group := movable
		if from == gang.base_position:
			group = movable.slice(0, maxi(1, movable.size() / 2))   # een deel bewaakt de villa
		elif node.building != "" and movable.size() == node.troop_count:
			group = movable.slice(0, -1)   # er blijft iemand achter om het gebouw te bewaken

		for d in DIRECTIONS:
			var to: Vector2i = from + d
			if not nodes.has(to):
				continue
			var target: MapNode = nodes[to]
			var guarded := target.owner != null and target.owner != gang and target.troop_count > 0

			if not wounded.is_empty() and not guarded and _nearest_distance(to, hospitals) < _nearest_distance(from, hospitals):
				var score := 5.0 + randf()
				if score > best_score:
					best_score = score
					best = {"from": from, "to": to, "members": wounded}

			if group.is_empty():
				continue
			var score := randf() + (_nearest_distance(from, goals) - _nearest_distance(to, goals)) * 2.0
			if target.owner != gang:
				if guarded:
					if _fighting_power(group) < _fighting_power(target.troops) / (1.0 - _cover_at(target)) * AI_ATTACK_RATIO:
						continue
					score += 3.0
				score += 1.0 if target.building == "" else 6.0
			if score > best_score:
				best_score = score
				best = {"from": from, "to": to, "members": group}
	return best

## Schatting van hoe sterk een groep is. Leven en slagkracht van de hele groep worden
## vermenigvuldigd, want met meer mensen hou je het langer vol én sla je vaker.
func _fighting_power(members: Array[GangMember]) -> float:
	var health := 0.0
	var damage := 0.0
	for m in members:
		health += m.health * (1.0 + m.defense * 0.05)
		damage += m.strength / (1.4 - minf(m.speed, 25) * 0.04)
	return health * damage

## Wie de computer mag verplaatsen. De Don blijft waar hij is, en in het ziekenhuis en de
## gym blijven gewonden en een paar trainende leden staan.
func _ai_movable(node: MapNode) -> Array[GangMember]:
	var staying: Array[GangMember] = []
	if node.building == Building.GYM:
		staying = node.trainees().slice(0, AI_TRAINEES)
	elif node.building == Building.HOSPITAL:
		staying = node.troops.filter(func(m): return m.health_ratio() < 0.9)
	return node.movable_troops().filter(func(m): return not m.is_don and m not in staying)
