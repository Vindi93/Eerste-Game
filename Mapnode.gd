class_name MapNode
extends Resource

@export var position: Vector2i
@export var owner: Gang:
	set(value):
		if value != owner:
			progress = 0   # een nieuwe eigenaar begint opnieuw te tellen
			tallies = HomeBase.after_capture(tallies)
		owner = value
@export var troops: Array[GangMember] = []   # de personages op deze tegel
@export var building: String = ""   # welk speciaal gebouw hier staat, zie Building
@export var builder: String = ""    # het type van de bende die dit gebouwd heeft, blijft bij een nieuwe eigenaar
@export var look := -1              # welk ontwerp van BuildingArt, -1 = de kaart wisselt ze af (oude spellen)
@export var wide := false            # een thuisbasis van HomeBase.SIZE bij HomeBase.SIZE blokken, met position linksboven
@export var is_bridge := false       # een brug over de rivier, hier komt nooit een gebouw
@export var is_park := false         # een blok met een park in plaats van huizen, zie MapController._mark_parks
@export var level: int = 1          # level van het gebouw, blijft bij een nieuwe eigenaar
@export var home: Gang               # de bende die hier haar thuisbasis heeft, ook als een ander die nu bezit
@export var parts: Array[String] = []   # welke onderdelen er aan de thuisbasis zijn gebouwd, zie HomeBase
@export var tallies: Dictionary = {}     # wat deze thuisbasis verder onthoudt, zie HomeBase.WON en verder
@export var patients: Array[GangMember] = []   # opgenomen in dit ziekenhuis, zij bewegen niet mee
@export var progress: int = 0       # beurten die de eigenaar al op een nieuwe rekruut wacht
@export var new_land: int = 0       # zoveel beurten van de eigenaar is dit nog nieuw gebied, zie MapController._reachable

var troop_count: int:
	get: return troops.size()

## Wie er vecht als deze tegel wordt aangevallen. In een ziekenhuis zijn dat ook de patiënten.
func defenders() -> Array[GangMember]:
	var all := troops.duplicate()
	all.append_array(patients)
	return all

## Hoeveel personages deze beurt nog mogen bewegen
var unmoved_count: int:
	get: return troops.reduce(func(total, m): return total + int(not m.has_moved), 0)

## De personages die nog mogen bewegen, de gezondste eerst en de Don als laatste
func movable_troops() -> Array[GangMember]:
	var movable := troops.filter(func(m): return not m.has_moved)
	movable.sort_custom(func(a, b): return a.health > b.health if a.is_don == b.is_don else b.is_don)
	return movable

## Haalt deze personages van de tegel. Zij hebben daarmee deze beurt bewogen.
func take_troops(members: Array[GangMember]) -> void:
	for m in members:
		m.has_moved = true
		troops.erase(m)

func add_troops(list: Array[GangMember]) -> void:
	troops.append_array(list)

func set_all_moved(moved: bool) -> void:
	for m in troops:
		m.has_moved = moved

## Herstelt elk personage met een willekeurig aantal levenspunten
func regenerate(min_amount: int, max_amount: int) -> void:
	for m in troops:
		m.heal(randi_range(min_amount, max_amount))

## Wie hier in de gym of thuisbasis mee kan trainen: wie er het langst staat, gaat voor
func trainees() -> Array[GangMember]:
	var spots: int = int(HomeBase.total(self, "train")) if is_home else Building.at_level(Building.GYM_SPOTS, level)
	return troops.filter(func(m): return m.can_train()).slice(0, spots)

var club_max_aura: int:
	get: return Building.at_level(Building.CLUB_MAX_AURA, level)

## Wie hier in de nachtclub opvalt: wie er het langst staat, gaat voor
func party_people() -> Array[GangMember]:
	return troops.filter(func(m): return m.aura < club_max_aura).slice(0, Building.at_level(Building.CLUB_SPOTS, level))

## De beste prater op deze tegel, of null als er niemand staat
func best_talker() -> GangMember:
	return troops.reduce(func(best, m): return m if best == null or m.charisma > best.charisma else best, null)

## Bedden waar nog iemand naartoe gestuurd kan worden
var free_beds: int:
	get: return Building.at_level(Building.HOSPITAL_BEDS, level) - patients.size()

## Hoeveel beurten iemand hier gemiddeld in bed ligt
func turns_to_heal(member: GangMember) -> int:
	var per_turn: float = (Building.at_level(Building.HOSPITAL_MIN, level) + Building.at_level(Building.HOSPITAL_MAX, level)) / 2.0
	return ceili((member.max_health - member.health) / per_turn)

## Wie in dit ziekenhuis een bed heeft: de patiënten, en de zwaarst gewonde troepen op deze
## tegel krijgen de bedden die over zijn
func in_bed() -> Array[GangMember]:
	var wounded := troops.filter(func(m): return m.is_wounded)
	wounded.sort_custom(func(a, b): return a.health_ratio() < b.health_ratio())
	return patients + wounded.slice(0, maxi(0, free_beds))

## Een beurt in het ziekenhuis. Wie geen bed heeft, herstelt gewoon. Wie genezen is, staat
## daarna bij de troepen op deze tegel. Geeft terug welke patiënten dat zijn.
func treat(min_amount: int, max_amount: int) -> Array[GangMember]:
	var healing := in_bed()
	for m in healing:
		m.heal(randi_range(Building.at_level(Building.HOSPITAL_MIN, level), Building.at_level(Building.HOSPITAL_MAX, level)))
	for m in troops:
		if m not in healing:
			m.heal(randi_range(min_amount, max_amount))
	var healed := patients.filter(func(m): return not m.is_wounded)
	for m in healed:
		patients.erase(m)
	add_troops(healed)
	return healed

## Hoe gezond de personages op deze tegel gemiddeld zijn, van 0 tot 1
func average_health_ratio() -> float:
	if troops.is_empty():
		return 0.0
	var total := 0.0
	for m in troops:
		total += m.health_ratio()
	return total / troops.size()

# ---------- Thuisbasis ----------

var is_home: bool:
	get: return building == Building.VILLA

var is_plot: bool:
	get: return building == Building.PLOT

## De blokken die deze plek inneemt. In spellen van voor de grote thuisbasis is dat er altijd één.
func cells() -> Array[Vector2i]:
	return CityPlan.home_cells(position) if wide else [position] as Array[Vector2i]

## Het midden, gemeten in blokken
func middle() -> Vector2:
	return Vector2(position) + Vector2.ONE * (HomeBase.SIZE if wide else 1) / 2.0

func design() -> GangDesign:
	return GangDesign.of(home.type if home else "")

## Hoe deze plek heet, zoals "Café" of "Mafia social club"
func title() -> String:
	if not is_home:
		return Building.title(building)
	return "%s %s" % [home.base_name, design().base_name()] if home else "Home base"

## De naam met hoe ver het gebouw is verbeterd, voor boven een kaartje
func heading() -> String:
	return title() if is_home or is_plot or Building.is_neutral(building) else "%s, level %d" % [title(), level]

## Hoe je deze plek op de kaart noemt, ook als er geen gebouw staat
func place_name() -> String:
	return "Bridge" if is_bridge else "Park" if is_park else "Houses" if building == "" else heading()
