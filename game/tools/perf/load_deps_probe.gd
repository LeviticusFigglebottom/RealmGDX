extends SceneTree
## Times the resource load of the living valley piece by piece: walks the preload / load / ext_resource graph from
## living_valley.tscn and loads it leaves first, so each row is roughly that file's own parse + compile time.
##   godot --headless --path game --script res://tools/perf/load_deps_probe.gd [-- top=40 root=res://...]

var _seen := {}
var _order: Array[String] = []
var _re := RegEx.new()
var _ident := RegEx.new()
var _classes := {}   # class_name -> path


func _initialize() -> void:
	call_deferred(&"_run")


func _walk(path: String) -> void:
	if _seen.has(path):
		return
	_seen[path] = true
	if path.ends_with(".gd"):
		var txt := FileAccess.get_file_as_string(path)
		for m in _re.search_all(txt):
			var p := m.get_string(1)
			if p.begins_with("res://") and ResourceLoader.exists(p):
				_walk(p)
		var names := {}
		for m in _ident.search_all(txt):
			names[m.get_string(0)] = true
		for n in names:
			if _classes.has(n):
				_walk(_classes[n])
	elif path.ends_with(".tscn") or path.ends_with(".tres"):
		for d in ResourceLoader.get_dependencies(path):
			var p := d.get_slice("::", 2) if d.contains("::") else d
			if p.begins_with("uid://"):
				p = ResourceUID.get_id_path(ResourceUID.text_to_id(p))
			if p.begins_with("res://"):
				_walk(p)
	_order.append(path)


func _run() -> void:
	var top := 40
	var root_path := "res://scenes/valley/living_valley.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("top="):
			top = int(a.substr(4))
		elif a.begins_with("root="):
			root_path = a.substr(5)
	for c in ProjectSettings.get_global_class_list():
		_classes[String(c["class"])] = String(c["path"])
	_ident.compile("\\b[A-Z][A-Za-z0-9_]+\\b")
	_re.compile("(?:preload|load)\\(\\s*\"(res://[^\"]+)\"")
	_walk(root_path)
	var rows: Array = []
	var total := 0
	var by_dir := {}
	for p in _order:
		var t0 := Time.get_ticks_usec()
		var _r = load(p)
		var dt := Time.get_ticks_usec() - t0
		total += dt
		rows.append([dt, p])
		var dir := p.get_base_dir()
		by_dir[dir] = int(by_dir.get(dir, 0)) + dt
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("load_deps: files=%d total_ms=%d" % [_order.size(), total / 1000])
	for i in mini(top, rows.size()):
		print("load_deps: %7.1f ms  %s" % [rows[i][0] / 1000.0, rows[i][1]])
	var dirs: Array = []
	for d in by_dir:
		dirs.append([by_dir[d], d])
	dirs.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(25, dirs.size()):
		print("load_deps: dir %7.1f ms  %s" % [dirs[i][0] / 1000.0, dirs[i][1]])
	quit()
