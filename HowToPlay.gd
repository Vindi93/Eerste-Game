class_name HowToPlay
extends ListScreen

## Scherm met de speluitleg, met links een inhoudsopgave. De getallen komen zoveel mogelijk uit de spelregels zelf,
## zodat de uitleg blijft kloppen als die veranderen.

const PLAYER_COLOR: Color = MapController.GANG_COLORS["Player"]
const TILE := 84.0
const SHOW_MOVE_TIME := 1.7   # om de zoveel seconden laat een vechter zijn volgende beweging zien

var _sections := {}   # het blok van een hoofdstuk -> de knop links
var _marked: Control

func _init(screen: Vector2, on_close: Callable) -> void:
	super("How to play", Figure.GOLD, screen, on_close)
	split([320, READ_WIDTH - 344])
	_set_width(READ_WIDTH)
	add_section("Contents")
	use_column(1)
	_fill()
	scroll.get_v_scroll_bar().value_changed.connect(func(_value): _mark_section())
	scroll.get_v_scroll_bar().changed.connect(_mark_section)

# ---------- Inhoud ----------

func _fill() -> void:
	var box := _add_section("Goal")
	_add_text(box, "You lead a gang and fight rival gangs for the city. Defeat every other gang to win, or hold most of the city. If your own gang is defeated, you lose. Rogues do not count, you can win while some are still around.")
	_add_text(box, "A gang is defeated when it has nobody left, or when its Don falls and there is no Capo or Underboss to take over.")
	_add_text(box, "To hold the city, own at least %d%% of it at the start of %d of your turns in a row, or %d%% in a game that started with %d gangs or more. Drop below that at any moment and the count starts again. Rival gangs can win this way too, so stop them in time. Click the gangs on the left to see how much everyone has." % [
		roundi(CityRules.WIN_SHARE * 100), CityRules.WIN_TURNS, roundi(CityRules.WIN_SHARE_CROWDED * 100), CityRules.CROWDED])
	_add_text(box, "Strength is the average share a gang has of all income, troops and businesses. Businesses only count once at least %d%% of all places for one are built. If one gang gets much stronger than the rest, all others go for it first, also if that is you. That starts at %d%% with 3 gangs left, and at %d%% with 8. It does not happen before turn %d, or with only 2 gangs left." % [
		roundi(CityRules.BUILT_FROM * 100), roundi(CityRules.limit(3) * 100), roundi(CityRules.limit(8) * 100), CityRules.FROM_TURN])

	box = _add_section("The gangs")
	_add_text(box, "Choose your gang when you start a new game. You also choose how many rivals you face, up to all %d other gangs. The map gets a size that fits the number of gangs, and you can change that size yourself. Who they are is picked at random. Each gang has its own strengths and weaknesses, and they count for rivals too." % (GangType.INFO.size() - 1))
	for type in GangType.INFO:
		var color: Color = GangType.INFO[type].color
		_add_row(box, _make_tile({"owner": color, "home": type, "building": Building.VILLA}), "%s. Strong: %s. Weak: %s." % [
			GangType.title(type), _in_one_line(GangType.strengths(type)), _in_one_line(GangType.weaknesses(type))])
	_add_text(box, "The prices and earnings on this page are the normal ones. In the game you see what your own gang pays and earns. To look up the gangs you are up against, click the column of gangs to the left of the map.")

	box = _add_section("Your turn")
	_add_text(box, "The gangs take turns. The panel on the right tells you which turn it is. When your turn starts:")
	_add_point(box, "Everyone in your gang recovers %d to %d health." % [MapController.REGEN_MIN, MapController.REGEN_MAX])
	_add_point(box, "Every home base you own brings you money and new troops, also one you captured.")
	_add_point(box, "Your buildings do their work: they earn money, train people, heal patients and bring in recruits.")
	_add_text(box, "Then move and attack as much as you like. Each troop can move once per turn, up to 2 blocks inside your own territory. Click End turn at the top right when you are done, or press Space.")
	_add_text(box, "Rival gangs make %d moves per turn, and one more for every %d members, up to %d. So the bigger they get, the faster they come for you." % [
		MapController.AI_MOVES, MapController.AI_TROOPS_PER_MOVE, MapController.AI_MAX_MOVES])

	box = _add_section("Reading the map")
	_add_text(box, "Use the mouse wheel to zoom in and out, or the + and − buttons. Drag to move the map. Zoom all the way out to see the whole city with the water around it. On a big map you start zoomed in on your home base.")
	_add_row(box, _make_tile({"look": 3}), "The map is a city. Every tile is a city block. A block without the color of a gang has no owner yet.")
	_add_row(box, _make_tile({"bridge": true}, true), "The city is an island, and nobody can cross the water on foot. In most cities a river runs through the middle, and a bridge is the only way to the other side. You can own and guard a bridge like any other block.")
	_add_row(box, _make_tile({"owner": PLAYER_COLOR, "text": "8"}), "The color shows which gang owns the block. Blocks of the same gang grow together into one territory. The mugshot is the leader of the group that stands there: the highest in rank. The number is how many troops there are.")
	_add_row(box, _make_tile({"owner": PLAYER_COLOR, "text": "3/8", "look": 5}), "Only 3 of these 8 troops can still move this turn.")
	_add_row(box, _make_tile({"owner": PLAYER_COLOR, "home": GangType.MAFIA, "parts": ["wall", "palazzo"], "building": Building.VILLA}), "A home base is where a gang started. On the map it is %d by %d blocks big. The sign shows whose base it was, and the color of the sign who owns it now." % [HomeBase.SIZE, HomeBase.SIZE])
	_add_row(box, _make_tile({"owner": PLAYER_COLOR, "text": "4", "crown": true, "look": 3}), "The crown shows where a Don is. To find one, click the column of gangs and then Go to block under that Don.")
	_add_row(box, _make_tile({"owner": PLAYER_COLOR, "text": "5", "health": 0.6}), "The bar shows the average health of wounded troops. No bar means everyone is fully healthy.")
	_add_row(box, _make_tile({"building": Building.CAFE, "level": 3}), "Gold dots show the level of a building. No dots means level 1.")
	_add_text(box, "The column of faces to the left of the map compares the gangs: how many troops each one has, and how much money it earns per turn. The one that lights up is taking its turn. Click it to see more, like their money, buildings and Don.")

	box = _add_section("Buildings")
	_add_text(box, "A new city has no special buildings, only home bases and empty plots. Take a plot and you decide what comes there. Click any place on the map, and the panel on the right tells you what it is, who owns it and who is there. Click the water to let go of it. If there is a building, click Open in the panel: you see everything it does, also when it belongs to another gang. Of a home base you see which parts it has, what they do and what can still be added. What is yours, you can improve right there.")
	_add_row(box, _make_tile({"building": Building.PLOT, "art": 0}), "An empty plot. Take it like any other block, and click its hammer to see what you can build. You choose the building and how it looks. Every gang builds in its own style. It works for you from your next turn on.")
	_add_text(box, "This is what you can build. The prices are for your first one:")
	for type in Building.in_city():
		_add_row(box, _make_tile({"building": type}), ("%s, $%d: %s" % [Building.title(type), Building.INFO[type].build, Building.description(type, 1)])
			if Building.INFO[type].has("build") else "%s: %s" % [Building.title(type), Building.description(type, 1)])
	_add_text(box, "Every building you already own of the same kind makes the next one %d%% of its normal price more expensive, also if you captured it. A building stays where it is: you cannot tear it down. If another gang takes it, they get it with its level, and it keeps the look of the gang that built it." % roundi(Building.SAME_EXTRA * 100))
	_add_text(box, "Every gang starts with a home base. It earns its owner money every turn and brings new troops: 1, unless you chose another number when you started the game. They can move right away. Capture an enemy base and you get its money and troops as well as your own, while your enemy gets none. Right next to a home base there are only houses and parks, never a plot.")
	_add_text(box, "You can build only one harbor and one casino, and not while you own another one. To get more, capture them. A harbor has to be on a plot by the water, and earns the same every turn. The casino depends on luck: most nights are normal, some are bad, and about 1 in %d is a jackpot." % roundi(1 / Building.CASINO_NIGHTS[-1][0]))
	_add_text(box, "At the gym, whoever arrived first gets a spot. Training adds 1 strength, speed, defense or agility, or some health, up to %d times per person. Training that is not finished is kept when someone leaves." % Building.MAX_TRAINED)
	_add_text(box, "At the nightclub, people get noticed. Whoever arrived first gains 1 aura per turn, or 2 with a charisma of %d or more. An upgrade makes room for more people and raises the limit: %d, %d or %d aura. More than that must be earned in battle." % ([GangMember.HIGH_CHARISMA] + Building.CLUB_MAX_AURA))
	_add_text(box, "The youth center and the businesses work for you even when nobody stands there, but then anyone can walk in and take them. A new owner of a youth center starts counting again.")

	box = _add_section("Building up your home base")
	_add_text(box, "A home base starts small and has no levels. Instead you add parts to it, and each part does something of its own. Click your base and then Open, or click Money, to see what you can build. Every gang has its own base, its own parts and its own way to build:")
	for type in GangType.INFO:
		_add_row(box, _make_tile({"owner": GangType.INFO[type].color, "home": type, "building": Building.VILLA}),
			"%s. %s" % [GangType.title(type), HomeBase.GROWTH[GangDesign.of(type).growth()]])
	_add_text(box, "It starts with $%d per turn, and its defenders take %d%% less damage. Parts that earn money or help everyone in your gang do so wherever your people are. You only need to own the base." % [HomeBase.START_INCOME, roundi(HomeBase.START_COVER * 100)])
	_add_text(box, "The parts stay when another gang takes the base and work for them. The new owner can build more of them, in the same way as the gang it was built for. Loans are not passed on.")

	box = _add_section("Upgrading buildings")
	_add_text(box, "Every other building has %d levels. Click a building you own and then Open to see what the next level does and what it costs. Click Money to see all your buildings next to each other." % Building.MAX_LEVEL)
	for type in Building.INFO.keys().filter(func(t): return Building.INFO[t].has("costs")):
		var costs: Array = Building.INFO[type].costs
		_add_row(box, _make_tile({"building": type, "level": Building.MAX_LEVEL}), "%s: $%d for level 2, $%d for level 3. At level 3: %s" % [
			Building.title(type), costs[0], costs[1], Building.description(type, Building.MAX_LEVEL)])
	_add_text(box, "A building keeps its level when another gang takes it, so guard your best ones.")

	box = _add_section("The hospital")
	_add_text(box, "If you own a hospital, you can send the wounded there from anywhere on the map. Click Troops, choose Wounded on the left, click the person and then To hospital. They must not have moved yet this turn, and there must be a free bed.")
	_add_text(box, "Patients cannot move. Once they are fully healed, they leave their bed and stand at the hospital, ready to move from there. Click the hospital on the map to see who is in bed.")
	_add_text(box, "Wounded troops who stand at the hospital use the beds that are left, the worst wounded first. If all beds are taken, they recover at the normal speed.")
	_add_text(box, "If the hospital is attacked, the patients are lying in their beds. Those with at least %d%% health get up and fight. The others stay in bed, until someone hits them. If the hospital falls, all patients die with it, so guard it well. It cannot bring back the dead." % roundi(Battle.PATIENT_FIGHTS_FROM * 100))

	box = _add_section("Money")
	_add_text(box, "Your money is always at the top right, also during fights. Click Money to spend it, and to see what each of your buildings earns per turn. Rival gangs also save up to build and upgrade, and spend extra on troops and weapons when their home base is in danger.")
	_add_point(box, "Recruit troops. Each one costs $%d, plus $%d for every member your gang already has. They arrive at your home base and can move next turn. Without a home base you cannot recruit, but a captured one works too." % [MapController.RECRUIT_PRICE, MapController.RECRUIT_PRICE_PER_MEMBER])
	_add_point(box, "Buy melee weapons for your troops.")
	_add_point(box, "Put up buildings on your empty plots, upgrade them, and add parts to your home base.")

	box = _add_section("Melee weapons")
	_add_text(box, "Click Inventory to buy and sell weapons and to see what you have in stock. Click a weapon, and on the right you choose who gets one: a whole group, or people one by one. What is not in stock is bought right away. Everyone can carry one weapon. For a better one you only pay the difference. If the owner falls, the weapon is lost.")
	for type in Weapon.for_sale():
		_add_row(box, _make_figure({"weapon": type}), "%s, $%d: %s." % [Weapon.title(type), Weapon.price(type), Weapon.bonus_text(type)])
	_add_text(box, "Katanas are not for sale. A sword forge puts them in your inventory, and you decide who gets them. Inventory gets a red mark when something in stock is better than what one of your troops carries.")
	_add_text(box, "To change the weapon of one person, click Troops and then the person. On the right you see every weapon they can get, and you can put their own back in your inventory. Weapons in stock can also be sold, for half of what a new one costs you.")

	box = _add_section("Moving")
	_add_text(box, "Click one of your tiles, then click one of the outlined tiles. Click the selected tile again to deselect it.")
	_add_point(box, "Inside your own territory, troops can move up to 2 tiles per turn: up, down, left or right.")
	_add_point(box, "Taking a new tile or attacking is only possible from a tile directly next to it.")
	_add_point(box, "Newly captured territory slows you down: in the turn you capture a tile, troops can only move 1 tile from, through or to it. From your next turn on it counts as your own territory.")
	_add_text(box, "Next, choose who goes in the panel on the right. Click people to add or remove them, or use the slider to quickly pick the healthiest. Your Don stays behind unless you add them or nobody else can move.")
	_add_text(box, "In a hurry? Click the destination twice. Everyone who can go moves or attacks right away, without your Don. If you changed who goes, the second click sends the people you picked.")
	_add_text(box, "You claim any tile that has no enemy troops on it. It stays yours when you leave, but an empty tile can be taken without a fight, unless some of your troops stand right next to it.")

	box = _add_section("Closing off territory")
	_add_text(box, "You do not have to take every tile yourself. Close off a part of the map that nobody owns, and all of it becomes yours at once, with its buildings. %s help to close it off." %
		("Water, the edge of the map and the fight club" if Building.FIGHT_CLUB_OPEN else "Water and the edge of the map"))
	_add_text(box, "It only works if no other gang owns a tile in that part. If they do, take their tiles or cut them off first. Rival gangs can close off territory too.")
	_add_text(box, "A single tile can also fall to you. Every tile has 8 tiles around it, counting the corners. If nobody owns a tile and one gang has %d or more of the tiles around it, that gang gets it. This can set off a chain, because each new tile counts for the next one." % MapController.SURROUND_MIN)

	box = _add_section("Territory that is cut off")
	_add_text(box, "Keep your territory connected to your home base. If a part is cut off from the rest and none of your troops are in it, you lose that whole part at once, with its buildings. Nobody owns it then, unless another gang has it closed off. In that case it goes to them.")
	_add_text(box, "One troop anywhere in that part is enough to keep all of it. Patients in a hospital do not count. They flee to your home base while still wounded, or to your other troops if you lost it.")
	_add_text(box, "Bridges and narrow streets are the weak spots. Click an empty tile of your own, and the panel on the right warns you if you would lose more than that tile. If you lost your own base, one you captured counts, or else the part with most of your troops.")
	_add_text(box, "The same goes for your rivals, so look for a tile that splits their territory.")

	box = _add_section("Battles")
	_add_text(box, "Move onto a tile with enemy troops to attack. The battle plays out by itself until one side is gone. There is no retreat, but everyone thinks for themselves:")
	_add_point(box, "They go for enemies who are close, wounded or not yet surrounded, and help friends in trouble.")
	_add_point(box, "Someone who is badly wounded backs off once to catch their breath, unless they are loyal enough (%d or more)." % Unit.NEVER_BACKS_OFF)
	_add_point(box, "A gang with at most %d fighters for every 10 enemies fights carefully. They keep moving, step out of a mob to make room, gang up on anyone who gets separated from the rest, and take %d%% less damage. If no chance comes along, they attack anyway. Once they start losing people, they stay closer together." % [roundi(Battle.HOLD_BELOW * 10), roundi((1 - Unit.GUARD_TAKEN) * 100)])
	_add_point(box, "The bigger gang spreads out and closes in from all sides.")
	_add_row(box, _make_burning_figure(false), "Rage: orange flames. A kill can send someone into a rage for %d seconds. The chance is %d%% for the first kill in a battle, %d%% for the second and %d%% after that. They hit %d%% harder and move and strike %d%% faster, and stop being careful. Another rage on top makes it stronger, up to %d%% harder and %d%% faster." % ([
		roundi(Unit.RAGE_TIME)] + (Unit.RAGE_CHANCE + [Unit.RAGE_DAMAGE[0], Unit.RAGE_SPEED[0], Unit.RAGE_DAMAGE[-1], Unit.RAGE_SPEED[-1]]).map(func(f): return roundi(f * 100))))
	_add_point(box, "Someone who feels death coming, below %d%% health, can also fly into a rage instead of backing off. That chance comes once per battle and is %d%%." % [
		roundi(Unit.LAST_STAND_HEALTH * 100), roundi(Unit.LAST_STAND_CHANCE * 100)])
	_add_row(box, _make_burning_figure(true), "Revenge: blue flames. When someone of the Mexican Cartels falls, friends close by hit %d%% harder for %d seconds. It does not add up with rage, only the strongest of the two counts." % [
		roundi(GangType.revenge(GangType.CARTELS) * 100), roundi(GangType.REVENGE_TIME)])
	_add_text(box, "Click 2x or 4x at the bottom to speed up the battle, or 0.5x to watch it in slow motion. It does not change who wins, and your choice stays on for the next battle. The speaker next to it turns all sound off or on. To make only the music or the effects softer, open the menu at the top left and click Settings.")
	_add_text(box, "Click Pause to freeze a fight and Play to go on. This works in every fight, also in a custom fight or a tournament.")
	_add_text(box, "Only want to watch your own battles? Open the menu at the top left, click Settings and switch on Skip fights of other gangs. The other gangs still fight by the same rules, and you see on the map who won.")
	_add_text(box, "Half of the troops on your own tiles right next to the attacked one come to help, with at most %d together. Your Don and anyone below %d%% health stay where they are. Afterwards the helpers go home. This also protects empty tiles, so one big group in a narrow spot keeps everything around it safe. Rival gangs get the same help." % [HomeRules.MAX_NEIGHBORS, roundi(HomeRules.NEIGHBOR_HEALTH * 100)])
	_add_text(box, "What happens afterwards:")
	_add_point(box, "If the attackers win, the survivors take the tile. They cannot move again this turn.")
	_add_point(box, "If the defenders win, they keep the tile and all attackers are lost.")
	_add_point(box, "Wounds remain after the battle, and anyone who falls is gone for good.")

	if Building.FIGHT_CLUB_OPEN:
		box = _add_section("The fight club")
		_add_row(box, _make_tile({"building": Building.FIGHT_CLUB}), "Nobody owns the fight club and nobody can stand there. Click it during your turn to challenge another gang to an organised fight. Afterwards everyone goes back to where they were.")
		_add_point(box, "Choose the size: 1v1, 3v3, 5v5, 9v9 or 20v20. Both sides send the same number, with at least %d%% health. They fight with bare fists in a cage." % roundi(FightClub.FIT * 100))
		_add_point(box, "Choose when it ends. Until %d%% health means nobody dies: whoever drops that low is out. To the death means that whoever falls is gone for good. You decide this for every fight you are in, also when another gang challenges you." % roundi(FightClub.KNOCKOUT * 100))
		_add_point(box, "Choose the stake: money, a building from each side, or a truce. After a truce the loser cannot attack the winner for %d turns, unless the winner attacks first." % FightClub.TRUCE_TURNS)
		_add_point(box, "A 1v1 can be for leaders only: Capos, Underbosses and Dons. They fight for up to $%d, or even a home base." % FightClub.LEADER_MONEY[-1])
		_add_point(box, "Winners who are still standing gain %d aura, or %d in a fight between leaders. Everyone on the losing side loses %d aura, or %d in a fight between leaders. A fight until %d%% health gives half the experience of a fight to the death." % [FightClub.WIN_AURA, FightClub.LEADER_AURA, FightClub.LOSE_AURA, FightClub.LEADER_LOSE_AURA, roundi(FightClub.KNOCKOUT * 100)])
		_add_point(box, "Rival gangs are careful. They never send more than half of their gang, or a third if it is to the death, and only half of that before turn %d. They want good odds for a building, and stay home when their base is in danger." % FightClub.AI_CAREFUL_UNTIL)
		_add_point(box, "Refusing is allowed, but costs the Don %d aura. A gang can challenge once every %d turns, and is left alone for %d turns after being challenged." % [FightClub.REFUSE_AURA, FightClub.REST, FightClub.REST])

	box = _add_section("Tactics")
	_add_text(box, "With at least %d fighters on both sides, you choose how your people fight, when you attack and when you are attacked. In a smaller fight they do what you chose last." % Tactic.ASK_FROM)
	_add_point(box, "Storm: straight at them. The first hit of everyone lands %d%% harder, but they are open to hits." % roundi((Tactic.FIRST_BLOW - 1) * 100))
	_add_point(box, "Surround, with at least %d people: close in from all sides. When you attack, half of them go round and come in from the side. They hit %d%% harder when their enemy is busy with someone else." % [Tactic.LEAST[Tactic.SURROUND], roundi((Tactic.BEHIND - 1) * 100)])
	_add_point(box, "Protect the Don, with at least %d people: everyone stays in a ring around the Don and takes %d%% less damage, but does not chase anyone. Without the Don they stand around the highest rank. If that person falls, the ring breaks up." % [Tactic.LEAST[Tactic.PROTECT], roundi((1 - Tactic.RING_TAKEN) * 100)])
	_add_text(box, "No tactic beats another one by itself. The other gang chooses too, and you only see what when the fight starts.")

	box = _add_section("Arenas and objects")
	_add_text(box, "A battle for a building is fought inside, and the furniture is different every time. The attackers come in through the entrance. The defenders hang around the place, some alone and some in groups, and need a moment to notice. Their Don stays far from the entrance. They know their way around, so a small group takes up to %d%% less damage. With %d defenders or more, that no longer counts." % [roundi(Battle.MAX_HOME_COVER * 100), Battle.NO_HOME_COVER])
	_add_text(box, "Attackers cannot all get through the door at once. They come in one or two at a time, and the first ones wait near the entrance for the rest, unless they storm in. That gives the defenders more time. Only in a home base do the defenders see you coming: they stand ready in rows and hold their ground while the first attackers come in.")
	_add_text(box, "The home base of every gang has its own arena: %s. You fight there whenever someone attacks that base, no matter who owns it by then." % ", ".join(HomeArena.NAMES.values()))
	if GangArena.available():
		for building in GangArena.ARENAS:
			_add_text(box, "Every gang also builds its own kind of %s, and a fight over a %s is inside: %s." % [Building.title(building).to_lower(),
				Building.title(building).to_lower(), ", ".join(GangArena.ARENAS[building].names.values())])
	_add_text(box, "In every fight the highest ranks start at the back. A Don with others by his side never starts in the front row.")
	_add_text(box, "Furniture is in the way. Fighters walk around it, so a bar or a row of tables can split up a group.")
	_add_text(box, "On a block with houses you fight in the street, between parked cars, bike racks, lamp posts and piles of trash. No two streets look the same. The defenders stand together on the road. The attackers arrive all together from the left or the right, along the road or one of the sidewalks. A bigger gang splits up and uses two or all three of them at once.")
	_add_text(box, "A fight for a park is between the trees, benches and hedges, around a pond, a fountain, a statue or a playground. An empty plot is a building site, and a real mess: mounds of dirt, muddy pits, boulders, beams and broken concrete. In both places the attackers also come from the left or the right.")
	_add_text(box, "You can walk over a hill, a mound or a wooden platform, and through a pit. Whoever stands higher than their enemy hits %d%% harder." % roundi(Unit.HIGH_GROUND * 100))
	_add_row(box, _make_props(["trash_can", "stone"]), "The trash cans can be picked up too, to throw or to swing. Stones, bricks and glass bottles lie around everywhere.")
	_add_text(box, "Almost anything can be a weapon. Fighters grab what lies on the floor, the glasses and bottles from the tables and from behind the bar, and even the stools, chairs and plants. Whoever takes a stool also clears the way.")
	_add_row(box, _make_props(["glass", "stool"]), "They throw it at an enemy, or swing it to hit harder than with their fists. Things that survive a throw stay on the floor for the next person.")
	_add_row(box, _make_props(["broken_bottle", "sharp_stick"]), "Things break, and that can make it worse. A smashed bottle may leave a broken bottle in the hand (+%d strength), and a broken stool, chair or broom may leave a sharp stick (+%d strength)." % [Prop.INFO.broken_bottle.strength, Prop.INFO.sharp_stick.strength])
	_add_text(box, "If someone falls, what they were holding drops and anyone can take it. This is what you find where:")
	for place in Prop.PLACES:
		if place == Building.VILLA:
			continue   # de thuisbasis van elke bende staat er apart in
		var kinds: Array = Prop.PLACES[place]
		var lines: Array[String] = []
		for kind in kinds:
			var uses: Array[String] = []
			if Prop.is_throwable(kind):
				uses.append("throw")
			if Prop.is_swingable(kind):
				uses.append("swing, +%d strength" % Prop.INFO[kind].strength)
			lines.append("%s (%s)" % [Prop.title(kind).to_lower(), " or ".join(uses)])
		_add_row(box, _make_props(kinds), "%s: %s." % [({Outside.STREET: "Street", Outside.PARK: "Park"}.merged(HomeArena.NAMES)).get(place, Building.INFO.get(place, {}).get("name", "")), ", ".join(lines)])
	_add_text(box, "People with a better weapon of their own keep using that, but they still throw things.")

	box = _add_section("Your troops")
	_add_text(box, "Every troop is a unique person with their own name, look and stats. You can see their strong points:")
	_add_row(box, _make_figure({"max_health": 140}), "Health: how much damage they can take. A wider body means more health.")
	_add_row(box, _make_figure({"health": 20}), "Wounds: the more battered someone looks, the less health they have left. Scratches come first, then a black eye and torn clothes. The wounds fade as they recover.")
	_add_row(box, _make_figure({"strength": 16}), "Strength: how hard they hit. Thicker arms mean more strength.")
	_add_row(box, _make_figure({"speed": 14}), "Speed: how fast they run and strike. Yellow shoes mean a speed of 12 or more.")
	_add_row(box, _make_figure({"defense": 14}), "Defense: how much damage they block. A bulletproof vest means a defense of 12 or more.")
	_add_row(box, _make_figure({}), "Agility: how often they dodge. Every point is a %d%% chance to avoid a hit, up to %d%%." % [roundi(GangMember.DODGE_PER_AGILITY * 100), roundi(GangMember.MAX_DODGE * 100)])
	_add_row(box, _make_figure({}), "Loyalty: how quickly they help a friend, and how hard they fight while outnumbered. Each point above or below 10 means %d%% more or less damage then. Promotions add loyalty." % roundi(Unit.LOYALTY_DAMAGE * 100))
	_add_row(box, _make_figure({"aura": GangMember.REPUTATIONS[0].aura}), "Aura: how much others look up to them. With enough aura they get a star next to their name.")
	_add_row(box, _make_figure({}), "Charisma: how easily they win people over. They are born with it, and it does not grow. The section below explains both.")
	_add_text(box, "Click Troops to see your whole gang, or select a tile first to see only who is there. Click someone to see everything about them on the right. Go to block takes you to where they are. Green bars are strong, orange bars are weak.")
	_add_text(box, "Use the list on the left to see only your leaders, Soldiers or Runners, or who is armed, unarmed, wounded, in a hospital bed or ready to upgrade, or who came over from another gang. Such a turncoat also shows the name of their old gang. On the right you also see what someone's perks do, when they can be promoted and which weapons they can get.")

	var rookie := GangMember.new()
	var talker := GangMember.new()
	talker.charisma = 15
	box = _add_section("Aura and charisma")
	_add_text(box, "Aura is what someone has earned: it shows how others see them. Charisma is a talent they are born with.")
	_add_point(box, "In battle, friends close by hit %d%% harder for every point of aura. Only the strongest aura close by counts." % roundi(Unit.AURA_DAMAGE * 100))
	_add_point(box, "Charisma decides how far that aura reaches. With %d charisma it reaches %d%% further than with the average of %d." % [
		talker.charisma, roundi((talker.aura_reach() / rookie.aura_reach() - 1) * 100), rookie.charisma])
	_add_point(box, "Charisma also attracts recruits. Every point above %d of the best talker at your home base makes new troops %d%% cheaper, up to %d%%." % [
		GangMember.AVERAGE_CHARISMA, roundi(GangMember.RECRUIT_DISCOUNT * 100), roundi(GangMember.MAX_RECRUIT_DISCOUNT * 100)])
	_add_text(box, "With enough aura, people get a reputation. Enemies are impressed and hit them softer:")
	for step in GangMember.REPUTATIONS:
		_add_row(box, _make_figure_with_star(step), "%s: from %d aura. Enemies do %d%% less damage to them." % [
			step.title, step.aura, roundi(step.softer * 100)])
	_add_text(box, "This is how you gain aura:")
	_add_point(box, "Beat someone of a higher rank: %d for every rank above you. A Runner who beats a Don gains %d." % [
		GangMember.AURA_PER_RANK, GangMember.AURA_PER_RANK * (GangMember.Rank.DON - GangMember.Rank.RUNNER)])
	_add_point(box, "Get many kills: %d for every %d kills in one battle, and %d for every %d kills in a lifetime." % [
		GangMember.STREAK_AURA, GangMember.KILLS_PER_STREAK, GangMember.FAME_AURA, GangMember.KILLS_PER_FAME])
	if Building.FIGHT_CLUB_OPEN:
		_add_point(box, "Win in the fight club.")
	_add_point(box, "Get promoted, or be seen at a nightclub you own.")

	box = _add_section("Fighting styles")
	_add_text(box, "Everyone has a fighting style of their own. You see it next to their level, and in every fight. All styles are equally strong. You can turn styles off in the settings. With a weapon in their hands they mostly use that, with a kick, elbow or headbutt in between.")
	for style in FightStyle.INFO:
		_add_row(box, _make_fighter(style), "%s: %s" % [FightStyle.title(style), FightStyle.description(style)])
	_add_text(box, "Every gang has a favorite style, which most of its people use:")
	for type in GangType.INFO:
		_add_point(box, "%s: %s." % [GangType.title(type), FightStyle.title(FightStyle.of_body(type, GrittyLook.DON)[0])])

	box = _add_section("Perks")
	_add_text(box, "A perk is a personality that changes how someone fights. Half of all new troops have one, and everyone gets one at level %d." % Perk.LEVEL)
	for perk in Perk.INFO:
		var values := {"perks": [perk] as Array[String]}
		for stat in Perk.INFO[perk].get("stats", {}):
			values[stat] = rookie.get(stat) + Perk.INFO[perk].stats[stat]
		_add_row(box, _make_figure(values), "%s: %s" % [Perk.title(perk), Perk.description(perk)])

	box = _add_section("Experience and levels")
	_add_text(box, "Everyone who survives a fight gains experience (XP), even without a kill. In a fight with equal numbers you get:")
	_add_point(box, "%d XP for taking part." % GangMember.FIGHT_XP)
	_add_point(box, "1 XP for every %d damage you do, and for every %d damage you take." % [GangMember.DAMAGE_PER_XP, GangMember.DAMAGE_PER_XP])
	_add_point(box, "%d XP for beating a level 1 Runner, for whoever lands the final blow. Enemies with a higher level or rank give more." % rookie.xp_reward())
	_add_text(box, "The numbers matter. All XP is divided by how far you outnumber the enemy: in a 3 against 1 everyone gets a third, in a 5 against 1 a fifth, but never less than a %dth. Whoever is outnumbered gets more, up to %d times as much." % [roundi(1 / GangMember.MIN_ODDS), roundi(GangMember.MAX_ODDS)])
	_add_text(box, "Level 2 takes %d XP, and each next level takes %d more than the one before. The highest level is %d." % [rookie.xp_for_next_level(), GangMember.XP_PER_LEVEL, GangMember.MAX_LEVEL])
	_add_text(box, "In battle, the number next to the health bar is someone's level. It turns yellow at level %d, orange at %d and red at %d." % Unit.LEVEL_COLORS.keys())
	_add_text(box, "Every level adds some health and 1 point of strength, speed, defense or agility, most often in what that person is already good at.")

	box = _add_section("Ranks")
	_add_text(box, "Higher ranks are tougher. The bonuses below are compared to a Runner.")
	_add_row(box, _make_figure({}), "Runner: new recruits start here.")
	_add_rank(box, GangMember.Rank.SOLDIER, "No limit on how many you have.")
	_add_rank(box, GangMember.Rank.CAPO, "One for every %d gang members, and always at least one." % MapController.MEMBERS_PER_CAPO)
	_add_rank(box, GangMember.Rank.UNDERBOSS, "Only one per gang.")
	_add_text(box, "When someone is ready, Troops gets a red mark. Open it, choose Ready to upgrade on the left, click the person and then Promote. If all spots are taken, they have to wait. Rival gangs promote their people too.")
	_add_text(box, "At the start of the game, every gang has one Don, one Capo for every %d members (at least one) and %d Soldiers for every Capo. The rest are Runners." % [
		MapController.START_MEMBERS_PER_CAPO, MapController.START_SOLDIERS_PER_CAPO])

	box = _add_section("The Don")
	_add_row(box, _make_figure({"rank": GangMember.Rank.DON}), "Every gang has one Don: the boss, and the strongest fighter at the start. A Don starts at level %d, with %s." % [GangMember.DON_START_LEVEL, _bonus_text(GangMember.Rank.DON)])
	_add_text(box, "If a Don falls, the Underboss takes over and gets the Don's bonuses. Without an Underboss, the Capo with the most aura takes over, and a Soldier becomes Capo in their place. The same happens if an Underboss takes over and there is no Capo left. Without Soldiers, a Runner of level %d or higher can become Capo." % GangMember.RANK_LEVELS[GangMember.Rank.SOLDIER])
	_add_text(box, "Without an Underboss or Capo, nobody can take over. The gang is defeated and falls apart. This counts for rivals and for you, so always keep a Capo alive.")
	_add_text(box, "When a gang falls apart, its people choose for themselves:")
	_add_point(box, "Some join the closest gang. They bring the block they stand on, unless rogues hold it.")
	_add_point(box, "Some go rogue and swear revenge on the gang that killed their Don. The more loyal they are, the bigger the chance. They hold only the block they stand on, earn nothing, and attack until they are dead or that gang's Don falls.")
	_add_point(box, "The rest flee the city. Blocks where nobody is left become free.")
	_add_text(box, "Rival Dons never leave their tile. Yours can move and attack, but losing them hurts.")

	box = _add_section("The event log")
	_add_text(box, "Click Log at the top to look back at what happened, turn by turn: captured buildings and territory, %sfallen Capos, Underbosses and Dons, and big fights." %
		("the fight club, " if Building.FIGHT_CLUB_OPEN else ""))
	_add_text(box, "A fight with %d or more people is a big fight. You can watch %s again with Watch replay, also those between rival gangs. You can pause or restart a replay at any time. Each game keeps the last %d replays of big fights%s." % [
		Battle.BIG_FIGHT, "big fights and all fights in the fight club" if Building.FIGHT_CLUB_OPEN else "them", BattleRecording.MAX_PER_CITY,
		" and the last %d of the fight club" % BattleRecording.MAX_CLUB_PER_CITY if Building.FIGHT_CLUB_OPEN else ""])

	box = _add_section("Statistics")
	_add_text(box, "Click Stats in the main menu to see what you did in all your games together: games won, turns, fights, kills, money and more, also per gang. If you load an older save, that game counts from there again, so nothing counts twice.")

	box = _add_section("Custom fights")
	_add_text(box, "Click Custom fight in the main menu to set up your own fight, with %d to %d gangs at the same time and up to %d people each. It has nothing to do with your saved games." % [
		FightSetup.MIN_GANGS, FightSetup.MAX_GANGS, FightCrew.MAX_SIZE])
	_add_point(box, "Click a gang to choose how many people of each rank it brings, their weapons, extra levels and their health at the start.")
	_add_point(box, "Choose the arena and the rules. In a raid between two gangs, the first one attacks and the other does not see it coming.")
	_add_point(box, "Simulate works out the same fight many times and shows how often each gang wins.")
	_add_point(box, "A tournament is for up to %d gangs. In a knockout the winner goes on to the next round, in a league everyone fights everyone. Watch every fight, or skip the ones you do not want to see." % FightSetup.MAX_ENTRANTS)
	_add_point(box, "In Settings, you choose whose names you see: everyone, level %d and up, only Dons or nobody. Custom fights have their own choice, which you can also change during a tournament." % FightNames.LEADER_LEVEL)

	box = _add_section("The police")
	_add_text(box, "The city has a police force, but they do not take part in the game yet. These are their ranks, from low to high:")
	for rank in Police.RANK_NAMES:
		_add_row(box, _make_figure({"rank": rank}, Police.COLOR, Police.TYPE), Police.RANK_NAMES[rank])

	box = _add_section("Saving")
	_add_text(box, "With autosave on, the game saves by itself when you end your turn and again when your next turn starts. Every game has one autosave, and the autosaves of your last %d games are kept. You can turn it on or off in Settings, also while playing." % SaveGame.MAX_AUTOSAVES)
	_add_text(box, "You can also save a game yourself: open the menu at the top left during your turn and click Save game. Save to your current game, over another saved game, or as a new game, and give it a name if you like. Autosave never changes those games. Continue any of them with Load game in the main menu.")
	_add_text(box, "Saved games are stored on this device, in this browser. Clearing the browser data also deletes them.")

	box = _add_section("Keys")
	for key in SettingsScreen.KEYS:
		_add_point(box, "%s: %s" % [key[0], key[1].left(1).to_lower() + key[1].substr(1)])

	box = _add_section("New game options")
	_add_text(box, "Choose your gang, the size of the map, the number of rival gangs, how many troops each gang starts with, and how many new troops arrive each turn. The troop settings count for every gang, but some gangs start with a few more or fewer.")

