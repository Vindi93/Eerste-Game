extends GangDesign

## De Dock Dogs: een voetbalclub die begint op een modderveld en eindigt in een vol stadion.

func dons() -> Array[Dictionary]:
	return [{"id": "jamie", "name": "Jamie Thorne", "figure": GrittyLook.DON, "story": "Always the first one over the fence."}]

func base_name() -> String:
	return "stadium"

func parts() -> Array[Dictionary]:
	return [
		{"id": "stand", "name": "Main Stand", "cost": 600, "income": 100},
		{"id": "pub", "name": "The Dog House", "cost": 200, "heal": 10},
		{"id": "ultras", "name": "Ultras End", "cost": 350, "recruit_turns": 4},
		{"id": "lights", "name": "Floodlights", "cost": 150, "cover": 0.05},
		{"id": "coach", "name": "Away Coach", "cost": 150, "recruit_discount": 0.1},
		{"id": "shop", "name": "Fan Shop", "cost": 350, "income": 50},
		{"id": "gate", "name": "Bulldog Gate", "cost": 200, "cover": 0.07},
	]
