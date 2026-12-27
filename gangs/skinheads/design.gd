extends GangDesign

## Skins: een oude laarzenfabriek met een reuzenlaars op het dak.

func dons() -> Array[Dictionary]:
	return [{"id": "cole", "name": "Cole Brannock", "figure": GrittyLook.DON,
		"story": "Came out of prison calmer and harder than he went in. Never shouts, and everyone listens."}]

func base_name() -> String:
	return "boot works"

func growth() -> String:
	return HomeBase.WINS

func parts() -> Array[Dictionary]:
	return [
		{"id": "line", "name": "Boot factory line", "cost": 600, "workers": 14},
		{"id": "foundry", "name": "Steel foundry", "cost": 300, "steel_toes": 2},
		{"id": "flats", "name": "Tower block", "cost": 350, "tough": 10},
		{"id": "stage", "name": "Ska stage", "cost": 250, "party": 15},
		{"id": "ring", "name": "Boxing ring", "cost": 200, "sparring": 15},
		{"id": "wall", "name": "Steel wall", "cost": 200, "cover": 0.12},
		{"id": "tattoo", "name": "Tattoo parlour", "cost": 150, "tattoo": 3},
	]
