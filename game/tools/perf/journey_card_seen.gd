extends "res://world/settlement/tools/settlement_photos.gd"
## A journey with the country off as a player makes it, in a window: a new journey, the map opened, a place picked, its button
## pressed. Prints the time from the press to the first step he can take, how long the card stood still at its worst, and every
## long frame after; takes a picture under the card and two after it. Run it with an empty user folder.
##   REALM_REGION=0 godot --path game --script res://tools/perf/journey_card_seen.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> [to=1] [wait=8] [home=1]


func _run() -> void:
	var opt := {"to": 1, "wait": 8, "home": 0}
	for a: String in OS.get_cmdline_user_args():
		if opt.has(a.get_slice("=", 0)):
			opt[a.get_slice("=", 0)] = a.get_slice("=", 1).to_int()
	DirAccess.make_dir_recursive_absolute(_out)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	_menu().call("launch_new_world")
	await _until(func() -> bool: return _valley() != null, 90.0)
	await _seconds(8.0)
	var lv: LivingValley = _valley()
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	await _seconds(float(opt["wait"]))
	await _go(lv, opt["to"])
	if opt["home"] == 1:
		await _go(lv, 0)
	print("CARD done")
	quit()


func _go(lv: LivingValley, to: int) -> void:
	var veil: LoadingVeil = _launcher.call("loading_veil")
	veil.pump_capture_dir = _out
	lv.hud_orchestrator.screens_host.open_screen(&"map")
	await _seconds(2.0)
	var map: MapScreen = lv.hud_orchestrator.screens_host.map_screen
	map.select_site(int(lv.session.valley_map.hamlets[to]["settlement_id"]))
	await _seconds(1.0)
	var pumped := veil.pumped
	LoadTrace.spans.clear()
	var t0 := Time.get_ticks_msec()
	(map.find_child("TravelHereButton", true, false) as Button).pressed.emit()
	print("CARD to %s: set out %s, the press itself %d ms" % [lv.session.valley_map.hamlets[to]["name"], lv.on_the_road, Time.get_ticks_msec() - t0])
	var was := Time.get_ticks_usec()
	var frames: Array[float] = []
	while Time.get_ticks_msec() - t0 < 60000 and (lv.on_the_road or Time.get_ticks_msec() - t0 < 300):
		await process_frame
		frames.append((Time.get_ticks_usec() - was) / 1000.0)
		was = Time.get_ticks_usec()
	var free := Time.get_ticks_msec() - t0
	frames.sort()
	frames.reverse()
	print("CARD   free to walk %d ms after the press; the card drew %d frames by itself, longest stand-still between two %d ms; frames %s" % [free, veil.pumped - pumped, veil.longest_still_ms,
		str(frames.slice(0, 5).map(func(f: float) -> float: return snappedf(f, 0.1)))])
	var parts: Array = LoadTrace.spans.keys()
	parts.sort_custom(func(x: String, y: String) -> bool: return float(LoadTrace.spans[x]) > float(LoadTrace.spans[y]))
	print("CARD   the dearest steps, ms: %s" % str(parts.slice(0, 14).map(func(k: String) -> String: return "%s %d" % [k, int(LoadTrace.spans[k])])))
	print("CARD   he is in hamlet %d (wanted %d), can move %s; launcher %s" % [lv._hamlet_idx, to, lv.player_ctrl.input_enabled, _launcher.get("last_veiled_timings")])
	if DisplayServer.get_name() != "headless":
		await _save("there_%d" % to)
	var after: Array[float] = []
	var t1 := Time.get_ticks_msec()
	was = Time.get_ticks_usec()
	while Time.get_ticks_msec() - t1 < 10000:
		await process_frame
		after.append((Time.get_ticks_usec() - was) / 1000.0)
		was = Time.get_ticks_usec()
	after.sort()
	after.reverse()
	print("CARD   10 s after it: %d frames, longest %s ms" % [after.size(), str(after.slice(0, 6).map(func(f: float) -> float: return snappedf(f, 0.1)))])
