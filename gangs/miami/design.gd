extends GangDesign

## Flamingo Bay: een hotel aan het strand dat begint als klein motel. De tekeningen komen uit de
## map miami/bron in de projectbestanden.

func base_name() -> String:
	return "beach hotel"

func growth() -> String:
	return HomeBase.CREDIT

func parts() -> Array[Dictionary]:
	return [
		{"id": "club", "name": "Club Neon", "cost": 500, "income": 60, "per_star": 15},
		{"id": "marina", "name": "Boat workshop", "cost": 350, "shipment": 280},
		{"id": "penthouse", "name": "Penthouse", "cost": 350, "poach": 0.3},
		{"id": "cars", "name": "Exotic cars", "cost": 200, "loyalty_gifts": 0.5},
		{"id": "pool", "name": "Pool", "cost": 150, "pool": 2},
		{"id": "flamingo", "name": "Giant flamingo", "cost": 100, "dazzle": 1},
		{"id": "wall", "name": "Wall and gate", "cost": 200, "guards": 3},
	]

func dons() -> Array[Dictionary]:
	return [
		{"id": "rafa", "name": "Rafa Salazar", "figure": GrittyLook.DON, "story": "Started with nothing and shares nothing."},
	]
