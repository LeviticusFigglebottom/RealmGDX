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


## The crown passes to his child (QA V95: the council, the page and the decrees went on naming the parent). SETUP: a family made through
## the bus, as test_n_family_unit does. Planted fault: without ValleyFamily._tell_chronicle RS9 to RS11 fail.
func _heir(lv: LivingValley, u: Object) -> void:
	await _settle(10)
	var slot := lv.local_slot
	var vf := ValleyFamily.of(lv)
	var ch: Object = lv.session.chronicle
	var desk := lv.session.directive_desk()
	var adult: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		if a.age == "adult" and adult == null and a.key in ["orin_forge", "vela_loom", "dain_copper", "tessa_road"]:
			adult = a
	var npc := ValleyTalk.of(lv)._person_for({"key": adult.key, "name": adult.speaker, "role": String(adult.person.get("role", "")), "age": adult.age})
	lv.session.submit_sim_command(slot, &"family_register_suitor", {"npc_id": npc, "name": adult.speaker, "initial_approval": 90})
	(vf._live_state(slot)["suitors"] as Dictionary)[str(npc)]["key"] = adult.key
	(vf._live_state(slot)["suitors"] as Dictionary)[str(npc)]["betrothed_day"] = vf.day() - 1
	for _h in 24:
		if vf.wedding_open(slot):
			break
		ValleyOrientation.pass_minutes(lv, 60)
		await _settle(1)
	vf.hold_wedding(slot)
	vf.on_new_day(slot, vf.day() + 5)
	var old := _leader(ch, desk.person_of(slot))
	var handed := vf.hand_on(slot, "retirement")
	var child := String(vf.state(slot).get("full_name", ""))
	var now := _leader(ch, desk.person_of(slot))
	u.check(bool(handed.get("ok", false)) and old != "" and child != "" and now == child, "RS9: the realm's ruler is the heir by name", [handed.get("error", ""), old, child, now])
	var told: Array = (ch.call(&"events_since", 0, 0.0, false) as Array).filter(func(e: Dictionary) -> bool: return String(e.get("text", "")).contains("%s succeeds %s" % [child, old]))
	u.check(told.size() == 1, "RS10: a succession by right, in the annals with both names", told)
	var saved := lv.action_quick_save(true)
	var loaded := lv.action_quick_load(true)
	await _settle(6)
	u.check(bool(saved.get("ok", false)) and bool(loaded.get("ok", false)) and _tags(lv.quick_save_path()).has("HEIR") and _leader(lv.session.chronicle, lv.session.directive_desk().person_of(slot)) == child,
		"RS11: saved, loaded, and the heir rules", [saved.get("error", ""), loaded.get("error", "")])


func _leader(ch: Object, pid: int) -> String:
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.get("leader", 0)) == pid:
			return String(r.get("leader_name", ""))
	return ""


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
	await _heir(lv, u)
	lv.queue_free()
	await _settle(4)
	quit(u.finish())
