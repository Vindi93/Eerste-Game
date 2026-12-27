class_name MoneyScreen
extends ListScreen

## Scherm waar de speler geld uitgeeft: rekruteren, wapens en gebouwen verbeteren.

const HOME_PICTURE := 260.0   # zo breed is de tekening van een thuisbasis
const GRAY := Color(0.75, 0.75, 0.8)
const GREEN := Color("7ee08a")
const GOLD := Color("ffd76a")

## Nieuwe troepen, met in prices wat elk aantal kost. place is waar ze aankomen, of "" als dat nergens kan.
## talker is wie ze daar verwelkomt, of null.
func add_recruiting(place: String, money: int, prices: Dictionary, talker: GangMember, on_recruit: Callable) -> void:
	var box := add_box("Recruit troops")
	if place == "":
		box.add_child(make_text("You need a home base to recruit. Take one first.", 22, GRAY))
		return
	box.add_child(make_text("They arrive at %s and can move next turn." % place, 22, GRAY))
	var discount := roundi(talker.recruit_discount() * 100) if talker else 0
	box.add_child(make_text("%s is there and has %d charisma: %d%% off." % [talker.short_name, talker.charisma, discount]
		if discount > 0 else "Someone with charisma there makes them cheaper.", 22, GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for amount in prices:
		row.add_child(make_button("%d for $%d" % [amount, prices[amount]], on_recruit.bind(amount), money >= prices[amount]))

## Wapens, met wat het goedkoopste en het duurste nu kosten
func add_weapons(cheapest: int, dearest: int, on_open: Callable) -> void:
	var box := add_box("Melee weapons")
	box.add_child(make_text("Weapons cost $%d to $%d. Buy them in bulk and give them out." % [cheapest, dearest], 22, GRAY))
	box.add_child(make_button("Open inventory", on_open))

func add_building(node: MapNode, note: String, gang: Gang, on_upgrade: Callable) -> void:
	var box := add_box("%s, level %d" % [Building.title(node.building), node.level], node.building, gang.color)
	box.add_child(make_text(Building.description(node.building, node.level, gang), 22, GRAY))
	if note != "":
		box.add_child(make_text(note, 22, GOLD))
	if node.level >= Building.MAX_LEVEL:
		box.add_child(make_text("This is the highest level.", 22, GREEN))
		return
	var cost := Building.upgrade_cost(node.building, node.level, gang)
	box.add_child(make_text("Level %d: %s" % [node.level + 1, Building.description(node.building, node.level + 1, gang)], 22, GREEN))
	box.add_child(make_button("Upgrade for $%d" % cost, on_upgrade.bind(node), gang.money >= cost))

## Een thuisbasis, met wat er nog aan gebouwd kan worden
func add_home(node: MapNode, note: String, gang: Gang, rules: HomeRules, on_build: Callable, on_tear_down: Callable) -> void:
	var box := _add_home_box(node, note, rules.description(node, gang), gang.color)
	var missing := HomeBase.missing(node)
	if missing.is_empty():
		box.add_child(make_text("Everything has been built.", 22, GREEN))
	else:
		box.add_child(make_text(HomeBase.GROWTH[node.design().growth()], 22, GOLD))
	for part in missing:
		var cost := rules.price(node, part, gang)
		var reason := rules.why_not(node, part, gang)
		box.add_child(make_text("%s: %s" % [part.name, HomeBase.describe(part, gang)], 22, GREEN if reason == "" else GRAY))
		if reason != "":
			box.add_child(make_text(reason, 22, GOLD))
		box.add_child(make_button(_build_text(node, part, gang, rules), on_build.bind(node, part), reason == "" and gang.money >= cost))
	if rules.can_tear_down(node):
		for part in HomeBase.built(node):
			box.add_child(make_text("%s: %s" % [part.name, HomeBase.describe(part, gang)], 22, GRAY))
			box.add_child(make_button("Tear down for $%d" % rules.scrap_value(part, gang), on_tear_down.bind(node, part), true))

## Het blok van een thuisbasis, met wat ze oplevert en hoe ze eruitziet
func _add_home_box(node: MapNode, note: String, description: String, color_of_owner: Color) -> VBoxContainer:
	var box := add_box(node.heading(), GangType.icon(node.home.type) if node.home else node.building, color_of_owner)
	box.add_child(make_text(description, 22, GRAY))
	if note != "":
		box.add_child(make_text(note, 22, GOLD))
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(0, HOME_PICTURE * 1.2)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func():
		HomeArt.draw(picture, node.home.type if node.home else "", node.parts, Rect2(0, HOME_PICTURE * 0.2, HOME_PICTURE, HOME_PICTURE)))
	box.add_child(picture)
	return box

func _build_text(node: MapNode, part: Dictionary, gang: Gang, rules: HomeRules) -> String:
	var text := "Build for $%d" % rules.price(node, part, gang)
	match node.design().growth():
		HomeBase.CREDIT:
			text += ", then %d x $%d" % [HomeBase.CREDIT_TURNS, rules.term(part, gang)]
		HomeBase.LABOR:
			text += ", ready in %d turns" % HomeBase.LABOR_TURNS
	return text

## Een lege bouwplot, met een knop om te kiezen wat er komt
func add_plot(node: MapNode, note: String, gang: Gang, on_choose: Callable) -> void:
	var box := add_box(node.title(), node.building, gang.color)
	box.add_child(make_text(note, 22, GRAY))
	box.add_child(make_button("Choose a building", on_choose.bind(node)))

func add_note(text: String) -> void:
	list.add_child(make_text(text, 24, GRAY))
