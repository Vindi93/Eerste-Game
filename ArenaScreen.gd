class_name ArenaScreen
extends ListScreen

## Alle arena's met een plaatje, om er een te kiezen voor een eigen gevecht.

const COLUMNS := 5

func _init(chosen: String, screen: Vector2, on_close: Callable, on_choose: Callable) -> void:
	super("Arena", Figure.GOLD, screen, on_close)
	split([1])
	list.add_child(make_arenas([FightSetup.RANDOM_PLACE] + FightSetup.places(), chosen, on_choose))

## on_choose krijgt de plek die is aangetikt
static func make_arenas(places: Array, chosen: String, on_choose: Callable) -> GridContainer:
	var grid := make_grid(COLUMNS, 10)
	for place in places:
		grid.add_child(ArenaPicture.new(place, place == chosen, on_choose.bind(place)))
	return grid
