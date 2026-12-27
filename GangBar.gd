class_name GangBar
extends Button

## Lijstje onder de menuknop met per bende het aantal troepen en de inkomsten per beurt. Wie aan de
## beurt is, heeft een gekleurde achtergrond. Aantikken opent het hele overzicht, zie GangScreen.

const WIDTH := 184.0
const PADDING := 8.0
const ROW := 42.0          # hoogte per bende, bij heel veel bendes wordt dat minder
const MIN_ROW := 30.0
const FADED := Color("8a8496")

var _entries: Array[Dictionary] = []   # per bende: name, short, color, alive, troops en income
var _current := 0                      # welke bende aan de beurt is
var _row := ROW
var _font := FontVariation.new()

## Past zoveel bendes onder elkaar, het liefst binnen deze hoogte
func _init(count: int, max_height: float) -> void:
	_row = clampf((max_height - PADDING * 2) / maxi(1, count), MIN_ROW, ROW)
	size = Vector2(WIDTH, _row * count + PADDING * 2)
	focus_mode = Control.FOCUS_NONE
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.5
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("e4e0ea") if state == "pressed" else Color.WHITE
		style.set_corner_radius_all(18)
		add_theme_stylebox_override(state, style)

func show_gangs(entries: Array[Dictionary], current: int) -> void:
	_entries = entries
	_current = current
	queue_redraw()

func _draw() -> void:
	for i in range(_entries.size()):
		_draw_gang(_entries[i], PADDING + _row * i, i == _current)

func _draw_gang(entry: Dictionary, top: float, is_current: bool) -> void:
	if is_current:
		var back := StyleBoxFlat.new()
		back.bg_color = entry.color.lerp(Color.WHITE, 0.72)
		back.set_corner_radius_all(9)
		draw_style_box(back, Rect2(5, top, size.x - 10, _row))
	var stripe := StyleBoxFlat.new()
	stripe.bg_color = entry.color if entry.alive else FADED.lightened(0.4)
	stripe.set_corner_radius_all(3)
	draw_style_box(stripe, Rect2(11, top + 5, 6, _row - 10))

	var left := 24.0
	var space := size.x - left - 10
	var title_size := roundi(_row * 0.38)
	var title: String = entry.name
	if entry.short != "" and _title_width(title, title_size) > space:
		title = entry.short
	while title_size > 10 and _title_width(title, title_size) > space:
		title_size -= 1
	draw_string(ThemeDB.fallback_font, Vector2(left, top + _row * 0.42), title, HORIZONTAL_ALIGNMENT_LEFT, space, title_size,
		Color("5a5468") if entry.alive else FADED)
	var baseline := top + _row * 0.86
	var font_size := roundi(_row * 0.43)
	if not entry.alive:
		draw_string(ThemeDB.fallback_font, Vector2(left, baseline), "Defeated", HORIZONTAL_ALIGNMENT_LEFT, space, title_size, FADED)
		return
	# Een poppetje betekent troepen, het bedrag is wat er per beurt bij komt
	draw_circle(Vector2(left + 5, baseline - 10), 3.6, CityMap.INK, true, -1, true)
	var body := StyleBoxFlat.new()
	body.bg_color = CityMap.INK
	body.corner_radius_top_left = 5
	body.corner_radius_top_right = 5
	draw_style_box(body, Rect2(left, baseline - 5.5, 10, 6))
	var troops := str(entry.troops)
	var income := "+$%d" % entry.income if not entry.rogue else ""   # rogues verdienen niets
	# Grote getallen worden iets kleiner geschreven, want een afgekapt bedrag zou niet kloppen
	while font_size > 10 and 14 + _width(troops, font_size) + 10 + _width(income, font_size) > space:
		font_size -= 1
	draw_string(_font, Vector2(left + 14, baseline), troops, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, CityMap.INK)
	draw_string(_font, Vector2(left + 14 + _width(troops, font_size) + 10, baseline), income,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("2f7d46"))

func _title_width(text: String, font_size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

func _width(text: String, font_size: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
