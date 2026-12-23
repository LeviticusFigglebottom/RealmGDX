extends SceneTree
## The whole project as one pack, tests included, for a release engine, which takes no --path and no --script: put the engine beside it
## under the same name. swap=<res path>=<file> puts another file in a place (a project.godot that names a test as the main loop).
##   godot --headless --path game --script res://tools/perf/pack_project.gd -- out=<file.pck> [swap=...]...


func _initialize() -> void:
	var out := ""
	var swap := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("swap="):
			swap[a.get_slice("=", 1)] = a.get_slice("=", 2)
	var p := PCKPacker.new()
	p.pck_start(out)
	var n := 0
	var todo: Array[String] = ["res://"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		var dir := DirAccess.open(d)
		dir.include_hidden = true
		for s: String in dir.get_directories():
			if s != "editor" or d != "res://.godot/":
				todo.append(d + s + "/")
		for f: String in dir.get_files():
			if f.get_extension() in ["dll", "so", "exe"]:
				continue
			p.add_file(d + f, String(swap.get(d + f, ProjectSettings.globalize_path(d + f))))
			n += 1
	print("PACK %d files, error %d" % [n, p.flush()])
	quit()
