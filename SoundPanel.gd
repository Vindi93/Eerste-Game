class_name SoundPanel
extends VBoxContainer

## Knoppen voor het geluid: alles aan of uit, en muziek en effecten elk apart zachter of harder.

var _toggle := Button.new()
var _music := HSlider.new()
var _effects := HSlider.new()
var _music_label := Label.new()
var _effects_label := Label.new()

func _init() -> void:
	Sound.load_settings()
	add_theme_constant_override("separation", 18)
	_toggle.custom_minimum_size = Vector2(0, 90)
	_toggle.add_theme_font_size_override("font_size", 30)
	_toggle.pressed.connect(func():
		Sound.set_volumes(Sound.music_volume, Sound.effects_volume, not Sound.muted)
		_show_values())
	add_child(_toggle)
	for entry in [[_music_label, _music], [_effects_label, _effects]]:
		entry[0].add_theme_font_size_override("font_size", 30)
		add_child(entry[0])
		var slider: HSlider = entry[1]
		slider.max_value = Sound.STEPS
		slider.custom_minimum_size = Vector2(0, 60)
		add_child(slider)
	_music.set_value_no_signal(Sound.music_volume)
	_effects.set_value_no_signal(Sound.effects_volume)
	_music.value_changed.connect(_on_changed)
	_effects.value_changed.connect(func(value):
		_on_changed(value)
		Sound.play("punch"))   # zo hoor je meteen hoe hard het is
	_show_values()

func _on_changed(_value: float) -> void:
	Sound.set_volumes(int(_music.value), int(_effects.value), false)   # wie schuift, wil iets horen
	_show_values()

func _show_values() -> void:
	_toggle.text = "Sound: off" if Sound.muted else "Sound: on"
	_music_label.text = "Music: %s" % _in_words(Sound.music_volume)
	_effects_label.text = "Effects: %s" % _in_words(Sound.effects_volume)

func _in_words(value: int) -> String:
	return "off" if value == 0 else str(value)
