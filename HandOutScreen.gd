class_name HandOutScreen
extends ListScreen

## Kiezen wie een wapen krijgt. Tikken op iemand zet die aan of uit, en met de knoppen bovenaan kies je
## een hele groep tegelijk. Wat niet in voorraad is, wordt meteen gekocht.

var armory: Armory
var gang: Gang
var type: String
var chosen: Array[GangMember] = []
var _rows := {}   # lid -> regel in de lijst
var _summary: Label
var _confirm: Button

## here is wie er op de aangetikte plek staat
static func create(rules: Armory, weapon: String, owner_gang: Gang, here: Array, screen: Vector2,
		on_close: Callable, on_confirm: Callable) -> HandOutScreen:
	var hand_out := HandOutScreen.new("Give out: %s" % Weapon.title(weapon).to_lower(), Figure.GOLD, screen, on_close)
	hand_out.armory = rules
	hand_out.type = weapon
	hand_out.gang = owner_gang
	hand_out._build(here, on_confirm)
	return hand_out

func _build(here: Array, on_confirm: Callable) -> void:
	var members := armory.candidates(gang, type)
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	add_header(header)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	header.add_child(top)
	top.add_child(InventoryScreen.make_picture(type))
	_summary = make_text("", 23)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_summary.custom_minimum_size.y = 100   # anders verspringt de lijst als er een regel bij komt
	top.add_child(_summary)

	var groups := HBoxContainer.new()
	groups.add_theme_constant_override("separation", 8)
	header.add_child(groups)
	_add_group(groups, "Everyone", members)
	_add_group(groups, "Unarmed", members.filter(func(m): return m.weapon == ""))
	_add_group(groups, "This tile", members.filter(func(m): return m in here))
	groups.add_child(make_button("Nobody", _choose.bind([])))

	for member in members:
		var row := Roster.make_row(member, gang)
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook op een regel beginnen met scrollen
		button.pressed.connect(_toggle.bind(member))
		row.add_child(button)
		list.add_child(row)
		_rows[member] = row

	# Bevestigen komt naast de knop om terug te gaan
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	close_button.add_sibling(buttons)
	close_button.text = "Back"
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.reparent(buttons)
	_confirm = make_button("", func(): on_confirm.call(chosen))
	_confirm.add_theme_font_size_override("font_size", 30)
	buttons.add_child(_confirm)

	_choose(members.slice(0, gang.in_stock(type)))   # wat er al ligt, kost niets

func _add_group(groups: HBoxContainer, text: String, members: Array) -> void:
	if not members.is_empty():
		groups.add_child(make_button("%s (%d)" % [text, members.size()], _choose.bind(members)))

## Kiest deze groep, of zoveel daarvan als er geld en voorraad is
func _choose(members: Array) -> void:
	chosen = armory.affordable(gang, type, members)
	_update(members.size() - chosen.size())

func _toggle(member: GangMember) -> void:
	if member in chosen:
		chosen.erase(member)
	else:
		chosen.append(member)
	_update()

func _update(left_out := 0) -> void:
	var deal := armory.plan(gang, type, chosen)
	var forged := Weapon.is_forged(type)
	var lines: Array[String] = ["%d chosen, %d in stock" % [chosen.size(), gang.in_stock(type)]]
	if not deal.buy.is_empty():
		lines.append("Only %d can get one." % gang.in_stock(type) if forged else "%d new for $%d%s" % [
			deal.buy.size(), deal.cost, ", old weapons traded in" if deal.buy.any(func(m): return m.weapon != "") else ""])
	if deal.cost > gang.money:
		lines.append("You only have $%d" % gang.money)
	if deal.stock.any(func(m): return m.weapon != ""):
		lines.append("Weapons they swap go to your inventory")
	if left_out > 0:
		lines.append("Not enough %s for %d more" % ["in stock" if forged else "money", left_out])
	_summary.text = "\n".join(lines)
	_summary.add_theme_color_override("font_color", Color.WHITE if deal.possible else Color(1, 0.6, 0.55))
	_confirm.text = "Give out" if deal.cost == 0 else "Pay $%d" % deal.cost
	_confirm.disabled = chosen.is_empty() or not deal.possible
	for member in _rows:
		var selected: bool = member in chosen
		var row: PanelContainer = _rows[member]
		row.modulate = Color.WHITE if selected else Color(1, 1, 1, 0.5)
		var style: StyleBoxFlat = row.get_theme_stylebox("panel")
		style.border_color = gang.color
		style.set_border_width_all(3 if selected else 0)
