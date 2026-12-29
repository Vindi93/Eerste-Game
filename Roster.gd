class_name Roster
extends ListScreen

## Scherm met alle personages uit een groep. Links kies je wie je ziet: iedereen met een bepaalde rang, of
## wie iets nodig heeft. In het midden staan ze in twee kolommen, en rechts staat alles over wie je aanklikt:
## wat perks doen, de volgende rang, waar diegene is en wat je kunt kopen.
## promotion_status(member) geeft terug wat er met de volgende rang kan:
## "" = nog niet, "full" = geen plek vrij, "ready" = kan nu.
## options(member) geeft {"note": tekst, "buttons": [[tekst, actie, kan het nu], ...],
## "weapons": zie Armory.choices, "place": waar diegene is, "go": actie om daarnaartoe te gaan}.

enum Tab { ALL, LEADERS, SOLDIERS, RUNNERS, TURNCOATS, ARMED, UNARMED, WOUNDED, IN_HOSPITAL, READY }
const TAB_NAMES := {
	Tab.ALL: "All", Tab.LEADERS: "Leaders", Tab.SOLDIERS: "Soldiers", Tab.RUNNERS: "Runners",
	Tab.TURNCOATS: "Turncoats",
	Tab.ARMED: "Armed", Tab.UNARMED: "Unarmed", Tab.WOUNDED: "Wounded", Tab.IN_HOSPITAL: "In hospital", Tab.READY: "Ready to upgrade",
}
const GROUPS := {
	"Rank": [Tab.ALL, Tab.LEADERS, Tab.SOLDIERS, Tab.RUNNERS],
	"Needs you": [Tab.READY, Tab.WOUNDED, Tab.IN_HOSPITAL, Tab.UNARMED],
	"Other": [Tab.ARMED, Tab.TURNCOATS],
}
const EMPTY_TEXTS := {
	Tab.ALL: "Nobody is here.", Tab.LEADERS: "No leaders here.", Tab.SOLDIERS: "No Soldiers here.",
	Tab.RUNNERS: "No Runners here.", Tab.TURNCOATS: "Nobody here came over from another gang.",
	Tab.ARMED: "Nobody has a weapon yet.", Tab.UNARMED: "Everyone has a weapon.",
	Tab.WOUNDED: "Nobody is wounded.", Tab.IN_HOSPITAL: "Nobody is in a hospital bed.",
	Tab.READY: "Nobody can be promoted right now.",
}

# Naam, waarde, en vanaf en tot welke waarde die opvallend goed of zwak is
const STATS := [
	["Strength", "strength", 12, 8], ["Defense", "defense", 12, 8], ["Agility", "agility", 13, 7],
	["Speed", "speed", 12, 8], ["Loyalty", "loyalty", 13, 7],
	["Charisma", "charisma", GangMember.HIGH_CHARISMA, 7], ["Aura", "aura", GangMember.REPUTATIONS[0].aura, -1],
]
const MAX_STAT := 20.0   # bij deze waarde is het balkje van een stat vol
const PERK_COLOR := MenuTheme.PERK
const STYLE_COLOR := Color("ff9d6b")
const WEAPON_COLOR := Color("8fd0ff")
const XP_COLOR := MenuTheme.GOLD
const GYM_COLOR := Color("f7b267")
const GRAY := MenuTheme.DIM
const RANK_COLORS := {
	GangMember.Rank.DON: MenuTheme.GOLD, GangMember.Rank.UNDERBOSS: Color("ff7a3c"), GangMember.Rank.CAPO: MenuTheme.EDGE,
	GangMember.Rank.SOLDIER: Color("6d5a94"), GangMember.Rank.RUNNER: MenuTheme.OFF_EDGE,
}

const PORTRAIT := Vector2(72, 88)
const BIG_PORTRAIT := Vector2(224, 280)
const WEAPON_SLOT := Vector2(96, 82)
enum Column { GROUPS, PEOPLE, DETAILS }

var tab := Tab.ALL
var members: Array[GangMember] = []
var gang: Gang
var selected: GangMember   # wie er rechts te zien is
var in_bed: Array[GangMember]   # wie van hen in een ziekenhuisbed herstelt
var hints: Dictionary   # tab -> uitleg boven de lijst
var warning: String     # staat bij alle troepen en bij de leiders, "" = geen
var on_promote: Callable
var options: Callable
var _statuses := {}     # personage -> uitkomst van promotion_status
var _tab_buttons := {}  # tab -> knop
var _rows := {}         # personage -> regel

