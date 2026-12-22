class_name BuildingIcon
extends RefCounted

## Tekent het pictogram van een gebouw in één kleur. hole is de kleur van openingen,
## zoals de deur van de villa. Een pictogram is ongeveer size breed en hoog.

static func draw(canvas: CanvasItem, type: String, center: Vector2, size: float, color: Color, hole: Color) -> void:
	# Binnen de tekening is een pictogram 20 bij 20 met (0, 0) in het midden
	canvas.draw_set_transform(center, 0, Vector2.ONE * size / 20.0)
	match type:
		Building.VILLA:
			canvas.draw_colored_polygon([Vector2(-10, 0.5), Vector2(0, -8.5), Vector2(10, 0.5)], color)
			canvas.draw_rect(Rect2(-7, 0, 14, 8), color)
			canvas.draw_rect(Rect2(-1.8, 3, 3.6, 5), hole)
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
		_:   # gewone huizen
			canvas.draw_rect(Rect2(-7, -3, 6, 11), color)
			canvas.draw_rect(Rect2(1, -8, 6, 16), color)
	canvas.draw_set_transform(Vector2.ZERO)
