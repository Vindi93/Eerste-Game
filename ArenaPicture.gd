class_name ArenaPicture
extends Button

## Een klein plaatje van een arena om aan te tikken. Het spel tekent het zelf één keer en bewaart het,
## want een hele arena telkens opnieuw tekenen is te zwaar voor een lijst.

const HEIGHT := 124.0
const PICTURE := Vector2i(440, 248)
const ARENA := Vector2(800, 451)   # zo groot is de arena die op het plaatje past
const WALL := 130.0

static var _pictures := {}   # stijl en plek -> plaatje

var _place: String
var _chosen: bool

func _init(place: String, chosen: bool, action: Callable) -> void:
	_place = place
	_chosen = chosen
	custom_minimum_size.y = HEIGHT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook hier beginnen met scrollen
	clip_contents = true
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(action)

func _key() -> String:
	return Style.fights + "/" + _place

func _ready() -> void:
	if _place == FightSetup.RANDOM_PLACE or _pictures.has(_key()):
		return
	if CafeArena.is_cafe(_place):
		_pictures[_key()] = CafeArena.picture(_place, "preview")
		return
	var viewport := SubViewport.new()
	viewport.size = PICTURE
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ground := BattleGround.new(ARENA, WALL, ARENA.y, _place)
	ground.road = Rect2(0, WALL + 90, ARENA.x, 170)   # alleen de straat en het park hebben een weg
	ground.scale = Vector2.ONE * PICTURE.x / ARENA.x
	viewport.add_child(ground)
	add_child(viewport)
	await RenderingServer.frame_post_draw
	_pictures[_key()] = ImageTexture.create_from_image(viewport.get_texture().get_image())
	viewport.queue_free()
	queue_redraw()

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, MenuTheme.FIELD)
	if _place == FightSetup.RANDOM_PLACE:
		draw_string(TitleLogo.FONT, Vector2(0, size.y * 0.58), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 60, MenuTheme.GOLD)
	elif _pictures.has(_key()):
		var picture: Texture2D = _pictures[_key()]
		var by := maxf(size.x / PICTURE.x, size.y / PICTURE.y)
		draw_texture_rect(picture, Rect2((size - picture.get_size() * by) * Vector2(0.5, 0), picture.get_size() * by), false)
	draw_rect(Rect2(0, size.y - 34, size.x, 34), Color(MenuTheme.BACK, 0.82))
	draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 11), FightSetup.place_title(_place), HORIZONTAL_ALIGNMENT_LEFT, size.x - 14, 18, MenuTheme.CREAM)
	draw_style_box(MenuTheme.box(Color.TRANSPARENT, MenuTheme.GOLD if _chosen else MenuTheme.FIELD_EDGE, 4 if _chosen else 2), area)
