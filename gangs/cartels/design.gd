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
		{"id": "distillery", "name": "Tequila distillery", "cost": 500, "needs": 12, "per_block": 7},
		{"id": "casa", "name": "Casa Grande", "cost": 300, "needs": 10, "vendetta": 0.4},
		{"id": "hangar", "name": "Hangar", "cost": 300, "needs": 18, "flight_turns": 4},
		{"id": "chapel", "name": "Chapel", "cost": 200, "second_life": 0.5},
		{"id": "arena", "name": "Bullring", "cost": 200, "needs": 6, "bull": 1.0},
		{"id": "wall", "name": "Wall with watchtowers", "cost": 200, "snipers": 0.08},
		{"id": "tunnel", "name": "El Topo's tunnel", "cost": 150, "tunnel": 3},
	]

func quotes() -> Dictionary:
	return {
		"win": ["The desert takes everyone in the end. Today it took you.", "The mole was under your feet all night.", "Light a candle for them.", "The old guard still stands."],
		"lose": ["I have buried friends. I will bury this day too.", "There is always another tunnel.", "For every one of mine, I will come back.", "The desert is patient. So am I."],
		"betrayed": ["Dig one more hole.", "He sold his blood. I will come and collect it.", "My grandmother warned me about that boy."],
	}
