class_name StatsScreen
extends ListScreen

## Alle statistieken van de speler, vanuit het hoofdmenu. GameStats telt ze en PlayerStats bewaart ze.

const OVERVIEW := "overview"
const OWN := "own"
const RIVALS := "rivals"
const GAMES := "games"
const CUSTOM := "custom"
const TABS := {OVERVIEW: "Overview", OWN: "My gangs", RIVALS: "Rivals", GAMES: "Games", CUSTOM: "Custom"}

const GRAY := MenuTheme.DIM
const GOOD := MenuTheme.GREEN
const BAD := MenuTheme.ORANGE
const RING := 180.0
const PAGE := 30               # zoveel spellen tegelijk in de lijst
const FAIR_FIGHTS := 5         # met minder gevechten zegt een percentage nog niets
const SPENT := {
	GameStats.RECRUITS: "New troops", GameStats.WEAPONS: "Weapons", GameStats.BUILDINGS: "New buildings",
	GameStats.UPGRADES: "Upgrades", GameStats.HOME: "Home base",
}

var _games := PlayerStats.all_games()
var _total := PlayerStats.total(_games)
var _shown := PAGE

func _init(screen: Vector2, on_close: Callable) -> void:
	super("Stats", Figure.GOLD, screen, on_close)
	split([270, 1])
	add_section("Show")
	add_tabs(TABS, _show_tab)
	use_column(1)
	_show_tab(OVERVIEW)

func _show_tab(tab: String) -> void:
	_shown = PAGE
	scroll.scroll_vertical = 0
	_fill(tab)

func _fill(tab: String) -> void:
	open_tab(tab)
	use_column(1)
	clear_list()
	match tab:
		CUSTOM:
			_fill_custom()
		_ when _games.is_empty():
			_add_note("Nothing here yet. A game counts from its second turn.")
		OVERVIEW:
			_fill_overview()
		OWN:
			_fill_own()
		RIVALS:
			_fill_rivals()
		GAMES:
			_fill_games()

# ---------- Tabs ----------

func _fill_overview() -> void:
	var won := _with_result(_games, GameStats.WON)
	var lost := _with_result(_games, GameStats.LOST)
	var ended := won.size() + lost.size()
	# Drie kolommen, zo verdeeld dat ze ongeveer even lang zijn
	var parts := HBoxContainer.new()
	parts.add_theme_constant_override("separation", 14)
	list.add_child(parts)
	var use_part := func():
		list = VBoxContainer.new()
		list.add_theme_constant_override("separation", 12)
		_shape_column(list, 1)
		parts.add_child(list)
	use_part.call()
	_add_win_ring()
	var box := add_box("Games")
	add_numbers(box, [
		[_number(_games.size()), "Played"], [_number(won.size()), "Won", GOOD], [_number(lost.size()), "Lost", BAD],
		[_percent(won.size(), ended), "Win rate"], [_number(_games.size() - ended), "Not finished"], [_number(PlayerStats.best_streak(_games)), "Best win streak"],
		[_number(_total.turns), "Turns"], [_number(roundi(float(_total.turns) / _games.size())), "Turns per game"], [_time(_total.seconds), "Time played"],
		[_number(_games.map(func(g): return g.turns).max()), "Longest game (turns)"],
		["-" if won.is_empty() else _number(won.map(func(g): return g.turns).min()), "Fastest win (turns)"],
		[_number(_got("gangs_beaten")), "Gangs beaten"],
	])

	use_part.call()
	box = add_box("Fights")
	add_numbers(box, [
		[_number(_got("flawless")), "Won without losses"], [_number(_got("outnumbered_wins")), "Won outnumbered"], [_number(_record("fight_size")), "Biggest fight (people)"],
	])

	box = add_box("Kills")
	add_numbers(box, [
		[_number(_got("kills")), "Kills"], [_number(_got("losses")), "Own losses"], [_ratio(_got("kills"), _got("losses")), "Kills per loss"],
		[_number(_got("dons_killed")), "Dons killed"], [_number(_got("dons_lost")), "Own Dons lost"], [_number(_record("fight_kills")), "Most in one fight"],
		[_number(_got("damage_dealt")), "Damage done"], [_number(_got("damage_taken")), "Damage taken"],
	] + ([[_number(_got("knockouts")), "Knockouts"]] if _got("knockouts") > 0 else []))
	if not _total.best.is_empty():
		var best: Dictionary = _total.best
		box.add_child(make_text("Deadliest member: %s, %s of %s, level %d, %s" % [
			best.name, best.rank, _title(best.get("gang", "")), best.level, _amount(best.kills, "kill")], 22, Figure.GOLD))

	if not _total.kills_with.is_empty():
		box = add_box("Kills by weapon")
		_add_bars(box, _total.kills_with, _tool_title)

	use_part.call()
	box = add_box("City")
	add_numbers(box, [
		[_number(_got("blocks_taken")), "Blocks taken"], [_number(_got("blocks_lost")), "Blocks lost"], [_number(_record("blocks")), "Most at once"],
		[_number(_got("buildings_taken")), "Buildings taken"], [_number(_got("homes_taken")), "Home bases taken"], [_number(_got("built")), "Buildings built"],
		[_number(_got("upgrades")), "Upgrades"], [_number(_got("parts_built")), "Home base parts"],
	])

	box = add_box("People")
	add_numbers(box, [
		[_number(_got("recruits")), "Recruits"], [_number(_got("promotions")), "Promotions"], [_number(_record("members")), "Biggest gang"],
		[_number(_got("joined")), "Switched to you"], [_number(_got("deserted")), "Switched to rivals"],
	])

	box = add_box("Money")
	add_numbers(box, [
		[_money(_got("earned")), "Earned"], [_money(_total.spent.values().reduce(func(a, b): return a + b, 0)), "Spent"], [_money(_record("money")), "Most at once"],
		[_money(_record("income")), "Best income"],
	])
	_add_bars(box, _total.spent, func(what): return SPENT.get(what, what), _money)

	use_column(1)
	var partial := _games.filter(func(g): return g.partial).size()
	if partial > 0:
		_add_note("%s started before the game kept statistics. Of the time before that, only the turns count." % _amount(partial, "game"))

