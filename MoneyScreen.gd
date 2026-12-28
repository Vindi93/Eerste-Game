class_name MoneyScreen
extends ListScreen

## Scherm waar de speler geld uitgeeft: rekruteren, wapens en gebouwen verbeteren.

const HOME_PICTURE := 260.0   # zo breed is de tekening van een thuisbasis
const PART_HEIGHT := 150.0    # en zo hoog die van een onderdeel
const GRAY := MenuTheme.DIM
const GREEN := MenuTheme.GREEN
const GOLD := MenuTheme.GOLD

var income := 0   # wat de speler per beurt krijgt, om te laten zien hoelang sparen duurt

## Nieuwe troepen, met in prices wat elk aantal kost. place is waar ze aankomen, of "" als dat nergens kan.
## talker is wie ze daar verwelkomt, of null.
func add_recruiting(place: String, money: int, prices: Dictionary, talker: GangMember, on_recruit: Callable) -> void:
	var panel := make_panel(MenuTheme.GOLD)
	list.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var title := make_heading("Recruit")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if place == "":
		box.add_child(make_text("You need a home base to recruit. Take one first.", 20, GRAY))
		return
	var discount := roundi(talker.recruit_discount() * 100) if talker else 0
	if discount > 0:
		top.add_child(make_label("%s's charisma: %d%% off" % [talker.short_name, discount], 19, GOLD))
	box.add_child(make_text("They arrive at %s and can move next turn.%s" % [place,
		"" if discount > 0 else " Someone with charisma there makes them cheaper."], 19, GRAY))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for amount in prices:
		row.add_child(make_button("%d troop%s · $%d" % [amount, "" if amount == 1 else "s", prices[amount]], on_recruit.bind(amount), money >= prices[amount], amount == 1))

## De wapens die je kunt kopen, met wat ze nu kosten. Een tik erop opent de inventory.
func add_weapons(prices: Dictionary, unarmed: int, on_open: Callable) -> void:
	add_section("Weapons", "Everyone is armed" if unarmed == 0 else "%d unarmed" % unarmed)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	list.add_child(row)
	for type in prices:
		var panel := make_panel()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.get_theme_stylebox("panel").set_content_margin_all(6)
		row.add_child(panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -4)
		panel.add_child(box)
		var picture := Control.new()
		picture.custom_minimum_size = Vector2(100, 74)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.draw.connect(func(): Roster.draw_weapon(picture, type, Rect2(Vector2(6, 6), picture.size - Vector2(12, 12))))
		box.add_child(picture)
		for label: Label in [make_label(Weapon.short_title(type), 19), make_heading("$%d" % prices[type], GOLD, 24)]:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(label)
		panel.add_child(make_cover(on_open))

func add_building(node: MapNode, note: String, gang: Gang, on_upgrade: Callable) -> void:
	var box := add_box(node.heading(), node.building, gang.color)
	box.add_child(make_text(Building.description(node.building, node.level, gang), 20, GRAY))
	if note != "":
		box.add_child(make_text(note, 20, GOLD))
	if node.level >= Building.MAX_LEVEL:
		box.add_child(make_text("This is the highest level.", 20, GREEN))
		return
	var cost := Building.upgrade_cost(node.building, node.level, gang)
	box.add_child(make_text("Level %d: %s" % [node.level + 1, Building.description(node.building, node.level + 1, gang)], 20, GREEN))
	box.add_child(_make_buy("Upgrade · ", cost, gang.money, on_upgrade.bind(node)))

