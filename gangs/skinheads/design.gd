extends GangDesign

## Skins: een oude laarzenfabriek met een reuzenlaars op het dak.

func dons() -> Array[Dictionary]:
	return [{"id": "cole", "name": "Cole Brannock", "figure": GrittyLook.DON,
		"story": "Came out of prison calmer and harder than he went in. Never shouts, and everyone listens."}]

func base_name() -> String:
	return "boot works"

func parts() -> Array[Dictionary]:
	return [
		{"id": "flats", "name": "Tower block", "cost": 350, "recruit_turns": 4},
		{"id": "foundry", "name": "Steel foundry", "cost": 300, "weapon_discount": 0.15},
		{"id": "line", "name": "Boot factory line", "cost": 600, "income": 110},
		{"id": "stage", "name": "Ska stage", "cost": 300, "income": 50},
		{"id": "ring", "name": "Boxing ring", "cost": 250, "train": 2},
		{"id": "wall", "name": "Steel wall", "cost": 250, "cover": 0.12},
	]
