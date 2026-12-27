extends GangDesign

## Flamingo Bay: een hotel aan het strand dat begint als klein motel. De tekeningen komen uit de
## map miami/bron in de projectbestanden.

func base_name() -> String:
	return "beach hotel"

func parts() -> Array[Dictionary]:
	return [
		{"id": "wall", "name": "Wall and gate", "cost": 200, "cover": 0.07},
		{"id": "flamingo", "name": "Giant flamingo", "cost": 120, "cover": 0.05},
		{"id": "cars", "name": "Exotic cars", "cost": 150, "recruit_discount": 0.1},
		{"id": "pool", "name": "Pool", "cost": 180, "heal": 10},
		{"id": "marina", "name": "Marina", "cost": 350, "income": 80},
		{"id": "penthouse", "name": "Penthouse", "cost": 350, "recruit_turns": 4},
		{"id": "club", "name": "Club Neon", "cost": 500, "income": 110},
	]

func dons() -> Array[Dictionary]:
	return [
		{"id": "rafa", "name": "Rafa Salazar", "figure": GrittyLook.DON, "story": "Started with nothing and shares nothing."},
	]
