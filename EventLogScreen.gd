class_name EventLogScreen
extends ListScreen

## Laat EventLog zien, het nieuwste eerst en per beurt bij elkaar. Met de tabs bovenaan kies je een
## soort gebeurtenis. Van grote gevechten en de fight club kun je de opname bekijken zolang die er nog is.

const TABS := {
	"": "All", EventLog.CONQUEST: "Conquests", EventLog.CLUB: "Fight club", EventLog.LEADER: "Leaders", EventLog.BIG: "Big fights",
}
const EMPTY_TEXTS := {
	"": "Nothing has happened yet.", EventLog.CONQUEST: "Nobody has captured anything important yet.",
	EventLog.CLUB: "Nobody has fought in the fight club yet.", EventLog.LEADER: "No Capo, Underboss or Don has fallen yet.",
	EventLog.BIG: "No fight with %d or more people yet." % Battle.BIG_FIGHT,
}
const PAGE := 50               # zoveel vermeldingen tegelijk, een lange lijst is traag op een telefoon
const GRAY := Color(0.75, 0.75, 0.8)
const NO_GANG := Color(0.5, 0.5, 0.55)

var _entries: Array[Dictionary]
var _colors: Array             # kleur van elke bende
var _on_watch: Callable        # krijgt de naam van een opname
var _tab := ""
var _tab_buttons := {}
var _shown := PAGE

func _init(entries: Array[Dictionary], colors: Array, screen: Vector2, on_close: Callable, on_watch: Callable) -> void:
	super("Event log", Figure.GOLD, screen, on_close)
	_entries = entries
	_colors = colors
	_on_watch = on_watch
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	add_header(row)
	for tab in TABS:
		if tab == EventLog.CLUB and not Building.FIGHT_CLUB_OPEN and not entries.any(func(entry): return tab in entry.tags):
			continue
		var button := make_button(TABS[tab], _show_tab.bind(tab))
		button.add_theme_font_size_override("font_size", 22)
		button.focus_mode = Control.FOCUS_NONE
		row.add_child(button)
		_tab_buttons[tab] = button
	_show_tab("")

func _show_tab(tab: String) -> void:
	_tab = tab
	_shown = PAGE
	scroll.scroll_vertical = 0
	for other in _tab_buttons:
		for state in ["normal", "hover", "pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("6b5a1e") if other == tab else Color(0.17, 0.17, 0.22)
			style.border_color = Color.WHITE if other == tab else Color(0.32, 0.32, 0.4)
			style.set_border_width_all(3 if other == tab else 1)
			style.set_corner_radius_all(10)
			style.set_content_margin_all(10)
			_tab_buttons[other].add_theme_stylebox_override(state, style)
	_fill()

func _fill() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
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
			list.add_child(make_label("Turn %d" % turn, 26, Figure.GOLD))
		_add_entry(entry)
	if found.size() > _shown:
		list.add_child(make_button("Show older", func():
			_shown += PAGE
			_fill()))

func _add_entry(entry: Dictionary) -> void:
	var panel := make_panel()
	# Een rand in de kleur van de bende waar het om gaat
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel")
	style.border_color = _colors[entry.gang] if entry.gang >= 0 else NO_GANG
	style.border_width_left = 8
	style.content_margin_left = 22
	list.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(make_text(entry.title, 25))
	if entry.text != "":
		box.add_child(make_text(entry.text, 21, GRAY))
	if BattleRecording.exists(entry.replay):
		box.add_child(make_button("Watch replay", _on_watch.bind(entry.replay), true, Figure.GOLD))
