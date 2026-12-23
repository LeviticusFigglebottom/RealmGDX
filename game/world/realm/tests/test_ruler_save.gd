extends SceneTree
## QA audit 1, item 1: a ruler's journey is saved and loaded with a decree in force. The Chronicle writes the `DIRV`
## record only while a decree stands, so every save before the first decree hid that the envelope refused it.
##   RS1  the ruler saves before any decree (no DIRV record)          RS2  a decree is issued and stands
##   RS3  the quick save works and holds DIRV                         RS4  the load works and the decree still stands
##   RS5  the timed save works too                                    RS6  a second save after the load works
##   godot --headless --path game --script res://world/realm/tests/test_ruler_save.gd   (exit = failures)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const U := preload("res://people/tests/t_util.gd")
const SEED := 42


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


## The ruler of the realm that owns the valley, from a twin of the session's world (same ids).
func _ruler() -> int:
	var probe := ValleySession.new()
	var out := 0
	if bool(probe.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2}).get("ok", false)):
		var ch: Object = probe.chronicle
		var owner := 0
		for s: Dictionary in ch.call(&"get_settlements"):
			if int(s["id"]) == probe.active_settlement_id:
				owner = int(s["owner"])
		for n: Dictionary in ch.call(&"get_notables", 0):
			if int(n["liege"]) == owner and String(n["role"]) == "ruler":
				out = int(n["id"])
	probe.release()
	return out


func _tags(path: String) -> Array:
	var v := SaveGame.validate_file(path)
	return (v["envelope"]["chunks"] as Array).map(func(c: Dictionary) -> String: return String(c["tag"])) if bool(v["ok"]) else []


func _run() -> void:
	var u = U.new("ruler_save")
	await _settle(2)
	var ruler := _ruler()
	u.check(ruler > 0, "the valley's realm has a ruler to take over", ruler)
	var tmp := OS.get_user_data_dir().path_join("ruler_save_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": SEED, "adopt_person": ruler, "saves_root": tmp, "prefs_dir": tmp, "enable_autosave": true})
	lv.quick_save_base = tmp.path_join("quick/quick.rlmsav")
	root.add_child(lv)
	await _settle(6)
	var before := lv.action_quick_save(true)
	u.check(bool(before.get("ok", false)) and not _tags(lv.quick_save_path()).has("DIRV"), "RS1: saved before any decree, no DIRV record", before.get("error", ""))
	var desk := lv.session.directive_desk()
	var done := {}
	for o: Dictionary in desk.options(0):
		if bool(o["enabled"]) and not String(o["id"]).begins_with("declare_war"):
			done = desk.issue(0, String(o["id"]))
			break
	var rows: Array = lv.session.chronicle.call(&"get_directives")
	u.check(bool(done.get("ok", false)) and rows.size() == 1, "RS2: a decree stands (%s)" % String(done.get("text", "")), done)
	var saved := lv.action_quick_save(true)
	u.check(bool(saved.get("ok", false)) and _tags(lv.quick_save_path()).has("DIRV"), "RS3: saved with the decree in it", saved.get("error", ""))
	var loaded := lv.action_quick_load(true)
	await _settle(6)
	var back: Array = lv.session.chronicle.call(&"get_directives")
	u.check(bool(loaded.get("ok", false)) and str(back) == str(rows), "RS4: loaded, and the decree stands as it was", [loaded.get("error", ""), rows, back])
	var gs := lv.session.game_session
	lv.autosave_manager.request_autosave(AutosaveManager.TRIGGER_EXIT, {"session": gs, "force": true})
	var auto := lv.autosave_manager.flush_pending(gs, {"force": true, "ignore_min_gap": true})
	u.check(bool(auto.get("saved", false)) and _tags(String(auto.get("path", ""))).has("DIRV"), "RS5: the journey's own save holds it too", auto.get("error", auto.get("reason", "")))
	var again := lv.action_quick_save(true)
	u.check(bool(again.get("ok", false)), "RS6: saved again after the load", again.get("error", ""))
	# A great deed's word is on the road to the other towns (record NEWS, cloud U 2026-12-23): the save holds it. Planted fault:
	# without NEWS in SaveGame.REGISTRY every quick save after a deed is refused.
	var deed: Dictionary = lv.session.perform_deed(0, "burn_granary", {"advance_days": 0})
	(lv.session.chronicle as Object).call(&"run_to_tick", int((lv.session.chronicle as Object).call(&"get_tick")) + 60)
	var told := lv.action_quick_save(true)
	u.check(bool(deed.get("ok", false)) and bool(told.get("ok", false)) and _tags(lv.quick_save_path()).has("NEWS"), "RS7: saved while the word of a deed is on the road", [deed.get("ok"), told.get("error", ""), _tags(lv.quick_save_path())])
	var heard := lv.action_quick_load(true)
	u.check(bool(heard.get("ok", false)), "RS8: and loaded", heard.get("error", ""))
	lv.queue_free()
	await _settle(4)
	quit(u.finish())
