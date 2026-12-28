class_name ArenaScreen
extends ListScreen

## Alle arena's met een plaatje, om er een te kiezen voor een eigen gevecht.

const COLUMNS := 3

func _init(chosen: String, screen: Vector2, on_close: Callable, on_choose: Callable) -> void:
	super("Arena", Figure.GOLD, screen, on_close)
	list.add_child(make_grid([FightSetup.RANDOM_PLACE] + FightSetup.places(), chosen, on_choose))

## on_choose krijgt de plek die is aangetikt
static func make_grid(places: Array, chosen: String, on_choose: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for place in places:
		grid.add_child(ArenaPicture.new(place, place == chosen, on_choose.bind(place)))
	return grid
