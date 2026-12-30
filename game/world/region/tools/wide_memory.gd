extends SceneTree
## Memory and load of a journey's world, near (rev=0) or wide (rev=1), built as the game builds it, without pictures: the engine's own
## count and the process's, after the build and after `hold` seconds with the player's ground coming in.
##   godot --headless --path game --script res://world/region/tools/wide_memory.gd -- rev=1 [seed=1] [hold=20] [visuals=0]


func _initialize() -> void:
	_run.call_deferred()


static func rss_mb() -> int:
	for l in FileAccess.get_file_as_string("/proc/self/status").split("\n"):
		if l.begins_with("VmRSS"):
			return l.to_int() / 1024
	return -1


func _said(what: String, t0: int) -> void:
	print("MEM %s: %d ms, engine %d MB, process %d MB" % [what, Time.get_ticks_msec() - t0, int(OS.get_static_memory_usage() / 1048576.0), rss_mb()])


func _run() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var t0 := Time.get_ticks_msec()
	_said("start", t0)
	var s := ValleySession.new()
	s.boot({"preset": String(a.get("preset", "old_empire")), "seed": int(a.get("seed", "1")), "jump_in_year": 2, "player_slots": [0], "country_rev": int(a.get("rev", "1"))})
	_said("session", t0)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(s, 0, {"region": true, "build_visuals": String(a.get("visuals", "0")) == "1", "build_dungeon": false, "build_nav": false})
	_said("built, %d pages, design %d ms" % [vw.region.open_pages.size(), vw.region.design.setup_ms], t0)
	vw.region.focus_fn = func() -> Array[Vector3]: return [Vector3(0, 5, 0)]
	var until := Time.get_ticks_msec() + int(a.get("hold", "20")) * 1000
	while Time.get_ticks_msec() < until:
		await process_frame
	_said("held", t0)
	quit(0)
