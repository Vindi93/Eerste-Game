class_name InventoryScreen
extends ListScreen

## De wapens van de speler: hoeveel er in voorraad zijn en gedragen worden, met knoppen om er meer te
## kopen, ze uit te delen en te verkopen. De regels staan in Armory.

const PICTURE := Vector2(116, 84)
const PICTURE_LENGTH := 92.0   # zo lang is een wapen hoogstens getekend...
const PICTURE_SCALE := 3.2     # ...maar een klein wapen wordt niet verder vergroot dan dit
const GRAY := Color(0.75, 0.75, 0.8)

func add_summary(unarmed: int, total: int) -> void:
	var text := "Everyone has a weapon." if unarmed == 0 else "%d of your %d troops %s no weapon." % [unarmed, total, "has" if unarmed == 1 else "have"]
	var line := make_text(text, 24, Figure.GOLD if unarmed > 0 else GRAY)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(line)

## prices is wat elk aantal kost, leeg als het wapen niet te koop is
func add_weapon(type: String, gang: Gang, in_use: int, prices: Dictionary, can_give: bool,
		on_buy: Callable, on_give: Callable, on_sell: Callable) -> void:
	var stock := gang.in_stock(type)
	var panel := make_panel()
	list.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	top.add_child(make_picture(type))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 0)
	top.add_child(info)
	info.add_child(make_label(Weapon.title(type), 28))
	info.add_child(make_label(Weapon.bonus_text(type), 21, Roster.WEAPON_COLOR))
	info.add_child(make_label("Carried by %d" % in_use, 21, GRAY))
	var count := VBoxContainer.new()
	count.alignment = BoxContainer.ALIGNMENT_CENTER
	count.add_theme_constant_override("separation", -6)
	top.add_child(count)
	for label: Label in [make_label(str(stock), 40, Figure.GOLD if stock > 0 else GRAY), make_label("in stock", 19, GRAY)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 90
		count.add_child(label)

	if not prices.is_empty():
		var shop := _add_row(box)
		for amount in prices:
			shop.add_child(make_button("Buy %d\n$%d" % [amount, prices[amount]], on_buy.bind(amount), gang.money >= prices[amount]))
	else:
		box.add_child(make_text("Not for sale. Only a sword forge makes these.", 21, GRAY))
	var actions := _add_row(box)
	actions.add_child(make_button("Give out" if stock > 0 or prices.is_empty() else "Buy for troops", on_give, can_give and (stock > 0 or not prices.is_empty()),
		Figure.GOLD if stock > 0 and can_give else Color.WHITE))
	actions.add_child(make_button("Sell", on_sell, stock > 0))

func _add_row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	return row

static func make_picture(type: String) -> Control:
	var picture := Panel.new()
	picture.custom_minimum_size = PICTURE
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = BattleGround.STREET
	style.set_corner_radius_all(8)
	picture.add_theme_stylebox_override("panel", style)
	picture.draw.connect(func():
		var area := GrittyLook.prop_area(type)
		var zoom := minf(PICTURE_SCALE, PICTURE_LENGTH / area.size.x)
		var turn := Transform2D(-0.45, Vector2.ONE * zoom, 0, PICTURE / 2)
		picture.draw_set_transform_matrix(turn.translated_local(-area.get_center()))
		GrittyLook.draw_prop(picture, type))
	return picture