## Met welke bendes de speler speelde
func _fill_own() -> void:
	var gangs := {}   # type -> alles van de spellen met die bende bij elkaar
	for game in _games:
		gangs.get_or_add(game.gang, []).append(game)
	var rows := []
	for type in gangs:
		var games: Array = gangs[type]
		var sum := PlayerStats.total(games)
		rows.append({"type": type, "games": games.size(), "wins": _with_result(games, GameStats.WON).size(),
			"losses": _with_result(games, GameStats.LOST).size(), "turns": sum.turns, "count": sum.count})
	_sort_rows(rows)
	_add_highlights(rows, [["Most fights", "fights"], ["Most fights won", "fights_won"], ["Most kills", "kills"], ["Most own losses", "losses"]])
	start_grid(3)
	for row in rows:
		var box := _add_gang(row.type)
		add_numbers(box, [
			[_number(row.games), "Games"], [_number(row.wins), "Won"], [_number(row.losses), "Lost"],
			[_number(row.count.get("fights", 0)), "Fights"], [_number(row.count.get("fights_won", 0)), "Fights won"], [_number(row.turns), "Turns"],
			[_number(row.count.get("kills", 0)), "Kills"], [_number(row.count.get("losses", 0)), "Own losses"], [_number(row.count.get("gangs_beaten", 0)), "Gangs beaten"],
		])
		_add_win_bar(box, row)

## Tegen welke bendes de speler vocht
func _fill_rivals() -> void:
	var rows := []
	for type in GangType.INFO.keys() + _total.versus.keys().filter(func(t): return not GangType.INFO.has(t)):
		var met := _games.filter(func(g): return type in g.rivals).size()
		if met > 0 or _total.versus.has(type):
			rows.append({"type": type, "met": met, "count": _total.versus.get(type, {})})
	_sort_rows(rows)
	_add_highlights(rows, [["Most fights", "fights"], ["Most kills", "kills"], ["Killed most of yours", "losses"], ["Beat you most", "beat_you"]])
	start_grid(3)
	for row in rows:
		var box := _add_gang(row.type)
		var count: Dictionary = row.count
		add_numbers(box, [
			[_number(count.get("fights", 0)), "Fights"], [_number(count.get("fights_won", 0)), "You won"], [_number(row.met), "Games against"],
			[_number(count.get("kills", 0)), "You killed"], [_number(count.get("losses", 0)), "They killed"], [_number(count.get("dons_killed", 0)), "Dons killed"],
			[_number(count.get("blocks_taken", 0)), "Blocks taken"], [_number(count.get("blocks_lost", 0)), "Blocks lost"], [_number(count.get("gangs_beaten", 0)), "Times beaten"],
		])
		_add_win_bar(box, row)
		if count.get("beat_you", 0) > 0:
			box.add_child(make_text("They took out your gang %s." % _amount(count.beat_you, "time"), 22, BAD))