func _in_one_line(lines: Array[String]) -> String:
	return ", ".join(lines.map(func(line): return line.left(1).to_lower() + line.substr(1)))

func _add_rank(box: Control, rank: int, limit: String) -> void:
	_add_row(box, _make_figure({"rank": rank}), "%s: from level %d. %s Bonus: %s." % [
		GangMember.RANK_NAMES[rank], GangMember.RANK_LEVELS[rank], limit, _bonus_text(rank)])

func _bonus_text(rank: int) -> String:
	return "+%d health, +%d strength, speed, defense and agility, +%d loyalty and +%d aura" % [
		GangMember.RANK_HEALTH[rank], GangMember.RANK_STATS[rank], GangMember.RANK_LOYALTY[rank], GangMember.RANK_AURA[rank]]

# ---------- Bouwstenen ----------

func _add_section(title: String) -> VBoxContainer:
	var box := add_box(title)
	var panel: Control = list.get_child(-1)
	use_column(0)
	_sections[panel] = add_side_tab(title, "", func(): columns[1].scroll_vertical = roundi(panel.position.y))
	use_column(1)
	box.add_theme_constant_override("separation", 20)
	return box

## Kleurt links het hoofdstuk dat nu bovenaan staat
func _mark_section() -> void:
	var now: Control = null
	for panel: Control in _sections:
		if now == null or panel.position.y <= columns[1].scroll_vertical + 40:
			now = panel
	if now == _marked:
		return
	_marked = now
	for panel in _sections:
		style_side_tab(_sections[panel], panel == now)
	columns[0].ensure_control_visible(_sections[now])

