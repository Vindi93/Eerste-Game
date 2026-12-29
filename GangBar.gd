class_name GangBar
extends Button

## De bendes onder elkaar links op de kaart, met het gezicht van de Don, het aantal troepen en de inkomsten
## per beurt. Wie aan de beurt is, licht op. Aanklikken opent het hele overzicht, zie GangScreen.

const CHIP := Vector2(240, 92)
const GAP := 8.0
const FACE := Rect2(14, 8, 62, 76)
const LEFT := 88.0             # hier begint de tekst
const FADED := Color("6a6178")

var _entries: Array[Dictionary] = []   # per bende: type, name, color, alive, troops, income, rogue en face
var _current := 0                      # welke bende aan de beurt is

func _init(amount: int) -> void:
	size = Vector2(CHIP.x, (CHIP.y + GAP) * amount - GAP)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func show_gangs(entries: Array[Dictionary], current: int) -> void:
	_entries = entries
	_current = current
	queue_redraw()

func _draw() -> void:
	for i in range(_entries.size()):
		draw_set_transform(Vector2(0, (CHIP.y + GAP) * i))
		_draw_gang(_entries[i], i == _current)

func _draw_gang(entry: Dictionary, is_current: bool) -> void:
	var back := MenuTheme.box(MenuTheme.CARD.lerp(entry.color, 0.38) if is_current else Color("1c1830"), entry.color if entry.alive else FADED, 0)
	if is_hovered():
		back.bg_color = back.bg_color.lightened(0.05)
	back.border_width_left = 6
	draw_style_box(back, Rect2(Vector2.ZERO, CHIP))
	if entry.alive and entry.face != "":
		Mugshot.draw(self, entry.type, entry.face, FACE, entry.color)
	else:
		draw_rect(FACE, entry.color if entry.alive else MenuTheme.TRACK)
		BuildingIcon.draw(self, GangType.icon(entry.type), FACE.get_center(), FACE.size.x * 0.8,
			Color.WHITE if entry.alive else FADED, entry.color if entry.alive else MenuTheme.TRACK)
	var short := GangType.short_title(entry.type) if GangType.INFO.has(entry.type) and not entry.rogue else ""
	_write((short if short != "" else entry.name.trim_prefix("The ")).to_upper(), TitleLogo.FONT, 33, 23, MenuTheme.CREAM if entry.alive else FADED)
	if not entry.alive:
		_write("Out", ThemeDB.fallback_font, 57, 18, FADED)
		return
	_write("%d troop%s" % [entry.troops, "" if entry.troops == 1 else "s"], ThemeDB.fallback_font, 57, 18, MenuTheme.DIM)
	if entry.rogue:   # rogues verdienen niets
		_write("Out for revenge", ThemeDB.fallback_font, 80, 18, MenuTheme.ORANGE)
	else:
		var note := ""   # wat voor de hele stad telt, zie CityRules
		if entry.city_turns > 0:
			note = "   City %d/%d" % [entry.city_turns, CityRules.WIN_TURNS]
		elif entry.is_strongest:
			note = "   Strongest"
		_write("%s$%d" % ["+" if entry.income >= 0 else "−", absi(entry.income)] + note, ThemeDB.fallback_font, 80, 18, MenuTheme.GREEN if entry.income >= 0 and note == "" else MenuTheme.ORANGE)

## Schrijft kleiner als het niet past, want een afgekapte naam leest slecht
func _write(text: String, font: Font, y: float, font_size: int, color: Color) -> void:
	while font_size > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > CHIP.x - LEFT - 6:
		font_size -= 1
	draw_string(font, Vector2(LEFT, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