## Een thuisbasis, met wat er nog aan gebouwd kan worden. with_picture laat ook de hele basis zien.
func add_home(node: MapNode, note: String, gang: Gang, rules: HomeRules, on_build: Callable, on_tear_down: Callable, with_picture := false) -> void:
	if with_picture:
		_add_home_box(node, note, rules.description(node, gang), gang.color)
		add_section("Build")
	else:
		add_section(node.heading(), "$%d per turn" % rules.income(node, gang))
		if note != "":
			list.add_child(make_text(note, 20, GRAY))
	var missing := HomeBase.missing(node)
	if missing.is_empty():
		list.add_child(make_text("Everything has been built.", 20, GREEN))
	else:
		list.add_child(make_text(HomeBase.GROWTH[node.design().growth()], 20, GRAY))
	var grid := _add_grid()
	for part in missing:
		var cost := rules.price(node, part, gang)
		var reason := rules.why_not(node, part, gang)
		var text := HomeBase.describe(part, gang)
		if node.design().growth() == HomeBase.CREDIT:
			text += " After this, %d turns of $%d." % [HomeBase.CREDIT_TURNS, rules.term(part, gang)]
		elif node.design().growth() == HomeBase.LABOR:
			text += " Ready in %d turns." % HomeBase.LABOR_TURNS
		var button := _make_buy("", cost, gang.money, on_build.bind(node, part))
		if reason != "":
			button.text = "$%d" % cost
			button.disabled = true
		_add_part(grid, node, part, text, reason, gang.color, button)
	if rules.can_tear_down(node):
		var built := HomeBase.built(node)
		if built.is_empty():
			return
		add_section("Built so far")
		grid = _add_grid()
		for part in built:
			_add_part(grid, node, part, HomeBase.describe(part, gang), "", gang.color,
				make_button("Tear down · +$%d" % rules.scrap_value(part, gang), on_tear_down.bind(node, part)))

func _add_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	list.add_child(grid)
	return grid

## Een kaartje met één onderdeel van een thuisbasis. reason is waarom het nog niet kan, of "".
func _add_part(grid: GridContainer, node: MapNode, part: Dictionary, text: String, reason: String, color_of_owner: Color, button: Button = null) -> void:
	var panel := make_panel(color_of_owner)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(_make_part_picture(node.home.type if node.home else "", part.id))
	box.add_child(make_text(part.name, 22))
	var about := make_text(text, 18, GRAY)
	about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(about)
	if reason != "":
		box.add_child(make_text(reason, 18, GOLD))
	if button:
		button.custom_minimum_size.y = 56
		button.add_theme_font_size_override("font_size", 23)
		box.add_child(button)

## Een onderdeel van dichtbij, op de grond van de basis waar het bij hoort
static func _make_part_picture(gang_type: String, id: String) -> Control:
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(0, PART_HEIGHT)
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.draw.connect(func():
		var area := HomeArt.area_of(gang_type, id)
		HomeArt.draw_ground(picture, gang_type, Rect2(Vector2.ZERO, picture.size))
		if not area.has_area():
			return
		var width := minf(picture.size.x / area.size.x, picture.size.y / area.size.y) * 0.85
		HomeArt.draw(picture, gang_type, [id], Rect2(picture.size / 2 - area.get_center() * width, Vector2.ONE * width), Color.WHITE, 8))
	return picture

## Een knop met een prijs. Is er te weinig geld, dan staat erbij hoelang sparen nog duurt.
func _make_buy(text: String, cost: int, money: int, action: Callable) -> Button:
	text += "$%d" % cost
	if cost > money and income > 0:
		var turns := ceili(float(cost - money) / income)
		text += " · %d more turn%s" % [turns, "" if turns == 1 else "s"]
	return make_button(text, action, money >= cost, true)

## Het blok van een thuisbasis, met wat ze oplevert en hoe ze eruitziet
func _add_home_box(node: MapNode, note: String, description: String, color_of_owner: Color) -> VBoxContainer:
	var box := add_box(node.heading(), GangType.icon(node.home.type) if node.home else node.building, color_of_owner)
	box.add_child(make_text(description, 20, GRAY))
	if note != "":
		box.add_child(make_text(note, 20, GOLD))
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(0, HOME_PICTURE * 1.2)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func():
		HomeArt.draw(picture, node.home.type if node.home else "", node.parts, Rect2((picture.size.x - ICON - HOME_PICTURE) / 2, HOME_PICTURE * 0.2, HOME_PICTURE, HOME_PICTURE)))
	box.add_child(picture)
	return box

## Een lege bouwplot, met een knop om te kiezen wat er komt
func add_plot(node: MapNode, note: String, gang: Gang, on_choose: Callable) -> void:
	var box := add_box(node.title(), node.building, gang.color)
	box.add_child(make_text(note, 20, GRAY))
	box.add_child(make_button("Choose a building", on_choose.bind(node)))

func add_note(text: String) -> void:
	list.add_child(make_text(text, 21, GRAY))
