class_name Armory
extends RefCounted

## De wapenvoorraad van de speler: in het groot inkopen, uitdelen en verkopen. Wat er ligt, staat in
## Gang.stock. De computer heeft geen voorraad, die geeft wapens meteen aan iemand.

const AMOUNTS := [1, 5, 10]   # zoveel verkoop je er tegelijk

var map: MapController
var _amounts := {}            # wapen -> hoeveel er in het scherm gekozen is om te kopen

func _init(controller: MapController) -> void:
	map = controller

# ---------- Regels ----------

## Wat je voor een wapen uit de voorraad terugkrijgt, naar wat het deze bende zelf kost. Zo valt er met
## korting nooit geld te verdienen aan kopen en weer verkopen.
func resale(gang: Gang, type: String) -> int:
	return floori(map._weapon_price(gang, Weapon.price(type)) * HomeRules.RESALE)

func buy(gang: Gang, type: String, amount: int) -> bool:
	if Weapon.is_forged(type) or not map._pay(gang, map._weapon_price(gang, Weapon.price(type)) * amount, GameStats.WEAPONS):
		return false
	gang.store(type, amount)
	return true

func sell(gang: Gang, type: String, amount: int) -> void:
	amount = mini(amount, gang.in_stock(type))
	gang.store(type, -amount)
	gang.money += resale(gang, type) * amount
	map.game_stats.earned(gang, resale(gang, type) * amount)

## Wie nu een wapen kan krijgen. Wie in een ziekenhuisbed is opgenomen, kan dat niet.
func _reachable(gang: Gang) -> Array[GangMember]:
	var found: Array[GangMember] = []
	for node: MapNode in map.nodes.values():
		if node.owner == gang:
			found.append_array(node.troops)
	return found

## Wie met dit wapen beter af is: eerst wie niets heeft, dan het slechtste wapen, dan de hoogste rang
func candidates(gang: Gang, type: String) -> Array[GangMember]:
	var found := _reachable(gang).filter(func(m): return Weapon.price(m.weapon) < Weapon.price(type))
	found.sort_custom(func(a, b):
		if a.weapon != b.weapon:
			return Weapon.price(a.weapon) < Weapon.price(b.weapon)
		if a.rank != b.rank:
			return a.rank > b.rank
		return a.level > b.level if a.level != b.level else a.name < b.name)
	return found

## Ligt er iets in de voorraad waar iemand beter van wordt?
func is_useful(gang: Gang) -> bool:
	if gang.stock.is_empty():
		return false
	var best: int = gang.stock.keys().map(Weapon.price).max()
	return _reachable(gang).any(func(m): return Weapon.price(m.weapon) < best)

## Wat het kost om deze leden dit wapen te geven. Eerst gaat de voorraad op, bij wie een nieuw wapen het
## duurst zou zijn. De rest wordt gekocht, met hun oude wapen als inruil.
func plan(gang: Gang, type: String, members: Array) -> Dictionary:
	var order := members.duplicate()
	order.sort_custom(func(a, b): return Weapon.price(a.weapon) < Weapon.price(b.weapon))
	var from_stock := order.slice(0, gang.in_stock(type))
	var bought := order.slice(from_stock.size())
	var costs := {}   # oud wapen -> prijs, want die is voor iedereen gelijk
	var cost := 0
	for m in bought:
		if not costs.has(m.weapon):
			costs[m.weapon] = map._weapon_cost(gang, m, type)
		cost += costs[m.weapon]
	return {"stock": from_stock, "buy": bought, "cost": cost,
		"possible": cost <= gang.money and (bought.is_empty() or not Weapon.is_forged(type))}

## De eersten uit deze rij voor wie er genoeg voorraad en geld is
func affordable(gang: Gang, type: String, members: Array) -> Array[GangMember]:
	var amount := members.size()
	var low := 0
	while low < amount:   # steeds de helft proberen, want met meer leden wordt het nooit goedkoper
		var middle := ceili((low + amount) / 2.0)
		if plan(gang, type, members.slice(0, middle)).possible:
			low = middle
		else:
			amount = middle - 1
	var found: Array[GangMember] = []
	found.assign(members.slice(0, amount))
	return found

