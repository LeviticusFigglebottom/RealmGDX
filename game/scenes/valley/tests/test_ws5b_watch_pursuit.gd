extends SceneTree
## WS5b (c): the watch walks to a wanted player in the real LivingValley, headless (docs/slice/ws5b/README.md).
##   - UNWANTED: a player nobody has a warrant for is not pursued (no guard is held off his schedule).
##   - WANTED: after the granary burns before witnesses and the watch takes the warrant, the player stands d metres
##     from the guard; the guard walks to them along the town's TownNav and is within 3 m in bounded time (d at his
##     stride, plus slack), and the arrest card opens.
##   - RELEASE: going quietly closes the warrant; the guard goes back to his schedule. Zero errors, zero orphans.
##   godot --headless --path game --script res://scenes/valley/tests/test_ws5b_watch_pursuit.gd

const LJ := preload("res://tests/life/life_journey.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const U := preload("res://people/tests/t_util.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, p: Vector2) -> void:
	var y := float(lv.world.landscape.ground_y_at(p.x, p.y)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.y))


func _press(lv: LivingValley, id: String) -> bool:
	var card: Control = lv.hud_orchestrator.interaction_card
	if card == null:
		return false
	for i in 8:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			return true
	return false


func _guards_held(res: ValleyResidents) -> int:
	var n := 0
	for a: ValleyResidents.Agent in res.agents:
		if res.external_hold.has(a.eid) and String(a.person.get("role", "")) == "guard":
			n += 1
	return n


