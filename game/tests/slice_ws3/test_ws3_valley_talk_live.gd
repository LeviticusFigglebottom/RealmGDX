extends SceneTree
## WS3 gate in the real LivingValley (headless): the interact key and the talk panel as the player meets them.
##   L1  E with nothing in reach does nothing: no purchase, no coin or pack change, no card, no panel, no journal line
##       (the old silent "buy 1 grain" fallback is gone)
##   L2  E in front of a resident opens the S09 DialoguePanel through the orchestrator (dialogue open, the HUD and
##       the player's movement step aside, the cursor is held for the panel)
##   L3  a choice answers on the panel; the S09 measures hold in the live valley (portrait cell, vertical list,
##       text fits, contrast)
##   L4  E while talking does nothing more; the close key says farewell and the panel shuts, giving the keys back
##   L5  zero script errors and zero orphan nodes after teardown
##   godot --headless --path game --script res://tests/slice_ws3/test_ws3_valley_talk_live.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const U := preload("res://people/tests/t_util.gd")

var _log: Logger = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _stand(lv: LivingValley, x: float, z: float, yaw: float) -> void:
	var y := float(lv.world.landscape.ground_y_at(x, z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(x, y, z))
	lv.player_actor.face_yaw = yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


## Everything E could reach from `p` (the same order as LivingValley.action_context_interact), as reasons.
func _in_reach(lv: LivingValley, p: Vector3, fwd: Vector3) -> Array:
	var why: Array = []
	if lv.combat_encounters != null and not lv.combat_encounters.get_nearest_interactable(p, fwd, 6.0).is_empty():
		why.append("combat")
	var eb := ValleyEconomyBinding.of(lv)
	if not eb.nearest_rehost(p, 10.0).is_empty() or (eb.caravans != null and not eb.caravans.nearest(p).is_empty()):
		why.append("economy")
	if FlagonDoor.of(lv).at_door(p):
		why.append("door")
	if not ValleyTalk.of(lv).nearest(p, Vector3.ZERO).is_empty():
		why.append("resident")
	for r: Dictionary in ValleyTalk.of(lv)._candidates():
		if (r.pos as Vector3).distance_to(p) < 8.0:
			why.append("resident_near")
			break
	var flat := Vector2(p.x, p.z)
	if flat.distance_to(Vector2(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z)) < 8.0 \
			or flat.distance_to(Vector2(ValleyDeeds.GRANARY_POS.x, ValleyDeeds.GRANARY_POS.z)) < 12.0:
		why.append("deeds")
	if ValleyPeople.stall_keeper_near(lv.session.deeds.ensure(), lv._deeds_presenter().observers(), p, 8.0) != 0:
		why.append("stall")
	var a: Dictionary = lv.world.anchors
	for k: String in ["tavern_door", "smithy_yard", "dungeon_portal"]:
		if p.distance_to(lv.world.world_pos(Vector3(a[k]))) < 14.0:
			why.append(k)
	return why


func _snapshot(lv: LivingValley) -> String:
	var s := lv.session
	var ps: Dictionary = s.surfaces.player_state(lv.local_slot)
	return JSON.stringify([ps.get("coin", 0), ps.get("inventory", {}), (ps.get("journal", []) as Array).size(),
		(ps.get("map_pins", []) as Array).size(), s.quest_log.get_entries(lv.local_slot).size(), s.deeds.log.size()])


func _run() -> void:
	var u = U.new("ws3_valley_talk_live")
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("ws3_talk_live_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(8)
	var orch := lv.hud_orchestrator
	var talk := ValleyTalk.of(lv)

	# ---- L1: nothing in reach.
	var spot := Vector3.INF
	var spot_yaw := 0.0
	for radius: float in [36.0, 48.0, 60.0, 72.0, 28.0]:
		for i in 16:
			var ang := TAU * float(i) / 16.0
			var x := cos(ang) * radius
			var z := sin(ang) * radius
			var y := float(lv.world.landscape.ground_y_at(x, z))
			var p := Vector3(x, y, z)
			var fwd := Vector3(-cos(ang), 0.0, -sin(ang))
			if _in_reach(lv, p, fwd).is_empty():
				spot = p
				spot_yaw = atan2(fwd.x, fwd.z)
				break
		if spot != Vector3.INF:
			break
	u.check(spot != Vector3.INF, "L1 a spot in the valley with nothing in reach", spot)
	_stand(lv, spot.x, spot.z, spot_yaw)
	await _settle(3)
	var before := _snapshot(lv)
	var pos_now := lv.player_actor.global_position
	var why_now := _in_reach(lv, pos_now, Vector3(sin(spot_yaw), 0.0, cos(spot_yaw)))
	lv.action_context_interact()
	await _settle(3)
	var after := _snapshot(lv)
	u.check(why_now.is_empty() and before == after and not orch.is_any_modal_open() and not talk.is_open()
		and not lv._deeds_presenter().is_card_open(),
		"L1 E with nothing in reach does nothing (no purchase, no state change, nothing opens)", [why_now, before, after])

	# ---- L2: a resident in front.
	var res := talk._residents()
	var target: ValleyResidents.Agent = null
	var at := Vector3.ZERO
	var yaw := 0.0
	# A named resident standing at their work, with nothing else the key could open where the player stands.
	for pass_i in 2:
		for a: ValleyResidents.Agent in res.agents:
			if a.phase != ValleyResidents.PH_AT or a.activity == "stall_front" or (pass_i == 0 and lv.session.deeds.person_by_key(a.key) == 0):
				continue
			var face := Vector3(sin(a.yaw), 0.0, cos(a.yaw))
			var p := a.pos + face * 1.5
			var y := atan2(a.pos.x - p.x, a.pos.z - p.z)
			var why := _in_reach(lv, p, Vector3(sin(y), 0.0, cos(y))).filter(func(w): return not String(w).begins_with("resident"))
			if why.is_empty():
				target = a
				at = p
				yaw = y
				break
		if target != null:
			break
	u.check(target != null, "L2 a resident is out in the valley, away from doors, props and stalls", target.key if target != null else "")
	if target == null:
		quit(u.finish())
		return
	_stand(lv, at.x, at.z, yaw)
	await _settle(1)
	var face2 := Vector3(sin(target.yaw), 0.0, cos(target.yaw))
	at = target.pos + face2 * 1.5
	yaw = atan2(target.pos.x - at.x, target.pos.z - at.z)
	_stand(lv, at.x, at.z, yaw)
	lv.action_context_interact()
	await _settle(3)
	var resp: Dictionary = talk.last_response
	var mo := MouseCaptureOwner.of(lv, lv.local_slot)
	print("  talking to %s (%s, %s): %s" % [target.key, target.speaker, target.activity, str((resp.get("lines", []) as Array).map(func(l): return l.text))])
	u.check(talk.is_open() and orch.is_dialogue_open() and talk.talking_key == target.key and String(resp.get("speaker", "")) != "",
		"L2 E in front of a resident opens the talk panel through the orchestrator", [talk.talking_key, resp.get("speaker", "")])
	u.check(not lv.player_ctrl.input_enabled and orch.is_hud_suppressed(), "L2 the player's movement and the HUD step aside while talking")
	u.check(mo == null or mo.has_reason(&"talk panel"), "L2 the slot's cursor is held for the panel (clickable choices)")

	# ---- L3: a choice, and the S09 measures live.
	var btns := talk.panel.choice_buttons()
	var pressed := false
	for b: Button in btns:
		if String(b.get_meta(&"choice_id", "")) == "topic:smalltalk":
			b.pressed.emit()
			pressed = true
			break
	await _settle(2)
	var r2: Dictionary = talk.last_response
	u.check(pressed and not (r2.get("lines", []) as Array).is_empty() and talk.is_open(), "L3 a topic choice answers on the panel",
		(r2.get("lines", []) as Array).map(func(l): return l.text))
	var m := talk.panel.measure(Vector2i(1920, 1080))
	var worst: float = (m.contrast as Dictionary).values().min()
	u.check(bool(m.choices_vertical) and bool(m.portrait_left_of_text) and bool(m.text_fits) and bool(m.fits_safe) and bool(m.upright) and worst >= 4.5,
		"L3 S09 in the live valley: portrait cell, vertical choices, text fits, upright, contrast >= 4.5", "panel %s du, contrast %.2f" % [str(m.panel_du), worst])

	# ---- L4: E while talking; the close key.
	# The place-finder looks round once in a while, and he was set down here a moment ago: what he sees from this spot is written
	# into his journal and on his map now, before the key, and the finder's next look falls into the key's own frame.
	var finder := ValleyLife.of(lv).provider(ValleyPlaces.PROVIDER) as ValleyPlaces
	finder._acc = ValleyPlaces.TICK_S
	await _settle(1)
	var snap2 := _snapshot(lv)
	var key_before := talk.talking_key
	finder._acc = ValleyPlaces.TICK_S
	lv.action_context_interact()
	await _settle(1)
	u.check(talk.is_open() and talk.talking_key == key_before and _snapshot(lv) == snap2, "L4 E while talking does nothing more")
	var close_ev := InputEventAction.new()
	close_ev.action = &"dialogue_close"
	close_ev.pressed = true
	talk.panel._unhandled_input(close_ev)
	await _settle(2)
	var farewell := (talk.last_response.get("lines", []) as Array).map(func(l): return l.text)
	for _i in 30:
		await create_timer(0.1).timeout
		if not talk.is_open():
			break
	await _settle(2)
	u.check(not talk.is_open() and not orch.is_dialogue_open() and lv.player_ctrl.input_enabled and (mo == null or not mo.has_reason(&"talk panel")),
		"L4 the close key says farewell and the panel shuts, giving the keys back", farewell)

	# ---- L5: teardown.
	root.remove_child(lv)
	lv.free()
	for _i in 6:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	u.check(errs == 0 and orphans <= 0, "L5 zero script errors and zero orphan nodes after teardown",
		"errors=%d orphans=%d %s" % [errs, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	quit(u.finish())
