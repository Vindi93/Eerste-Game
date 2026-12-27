class_name BuildingIcon
extends RefCounted

## Tekent het pictogram van een gebouw of gang in één kleur. hole is de kleur van openingen,
## zoals de deur van de villa. Een pictogram is ongeveer size breed en hoog.

static func draw(canvas: CanvasItem, type: String, center: Vector2, size: float, color: Color, hole: Color) -> void:
	# Binnen de tekening is een pictogram 20 bij 20 met (0, 0) in het midden
	canvas.draw_set_transform(center, 0, Vector2.ONE * size / 20.0)
	match type:
		Building.VILLA:
			canvas.draw_colored_polygon([Vector2(-10, 0.5), Vector2(0, -8.5), Vector2(10, 0.5)], color)
			canvas.draw_rect(Rect2(-7, 0, 14, 8), color)
			canvas.draw_rect(Rect2(-1.8, 3, 3.6, 5), hole)
		Building.PLOT:   # hamer
			canvas.draw_set_transform(center, 0.7, Vector2.ONE * size / 20.0)
			canvas.draw_rect(Rect2(-1.5, -4, 3, 13.5), color)
			canvas.draw_rect(Rect2(-6, -9, 12.5, 5.6), color)
			canvas.draw_colored_polygon([Vector2(-6, -9), Vector2(-6, -3.4), Vector2(-9.6, -4.4)], color)
		Building.GYM:
			canvas.draw_rect(Rect2(-6, -1.4, 12, 2.8), color)
			for side in [-1, 1]:
				canvas.draw_rect(Rect2(side * 6 - 1.7, -6, 3.4, 12), color)
				canvas.draw_rect(Rect2(side * 9 - 1.3, -3.6, 2.6, 7.2), color)
		Building.HOSPITAL:
			canvas.draw_rect(Rect2(-2.7, -8, 5.4, 16), color)
			canvas.draw_rect(Rect2(-8, -2.7, 16, 5.4), color)
		Building.YOUTH_CENTER:   # basketbal
			canvas.draw_circle(Vector2.ZERO, 8.4, color, true, -1, true)
			canvas.draw_line(Vector2(-8, 0), Vector2(8, 0), hole, 1.5)
			canvas.draw_line(Vector2(0, -8), Vector2(0, 8), hole, 1.5)
			canvas.draw_arc(Vector2(-10, 0), 6.4, -0.95, 0.95, 10, hole, 1.5)
			canvas.draw_arc(Vector2(10, 0), 6.4, PI - 0.95, PI + 0.95, 10, hole, 1.5)
		Building.CAFE:
			canvas.draw_colored_polygon([Vector2(-8, -4.5), Vector2(5, -4.5), Vector2(4, 7.5), Vector2(-7, 7.5)], color)
			canvas.draw_arc(Vector2(4.6, 0.8), 3.4, -1.4, 1.6, 10, color, 2.2)
			for x in [-4, 0.5]:
				canvas.draw_line(Vector2(x, -9.5), Vector2(x, -6.5), color, 1.8)
		Building.SHOP:
			canvas.draw_colored_polygon([Vector2(-7.5, -3.5), Vector2(7.5, -3.5), Vector2(8.6, 8.5), Vector2(-8.6, 8.5)], color)
			canvas.draw_arc(Vector2(0, -3.4), 4, PI, TAU, 12, color, 2.2)
		Building.NIGHTCLUB:
			canvas.draw_colored_polygon([Vector2(-9, -8), Vector2(9, -8), Vector2(0, 2)], color)
			canvas.draw_line(Vector2(0, 0), Vector2(0, 8), color, 2.4)
			canvas.draw_line(Vector2(-5, 7.8), Vector2(5, 7.8), color, 2.4)
		Building.FIGHT_CLUB:   # bokshandschoen
			canvas.draw_circle(Vector2(1, -2.4), 6.8, color, true, -1, true)
			canvas.draw_rect(Rect2(-5.6, -3, 11.6, 7.4), color)
			canvas.draw_arc(Vector2(-4.4, -1.4), 3.6, 0, TAU, 20, hole, 1.3, true)
			canvas.draw_circle(Vector2(-4.4, -1.4), 3.1, color, true, -1, true)
			canvas.draw_rect(Rect2(-5, 5.6, 10.4, 3.6), color)
		Building.HARBOR:   # anker
			canvas.draw_arc(Vector2(0, -7), 2.3, 0, TAU, 16, color, 1.9, true)
			canvas.draw_line(Vector2(0, -5), Vector2(0, 8.6), color, 2.6)
			canvas.draw_line(Vector2(-4.6, -2), Vector2(4.6, -2), color, 2.4)
			canvas.draw_arc(Vector2(0, 0.6), 7.8, 0.25, PI - 0.25, 16, color, 2.6, true)
			for side: int in [-1, 1]:
				canvas.draw_colored_polygon([Vector2(9.8 * side, 4.6), Vector2(8.4 * side, -1.6), Vector2(4.6 * side, 3)], color)
		Building.CASINO:   # dobbelsteen
			canvas.draw_set_transform(center, -0.2, Vector2.ONE * size / 20.0)
			canvas.draw_rect(Rect2(-7.4, -6.4, 14.8, 12.8), color)
			canvas.draw_rect(Rect2(-6.4, -7.4, 12.8, 14.8), color)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				canvas.draw_circle(corner * 6.4, 1, color, true, -1, true)
				canvas.draw_circle(corner * 3.8, 1.6, hole, true, -1, true)
			canvas.draw_circle(Vector2.ZERO, 1.6, hole, true, -1, true)
		CityPlan.BRIDGE:
			canvas.draw_rect(Rect2(-10, 0, 20, 2.8), color)
			for x: float in [-5, 5]:
				canvas.draw_line(Vector2(x, -7.6), Vector2(x, 7), color, 2.2)
			canvas.draw_arc(Vector2(0, -10.4), 6.4, 0.5, PI - 0.5, 12, color, 1.5, true)
			for side: int in [-1, 1]:
				canvas.draw_line(Vector2(5 * side, -7), Vector2(10 * side, 0), color, 1.5)
		GangType.MAFIA:   # roos
			canvas.draw_line(Vector2(0, 2), Vector2(0, 10), color, 1.6)
			canvas.draw_colored_polygon([Vector2(0, 8), Vector2(3, 4.6), Vector2(7.6, 5), Vector2(4.8, 8.4)], color)
			canvas.draw_colored_polygon([Vector2(0, 9.4), Vector2(-3, 6), Vector2(-7.6, 6.4), Vector2(-4.8, 9.8)], color)
			for ring: Vector2 in [Vector2(4.4, 3.5), Vector2(2.2, 2.4)]:   # afstand en straal van de blaadjes
				for i in range(5):
					var petal := Vector2(0, -3) + Vector2.from_angle(TAU * (i + ring.y) / 5) * ring.x
					canvas.draw_circle(petal, ring.y + 0.6, hole, true, -1, true)
					canvas.draw_circle(petal, ring.y, color, true, -1, true)
			canvas.draw_circle(Vector2(0, -3), 1.5, hole, true, -1, true)
		GangType.BIKERS:   # raaf voor twee gekruiste sleutels
			for side: int in [-1, 1]:
				canvas.draw_line(Vector2(-8 * side, 7), Vector2(8 * side, -7), color, 1.8)
				for end: Vector2 in [Vector2(-8 * side, 7), Vector2(8 * side, -7)]:
					canvas.draw_circle(end, 2.1, color, true, -1, true)
					canvas.draw_circle(end, 0.9, hole, true, -1, true)
			var raven := PackedVector2Array([Vector2(-6, 8), Vector2(-5.9, 2.5), Vector2(-4.9, -2), Vector2(-2.8, -5),
				Vector2(0.6, -6.6), Vector2(4.2, -5.8), Vector2(10, -1.4), Vector2(6.6, -1.4), Vector2(5, 0),
				Vector2(5, 3.6), Vector2(6.6, 8.8), Vector2(3.8, 7), Vector2(2.4, 9.2), Vector2(0.8, 7), Vector2(-0.8, 9.6),
				Vector2(-2.6, 7.6), Vector2(-3.8, 9.2)])
			var edge := raven.duplicate()
			edge.append(raven[0])
			canvas.draw_polyline(edge, hole, 2, true)
			canvas.draw_colored_polygon(raven, color)
			canvas.draw_circle(Vector2(1.8, -3), 1.1, hole, true, -1, true)
			canvas.draw_line(Vector2(4.6, -2.2), Vector2(8.6, -1.7), hole, 0.7)
		GangType.SKINHEADS:   # hoge veterboot
			canvas.draw_colored_polygon([Vector2(-6, -8), Vector2(2.4, -8), Vector2(2.8, -1), Vector2(5.6, 0.4),
				Vector2(8.4, 1.6), Vector2(9, 5), Vector2(-6, 5)], color)
			canvas.draw_rect(Rect2(-6.8, -10, 10, 2.6), color)
			canvas.draw_line(Vector2(-6, -7), Vector2(2.6, -7), hole, 0.9)
			canvas.draw_rect(Rect2(-6.6, 5.8, 16, 2.6), color)
			for y: float in [-5, -2.8, -0.6]:
				canvas.draw_line(Vector2(-0.8, y), Vector2(3, y), hole, 1.1)
		GangType.YAKUZA:   # koi boven een golf
			var koi := PackedVector2Array([Vector2(9.4, -4.4), Vector2(6.4, -8), Vector2(2, -8.4), Vector2(0.4, -10.4),
				Vector2(-2.4, -8), Vector2(-4.6, -3.4), Vector2(-5.4, 0), Vector2(-10, -0.6), Vector2(-8, 2.4), Vector2(-9, 6.4),
				Vector2(-3.6, 3.2), Vector2(0.6, 2.6), Vector2(2.4, 5.4), Vector2(4, 1), Vector2(7.6, -1.4)])
			canvas.draw_colored_polygon(koi, color)
			canvas.draw_circle(Vector2(6.2, -5), 1, hole, true, -1, true)
			canvas.draw_polyline([Vector2(3.4, -7.6), Vector2(2.4, -4), Vector2(4, -0.4)], hole, 1.1, true)
			canvas.draw_polyline([Vector2(-1.4, -5), Vector2(-0.4, -3), Vector2(-1.4, -1)], hole, 1, true)
			canvas.draw_polyline([Vector2(-10, 9.4), Vector2(-7.5, 7.4), Vector2(-5, 9.4), Vector2(-2.5, 7.4), Vector2(0, 9.4),
				Vector2(2.5, 7.4), Vector2(5, 9.4), Vector2(7.5, 7.4), Vector2(10, 9.4)], color, 1.7, true)
		GangType.HOOLIGANS:   # buldog
			for side: int in [-1, 1]:
				canvas.draw_circle(Vector2(4.8 * side, 3.8), 4.8, color, true, -1, true)
			canvas.draw_circle(Vector2(0, -1), 7.4, color, true, -1, true)
			for side: int in [-1, 1]:   # hangende oren
				var ear := PackedVector2Array([Vector2(3 * side, -8.4), Vector2(8.4 * side, -8), Vector2(10.4 * side, -1.6), Vector2(8 * side, -1), Vector2(6.4 * side, -4.4)])
				canvas.draw_polyline([ear[0], ear[4], ear[3]], hole, 1.6, true)
				canvas.draw_colored_polygon(ear, color)
			canvas.draw_rect(Rect2(-5, 3, 10, 5.6), color)
			for side: int in [-1, 1]:
				canvas.draw_line(Vector2(5.6 * side, -4.4), Vector2(1.8 * side, -2.8), hole, 1.4)
				canvas.draw_circle(Vector2(3.6 * side, -1.4), 1.2, hole, true, -1, true)
				canvas.draw_polyline([Vector2(0, 3), Vector2(3 * side, 5), Vector2(6.4 * side, 4.6)], hole, 1.2, true)
				canvas.draw_colored_polygon([Vector2(2.8 * side, 5.2), Vector2(5 * side, 5.2), Vector2(3.9 * side, 2.4)], hole)
			canvas.draw_colored_polygon([Vector2(-2.2, 0.4), Vector2(2.2, 0.4), Vector2(0, 3)], hole)
		GangType.IRISH:   # vos
			canvas.draw_colored_polygon([Vector2(-9.4, -10), Vector2(-3, -4.8), Vector2(3, -4.8), Vector2(9.4, -10), Vector2(9.8, -0.6),
				Vector2(6.6, 3.4), Vector2(1.6, 9.6), Vector2(-1.6, 9.6), Vector2(-6.6, 3.4), Vector2(-9.8, -0.6)], color)
			for side: int in [-1, 1]:
				canvas.draw_colored_polygon([Vector2(8.2 * side, -7.4), Vector2(5 * side, -4.6), Vector2(8.4 * side, -2.6)], hole)
				canvas.draw_colored_polygon([Vector2(2 * side, 1.4), Vector2(6 * side, -1.4), Vector2(5 * side, 1.6)], hole)
				canvas.draw_polyline([Vector2(8.6 * side, 1.4), Vector2(4 * side, 4), Vector2(1.7 * side, 7.6)], hole, 0.9, true)
			canvas.draw_circle(Vector2(0, 8.2), 1.5, hole, true, -1, true)
		GangType.MIAMI:   # flamingo
			canvas.draw_polyline([Vector2(-1.6, 2), Vector2(-1.6, 9.6), Vector2(1.6, 9.6)], color, 1.3, true)
			canvas.draw_polyline([Vector2(0.6, 2), Vector2(3.6, 5), Vector2(-0.6, 6)], color, 1.2, true)
			var neck := PackedVector2Array()
			for i in range(13):
				neck.append(Vector2(3, 0.4).bezier_interpolate(Vector2(11, -2.6), Vector2(-1.6, -6), Vector2(4, -8.4), i / 12.0))
			canvas.draw_polyline(neck, color, 2.3, true)
			canvas.draw_colored_polygon([Vector2(-9.4, -0.6), Vector2(-5, -3), Vector2(0, -3), Vector2(4.6, -1), Vector2(4.6, 1.4),
				Vector2(1.6, 3.6), Vector2(-3, 3.6), Vector2(-6.6, 2)], color)
			canvas.draw_polyline([Vector2(-6.6, 0), Vector2(-2.4, 1.2), Vector2(1.8, 0.2)], hole, 1, true)
			canvas.draw_circle(Vector2(4.6, -8), 2.3, color, true, -1, true)
			canvas.draw_colored_polygon([Vector2(5.8, -9.6), Vector2(9.4, -7.8), Vector2(9, -4.6), Vector2(7.4, -6.6), Vector2(5.8, -6.4)], color)
			canvas.draw_circle(Vector2(5, -8.4), 0.6, hole, true, -1, true)
		GangType.CARTELS:   # stierenschedel
			for side: int in [-1, 1]:
				var horn := PackedVector2Array([Vector2(2 * side, -5.4)])
				for i in range(1, 7):
					horn.append(Vector2(2 * side, -5.4).bezier_interpolate(Vector2(7 * side, -4.4), Vector2(9 * side, -5.6), Vector2(9.4 * side, -10), i / 6.0))
				for i in range(6, -1, -1):
					horn.append(Vector2(2 * side, -1.4).bezier_interpolate(Vector2(8 * side, -0.4), Vector2(11 * side, -4), Vector2(9.4 * side, -10), i / 6.0 * 0.96))
				canvas.draw_colored_polygon(horn, color)
				canvas.draw_colored_polygon([Vector2(2.4 * side, -1.6), Vector2(6.8 * side, 0.4), Vector2(3.6 * side, 1.6)], color)   # oor
			canvas.draw_colored_polygon([Vector2(-4, -5.6), Vector2(0, -6.8), Vector2(4, -5.6), Vector2(4.6, -0.6), Vector2(2.8, 3.4),
				Vector2(2.8, 8.4), Vector2(0, 9.8), Vector2(-2.8, 8.4), Vector2(-2.8, 3.4), Vector2(-4.6, -0.6)], color)
			for side: int in [-1, 1]:
				canvas.draw_colored_polygon([Vector2(1.2 * side, -0.6), Vector2(3.8 * side, -2), Vector2(3.4 * side, 1), Vector2(1.7 * side, 1.4)], hole)
				canvas.draw_colored_polygon([Vector2(0.5 * side, 8), Vector2(1.6 * side, 5.4), Vector2(1.9 * side, 8.1)], hole)
		_:   # gewone huizen
			canvas.draw_rect(Rect2(-7, -3, 6, 11), color)
			canvas.draw_rect(Rect2(1, -8, 6, 16), color)
	canvas.draw_set_transform(Vector2.ZERO)
