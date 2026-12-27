class_name FightOddsScreen
extends ListScreen

## Hoe vaak elke bende wint als hetzelfde gevecht vele keren wordt uitgerekend.

signal more_pressed

const AMOUNTS := [20, 50, 100]
const GRAY := Color(0.75, 0.75, 0.8)

var goal: int = AMOUNTS[0]
var _gangs: Array[Gang] = []
var _wins: Array[int] = []
var _left: Array[int] = []     # hoeveel er samen nog stonden in de gewonnen gevechten
var _done := 0
var _progress: Label
var _bars: Array[ProgressBar] = []
var _texts: Array[Label] = []

func _init(gangs: Array[Gang], screen: Vector2, on_close: Callable) -> void:
	super("Who would win?", Figure.GOLD, screen, on_close)
	close_button.text = "Back"
	_gangs = gangs
	_progress = make_text("", 24, GRAY)
	list.add_child(_progress)
	for gang in gangs:
		_wins.append(0)
		_left.append(0)
		var box := add_box(gang.gang_name, GangType.icon(gang.type), gang.color)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 26
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part in ["background", "fill"]:
			var style := StyleBoxFlat.new()
			style.bg_color = gang.color if part == "fill" else Color(0.1, 0.1, 0.13)
			style.set_corner_radius_all(8)
			bar.add_theme_stylebox_override(part, style)
		box.add_child(bar)
		_bars.append(bar)
		var text := make_text("", 22)
		box.add_child(text)
		_texts.append(text)
	var choices := AMOUNTS.map(func(amount): return ["%d more" % amount, false, true, func():
		goal += amount
		_update()
		more_pressed.emit()])
	list.add_child(make_choices(choices, 3, Color.WHITE))
	_update()

func is_done() -> bool:
	return _done >= goal

func add_result(winner: int, standing: int) -> void:
	_wins[winner] += 1
	_left[winner] += standing
	_done += 1
	_update()

func _update() -> void:
	_progress.text = "%d fights, with new people every time." % _done if is_done() else "Working it out: fight %d of %d..." % [_done + 1, goal]
	for i in range(_gangs.size()):
		var part := 100.0 * _wins[i] / maxi(1, _done)
		_bars[i].value = part
		_texts[i].text = "Wins %d%% (%d of %d)" % [roundi(part), _wins[i], _done]
		if _wins[i] > 0:
			_texts[i].text += ", with %.1f still standing on average" % (float(_left[i]) / _wins[i])