func _fill_games() -> void:
	start_grid(3)
	for game in _games.slice(0, _shown):
		var box := _add_gang(game.gang)
		var result := "Not finished"
		var color := GRAY
		if game.result == GameStats.WON:
			result = "Won"
			color = GOOD
		elif game.result == GameStats.LOST:
			result = "Lost"
			color = BAD
		box.add_child(make_text("%s, %s" % [result, _amount(game.turns, "turn")], 24, color))
		if not game.partial:
			box.add_child(make_text("%d of %s won, %s, %s lost" % [game.count.get("fights_won", 0), _amount(game.count.get("fights", 0), "fight"),
				_amount(game.count.get("kills", 0), "kill"), _number(game.count.get("losses", 0))], 22))
		var about := [_date(game.started), "map " + game.map]
		if game.seconds > 0:
			about.append(_time(game.seconds) + " played")
		box.add_child(make_text(", ".join(about), 20, GRAY))
		box.add_child(make_text("Against " + ", ".join(game.rivals.map(_title)), 20, GRAY))
	_grid = null
	if _games.size() > _shown:
		list.add_child(make_button("Show older", func():
			_shown += PAGE
			_fill(GAMES)))

func _fill_custom() -> void:
	var data := PlayerStats.custom()
	if data.fights == 0:
		_add_note("No custom fights yet. Click Custom fight in the main menu to set one up.")
		return
	add_numbers(add_box("Custom fights"), [[_number(data.fights), "Fights"], [_number(data.tournaments), "Tournaments"]])
	var rows := []
	for type in data.gangs:
		rows.append({"type": type, "count": data.gangs[type].merged({"fights_won": data.gangs[type].get("won", 0)})})
	_sort_rows(rows)
	_add_highlights(rows, [["Most fights", "fights"], ["Most fights won", "won"], ["Took down the most", "beaten"], ["Most tournaments won", "cups"]])
	start_grid(3)
	for row in rows:
		var box := _add_gang(row.type)
		add_numbers(box, [
			[_number(row.count.get("fights", 0)), "Fights"], [_number(row.count.won), "Won"], [_number(row.count.get("cups", 0)), "Cups"],
			[_number(row.count.beaten), "Took down"], [_number(row.count.lost), "Own losses"], [_ratio(row.count.beaten, row.count.lost), "Per loss"],
		])
		_add_win_bar(box, row)
	_grid = null
	_add_note("Fights from Simulate do not count.")

# ---------- Onderdelen ----------

func _add_note(text: String) -> void:
	var note := make_text(text, 22, GRAY)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(note)

func _add_gang(type: String) -> VBoxContainer:
	return add_gang_box(_title(type), type, _color(type))

## Welke bende ergens het hoogst in staat. Elke regel is [tekst, teller].
func _add_highlights(rows: Array, lines: Array) -> void:
	var texts := []
	for line in lines:
		var best: Dictionary = rows.reduce(func(a, b): return b if b.count.get(line[1], 0) > a.count.get(line[1], 0) else a)
		if best.count.get(line[1], 0) > 0:
			texts.append([line[0], best.type, _number(best.count[line[1]])])
	var fair := rows.filter(func(row): return row.count.get("fights", 0) >= FAIR_FIGHTS)
	if not fair.is_empty():
		var best: Dictionary = fair.reduce(func(a, b): return b if _win_part(b) > _win_part(a) else a)
		texts.append(["Best win rate", best.type, "%d%%" % roundi(_win_part(best) * 100)])
	if texts.is_empty():
		return
	var box := add_box("Highlights")
	for text in texts:
		var row := HBoxContainer.new()
		box.add_child(row)
		var label := make_label(text[0], 22, GRAY)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(make_label("%s: %s" % [_title(text[1]), text[2]], 22, _color(text[1]).lightened(0.35)))

func _add_win_bar(box: VBoxContainer, row: Dictionary) -> void:
	if row.count.get("fights", 0) == 0:
		return
	box.add_child(make_bar(_win_part(row), _color(row.type)))
	box.add_child(make_text("%d%% of fights won" % roundi(_win_part(row) * 100), 20, GRAY))

