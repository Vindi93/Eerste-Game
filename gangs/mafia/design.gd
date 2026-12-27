extends GangDesign

## Villa La Rosa Nera: een Siciliaans landgoed dat begint als een klein huis met lege bouwplekken.

func dons() -> Array[Dictionary]:
	return [
		{"id": "salvatore", "name": "Salvatore Nerone", "figure": 0, "story": "Says little. When he does, the whole room listens."},
	]

func base_name() -> String:
	return "villa"

func parts() -> Array[Dictionary]:
	return [
		{"id": "garden", "name": "Black rose garden", "cost": 150, "recruit_discount": 0.1},
		{"id": "wall", "name": "Wall and watchtowers", "cost": 200, "cover": 0.07},
		{"id": "palazzo", "name": "Palazzo and vault", "cost": 600, "income": 100, "cover": 0.05},
		{"id": "chapel", "name": "Family chapel", "cost": 200, "heal": 10},
		{"id": "guesthouse", "name": "Guesthouse", "cost": 350, "recruit_turns": 4},
		{"id": "vineyard", "name": "Vineyard", "cost": 300, "income": 60},
		{"id": "garage", "name": "Smugglers' garage", "cost": 150, "weapon_discount": 0.1},
	]
