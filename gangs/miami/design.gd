extends GangDesign

## Flamingo Bay: een hotel aan het strand dat begint als klein motel. De tekeningen komen uit de
## map miami/bron in de projectbestanden.

func base_name() -> String:
	return "beach hotel"

func growth() -> String:
	return HomeBase.CREDIT

func parts() -> Array[Dictionary]:
	return [
		{"id": "club", "name": "Club Neon", "cost": 500, "income": 60, "per_star": 10},
		{"id": "marina", "name": "Boat workshop", "cost": 350, "shipment": 280},
		{"id": "penthouse", "name": "Penthouse", "cost": 350, "poach": 0.3},
		{"id": "cars", "name": "Exotic cars", "cost": 200, "loyalty_gifts": 0.5},
		{"id": "pool", "name": "Pool", "cost": 150, "pool": 2},
		{"id": "flamingo", "name": "Giant flamingo", "cost": 100, "dazzle": 1},
		{"id": "wall", "name": "Wall and gate", "cost": 200, "guards": 3},
	]

func dons() -> Array[Dictionary]:
	return [
		{"id": "rafa", "name": "Rafa Salazar", "figure": GrittyLook.DON, "story": "Started with nothing and shares nothing."},
	]

func quotes() -> Dictionary:
	return {
		"win": ["Baby, that was cheap.", "Somebody film that? Tell me somebody filmed that.", "The city looks better in pink.", "You just got outspent."],
		"lose": ["You scratched the car. You actually scratched the car.", "It's only money. I'll make more by morning.", "Turn the music up. I don't want to hear about it.", "Enjoy the block. I'm buying the street."],
		"betrayed": ["Everybody has a price. I hate that his was so low.", "Take his name off the guest list.", "I would have paid double. Idiot."],
	}