func _make_label(text: String, font_size: int, color := MenuTheme.CREAM) -> Label:
	var label := make_text(text, font_size, color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func _add_text(box: Control, text: String) -> void:
	box.add_child(_make_label(text, 22))

## Een regel met een afbeelding links en tekst rechts
func _add_row(box: Control, picture: Control, text: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 20)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var label := _make_label(text, 22)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	box.add_child(row)

## Een punt uit een opsomming
func _add_point(box: Control, text: String) -> void:
	var dot := ColorRect.new()
	dot.color = Figure.GOLD
	dot.custom_minimum_size = Vector2(10, 10)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_row(box, dot, text)

## Een blok zoals op de kaart, zie CityMap.DEFAULTS voor wat je kunt instellen
func _make_tile(values: Dictionary, on_water := false) -> Control:
	# De rand steekt iets buiten het blok, daarom een kader met wat ruimte eromheen
	var frame := MarginContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 10)
	var map := Style.new_map(1, 1, TILE)
	map.custom_minimum_size = map.size
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if on_water:
		map.sea = Rect2(0, 0, TILE, TILE)
	var block := {"look": 1}
	if values.has("text"):
		block.gang = GangType.MAFIA   # waar een groep staat, tekent de kaart het gezicht van een lid van die bende
	map.change(Vector2i.ZERO, block.merged(values, true))
	frame.add_child(map)
	return frame

