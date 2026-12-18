extends SceneTree
## P1 perf (round five): which scripts make a scene's process and physics time, by ablation. The scene runs; then the
## nodes of each script (the ten with the most processing nodes) have their _process and _physics_process turned off
## for a while, and the drop in the engine's process and physics times is that script's share. Headless, so render
## time is not here (route_perf's worst_1pct_made_of has it).
##   godot --headless --path game --script res://tools/perf/spike_ablation.gd -- scene=inn|hamlet|dungeon|valley

const PATHS := {"valley": "res://scenes/valley/living_valley.tscn", "hamlet": "res://scenes/hamlet/hamlet_demo.tscn",
	"inn": "res://scenes/inn/inn_evening.tscn", "dungeon": "res://scenes/dungeon/dungeon.tscn"}
const WARM := 240
const BASE := 180
const EACH := 90

var _scene := "inn"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("scene="):
			_scene = a.substr(6)
	call_deferred(&"_run")


func _frames(n: int) -> Array:
	var pr := 0.0
	var ph := 0.0
	var pr_max := 0.0
	var ph_max := 0.0
	for i in n:
		await process_frame
		var a := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var b := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		pr += a
		ph += b
		pr_max = maxf(pr_max, a)
		ph_max = maxf(ph_max, b)
	return [pr / n, ph / n, pr_max, ph_max]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var w: Node = (load(String(PATHS[_scene])) as PackedScene).instantiate()
	root.add_child(w)
	await _frames(WARM)
	# Group processing nodes by script (or class).
	var groups := {}
	var stack: Array[Node] = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n.is_processing() or n.is_physics_processing()):
			continue
		var s: Script = n.get_script()
		var key := s.resource_path.get_file() if s != null and s.resource_path != "" else n.get_class()
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(n)
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return (groups[a] as Array).size() > (groups[b] as Array).size())
	var base: Array = await _frames(BASE)
	print("SPIKE_ABL %s base process %.2f ms physics %.2f ms (max %.1f / %.1f), %d scripts processing" % [_scene,
		base[0], base[1], base[2], base[3], keys.size()])
	var rows: Array = []
	for k: String in keys.slice(0, 14):
		var nodes: Array = groups[k]
		var was: Array = []
		for n: Node in nodes:
			was.append([n.is_processing(), n.is_physics_processing()])
			n.set_process(false)
			n.set_physics_process(false)
		var off: Array = await _frames(EACH)
		for i in nodes.size():
			var n2: Node = nodes[i]
			if is_instance_valid(n2):
				n2.set_process(bool(was[i][0]))
				n2.set_physics_process(bool(was[i][1]))
		var again: Array = await _frames(EACH)
		var ref_pr := (float(base[0]) + float(again[0])) * 0.5
		var ref_ph := (float(base[1]) + float(again[1])) * 0.5
		rows.append([ref_pr - float(off[0]) + ref_ph - float(off[1]), k, nodes.size(), ref_pr - float(off[0]), ref_ph - float(off[1]),
			float(again[2]) - float(off[2]), float(again[3]) - float(off[3])])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for r: Array in rows:
		print("SPIKE_ABL %s  %-40s nodes %4d  process -%.2f ms  physics -%.2f ms  (max frame -%.1f / -%.1f)" % [_scene, r[1], r[2], r[3], r[4], r[5], r[6]])
	w.queue_free()
	await _frames(3)
	quit(0)
