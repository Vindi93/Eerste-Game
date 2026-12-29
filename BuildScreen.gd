class_name BuildScreen
extends ListScreen

## Scherm waar de speler kiest wat er op een lege plot komt, en in welk ontwerp van zijn gang.

const PICTURE := Vector2(132, 150)
const GROUND := 100.0              # zo breed is de grond van het gebouw op het plaatje
const GRAY := MenuTheme.DIM

func _init(title: String, title_color: Color, screen: Vector2, on_close: Callable) -> void:
	super(title, title_color, screen, on_close)
	split([1])
	start_grid(2)

## Een gebouw om uit te kiezen. problem is waarom het hier niet kan, of "". owned is hoeveel de bende
## er al heeft. on_build krijgt het gekozen ontwerp mee.
func add_option(type: String, gang: Gang, cost: int, problem: String, owned: int, on_build: Callable) -> void:
	var box := add_box(Building.title(type), type, gang.color)
	box.add_child(make_text(Building.description(type, 1, gang), 22, GRAY))
	if problem != "":
		box.add_child(make_text(problem, 22, MenuTheme.GOLD))
		return
	if owned > 0:
		box.add_child(make_text("You already own %d. Each one makes the next more expensive." % owned, 22, MenuTheme.GOLD))
	var count := BuildingArt.looks(gang.type, type)
	var looks := ButtonGroup.new()
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for look in range(count):
		row.add_child(_make_picture(type, gang, look, looks, look == owned % count))
	row.add_child(make_button("Build\n$%d" % cost, func(): on_build.call(looks.get_pressed_button().get_index()), gang.money >= cost))

## Een ontwerp om aan te tikken, het gekozen ontwerp heeft een gouden rand
func _make_picture(type: String, gang: Gang, look: int, group: ButtonGroup, chosen: bool) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = group
	button.button_pressed = chosen
	button.custom_minimum_size = PICTURE
	button.clip_contents = true
	button.mouse_filter = Control.MOUSE_FILTER_PASS   # zo kun je ook hier beginnen met scrollen
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = CityMapDay.ROAD
		style.draw_center = state != "focus"
		style.set_corner_radius_all(5)
		if "pressed" in state:
			style.border_color = MenuTheme.GOLD
			style.set_border_width_all(4)
		button.add_theme_stylebox_override(state, style)
	button.draw.connect(func():
		var ground := Rect2((PICTURE.x - GROUND) / 2, PICTURE.y - GROUND - 6, GROUND, GROUND)
		BuildingArt.draw(button, gang.type, type, look, ground))
	return button
