class_name InventoryScreen
extends ListScreen

## De wapens van de speler: hoeveel er in voorraad zijn en gedragen worden, met knoppen om er meer te
## kopen, ze uit te delen en te verkopen. De regels staan in Armory.

const PICTURE := Vector2(116, 84)
const PICTURE_LENGTH := 92.0   # zo lang is een wapen hoogstens getekend...
const PICTURE_SCALE := 5.0     # ...maar een klein wapen wordt niet verder vergroot dan dit
const GRAY := MenuTheme.DIM

const LONG_STEP := 5            # vanaf zoveel gaat het aantal met sprongen
const MOST := 50

func add_summary(unarmed: int, total: int) -> void:
	list.add_child(make_text("Everyone has a weapon." if unarmed == 0 else "%d of your %d troops %s unarmed" % [unarmed, total, "is" if unarmed == 1 else "are"],
		20, MenuTheme.GOLD if unarmed > 0 else GRAY))

## price is wat er één kost, 0 als het wapen niet te koop is. amounts onthoudt per wapen hoeveel er
## gekozen is, ook als het scherm opnieuw wordt gemaakt. on_buy krijgt het aantal.
func add_weapon(type: String, gang: Gang, in_use: int, price: int, amounts: Dictionary, can_give: bool,
		on_buy: Callable, on_give: Callable, on_sell: Callable) -> void:
	var stock := gang.in_stock(type)
	var panel := make_panel(MenuTheme.GOLD if stock > 0 else MenuTheme.FIELD_EDGE)
	list.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	top.add_child(make_picture(type))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", -2)
	top.add_child(info)
	info.add_child(make_label(Weapon.title(type), 26))
	info.add_child(make_label(Weapon.bonus_text(type), 19, Roster.WEAPON_COLOR))
	info.add_child(make_label("Carried by %d" % in_use, 19, GRAY))
	var count := VBoxContainer.new()
	count.alignment = BoxContainer.ALIGNMENT_CENTER
	count.add_theme_constant_override("separation", -4)
	top.add_child(count)
	for label: Label in [make_heading(str(stock), MenuTheme.GOLD if stock > 0 else GRAY, 36), make_label("in stock", 18, GRAY)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 84
		count.add_child(label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if price > 0:
		_add_shop(row, type, gang, price, amounts, on_buy)
	else:
		box.add_child(make_text("Not for sale. Only a sword forge makes these.", 20, GRAY))
	box.add_child(row)
	if stock > 0:
		row.add_child(make_button("Sell", on_sell))
	row.add_child(make_button("Give out" if stock > 0 or price == 0 else "Buy for troops", on_give, can_give and (stock > 0 or price > 0),
		stock > 0 and can_give))
	for button in row.get_children():
		if button is Button:
			button.add_theme_font_size_override("font_size", 22)

func _add_shop(row: HBoxContainer, type: String, gang: Gang, price: int, amounts: Dictionary, on_buy: Callable) -> void:
	var buy := make_button("", func(): on_buy.call(amounts.get(type, 1)))
	var steps: Array[Stepper] = []   # zodat update erbij kan
	var update := func():
		var amount: int = amounts.get(type, 1)
		buy.text = "BUY $%d" % (price * amount)
		buy.disabled = gang.money < price * amount
		steps[0].show_value(amount, amount > 1, amount < MOST)
	steps.append(Stepper.new(func(by):
		var amount: int = amounts.get(type, 1)
		# 1, 2, 3, 4, 5, 10, 15...
		var step := LONG_STEP if amount > LONG_STEP or (amount == LONG_STEP and by > 0) else 1
		amounts[type] = amount + by * step
		update.call()))
	row.add_child(steps[0])
	row.add_child(buy)
	update.call()

static func make_picture(type: String) -> Control:
	var picture := Panel.new()
	picture.custom_minimum_size = PICTURE
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = MenuTheme.TRACK
	style.set_corner_radius_all(8)
	picture.add_theme_stylebox_override("panel", style)
	picture.draw.connect(func():
		var area := GrittyLook.prop_area(type)
		var zoom := minf(PICTURE_SCALE, PICTURE_LENGTH / area.size.x)
		var turn := Transform2D(-0.45, Vector2.ONE * zoom, 0, PICTURE / 2)
		picture.draw_set_transform_matrix(turn.translated_local(-area.get_center()))
		GrittyLook.draw_prop(picture, type))
	return picture
