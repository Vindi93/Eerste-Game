class_name GangScreen
extends ListScreen

## Scherm met gangs en hun sterktes en zwaktes, om er één te kiezen of om ze te bekijken.

const GOOD := Color("7ee08a")
const BAD := Color("f0a35e")

## Laat een gangtype zien. Met on_choose komt er een knop bij om die gang te kiezen.
func add_gang(type: String, note := "", on_choose := Callable()) -> void:
	var box := add_box(GangType.title(type), Building.VILLA, GangType.INFO[type].color)
	if note != "":
		box.add_child(make_text(note, 22, Color("ffd76a")))
	box.add_child(make_text(GangType.INFO[type].motto, 22, Color(0.75, 0.75, 0.8)))
	for line in GangType.strengths(type):
		box.add_child(make_text("+  " + line, 22, GOOD))
	for line in GangType.weaknesses(type):
		box.add_child(make_text("–  " + line, 22, BAD))
	if on_choose.is_valid():
		box.add_child(make_button("Play as " + GangType.title(type), on_choose))
