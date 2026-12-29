class_name EventLogScreen
extends ListScreen

## Laat EventLog zien, het nieuwste eerst en per beurt bij elkaar. Met de tabs links kies je een
## soort gebeurtenis. Van grote gevechten en de fight club kun je de opname bekijken zolang die er nog is.

const TABS := {
	"": "All", EventLog.CONQUEST: "Conquests", EventLog.CLUB: "Fight club", EventLog.LEADER: "Leaders", EventLog.BIG: "Big fights",
}
const EMPTY_TEXTS := {
	"": "Nothing has happened yet.", EventLog.CONQUEST: "Nobody has captured anything important yet.",
	EventLog.CLUB: "Nobody has fought in the fight club yet.", EventLog.LEADER: "No Capo, Underboss or Don has fallen yet.",
	EventLog.BIG: "No fight with %d or more people yet." % Battle.BIG_FIGHT,
}
const PAGE := 50               # zoveel vermeldingen tegelijk, een lange lijst is traag
const GRAY := MenuTheme.DIM
const SMALL_FACE := Vector2(56, 70)
const NO_GANG := Color(0.5, 0.5, 0.55)

var _entries: Array[Dictionary]
var _gangs: Array[Gang]
var _on_watch: Callable        # krijgt de naam van een opname
var _tab := ""
var _shown := PAGE

func _init(entries: Array[Dictionary], gangs: Array[Gang], screen: Vector2, on_close: Callable, on_watch: Callable) -> void:
	super("Event log", Figure.GOLD, screen, on_close)
	_entries = entries
	_gangs = gangs
	_on_watch = on_watch
	var titles := TABS.duplicate()
	if not Building.FIGHT_CLUB_OPEN and not entries.any(func(entry): return EventLog.CLUB in entry.tags):
		titles.erase(EventLog.CLUB)
	split([270, 1])
	add_section("Show")
	add_tabs(titles, _show_tab)
	use_column(1)
	_show_tab("")

func _show_tab(tab: String) -> void:
	_tab = tab
	_shown = PAGE
	scroll.scroll_vertical = 0
	open_tab(tab)
	_fill()

func _fill() -> void:
	clear_list()
	var found := _entries.filter(func(entry): return _tab == "" or _tab in entry.tags)
	found.reverse()
	if found.is_empty():
		var line := make_text(EMPTY_TEXTS[_tab], 24, GRAY)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(line)
	var turn := -1
	for entry in found.slice(0, _shown):
		if entry.turn != turn:
			turn = entry.turn
			add_section("Turn %d" % turn)
			start_grid(2)
		_add_entry(entry)
	_grid = null
	if found.size() > _shown:
		list.add_child(make_button("Show older", func():
			_shown += PAGE
			_fill()))

func _add_entry(entry: Dictionary) -> void:
	var gang: Gang = _gangs[entry.gang] if entry.gang >= 0 else null
	var color := gang.color if gang else NO_GANG
	var panel := make_panel(color)
	put(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	if gang:
		row.add_child(make_face(gang.type, don_of(gang.type), color, SMALL_FACE))
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	row.add_child(box)
	box.add_child(make_text(entry.title, 22))
	if entry.text != "":
		box.add_child(make_text(entry.text, 19, GRAY))
	if BattleRecording.exists(entry.replay):
		var watch := make_button("Replay", _on_watch.bind(entry.replay), true, true)
		watch.custom_minimum_size = Vector2(124, 60)
		watch.size_flags_horizontal = Control.SIZE_SHRINK_END
		watch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(watch)
