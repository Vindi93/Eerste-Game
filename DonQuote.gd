class_name DonQuote
extends PanelContainer

## Wat een Don na een gevecht zegt: zijn gezicht met een zin ernaast. De zinnen staan per gang in
## GangDesign.quotes(). Zijn er ooit opgenomen stemmen, dan horen die hier bij de zin.

const FACE := 110.0
const WIDTH := 620.0
const MARGIN := 24.0
const HEIGHT := 150.0

static var _last := {}   # gang en moment -> de zin van de vorige keer

var _don: GangMember
var _gang: Gang
var _on_right := false

## moment = een sleutel uit GangDesign.quotes()
func _init(don: GangMember, gang: Gang, moment: String, on_right: bool) -> void:
	_don = don
	_gang = gang
	_on_right = on_right
	theme = MenuTheme.create()
	z_index = 4
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(MenuTheme.CARD, 0.95)
	style.border_color = gang.color
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_child(_make_label(don.name, 20, gang.color.lightened(0.35)))
	text.add_child(_make_label("\u201c%s\u201d" % _pick(moment), 24, MenuTheme.CREAM))
	var face := Control.new()
	face.custom_minimum_size = Vector2(FACE, FACE)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.draw.connect(func(): Mugshot.draw_round(face, _gang.type, Mugshot.key_of(_don, _gang.type), Vector2.ONE * FACE / 2, FACE * 0.41, _gang.color))
	row.add_child(text)
	row.add_child(face)
	if not on_right:
		row.move_child(face, 0)

func _make_label(line: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = line
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _on_right else HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

## Een zin voor dit moment, niet twee keer na elkaar dezelfde
func _pick(moment: String) -> String:
	var options: Array = GangDesign.of(_gang.type).quotes()[moment]
	var key := _gang.type + moment
	var fresh := options.filter(func(line): return line != _last.get(key, ""))
	_last[key] = (options if fresh.is_empty() else fresh).pick_random()
	return _last[key]

## Onderaan het scherm: de aanvaller links en de verdediger rechts. Op een smal scherm staan ze onder elkaar.
static func place(quotes: Array[DonQuote], screen: Vector2) -> void:
	var is_narrow := screen.x < 2 * WIDTH + 3 * MARGIN
	var width := minf(WIDTH, screen.x - 2 * MARGIN)
	for i in range(quotes.size()):
		var quote := quotes[i]
		var up := (quotes.size() - i) if is_narrow else 1
		quote.size = Vector2(width, HEIGHT)
		quote.position = Vector2(screen.x - MARGIN - width if quote._on_right else MARGIN, screen.y - (HEIGHT + MARGIN) * up)
