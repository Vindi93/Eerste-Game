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
		var row := Roster.make_row(member, gang, true)
		row.add_child(make_cover(_toggle.bind(member)))
		list.add_child(row)
		_rows[member] = row

	_confirm = add_main_button("", func(): on_confirm.call(chosen))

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
	_summary.add_theme_color_override("font_color", MenuTheme.CREAM if deal.possible else MenuTheme.ORANGE)
	_confirm.text = "GIVE OUT" if deal.cost == 0 else "PAY $%d" % deal.cost
	_confirm.disabled = chosen.is_empty() or not deal.possible
	for member in _rows:
		mark_row(_rows[member], member in chosen, gang.color)
