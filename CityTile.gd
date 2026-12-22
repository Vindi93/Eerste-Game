class_name CityTile
extends Control

## Tekent één blok van de stad: gewone huizen of een speciaal gebouw, met de stoep in de
## kleur van de eigenaar. Binnen de tekening is een blok altijd 100 bij 100, met rondom
## een halve straat van STREET_EDGE breed.

enum Highlight { NONE, NEIGHBOR, SELECTED }

const INK := Figure.INK
const LINE := 3.0
const STREET_EDGE := 5.0
const PAVEMENT := Color("aaa5bf")
const GLASS := Color("ffe9a8")
const HOUSE_COLORS := [Color("8d7f9e"), Color("a08a86"), Color("7c8aa3"), Color("94907f"), Color("87799a")]
const ROOF_COLORS := [Color("5b4e78"), Color("6e5560"), Color("4c5a75"), Color("5f5a50")]

const DEFAULTS := {
	"building": "",             # zie Building, leeg = gewone huizen
	"look": 0,                  # willekeurig getal dat bepaalt welke huizen er staan
	"owner": Color.TRANSPARENT, # kleur van de eigenaar, doorzichtig = van niemand
	"text": "",                 # aantal troepen
	"star": false,
	"crown": false,
	"health": 1.0,              # gemiddelde gezondheid, onder de 1 komt er een balkje
	"highlight": Highlight.NONE,
}

var _state := DEFAULTS.duplicate()

## Past alleen de genoemde eigenschappen aan (zie DEFAULTS), en tekent alleen opnieuw als dat nodig is
func change(values: Dictionary) -> void:
	var updated := _state.merged(values, true)
	if updated != _state:
		_state = updated
		queue_redraw()

func _draw() -> void:
	var px := size.x / 100.0
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * px)
	var owned: bool = _state.owner.a > 0
	var block := Rect2(STREET_EDGE, STREET_EDGE, 100 - STREET_EDGE * 2, 100 - STREET_EDGE * 2)
	draw_rect(block, _state.owner.darkened(0.05) if owned else PAVEMENT)
	draw_rect(block, INK, false, LINE)
	if _state.building == "":
		_draw_homes()
	else:
		_draw_building(_state.building)

	match _state.highlight:
		Highlight.SELECTED:
			draw_rect(block, Color.WHITE, false, 8)
		Highlight.NEIGHBOR:
			draw_rect(block, Figure.GOLD, false, 5)

	if _state.star:
		_poly(MapController.star_points(15), Color.WHITE, Vector2(20, 19))
	if _state.crown:
		_poly(MapController.crown_points(14), Figure.GOLD, Vector2(80, 19))
	if _state.health < 1.0:
		draw_rect(Rect2(10, 85, 80, 9), INK)
		draw_rect(Rect2(12, 87, 76 * _state.health, 5), Color.RED.lerp(Color.GREEN, _state.health))
	if _state.text != "":
		_draw_count(px, owned)

func _draw_count(px: float, owned: bool) -> void:
	# Tekst in echte beeldpunten tekenen, anders wordt hij wazig
	draw_set_transform(Vector2.ZERO)
	var font := get_theme_default_font()
	var font_size := maxi(10, int(28 * px))
	var text_width := font.get_string_size(_state.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var badge := Vector2(maxf(text_width + 14 * px, 36 * px), 31 * px)
	var rect := Rect2(Vector2((size.x - badge.x) / 2, 53 * px), badge)
	var style := StyleBoxFlat.new()
	style.bg_color = _state.owner.darkened(0.55) if owned else INK
	style.border_color = Color.WHITE
	style.set_border_width_all(maxi(1, roundi(2 * px)))
	style.set_corner_radius_all(int(9 * px))
	draw_style_box(style, rect)
	var baseline := rect.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2
	draw_string(font, Vector2(rect.position.x, baseline), _state.text, HORIZONTAL_ALIGNMENT_CENTER, badge.x, font_size, Color.WHITE)

# ---------- Hulpjes ----------

func _poly(points: PackedVector2Array, color: Color, at := Vector2.ZERO, line := LINE) -> void:
	var moved := Transform2D(0, at) * points
	draw_colored_polygon(moved, color)
	moved.append(moved[0])
	draw_polyline(moved, INK, line)

func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)
	draw_rect(Rect2(x, y, w, h), INK, false, LINE)

