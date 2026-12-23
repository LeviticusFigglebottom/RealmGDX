extends SceneTree
## What the main thread does in the moment a journey is asked for (LivingValley._travel_to_hamlet), part by part, in ms.
## A place that is told in one frame must cost little, or the game stands still before the travel card is even drawn.
##   REALM_REGION=1 godot --headless --path game --script res://tools/perf/ask_probe.gd -- dir=<empty folder> [wait=20]

var _dir := "user://ask_probe"


func _initialize() -> void:
	_run.call_deferred()


func _t(what: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	print("ASK   %-46s %8.1f ms" % [what, (Time.get_ticks_usec() - t0) / 1000.0])


func _run() -> void:
	var wait := 20.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("dir="):
			_dir = a.substr(4)
		elif a.begins_with("wait="):
			wait = a.substr(5).to_float()
	# A new journey as the title page starts it: its Chronicle has the whole realm, and so do its quests.
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await create_timer(3.0).timeout
	var menu: Node = null
	for n: Node in root.find_children("*", "", true, false):
		if n.has_method("launch_new_world") and n.has_method("show_screen"):
			menu = n
			break
	menu.call("start_new_game_flow", 1)
	await create_timer(1.0).timeout
	menu.call("launch_new_world")
	var sc: LivingValley = null
	var until := Time.get_ticks_msec() + 240000
	while sc == null and Time.get_ticks_msec() < until:
		await create_timer(0.5).timeout
		sc = launcher.get("active_world") as LivingValley
	if sc == null:
		print("ASK no valley came")
		OS.kill(OS.get_process_id())
		return
	sc.autosave_behind_play = true          # as in a window: headless writes the save in the frame that asks
	await create_timer(wait).timeout
	var s := sc.session
	print("ASK places %d, settlements of the realm %d, region %s" % [s.valley_map.hamlets.size(), (s.chronicle.call(&"get_settlements") as Array).size(), sc.world.region != null])
	for round_n in 2:
		s.active_settlement_id = int(s.valley_map.hamlets[1 + round_n]["settlement_id"])
		print("ASK round %d, to %s" % [round_n, s.valley_map.hamlets[1 + round_n]["name"]])
		_t("close_screens", func() -> void: sc.hud_orchestrator.close_screens())
		_t("arrive_at_settlement", func() -> void: s.arrive_at_settlement(sc.local_slot, s.active_settlement_id))
		_t("sync_place", func() -> void: s.sync_place())
		_t("sync_all", func() -> void: s.sync_all())
		_t("  map", func() -> void: s.valley_map.sync_from_chronicle(s.chronicle, s.structure_states))
		_t("  quests of every place", func() -> void: s.quest_director.sync(s.chronicle, s.quest_log, 0))
		_t("  deeds", func() -> void: s.deeds.sync())
		_t("_refresh_orchestrator_context", func() -> void: sc._refresh_orchestrator_context())
		_t("autosave", func() -> void: print("ASK   save: ", str(sc.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "x", true, {"force": true})).left(200)))
		await create_timer(8.0).timeout
	var to := 1 if sc._hamlet_idx != 1 else 2
	_t("the whole ask (_travel_to_hamlet)", func() -> void: sc._travel_to_hamlet(to))
	var t0 := Time.get_ticks_usec()
	await process_frame
	await process_frame
	print("ASK   the two frames after it %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var worst := 0.0
	for i in 240:
		t0 = Time.get_ticks_usec()
		await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		worst = maxf(worst, ms)
		if ms > 40.0:                    # who it was: the pager and its dearest step, scripts' _process and _physics_process whole
			var rg: RegionPager = sc.world.region
			print("ASK   frame %d: %.0f ms; pager %.0f ms, most of it %s; process %.0f ms, physics %.0f ms; clock jobs waiting %s" % [i, ms,
				(rg.frame_us if rg != null else 0) / 1000.0, str(rg.get("_frame_top")) if rg != null else "", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, str((sc.living_clock as LivingClock).pending_jobs())])
	print("ASK   the longest of the next 240 frames %.1f ms (the quests of the other places among them)" % worst)
	print("ASK done")
	OS.kill(OS.get_process_id())
