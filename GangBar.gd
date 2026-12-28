class_name GangBar
extends Button

## Rij onder de bovenste balk met per bende het gezicht van haar Don, het aantal troepen en de inkomsten
## per beurt. Wie aan de beurt is, licht op. Aantikken opent het hele overzicht, zie GangScreen.

const HEIGHT := 82.0
const PADDING := 8.0
const GAP := 6.0
const MAX_CHIP := 170.0    # op een breed scherm worden de vakken niet breder dan dit
const FACE := Vector2(40, 50)
const FADED := Color("6a6178")

var _entries: Array[Dictionary] = []   # per bende: type, color, alive, troops, income, rogue en face
var _current := 0                      # welke bende aan de beurt is
var _bold := FontVariation.new()

func _init(width: float) -> void:
	size = Vector2(width, HEIGHT)
	focus_mode = Control.FOCUS_NONE
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.5
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("0f0d1e", 0.94)
		add_theme_stylebox_override(state, style)

func show_gangs(entries: Array[Dictionary], current: int) -> void:
	_entries = entries
	_current = current
	queue_redraw()

func _draw() -> void:
	if _entries.is_empty():
		return
	var width := minf(MAX_CHIP, (size.x - PADDING * 2 + GAP) / _entries.size() - GAP)
	for i in range(_entries.size()):
		_draw_gang(_entries[i], Rect2(PADDING + (width + GAP) * i, PADDING, width, HEIGHT - PADDING * 2), i == _current)

func _draw_gang(entry: Dictionary, chip: Rect2, is_current: bool) -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = MenuTheme.CARD.lerp(entry.color, 0.38) if is_current else Color("1c1830")
	back.border_color = entry.color if entry.alive else FADED
	back.border_width_bottom = 5
	back.set_corner_radius_all(4)
	draw_style_box(back, chip)

	# Met heel veel bendes is er alleen plek voor een smaller gezicht
	var face := Rect2(chip.position + Vector2(5, 5), FACE)
	if chip.size.x < 95:
		face = Rect2(chip.position + Vector2(4, 9), FACE * 0.8)
	if entry.alive and entry.face != "":
		Mugshot.draw(self, entry.type, entry.face, face, entry.color)
	else:
		draw_rect(face, entry.color if entry.alive else MenuTheme.TRACK)
		BuildingIcon.draw(self, GangType.icon(entry.type), face.get_center(), face.size.x * 0.8,
			Color.WHITE if entry.alive else FADED, entry.color if entry.alive else MenuTheme.TRACK)
	var left := face.end.x + 6
	var room := chip.end.x - left - 3
	if not entry.alive:
		_write("OUT", TitleLogo.FONT, Vector2(left, chip.position.y + 41), 22, room, FADED)
		return
	_write(str(entry.troops), TitleLogo.FONT, Vector2(left, chip.position.y + 28), 23, room, MenuTheme.CREAM)
	if entry.rogue:   # rogues verdienen niets
		_write("Rogue", _bold, Vector2(left, chip.position.y + 51), 16, room, MenuTheme.ORANGE)
	else:
		_write("+$%d" % entry.income, _bold, Vector2(left, chip.position.y + 51), 16, room, MenuTheme.GREEN)

## Schrijft kleiner als het niet past, want een afgekapt bedrag zou niet kloppen
func _write(text: String, font: Font, place: Vector2, font_size: int, room: float, color: Color) -> void:
	while font_size > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
