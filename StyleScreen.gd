class_name StyleScreen
extends ListScreen

## Laat van elke stijl een voorbeeld zien om er één te kiezen. De voorbeelden tekent het spel
## zelf, dus ze kloppen altijd met hoe het er straks uitziet.

const HEIGHT := 370.0
const MAP_BLOCKS := Vector2i(6, 3)
const COLORS := [GangType.BIKERS, GangType.YAKUZA]
const NOTES := {
	"map": {
		"day": "The city in daylight, with real buildings and your own people in the streets.",
		"crime": "An old city plan on the boss's table. Photos show where the troops are.",
		"metro": "Every block is a station and every gang has its own line. Easy to read.",
		Style.CLASSIC: "The first map of the game, simple and clean.",
	},
	"fights": {
		Style.GRITTY: "Dark streets, rough places and real fighters for every gang.",
		Style.COMIC: "The same places, with comic book fighters: big heads, big fists and thick lines.",
		Style.CLASSIC: "The first look of the game, with cartoon fighters.",
	},
}

var _part: String

## part is "map" of "fights"
func _init(part: String, screen: Vector2, on_close: Callable) -> void:
	super("Map style" if part == "map" else "Fight look", Figure.GOLD, screen, on_close)
	_part = part
	split([1])
	start_grid(2)
	var chosen: String = Style.map if part == "map" else Style.fights
	for style: String in (Style.MAPS if part == "map" else Style.FIGHTS):
		_add_style(style, style == chosen, (minf(screen.x - MARGIN * 2, MAX_WIDTH) - 12) / 2 - 32)

func _add_style(style: String, chosen: bool, width: float) -> void:
	var titles: Dictionary = Style.MAPS if _part == "map" else Style.FIGHTS
	var box := add_box(titles[style])
	if chosen:
		var card: StyleBoxFlat = _grid.get_child(-1).get_theme_stylebox("panel")
		card.border_color = MenuTheme.GOLD
		card.set_border_width_all(3)
	var frame := Control.new()
	frame.clip_contents = true
	frame.custom_minimum_size = Vector2(0, HEIGHT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(frame)
	if _part == "map":
		_show_map(frame, style, width)
	else:
		_show_fight(frame, style, width)
	box.add_child(make_text(NOTES[_part][style], 20, MenuTheme.DIM))
	box.add_child(make_button("Chosen now" if chosen else "Choose " + titles[style], _choose.bind(style), not chosen))

func _choose(style: String) -> void:
	if _part == "map":
		Style.map = style
	else:
		Style.fights = style
	Style.save_settings()
	close_button.pressed.emit()

## Voert build uit alsof deze stijl gekozen is
func _with_style(style: String, build: Callable) -> void:
	var before := [Style.map, Style.fights]
	if _part == "map":
		Style.map = style
	else:
		Style.fights = style
	build.call()
	Style.map = before[0]
	Style.fights = before[1]

func _show_map(frame: Control, style: String, width: float) -> void:
	_with_style(style, func():
		var tile := HEIGHT / (MAP_BLOCKS.y + 0.5)
		var tiles := []
		for x in range(MAP_BLOCKS.x):
			for y in range(MAP_BLOCKS.y):
				if y != 1 or x != 0:
					tiles.append(Vector2i(x, y))
		var map := Style.new_map(MAP_BLOCKS.x, MAP_BLOCKS.y, tile, tiles)
		for pos: Vector2i in tiles:
			map.change(pos, {"look": absi(hash([4, pos]))})
		for side in range(2):
			var type: String = COLORS[side]
			var x := 0 if side == 0 else 4
			for pos in [Vector2i(x, 0), Vector2i(x + 1, 0), Vector2i(x + 1, 1)]:
				map.change(pos, {"owner": GangType.INFO[type].color, "gang": type})
			map.change(Vector2i(x + 1, 1), {"text": ["11", "8"][side], "crown": true})
			map.change(Vector2i(x + 1, 0), {"building": [Building.CAFE, Building.SHOP][side]})
			map.change(Vector2i(x, 0), {"text": ["3", "5"][side], "health": [1.0, 0.7][side]})
		map.change(Vector2i(3, 0), {"building": Building.CASINO})
		map.change(Vector2i(2, 2), {"building": Building.GYM, "level": 2})
		map.change(Vector2i(4, 2), {"building": Building.HOSPITAL})
		map.position = (Vector2(width, HEIGHT) - map.size) / 2
		map.sea = Rect2(-map.position, Vector2(width, HEIGHT))
		map.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(map))

func _show_fight(frame: Control, style: String, width: float) -> void:
	_with_style(style, func():
		var by := HEIGHT / 200
		var ground := BattleGround.new(Vector2(width, HEIGHT) / by, 60, 0, "")
		ground.road = Rect2(0, 100, width / by, 200)
		ground.scale = Vector2.ONE * by
		frame.add_child(ground)
		var types := GangType.INFO.keys()
		for i in range(types.size()):
			var member := GangMember.create_don() if i % 4 == 1 else GangMember.recruit()
			var figure := Figure.new()
			figure.show_member(member, GangType.INFO[types[i]].color, types[i])
			figure.position = Vector2(width / by * (i + 0.5) / types.size(), 140 + 26 * (i % 2))
			figure.look_towards(1.0 if i < types.size() / 2 else -1.0)
			ground.add_child(figure))
