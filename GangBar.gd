class_name GangBar
extends Button

## Strook boven de kaart met per bende het aantal troepen en de inkomsten per beurt.
## Aantikken opent het hele overzicht, zie GangScreen.

const HEIGHT := 78.0
const PADDING := 14.0
const FADED := Color("8a8496")

var _entries: Array[Dictionary] = []   # per bende: name, color, alive, troops en income
var _font := FontVariation.new()

func _init(width: float) -> void:
	size = Vector2(width, HEIGHT)
	focus_mode = Control.FOCUS_NONE
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.5
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("e4e0ea") if state == "pressed" else Color.WHITE
		style.set_corner_radius_all(22)
		add_theme_stylebox_override(state, style)

func show_gangs(entries: Array[Dictionary]) -> void:
	_entries = entries
	queue_redraw()

func _draw() -> void:
	var column := (size.x - PADDING * 2) / maxi(1, _entries.size())
	for i in range(_entries.size()):
		_draw_gang(_entries[i], PADDING + column * i, column)

func _draw_gang(entry: Dictionary, x: float, width: float) -> void:
	var color: Color = entry.color if entry.alive else FADED.lightened(0.4)
	var stripe := StyleBoxFlat.new()
	stripe.bg_color = color
	stripe.set_corner_radius_all(3)
	draw_style_box(stripe, Rect2(x, 15, 6, HEIGHT - 30))

	var left := x + 13
	var space := width - 17
	draw_string(ThemeDB.fallback_font, Vector2(left, 33), entry.name, HORIZONTAL_ALIGNMENT_LEFT, space, 19,
		Color("5a5468") if entry.alive else FADED)
	if not entry.alive:
		draw_string(ThemeDB.fallback_font, Vector2(left, 60), "Defeated", HORIZONTAL_ALIGNMENT_LEFT, space, 19, FADED)
		return
	# Een poppetje betekent troepen, het bedrag is wat er per beurt bij komt
	draw_circle(Vector2(left + 6, 47), 4.5, CityMap.INK, true, -1, true)
	var body := StyleBoxFlat.new()
	body.bg_color = CityMap.INK
	body.corner_radius_top_left = 6
	body.corner_radius_top_right = 6
	draw_style_box(body, Rect2(left, 53, 12, 8))
	var troops := str(entry.troops)
	draw_string(_font, Vector2(left + 16, 61), troops, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CityMap.INK)
	var money_x := left + 16 + _font.get_string_size(troops, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 9
	draw_string(_font, Vector2(money_x, 61), "+$%d" % entry.income, HORIZONTAL_ALIGNMENT_LEFT,
		x + width - money_x, 21, Color("2f7d46"))
