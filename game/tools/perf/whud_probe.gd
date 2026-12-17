extends SceneTree
## P1 perf: where the inn's WorldHudOrchestrator spends its build (WorldHudOrchestrator.build_ms), and what opening
## each player screen for the first time costs.
##   Godot --headless --path game --script res://tools/perf/whud_probe.gd

var _inn: Node
var _n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_inn = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(_inn)
	process_frame.connect(_tick)


func _tick() -> void:
	_n += 1
	if _n != 30:
		return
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
