class_name FightOddsScreen
extends ListScreen

## Hoe vaak elke bende wint als hetzelfde gevecht vele keren wordt uitgerekend.

signal more_pressed

const AMOUNTS := [20, 50, 100]
const GRAY := MenuTheme.DIM

var goal: int = AMOUNTS[0]
var _gangs: Array[Gang] = []
var _wins: Array[int] = []
var _left: Array[int] = []     # hoeveel er samen nog stonden in de gewonnen gevechten
var _done := 0
var _progress: Label
var _bars: Array[Control] = []
var _numbers: Array[Label] = []
var _texts: Array[Label] = []

func _init(gangs: Array[Gang], screen: Vector2, on_close: Callable) -> void:
	super("Who would win?", Figure.GOLD, screen, on_close)
	_gangs = gangs
	_progress = make_text("", 24, GRAY)
	list.add_child(_progress)
	for gang in gangs:
		_wins.append(0)
		_left.append(0)
		var box := add_gang_box(gang.gang_name, gang.type, gang.color)
		var title: Label = box.get_child(0)
		var top := HBoxContainer.new()
		title.replace_by(top)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		var number := make_heading("", MenuTheme.CREAM, 36)
		top.add_child(number)
		_numbers.append(number)
		var bar_control := Control.new()
		bar_control.custom_minimum_size.y = 16
		bar_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_control.draw.connect(func(): MenuTheme.draw_bar(bar_control, Rect2(Vector2.ZERO, bar_control.size), _part(_bars.find(bar_control)), gang.color))
		box.add_child(bar_control)
		_bars.append(bar_control)
		var text := make_text("", 20, GRAY)
		box.add_child(text)
		_texts.append(text)
	var choices := AMOUNTS.map(func(amount): return ["%d more" % amount, false, true, func():
		goal += amount
		_update()
		more_pressed.emit()])
	list.add_child(make_choices(choices, 3))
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
		_bars[i].queue_redraw()
		_numbers[i].text = "%d%%" % roundi(_part(i) * 100)
		_texts[i].text = "Won %d of %d" % [_wins[i], _done]
		if _wins[i] > 0:
			_texts[i].text += ", with %.1f still standing on average" % (float(_left[i]) / _wins[i])

func _part(index: int) -> float:
	return float(_wins[index]) / maxi(1, _done)
