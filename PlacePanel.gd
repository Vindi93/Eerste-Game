class_name PlacePanel
extends Panel

## Het paneel rechts naast de kaart. Het legt uit wat er op het gekozen blok is en wie van jou daar staat.
## Is er niets gekozen, dan zie je welke groepen nog kunnen bewegen.

signal opened                          # de knop voor het gebouw op dit blok
signal member_pressed(member: GangMember)
signal place_pressed(node: MapNode)

const WIDTH := 568.0
const PADDING := 20.0
const FACE := Vector2(132, 164)
const ICON := Vector2(132, 132)
const NOBODY := Color("8a8496")        # de kleur van wat van niemand is
const ROW := 62.0
const TAG := Color("28213f")

var _box := VBoxContainer.new()        # wat altijd in beeld blijft
var _list := VBoxContainer.new()       # wat eronder scrolt

func _init(height: float) -> void:
	size = Vector2(WIDTH, height)
	theme = MenuTheme.create()
	var style := MenuTheme.box(MenuTheme.BACK, MenuTheme.CARD_EDGE, 0)
	style.border_width_left = 2
	style.set_corner_radius_all(0)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(PADDING))
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	_box.add_theme_constant_override("separation", 14)
	column.add_child(_box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

func _clear() -> void:
	for part: Container in [_box, _list]:
		for child in part.get_children():
			part.remove_child(child)
			child.queue_free()

## Alleen tekst, met eventueel knoppen eronder als [tekst, actie, is het de gouden]
func show_message(title: String, text: String, buttons := []) -> void:
	_clear()
	_box.add_child(ListScreen.make_text(title, 40, MenuTheme.GOLD))
	_style_title(_box.get_child(0))
	if text != "":
		_box.add_child(ListScreen.make_text(text, 21, MenuTheme.DIM))
	for entry in buttons:
		_box.add_child(ListScreen.make_button(entry[0], entry[1], true, entry[2]))

static func _style_title(label: Label) -> void:
	label.uppercase = true
	label.add_theme_font_override("font", TitleLogo.FONT)

## Er is niets gekozen. groups zijn de plekken waar nog iemand kan bewegen, als [plek, leider].
func show_turn(groups: Array) -> void:
	show_message("Your turn", "Click a block to see what is there. Click one of your groups to move it or to attack." if not groups.is_empty()
		else "Everyone has moved. Click End turn when you are done.")
	if groups.is_empty():
		return
	_add_heading("Can still move", str(groups.size()))
	for group in groups:
		var node: MapNode = group[0]
		_add_row(node.owner, group[1], node.place_name(), "%d of %d can move" % [node.unmoved_count, node.troop_count], node.average_health_ratio(),
			"", place_pressed.emit.bind(node))

## Een plek op de kaart. Staat er een groep, dan zie je op het plaatje haar leider.
## tags zijn korte feiten als [tekst, kleur], button is wat er op de knop staat, of "" als er niets opengaat.
## members zijn de troepen die de speler hier mag zien.
func show_place(node: MapNode, details: String, text: String, tags: Array, leader: GangMember, button: String, members: Array) -> void:
	_clear()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	_box.add_child(top)
	var color := node.owner.color if node.owner else NOBODY
	var icon := CityPlan.BRIDGE if node.is_bridge else GangType.icon(node.home.type) if node.home else node.building
	var picture := ListScreen.make_face(node.owner.type, Mugshot.key_of(leader, node.owner.type), color, FACE) if leader \
		else ListScreen._make_sign(icon, color, ICON)
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(picture)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 6)
	top.add_child(texts)
	var title := ListScreen.make_text(node.place_name(), 38, MenuTheme.GOLD)
	_style_title(title)
	texts.add_child(title)
	texts.add_child(ListScreen.make_text(details, 21))
	if not tags.is_empty():
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
		texts.add_child(row)
		for tag in tags:
			row.add_child(_make_tag(tag[0], tag[1]))
	if text != "":
		_box.add_child(ListScreen.make_text(text, 20, MenuTheme.DIM))
	if button != "":
		_box.add_child(ListScreen.make_button(button, opened.emit))
	if not members.is_empty():
		_add_heading("Troops here", str(members.size()))
		for member: GangMember in members:
			_add_row(node.owner, member, member.name, "%s  ·  level %d%s" % [member.rank_name, member.level, "  ·  in bed" if member in node.patients else "  ·  has moved" if member.has_moved else ""],
				member.health_ratio(), member.weapon if member.weapon != "" else "Unarmed", member_pressed.emit.bind(member))

func _add_heading(title: String, note: String) -> void:
	var row := HBoxContainer.new()
	_box.add_child(row)
	var label := ListScreen.make_heading(title, MenuTheme.GOLD, 29)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(ListScreen.make_label(note, 20, MenuTheme.DIM))

static func _make_tag(text: String, color: Color) -> Label:
	var label := ListScreen.make_label(text, 18, color)
	var style := MenuTheme.box(TAG, TAG)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	label.add_theme_stylebox_override("normal", style)
	return label

## Eén regel met een gezicht. weapon is een wapen, "Unarmed", of "" als daar niets over te zeggen is.
func _add_row(gang: Gang, member: GangMember, title: String, about: String, health: float, weapon: String, action: Callable) -> void:
	var row := ListScreen.make_cover(action)
	row.custom_minimum_size.y = ROW
	row.draw.connect(func():
		var width := row.size.x
		row.draw_style_box(MenuTheme.box(MenuTheme.CARD.lightened(0.05) if row.is_hovered() else MenuTheme.CARD, MenuTheme.CARD_EDGE), Rect2(0, 0, width, ROW))
		MenuTheme.draw_stripe(row, ROW, Roster.RANK_COLORS[member.rank])
		if gang.type != "":   # spellen van voor de gangtypes
			Mugshot.draw(row, gang.type, Mugshot.key_of(member, gang.type), Rect2(14, 6, 41, 50), gang.color)
		row.draw_string(ThemeDB.fallback_font, Vector2(68, 27), title, HORIZONTAL_ALIGNMENT_LEFT, width - 280, 20, MenuTheme.CREAM)
		row.draw_string(ThemeDB.fallback_font, Vector2(68, 50), about, HORIZONTAL_ALIGNMENT_LEFT, width - 280, 17, MenuTheme.DIM)
		MenuTheme.draw_bar(row, Rect2(width - 200, 27, 90, 9), health, Roster.health_color(health))
		if Weapon.INFO.has(weapon):
			Roster.draw_weapon(row, weapon, Rect2(width - 92, 6, 78, 50))
		else:
			row.draw_string(ThemeDB.fallback_font, Vector2(width - 100, 38), weapon, HORIZONTAL_ALIGNMENT_CENTER, 92, 17, MenuTheme.DIM))
	_list.add_child(row)
