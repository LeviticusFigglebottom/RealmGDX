extends SceneTree
## WS4 living clock inside the real Living Valley scene (res://scenes/valley/living_valley.tscn):
##   V1  the valley mounts the LivingClock, and a new journey's first frame is at 15:00 on its start day;
##   V2  the Chronicle Book and the player's Worldline open and close through their own input actions
##       (`open_chronicle_book`, `open_worldline`), never raw keys;
##   V3  a day rollover in the scene: the Chronicle crosses midnight with the sky, the price board, market and the
##       HUD calendar follow, and the main-thread cost of every clock frame is measured (reported in the README;
##       the 33 ms frame gate itself is a route_perf frame owed to the PC lead).
##
##   godot --headless --path game --script res://tests/world/test_living_clock_valley.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _digest: PackedStringArray = []
var _tmp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, msg: String, token: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])
	_digest.append("%s|%s|%s" % [tag, "1" if cond else "0", token])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tmp(tag: String) -> String:
	var d := OS.get_user_data_dir().path_join("test_living_clock_valley_" + tag)
	_rm(d)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


static func _action(id: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = id
	ev.pressed = true
	return ev


func _run() -> void:
	print("\n==========================================================================")
	print("LIVING CLOCK IN THE VALLEY (WS4)")
	print("==========================================================================")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var us_boot := Time.get_ticks_usec()
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: Node = ps.instantiate()
	sc.set("autosave_root", _tmp("saves"))
	sc.set("prefs_dir", _tmp("prefs"))
	sc.set("enable_autosave", false)
	root.add_child(sc)
	await _frames(3)
	print("  [INFO] valley boot %.1f s" % (float(Time.get_ticks_usec() - us_boot) / 1e6))

	var session: ValleySession = sc.get("session")
	var clock: Node = sc.get("living_clock")
	var rig: AtmosphereRig = sc.get("atmosphere_rig")
	_ok("V1", clock != null and is_instance_valid(clock) and clock.get_parent() == sc and rig != null,
		"the valley mounts its LivingClock next to the AtmosphereRig", "mounted")
	if clock == null or rig == null or session == null:
		_finish(sc, base_orphans)
		return
	var t := int(session.chronicle.call(&"get_tick"))
	_ok("V1", posmod(t, 1440) == 900 and rig.get_hour() >= 15.0 and rig.get_hour() < 15.1 and rig.get_time_of_day_label() == AtmosphereRig.time_of_day_label_for_hour(15.0),
		"a new journey's first frames are in the afternoon: Chronicle %02d:%02d, sky %.3f (%s), %s" % [
			posmod(t, 1440) / 60, posmod(t, 1440) % 60, rig.get_hour(), rig.get_time_of_day_label(), String(session.chronicle.call(&"get_date"))],
		"t=%d" % posmod(t, 1440))
	_ok("V1", (clock.get("scene_refresh") as Callable).is_valid() and (clock.get("notice_poll") as Callable).is_valid(),
		"the clock refreshes the scene's weather, sky and calendar and polls the notice bar", "wired")

	# V2: the two player surfaces on their own actions.
	var hud: Variant = sc.get("hud")
	sc.call(&"_unhandled_input", _action(&"open_chronicle_book"))
	var book_open := bool((hud.get("_book_modal") as Control).visible) if hud.get("_book_modal") != null else false
	sc.call(&"_unhandled_input", _action(&"open_chronicle_book"))
	var book_closed := not bool(hud.call(&"is_any_overlay_open"))
	_ok("V2", book_open and book_closed and InputMap.has_action(&"open_chronicle_book"),
		"open_chronicle_book opens and closes the valley's Chronicle Book (open=%s closed=%s)" % [str(book_open), str(book_closed)], "book")
	sc.call(&"_unhandled_input", _action(&"open_worldline"))
	var lg: Control = hud.get("_ledger_modal") as Control
	var wl_dev: Control = hud.get("_wl_modal") as Control
	var ledger_open := lg != null and lg.visible and (wl_dev == null or not wl_dev.visible)
	sc.call(&"_unhandled_input", _action(&"open_worldline"))
	var ledger_closed := not bool(hud.call(&"is_any_overlay_open"))
	_ok("V2", ledger_open and ledger_closed and InputMap.has_action(&"open_worldline"),
		"open_worldline opens and closes the player's Worldline page, not the developer viewer (open=%s closed=%s)" % [str(ledger_open), str(ledger_closed)], "wl")
	var binder := InputBinder.new(true)
	var rb_book := bool(binder.get_action_def("open_chronicle_book").get("remappable", false))
	var rb_wl := bool(binder.get_action_def("open_worldline").get("remappable", false))
	_ok("V2", rb_book and rb_wl and String(binder.get_action_def("open_worldline").get("group", "")) == "ui",
		"both actions are remappable ui actions, so Settings lists them with the other screens", "remap")

	# V3: a day rollover inside the scene. First let the weather soundscape prewarm finish on its worker threads (a
	# player meets the first midnight 7.5 real minutes after a dusk start; the prewarm takes about a second).
	for _w in 600:
		var pw: Dictionary = (clock.call(&"perf_report") as Dictionary).get("soundscape_prewarm", {})
		if bool(pw.get("done", false)):
			break
		await process_frame
	var pw_rep: Dictionary = (clock.call(&"perf_report") as Dictionary).get("soundscape_prewarm", {})
	print("  [INFO] weather soundscape prewarm: %s" % str(pw_rep))
	_ok("V3", bool(pw_rep.get("done", false)), "the weather soundscape loops were built off the main thread (%d layers)" % int(pw_rep.get("layers", 0)), "prewarm")
	var to_23 := posmod(23 * 60 - posmod(t, 1440), 1440)
	clock.call(&"advance_minutes", to_23)
	clock.call(&"flush_jobs")
	rig.set_hour(23.0, false)
	clock.call(&"bind_rig", rig)
	clock.call(&"reset_perf")
	var date_before := String(session.chronicle.call(&"get_date"))
	var t_before := int(session.chronicle.call(&"get_tick"))
	rig.advance_clock(75.5)  # one game hour and a little at day_length_min 30: the sky passes midnight
	var frame_ms: Array[float] = []
	var last := Time.get_ticks_usec()
	for _i in 12:
		await process_frame
		var now := Time.get_ticks_usec()
		frame_ms.append(float(now - last) / 1000.0)
		last = now
	var perf: Dictionary = clock.call(&"perf_report")
	var t_after := int(session.chronicle.call(&"get_tick"))
	var date_after := String(session.chronicle.call(&"get_date"))
	_ok("V3", t_after - t_before == 60 and posmod(t_after, 1440) == 0 and int(perf["days_crossed"]) == 1 and t_after / 1440 == t_before / 1440 + 1,
		"the sky passed midnight and the Chronicle followed into the next day: tick %d -> %d (%s -> %s), sky %.3f" % [
			t_before, t_after, date_before, date_after, rig.get_hour()], "roll")
	_ok("V3", int(perf["pending_jobs"]) == 0 and int(session.price_board()["tick"]) == t_after and int(session.quest_director._last_sync_tick) == t_after,
		"the refresh jobs ran on the following frames: the price board and the quests read the new day", "jobs")
	var cal: Variant = (sc.get("hud_orchestrator") as Object).get("calendar_hud") if sc.get("hud_orchestrator") != null else null
	print("  [INFO] calendar hud: %s" % (str(cal.get("last_snapshot")) if cal != null and cal.get("last_snapshot") != null else "n/a"))
	var jm: Dictionary = perf["job_max_usec"]
	var worst_frame := 0.0
	for f: float in frame_ms:
		worst_frame = maxf(worst_frame, f)
	print("  [PERF] in-scene rollover: step %.2f ms; jobs ingest %.2f, prices %.2f, quests %.2f, map %.2f, scene %.2f ms; worst clock frame %.2f ms; worst whole headless frame %.2f ms" % [
		float(perf["max_rollover_step_usec"]) / 1000.0, float(jm.get(&"ingest", 0)) / 1000.0, float(jm.get(&"prices", 0)) / 1000.0,
		float(jm.get(&"quests", 0)) / 1000.0, float(jm.get(&"map", 0)) / 1000.0,
		float(jm.get(&"scene", 0)) / 1000.0, float(perf["max_frame_usec"]) / 1000.0, worst_frame])
	_ok("V3", int(perf["steps"]) == 1 and jm.has(&"ingest") and jm.has(&"prices") and jm.has(&"quests") and jm.has(&"map") and jm.has(&"scene"),
		"one step, then one job per frame (ingest, prices, quests, map, scene): the work never stacks in one frame", "spread")
	_finish(sc, base_orphans)


func _finish(sc: Node, base_orphans: int) -> void:
	if sc != null and is_instance_valid(sc):
		if sc.has_method(&"prepare_for_teardown"):
			sc.call(&"prepare_for_teardown")
		sc.queue_free()
	await _frames(6)
	for d: String in _tmp_dirs:
		_rm(d)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("ORPHANS", orphans <= 0, "no orphan nodes after teardown (delta=%d)" % orphans, "o")
	print("\n==========================================================================")
	print("LIVING CLOCK IN THE VALLEY: %d passed, %d failed" % [_passed, _failed])
	print("DIGEST: %s" % "|".join(_digest).sha256_text())
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
