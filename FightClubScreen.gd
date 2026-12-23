class_name FightClubScreen
extends ListScreen

## Scherm van de fight club. Hier spreekt de speler een gevecht af, of antwoordt op een uitdaging.
## Bij een uitdaging liggen de grootte en de inzet vast, maar de speler kiest of het tot de dood is.

signal decided(agreed: bool)

const GRAY := Color(0.75, 0.75, 0.8)
const YELLOW := Color("ffd76a")
const RED := Color("ff9a8f")

var club: FightClub
var deal: FightClub.Deal
var player: Gang
var picked: Array[GangMember] = []
var _rows := {}               # personage -> regel
var _fight_button: Button
var _count: Label

func _init(fight_club: FightClub, new_deal: FightClub.Deal, own_gang: Gang, screen: Vector2) -> void:
	super("Fight club", Figure.GOLD, screen, func(): decided.emit(false))
	club = fight_club
	deal = new_deal
	player = own_gang
	if deal.opponent == null:
		_show_closed()
		return
	_fight_button = make_button("", func():
		deal.teams[player] = picked
		decided.emit(true), true, Figure.INK)
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Figure.GOLD.darkened(0.15) if state == "pressed" else Figure.GOLD
		style.set_corner_radius_all(14)
		_fight_button.add_theme_stylebox_override(state, style)
	for state in ["font_hover_color", "font_pressed_color"]:
		_fight_button.add_theme_color_override(state, Figure.INK)
	_fight_button.custom_minimum_size.y = 100
	_fight_button.add_theme_font_size_override("font_size", 28)
	scroll.add_sibling(_fight_button)
	if _is_challenged():
		close_button.text = "Refuse (your Don loses %d aura)" % FightClub.REFUSE_AURA
	else:
		_fit_size()
	_fill(true)

func _is_challenged() -> bool:
	return deal.opponent == player

func _enemy() -> Gang:
	return deal.other(player)

func _show_closed() -> void:
	_add_intro()
	var text := "Every other gang fought recently. Come back next turn."
	if player.challenge_wait > 0:
		text = "You can challenge a gang again in %d turn%s." % [player.challenge_wait, "" if player.challenge_wait == 1 else "s"]
	list.add_child(make_text(text, 26, YELLOW))

func _add_intro() -> void:
	var box := add_box("Neutral ground", Building.FIGHT_CLUB, Color("5a4a6a"))
	box.add_child(make_text(Building.description(Building.FIGHT_CLUB, 1), 22, GRAY))

## Bouwt de lijst op. Met new_team worden de vechters opnieuw voorgesteld.
func _fill(new_team: bool) -> void:
	var scroll_value := scroll.scroll_vertical
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	if _is_challenged():
		_add_challenge()
	else:
		_add_intro()
		_add_opponents()
		_add_sizes()
	_add_rules()
	if not _is_challenged():
		_add_stakes()
	_add_team(new_team)
	if is_inside_tree():
		scroll_to(scroll_value)

func _changed(new_team := false) -> void:
	club.fix_stake(deal)
	_fill(new_team)

# ---------- Onderdelen ----------

func _add_challenge() -> void:
	var enemy := _enemy()
	var box := add_box("%s challenge you!" % enemy.name_with_the.capitalize(), GangType.icon(enemy.type), enemy.color)
	box.add_child(make_text("%s%s with bare fists." % [_size_text(deal.size), " between leaders" if deal.leaders else ""], 26))
	box.add_child(make_text("If you win: %s." % club.prize_text(deal, player), 24, Color("7ee08a")))
	box.add_child(make_text("If you lose: %s." % club.prize_text(deal, enemy), 24, RED))
	var fighters: Array = deal.teams[enemy].map(func(m): return "%s (%s, level %d)" % [m.first_name, m.rank_name, m.level])
	box.add_child(make_text("They send: " + ", ".join(fighters), 22, GRAY))

func _add_opponents() -> void:
	var box := add_box("Who do you challenge?")
	var choices := []
	for gang in club.opponents(player):
		choices.append([gang.gang_name, gang == deal.opponent, true, func():
			deal.opponent = gang
			deal.buildings.clear()
			_fit_size()
			_fill(true), gang.color])
	_add_choices(box, choices, 2)

func _add_sizes() -> void:
	var box := add_box("How many fighters?")
	var own := club.fit_members(player).size()
	var theirs := club.fit_members(deal.opponent).size()
	var choices := []
	for amount in FightClub.SIZES:
		choices.append([_size_text(amount), amount == deal.size, amount <= mini(own, theirs), func():
			deal.size = amount
			deal.leaders = deal.leaders and amount == 1
			_changed(true)])
	_add_choices(box, choices, 5)
	box.add_child(make_text("Fit to fight: %d of yours, %d of theirs. That takes at least %d%% health%s." % [
		own, theirs, roundi(FightClub.FIT * 100), ", and yours must not have moved yet"], 20, GRAY))
	if deal.size == 1:
		var possible := _leaders_possible()
		_add_choices(box, [
			["Anyone", not deal.leaders, true, func():
				deal.leaders = false
				_changed(true)],
			["Leaders only", deal.leaders, possible, func():
				deal.leaders = true
				_changed(true)]], 2)
		box.add_child(make_text("Leaders are Capos, Underbosses and Dons. They fight for high stakes: up to $%d, or even a villa." % FightClub.LEADER_MONEY[-1]
			if possible else "A fight between leaders needs a fit Capo or higher on both sides.", 20, GRAY))

