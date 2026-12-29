extends SceneTree

## Maakt voor de webversie de losse pakketjes, zie Packs.gd. Draai dit na het importeren en voor de export:
## godot --headless --script pwa/make_packs.gd -- <map voor de pakketjes>
## Welke bestanden erin gaan, staat bij exclude_filter in export_presets.cfg.

func _init() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var filters: PackedStringArray = presets.get_value("preset.0", "exclude_filter").split(",")
	var packs := {}   # pakketje -> bestanden
	_find("res://", filters, packs)
	var list := {}
	for pack: String in packs:
		var path := folder.path_join(pack + ".pck")
		var packer := PCKPacker.new()
		_check(packer.pck_start(path))
		for file: String in packs[pack]:
			var info := file + ".import"
			if FileAccess.file_exists(info):
				var config := ConfigFile.new()
				_check(config.load(info))
				var made: String = config.get_value("remap", "path")
				if not FileAccess.file_exists(made):
					push_error("Not imported: " + file)
					quit(1)
					return
				_check(packer.add_file(info, info))
				_check(packer.add_file(made, made))
			else:
				_check(packer.add_file(file, file))
		_check(packer.flush())
		list[pack] = "%s-%s.pck" % [pack, FileAccess.get_md5(path).left(10)]
		_check(DirAccess.rename_absolute(path, folder.path_join(list[pack])))
	FileAccess.open(Packs.LIST, FileAccess.WRITE).store_string(JSON.stringify(list))
	print("%d packs" % list.size())
	quit(0 if not list.is_empty() else 1)

func _check(error: Error) -> void:
	if error != OK:
		push_error(error_string(error))
		quit(1)

func _find(folder: String, filters: PackedStringArray, packs: Dictionary) -> void:
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.get_extension() not in ["import", "uid"] and Array(filters).any(func(filter): return path.trim_prefix("res://").match(filter.strip_edges())):
			packs.get_or_add(Packs.name_of(path), []).append(path)
	for inner in DirAccess.get_directories_at(folder):
		if not inner.begins_with(".") and inner != "build":
			_find(folder.path_join(inner), filters, packs)