static func create(title: String, group: Array[GangMember], group_gang: Gang, screen: Vector2, on_close: Callable,
		promotion_status: Callable, promote: Callable, member_options: Callable, tab_hints := {}, warning_text := "",
		start_tab := Tab.ALL, healing: Array[GangMember] = [], who: GangMember = null) -> Roster:
	var roster := Roster.new(title, Figure.GOLD, screen, on_close)
	roster.members = group
	roster.gang = group_gang
	roster.in_bed = healing
	roster.on_promote = promote
	roster.options = member_options
	roster.hints = tab_hints
	roster.warning = warning_text
	roster.selected = who
	for member in group:
		roster._statuses[member] = promotion_status.call(member)
	roster.split([270, 1.45, 1])
	roster._add_tabs()
	roster.show_tab(start_tab)
	return roster

func _add_tabs() -> void:
	use_column(Column.GROUPS)
	for group in GROUPS:
		add_section(group)
		for type in GROUPS[group]:
			_tab_buttons[type] = add_side_tab(TAB_NAMES[type], str(_members_in(type).size()), show_tab.bind(type))

## Een melding boven de lijst, die ook in beeld blijft als je scrolt
func show_message(text: String) -> void:
	use_column(Column.PEOPLE)
	var line := make_text(text, 22, MenuTheme.GREEN)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_header(line)

## Laat alleen de personages zien die bij deze tab horen
func show_tab(type: Tab) -> void:
	tab = type
	for other in _tab_buttons:
		var empty := _members_in(other).is_empty()
		style_side_tab(_tab_buttons[other], other == tab,
			MenuTheme.OFF_TEXT if empty else MenuTheme.GOLD if other == Tab.READY else MenuTheme.CREAM)   # goud valt op
	use_column(Column.PEOPLE)
	clear_list()
	scroll.scroll_vertical = 0
	_rows.clear()

	add_section(heading.text, "Worst health first" if tab in [Tab.WOUNDED, Tab.IN_HOSPITAL] else "Sorted by rank")
	if warning != "" and tab in [Tab.ALL, Tab.LEADERS]:
		_add_line(warning, MenuTheme.ORANGE)
	if hints.has(tab):
		_add_line(hints[tab], MenuTheme.GOLD)
	if tab == Tab.READY:
		var waiting := _statuses.values().count("full")
		if waiting > 0:
			_add_line("%d more reached the level, but there is no free spot in the next rank." % waiting, GRAY)
	var shown := _members_in(tab)
	if shown.is_empty():
		_add_line(EMPTY_TEXTS[tab], GRAY)
	start_grid(2)
	for member in shown:
		_add_member(member)
	select(selected if selected in shown else null if shown.is_empty() else shown[0])

func _members_in(type: Tab) -> Array[GangMember]:
	var found := members.filter(func(m: GangMember) -> bool:
		match type:
			Tab.LEADERS: return m.rank >= GangMember.Rank.CAPO
			Tab.SOLDIERS: return m.rank == GangMember.Rank.SOLDIER
			Tab.RUNNERS: return m.rank == GangMember.Rank.RUNNER
			Tab.TURNCOATS: return m.is_turncoat
			Tab.ARMED: return m.weapon != ""
			Tab.UNARMED: return m.weapon == ""
			Tab.WOUNDED: return m.is_wounded
			Tab.IN_HOSPITAL: return m in in_bed
			Tab.READY: return _statuses[m] == "ready"
		return true)
	if type in [Tab.WOUNDED, Tab.IN_HOSPITAL]:   # wie er het slechtst aan toe is, staat bovenaan
		found.sort_custom(func(a, b): return a.health_ratio() < b.health_ratio())
	return found

