class_name FightResultScreen
extends ListScreen

## De uitslag van een eigen gevecht: wie won, en hoe elke bende het deed.

const FACE := Vector2(84, 105)
const GRAY := Color(0.75, 0.75, 0.8)

func _init(sides: Array[FightSide], winner: FightSide, deadly: bool, screen: Vector2, on_close: Callable, on_again: Callable) -> void:
	super("%s win!" % winner.gang.gang_name, winner.gang.color.lightened(0.35), screen, on_close)
	close_button.text = "Change the fight"
	add_main_button("Fight again", on_again)
	var order := sides.duplicate()
	order.sort_custom(func(a, b): return _score(a, winner) > _score(b, winner))
	for side: FightSide in order:
		_add_side(side, deadly)

static func _score(side: FightSide, winner: FightSide) -> int:
	return 1000000000 if side == winner else side.total_kills() * 100000 + side.total_damage()

func _add_side(side: FightSide, deadly: bool) -> void:
	var box := add_box(side.gang.gang_name, GangType.icon(side.gang.type), side.gang.color)
	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for entry in [["%d of %d" % [side.standing.size(), side.members.size()], "Still standing"],
			[str(side.total_kills()), "Kills" if deadly else "Knockouts"], [str(side.total_damage()), "Damage done"]]:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", -4)
		cell.add_child(make_label(entry[0], 28))
		cell.add_child(make_label(entry[1], 20, GRAY))
		grid.add_child(cell)
	var best := side.best()
	box.add_child(make_fighter(best, side.gang, "Best fighter: %s\n%s, level %d\n%s, %d damage" % [
		best.name, best.rank_name, best.level, kills_text(side.kills[best], deadly), side.damage[best]]))
	if not side.standing.is_empty() and side.standing.size() < side.members.size():
		var names := side.standing.map(func(m): return m.short_name)
		box.add_child(make_text("Standing: " + ", ".join(names), 20, GRAY))

static func kills_text(amount: int, deadly := true) -> String:
	return "%d %s%s" % [amount, "kill" if deadly else "knockout", "" if amount == 1 else "s"]

## Een mugshot met tekst ernaast
static func make_fighter(member: GangMember, gang: Gang, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var face := Control.new()
	face.custom_minimum_size = FACE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.draw.connect(func(): Mugshot.draw(face, gang.type, Mugshot.key_of(member, gang.type), Rect2(Vector2.ZERO, FACE), gang.color))
	row.add_child(face)
	var label := make_text(text, 22, Figure.GOLD)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return row