func _run() -> void:
	var u = U.new("ws5b_watch_pursuit")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("ws5b_watch_pursuit_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	var s: ValleySession = lv.session
	var res: ValleyResidents = lv.ai_director.residents if lv.ai_director != null else null
	u.check(s != null and s.deeds != null and res != null, "the live valley carries the deeds and the residents")
	var pres := lv._deeds_presenter()
	var dl := s.deeds
	dl.join_slot(lv.local_slot)

	# ---- UNWANTED ----
	_stand(lv, Vector2(6.5, -14.0))
	await _settle(40)
	u.check(dl.arrest_goal(lv.local_slot).is_empty() and not pres.pursuit.is_pursuing() and _guards_held(res) == 0,
		"UNWANTED: nobody has a warrant for the player and no guard leaves his schedule")

	# ---- WANTED: the granary by the interact key, then the watch takes the warrant ----
	# Pressed when the HUD offers the granary, as a player would: at 15:00 somebody may stand nearer, and has the key.
	LJ.dry_sky(lv)                       # this is of fire and the watch, not of rain
	var offered := ""
	for i in 40:
		_stand(lv, Vector2(ValleyDeeds.GRANARY_POS.x - 5.0 + 0.7 * float(i % 4), ValleyDeeds.GRANARY_POS.z + 1.0))
		await _settle(2)
		offered = lv.interact_prompt()
		if String(lv.interact_target().get("kind", "")) == "deeds_granary":
			break
		await _settle(20)
	lv.action_context_interact()
	await _settle(2)
	u.check(_press(lv, "burn"), "the granary card: set the thatch alight", offered)
	await _settle(2)
	var arson: Array = dl.log.filter(func(r): return String(r.kind) == "Arson")
	u.check(arson.size() == 1, "the arson is a deed in Belorgard's store",
		"%d witnesses" % ((arson[0].witnesses as Array).size() if arson.size() > 0 else -1))
	pres.close_card()
	# Cloud X (QA audit 2 #4): the granary's keeper, away at the time, no longer names an arsonist nobody saw. When no
	# drawn resident happened to look, one of the town is told to have (the pursuit is what this test is about).
	if arson.size() == 1 and (arson[0].witnesses as Array).is_empty():
		dl._tell("wendel_marsh", int(arson[0].event), int(arson[0].agent))
	var hours := 0
	while dl.arrest_goal(lv.local_slot).is_empty() and hours < 48:
		dl.advance_minutes(60)
		hours += 1
	var g := dl.arrest_goal(lv.local_slot)
	u.check(not g.is_empty(), "the watch takes the warrant", "%s after %d h" % [str(g), hours])
	await _settle(4)
	pres.close_card()
	var a: ValleyResidents.Agent = res.agent(String(g.get("guard_key", "")))
	u.check(a != null, "the warrant's guard is one of Belorgard's drawn residents", g.get("guard_key", ""))
	if a == null:
		_finish(u, lv, base_orphans)
		return
	# Stand the player about 25 m from wherever the guard is now, on the town side.
	var gp := Vector2(a.pos.x, a.pos.z)
	var toward := (Vector2(4.0, -10.0) - gp)
	var spot := gp + (toward.normalized() if toward.length() > 1.0 else Vector2(1, 0)) * 25.0
	_stand(lv, spot)
	await _settle(1)
	var pp := lv.player_actor.global_position
	var d := Vector2(pp.x, pp.z).distance_to(Vector2(a.pos.x, a.pos.z))
	var bound_s := d / ValleyWatchPursuit.STRIDE_MPS * 1.8 + 10.0
	var t0 := Time.get_ticks_msec()
	var held_seen := false
	var reached := false
	var reach_d := 999.0
	var walked := 0.0
	var start_pos := a.pos
	while float(Time.get_ticks_msec() - t0) / 1000.0 < bound_s + 30.0:
		await process_frame
		held_seen = held_seen or res.external_hold.has(a.eid)
		walked = maxf(walked, pres.pursuit.walked_m)
		if pres.is_card_open():
			reached = true
			reach_d = Vector2(a.pos.x, a.pos.z).distance_to(Vector2(pp.x, pp.z))
			break
	var took := float(Time.get_ticks_msec() - t0) / 1000.0
	print("  pursuit: d=%.1f m, %.1f s (bound %.1f s), walked %.1f m, from %s, stops at %.2f m" % [d, took, bound_s, walked, str(start_pos), reach_d])
	u.check(d > 6.0, "the player starts well away from the guard", "%.1f m" % d)
	u.check(held_seen, "WANTED: the guard leaves his schedule (held) to come for the player")
	u.check(reached and reach_d <= ValleyDeedsPresenter.GUARD_REACH_M, "WANTED: the guard comes within 3 m and the arrest card opens",
		"%.2f m" % reach_d)
	u.check(reached and took <= bound_s, "WANTED: in bounded time (d / stride x 1.8 + 10 s)", "%.1f s of %.1f s" % [took, bound_s])
	u.check(walked >= d - ValleyWatchPursuit.STOP_M - 1.0, "WANTED: he walked there (not placed)", "%.1f m" % walked)

	# ---- RELEASE: go quietly ----
	var ids: Array = []
	var card: Control = lv.hud_orchestrator.interaction_card
	for i in 8:
		var bt: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if bt != null:
			ids.append(String(bt.get_meta(&"choice_id", "")))
	print("  arrest card choices: %s" % str(ids))
	# Go quietly (the fine needs coin in Belorgard's own ledger, which a fresh traveller does not hold there).
	var paid := _press(lv, "arrest:jail")
	await _settle(2)
	dl.advance_minutes(5)            # the fine is the store's at its next tick (as the living clock moves on)
	await _settle(4)
	u.check(paid and dl.arrest_goal(lv.local_slot).is_empty(), "the player goes quietly and the warrant closes")
	await _settle(4)
	u.check(not pres.pursuit.is_pursuing() and not res.external_hold.has(a.eid), "RELEASE: the guard goes back to his schedule")
	_finish(u, lv, base_orphans)


func _finish(u: Variant, lv: LivingValley, base_orphans: int) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var errs := int(_log.call(&"error_count"))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	u.check(errs == 0 and orphans == 0, "zero script errors and zero orphan nodes after teardown",
		"errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
