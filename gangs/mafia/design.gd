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

func quotes() -> Dictionary:
	return {
		"win": ["Send flowers. We always send flowers.", "Business is business. Today, business was good.", "You should have taken the offer.", "Quiet now. The neighbours are sleeping.", "See? Respect. It costs less than hospital bills."],
		"lose": ["Enjoy the wine tonight. The bill comes later.", "I don't get angry. I make a list.", "One bad evening. The house always collects.", "You won a street. Don't confuse it with the city."],
		"betrayed": ["He ate at my table. At my table.", "Take his chair away. Nobody sits there again.", "Family doesn't leave. So he was never family."],
	}