func _dot(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(center, radius + LINE / 2, INK)
	draw_circle(center, radius - LINE / 2, color)

func _windows(area: Rect2, columns: int, rows: int, color := GLASS) -> void:
	var cell := area.size / Vector2(columns, rows)
	for c in range(columns):
		for r in range(rows):
			draw_rect(Rect2(area.position + cell * Vector2(c + 0.22, r + 0.2), cell * Vector2(0.56, 0.6)), color)

func _awning(y: float, color: Color) -> void:
	for i in range(6):
		draw_rect(Rect2(12 + i * 76.0 / 6, y, 76.0 / 6, 13), color if i % 2 == 0 else Color.WHITE)
	draw_rect(Rect2(12, y, 76, 13), INK, false, LINE)

# ---------- Gewone huizen ----------

func _draw_homes() -> void:
	# Van een bende? Dan krijgen de huizen een zweem van de bendekleur
	var tint := func(color: Color) -> Color:
		return color.lerp(_state.owner, 0.35) if _state.owner.a > 0 else color
	var look: int = _state.look
	var wall: Color = tint.call(HOUSE_COLORS[look / 8 % HOUSE_COLORS.size()])
	var roof: Color = tint.call(ROOF_COLORS[look / 64 % ROOF_COLORS.size()])
	var wall2: Color = tint.call(HOUSE_COLORS[(look / 8 + 2) % HOUSE_COLORS.size()])
	var glass := GLASS.darkened(0.12)
	match look % 8:
		0, 1, 2:   # twee huisjes
			for i in range(2):
				var x := 15.0 + i * 36
				_box(x, 42, 34, 42, wall if i == 0 else wall2)
				_poly([Vector2(-3, 42), Vector2(17, 20 + i * 5), Vector2(37, 42)], roof, Vector2(x, 0))
				_windows(Rect2(x, 44, 34, 19), 2, 1, glass)
				draw_rect(Rect2(x + 12, 66, 10, 18), roof)
		3, 4:   # hoge flat met een lager huis
			_box(46, 40, 38, 44, wall2)
			_windows(Rect2(48, 42, 34, 40), 2, 2, glass)
			_box(16, 16, 36, 68, wall)
			_windows(Rect2(18, 20, 32, 60), 2, 4, glass)
		5, 6:   # rijtje met plat dak en een watertank
			_box(60, 18, 14, 16, roof)
			_box(14, 34, 72, 50, wall)
			_box(11, 29, 78, 8, roof)
			_windows(Rect2(16, 40, 68, 40), 4, 2, glass)
		7:   # parkje
			draw_rect(Rect2(12, 12, 76, 76), tint.call(Color("7f9c74")))
			for tree in [Vector2(32, 34), Vector2(68, 30), Vector2(50, 52), Vector2(27, 70), Vector2(73, 68)]:
				draw_rect(Rect2(tree.x - 2, tree.y, 4, 14), INK)
				_dot(tree, 12, tint.call(Color("5a7f57")))

# ---------- Speciale gebouwen ----------
# Deze houden altijd hun eigen, felle kleuren zodat ze opvallen tussen de huizen

func _draw_building(type: String) -> void:
	match type:
		Building.VILLA:
			_box(12, 42, 76, 42, Color("f3e6c8"))
			_windows(Rect2(13, 46, 17, 34), 1, 2, Color("6d8fb8"))
			_windows(Rect2(70, 46, 17, 34), 1, 2, Color("6d8fb8"))
			_box(9, 36, 82, 7, Color("a83a3a"))
			_box(31, 34, 38, 50, Color("fff6e0"))
			_poly([Vector2(26, 36), Vector2(50, 13), Vector2(74, 36)], Color("a83a3a"))
			for x in [34, 43.5, 53, 62]:
				draw_rect(Rect2(x, 38, 4, 46), Color("b9a98a"))
			draw_circle(Vector2(50, 28), 4, Figure.GOLD)
		Building.GYM:
			_box(14, 24, 72, 60, Color("f08a2c"))
			_box(10, 16, 80, 10, Color("4b3a34"))
			_windows(Rect2(18, 58, 64, 26), 3, 1)
			draw_rect(Rect2(24, 38, 52, 7), INK)
			for x in [30.0, 60.0]:
				_box(x, 30, 10, 23, Color.WHITE)
			for x in [23.0, 70.0]:
				_box(x, 34, 7, 15, Color.WHITE)
		Building.HOSPITAL:
			_box(14, 16, 72, 68, Color("f7f7fb"))
			_box(10, 11, 80, 8, Color("9fd3e6"))
			_windows(Rect2(15, 22, 18, 58), 1, 3, Color("7fb9d6"))
			_windows(Rect2(67, 22, 18, 58), 1, 3, Color("7fb9d6"))
			var cross := PackedVector2Array()
			for p in [Vector2(-5, -15), Vector2(5, -15), Vector2(5, -5), Vector2(15, -5), Vector2(15, 5), Vector2(5, 5),
					Vector2(5, 15), Vector2(-5, 15), Vector2(-5, 5), Vector2(-15, 5), Vector2(-15, -5), Vector2(-5, -5)]:
				cross.append(p)
			_poly(cross, Color("e0302f"), Vector2(50, 37))
		Building.YOUTH_CENTER:
			_box(16, 36, 68, 48, Color("ffd84d"))
			_poly([Vector2(9, 38), Vector2(26, 13), Vector2(74, 13), Vector2(91, 38)], Color("2f74c9"))
			_windows(Rect2(16, 44, 20, 38), 1, 2, Color("eaf6ff"))
			_windows(Rect2(64, 44, 20, 38), 1, 2, Color("eaf6ff"))
			var ball := Vector2(50, 36)   # basketbal
			_dot(ball, 17, Color("f27a2a"))
			draw_line(ball - Vector2(15, 0), ball + Vector2(15, 0), INK, 2)
			draw_line(ball - Vector2(0, 15), ball + Vector2(0, 15), INK, 2)
			draw_arc(ball - Vector2(18, 0), 12, -0.95, 0.95, 10, INK, 2)
			draw_arc(ball + Vector2(18, 0), 12, PI - 0.95, PI + 0.95, 10, INK, 2)
		Building.CAFE:
			_box(16, 14, 68, 70, Color("8a5535"))
			_windows(Rect2(16, 62, 68, 22), 3, 1)
			_awning(47, Color("d8413a"))
			draw_arc(Vector2(62, 32), 7, -PI / 2, PI / 2, 10, INK, 8)   # kop koffie
			draw_arc(Vector2(62, 32), 7, -PI / 2, PI / 2, 10, Color.WHITE, 3.5)
			_poly([Vector2(36, 24), Vector2(63, 24), Vector2(60, 41), Vector2(39, 41)], Color.WHITE)
			for x in [44, 54]:
				draw_line(Vector2(x, 17), Vector2(x, 22), Color.WHITE, 2.5)
		Building.SHOP:
			_box(16, 14, 68, 70, Color("3fae9b"))
			_windows(Rect2(16, 62, 68, 22), 2, 1)
			_awning(47, Color("2c8a4b"))
			draw_arc(Vector2(50, 25), 7, PI, TAU, 10, INK, 4)   # boodschappentas
			_poly([Vector2(37, 24), Vector2(63, 24), Vector2(66, 44), Vector2(34, 44)], Figure.GOLD)
		Building.NIGHTCLUB:
			var neon := Color("ff4fc3")
			_box(13, 14, 74, 70, Color("2a1b45"))
			draw_rect(Rect2(18, 19, 64, 62), neon, false, 3)
			draw_line(Vector2(50, 40), Vector2(50, 54), Color("5ef2ff"), 4)   # cocktailglas
			draw_line(Vector2(40, 54), Vector2(60, 54), Color("5ef2ff"), 4)
			draw_colored_polygon([Vector2(32, 24), Vector2(68, 24), Vector2(50, 43)], Color("5ef2ff"))
			draw_circle(Vector2(56, 29), 4, neon)
			for p in [Vector2(25, 34), Vector2(75, 40), Vector2(27, 62), Vector2(73, 64)]:
				draw_circle(p, 2.5, Figure.GOLD)
