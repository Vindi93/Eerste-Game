extends GangDesign

## Villa La Rosa Nera: een Siciliaans landgoed dat begint als een klein huis met lege bouwplekken.

func dons() -> Array[Dictionary]:
	return [
		{"id": "salvatore", "name": "Salvatore Nerone", "figure": 0, "story": "Says little. When he does, the whole room listens."},
	]

func base_name() -> String:
	return "villa"

func growth() -> String:
	return HomeBase.FREE

func parts() -> Array[Dictionary]:
	return [
		{"id": "palazzo", "name": "Palazzo and vault", "cost": 600, "interest": 0.05},
		{"id": "vineyard", "name": "Vineyard", "cost": 300, "per_building": 12},
		{"id": "garage", "name": "Smugglers' garage", "cost": 200, "smuggling": 25},
		{"id": "guesthouse", "name": "Guesthouse", "cost": 350, "veteran_turns": 5},
		{"id": "chapel", "name": "Family chapel", "cost": 200, "collection": 20},
		{"id": "garden", "name": "Black rose garden", "cost": 100, "blood_money": 150},
		{"id": "wall", "name": "Wall and watchtowers", "cost": 150, "don_cover": 0.25},
	]
