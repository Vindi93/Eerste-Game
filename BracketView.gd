class_name BracketView
extends Control

## Het schema van een afvaltoernooi: elke ronde een kolom, met lijnen van elk gevecht naar het volgende.

const ROW := 48.0              # hoogte van één bende
const PAD := 5.0
const GAP := 26.0              # tussen twee gevechten
const LINK := 30.0             # tussen twee rondes
const HEAD := 44.0             # ruimte voor de naam van de ronde
const MAX_WIDTH := 320.0
const FACE := Vector2(32, 40)

var tournament: Tournament
var _plan: Array
var _middles := []             # per ronde de hoogte van het midden van elk gevecht

func _init(shown: Tournament) -> void:
	tournament = shown
	_plan = shown.bracket()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var y := HEAD
	for round in _plan:
		var middles := []
		for spot in round:
			if spot.from.is_empty():
				middles.append(y + _height(spot) / 2)
				y += _height(spot) + GAP
			else:   # midden tussen de gevechten waar ze vandaan komen
				var heights: Array = spot.from.map(func(i): return _middles[-1][i])
				middles.append((heights.min() + heights.max()) / 2)
		_middles.append(middles)
	# Een groot gevecht in een latere ronde kan verder reiken dan de eerste ronde
	var bottom := y - GAP
	var top := HEAD
	for round in range(_plan.size()):
		for i in range(_plan[round].size()):
			bottom = maxf(bottom, _middles[round][i] + _height(_plan[round][i]) / 2)
			top = minf(top, _middles[round][i] - _height(_plan[round][i]) / 2)
	for middles in _middles:
		for i in range(middles.size()):
			middles[i] += HEAD - top
	custom_minimum_size.y = bottom + HEAD - top + 6

## Waar het gevecht staat dat nu aan de beurt is, om daarheen te scrollen
func next_position() -> float:
	var next := tournament.next_match()
	for round in range(_plan.size()):
		for i in range(_plan[round].size()):
			if next != null and _plan[round][i].match == next:
				return _middles[round][i] - _height(_plan[round][i]) / 2
	return 0.0

func _height(spot: Dictionary) -> float:
	return spot.size * ROW + PAD * 2

func _draw() -> void:
	var width := minf(MAX_WIDTH, (size.x - LINK * (_plan.size() - 1)) / _plan.size())
	for round in range(_plan.size()):
		var x := round * (width + LINK)
		draw_string(TitleLogo.FONT, Vector2(x, 26), tournament.round_name(round + 1, _plan[round].size()).to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, width + LINK, 24, MenuTheme.GOLD)
		for i in range(_plan[round].size()):
			var spot: Dictionary = _plan[round][i]
			var middle: float = _middles[round][i]
			for from in spot.from:
				var start: float = _middles[round - 1][from]
				var between := x - LINK / 2
				draw_polyline([Vector2(x - LINK, start), Vector2(between, start), Vector2(between, middle), Vector2(x, middle)], MenuTheme.FIELD_EDGE, 2)
			_draw_spot(spot, Rect2(x, middle - _height(spot) / 2, width, _height(spot)))

func _draw_spot(spot: Dictionary, area: Rect2) -> void:
	var fight: Tournament.Match = spot.match
	var is_next := fight != null and fight == tournament.next_match()
	if is_next:
		draw_style_box(MenuTheme.box(Color(MenuTheme.GOLD, 0.25), Color.TRANSPARENT, 0), area.grow(6))
	draw_style_box(MenuTheme.box(MenuTheme.CARD, MenuTheme.GOLD if is_next else MenuTheme.CARD_EDGE, 3 if is_next else 1), area)
	for i in range(spot.size):
		var row := Rect2(area.position + Vector2(PAD, PAD + ROW * i), Vector2(area.size.x - PAD * 2, ROW))
		if fight == null:
			_draw_text("?", row.position + Vector2(12, 32), row.size.x, MenuTheme.OFF_TEXT)
			continue
		_draw_entrant(fight, fight.who[i], row)

func _draw_entrant(fight: Tournament.Match, who: int, row: Rect2) -> void:
	var gang := tournament.entrants[who].gang
	var is_out := fight.winner >= 0 and fight.winner != who
	draw_rect(Rect2(row.position, Vector2(4, ROW)), gang.color.darkened(0.5 if is_out else 0.0))
	var face := Rect2(row.position + Vector2(9, 4), FACE)
	Mugshot.draw(self, gang.type, ListScreen.don_of(gang.type), face, gang.color)
	if is_out:
		draw_rect(face, Color(MenuTheme.CARD, 0.65))
	var color := MenuTheme.OFF_EDGE.lightened(0.15) if is_out else MenuTheme.CREAM
	var room := row.size.x - 50
	if tournament.wins_needed() > 1 and fight.who.size() > 1:
		draw_string(TitleLogo.FONT, row.end - Vector2(26, 16), str(fight.wins[who]), HORIZONTAL_ALIGNMENT_RIGHT, 20, 21, color)
		room -= 26
	elif fight.winner == who:
		MenuIcon.draw(self, "check", Vector2(row.end.x - 14, row.get_center().y), 22, MenuTheme.GOLD)
		room -= 28
	var short := GangType.short_title(gang.type)
	_draw_text(short if short != "" and gang.gang_name == GangType.title(gang.type) else gang.gang_name, row.position + Vector2(50, 31), room, color)

## Een lange naam wordt kleiner geschreven
func _draw_text(text: String, at: Vector2, room: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var font_size := 20
	while font_size > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > room:
		font_size -= 1
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, font_size, color)
