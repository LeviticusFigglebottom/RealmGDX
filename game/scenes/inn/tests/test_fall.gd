extends SceneTree
## Fall-through regression test of "One Evening at the Inn": loads the inn scene exactly as Play_M2 / the export do,
## joins two scripted player slots and runs tests/fall_sweep.gd over the whole reachable area (hold, coverage, grid,
## edges, drops, stairs, the burnt strongroom door, a seeded random walk). Exit code 0 = PASS.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_fall.gd -- [minutes=N] [seed=S]
## Controls (a protection deliberately disabled; each must FAIL):
##   nocover              the inn region is drawn with no collision (proto-0.1's bug: drawn but not solid)
##   nofence slowbuild    no fence and no hold while the region collision streams in (only the spawn's chunk is
##                        built up front, each other chunk 1.5 s late)
##   norebuild            burned voxels keep their old collision (a phantom wall in the burnt doorway)
##   nonet                the safety net logs but does not move the body (falls still count)
##   oldsettle            the old debris settle pass (a whole 33^3 box at once, every 4 ticks) instead of the queue:
##                        fails the settle timing limits (p99 <= 15 ms, worst <= 30 ms) on a loaded CPU
## The default must PASS: 0 falls, 0 uncovered surfaces, 0 blocked door crossings, 0 floating debris cells.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.set("auto_local_player", false)
	root.add_child(sc)
	var script: GDScript = load("res://scenes/inn/tests/fall_sweep.gd")
	if script == null or not script.can_instantiate():
		print("INN FALL TEST: FAIL (the sweep script does not load)")     # it used to wait for ever
		quit(2)
		return
	var sweep: Node = script.new()
	sweep.set("scene", sc)
	sc.add_child(sweep)
	var fails: int = await sweep.finished
	print("INN FALL TEST: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	# a development run of some phases (`phases=door`) does not overwrite the full run's result file
	var tag := "_".join(Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.contains("=") or a.begins_with("phases=")).map(
		func(a: String) -> String: return a.replace("=", "_").replace(",", "_")))
	var f := FileAccess.open("res://scenes/inn/tests/test_fall_result%s.txt" % ("_" + tag if tag != "" else ""), FileAccess.WRITE)
	if f:
		f.store_string("args %s\n%s\nINN FALL TEST: %s\n" % [OS.get_cmdline_user_args(), "\n".join(sweep.get("lines")), "PASS" if fails == 0 else "FAIL (%d)" % fails])
	quit(1 if fails > 0 else 0)
