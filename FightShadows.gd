class_name FightShadows
extends Node2D

## De schaduwen van alle vechters, onder iedereen. Zo valt een schaduw niet over iemand heen die erachter staat.

var _figures: Array[Figure] = []

func add(figure: Figure) -> void:
	figure.own_shadow = false
	_figures.append(figure)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	_figures = _figures.filter(func(figure): return is_instance_valid(figure))
	var here := get_global_transform().affine_inverse()
	for figure in _figures:
		if not figure.own_shadow and figure.is_visible_in_tree():
			figure.draw_shadow(self, here * figure.get_global_transform(), (figure.owner as CanvasItem).modulate.a if figure.owner else 1.0)
	draw_set_transform(Vector2.ZERO)