func _add_line(text: String, text_color: Color) -> void:
	var line := make_text(text, 21, text_color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(line)

func _add_member(member: GangMember) -> void:
	var row := make_row(member, gang)
	put(row)
	_rows[member] = row
	var extras := row.find_child("Extras", true, false)
	for extra in [["Can be promoted", MenuTheme.GOLD, _statuses[member] == "ready"], ["In hospital", WEAPON_COLOR, member in in_bed]]:
		if extra[2]:
			extras.add_child(make_label(extra[0], 18, extra[1]))
			extras.move_child(extras.get_child(-1), 2)   # achter de rang en het level
	row.add_child(make_cover(select.bind(member)))

## Laat rechts alles over deze persoon zien
func select(member: GangMember) -> void:
	selected = member
	for other in _rows:
		mark_card(_rows[other], other == member)
	use_column(Column.DETAILS)
	clear_list()
	scroll.scroll_vertical = 0
	if member == null:
		return
	var option: Dictionary = options.call(member)
	var is_ready: bool = _statuses[member] == "ready"
	var box := _add_box("", null, RANK_COLORS[member.rank])
	box.get_child(0).queue_free()
	box.add_theme_constant_override("separation", 12)
	_add_who(box, member, option.place)
	_add_facts(box, member)
	if option.note != "":
		box.add_child(make_text(option.note, 20, WEAPON_COLOR))
	if is_ready:
		var promote := make_button("Promote to " + GangMember.RANK_NAMES[member.rank + 1], on_promote.bind(member), true, true)
		promote.custom_minimum_size.y = 76
		box.add_child(promote)
	if not option.weapons.is_empty():
		_add_weapons(member, option.weapons)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	list.add_child(buttons)
	for entry in option.buttons:
		# Goud is wat iemand het hardst nodig heeft: een bed
		buttons.add_child(make_button(entry[0], entry[1], entry[2], entry[2] and not is_ready))
	buttons.add_child(make_button("Go to block", option.go))

## Het portret met de naam, de rang, de gezondheid en de ervaring
func _add_who(box: Container, member: GangMember, place: MapNode) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 22)
	box.add_child(top)
	top.add_child(_make_portrait(member, gang, BIG_PORTRAIT))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 7)
	top.add_child(texts)
	var title := make_text(member.name, 36)
	title.uppercase = true
	title.add_theme_font_override("font", TitleLogo.FONT)
	texts.add_child(title)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	texts.add_child(line)
	line.add_child(make_badge(member.rank_name, RANK_COLORS[member.rank]))
	line.add_child(make_label("Level %d" % member.level, 21))
	texts.add_child(make_text("Health %d/%d" % [member.health, member.max_health], 19, GRAY))
	texts.add_child(make_bar(member.health_ratio(), health_color(member.health_ratio()), 10))
	texts.add_child(make_text("XP %s  ·  %s" % [member.xp_text(), member.kills_text()], 19, GRAY))
	if member.rank < GangMember.Rank.UNDERBOSS:
		var next_rank: String = GangMember.RANK_NAMES[member.rank + 1]
		texts.add_child(make_text({"ready": "Ready to become %s" % next_rank, "full": "Needs a free %s spot" % next_rank}.get(_statuses[member],
			"%s at level %d" % [next_rank, GangMember.RANK_LEVELS[member.rank + 1]]), 19, GRAY))
	texts.add_child(make_text("Now at: " + place.place_name(), 19))

## Alle stats, en wat de vechtstijl, het wapen en de perks precies doen
func _add_facts(box: Container, member: GangMember) -> void:
	var stats := make_grid(2, 4)
	stats.add_theme_constant_override("h_separation", 30)
	box.add_child(stats)
	for stat in STATS:
		stats.add_child(_make_stat(stat[0], member.get(stat[1]), stat[2], stat[3]))
	var style := FightStyle.of(member, gang.type)
	box.add_child(make_text("%s: %s" % [FightStyle.title(style), FightStyle.description(style)], 20, STYLE_COLOR))
	for perk in member.perks:
		box.add_child(make_text("%s: %s" % [Perk.title(perk), Perk.description(perk)], 20, PERK_COLOR))
	if member.reputation > 0:
		box.add_child(make_text("%s: enemies hit %d%% softer" % [member.reputation_title, roundi(member.intimidation() * 100)], 20, member.reputation_color))
	if member.training > 0 or member.trained > 0:
		var gym_text := "Gym: %d of %d improvements" % [member.trained, Building.MAX_TRAINED]
		if member.training > 0 and member.can_train():
			gym_text += ", busy with the next"
		box.add_child(make_text(gym_text, 20, GYM_COLOR))

