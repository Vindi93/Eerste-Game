extends GangDesign

## De Dock Dogs: een voetbalclub die begint op een modderveld en eindigt in een vol stadion.

func dons() -> Array[Dictionary]:
	return [{"id": "jamie", "name": "Jamie Thorne", "figure": GrittyLook.DON, "story": "Always the first one over the fence."}]

func base_name() -> String:
	return "stadium"

func growth() -> String:
	return HomeBase.CREW

func parts() -> Array[Dictionary]:
	return [
		{"id": "stand", "name": "Main Stand", "cost": 500, "needs": 18, "per_member": 4},
		{"id": "shop", "name": "Fan Shop", "cost": 250, "needs": 15, "win_money": 60},
		{"id": "ultras", "name": "Ultras End", "cost": 350, "needs": 18, "recruit_turns": 3},
		{"id": "lights", "name": "Floodlights", "cost": 200, "needs": 20, "match": 0.5},
		{"id": "coach", "name": "Away Coach", "cost": 150, "group_discount": 0.25},
		{"id": "pub", "name": "The Dog House", "cost": 200, "courage": 0.1},
		{"id": "gate", "name": "Bulldog Gate", "cost": 200, "crowd_cover": 0.02},
	]
