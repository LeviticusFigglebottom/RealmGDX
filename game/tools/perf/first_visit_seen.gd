extends "res://world/settlement/tools/settlement_photos.gd"
## A first visit as a player makes it, in a window: a new journey, `wait` seconds in the village, the town looked at on the map for
## `read` seconds, then the journey. Prints how long the card stood and the longest frames after it, and takes three pictures
## (as the card lifts, 2 s and 6 s later). Run it with an empty user folder.
##   REALM_REGION=1 godot --path game --script res://tools/perf/first_visit_seen.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> tiers=5 [to=1] [wait=30] [read=5]


func _run() -> void:
	var opt := {"to": 1, "wait": 30, "read": 5, "hint": 0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_int()
		elif a.begins_with("tiers="):
			SettlementPlanner.tool_tiers = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	_menu().call("launch_new_world")
	await _until(func() -> bool: return _valley() != null, 90.0)
	await _seconds(8.0)
	var lv := _valley()
	print("SEEN saves behind play: %s" % lv.get("autosave_behind_play"))
	if DisplayServer.get_name() == "headless":
		lv.set("autosave_behind_play", true)      # as in a window: headless writes the save in the frame that asks
	var world: ValleyWorld = lv.get("world")
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	await _seconds(float(opt["wait"]))
	var site := int((lv.get("session").get("valley_map").get("hamlets") as Array)[opt["to"]]["settlement_id"])
	if opt["hint"] == 1 and lv.has_method("_on_map_site_selected"):      # the pager was once told where he looks
		lv.call("_on_map_site_selected", 0, site)
	await _seconds(float(opt["read"]))
	var rg: RegionPager = world.region
	rg.stats["steps"] = {}                       # what the main thread does behind the card
	var t0 := Time.get_ticks_msec()
	lv.call("_on_map_travel_requested", site)
	var asked := Time.get_ticks_msec() - t0
	print("SEEN asking took %d ms" % asked)
	var behind: Array[float] = []
	var was := Time.get_ticks_usec()
	var pager := 0
	while not world.held_points().is_empty() and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		behind.append((Time.get_ticks_usec() - was) / 1000.0)
		pager += rg.frame_us
		was = Time.get_ticks_usec()
	var card := Time.get_ticks_msec() - t0
	var sorted := behind.duplicate()
	sorted.sort()
	print("SEEN   behind the card: asking took %d ms, %d frames, median %.0f ms, longest %.0f ms, the pager's part %.1f s; steps %s" % [asked, behind.size(),
		sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0, sorted[-1] if not sorted.is_empty() else 0.0, pager / 1.0e6, str((rg.stats.get("steps", {}) as Dictionary).keys().map(func(k: String) -> String: return "%s %dx %d ms (worst %.1f)" % [k, rg.stats["steps"][k][0], int(rg.stats["steps"][k][2]) / 1000, int(rg.stats["steps"][k][1]) / 1000.0]))])
	var worst: Array[float] = []
	var prev := Time.get_ticks_usec()
	var marks := [0, 2000, 6000]
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 12000:
		if not marks.is_empty() and Time.get_ticks_msec() - t1 >= int(marks[0]):
			var mark := int(marks.pop_front())
			if DisplayServer.get_name() != "headless":      # no picture ever comes there
				await _save("after_%d_ms" % mark)
			prev = Time.get_ticks_usec()
			continue
		await process_frame
		worst.append((Time.get_ticks_usec() - prev) / 1000.0)
		prev = Time.get_ticks_usec()
	worst.sort()
	worst.reverse()
	print("SEEN to hamlet %d, %d s in the village, %d s on the map, hint %d: the card stood %d ms; %d frames in the 12 s after, longest %s ms" % [
		opt["to"], opt["wait"], opt["read"], opt["hint"], card, worst.size(), str(worst.slice(0, 6).map(func(f: float) -> float: return snappedf(f, 0.1)))])
	quit()
