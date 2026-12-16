extends SceneTree
## Lists which scripts are in the resource cache after loading a scene (what its load really compiled):
##   godot --headless --path game --script res://tools/perf/loaded_scripts_probe.gd [-- root=res://... instance=1]

func _initialize() -> void:
	call_deferred(&"_run")


func _all_gd(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with(".") or d == "addons" or d == "tests":
			continue
		_all_gd(dir.path_join(d), out)


func _run() -> void:
	var root_path := "res://scenes/valley/living_valley.tscn"
	var pre: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("root="):
			root_path = a.substr(5)
		elif a.begins_with("pre="):
			pre.assign(a.substr(4).split(","))
	for p in pre:
		var tp := Time.get_ticks_msec()
		var _x = load(p)
		print("loaded_scripts: pre %s %d ms" % [p, Time.get_ticks_msec() - tp])
	var all: Array[String] = []
	_all_gd("res://", all)
	var before := 0
	for p in all:
		if ResourceLoader.has_cached(p):
			before += 1
	var t0 := Time.get_ticks_msec()
	var _ps = load(root_path)
	var dt := Time.get_ticks_msec() - t0
	var loaded: Array[String] = []
	var lines := 0
	var by_top := {}
	for p in all:
		if ResourceLoader.has_cached(p):
			loaded.append(p)
			var n := FileAccess.get_file_as_string(p).count("\n")
			lines += n
			var top := p.substr(6).get_slice("/", 0)
			by_top[top] = int(by_top.get(top, 0)) + n
	print("loaded_scripts: project_gd=%d cached_before=%d cached_after=%d lines=%d load_ms=%d" % [all.size(), before, loaded.size(), lines, dt])
	var tops: Array = []
	for k in by_top:
		tops.append([by_top[k], k])
	tops.sort_custom(func(a, b): return a[0] > b[0])
	for t in tops:
		print("loaded_scripts: top %6d lines  %s" % [t[0], t[1]])
	var out := FileAccess.open("user://loaded_scripts.txt", FileAccess.WRITE)
	if out:
		out.store_string("\n".join(loaded))
	quit()