## Een balk per soort, de grootste bovenaan. namer maakt van de sleutel een tekst.
func _add_bars(box: VBoxContainer, values: Dictionary, namer: Callable, writer := _number) -> void:
	var keys := values.keys()
	keys.sort_custom(func(a, b): return values[a] > values[b])
	for key in keys:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		var label := make_label(namer.call(key), 20)
		label.custom_minimum_size.x = 150
		row.add_child(label)
		var line := make_bar(float(values[key]) / values[keys[0]], MenuTheme.GOLD, 12)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(line)
		var number := make_label(writer.call(values[key]), 20)
		number.custom_minimum_size.x = 70
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)

## Een ring die laat zien welk deel van de gevechten gewonnen is, met ernaast de aantallen
func _add_win_ring() -> void:
	var panel := make_panel(MenuTheme.EDGE)
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	panel.add_child(row)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2.ONE * RING
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func():
		var middle := Vector2.ONE * RING / 2
		var part := float(_got("fights_won")) / maxi(1, _got("fights"))
		ring.draw_arc(middle, RING / 2 - 14, 0, TAU, 64, MenuTheme.EDGE if _got("fights") > 0 else MenuTheme.TRACK, 20, true)
		if part > 0:
			ring.draw_arc(middle, RING / 2 - 14, -PI / 2, -PI / 2 + TAU * part, 64, MenuTheme.GOLD, 20, true)
		ring.draw_string(TitleLogo.FONT, middle + Vector2(-60, 12), _percent(_got("fights_won"), _got("fights")), HORIZONTAL_ALIGNMENT_CENTER, 120, 40, MenuTheme.CREAM)
		ring.draw_string(ThemeDB.fallback_font, middle + Vector2(-60, 34), "fights won", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, GRAY))
	row.add_child(ring)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(lines)
	for entry in [
		[_number(_got("fights_won")), "of %s fights won" % _number(_got("fights"))],
		[_number(_got("attacks_won")), "of %s attacks won" % _number(_got("attacks"))],
		[_number(_got("defenses_won")), "of %s defenses won" % _number(_got("defenses"))],
		[_number(_record("streak")), "wins in a row"],
	]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(make_label(entry[0], 22, MenuTheme.GOLD))
		line.add_child(make_label(entry[1], 22))
		lines.add_child(line)

# ---------- Rekenen en schrijven ----------

func _with_result(games: Array, result: String) -> Array:
	return games.filter(func(g): return g.result == result)

func _got(key: String) -> int:
	return _total.count.get(key, 0)

func _record(key: String) -> int:
	return _total.peak.get(key, 0)

## De bende met de meeste gevechten bovenaan
func _sort_rows(rows: Array) -> void:
	rows.sort_custom(func(a, b): return a.count.get("fights", 0) > b.count.get("fights", 0))

func _win_part(row: Dictionary) -> float:
	return float(row.count.get("fights_won", 0)) / maxi(1, row.count.get("fights", 0))

## Spellen van voor de gangtypes hebben een bende zonder type
func _title(type: String) -> String:
	return GangType.title(type) if GangType.INFO.has(type) else "Old gangs"

func _color(type: String) -> Color:
	return GangType.INFO[type].color if GangType.INFO.has(type) else Color(0.5, 0.5, 0.55)

func _tool_title(tool: String) -> String:
	if tool == GameStats.OBJECT:
		return "Objects"
	return Weapon.title(tool) if Weapon.INFO.has(tool) else "Bare hands"

## 12345 wordt 12,345
func _number(value: int) -> String:
	var text := str(absi(value))
	var place := text.length() - 3
	while place > 0:
		text = text.insert(place, ",")
		place -= 3
	return "-" + text if value < 0 else text

func _money(value: int) -> String:
	return "$" + _number(value)

func _amount(value: int, what: String) -> String:
	return "%s %s%s" % [_number(value), what, "" if value == 1 else "s"]

func _percent(part: int, all: int) -> String:
	return "-" if all == 0 else "%d%%" % roundi(100.0 * part / all)

func _ratio(part: int, all: int) -> String:
	return "-" if all == 0 else "%.1f" % (float(part) / all)

func _time(seconds: int) -> String:
	var minutes := seconds / 60
	return "%dh %dm" % [minutes / 60, minutes % 60] if minutes >= 60 else "%dm" % minutes

func _date(unix: int) -> String:
	var bias: int = Time.get_time_zone_from_system().bias * 60
	var day := Time.get_datetime_dict_from_unix_time(unix + bias)
	return "%02d-%02d-%d" % [day.day, day.month, day.year]
