class_name MoneyScreen
extends ListScreen

## Scherm waar de speler geld uitgeeft: rekruteren, wapens en gebouwen verbeteren.

const GRAY := Color(0.75, 0.75, 0.8)

## Nieuwe troepen, met in prices wat elk aantal kost. place is waar ze aankomen, of "" als dat nergens kan.
## talker is wie ze daar verwelkomt, of null.
func add_recruiting(place: String, money: int, prices: Dictionary, talker: GangMember, on_recruit: Callable) -> void:
	var box := add_box("Recruit troops")
	if place == "":
		box.add_child(make_text("You need a villa to recruit. Take one first.", 22, GRAY))
		return
	box.add_child(make_text("They arrive at %s and can move next turn." % place, 22, GRAY))
	var discount := roundi(talker.recruit_discount() * 100) if talker else 0
	box.add_child(make_text("%s is there and has %d charisma: %d%% off." % [talker.short_name, talker.charisma, discount]
		if discount > 0 else "Someone with charisma at the villa makes them cheaper.", 22, Color("ffd76a")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for amount in prices:
		row.add_child(make_button("%d for $%d" % [amount, prices[amount]], on_recruit.bind(amount), money >= prices[amount]))

func add_weapons(gang: Gang, on_open: Callable) -> void:
	var box := add_box("Melee weapons")
	box.add_child(make_text("Weapons cost $%d to $%d. Choose who gets one." % [
		gang.adjusted(Weapon.INFO.values()[0].price, "weapon_cost"),
		gang.adjusted(Weapon.INFO.values()[-1].price, "weapon_cost")], 22, GRAY))
	box.add_child(make_button("Arm your troops", on_open))

func add_building(node: MapNode, note: String, gang: Gang, on_upgrade: Callable) -> void:
	var box := add_box("%s, level %d" % [Building.title(node.building), node.level], node.building, gang.color)
	box.add_child(make_text(Building.description(node.building, node.level, gang), 22, GRAY))
	if note != "":
		box.add_child(make_text(note, 22, Color("ffd76a")))
	if node.level >= Building.MAX_LEVEL:
		box.add_child(make_text("This is the highest level.", 22, Color("7ee08a")))
		return
	var cost := Building.upgrade_cost(node.building, node.level, gang)
	box.add_child(make_text("Level %d: %s" % [node.level + 1, Building.description(node.building, node.level + 1, gang)], 22, Color("7ee08a")))
	box.add_child(make_button("Upgrade for $%d" % cost, on_upgrade.bind(node), gang.money >= cost))

func add_note(text: String) -> void:
	list.add_child(make_text(text, 24, GRAY))
