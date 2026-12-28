class_name MenuIcon
extends RefCounted

## De lijntekeningen op de knoppen van het menu. Elke tekening past in een vak van 24 bij 24 en bestaat
## uit lijnen. Een Vector3 in plaats van een lijn is een cirkel: het midden en de straal.

const SIZE := 24.0
const LINE := 2.1

const SHAPES := {
	"menu": [[4, 6, 20, 6], [4, 12, 20, 12], [4, 18, 20, 18]],
	"back": [[15, 5, 8, 12, 15, 19]],
	"down": [[5, 9, 12, 16, 19, 9]],
	"up": [[5, 16, 12, 9, 19, 16]],
	"close": [[6, 6, 18, 18], [18, 6, 6, 18]],
	"plus": [[5, 12, 19, 12], [12, 5, 12, 19]],
	"minus": [[5, 12, 19, 12]],
	"map": [[9, 4, 3, 6.5, 3, 19.5, 9, 17, 15, 20, 21, 17.5, 21, 4.5, 15, 7, 9, 4], [9, 4, 9, 17], [15, 7, 15, 20]],
	"troops": [Vector3(9, 8, 3.5), [2.5, 20, 2.9, 17.6, 4.2, 15.6, 6.4, 14.4, 9, 14, 11.6, 14.4, 13.8, 15.6, 15.1, 17.6, 15.5, 20],
		[16, 5, 17.8, 5.5, 19.1, 6.8, 19.5, 8.2, 19.1, 9.7, 17.8, 11, 16, 11.5], [18, 14.5, 19.9, 15.6, 21.1, 17.4, 21.5, 20]],
	"inventory": [[14, 4, 20, 3, 19, 9, 9, 19, 5, 15, 14, 4], [4, 14, 10, 20], [6.5, 17.5, 3, 21]],
	"money": [Vector3(12, 12, 9), [15, 8.7, 14, 7.6, 12, 7.2, 10, 7.6, 9, 9.3, 9.8, 11, 12, 11.8, 14.2, 12.7, 15, 14.4, 14, 16.2, 12, 16.8, 10, 16.4, 8.8, 15.3], [12, 5.5, 12, 18.5]],
	"save": [[4, 4, 17, 4, 20, 7, 20, 20, 4, 20, 4, 4], [8, 4, 8, 9, 15, 9, 15, 4], [8, 20, 8, 14, 16, 14, 16, 20]],
	"settings": [[4, 7, 13, 7], [17, 7, 20, 7], [4, 17, 7, 17], [11, 17, 20, 17], Vector3(15, 7, 2), Vector3(9, 17, 2)],
	"door": [[10, 4, 5, 4, 5, 20, 10, 20], [14, 8, 18, 12, 14, 16], [18, 12, 9, 12]],
	"next": [[9, 5, 16, 12, 9, 19]],
	"check": [[5, 12.5, 10, 17.5, 19, 7]],
	"log": [[5, 3, 16, 3, 19, 6, 19, 21, 5, 21, 5, 3], [8.5, 9, 15.5, 9], [8.5, 13, 15.5, 13], [8.5, 17, 12.5, 17]],
}

static func draw(canvas: CanvasItem, icon: String, center: Vector2, size: float, color: Color) -> void:
	var by := size / SIZE
	var corner := center - Vector2.ONE * size / 2
	for shape in SHAPES[icon]:
		if shape is Vector3:
			canvas.draw_arc(corner + Vector2(shape.x, shape.y) * by, shape.z * by, 0, TAU, 32, color, LINE * by, true)
			continue
		var line := PackedVector2Array()
		for i in range(0, shape.size(), 2):
			line.append(corner + Vector2(shape[i], shape[i + 1]) * by)
		canvas.draw_polyline(line, color, LINE * by, true)
		# Ronde uiteinden en hoeken
		for point in line:
			canvas.draw_circle(point, LINE * by / 2, color, true, -1, true)
