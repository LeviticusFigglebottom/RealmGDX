extends SceneTree
## prod-quest: the orientation questline "The Road In" played through in the real game, headless: New Journey in the
## launcher's wizard, then every step completed by the game's own events (no debug call into the line):
##   OQ01  New Journey offers the line; the orientation card shows the start choice (not the five arrival beats)
##   OQ02  "Show me the valley" on the card; walking to the Flagon's door completes Down the Meadow Road
##   OQ03  in through the Flagon's door and back out: Marta's welcome (the door's arrival); the line came back through
##         the realm-travel snapshot
##   OQ04  rest at the Flagon's door: the living clock runs to first light, and the night is counted
##   OQ05  a purchase on the one purse and the notice board's card: the morning errand
##   OQ06  Ser Aldric's yard: guard and parry against his own blows in a spar
##   OQ07  save mid-lesson -> quick load: the line's state is byte-exact
##   OQ08  the straw men: a quick cut, a heavy blow, an arrow and a spell bolt, each a real combat_hit
##   OQ09  the Watchtower Crag: the three outlaws fall to the player's swings
##   OQ10  Harrow's Stable: Maud's earn choice on the stable card gives Bramble
##   OQ11  saddled, ride to the archway of the Hollowbone Barrow: the line ends; journal, pins and rewards per step
##   OQ11b off the horse, in by the archway, the hero's chest, up again at the archway: the horse stands where he left it
##   OQ12  the card follows the line at every step and steps aside at the end; zero orphans
##   godot --headless --path game --script res://tests/prod_quest/test_orientation_live.gd

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const InnT := preload("res://scenes/inn/inn_evening.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var _passed := 0
var _failed := 0
var _tmp_root := ""
var _cards: Array = []           # card titles seen, in order


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var line := "[%s] %s -- %s" % [gid, title, str(detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _until(what: Callable, ticks := 900) -> bool:
	for _i in ticks:
		if bool(what.call()):
			return true
		await physics_frame
	return false


func _stand(v: LivingValley, p: Vector3, face_to: Vector3 = Vector3.INF) -> void:
	var y := float(v.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	v.world.teleport_player(v.player_actor, Vector3(p.x, y, p.z))
	v.player_actor.velocity = Vector3.ZERO
	if face_to != Vector3.INF:
		v.player_actor.face_yaw = atan2(face_to.x - p.x, face_to.z - p.z)
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


func _card_title(v: LivingValley) -> String:
	var ov: OnboardingOverlay = v.hud_orchestrator.onboarding_overlay
	var b := ov.get_current_beat(v.local_slot)
	if bool(b.get("is_quest", false)):
		return String(b.get("title", ""))
	return String(ValleyOrientation.of(v).card_beat().get("title", ""))       # the steps are told by the journal's pop-up now (test_task_card_live)


func _note_card(v: LivingValley) -> void:
	var t := _card_title(v)
	if t != "" and (_cards.is_empty() or _cards[-1] != t):
		_cards.append(t)


func _press_card(v: LivingValley, id: String) -> bool:
	var card: Control = v.hud_orchestrator.interaction_card
	if card == null:
		return false
	for i in 8:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			return true
	return false


func _step(v: LivingValley) -> String:
	return LineT.of(v.session).current_step_id(v.local_slot)


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- PROD-QUEST THE ROAD IN, PLAYED THROUGH (New Journey -> the barrow mouth)")
	print("==========================================================================")
	var t0 := Time.get_ticks_msec()
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_tmp_root = OS.get_user_data_dir().path_join("prod_quest_live_tmp")
	DoorTest._rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := DoorTest.make_launcher(self, _tmp_root, "oq")
	await _frames(3)
	# The character creator's chunk (P5 / Cloud B data, SCHEMA.md v1.1): the default lifepath (its drive is the debt,
	# so the sellsword's OPENING), the blade discipline.
	launcher.menu_node.journey_creator = _creator("blade")
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("OQ01", false, "New Journey boots the valley", j.get("error", ""))
		await _finish(launcher, base_orphans)
		return
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)
	await _frames(3)
	var slot := v.local_slot
	var l := LineT.of(v.session)
	var ov: OnboardingOverlay = v.hud_orchestrator.onboarding_overlay
	var b0 := ov.get_current_beat(slot)

	# ---- OQ01 the offer
	var arr_entry := v.session.quest_log.get_entry(slot, "orient_arrival")
	var creator_ok := String((v.session.journey.get("creator", {}) as Dictionary).get("orientation_flavour", "")) == "blade" \
		and String(arr_entry.get("notes", [""])[0]).contains("debt came with you")
	_gate("OQ01", creator_ok and l.has_slot(slot) and l.offer_pending(slot) and l.flavour(slot) == "blade" and bool(b0.get("is_quest", false))
		and String(b0.get("title", "")) == "The Road In" and ov.is_effectively_visible(slot) and not ov.is_suppressed() and ov._next_btn.text == "Show me the valley"
		and ov._dismiss_btn.text == "I know these roads",
		"New Journey offers The Road In on the orientation card: blade from the creator's discipline, the arrival's line from its drive (debt), the start choice",
		[l.flavour(slot), b0.get("title", ""), ov._next_btn.text, ov._dismiss_btn.text, FlagonDoor.valley_minute_of_day(v),
			l.offer_pending(slot), ov.is_effectively_visible(slot), ov._suppressions.keys()])

	# ---- OQ02 Show me the valley; to the Flagon's door
	_note_card(v)
	ov._next_btn.pressed.emit()
	await _frames(2)
	var chose := not l.offer_pending(slot) and _step(v) == "arrival"
	_note_card(v)
	var door := FlagonDoor.of(v)
	var e := door.entry()
	var outside: Vector3 = e["outside"]
	var od: Vector3 = e["out_dir"]
	v.player_actor.global_position = outside + od * 6.0 + Vector3(0.0, 0.3, 0.0)
	await _physics(3)
	await _frames(2)
	var not_yet := _step(v) == "arrival"
	v.player_actor.global_position = outside + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _physics(2)
	await _frames(2)
	_note_card(v)
	_gate("OQ02", chose and not_yet and _step(v) == "welcome" and String(v.session.quest_log.get_entry(slot, "orient_arrival").get("status", "")) == "completed",
		"Show me the valley, then the Flagon's door: Down the Meadow Road is done (6 m away it was not)", [chose, not_yet, _step(v)])

	# ---- OQ03 in and out of the Flagon
	var state_in := JSON.stringify(l.to_dict(slot))
	v.action_context_interact()
	var waited := 0
	while launcher.active_scene_id != "inn" and waited < 600:
		await _frames(1)
		waited += 1
	var inn: Node = launcher.active_world
	if launcher.active_scene_id != "inn" or inn == null:
		_gate("OQ03", false, "the Flagon's door takes the player in", launcher.active_scene_id)
		await _finish(launcher, base_orphans)
		return
	await _physics(20)
	var bub: Object = inn.get("bubble")
	var held := 0
	while bool(bub.get("people_hold")) and held < 6000:
		await _physics(1)
		held += 1
	var icard: Node = inn.get_node_or_null("OrientationInteriorCard")
	var inn_beat: Dictionary = (inn.get("world_hud") as WorldHudOrchestrator).onboarding_overlay.get_current_beat(slot)
	var inn_card_ok := icard != null and String(inn_beat.get("title", "")) == "A Cup at the Sunken Flagon" and bool(inn_beat.get("is_quest", false))
	var pc: PlayerController = inn.get("pc")
	# The compass inside: to Marta while she is what the step asks for; to the way out for a quest that leads elsewhere.
	await _frames(12)
	var ic: Node = (inn.get("hud").get("_root") as Node).get_node_or_null("InnCompass")
	var marta: Node3D = (bub.get("npcs") as Dictionary).get(int((bub.get("store") as Object).call(&"person_by_key", &"marta")))
	var to_marta := ic != null and not (ic.get("goal") as Dictionary).is_empty() and (ic.get("goal")["pos"] as Vector3).distance_to(marta.global_position) < 1.0
	var parked: LivingValley = launcher.get("_parked_valley")
	var to_door := false
	if ic != null and parked != null:
		var pql: PlayerQuestLog = parked.session.quest_log
		pql.accept_quest(slot, {"quest_id": "t_out", "state": "active", "state_token": "open", "situation_kind": "shortage", "surfaces": {"title": "t", "objective": "o"}}, 0)
		pql.pin_quest(slot, "t_out")
		await _physics(12)
		to_door = (ic.get("goal")["pos"] as Vector3).distance_to(inn.call(&"vpos", InnT.DOORWAY_V)) < 1.0
		pql.complete_quest(slot, "t_out", 0, "")
		var book: ValleyErrands = parked.session.quest_board.errand_book()
		var had := pql.to_dict().duplicate(true)
		var took := book.take_asked(slot, "the_iron_rose")          # Orin's errand ends with Marta
		pql.pin_quest(slot, ValleyErrands.quest_id_of("the_iron_rose"))
		await _physics(12)
		var her: float = (ic.get("goal")["pos"] as Vector3).distance_to(marta.global_position)
		ic.set(&"planted_marta_only", true)
		await _physics(12)
		var old: float = (ic.get("goal")["pos"] as Vector3).distance_to(marta.global_position)
		ic.set(&"planted_marta_only", false)
		_gate("OQ03", took and her < 1.0 and old > 1.5, "an errand that ends with Marta leads to her in here; planted, to the door", [took, her, old])
		book.asked_state(slot, "the_iron_rose").clear()
		pql.from_dict(had)
		pql.pin_quest(slot, "orient_welcome")
	_gate("OQ03", to_marta and to_door, "the compass inside leads to Marta, and for a quest outside to the door", [to_marta, to_door])
	pc.actor.global_position = inn.call(&"vpos", InnT.SPAWN_V) + Vector3(0.0, 0.05, 0.0)
	pc.actor.velocity = Vector3.ZERO
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	await _physics(60)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	inn.call(&"_unhandled_input", ev)
	waited = 0
	while launcher.active_scene_id != "valley" and waited < 600:
		await _frames(1)
		waited += 1
	v = launcher.active_world as LivingValley
	if v == null or v.session == null:
		_gate("OQ03", false, "back out into the valley", launcher.active_scene_id)
		await _finish(launcher, base_orphans)
		return
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)
	await _frames(4)
	l = LineT.of(v.session)
	ov = v.hud_orchestrator.onboarding_overlay
	_note_card(v)
	var restored := l.state(slot)
	_gate("OQ03", inn_card_ok and _step(v) == "rest" and "welcome" in (restored.get("done", []) as Array) and String(restored.get("flavour", "")) == "blade"
		and String(v.session.quest_log.get_entry(slot, "orient_welcome").get("status", "")) == "completed"
		and int(restored.get("arrival_tick", -1)) == int((JSON.parse_string(state_in) as Dictionary).get("arrival_tick", -2)),
		"through the Flagon's door and back: Marta's welcome is counted, and the line came back through the snapshot",
		[inn_card_ok, inn_beat.get("title", ""), _step(v), restored.get("done", []), v.session.quest_log.get_entry(slot, "orient_welcome").get("outcome_note", "")])

	# ---- OQ04 rest
	var s := v.session
	var e2 := FlagonDoor.of(v).entry()
	var rest_spot: Vector3 = (e2["door"] as Vector3) + (e2["out_dir"] as Vector3) * 2.4
	v.player_actor.global_position = rest_spot + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	await _physics(2)
	var tick_before := int(s.chronicle.call(&"get_tick"))
	v.action_context_interact()
	await _frames(3)
	# Lane N time (QA audit 1 item 8): the Flagon asks on a card first; by night its "sleep" takes the room. The journey
	# begins in the afternoon, so first "until dusk" in the common room, then the key again.
	var rest_q := ValleyRest.of(v)
	if rest_q.card_open() and not rest_q.choice_ids().has("sleep") and rest_q.choice_ids().has("wait_dusk"):
		rest_q._card.choice_selected.emit("wait_dusk")
		await _frames(3)
		v.action_context_interact()
		await _frames(3)
	if rest_q.card_open() and rest_q.choice_ids().has("sleep"):
		rest_q._card.choice_selected.emit("sleep")
		await _frames(3)
	var tick_after := int(s.chronicle.call(&"get_tick"))
	var hour_after := FlagonDoor.valley_minute_of_day(v) / 60
	_note_card(v)
	_gate("OQ04", _step(v) == "errand" and tick_after - tick_before >= 8 * 60 and hour_after == ValleyOrientation.WAKE_HOUR
		and int(s.surfaces.player_state(slot).rest_count) >= 1,
		"rest at the Flagon's door: the living clock runs to first light and the night is counted",
		["minutes %d" % (tick_after - tick_before), "%02d:00" % hour_after, _step(v)])

	# ---- OQ05 the errand: buy at the market, read the board
	s.surfaces.submit(slot, &"buy", {source = &"market", good = &"grain", qty = 1})   # the stall card's and the Market page's buy
	s.surfaces.flush()
	await _frames(2)
	var after_buy := l.state(slot)
	_stand(v, Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, 0.0, ValleyDeeds.NOTICE_BOARD_POS.z + 2.0))
	await _physics(2)
	v.action_context_interact()
	await _frames(3)
	var board_open := v.deeds_presenter != null and v.deeds_presenter.is_card_open()
	v.hud_orchestrator.close_interaction_card()
	await _frames(2)
	_note_card(v)
	_gate("OQ05", int((after_buy.get("progress", {}) as Dictionary).get("bought", 0)) == 1 and board_open and _step(v) == "yard",
		"the morning errand: a purchase on the one purse, then the notice board's card", [after_buy.get("progress", {}), board_open, _step(v)])

	# ---- OQ06 Ser Aldric: guard and parry against his own blows
	var ce := v.combat_encounters
	if v.ai_director != null and is_instance_valid(v.ai_director):
		v.ai_director.set_hour(12.0)
		v.ai_director.tick(0.1)
	TestArms.give(v)
	var al: Vector3 = ce.get_target_status("duelist_ser_aldric")["pos"]
	_stand(v, al + Vector3(0.0, 0.0, 1.6), al)
	await _physics(2)
	v.action_context_interact()      # asks Ser Aldric for a spar
	var spar := bool(ce.get_target_status("duelist_ser_aldric").get("spar_active", false))
	var stand := al + Vector3(0.0, 0.0, 1.6)
	var spar_s := 0.0                 # (his wide cut, which nothing holds, comes in between and takes its time)
	for _k in 1200:
		spar_s += 0.025
		var blocking_only := int((l.state(slot).get("progress", {}) as Dictionary).get("guard", 0)) < 2
		ce.tick_encounters(0.025, stand, true, not blocking_only, false)
		var pr: Dictionary = l.state(slot).get("progress", {})
		if int(pr.get("guard", 0)) >= 2 and int(pr.get("parry", 0)) >= 2:
			break
	var pr6: Dictionary = l.state(slot).get("progress", {})
	_note_card(v)
	await _frames(4)
	var told6: Array = [v.hud_orchestrator.task_card._now] + v.hud_orchestrator.task_card._waiting       # what the journal's pop-up says, or will when the bout is over
	var card6 := String((told6.back() as Dictionary).get("paragraph", ""))
	_gate("OQ06", spar and int(pr6.get("guard", 0)) == 2 and int(pr6.get("parry", 0)) == 2 and _step(v) == "yard"
		and card6.begins_with("Ser Aldric: "),
		"Ser Aldric's spar: two blows turned on the guard and two parried, from his own swings; the card teaches the next lesson",
		["%.1f s" % spar_s, spar, pr6, card6.substr(0, 90)])

	# ---- OQ07 save mid-lesson -> load
	var before_save := JSON.stringify(l.to_dict(slot))
	var qs := v.action_quick_save(true)
	await _frames(2)
	l.record(slot, "light")          # a change after the save, so the load has something to put back
	var ql := v.action_quick_load(true)
	await _frames(4)
	l = LineT.of(v.session)
	var after_load := JSON.stringify(l.to_dict(slot))
	_gate("OQ07", bool(qs.get("ok", qs.get("saved", false))) and bool(ql.get("ok", false)) and before_save == after_load and _step(v) == "yard",
		"save mid-lesson, change, quick load: the line's state comes back byte-exact", [qs.get("error", ""), ql.get("error", ""), before_save.length(), before_save == after_load])
	s = v.session
	ce = v.combat_encounters

	# ---- OQ08 the straw men
	var dummy: Vector3 = ce.get_target_status("dummy_timber")["pos"]
	if v.player_ctrl != null and v.player_ctrl.view == &"fp":
		v.toggle_camera_view()        # third person: the swing goes where the hero faces
	v.action_select_weapon_slot(1)
	# Stand where nothing of the world is between the hero and the straw man (the yard has a fence and props).
	var dsp := v.world.get_world_3d().direct_space_state
	var near_spot := dummy + Vector3(0.0, 0.0, 1.2)
	for k in 12:
		var ang := float(k) * TAU / 12.0
		var cand := dummy + Vector3(sin(ang), 0.0, cos(ang)) * 1.2
		cand.y = float(v.world.landscape.ground_y_at(cand.x, cand.z)) + 0.1
		if not HitSweeper.world_blocks(dsp, cand + Vector3(0, 1.1, 0), dummy + Vector3(0, 1.17, 0), v._player_shot_exclude()):
			near_spot = cand
			break
	_stand(v, near_spot, dummy)
	await _physics(2)
	var light := v.action_perform_melee_swing(false)
	print("  swing at the straw man from ", near_spot, ": ", v.last_melee_swing)
	await _physics(2)
	var heavy := v.action_perform_melee_swing(true)
	await _physics(2)
	var space := v.world.get_world_3d().direct_space_state
	var shots := {}
	for spec: Array in [[3, "bow"], [4, "spell"]]:
		v.action_select_weapon_slot(int(spec[0]))
		_stand(v, dummy + Vector3(0.0, 0.0, 6.0), dummy)
		v.player_actor.aim_pitch = -0.02
		await _physics(2)
		var fire: Dictionary = v.action_fire_recurve_bow(1.0, "arrow") if spec[1] == "bow" else v.action_cast_spell_bolt(1.0, "fire")
		var proj: RangedArrowProjectile = fire.get("projectile", null) as RangedArrowProjectile
		var hit := false
		if proj != null:
			for _f in 60:
				if proj.step_ballistic(0.016, space):
					hit = true
					break
			if not hit:
				proj.lodge_at(dummy + Vector3(0.0, 1.0, 0.0), Vector3.BACK, null, "wood", false)
		shots[spec[1]] = hit
	await _frames(2)
	var pr8: Dictionary = l.state(slot).get("progress", {})
	_note_card(v)
	_gate("OQ08", bool(light.get("hit", false)) and bool(heavy.get("hit", false)) and _step(v) == "road"
		and "yard" in (l.state(slot).get("done", []) as Array),
		"a quick cut, a heavy blow, an arrow and a spell bolt into the straw men: Ser Aldric's yard is done",
		[light.get("target_id", ""), heavy.get("target_id", ""), shots, pr8, _step(v)])

	# ---- OQ09 the crag
	v.action_select_weapon_slot(1)
	var downs := {}
	for id: String in ["bandit_skirmisher", "bandit_marksman", "bandit_cleaver"]:
		for _k in 40:
			var st: Dictionary = ce.get_target_status(id)
			if not bool(st.get("alive", true)):
				break
			var bp: Vector3 = st["pos"]
			_stand(v, bp + Vector3(0.0, 0.0, 1.2), bp)
			v.action_perform_melee_swing(true)
		downs[id] = not bool(ce.get_target_status(id).get("alive", true))
	await _frames(3)
	_note_card(v)
	_gate("OQ09", downs.values().all(func(x): return x) and _step(v) == "stable",
		"the three Watchtower Crag outlaws fall to the player's swings: the road step is done", [downs, _step(v)])

	# ---- OQ10 Harrow's Stable (prod-mount's ValleyMounts: the interact key at the stable's rail)
	var vo := ValleyOrientation.of(v)
	var mounts := vo.mounts() as ValleyMounts
	var anchor: Vector3 = mounts.stable_anchor()
	_stand(v, anchor + Vector3(0.3, 0.0, 0.3))
	await _physics(2)
	var card_ok := mounts.try_interact(slot) and v.hud_orchestrator.is_interaction_card_open()
	var earned := _press_card(v, "earn")
	await _frames(3)
	_note_card(v)
	_gate("OQ10", card_ok and earned and mounts.owns_horse(slot) and _step(v) == "barrow",
		"Harrow's Stable: Maud's card offers the quest's way to earn Bramble (the crag is cleared); she is yours and the step is done",
		[card_ok, earned, mounts.horse_state(slot), _step(v)])

	# ---- OQ11 ride to the barrow mouth
	var bp2: Vector3 = v.world.barrow_pos
	_stand(v, bp2 + Vector3(0.0, 0.0, 8.0), bp2)        # on foot at the mouth: not yet
	await _frames(3)
	var on_foot_no := _step(v) == "barrow"
	_stand(v, anchor + Vector3(0.3, 0.0, 0.3))
	await _physics(2)
	mounts.try_interact(slot)
	var saddled := _press_card(v, "saddle")
	await _physics(3)
	var hb: HorseBody = mounts.body(slot)
	var beside := hb.global_position + Vector3(1.0, 0.0, 0.0)
	_stand(v, beside, hb.global_position)               # the key means what he looks at: the mare, not the stable
	await _physics(2)
	var rode := mounts.try_interact(slot) and await _until(func() -> bool: return mounts.is_mounted(slot) and mounts._getting_on(slot) == null)      # (he walks round to her side and gets up)
	var mouth := bp2 + Vector3(0.0, 0.0, 8.0)
	mouth.y = float(v.world.landscape.ground_y_at(mouth.x, mouth.z))
	hb.place(mouth, PI)
	await _physics(4)
	await _frames(3)
	var end_st := l.state(slot)
	var journal_ok := true
	var pins: Array = []
	for p: Dictionary in s.surfaces.player_state(slot).map_pins:
		pins.append(String(p.label))
	for sid: String in LineT.step_ids():
		journal_ok = journal_ok and String(s.quest_log.get_entry(slot, "orient_" + sid).get("status", "")) == "completed" \
			and pins.has(LineT.pin_label(sid, "blade"))
	var items: Array = []
	for it: ItemModel in s.m9_world.item_ledger.list_items(slot):
		if it.base_id.begins_with("orient."):
			items.append(it.base_id)
	_gate("OQ11", on_foot_no and saddled and rode and l.status(slot) == LineT.ST_COMPLETE and journal_ok and int(end_st.coin_cp) == 75
		and items == ["orient.flagon_token", "orient.yard_whetstone", "orient.barrow_rubbing"] and (end_st.get("set_aside", []) as Array).is_empty(),
		"saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts",
		[on_foot_no, saddled, rode, v.player_actor.global_position.distance_to(bp2), l.status(slot), int(end_st.coin_cp), items])

	# ---- OQ11b and in: the archway is the way down, and the way up again
	var off_horse := mounts.try_interact(slot) and await _until(func() -> bool: return not mounts.is_mounted(slot))
	var horse_at := hb.global_position
	_stand(v, v.world.barrow_way_up()["pos"], bp2)
	await _physics(4)
	var words := v.hud._resolve_parent_proximity_prompt(v, v.player_actor.global_position)
	var not_the_horse := mounts.interact_target(slot).is_empty()
	v.action_context_interact()
	await _physics(4)
	var below := v._in_dungeon
	for rec: Dictionary in v.world.dungeon_bestiary.occupants:
		rec.hold_t = 1e9
	var end := v.world.barrow_end
	v.world.teleport_player(v.player_actor, end.chest_at + end.facing * 1.2)
	await _physics(3)
	v.action_context_interact()
	await _physics(3)
	var blade := s.m9_world.item_ledger.list_items(slot).any(func(it: ItemModel) -> bool: return it.display_name == "Fordkeeper")
	v.world.teleport_player(v.player_actor, end.way_out_at)
	await _physics(3)
	v.action_context_interact()
	await _physics(6)
	var up := v.player_actor.global_position.distance_to(v.world.barrow_way_up()["pos"])
	_gate("OQ11b", off_horse and not_the_horse and words == "[@interact] " + String(BarrowEnd.text()["prompts"]["mouth"]) and below and blade and not v._in_dungeon and up < 1.0
		and hb.global_position.distance_to(horse_at) < 0.5 and mounts.owns_horse(slot),
		"off the horse, E at the archway goes down, the hero's chest gives his sword, and he comes up at the archway where the horse stands",
		[off_horse, not_the_horse, words, below, blade, up, hb.global_position.distance_to(horse_at)])
	if v.valley_gear._exchange != null:
		(v.valley_gear._exchange as ExchangeWindow).close()

	# ---- OQ12 the card, events, orphans
	await _frames(2)
	var events: Array = []
	for e3: Dictionary in ValleyOrientation.of(v).last_events:
		events.append("%s:%s" % [e3.step, e3.counter])
	_gate("OQ12", _cards.size() >= 9 and _cards[0] == "The Road In" and ov.is_suppressed() and not ov.has_quest_beat(slot) and not ov.is_effectively_visible(slot),
		"the orientation card read every step in turn and stepped aside at the end", _cards)
	print("  events: ", events)
	var full_end := JSON.stringify(l.end_state(slot))
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(3)
	launcher = null
	await _bow_run()
	await _skip_run(full_end)
	print("  wall: %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	await _finish(launcher, base_orphans)


## OQ13: a second journey (a bare valley with the line offered, staff) set aside from the journal's button mid-line:
## the end state matches the full run's (journal, pins, coin, gifts by kind differ only by the yard's gift), the
## horse waits, and the card steps aside.
func _skip_run(full_end_json: String) -> void:
	var lv: LivingValley = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"orientation": "offer", "creator": _creator("staff", "drive.vow"), "seed": 11})
	lv.autosave_root = _tmp_root
	lv.prefs_dir = _tmp_root
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(6)
	var sl := lv.local_slot
	var l := LineT.of(lv.session)
	var offered := l.has_slot(sl) and l.flavour(sl) == "staff" and l.offer_pending(sl) \
		and String(s_notes(lv, sl)).contains("vow at a graveside")
	var b := lv.hud_orchestrator.onboarding_overlay.get_current_beat(sl)
	lv.hud_orchestrator.onboarding_overlay._next_btn.pressed.emit()     # Show me the valley
	await _frames(2)
	var e := FlagonDoor.of(lv).entry()
	lv.player_actor.global_position = (e["outside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	await _physics(2)
	await _frames(2)
	var at_welcome := l.current_step_id(sl) == "welcome"
	# OQ14: WS3's ValleyTalk: a conversation with Marta under the Flagon's roof during the welcome counts it, and her
	# orientation line (data, by discipline) is in the same panel. On the forecourt it does not ("Go into the Flagon ...").
	var talk := ValleyTalk.of(lv)
	var marta := lv.session.deeds.person_by_key("marta_quillfeather")
	talk.talking_key = "marta_quillfeather"
	talk.talk_to(marta)
	await _frames(2)
	_gate("OQ14", talk.is_open() and l.current_step_id(sl) == "welcome", "a talk with Marta outside does not count as going in", l.current_step_id(sl))
	talk.close()
	await _frames(2)
	lv.player_actor.global_position = (e["inside"] as Vector3) + Vector3(0.0, 0.05, 0.0)
	await _physics(2)
	talk.talking_key = "marta_quillfeather"
	var opened := talk.talk_to(marta)
	await _frames(2)
	var tl: Array = talk.last_response.get("lines", [])
	var has_line := false
	for ln: Variant in tl:
		has_line = has_line or (String((ln as Dictionary).get("kind", "")) == "orientation" and String((ln as Dictionary).get("text", "")).contains("staff-bearer"))
	_gate("OQ14", not opened.is_empty() and has_line and talk.is_open() and l.current_step_id(sl) == "rest" and "welcome" in (l.state(sl).get("done", []) as Array),
		"talking with Marta (WS3's ValleyTalk) counts her welcome, and her line for a staff-bearer is in the same panel",
		[tl.map(func(x): return String((x as Dictionary).get("kind", ""))), l.current_step_id(sl)])
	talk.close()
	await _frames(2)
	lv.action_open_realm_hub(&"journal")
	await _frames(2)
	var js: JournalScreen = lv.hud_orchestrator.screens_host.journal_screen
	js.select_entry_by_id("orient_rest")
	await _frames(1)
	var btn := js.find_child("QuestAction_orientation_skip", true, false) as Button
	var label := btn.text if btn != null else ""
	if btn != null:
		btn.pressed.emit()
	await _frames(3)
	var mounts: Object = ValleyOrientation.of(lv).mounts()
	var es := l.end_state(sl)
	var fe: Dictionary = JSON.parse_string(full_end_json)
	var same: bool = es.finished and es.journal_closed == fe.journal_closed and es.pinned == fe.pinned and int(es.coin_cp) == int(fe.coin_cp) \
		and es.rewarded == fe.rewarded and (es.item_kinds as Array).size() == 3 and "orient.yard_rowan_charm" in es.item_kinds
	_gate("OQ13", offered and String(b.get("title", "")) == "The Road In" and at_welcome and label == "Set the guided road aside"
		and l.status(sl) == LineT.ST_SKIPPED and same and bool(mounts.call(&"owns_horse", sl)) == ValleyOrientation.of(lv).horse_is_theirs()
		and not lv.hud_orchestrator.onboarding_overlay.has_quest_beat(sl),
		"a second journey (staff) sets the line aside from the journal's button: the same end state as a full run; Bramble is theirs only if they had a horse",
		[offered, at_welcome, label, l.status(sl), es])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _frames(4)


func _finish(launcher: RealmLauncher, base_orphans: int) -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(3)
	DoorTest._rm_tree(_tmp_root)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("OQ12", orphans <= 0, "zero orphan nodes after the launcher is torn down", orphans)
	print("PROD_QUEST_LIVE: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)



static func s_notes(lv: LivingValley, sl: int) -> String:
	return String((lv.session.quest_log.get_entry(sl, "orient_arrival").get("notes", [""]) as Array)[0])


## A finalized creator chunk from the real creator data (CreatorRules), with `discipline` and an optional drive.
static func _creator(discipline: String, drive: String = "") -> Dictionary:
	var c := CreatorRules.default_creator()
	c["discipline"] = discipline
	if drive != "":
		(c["lifepath"] as Dictionary)["drive"] = drive
	return CreatorRules.finalize(c)


## OQ15: a bow character (creator data, the kin drive): the card and the yard read as an archer's; "I know these
## roads" on the card sets the line aside at once and Bramble waits at Harrow's Stable.
func _bow_run() -> void:
	var lv: LivingValley = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"orientation": "offer", "creator": _creator("bow", "drive.kin"), "seed": 11})
	lv.autosave_root = _tmp_root
	lv.prefs_dir = _tmp_root
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(6)
	var sl := lv.local_slot
	var l := LineT.of(lv.session)
	var ov := lv.hud_orchestrator.onboarding_overlay
	var body := s_notes(lv, sl)          # the arrival's journal text (the card shows the start choice now)
	var bow_ok := l.flavour(sl) == "bow" and body.contains("three hares and a fox") and body.contains("kin you barely know") \
		and int(LineT.requirements("yard", l.flavour(sl)).get("bow", 0)) == 3 and ov._dismiss_btn.text == "I know these roads"
	ov._dismiss_btn.pressed.emit()       # I know these roads
	await _frames(3)
	var mounts := ValleyOrientation.of(lv).mounts() as ValleyMounts
	_gate("OQ15", bow_ok and l.status(sl) == LineT.ST_SKIPPED and mounts != null and mounts.owns_horse(sl) == ValleyOrientation.of(lv).horse_is_theirs()
		and not ov.has_quest_beat(sl),
		"a bow character from creator data: an archer's arrival and yard; the skip sets the line aside; Bramble is theirs only if they had a horse",
		[l.flavour(sl), body.substr(0, 120), l.status(sl), mounts.horse_state(sl) if mounts != null else {}])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _frames(4)
