extends GangDesign

## Wat deze gang herkenbaar maakt. Zie GangDesign voor wat hier allemaal in kan.

func dons() -> Array[Dictionary]:
	return [
		{"id": "lorcan", "name": "Lorcan Tierney", "figure": GrittyLook.DON, "story": "The old fox. He has seen it all, with one eye."},
	]

func base_name() -> String:
	return "pub"

func growth() -> String:
	return HomeBase.LABOR

func parts() -> Array[Dictionary]:
	return [
		{"id": "still", "name": "Copper still", "cost": 600, "income": 110},
		{"id": "barn", "name": "Smugglers' barn", "cost": 250, "weapon_discount": 0.2},
		{"id": "rooms", "name": "Guest rooms", "cost": 350, "cousin_turns": 3},
		{"id": "ring", "name": "Boxing ring", "cost": 200, "underdog_xp": 0.5},
		{"id": "stage", "name": "Ceilí stage", "cost": 200, "wake": 10},
		{"id": "wall", "name": "Wall and towers", "cost": 200, "underdog_hit": 0.15},
		{"id": "well", "name": "Wishing well", "cost": 150, "luck": 0.04},
	]

func quotes() -> Dictionary:
	return {
		"win": ["Outnumbered, were we? Didn't notice.", "Put the kettle on, lads. We're done here.", "The old fox still bites.", "Sláinte! First round's on them."],
		"lose": ["We've lost better streets than this one.", "Ah, sure. It's a grand night for a wake.", "A fox chews off its own leg before it stays in a trap.", "Laugh now. The Irish hold a grudge for centuries."],
		"betrayed": ["His own mother will hear of this.", "I taught that lad to box. God forgive me.", "Thirty pieces of silver. I hope he counted them."],
	}
