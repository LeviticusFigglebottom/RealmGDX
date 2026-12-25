extends "res://tools/perf/long_ride.gd"
## The turn of an hour and of a day, seen from where the hero stands: a new journey, he is set down at `x`, `z`, the world lives on to
## 22:50 by its own clock, and from there the time runs as it does for a player, through 23:00 and midnight. Every frame over `long` ms
## says whose turn it was (long_ride.gd, parts=1) and which jobs of the clock ran in it; TURN lines give the frames of the two minutes of
## play about each turn. In a window the drawing is in it too; headless it is the scripts alone.
##   REALM_REGION=1 godot --path game --script res://tools/perf/day_turn.gd -- normalprio out=<dir> --saves-root=<dir> --prefs-dir=<dir> [x=-352] [z=525] [long=33] [from=22.83] [secs=0]


func _run() -> void:
	var opt := {"x": -352.0, "z": 525.0, "long": 33.0, "from": 22.0 + 50.0 / 60.0, "secs": 0.0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_float()
	DirAccess.make_dir_recursive_absolute(_out)
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	_menu().call("launch_new_world")
	await _until(func() -> bool: return _valley() != null, 120.0)
	await _seconds(6.0)
	var lv := _valley() as LivingValley
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	var rg: RegionPager = lv.world.region
	var at := Vector2(opt["x"], opt["z"])
	lv.world.teleport_player(lv.player_actor, Vector3(at.x, float(lv.world.ground_y_at(at.x, at.y)) + 0.1, at.y))
	await _until(func() -> bool: return lv.world.held_points().is_empty() and rg.collision_live(at.x, at.y), 120.0)
	ValleyMounts.of(lv).grant_horse(lv.local_slot, "bramble", "earned")
	var ck := lv.living_clock as LivingClock
	var gap := posmod(roundi(opt["from"] * 60.0) - ck._tick(), 1440)
	print("DAY TURN from minute %d, %d on" % [posmod(ck._tick(), 1440), gap])
	ck.advance_minutes(gap)
	await _until(func() -> bool: return ck.pending_jobs().is_empty() and not ck.passing(), 40.0)
	ck.rig.set_hour(posmod(ck._tick(), 1440) / 60.0, false)       # the sky to the Chronicle's minute, and both run on from here
	ck._last_run_minutes = ck.rig.get_run_minutes()
	ck.settle(0)
	await _seconds(6.0)
	_mark_all()
	var was := {}
	var hour := floori(ck.rig.get_hour())
	var frames: Array = []                    # [real s, ms]
	var turns: Array = []
	var t0 := Time.get_ticks_usec()
	var end_at := INF
	print("TURN BEGINS at %.3f h" % ck.rig.get_hour())
	while (Time.get_ticks_usec() - t0) / 1.0e6 < (opt["secs"] if opt["secs"] > 0.0 else minf(end_at, 170.0)):
		var prev := Time.get_ticks_usec()
		_mark_at = prev
		await process_frame
		var ms := (Time.get_ticks_usec() - prev) / 1000.0
		var s := (prev - t0) / 1.0e6
		var parts := _parts
		_parts = []
		_mark_new()
		var jobs: PackedStringArray = []
		for j: Variant in ck._job_total_usec:
			var d := int(ck._job_total_usec[j]) - int(was.get(j, 0))
			was[j] = int(ck._job_total_usec[j])
			if d > 500 and frames.size() > 0:
				jobs.append("%s %.1f" % [j, d / 1000.0])
		frames.append([s, ms])
		var rs: ValleyResidents = lv.ai_director.residents if lv.ai_director != null else null
		if rs != null and (int(rs._fs.get("begin", 0)) > 0 or ["path_us", "build_us", "settle_us", "pose_us"].any(func(k: String) -> bool: return int(rs._fs.get(k, 0)) > 5000)):
			print("PEOPLE at %.1f s: %s" % [s, rs._fs])
		var h := floori(ck.rig.get_hour())
		if h != hour:
			hour = h
			turns.append([s, h])
			print("HOUR %d at %.1f s, a frame of %.1f ms" % [h, s, ms])
			if h == 0 and opt["secs"] <= 0.0:
				end_at = s + 25.0
		if ms > opt["long"]:
			print("LONG at %.1f s (%.3f h) %.1f ms; clock: %s; %s" % [s, ck.rig.get_hour(), ms, ", ".join(jobs) if not jobs.is_empty() else "-",
				"; ".join(_whose(parts).slice(0, 7).map(func(w: Array) -> String: return "%s %.0f" % w))])
			var inside: Variant = (load("res://scenes/valley/valley_life.gd") as Script).get(&"LAST")      # only with the valley's own parts timed (a patch kept beside this tree)
			if inside is Dictionary:
				var names: Array = (inside as Dictionary).keys().filter(func(k: String) -> bool: return int(inside[k]) > 3000)
				names.sort_custom(func(x: String, y: String) -> bool: return int(inside[x]) > int(inside[y]))
				print("   IN IT ", "; ".join(names.slice(0, 9).map(func(k: String) -> String: return "%s %.0f" % [k, int(inside[k]) / 1000.0])))
		elif not jobs.is_empty():
			print("JOB at %.1f s: %s in a frame of %.1f ms" % [s, ", ".join(jobs), ms])
	for t: Array in turns:
		var near: Array = frames.filter(func(f: Array) -> bool: return absf(f[0] - t[0]) < 10.0).map(func(f: Array) -> float: return f[1])
		near.sort()
		print("TURN %d: %d frames within 10 s, middle %.1f, 99th %.1f, longest %.1f ms" % [t[1], near.size(), near[near.size() / 2], near[near.size() * 99 / 100], near[-1]])
	print("DAY TURN DONE")
	OS.kill(OS.get_process_id())
