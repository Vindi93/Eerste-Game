class_name GangScreen
extends ListScreen

## Scherm waarop je tijdens het spel ziet hoe elke bende ervoor staat, met haar sterktes en zwaktes.

const GRAY := MenuTheme.DIM

## Verdeelt de ruimte over zoveel bendes
func make_room(gangs: int) -> void:
	split([1])
	start_grid(gangs if gangs < 5 else ceili(gangs / 2.0))

## Laat zien hoe een bende in dit spel ervoor staat. stats komt uit MapController._stats_of().
## don_place is waar haar Don is, en on_go brengt je naar die plek.
func add_standing(gang: Gang, stats: Dictionary, rules: CityRules, don_place: MapNode, on_go: Callable) -> void:
	var face := don_of(gang.type)
	if stats.don and face != "":
		face = Mugshot.key_of(stats.don, gang.type)
	var box := add_gang_box(gang.gang_name, gang.type, gang.color, face)
	if not stats.alive:
		box.add_child(make_text("Defeated", 22, GRAY))
		return
	if gang.is_rogue:
		box.add_child(make_text("Their gang fell apart. %s left, out for revenge on %s." % [
			stats.troops, "you" if gang.revenge_on.is_player else gang.revenge_on.name_with_the], 22, GRAY))
		return
	if gang.is_player:
		box.add_child(make_text("This is your gang", 22, MenuTheme.GOLD))

	add_numbers(box, [
		[str(stats.troops), "Troops"], ["+$%d" % stats.income, "Income"], ["$%d" % gang.money, "Money"],
		[str(stats.blocks), "Blocks"], [str(stats.buildings), "Buildings"], [str(stats.wounded), "Wounded"],
	])
	_add_city(box, gang, rules)
	if stats.don:
		var text := "Don: %s, level %d" % [stats.don.name, stats.don.level]
		if stats.don.character != "":
			text += "\n" + GangDesign.of(gang.type).don(stats.don.character).get("story", "")
		box.add_child(make_text(text.strip_edges(), 20, MenuTheme.GOLD))
		box.add_child(make_place(don_place, on_go))
	var heirs: Array = stats.heirs.map(func(m): return "%s (%s)" % [m.name, m.rank_name])
	box.add_child(make_text("Next in line: " + ("nobody" if heirs.is_empty() else ", ".join(heirs)), 20, MenuTheme.GOLD))
	if gang.type != "":   # spellen van voor de gangtypes
		_add_traits(box, gang.type)

## Hoeveel van de stad ze heeft en hoe sterk ze is, met een streepje op de grens die ertoe doet
func _add_city(box: VBoxContainer, gang: Gang, rules: CityRules) -> void:
	var share := rules.share_of(gang)
	var text := "City: %d%%" % floori(share * 100)
	if gang.city_turns > 0:
		text += ", held for %d of %d turns" % [gang.city_turns, CityRules.WIN_TURNS]
	box.add_child(make_text(text, 20))
	box.add_child(_make_marked_bar(share, gang.color, rules.win_share()))
	var parts := rules.strengths()
	if not parts.has(gang):
		return
	var limit := CityRules.limit(parts.size())
	var part: Dictionary = parts[gang]
	var shares := "income %d%%, troops %d%%" % [roundi(part.income * 100), roundi(part.troops * 100)]
	if rules.counts_businesses():
		shares += ", businesses %d%%" % roundi(part.businesses * 100)
	box.add_child(make_text("Strength: %d%% (%s)" % [floori(part.all * 100), shares], 20))
	box.add_child(_make_marked_bar(part.all, gang.color, limit))
	if gang == rules.strongest:
		box.add_child(make_text("The others go for %s first" % ("you" if gang.is_player else "them"), 20, MenuTheme.ORANGE))

func _make_marked_bar(part: float, color: Color, mark: float) -> Control:
	var bar := make_bar(part, color)
	if mark < 1:
		bar.draw.connect(func(): bar.draw_rect(Rect2(bar.size.x * mark - 2, -3, 4, bar.size.y + 6), MenuTheme.CREAM))
	return bar

func _add_traits(box: VBoxContainer, type: String) -> void:
	for line in GangType.strengths(type):
		box.add_child(make_text("+ " + line, 22, MenuTheme.GREEN))
	for line in GangType.weaknesses(type):
		box.add_child(make_text("− " + line, 22, MenuTheme.ORANGE))
