class_name MoneyScreen
extends ListScreen

## Scherm waar de speler geld uitgeeft. Links rekruteren, wapens en wat elk gebouw oplevert, rechts de
## thuisbasis en de andere gebouwen om te verbeteren.

const HOME_PICTURE := 260.0   # zo breed is de tekening van een thuisbasis
const PART_HEIGHT := 130.0    # en zo hoog die van een onderdeel
const GRAY := MenuTheme.DIM
const GREEN := MenuTheme.GREEN
const GOLD := MenuTheme.GOLD

const SIGN := 64.0            # het teken van een gebouw
const SIDE := 580
enum Column { SIDE, BUILDINGS }

var income := 0   # wat de speler per beurt krijgt, om te laten zien hoelang sparen duurt

## Nieuwe troepen, met in prices wat elk aantal kost. place is waar ze aankomen, of "" als dat nergens kan.
## talker is wie ze daar verwelkomt, of null.
func add_recruiting(place: String, money: int, prices: Dictionary, talker: GangMember, on_recruit: Callable) -> void:
	var panel := make_panel(MenuTheme.GOLD)
	list.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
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

## De wapens die je kunt kopen, met wat ze nu kosten. Een klik erop opent de inventory.
func add_weapons(prices: Dictionary, unarmed: int, on_open: Callable) -> void:
	add_section("Weapons", "Everyone is armed" if unarmed == 0 else "%d unarmed" % unarmed)
	start_grid(4)
	for type in prices:
		put(Roster.make_weapon_card(type, "$%d" % prices[type], on_open))
	_grid = null
	list.add_child(make_button("Open inventory", on_open))

## Wat elk gebouw per beurt oplevert, elk als [naam, bedrag]
func add_income(entries: Array) -> void:
	add_section("Income per turn", "%s$%d" % ["-" if income < 0 else "+", absi(income)])
	var panel := make_panel(GREEN)
	list.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	if entries.is_empty():
		box.add_child(make_text("Nothing brings in money yet.", 20, GRAY))
	for entry in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var label := make_text(entry[0], 20)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var amount: int = entry[1]
		row.add_child(make_label("-$%d" % -amount if amount < 0 else "+$%d" % amount if amount > 0 else "$0", 20,
			MenuTheme.ORANGE if amount < 0 else GREEN if amount > 0 else GRAY))

func add_building(node: MapNode, note: String, gang: Gang, on_upgrade: Callable) -> void:
	var panel := make_panel(gang.color)
	put(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	box.add_child(top)
	top.add_child(_make_sign(node.building, gang.color, Vector2.ONE * SIGN))
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -2)
	titles.add_child(make_heading(Building.title(node.building), GOLD, 25))
	titles.add_child(make_label("Level %d of %d" % [node.level, Building.MAX_LEVEL], 18))
	top.add_child(titles)
	box.add_child(make_text(Building.description(node.building, node.level, gang), 18, GRAY))
	if note != "":
		box.add_child(make_text(note, 18, GOLD))
	if node.level >= Building.MAX_LEVEL:
		box.add_child(_push_down(make_text("This is the highest level.", 18, GREEN)))
		return
	box.add_child(_push_down(make_text("Level %d: %s" % [node.level + 1, Building.description(node.building, node.level + 1, gang)], 18, GREEN)))
	box.add_child(_small(_make_buy("Upgrade · ", Building.upgrade_cost(node.building, node.level, gang), gang.money, on_upgrade.bind(node))))

## Laat dit de rest van het kaartje vullen, zodat de knoppen van alle kaartjes naast elkaar staan
static func _push_down(label: Label) -> Label:
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return label

static func _small(button: Button) -> Button:
	button.custom_minimum_size.y = 56
	button.add_theme_font_size_override("font_size", 22)
	return button

## Een thuisbasis met al haar onderdelen: wat er al staat en wat er nog gebouwd kan worden
func add_home(node: MapNode, note: String, gang: Gang, rules: HomeRules, on_build: Callable, on_tear_down: Callable) -> void:
	var missing := HomeBase.missing(node)
	var parts := HomeBase.built(node) + missing
	add_section(node.heading(), "$%d per turn  ·  %d of %d parts built" % [rules.income(node, gang), parts.size() - missing.size(), parts.size()])
	var growth: String = "Everything has been built." if missing.is_empty() else HomeBase.GROWTH[node.design().growth()]
	list.add_child(make_text(("%s %s" % [note, growth]).strip_edges(), 20, GRAY))
	start_grid(4)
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
		_add_part(node, part, text, reason, gang.color, button)
	for part in HomeBase.built(node):
		_add_part(node, part, HomeBase.describe(part, gang), "", GREEN,
			make_button("Tear down · +$%d" % rules.scrap_value(part, gang), on_tear_down.bind(node, part)) if rules.can_tear_down(node) else _make_built())

static func _make_built() -> Label:
	var label := make_heading("Built", GREEN, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size.y = 56
	return label

## Een kaartje met één onderdeel van een thuisbasis. reason is waarom het nog niet kan, of "".
## below komt onderaan, zoals een knop om het te kopen.
func _add_part(node: MapNode, part: Dictionary, text: String, reason: String, stripe: Color, below: Control = null) -> void:
	var panel := make_panel(stripe)
	put(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(_make_part_picture(node.home.type if node.home else "", part.id))
	box.add_child(make_text(part.name, 22))
	box.add_child(_push_down(make_text(text, 18, GRAY)))
	if reason != "":
		box.add_child(make_text(reason, 18, GOLD))
	if below:
		box.add_child(_small(below) if below is Button else below)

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
