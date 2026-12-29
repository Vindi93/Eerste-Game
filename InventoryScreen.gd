class_name InventoryScreen
extends ListScreen

## De wapens van de speler. Links staat hoeveel er in voorraad zijn en gedragen worden, met knoppen om te
## kopen en te verkopen. Klik je een wapen aan, dan kies je rechts wie het krijgt. Wat niet in voorraad is,
## wordt daarbij meteen gekocht. De regels staan in Armory.

const PICTURE := Vector2(180, 130)
const GRAY := MenuTheme.DIM
const LONG_STEP := 5            # vanaf zoveel gaat het aantal met sprongen
const MOST := 50

static var _type := ""          # het gekozen wapen, ook als het scherm opnieuw wordt gemaakt

var armory: Armory
var gang: Gang
var chosen: Array[GangMember] = []
var _members: Array[GangMember]
var _here: Array                # wie er op de aangeklikte plek staat
var _cards := {}                # wapen -> kaartje
var _rows := {}                 # lid -> regel
var _summary: Label
var _confirm: Button
var _footer: HBoxContainer

static func create(rules: Armory, owner_gang: Gang, members: Array[GangMember], here: Array, screen: Vector2, on_close: Callable) -> InventoryScreen:
	var inventory := InventoryScreen.new("Inventory", Figure.GOLD, screen, on_close)
	inventory.armory = rules
	inventory.gang = owner_gang
	inventory._members = members
	inventory._here = here
	inventory.split([1, 1.15])
	inventory._add_weapons()
	inventory._add_footer()
	inventory._select(_type)
	return inventory

# ---------- Links: de voorraad ----------

func _add_weapons() -> void:
	use_column(0)
	var unarmed := _members.filter(func(m): return m.weapon == "").size()
	add_section("Weapons", "Everyone has a weapon" if unarmed == 0 else "%d of your %d troops %s unarmed" % [unarmed, _members.size(), "is" if unarmed == 1 else "are"])
	var types := armory.shown_types(gang, _members)
	if _type not in types:   # het eerste waar je iets mee kunt
		var useful := types.filter(func(type): return gang.in_stock(type) > 0 and not armory.candidates(gang, type).is_empty())
		_type = useful[-1] if not useful.is_empty() else types[0]
	for type in types:
		_add_weapon(type)

func _add_weapon(type: String) -> void:
	var stock := gang.in_stock(type)
	var panel := make_panel(MenuTheme.GOLD if stock > 0 else MenuTheme.FIELD_EDGE)
	list.add_child(panel)
	_cards[type] = panel
	panel.add_child(make_cover(_select.bind(type)))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size.y = 150
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	row.add_child(_make_picture(type))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	info.add_child(make_text(Weapon.title(type), 27))
	info.add_child(make_text(Weapon.bonus_text(type), 20, Roster.WEAPON_COLOR))
	info.add_child(make_label("Carried by %d" % _members.filter(func(m): return m.weapon == type).size(), 20, GRAY))
	var count := VBoxContainer.new()
	count.alignment = BoxContainer.ALIGNMENT_CENTER
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count.add_theme_constant_override("separation", -4)
	row.add_child(count)
	for label: Label in [make_heading(str(stock), MenuTheme.GOLD if stock > 0 else GRAY, 44), make_label("in stock", 18, GRAY)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 90
		count.add_child(label)
	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x = 320
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 10)
	row.add_child(actions)
	if Weapon.is_forged(type):
		actions.add_child(make_text("Not for sale. Only a sword forge makes these.", 19, GRAY))
	else:
		_add_shop(actions, type)
	var sell := make_button("Sell", armory.ask_sell.bind(type), stock > 0)
	sell.custom_minimum_size.y = 58
	actions.add_child(sell)

func _add_shop(actions: Container, type: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	actions.add_child(row)
	var price := armory.price_of(gang, type)
	var buy := make_button("", armory.buy_shown.bind(type))
	buy.custom_minimum_size.y = 58
	var steps: Array[Stepper] = []   # zodat update erbij kan
	var update := func():
		var amount := armory.amount_of(type)
		buy.text = "BUY $%d" % (price * amount)
		buy.disabled = gang.money < price * amount
		steps[0].show_value(amount, amount > 1, amount < MOST)
	steps.append(Stepper.new(func(by):
		var amount := armory.amount_of(type)
		# 1, 2, 3, 4, 5, 10, 15...
		var step := LONG_STEP if amount > LONG_STEP or (amount == LONG_STEP and by > 0) else 1
		armory.set_amount(type, amount + by * step)
		update.call()))
	row.add_child(steps[0])
	row.add_child(buy)
	update.call()

static func _make_picture(type: String) -> Control:
	var picture := Control.new()
	picture.custom_minimum_size = PICTURE
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func():
		picture.draw_style_box(MenuTheme.box(MenuTheme.TRACK, MenuTheme.TRACK), Rect2(Vector2.ZERO, PICTURE))
		Roster.draw_weapon(picture, type, Rect2(Vector2.ZERO, PICTURE).grow(-12), -0.35, 5.0))
	return picture