func hand_out(gang: Gang, type: String, members: Array) -> bool:
	var deal := plan(gang, type, members)
	if not deal.possible or (deal.cost > 0 and not map._pay(gang, deal.cost, GameStats.WEAPONS)):
		return false
	for m in deal.stock:
		equip(gang, m, type)
	for m in deal.buy:
		m.weapon = type
	return true

## Geeft iemand een wapen uit de voorraad, of "" om het zijne op te bergen. Zijn oude gaat de voorraad in.
func equip(gang: Gang, member: GangMember, type: String) -> void:
	if type != "":
		gang.store(type, -1)
	if member.weapon != "":
		gang.store(member.weapon, 1)
	member.weapon = type

# ---------- Schermen ----------

func open() -> void:
	if not map._player_can_act() or map.move_ui:
		return
	var gang := map.current_gang
	var screen := InventoryScreen.new("Inventory", Figure.GOLD, map.get_viewport_rect().size, map._hide_menu)
	var members := map._members_of(gang)
	screen.add_summary(members.filter(func(m): return m.weapon == "").size(), members.size())
	for type in Weapon.INFO:
		var in_use := members.filter(func(m): return m.weapon == type).size()
		if Weapon.is_forged(type) and in_use + gang.in_stock(type) == 0:
			continue   # alleen wie een smederij heeft, krijgt deze te zien
		var price := 0 if Weapon.is_forged(type) else map._weapon_price(gang, Weapon.price(type))
		screen.add_weapon(type, gang, in_use, price, _amounts, not candidates(gang, type).is_empty(),
			_on_buy.bind(type), _open_hand_out.bind(type), _ask_sell.bind(type))
	map._open_list(screen, "inventory")

func _on_buy(amount: int, type: String) -> void:
	var scroll_value: int = map.menu_ui.scroll.scroll_vertical
	buy(map.current_gang, type, amount)
	map._after_purchase()
	map._reopen(open, scroll_value)

func _open_hand_out(type: String) -> void:
	var back := map._reopen.bind(open, map.menu_ui.scroll.scroll_vertical)
	var here: Array = map.nodes[map._tapped()].troops if map.nodes.has(map._tapped()) else []
	map._hide_menu()
	map._open_list(HandOutScreen.create(self, type, map.current_gang, here, map.get_viewport_rect().size, back, func(members):
		if hand_out(map.current_gang, type, members):
			map._after_purchase()
		back.call()), "inventory")

func _ask_sell(type: String) -> void:
	var back := map._reopen.bind(open, map.menu_ui.scroll.scroll_vertical)
	var gang := map.current_gang
	var stock := gang.in_stock(type)
	var buttons := []
	for amount in AMOUNTS.filter(func(n): return n < stock) + [stock]:
		buttons.append(["Sell %s for $%d" % ["all %d" % amount if amount == stock and stock > 1 else str(amount), resale(gang, type) * amount], func():
			sell(gang, type, amount)
			Sound.play("coins")
			map._after_purchase()
			back.call()])
	buttons.append(["Back", back])
	map._show_menu_panel("%s\nYou have %d in stock. You get half of what a new one costs you." % [Weapon.title(type), stock]
		if not Weapon.is_forged(type) else "%s\nYou have %d in stock. Once sold, only a forge can make a new one." % [Weapon.title(type), stock], buttons)

## De keuzes voor het wapen van één lid, als [tekst, actie, kan het nu]
func choices(member: GangMember, done: Callable) -> Array:
	var gang := map.current_gang
	var buttons := []
	for type in Weapon.INFO:
		if type != member.weapon and gang.in_stock(type) > 0:
			buttons.append(["%s from your inventory (%d)\n%s" % [Weapon.title(type), gang.in_stock(type), Weapon.bonus_text(type)], func():
				equip(gang, member, type)
				map._after_purchase()
				done.call(), true])
	for type in Weapon.better_than(member.weapon):
		if gang.in_stock(type) > 0:
			continue
		var cost := map._weapon_cost(gang, member, type)
		buttons.append(["%s for $%d\n%s" % [Weapon.title(type), cost, Weapon.bonus_text(type)], func():
			if map._buy_weapon(gang, member, type):
				map._after_purchase()
			done.call(), gang.money >= cost])
	if member.weapon != "":
		buttons.append(["Put the %s in your inventory" % Weapon.title(member.weapon).to_lower(), func():
			equip(gang, member, "")
			map._after_purchase()
			done.call(), true])
	return buttons
