extends SceneTree
## P1 perf: the living valley's autosave written behind play: play that goes on cannot reach it, and neither leaving for the
## title nor closing the window loses it:
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_save_behind_play.gd
var checks := 0
var failures := 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	failures += int(not cond)
	print("%s %s" % ["ok  " if cond else "FAIL", what])


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("close="):
			_close_window.call_deferred(arg.trim_prefix("close="))
			return
	_run.call_deferred()


func _boot(dir: String) -> LivingValley:
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = dir.path_join("saves")
	lv.prefs_dir = dir.path_join("prefs")
	lv.quick_save_base = dir.path_join("quick/quick.rlmsav")
	lv.enable_autosave = true
	lv.autosave_behind_play = true
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	return lv


func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(load("res://scenes/menu/main_menu.gd").call("_collect_rlmsav_files", dir.path_join("saves")))
	return out


func _parts(path: String) -> Dictionary:
	var v := SaveGame.validate_file(path)
	var out := {}
	if bool(v["ok"]):
		for c: Dictionary in v["envelope"]["chunks"]:
			out[String(c["tag"])] = c["payload"]
	return out


func _run() -> void:
	var dir := OS.get_user_data_dir().path_join("valley_behind_%d" % OS.get_process_id())
	var lv := await _boot(dir)
	var gs := lv.session.game_session
	var am := lv.autosave_manager
	# --- the moment it was asked for, while the world goes on
	await create_timer(ValleyLand.TICK_S + 0.2).timeout          # the land writes its stock on the board with its first tick, and with every save
	paused = true                                     # both are read in one frame
	var want := {}
	for c: Dictionary in GameSession.encode_game_plan(gs._collect_game_plan()):
		want[String(c["tag"])] = c["payload"]
	var chron := SaveGame.take_chronicle(dir.path_join("want.chron.tmp"), gs.chronicle)
	var r := lv.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "behind", true, {"force": true})
	paused = false
	var ticks := 0
	var held := am.is_in_flight()
	lv.session.advance_world_days(2)                  # the people, the markets, the realm
	for slot: int in gs.active_slot_ids():
		if lv.session.purse != null and lv.session.purse.has_method(&"add"):
			lv.session.purse.call(&"add", slot, 777)
		gs.notice_feed.push(slot, {"text": "later"}) if gs.notice_feed.has_method(&"push") else null
	if lv.road_encounters != null:
		lv.road_encounters.rumour_sim.command_history.append({"later": 1})
	while not am.poll() and ticks < 3000:
		ticks += 1
		await process_frame
	var file := String(lv.last_autosave_result.get("path", ""))
	var got := _parts(file)
	var differ: Array = []
	for tag: String in want:
		if not got.has(tag) or got[tag] != want[tag]:
			differ.append(tag)
	for c2: Dictionary in SaveGame.read_envelope(chron["bytes"])["envelope"]["chunks"]:
		if String(c2["tag"]) != "END_" and (not got.has(String(c2["tag"])) or got[String(c2["tag"])] != c2["payload"]):
			differ.append(String(c2["tag"]))
	var moved := 0
	for c3: Dictionary in GameSession.encode_game_plan(gs._collect_game_plan()):
		moved += int(not want.has(String(c3["tag"])) or want[String(c3["tag"])] != c3["payload"])
	_ok(bool(r.get("started", false)) and held and differ.is_empty() and want.size() >= 10 and moved >= 3,
		"V1 two days pass while it is written (%d frames, %d of %d parts change): the file holds the moment it was asked for %s" % [ticks, moved, want.size(), str(differ)])
	# --- a timed save waits for him to stand still, his own do not
	am.advance_clock(100.0)
	lv.player_actor.global_position += Vector3(2, 0, 0)
	am.request_autosave(AutosaveManager.TRIGGER_TIMER, {"session": gs})
	var moving := lv._save_may_wait()
	am.advance_clock(0.5)
	lv.player_actor.global_position += Vector3(2, 0, 0)
	moving = moving and lv._save_may_wait()
	am.advance_clock(1.2)
	var still := not lv._save_may_wait()
	lv.player_actor.global_position += Vector3(2, 0, 0)
	am.advance_clock(LivingValley.SAVE_WAITS_S)
	_ok(moving and still and not lv._save_may_wait(), "V2 a timed save waits while he rides, for a minute and a half at most, and is written once he stands")
	am._pending.clear()
	# --- leaving for the title while one is written
	var before := _files(dir).size()
	lv.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "leaving", true, {"force": true})
	var under_way := am.is_in_flight()
	lv.queue_free()
	await process_frame
	await process_frame
	var files := _files(dir)
	_ok(under_way and files.size() == before + 1 and files.all(func(p: String) -> bool: return bool(SaveGame.validate_file(p)["ok"])) and not am.is_in_flight(),
		"V3 leaving for the title while it is written: it is there and whole (%d files, %d before)" % [files.size(), before])
	# --- closing the window while one is written
	var dir2 := dir + "_close"
	DirAccess.make_dir_recursive_absolute(dir2)
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
		"res://scenes/valley/tests/test_valley_save_behind_play.gd", "--", "close=" + dir2])
	var f2 := _files(dir2)
	_ok(FileAccess.file_exists(dir2.path_join("under_way.txt")) and f2.size() == 1 and bool(SaveGame.validate_file(f2[0])["ok"]),
		"V4 closing the window while it is written: it is there and whole (exit %d, %d files)" % [code, f2.size()])
	print("VALLEY SAVE BEHIND PLAY: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


## A program of its own: asks for a save and closes in the same frame.
func _close_window(dir: String) -> void:
	var lv := await _boot(dir)
	var r := lv.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "closing", true, {"force": true})
	if bool(r.get("started", false)) and lv.autosave_manager.is_in_flight():
		FileAccess.open(dir.path_join("under_way.txt"), FileAccess.WRITE).store_string("yes")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	quit(0)
