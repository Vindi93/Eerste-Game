class_name BuildingScreen
extends MoneyScreen

## Scherm met alles over één gebouw op de kaart: van wie het is, wat het doet, en bij een thuisbasis alle
## onderdelen. Is het van de speler, dan komen de knoppen van MoneyScreen erbij, zie MapController._open_building.
## De functies met view laten alleen zien wat er is.

const PICTURE := Vector2(220, 260)
enum Side { INFO, PARTS }

## Links het gebouw zelf, rechts de onderdelen of wat er kan komen
func use_sides() -> void:
	split([700, 1])

## Van wie het is en wie er staat, in de kleur van die bende
func add_owner(text: String, gang: Gang) -> void:
	var label := make_text(text, 22, gang.color.lightened(0.35) if gang else GRAY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(label)

func view_home(node: MapNode, note: String, gang: Gang, rules: HomeRules) -> void:
	add_picture(node, note, gang, rules)
	use_column(Side.PARTS)
	var built := HomeBase.built(node)
	var others := node.design().parts().filter(func(p): return p.id not in node.parts)
	if not built.is_empty():
		_add_parts("Built so far", built, node, gang, true)
	if not others.is_empty():
		_add_parts("Not built yet", others, node, gang, false)

## Hoe een thuisbasis eruitziet en wat ze oplevert
func add_picture(node: MapNode, note: String, gang: Gang, rules: HomeRules) -> void:
	_add_home_box(node, note, rules.description(node, gang), gang.color)

func _add_parts(title: String, parts: Array[Dictionary], node: MapNode, gang: Gang, is_built: bool) -> void:
	add_section(title)
	start_grid(4)
	for part in parts:
		_add_part(node, part, HomeBase.describe(part, gang), "", GREEN if is_built else gang.color, _make_built() if is_built else null)

func view_building(node: MapNode, note: String, gang: Gang) -> void:
	var box := add_box(node.heading(), node.building, gang.color if node.owner else PlacePanel.NOBODY)
	box.add_child(make_text(Building.description(node.building, node.level, gang), 20, GRAY))
	if note != "":
		box.add_child(make_text(note, 20, GOLD))
	if node.look >= 0:   # in oude spellen kiest de kaart zelf een ontwerp
		var picture := Control.new()
		picture.custom_minimum_size = PICTURE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		picture.draw.connect(func():
			BuildingArt.draw(picture, node.builder, node.building, node.look, Rect2(0, PICTURE.y - PICTURE.x, PICTURE.x, PICTURE.x)))
		box.add_child(picture)
	for level in range(node.level + 1, Building.MAX_LEVEL + 1):
		box.add_child(make_text("Level %d: %s" % [level, Building.description(node.building, level, gang)], 20, GREEN))
	if node.level >= Building.MAX_LEVEL:
		box.add_child(make_text("This is the highest level.", 20, GREEN))

func view_plot(node: MapNode, note: String, gang: Gang) -> void:
	var box := add_box(node.title(), node.building, gang.color if node.owner else PlacePanel.NOBODY)
	box.add_child(make_text(Building.description(node.building, 1), 20, GRAY))
	if note != "":
		box.add_child(make_text(note.strip_edges(), 20, GOLD))
	use_column(Side.PARTS)
	add_section("If you take this plot, you can build")
	start_grid(2)

## Een gebouw dat hier kan komen als de speler de plot verovert. problem is waarom dat niet kan, of "".
func view_option(type: String, cost: int, problem: String, gang: Gang) -> void:
	var box := add_box("%s, $%d" % [Building.title(type), cost], type, gang.color)
	box.add_child(make_text(Building.description(type, 1, gang), 20, GRAY))
	if problem != "":
		box.add_child(make_text(problem, 20, GOLD))
