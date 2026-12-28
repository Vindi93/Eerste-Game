class_name GangScreen
extends ListScreen

## Scherm waarop je tijdens het spel ziet hoe elke bende ervoor staat, met haar sterktes en zwaktes.

const GOOD := Color("7ee08a")
const BAD := Color("f0a35e")
const MUGSHOT := Vector2(96, 120)
const GRAY := MenuTheme.DIM

## Laat zien hoe een bende in dit spel ervoor staat. stats komt uit MapController._stats_of().
## don_place is waar haar Don is, en on_go brengt je naar die plek.
func add_standing(gang: Gang, stats: Dictionary, don_place: MapNode, on_go: Callable) -> void:
	var box := add_box(gang.gang_name, GangType.icon(gang.type), gang.color)
	if not stats.alive:
		box.add_child(make_text("Defeated", 22, GRAY))
		return
	if gang.is_rogue:
		box.add_child(make_text("Their gang fell apart. %s left, out for revenge on %s." % [
			stats.troops, "you" if gang.revenge_on.is_player else gang.revenge_on.name_with_the], 22, GRAY))
		return
	if gang.is_player:
		box.add_child(make_text("This is your gang", 22, Color("ffd76a")))

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for entry in [
		[str(stats.troops), "Troops"], ["+$%d" % stats.income, "Income"], ["$%d" % gang.money, "Money"],
		[str(stats.blocks), "Blocks"], [str(stats.buildings), "Buildings"], [str(stats.wounded), "Wounded"],
	]:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", -4)
		cell.add_child(make_label(entry[0], 30))
		cell.add_child(make_label(entry[1], 20, GRAY))
		grid.add_child(cell)
	if stats.don:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var mugshot := Control.new()
		mugshot.custom_minimum_size = MUGSHOT
		mugshot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mugshot.draw.connect(func():
			Mugshot.draw(mugshot, gang.type, Mugshot.key_of(stats.don, gang.type), Rect2(Vector2.ZERO, MUGSHOT), gang.color))
		row.add_child(mugshot)
		var text := "Don: %s, level %d" % [stats.don.name, stats.don.level]
		if stats.don.character != "":
			text += "\n" + GangDesign.of(gang.type).don(stats.don.character).get("story", "")
		var label := make_text(text.strip_edges(), 22, Figure.GOLD)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		box.add_child(make_place(don_place, on_go))
	var heirs: Array = stats.heirs.map(func(m): return "%s (%s)" % [m.name, m.rank_name])
	box.add_child(make_text("Next in line: " + ("nobody" if heirs.is_empty() else ", ".join(heirs)), 22, Figure.GOLD))
	if gang.type != "":   # spellen van voor de gangtypes
		_add_traits(box, gang.type)

func _add_traits(box: VBoxContainer, type: String) -> void:
	for line in GangType.strengths(type):
		box.add_child(make_text("+  " + line, 22, GOOD))
	for line in GangType.weaknesses(type):
		box.add_child(make_text("–  " + line, 22, BAD))
