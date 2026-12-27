class_name HomeArena

## De thuisbasis van elke bende heeft een eigen vechtplek, ook als een ander die nu bezit. Zo'n plek
## heet "villa_" met het type van de bende erachter. Onder die naam staan de kleuren in BattleGround,
## de meubels in Room en de losse voorwerpen in Prop.

const MAFIA := "villa_mafia"
const YAKUZA := "villa_yakuza"
const BIKERS := "villa_bikers"
const SKINHEADS := "villa_skinheads"
const MIAMI := "villa_miami"
const IRISH := "villa_irish"
const HOOLIGANS := "villa_hooligans"
const CARTELS := "villa_cartels"

# Kort, want ze staan met drie naast elkaar op de knoppen van FightSetupScreen
const NAMES := {
	MAFIA: "Mafia courtyard",
	YAKUZA: "Yakuza dojo",
	BIKERS: "Biker garage",
	SKINHEADS: "Ska stage",
	MIAMI: "Miami terrace",
	IRISH: "Irish distillery",
	HOOLIGANS: "Football pitch",
	CARTELS: "Hacienda",
}

## De vechtplek van de bende die hier haar thuisbasis heeft
static func of(node: MapNode) -> String:
	var place := "villa_" + node.home.type if node.home else ""
	return place if NAMES.has(place) else Building.VILLA

## Of dit de vechtplek van een thuisbasis is
static func is_home(place: String) -> bool:
	return place == Building.VILLA or NAMES.has(place)
