extends SceneTree
## P1 perf: where the inn's WorldHudOrchestrator spends its build (WorldHudOrchestrator.build_ms), and what opening
## each player screen for the first time costs.
##   Godot --headless --path game --script res://tools/perf/whud_probe.gd

var _inn: Node
var _n := 0
var _staged := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_inn = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	_staged = OS.get_environment("WHUD_STAGED") != ""   # built in steps, as the valley parks it (bind deferred)
	_inn.set(&"staged_build", _staged)
	root.add_child(_inn)
	process_frame.connect(_tick)


func _tick() -> void:
	_n += 1
	if _staged and not bool(_inn.call(&"build_step")):
		_n = 0
		return
	if _n != 30:
		return
	if _staged:
		var sm: Dictionary = _inn.get(&"build_step_ms")
		var worst := ""
		for k: String in sm:
			if worst == "" or float(sm[k]) > float(sm[worst]):
				worst = k
		print("WHUD_PROBE staged worst step %s %.1f ms" % [worst, float(sm.get(worst, 0.0))])
	var wh: Variant = _inn.get("world_hud")
	if wh == null:
		print("WHUD_PROBE no world hud")
		quit(1)
		return
	var bm: Dictionary = wh.get("build_ms")
	var keys := bm.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return float(bm[a]) > float(bm[b]))
	var parts: Array[String] = []
	var tot := 0.0
	for k: String in keys:
		parts.append("%s %.1f" % [k, float(bm[k])])
		tot += float(bm[k])
	print("WHUD_PROBE build total %.1f ms: %s" % [tot, ", ".join(parts)])
	var host: Variant = wh.get("screens_host")
	if host != null and OS.get_environment("WHUD_PREBUILD") != "":
		var steps := 0
		while not bool(host.call(&"prebuild_step")):
			steps += 1
		print("WHUD_PROBE prebuilt in %d steps: %s" % [steps, str(host.get(&"page_build_ms"))])
	if host != null:
		for sid: Variant in host.call(&"get_all_screen_order"):
			var t := Time.get_ticks_usec()
			wh.call(&"open_screen", sid)
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			wh.call(&"close_screens")
			print("WHUD_PROBE open %s %.1f ms" % [str(sid), ms])
	process_frame.disconnect(_tick)
	_inn.queue_free()
	quit(0)
