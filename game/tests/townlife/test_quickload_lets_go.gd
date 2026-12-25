extends SceneTree
## A quick load with the wide country on lets the old country go. Each load used to keep all of it, about 320 MB: pages and
## blocks that held each other (RegionPager._let_go). Every object within DEPTH steps of the valley is remembered by number;
## after the load, those still alive and no longer reached from the valley are named with the path they had.
##   QL1  nothing of the old pager, landscape or roadside is left after a load, and after the next
##   QL2  PLANTED: the old roadside held on purpose is named by the same look
##   godot --headless --path game --script res://tests/townlife/test_quickload_lets_go.gd     (full profile, about 5 min)
const TD := preload("res://tests/townlife/town_drive.gd")
const DEPTH := 7


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _reach(from: Object) -> Dictionary:
	var seen := {from.get_instance_id(): "v"}
	var ring: Array = [[from, "v"]]
	for d in DEPTH:
		var next: Array = []
		for pair: Array in ring:
			var o: Object = pair[0]
			if not is_instance_valid(o):
				continue
			var got: Array = []
			if o is Node:
				for c: Node in (o as Node).get_children():
					got.append([c, "/" + String(c.name).left(28)])
			for p: Dictionary in o.get_property_list():
				if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
					continue
				_values(o.get(p.name), "." + String(p.name), got, 0)
			for g: Array in got:
				var q: Object = g[0]
				if q == null or q == root or q is Script or seen.has(q.get_instance_id()):
					continue
				seen[q.get_instance_id()] = pair[1] + g[1]
				next.append([q, pair[1] + g[1]])
		ring = next
	return seen


func _values(x: Variant, path: String, got: Array, deep: int) -> void:
	if typeof(x) == TYPE_OBJECT:
		if is_instance_valid(x):
			got.append([x, path])
	elif deep < 3 and typeof(x) == TYPE_ARRAY:
		for i in mini((x as Array).size(), 400):
			_values(x[i], path + "[%d]" % i, got, deep + 1)
	elif deep < 3 and typeof(x) == TYPE_DICTIONARY:
		var n := 0
		for k: Variant in x:
			n += 1
			if n > 400:
				break
			_values(x[k], path + "{%s}" % str(k).left(20), got, deep + 1)


func _name(o: Object) -> String:
	var s: Script = o.get_script()
	return s.resource_path.get_file() if s != null and s.resource_path != "" else o.get_class()


func _mem() -> int:
	return int(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576


func _run() -> void:
	var D: RefCounted = TD.new(self, "quickload_lets_go")
	await D.boot("", 5, TD.COUNTRY.duplicate())
	await D.frames(300)
	await D.press(&"quick_save")
	await D.frames(30)
	var fails := 0
	var was := _mem()
	for i in 3:
		var planted: Object = D.v.world.region.roadside if i == 2 else null
		var before := _reach(D.v)
		await D.press(&"quick_load")
		await D.frames(300)
		D.v = D.launcher.active_world as LivingValley
		var now := _reach(D.v)
		var kept: Array[String] = []
		for id: int in before:
			var path := String(before[id])
			if now.has(id) or not is_instance_id_valid(id) or not (path.contains(".region") or path.contains(".landscape")):
				continue
			var o := instance_from_id(id)
			if o is Resource and (o as Resource).resource_path != "":
				continue
			kept.append("%s at %s" % [_name(o), path])
		var mb := _mem()
		var country := D.v.world.region != null and before.size() > 3000
		var ok: bool = country and (kept.is_empty() if planted == null else kept.any(func(k: String) -> bool: return k.begins_with("region_roadside.gd")))
		fails += int(not ok)
		print("%s %s  load %d: %d objects looked at, %d of the old country left, memory %d -> %d MB  %s" % ["PASS" if ok else "FAIL",
			"QL1 the old country is let go" if planted == null else "QL2 planted: an old roadside held on purpose is found", i + 1, before.size(), kept.size(), was, mb, str(kept.slice(0, 5))])
		was = mb
	print("test_quickload_lets_go: %d failed" % fails)
	quit(1 if fails > 0 else 0)
