class_name MoneyBadge
extends CanvasLayer

## Het geld van de speler, rechtsboven op elk scherm van het spel. Staat op een eigen laag,
## dus ook boven menu's en lijsten, en tijdens gevechten als de kaart verborgen is.

const MARGIN := 16.0
const TOP := 20.0

var _panel := PanelContainer.new()
var _label := Label.new()

func _init() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(16)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Aan de rechterkant vast, een groter bedrag maakt het vakje naar links breder
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = -MARGIN
	_panel.offset_right = -MARGIN
	_panel.offset_top = TOP
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", CityMap.INK)
	_panel.add_child(_label)
	add_child(_panel)

func show_money(money: int, income: int) -> void:
	_label.text = "$%d (+%d)" % [money, income]

## Zoveel ruimte moet een titel bovenaan rechts vrijlaten
func space() -> float:
	return _panel.get_combined_minimum_size().x + MARGIN * 2
