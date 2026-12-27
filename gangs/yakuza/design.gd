extends GangDesign

## Wat deze gang herkenbaar maakt. Zie GangDesign voor wat hier allemaal in kan.

func dons() -> Array[Dictionary]:
	return [{"id": "shigeru", "name": "Shigeru Kurogane", "figure": GrittyLook.DON,
		"story": "An oyabun of the old school. He never raises his voice."}]

func base_name() -> String:
	return "estate"

func parts() -> Array[Dictionary]:
	return [
		{"id": "pagoda", "name": "Pagoda", "cost": 400, "income": 60, "cover": 0.05},
		{"id": "forge", "name": "Sword forge", "cost": 150, "weapon_discount": 0.15},
		{"id": "pachinko", "name": "Pachinko hall", "cost": 400, "income": 90},
		{"id": "dojo", "name": "Dojo", "cost": 250, "train": 2},
		{"id": "bathhouse", "name": "Bathhouse", "cost": 150, "heal": 10},
		{"id": "shrine", "name": "Blossom shrine", "cost": 200, "recruit_turns": 5},
		{"id": "koi_pond", "name": "Koi pond", "cost": 100, "recruit_discount": 0.1},
		{"id": "wall", "name": "Wall and gate", "cost": 200, "cover": 0.07},
	]
