extends SceneTree
## Measures, does not judge: what of the old journey is still alive after F5 and F9 (RefCounted members, three levels down).
##   godot --headless --path game --script res://tests/saves/probe_load_leak.gd [-- cold]     (cold: the first load of the program)
const LIB := preload("res://tests/saves/save_memory_lib.gd")


func _collect(o: Object, path: String, refs: Dictionary, depth: int) -> void:
	for pr: Dictionary in o.get_property_list():
		if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = o.get(pr["name"])
		if not (v is Object) or not is_instance_valid(v):
			continue
		var id := (v as Object).get_instance_id()
		if refs.has(id):
			continue
		refs[id] = [path + "." + String(pr["name"]), _label(v)]
		if depth > 0:
			_collect(v, path + "." + String(pr["name"]), refs, depth - 1)


func _label(o: Object) -> String:
	return (o.get_script() as Script).resource_path.get_file() if o.get_script() != null else o.get_class()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var rounds := 1 if "cold" in OS.get_cmdline_user_args() else 2
	var p := LIB.new(self)
	if not await p.boot(OS.get_user_data_dir().path_join("probe_leak_%d" % OS.get_process_id()), 11, true):
		quit(1)
		return
	await create_timer(10.0).timeout              # every page of the player screens is built by then
	if not "cold" in OS.get_cmdline_user_args():
		await p.save_once("quickload")
	await create_timer(3.0).timeout
	var ever := {}
	for round_i in rounds:
		var old := {}
		_collect(p.v, "valley", old, 4)
		print(LIB.line("before round %d" % round_i))
		await p.save_once("quickload")
		await create_timer(2.0).timeout
		print(LIB.line("after round %d" % round_i))
		var now := {}
		_collect(p.v, "valley", now, 4)
		var left := 0
		for id: int in old:
			if is_instance_id_valid(id) and not now.has(id):
				left += 1
				print("  still alive: %s %s refs %s" % [old[id][0], old[id][1], str((instance_from_id(id) as RefCounted).get_reference_count()) if instance_from_id(id) is RefCounted else "node"])
		var want := {}
		for id2: int in old:
			if is_instance_id_valid(id2) and not now.has(id2):
				want[id2] = old[id2][0]
		ever.merge(want)
		print("    of all rounds, alive: %d (chronicles %d)" % [ever.keys().filter(func(x: int) -> bool: return is_instance_id_valid(x)).size(),
			ever.keys().filter(func(x: int) -> bool: return is_instance_id_valid(x) and String(ever[x]).ends_with("chronicle")).size()])
		var host: Object = p.v.hud_orchestrator.get(&"screens_host")
		print("    pages built before any opening: %d, next step in %.1f s, pending %s" % [(host.get(&"_screens") as Dictionary).size(), float(host.get(&"_pb_left")),
			str((host.get(&"_pending") as Dictionary).values().map(func(a: Dictionary) -> int: return a.size()))])
		if round_i < rounds - 1:
			continue
		_paths(want)
		var sh: Object = p.v.hud_orchestrator.get(&"screens_host")
		var pend: Dictionary = sh.get(&"_pending")
		print("    pages built %d, pending %s" % [(sh.get(&"_screens") as Dictionary).size(), str(pend.keys().map(func(k: Variant) -> String: return "%s:%d" % [k, (pend[k] as Array).size()]))])
		pend.clear()
		print("    alive with the pending calls gone: %d" % want.keys().filter(func(x: int) -> bool: return is_instance_id_valid(x)).size())
		print("  %d of %d old objects are alive and out of reach" % [left, old.size()])
	quit(0)


## Breadth-first from the scene tree's nodes through variables, containers, callables and signal connections to `want`.
func _paths(want: Dictionary) -> void:
	var seen := {}
	var q: Array = []
	for n: Node in root.find_children("*", "", true, false):
		q.append([n, String(n.name)])
	var i := 0
	while i < q.size() and q.size() < 3000000:
		var v: Variant = q[i][0]
		var path: String = q[i][1]
		q[i] = null
		i += 1
		if v is Object:
			if not is_instance_valid(v):
				continue
			var id := (v as Object).get_instance_id()
			if seen.has(id):
				continue
			seen[id] = true
			if want.has(id):
				print("    held by path: %s" % path.right(300))
			for pr: Dictionary in (v as Object).get_property_list():
				if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					_push(q, (v as Object).get(pr["name"]), path + "." + String(pr["name"]))
			if (v as Object).get_script() != null:
				for sg: Dictionary in (v as Object).get_signal_list():
					for c: Dictionary in (v as Object).get_signal_connection_list(sg["name"]):
						_push(q, c["callable"], path + "~" + String(sg["name"]))
		elif v is Callable:
			if (v as Callable).get_object() != null:
				q.append([(v as Callable).get_object(), path + "@" + String((v as Callable).get_method())])
			for b: Variant in (v as Callable).get_bound_arguments():
				_push(q, b, path + "@bound")
		elif v is Dictionary:
			if (v as Dictionary).size() < 3000 and path.count("[") < 5:
				for k: Variant in v:
					_push(q, v[k], path + "[%s]" % str(k).left(30))
		elif v is Array:
			if (v as Array).size() < 3000 and path.count("[") < 5:
				for j in (v as Array).size():
					_push(q, v[j], path + "[%d]" % j)
	print("    walked %d values, %d objects" % [i, seen.size()])


func _push(q: Array, v: Variant, path: String) -> void:
	if v is Object or v is Callable or ((v is Dictionary or v is Array) and not v.is_empty()):
		q.append([v, path])