## Voorwerpen uit een arena, onder elkaar
func _make_props(kinds: Array) -> Control:
	var frame := ColorRect.new()
	frame.color = BattleGround.STREET
	frame.custom_minimum_size = Vector2(TILE, 40 * kinds.size() + 8)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(kinds.size()):
		var prop := Prop.new(kinds[i])
		prop.position = Vector2(TILE / 2 - (5 if Prop.is_throwable(kinds[i]) else 11) * 1.6, 24 + 40 * i)
		prop.scale = Vector2.ONE * 1.6
		frame.add_child(prop)
	return frame

## Een voorbeeldpersonage dat alleen in de gegeven waarden van het gemiddelde afwijkt
func _make_figure(values: Dictionary, color := PLAYER_COLOR, type := "") -> Control:
	var member := GangMember.new()
	member.look = {"skin": 1, "hair": 1, "hair_color": 1}
	for key in values:
		member.set(key, values[key])
	if not values.has("health"):
		member.health = member.max_health

	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(TILE, 112)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Lichte achtergrond, zodat donkere lijnen en kleding goed te zien zijn
	var backdrop := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("8f89ab")
	style.set_corner_radius_all(8)
	backdrop.add_theme_stylebox_override("panel", style)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_child(backdrop)
	var figure := Figure.new()
	figure.position = Vector2(TILE / 2, 58)
	figure.scale = Vector2.ONE * (1.6 if member.is_don else 1.4)
	figure.show_member(member, color, type)
	portrait.add_child(figure)
	return portrait