# ---------- Rechts: uitdelen ----------

func _add_footer() -> void:
	use_column(1)
	_footer = HBoxContainer.new()
	_footer.add_theme_constant_override("separation", 20)
	scroll.add_sibling(_footer)
	_summary = make_text("", 22)
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_footer.add_child(_summary)
	_confirm = make_button("", func(): armory.give_shown(_type, chosen), true, true)
	_confirm.custom_minimum_size.y = 84
	_footer.add_child(_confirm)

## Laat zien wie dit wapen kan krijgen
func _select(type: String) -> void:
	_type = type
	for other in _cards:
		mark_card(_cards[other], other == type)
	use_column(1)
	clear_list()
	_rows.clear()
	scroll.scroll_vertical = 0
	var members := armory.candidates(gang, type)
	var can_give := not members.is_empty() and (gang.in_stock(type) > 0 or not Weapon.is_forged(type))
	add_section("Give out: " + Weapon.title(type), "Click someone to choose them" if can_give else "")
	_footer.visible = can_give
	if not can_give:
		list.add_child(make_text("Everyone already carries this or something better." if members.is_empty() else "You have none in stock.", 22, GRAY))
		return
	var groups := HBoxContainer.new()
	groups.add_theme_constant_override("separation", 8)
	list.add_child(groups)
	_add_group(groups, "Everyone", members)
	_add_group(groups, "Unarmed", members.filter(func(m): return m.weapon == ""))
	_add_group(groups, "This block", members.filter(func(m): return m in _here))
	groups.add_child(make_button("Nobody", _choose.bind([])))
	start_grid(2)
	for member in members:
		var row := Roster.make_row(member, gang, true)
		row.add_child(make_cover(_toggle.bind(member)))
		put(row)
		_rows[member] = row
	_choose(members.slice(0, gang.in_stock(type)))   # wat er al ligt, kost niets

func _add_group(groups: HBoxContainer, text: String, members: Array) -> void:
	if not members.is_empty():
		groups.add_child(make_button("%s (%d)" % [text, members.size()], _choose.bind(members)))

## Kiest deze groep, of zoveel daarvan als er geld en voorraad is
func _choose(members: Array) -> void:
	chosen = armory.affordable(gang, _type, members)
	_update(members.size() - chosen.size())

func _toggle(member: GangMember) -> void:
	if member in chosen:
		chosen.erase(member)
	else:
		chosen.append(member)
	_update()

func _update(left_out := 0) -> void:
	var deal := armory.plan(gang, _type, chosen)
	var forged := Weapon.is_forged(_type)
	var lines: Array[String] = ["%d chosen, %d in stock" % [chosen.size(), gang.in_stock(_type)]]
	if not deal.buy.is_empty():
		lines.append("Only %d can get one." % gang.in_stock(_type) if forged else "%d new for $%d%s" % [
			deal.buy.size(), deal.cost, ", old weapons traded in" if deal.buy.any(func(m): return m.weapon != "") else ""])
	if deal.cost > gang.money:
		lines.append("You only have $%d" % gang.money)
	if deal.stock.any(func(m): return m.weapon != ""):
		lines.append("Weapons they swap go to your inventory")
	if left_out > 0:
		lines.append("Not enough %s for %d more" % ["in stock" if forged else "money", left_out])
	_summary.text = "\n".join(lines)
	_summary.add_theme_color_override("font_color", MenuTheme.CREAM if deal.possible else MenuTheme.ORANGE)
	_confirm.text = "GIVE OUT" if deal.cost == 0 else "PAY $%d AND GIVE OUT" % deal.cost
	_confirm.disabled = chosen.is_empty() or not deal.possible
	for member in _rows:
		mark_row(_rows[member], member in chosen, MenuTheme.GOLD)
