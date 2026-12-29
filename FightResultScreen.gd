class_name FightResultScreen
extends ListScreen

## De uitslag van een eigen gevecht: wie won, hoe elke bende het deed en wie de meesten uitschakelde.

const GRAY := MenuTheme.DIM
const TOP := 6                 # zoveel vechters staan er in de lijst
const SMALL_FACE := Vector2(54, 67)

func _init(sides: Array[FightSide], winner: FightSide, deadly: bool, screen: Vector2, on_close: Callable, on_again: Callable) -> void:
	super("Result", Figure.GOLD, screen, on_close)
	split([1.2, 1])
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var picture := make_winner( winner, "%s win" % winner.gang.gang_name,
		"%d of %d still standing" % [winner.standing.size(), winner.members.size()], 600)
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(picture)
	use_column(1)
	add_actions([["Change fight", _go_back, false], ["Rematch", on_again, true]])
	var order := sides.duplicate()
	order.sort_custom(func(a, b): return _score(a, winner) > _score(b, winner))
	add_section("Gangs")
	start_grid(2)
	for side: FightSide in order:
		put(_make_side(side, deadly))
	_grid = null
	_add_top(sides, deadly)

static func _score(side: FightSide, winner: FightSide) -> int:
	return 1000000000 if side == winner else side.total_kills() * 100000 + side.total_damage()

## De winnaar groot in beeld
static func make_winner(side: FightSide, title: String, text: String, height: float) -> GangTile:
	var don := don_of(side.gang.type)
	for m in side.members:
		if m.is_don and m.character != "":
			don = m.character
	var tile := GangTile.new(side.gang.type, don, side.gang.color, height)
	tile.add_title(title, 72 if title.length() < 18 else 50, MenuTheme.GOLD)
	tile.add_line(text, 22)
	return tile

func _make_side(side: FightSide, deadly: bool) -> PanelContainer:
	var panel := make_panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.draw.connect(func(): panel.draw_rect(Rect2(0, 0, panel.size.x, 5), side.gang.color))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := make_heading(side.gang.gang_name, MenuTheme.CREAM, 25)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(title)
	box.add_child(make_text("%d of %d standing" % [side.standing.size(), side.members.size()], 19))
	box.add_child(make_bar(float(side.standing.size()) / side.members.size(), side.gang.color, 10))
	box.add_child(make_text("%s\n%d damage" % [kills_text(side.total_kills(), deadly), side.total_damage()], 19, GRAY))
	return panel

func _add_top(sides: Array[FightSide], deadly: bool) -> void:
	var fighters := []   # [personage, bende, hoeveel, schade]
	for side in sides:
		for m in side.members:
			if side.kills.get(m, 0) > 0:
				fighters.append([m, side.gang, side.kills[m], side.damage.get(m, 0)])
	if fighters.is_empty():
		return
	fighters.sort_custom(func(a, b): return a[2] > b[2] if a[2] != b[2] else a[3] > b[3])
	var box := add_box("Most kills" if deadly else "Most knockouts")
	for fighter in fighters.slice(0, TOP):
		box.add_child(make_fighter(fighter[0], fighter[1], fighter[2]))

static func kills_text(amount: int, deadly := true) -> String:
	return "%d %s%s" % [amount, "kill" if deadly else "knockout", "" if amount == 1 else "s"]

## Een vechter met rechts hoeveel vijanden die uitschakelde
static func make_fighter(member: GangMember, gang: Gang, amount: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(make_face(gang.type, Mugshot.key_of(member, gang.type), gang.color, SMALL_FACE))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", -2)
	texts.add_child(make_label(member.name, 23))
	texts.add_child(make_label("%s, level %d, %s" % [member.rank_name, member.level, gang.gang_name], 18, GRAY))
	row.add_child(texts)
	row.add_child(make_heading(str(amount), MenuTheme.GOLD, 34))
	return row
