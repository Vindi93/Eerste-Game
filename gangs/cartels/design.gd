extends GangDesign

## De oude garde van de grens: een hacienda met een stierenschedel op het dak, geleid door El Topo

func dons() -> Array[Dictionary]:
	return [{"id": "anselmo", "name": "Anselmo Barragán", "figure": 0,
		"story": "They call him El Topo, the mole. He always has another way out."}]

func base_name() -> String:
	return "hacienda"

func growth() -> String:
	return HomeBase.LAND

func parts() -> Array[Dictionary]:
	return [
		{"id": "distillery", "name": "Tequila distillery", "cost": 600, "needs": 14, "per_block": 7},
		{"id": "casa", "name": "Casa Grande", "cost": 300, "needs": 10, "vendetta": 0.4},
		{"id": "hangar", "name": "Hangar", "cost": 300, "needs": 18, "flight_turns": 4},
		{"id": "chapel", "name": "Chapel", "cost": 200, "second_life": 0.5},
		{"id": "arena", "name": "Bullring", "cost": 200, "needs": 6, "bull": 1.0},
		{"id": "wall", "name": "Wall with watchtowers", "cost": 200, "snipers": 0.08},
		{"id": "tunnel", "name": "El Topo's tunnel", "cost": 150, "tunnel": 3},
	]
