extends GangDesign

## De Dock Dogs: een voetbalclub die begint op een modderveld en eindigt in een vol stadion.

func dons() -> Array[Dictionary]:
	return [{"id": "jamie", "name": "Jamie Thorne", "figure": GrittyLook.DON, "story": "Always the first one over the fence."}]

func base_name() -> String:
	return "stadium"

func growth() -> String:
	return HomeBase.CREW

func parts() -> Array[Dictionary]:
	return [
		{"id": "stand", "name": "Main Stand", "cost": 500, "needs": 18, "per_member": 4},
		{"id": "shop", "name": "Fan Shop", "cost": 250, "needs": 15, "win_money": 60},
		{"id": "ultras", "name": "Ultras End", "cost": 350, "needs": 18, "recruit_turns": 3},
		{"id": "lights", "name": "Floodlights", "cost": 200, "needs": 20, "match": 0.5},
		{"id": "coach", "name": "Away Coach", "cost": 150, "group_discount": 0.25},
		{"id": "pub", "name": "The Dog House", "cost": 200, "courage": 0.1},
		{"id": "gate", "name": "Bulldog Gate", "cost": 200, "crowd_cover": 0.02},
	]

func quotes() -> Dictionary:
	return {
		"win": ["Full time! Get in!", "Easy! Easy! Easy!", "Home win. Again.", "You only sing when you're winning. We're singing."],
		"lose": ["Ref! Where was the ref?", "That's just the first leg, mate.", "We go again Saturday.", "Lost the match. Won the singing."],
		"betrayed": ["Changed shirts at half time, did he?", "Transfer window's shut, you snake!", "Never bring that name into the pub again."],
	}
