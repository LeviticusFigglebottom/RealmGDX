extends SceneTree
## Lane M in the real Living Valley (res://scenes/valley/living_valley.tscn) on seed 12, where the valley's realm is
## already at war at journey start and its host besieges a town 0.6 km away:
##   V1  ValleyClockHooks mounted the RealmWatch: the war, the siege, refugees and the levy are on Belorgard's board
##       and in slot 0's notices at the first frame; the toast poll and the mercenary board are wired;
##   V2  the levied residents are on the road in the scene's ResidentScheduleTable (the same absence roll) and their
##       agents take the road out ("road_traffic", phase walk/away);
##   V3  a day rollover in the scene runs the realm day jobs one per frame; their main-thread cost is reported and
##       gated under 8 ms each.
##
##   godot --headless --path game --script res://tests/world/test_m_realm_watch_valley.gd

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
	var d := OS.get_user_data_dir().path_join("test_m_realm_watch_valley_" + tag)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


func _run() -> void:
	print("\n==========================================================================")
	print("LANE M: REALM WATCH IN THE VALLEY (seed 12)")
	print("==========================================================================")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: Node = ps.instantiate()
	sc.call(&"apply_session_config", {"seed": 12, "jump_in_year": 2, "enable_autosave": false,
		"saves_root": _tmp("saves"), "prefs_dir": _tmp("prefs")})
	root.add_child(sc)
	await _frames(3)
	var session: ValleySession = sc.get("session")
	var clock: Node = sc.get("living_clock")
	var rw: RealmWatch = session.realm_watch if session != null else null
	_ok("V1", rw != null and clock != null and bool(rw.started), "the valley's session has a RealmWatch run at journey start", "mounted")
	if rw == null or clock == null:
		await _finish(sc, base_orphans)
		return
	var kinds := {}
	for rec: Dictionary in rw.log:
		kinds[String(rec.kind)] = rec
		print("     %s | %s" % [String(rec.title), String(rec.text)])
	_ok("V1", (kinds.has("war_ongoing") or kinds.has("war_new")) and kinds.has("siege") and (kinds.has("levy_ongoing") or kinds.has("levy")),
		"war, siege and levy proclaimed at the first frame (%s)" % str(kinds.keys()), "kinds")
	var board: Array = session.quest_board.proclamations
	var realm_procs := board.filter(func(p: Dictionary) -> bool: return String(p.get("source", "")) == "realm")
	_ok("V1", realm_procs.size() >= 3, "%d realm proclamations on the notice board" % realm_procs.size(), "board")
	var nf := session.notice_feed
	var slot := int(sc.get("local_slot"))
	var realm_keys := ["event.WarDeclared", "event.Siege", "event.Levy", "event.Refugees", "event.ArmyNear"]
	var shown := nf.get_toasts(slot).filter(func(t: Dictionary) -> bool: return String(t.entry_key) in realm_keys)
	_ok("V1", shown.size() >= 3, "%d on-screen notices for slot %d" % [shown.size(), slot], "toasts")
	_ok("V1", rw.notice_poll.is_valid() and rw.mercenary_getter.is_valid(), "the toast poll and the mercenary board are wired (bind_rig)", "wired")
	# V2: the levied in the scene.
	var ai: Variant = sc.get("ai_director")
	var res: ValleyResidents = (ai as Object).get("residents") if ai is Object and is_instance_valid(ai) else null
	if res == null:
		_ok("V2", false, "the AI stack has residents")
	else:
		_ok("V2", is_same(res.table.absent, rw.absent_keys) and not rw.absent_keys.is_empty(),
			"the scene's schedule table holds the watch's absence roll (%s)" % str(rw.absent_keys.keys()), "same")
		await _frames(90)
		var on_road := 0
		var levied := 0
		for a: ValleyResidents.Agent in res.agents:
			if rw.absent_keys.has(a.key):
				levied += 1
				if a.activity == "road_traffic" and a.phase in [&"walk", &"away"]:
					on_road += 1
		_ok("V2", levied >= 1 and on_road == levied, "%d of %d levied residents are on the road out" % [on_road, levied], "road")
	# V3: a midnight in the scene.
	var t := int(session.chronicle.call(&"get_tick"))
	clock.call(&"advance_minutes", posmod(24 * 60 - posmod(t, 1440), 1440))
	clock.call(&"reset_perf")
	clock.call(&"advance_minutes", 1440)
	var guard := 0
	while not (clock.call(&"pending_jobs") as Array).is_empty() and guard < 40:
		clock.call(&"pump")
		await process_frame
		guard += 1
	var perf: Dictionary = clock.call(&"perf_report")
	var jm: Dictionary = perf.get("job_max_usec", {})
	var wj := int(jm.get(&"realm_watch", -1))
	var rj := int(jm.get(&"realm_refresh", -1))
	print("  [PERF] in-scene day jobs: realm_watch %.2f ms, realm_refresh %.2f ms (ingest %.2f, quests %.2f, map %.2f)" % [
		wj / 1000.0, rj / 1000.0, int(jm.get(&"ingest", 0)) / 1000.0, int(jm.get(&"quests", 0)) / 1000.0, int(jm.get(&"map", 0)) / 1000.0])
	_ok("V3", wj >= 0 and rj >= 0 and wj < 8000 and rj < 8000, "the realm day jobs ran, each in its own frame, under 8 ms", "perf")
	await _finish(sc, base_orphans)


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	DirAccess.remove_absolute(path)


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
	print("REALM WATCH IN THE VALLEY: %d passed, %d failed" % [_passed, _failed])
	print("DIGEST: %s" % "|".join(_digest).sha256_text())
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
