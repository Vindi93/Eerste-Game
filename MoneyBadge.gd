class_name MoneyBadge
extends CanvasLayer

## Het geld van de speler, rechtsboven op elk scherm van het spel. Staat op een eigen laag,
## dus ook boven menu's en lijsten, en tijdens gevechten als de kaart verborgen is.

const MARGIN := 18.0
const BESIDE_BUTTON := NavBar.END_BUTTON.x + 48.0   # op de kaart staat het geld naast End turn

var _panel := PanelContainer.new()
var _money := Label.new()
var _income := Label.new()
var _boxed := false
var _beside_button := true
var _box := MenuTheme.box(Color(MenuTheme.BAR, 0.9), MenuTheme.CARD_EDGE)

func _init() -> void:
	_box.content_margin_left = 12
	_box.content_margin_right = 12
	_box.content_margin_top = 3
	_box.content_margin_bottom = 5
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Aan de rechterkant vast, een groter bedrag maakt het vakje naar links breder
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", -9)
	_panel.add_child(lines)
	_money.add_theme_font_override("font", TitleLogo.FONT)
	_money.add_theme_font_size_override("font_size", 34)
	_money.add_theme_color_override("font_color", MenuTheme.GOLD)
	_income.add_theme_font_size_override("font_size", 19)
	for label: Label in [_money, _income]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lines.add_child(label)
	set_boxed(false)

## Op de kaart staat het geld links van End turn, op andere schermen in de hoek
func set_beside_button(on: bool) -> void:
	_beside_button = on
	set_boxed(_boxed)

## In een gevecht is er geen balk achter het geld, dan krijgt het een eigen vak
func set_boxed(boxed: bool) -> void:
	_panel.add_theme_stylebox_override("panel", _box if boxed else StyleBoxEmpty.new())
	_boxed = boxed
	_panel.offset_right = -8.0 if boxed else -BESIDE_BUTTON if _beside_button else -MARGIN
	_panel.offset_left = _panel.offset_right
	_panel.offset_top = 8 if boxed else 5
	_income.visible = not boxed   # anders komt het over de teksten boven in de arena

func show_money(money: int, income: int) -> void:
	_money.text = "$%d" % money
	_income.text = "%s$%d per turn" % ["+" if income >= 0 else "−", absi(income)]
	_income.add_theme_color_override("font_color", MenuTheme.GREEN if income >= 0 else MenuTheme.ORANGE)

## Zoveel ruimte moet een titel bovenaan rechts vrijlaten
func space() -> float:
	return _panel.get_combined_minimum_size().x + MARGIN * 2
