extends SceneTree
## A new journey from the title until the loading card is down, each step of the load by name (a tool of the PERF lane).
##   godot --headless --path game --script res://tools/perf/load_names.gd -- normalprio --saves-root=... --prefs-dir=... [again=1]
var _launcher: Node = null


func _initialize() -> void:
	call_deferred(&"_run")


func _with(m: StringName) -> Node:
	for n: Node in root.find_children("*", "Node", true, false):
		if n.has_method(m) and not n.is_queued_for_deletion():
			return n
	return null


func _valley() -> Node:
	return _with(&"action_quick_save")


func _seconds(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		await process_frame


func _run() -> void:
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(6.0)
	var menu: Node = _with(&"launch_new_world")
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	LoadTrace.reset()
	var t0 := Time.get_ticks_msec()
	menu.call("launch_new_world")
	var born := 0
	while true:
		await process_frame
		if born == 0 and _valley() != null:
			born = Time.get_ticks_msec() - t0
		if born > 0 and not bool(_launcher.call(&"is_veiled")) or Time.get_ticks_msec() - t0 > 600000:
			break
	print("LN TOTAL %d ms, the valley's scene there after %d ms" % [Time.get_ticks_msec() - t0, born])
	var lv := _valley() as LivingValley
	print("LN PLACES %d" % (lv.world.region.design.plan["roads"] as Array).size())
	print("LN STAGES ", JSON.stringify(lv.world.build_timings))
	print("LN VALLEY ", JSON.stringify(lv.get_load_timings()))
	var sn := LoadTrace.snapshot()
	var ks: Array = sn.keys()
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return float(sn[a]) > float(sn[b]))
	for k: Variant in ks.slice(0, 90):
		print("LN %8.0f ms  %s" % [float(sn[k]), str(k)])
	quit(0)
