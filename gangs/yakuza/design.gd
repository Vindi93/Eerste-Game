extends GangDesign

## Wat deze gang herkenbaar maakt. Zie GangDesign voor wat hier allemaal in kan.

func dons() -> Array[Dictionary]:
	return [{"id": "shigeru", "name": "Shigeru Kurogane", "figure": GrittyLook.DON,
		"story": "An oyabun of the old school. He never raises his voice."}]

func base_name() -> String:
	return "estate"

func growth() -> String:
	return HomeBase.PATHS

func parts() -> Array[Dictionary]:
	return [
		{"id": "forge", "name": "Sword forge", "cost": 250, "katana_turns": 5},
		{"id": "dojo", "name": "Dojo", "cost": 250, "after": [["forge"]], "train": 3},
		{"id": "shrine", "name": "Blossom shrine", "cost": 250, "after": [["forge", "dojo"]], "perk_turns": 8},
		{"id": "bathhouse", "name": "Bathhouse", "cost": 150, "nurse": 20},
		{"id": "pachinko", "name": "Pachinko hall", "cost": 350, "after": [["bathhouse"]], "gamble": 90},
		{"id": "koi_pond", "name": "Koi pond", "cost": 150, "after": [["bathhouse", "pachinko"]], "patience": 5},
		{"id": "pagoda", "name": "Pagoda", "cost": 300, "after": [["forge", "dojo", "shrine"], ["bathhouse", "pachinko", "koi_pond"]], "oyabun": 0.05},
		{"id": "wall", "name": "Wall and gate", "cost": 150, "few_cover": 0.18},
	]

func quotes() -> Dictionary:
	return {
		"win": ["The blade was drawn once. Once was enough.", "Discipline beats numbers. Every time.", "Bow, and you may walk home.", "The koi swims upstream. You stood in the water."],
		"lose": ["A fallen petal is not a fallen tree.", "We leave. We do not run.", "I will sharpen the blade myself tonight.", "Patience is also a weapon."],
		"betrayed": ["He broke his oath. The oath does not forget.", "Remove his name from the wall.", "Honour cannot be bought. Clearly, he could."],
	}
