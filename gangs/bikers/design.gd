extends GangDesign

## De Rust Ravens, een motorclub onder leiding van The Judge

func dons() -> Array[Dictionary]:
	return [{"id": "judge", "name": "Walt Keegan", "figure": GrittyLook.DON,
		"story": "They call him The Judge. His verdicts are short, and nobody appeals."}]

func base_name() -> String:
	return "garage"

func growth() -> String:
	return HomeBase.SPOTS

func parts() -> Array[Dictionary]:
	return [
		{"id": "pomp", "name": "Gas station", "cost": 350, "per_group": 25},
		{"id": "sloperij", "name": "Scrapyard", "cost": 280, "scrap": 40},
		{"id": "werkplaats", "name": "Chop Shop", "cost": 300, "salvage": 1},
		{"id": "bar", "name": "The Nest", "cost": 350, "nomads": 1},
		{"id": "motoren", "name": "Bike row", "cost": 200, "ride": 3},
		{"id": "raaf", "name": "Steel raven", "cost": 150, "road_heal": 5},
		{"id": "toren", "name": "Watchtower", "cost": 120, "alarm": 1},
		{"id": "hek", "name": "Fence and gate", "cost": 150, "turf_cover": 0.08},
	]
