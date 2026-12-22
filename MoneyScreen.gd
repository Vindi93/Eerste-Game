class_name MoneyScreen
extends ListScreen

## Scherm waar de speler geld uitgeeft: rekruteren, wapens en gebouwen verbeteren.

const GRAY := Color(0.75, 0.75, 0.8)
const ICON := 80.0

## Nieuwe troepen, met in prices wat elk aantal kost. place is waar ze aankomen, of "" als dat nergens kan.
func add_recruiting(place: String, money: int, prices: Dictionary, on_recruit: Callable) -> void:
	var box := _add_box("Recruit troops")
	if place == "":
		box.add_child(make_text("You need a villa to recruit. Take one first.", 22, GRAY))
		return
	box.add_child(make_text("They arrive at %s and can move next turn." % place, 22, GRAY))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for amount in prices:
		row.add_child(make_button("%d for $%d" % [amount, prices[amount]], on_recruit.bind(amount), money >= prices[amount]))

func add_weapons(on_open: Callable) -> void:
	var box := _add_box("Melee weapons")
	box.add_child(make_text("Weapons cost $%d to $%d. Choose who gets one." % [
		Weapon.INFO.values()[0].price, Weapon.INFO.values()[-1].price], 22, GRAY))
	box.add_child(make_button("Arm your troops", on_open))

func add_building(node: MapNode, note: String, money: int, gang_color: Color, on_upgrade: Callable) -> void:
	var box := _add_box("%s, level %d" % [Building.title(node.building), node.level], node.building, gang_color)
	box.add_child(make_text(Building.description(node.building, node.level), 22, GRAY))
	if note != "":
		box.add_child(make_text(note, 22, Color("ffd76a")))
	if node.level >= Building.MAX_LEVEL:
		box.add_child(make_text("This is the highest level.", 22, Color("7ee08a")))
		return
	var cost := Building.upgrade_cost(node.building, node.level)
	box.add_child(make_text("Level %d: %s" % [node.level + 1, Building.description(node.building, node.level + 1)], 22, Color("7ee08a")))
	box.add_child(make_button("Upgrade for $%d" % cost, on_upgrade.bind(node), money >= cost))

func add_note(text: String) -> void:
	list.add_child(make_text(text, 24, GRAY))

func _add_box(title: String, icon := "", icon_color := Color.WHITE) -> VBoxContainer:
	var panel := make_panel()
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	if icon != "":
		var picture := Control.new()
		picture.custom_minimum_size = Vector2.ONE * ICON
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.draw.connect(func():
			var style := StyleBoxFlat.new()
			style.bg_color = icon_color
			style.set_corner_radius_all(16)
			picture.draw_style_box(style, Rect2(0, 0, ICON, ICON))
			BuildingIcon.draw(picture, icon, Vector2.ONE * ICON / 2, 48, Color.WHITE, icon_color))
		row.add_child(picture)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	row.add_child(box)
	box.add_child(make_label(title, 28))
	return box
