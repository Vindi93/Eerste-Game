extends GangDesign

## De oude garde van de grens: een hacienda met een stierenschedel op het dak, geleid door El Topo

func dons() -> Array[Dictionary]:
	return [{"id": "anselmo", "name": "Anselmo Barragán", "figure": 0,
		"story": "They call him El Topo, the mole. He always has another way out."}]

func base_name() -> String:
	return "hacienda"

func parts() -> Array[Dictionary]:
	return [
		{"id": "casa", "name": "Casa Grande", "cost": 400, "recruit_turns": 4},
		{"id": "chapel", "name": "Chapel", "cost": 200, "heal": 10},
		{"id": "arena", "name": "Bullring", "cost": 300, "train": 2},
		{"id": "distillery", "name": "Tequila distillery", "cost": 600, "income": 120},
		{"id": "hangar", "name": "Hangar", "cost": 300, "weapon_discount": 0.15, "income": 20},
		{"id": "wall", "name": "Wall with watchtowers", "cost": 250, "cover": 0.1},
	]