func _add_rules() -> void:
	var box := add_box("When does it end?")
	_add_choices(box, [
		["Until %d%% health" % roundi(FightClub.KNOCKOUT * 100), not deal.deadly, true, func():
			deal.deadly = false
			_fill(false)],
		["To the death", deal.deadly, true, func():
			deal.deadly = true
			_fill(false), Color("d8453e")]], 2)
	box.add_child(make_text("Whoever drops to %d%% health is out, but nobody dies." % roundi(FightClub.KNOCKOUT * 100) if not deal.deadly
		else "Whoever falls is gone for good. If a Don falls, the gang needs an heir.", 20, RED if deal.deadly else GRAY))

func _add_stakes() -> void:
	var box := add_box("What is at stake?")
	var names := {FightClub.Stake.MONEY: "Money", FightClub.Stake.BUILDING: "A building", FightClub.Stake.TRUCE: "A truce"}
	var choices := []
	for stake in names:
		choices.append([names[stake], stake == deal.stake, club.can_stake(deal, stake), func():
			deal.stake = stake
			_changed()])
	_add_choices(box, choices, 3)
	match deal.stake:
		FightClub.Stake.MONEY:
			_add_choices(box, club.amounts(deal).map(func(amount): return ["$%d" % amount, amount == deal.amount, true, func():
				deal.amount = amount
				_fill(false)]), 3)
		FightClub.Stake.BUILDING:
			for gang in [player, deal.opponent]:
				box.add_child(make_text("You put up:" if gang == player else "They put up:", 22, GRAY))
				_add_choices(box, club.stakeable(gang, deal.leaders).map(func(node):
					return ["%s, level %d" % [Building.title(node.building), node.level], node == deal.buildings[gang], true, func():
						deal.buildings[gang] = node
						_fill(false)]), 2)
			box.add_child(make_text("Up to %d of the winning fighters move in to guard it." % FightClub.GUARDS, 20, GRAY))
		FightClub.Stake.TRUCE:
			box.add_child(make_text("The loser cannot attack the winner for %d turns, unless the winner attacks first." % FightClub.TRUCE_TURNS, 20, GRAY))

func _add_team(new_team: bool) -> void:
	var fit := club.fit_members(player, deal.leaders)
	if new_team:
		picked = fit.slice(0, deal.size)
	var box := add_box("Who fights for you?")
	_count = make_text("", 24, YELLOW)
	box.add_child(_count)
	_rows.clear()
	for member in fit:
		var row := Roster.make_row(member, player, true)
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.pressed.connect(_toggle.bind(member))
		row.add_child(button)
		list.add_child(row)
		_rows[member] = row
	_update_team()

func _toggle(member: GangMember) -> void:
	if member in picked:
		picked.erase(member)
	elif picked.size() < deal.size:
		picked.append(member)
	elif deal.size == 1:
		picked = [member] as Array[GangMember]
	_update_team()

func _update_team() -> void:
	for member in _rows:
		var selected: bool = member in picked
		_rows[member].modulate = Color.WHITE if selected else Color(1, 1, 1, 0.45)
		var style: StyleBoxFlat = _rows[member].get_theme_stylebox("panel")
		style.border_color = player.color
		style.set_border_width_all(3 if selected else 0)
	_fight_button.text = "Fight!" if _is_challenged() else "Challenge " + deal.opponent.name_with_the
	var ready := picked.size() == deal.size
	_fight_button.disabled = not ready
	_count.text = "%d of %d chosen." % [picked.size(), deal.size]
	if _rows.size() < deal.size:
		_count.text = "You have only %d fit for this fight, so you can only refuse." % _rows.size()
	elif deal.size > 1:
		_count.text += " Tap someone to take them out or put them in."
	if ready and not _is_challenged():
		deal.teams[player] = picked
		var most := club.most_at_risk(deal.opponent, deal.deadly)
		if deal.size > most:
			_fight_button.disabled = true
			_count.text += "\n%s will not risk that many people. Right now they send at most %d%s." % [
				_enemy().name_with_the.capitalize(), most, " to a fight to the death" if deal.deadly else ""]
			return
		var chance := club.accept_chance(deal)
		_count.text += "\n%s will %s." % [_enemy().name_with_the.capitalize(),
			"probably accept" if chance > 0.65 else "maybe accept" if chance > 0.35 else "probably refuse"]

# ---------- Hulpjes ----------

func _size_text(amount: int) -> String:
	return "%dv%d" % [amount, amount]

func _leaders_possible() -> bool:
	return not club.fit_members(player, true).is_empty() and not club.fit_members(deal.opponent, true).is_empty()

## Zorgt dat de grootte kan bij deze tegenstander
func _fit_size() -> void:
	var most := mini(club.fit_members(player).size(), club.fit_members(deal.opponent).size())
	while deal.size > maxi(1, most):
		deal.size = FightClub.SIZES[FightClub.SIZES.find(deal.size) - 1]
	deal.leaders = deal.leaders and _leaders_possible()
	club.fix_stake(deal)

## Knoppen waarvan er één gekozen is. Elke keuze is [tekst, gekozen, kan het, actie, eventueel een kleur].
func _add_choices(box: Control, choices: Array, columns: int) -> void:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for choice in choices:
		var button := make_button(choice[0], choice[3], choice[2])
		var tint: Color = choice[4] if choice.size() > 4 else player.color
		for state in ["normal", "hover", "pressed"]:
			var style := StyleBoxFlat.new()
			style.bg_color = tint.darkened(0.35) if choice[1] else Color(0.24, 0.24, 0.3)
			style.border_color = Color.WHITE if choice[1] else Color(0.36, 0.36, 0.44)
			style.set_border_width_all(3 if choice[1] else 1)
			style.set_corner_radius_all(10)
			button.add_theme_stylebox_override(state, style)
		grid.add_child(button)