## Alle wapens naast elkaar, met wat het kost om te wisselen
func _add_weapons(member: GangMember, choices: Array) -> void:
	add_section("Weapon", "Unarmed" if member.weapon == "" else "%s: %s" % [Weapon.title(member.weapon), Weapon.bonus_text(member.weapon)])
	start_grid(choices.size())
	for choice in choices:
		var card := make_weapon_card(choice.type, choice.note, choice.action, choice.possible)
		mark_card(card, choice.type == member.weapon)
		card.tooltip_text = Weapon.bonus_text(choice.type)
		put(card)
	_grid = null
	if member.weapon != "":
		list.add_child(make_button("Put the %s in your inventory" % Weapon.title(member.weapon).to_lower(), options.call(member).store))

## Een vakje met een plaatje van het wapen en een korte tekst, zoals de prijs
static func make_weapon_card(type: String, note: String, action: Callable, enabled := true) -> PanelContainer:
	var panel := make_panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.get_theme_stylebox("panel").set_content_margin_all(6)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	box.modulate.a = 1.0 if enabled else 0.45
	panel.add_child(box)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(80, 76)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.draw.connect(func(): draw_weapon(picture, type, Rect2(Vector2(6, 6), picture.size - Vector2(12, 12))))
	box.add_child(picture)
	for label: Label in [make_label(Weapon.short_title(type), 19), make_heading(note, MenuTheme.GOLD, 22)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	if enabled:
		panel.add_child(make_cover(action))
	return panel

## De kleur van een balkje voor de gezondheid
static func health_color(ratio: float) -> Color:
	return MenuTheme.HEALTH if ratio > 0.6 else MenuTheme.GOLD if ratio > 0.3 else MenuTheme.EDGE

## Een stat met een balkje. Opvallend goed is groen, opvallend zwak is oranje.
static func _make_stat(title: String, value: int, good: int, bad: int) -> Control:
	var stat := Control.new()
	stat.custom_minimum_size.y = 30
	stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat.draw.connect(func():
		var color := MenuTheme.GREEN if value >= good else MenuTheme.ORANGE if value <= bad else MenuTheme.GOLD
		stat.draw_string(ThemeDB.fallback_font, Vector2(0, 22), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GRAY)
		stat.draw_string(ThemeDB.fallback_font, Vector2(stat.size.x - 40, 22), str(value), HORIZONTAL_ALIGNMENT_RIGHT, 40, 19, MenuTheme.CREAM)
		MenuTheme.draw_bar(stat, Rect2(94, 11, stat.size.x - 94 - 40, 8), value / MAX_STAT, color))
	return stat

## Eén compacte regel: het portret, dan de naam met daaronder de rang, het level, perks en andere
## bijzonderheden en een balkje voor de gezondheid, en rechts het wapen. Met with_stats staan ook de
## belangrijkste stats erbij, voor als je iemand moet kiezen.
static func make_row(member: GangMember, gang: Gang, with_stats := false) -> PanelContainer:
	var panel := make_panel(RANK_COLORS[member.rank])
	var style := panel.get_theme_stylebox("panel")
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	style.content_margin_left = 18
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var top := MarginContainer.new()   # hier kan een knop overheen die de hele regel aantikbaar maakt
	box.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	top.add_child(row)
	row.add_child(_make_portrait(member, gang))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	var name_label := make_label(member.name, 24)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(name_label)

	var extras := HFlowContainer.new()
	extras.name = "Extras"
	extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	extras.add_theme_constant_override("h_separation", 9)
	extras.add_theme_constant_override("v_separation", 0)
	info.add_child(extras)
	extras.add_child(make_badge(member.rank_name, RANK_COLORS[member.rank]))
	extras.add_child(make_label("Level %d" % member.level, 18))
	extras.add_child(make_label(FightStyle.title(FightStyle.of(member, gang.type)), 18, STYLE_COLOR))
	for perk in member.perks:
		extras.add_child(make_label(Perk.title(perk), 18, PERK_COLOR))
	if member.reputation > 0:
		extras.add_child(make_label(member.reputation_title, 18, member.reputation_color))
	if member.training > 0 or member.trained > 0:
		extras.add_child(make_label("Gym %d/%d" % [member.trained, Building.MAX_TRAINED], 18, GYM_COLOR))
	if member.is_turncoat:
		extras.add_child(make_label("Turncoat from " + GangType.title(member.turned_from), 18,
			GangType.INFO[member.turned_from].color.lightened(0.3)))
	if with_stats:
		info.add_child(make_label("Str %d  Def %d  Agi %d  Spd %d  Loy %d" % [
			member.strength, member.defense, member.agility, member.speed, member.loyalty], 18, GRAY))
	info.add_child(_make_health(member))
	row.add_child(_make_weapon_slot(member.weapon))
	return panel

## Een gekleurd vakje met de rang erin
static func make_badge(text: String, color: Color) -> Label:
	var label := make_label(text, 17, MenuTheme.DARK_TEXT if color.get_luminance() > 0.45 else Color.WHITE)
	label.uppercase = true
	label.add_theme_font_override("font", TitleLogo.FONT)
	var style := MenuTheme.box(color, color, 0)
	style.set_corner_radius_all(3)
	style.content_margin_left = 9
	style.content_margin_right = 9
	label.add_theme_stylebox_override("normal", style)
	return label

static func _make_health(member: GangMember) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size.y = 18
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(func():
		var ratio := member.health_ratio()
		var width := bar.size.x
		if member.is_wounded:   # wie gewond is, krijgt het precieze getal erbij
			width -= 82
			bar.draw_string(ThemeDB.fallback_font, Vector2(width + 4, 15), "%d/%d" % [member.health, member.max_health], HORIZONTAL_ALIGNMENT_RIGHT, 78, 17, GRAY)
		MenuTheme.draw_bar(bar, Rect2(0, 5, width, 10), ratio,
			health_color(ratio)))
	return bar

## Het wapen dat iemand draagt, of een gestippeld vak als dat er niet is
static func _make_weapon_slot(weapon: String) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = WEAPON_SLOT
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.draw.connect(func():
		var area := Rect2(Vector2.ONE, WEAPON_SLOT - Vector2.ONE * 2)
		if weapon == "":
			var corners := [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
			for i in range(4):
				slot.draw_dashed_line(corners[i], corners[(i + 1) % 4], MenuTheme.FIELD_EDGE, 2, 6)
			MenuIcon.draw(slot, "inventory", Vector2(WEAPON_SLOT.x / 2, 30), 28, GRAY)
		else:
			slot.draw_style_box(MenuTheme.box(MenuTheme.FIELD, MenuTheme.FIELD_EDGE, 2), area)
			draw_weapon(slot, weapon, Rect2(8, 6, WEAPON_SLOT.x - 16, 46))
		slot.draw_string(ThemeDB.fallback_font, Vector2(2, 70), "Unarmed" if weapon == "" else Weapon.short_title(weapon),
			HORIZONTAL_ALIGNMENT_CENTER, WEAPON_SLOT.x - 4, 16, GRAY if weapon == "" else MenuTheme.CREAM))
	return slot

## Tekent een wapen schuin, zo groot als het in dit vak past
static func draw_weapon(canvas: CanvasItem, weapon: String, area: Rect2, turned := -0.35, biggest := 3.0) -> void:
	var prop := GrittyLook.prop_area(weapon)
	var turned_size := Vector2(absf(cos(turned)) * prop.size.x + absf(sin(turned)) * prop.size.y,
		absf(sin(turned)) * prop.size.x + absf(cos(turned)) * prop.size.y)
	var zoom := minf(biggest, minf(area.size.x / turned_size.x, area.size.y / turned_size.y))
	var turn := Transform2D(turned, Vector2.ONE * zoom, 0, area.get_center())
	canvas.draw_set_transform_matrix(turn.translated_local(-prop.get_center()))
	GrittyLook.draw_prop(canvas, weapon)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _make_portrait(member: GangMember, gang: Gang, area := PORTRAIT) -> Control:
	var portrait := Control.new()
	portrait.custom_minimum_size = area
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Style.is_gritty():
		portrait.draw.connect(func():
			Mugshot.draw(portrait, gang.type, Mugshot.key_of(member, gang.type), Rect2(Vector2.ZERO, area), gang.color))
		return portrait
	# Lichte achtergrond, zodat de zwarte lijnen goed te zien zijn
	var backdrop := Panel.new()
	backdrop.size = area
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop_style := StyleBoxFlat.new()
	backdrop_style.bg_color = BattleGround.STREET
	backdrop_style.set_corner_radius_all(5)
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	portrait.add_child(backdrop)
	var figure := Figure.new()
	figure.position = Vector2(area.x / 2, area.y * 0.52)
	figure.scale = Vector2.ONE * (1.3 if member.is_don else 1.15) * area.x / PORTRAIT.x
	figure.show_member(member, gang.color, gang.type)
	portrait.add_child(figure)
	return portrait