## Een voorbeeldpersonage dat de bewegingen van een vechtstijl laat zien. Hij komt uit de gang die daar het
## beste in is.
func _make_fighter(style: String) -> Control:
	var type: String = GangType.INFO.keys()[0]
	for gang_type in GangType.INFO:
		if FightStyle.of_body(gang_type, GrittyLook.DON)[0] == style:
			type = gang_type
	var number: int = GrittyLook.MEN.filter(func(i): return style in FightStyle.of_body(type, i))[0]
	var portrait := _make_figure({"face": number, "face_gang": type}, GangType.INFO[type].color, type)
	portrait.clip_contents = true
	var figure: Figure = portrait.get_child(-1)
	figure.scale = Vector2.ONE * 1.3
	figure.position.y = 62
	figure.fight_with(style)
	figure.guard = true
	figure.animated = true
	var moves: Array = FightStyle.INFO[style].moves
	var next := {"move": 0}
	var timer := Timer.new()
	timer.wait_time = SHOW_MOVE_TIME
	timer.autostart = true
	timer.timeout.connect(func():
		figure.play(moves[next.move])
		next.move = (next.move + 1) % moves.size())
	portrait.add_child(timer)
	return portrait

## Een voorbeeldpersonage met de ster van deze trede uit GangMember.REPUTATIONS in de hoek
func _make_figure_with_star(step: Dictionary) -> Control:
	var portrait := _make_figure({"aura": step.aura})
	var star := Node2D.new()
	star.draw.connect(func(): Figure.draw_star(star, Vector2(16, 18), 10, step.color))
	portrait.add_child(star)
	return portrait

## Een voorbeeldpersonage met de vlammen van rage of wraak, helemaal in beeld omdat ze rond de voeten zitten
func _make_burning_figure(revenge: bool) -> Control:
	var portrait := _make_figure({"weapon": "bat"})
	var figure: Figure = portrait.get_child(-1)
	figure.scale = Vector2.ONE * 0.85
	figure.position.y = TILE - 8 - Figure.FEET * figure.scale.y
	var flame := RageFlame.new()
	flame.show_behind_parent = true
	figure.add_child(flame)
	flame.burn(1, INF, revenge)
	return portrait
