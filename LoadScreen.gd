class_name LoadScreen
extends ListScreen

## De opgeslagen spellen, om er een te laden of te wissen, of tijdens het spel om er een te overschrijven.

const FACE := Vector2(96, 120)

var _saves: Array[Dictionary]
var _button: String
var _on_chosen: Callable     # krijgt de gegevens uit SaveGame.list_saves
var _can_delete: bool

func _init(title: String, saves: Array[Dictionary], button: String, screen: Vector2, on_close: Callable, on_chosen: Callable, can_delete := false) -> void:
	super(title, Figure.GOLD, screen, on_close)
	_saves = saves
	_button = button
	_on_chosen = on_chosen
	_can_delete = can_delete
	_fill()

func _fill() -> void:
	clear_list()
	if _saves.is_empty():
		var line := make_text("You have no saved games yet. Open the menu while playing to save, or turn on autosave in Settings.", 23, MenuTheme.DIM)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(line)
	for data in _saves:
		_add_save(data)

func _add_save(data: Dictionary) -> void:
	var player: Dictionary = data.gangs[0]
	var type: String = player.get("type", "")   # spellen van voor de gangtypes hebben geen type
	var color := Color.html(str(player.color))
	var troops := _troops_of(data)
	var panel := make_panel(color)
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)

	var face := Control.new()
	face.custom_minimum_size = FACE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key := _face_of(troops, type)
	face.draw.connect(func():
		if key != "":
			Mugshot.draw(face, type, key, Rect2(Vector2.ZERO, FACE), color)
		else:
			face.draw_style_box(MenuTheme.box(color, color), Rect2(Vector2.ZERO, FACE))
			BuildingIcon.draw(face, GangType.icon(type), FACE / 2, 60, Color.WHITE, color))
	row.add_child(face)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	row.add_child(info)
	var title := make_label(SaveGame.title_of(data), 26)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(title)
	info.add_child(make_label("%s  ·  Turn %d" % [player.name, int(data.turn)], 20, MenuTheme.GOLD))
	info.add_child(make_label("%s  ·  %d gangs" % [_when(data), data.gangs.size()], 18, MenuTheme.DIM))
	var numbers := HBoxContainer.new()
	numbers.add_theme_constant_override("separation", 16)
	numbers.add_child(make_label("%d troops" % troops.size(), 20))
	numbers.add_child(make_label("$%d" % int(player.get("money", 0)), 20, MenuTheme.GREEN))
	info.add_child(numbers)

	var buttons := VBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 4)
	row.add_child(buttons)
	var choose := make_button(_button, _on_chosen.bind(data), true, true)
	choose.custom_minimum_size = Vector2(128, 64)
	buttons.add_child(choose)
	if _can_delete:
		var delete := make_cover(_ask_delete.bind(panel, data))
		delete.text = "Delete"
		delete.custom_minimum_size.y = 48
		delete.add_theme_font_override("font", ThemeDB.fallback_font)
		delete.add_theme_font_size_override("font_size", 19)
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			delete.add_theme_color_override(state, MenuTheme.DIM)
		buttons.add_child(delete)

## Het kaartje verandert in een vraag, zodat je niet per ongeluk een spel wist
func _ask_delete(panel: PanelContainer, data: Dictionary) -> void:
	var row := panel.get_child(0)
	panel.remove_child(row)
	row.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(make_text("Delete %s? This cannot be undone." % SaveGame.title_of(data), 24))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	buttons.add_child(make_button("Keep it", _fill))
	buttons.add_child(make_button("Delete", func():
		SaveGame.delete_file(data.path)
		_saves.erase(data)
		_fill()))

## Iedereen van de speler in dit spel, zoals ze zijn opgeslagen
static func _troops_of(data: Dictionary) -> Array:
	var found := []
	for node in data.nodes:
		if int(node.owner) == 0:
			for member in _list(node.get("troops")) + _list(node.get("patients")):
				found.append(member)
	return found

## In heel oude spellen stond hier iets anders dan een lijst met personages
static func _list(value: Variant) -> Array:
	return value if value is Array else []

## Het gezicht van wie de hoogste rang heeft, zie Mugshot.key_of. Leeg als het spel daar te oud voor is.
static func _face_of(troops: Array, type: String) -> String:
	var leaders := troops.filter(func(m): return m is Dictionary and m.has("rank"))
	if type == "" or leaders.is_empty():
		return ""
	var leader: Dictionary = leaders.reduce(func(a, b): return b if int(b.rank) > int(a.rank) else a)
	if str(leader.get("character", "")) != "":
		return str(leader.character)
	if int(leader.get("face", 0)) == 0:
		return ""
	var gang: String = leader.get("face_gang", type)
	return str(int(leader.face)) if gang == type else "%s/%d" % [gang, int(leader.face)]

## Wanneer het spel is opgeslagen, met Today of Yesterday als het net is geweest
static func _when(data: Dictionary) -> String:
	var day: String = str(data.saved_text).get_slice(" ", 0)
	var time: String = str(data.saved_text).get_slice(" ", 1)
	var now := Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())
	for entry in [["Today", 0], ["Yesterday", 86400]]:
		var date := Time.get_date_dict_from_unix_time(now - entry[1])
		if day == "%02d-%02d-%d" % [date.day, date.month, date.year]:
			return "%s, %s" % [entry[0], time]
	return "%s, %s" % [day, time]
