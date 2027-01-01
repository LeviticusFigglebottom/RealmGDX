extends SceneTree
## Vertical slice WS2: the OPENING scene half (docs/OPENING.md §4, items 1-5) run from New Journey, not `--scene inn`:
## title -> New Journey (wizard) -> the valley at 15:00 -> the wait until dusk -> walk to the Flagon's door -> the interact key -> the inn
## as an interior -> the first ten minutes. Headless proxies stand in for the captures (frames owed to the PC, see
## docs/visual-audit/slice-ws2/README.md). Run twice in one process; both runs must give the same state hash.
##   TM01  New Journey arrives in the valley at 15:00 on the OPENING date, with the background's tie in the valley
##   TM02  the Flagon's door takes the player in; the inn runs the director's ARRIVAL mode for the wizard's preset
##   TM03  30 s of sim from the door: >= 2 quirk barks (bark events from quirk notables, distinct speakers)
##   TM04  2 min from the door: the gallows is present and in view (nodes in the tree and visible, inside the camera's
##         far plane and frustum when the player turns to it, clear line of sight from the door)
##   TM05  a MatterSim prop (hearth, well, thatch) with live cells within 100 m of the player
##   TM06  scripted talk: the tie partner (tie line), Harl (request hook), lift Tobble's purse (a witnessed Theft)
##   TM07  next evening: Mags has a deed line about the player
##   TM08  Rusk: the arrest flow opens with pay / jail / resist
##   TM09  the two runs give the same state hash
##
##   godot --headless --path game --script res://tests/slice_ws2/test_first_ten_minutes.gd

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const RngT := preload("res://core/rng.gd")
const InnT := preload("res://scenes/inn/inn_evening.gd")
const PHYS_HZ := 60
const INN_START_FRAME := 19          # inn sim frames (InnBubble host.frame) before the test's first input

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _tmp_root := ""
## Per run (not hashed): when the people hold let go, how the room's collision streamed, the director's full state.
var run_info := {}
## Test hook (the stress variant): the main thread stalls this long on every idle frame from the door until the
## first ten minutes start, so the engine catches up several physics steps per idle frame (a loaded machine).
var stall_ms := 0


func _initialize() -> void:
	preload("res://tests/slice_ws2/test_flagon_door.gd").as_before()      # this suite plays the room behind the Flagon's door, as journeys begun before the hall have it; the hall: test_first_ten_minutes_hall
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		_failures.append(line)
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- SLICE WS2 THE FIRST TEN MINUTES FROM NEW JOURNEY")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("slice_ws2_ftm_tmp_%d" % OS.get_process_id())   # never another run's
	DoorTest._rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var ra: Dictionary = await _one_run("a", true)
	var rb: Dictionary = await _one_run("b", false)
	var ha := String(ra.get("hash", "a"))
	var hb := String(rb.get("hash", "b"))
	_gate("TM09", ha == hb and ha.length() == 64, "the two runs from New Journey give the same state hash",
		"A=%s B=%s" % [ha.substr(0, 16), hb.substr(0, 16)])
	if ha != hb:
		for k: String in (ra.get("state", {}) as Dictionary).keys():
			if JSON.stringify(ra["state"][k]) != JSON.stringify((rb.get("state", {}) as Dictionary).get(k)):
				printerr("  differs: %s A=%s B=%s" % [k, JSON.stringify(ra["state"][k]).substr(0, 300), JSON.stringify((rb.get("state", {}) as Dictionary).get(k)).substr(0, 300)])
		_print_director_diff(run_info.get("a", {}), run_info.get("b", {}))
	DoorTest._rm_tree(_tmp_root)
	print("==========================================================================")
	print("SLICE_WS2_FIRST_TEN_MINUTES_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	for f: String in _failures:
		printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


## The director's state, field by field, where two runs differ (diagnostics for TM09).
static func _print_director_diff(ia: Dictionary, ib: Dictionary) -> void:
	printerr("  people hold let go on host frame A=%d B=%d; stream late A=%d B=%d, lockstep builds A=%d B=%d" % [
		int(ia.get("released", -1)), int(ib.get("released", -1)), int(ia.get("late", -1)), int(ib.get("late", -1)),
		int(ia.get("lockstep_builds", -1)), int(ib.get("lockstep_builds", -1))])
	var sa: Dictionary = (ia.get("director_state", {}) as Dictionary).get("slots", {})
	var sb: Dictionary = (ib.get("director_state", {}) as Dictionary).get("slots", {})
	for slot_k in sa.keys():
		var da: Dictionary = sa[slot_k]
		var db: Dictionary = sb.get(slot_k, {})
		for f in da.keys():
			if JSON.stringify(da[f]) != JSON.stringify(db.get(f)):
				printerr("  director slot %s %s: A=%s B=%s" % [str(slot_k), str(f), JSON.stringify(da[f]).substr(0, 240), JSON.stringify(db.get(f)).substr(0, 240)])


## One run from the title to Rusk. `gates` = false: the second run only builds the state hash (its numbers are
## printed for the README, not gated twice).
func _one_run(tag: String, gates: bool) -> Dictionary:
	var state := {}
	var t_run := Time.get_ticks_msec()
	var launcher := DoorTest.make_launcher(self, _tmp_root, tag)
	await _frames(3)
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "culture_kin")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if v == null or v.session == null:
		_gate("TM01", false, "New Journey boots the valley", String(j.get("error", "")))
		return await _end_run(launcher, state)
	var slot := v.local_slot
	var s := v.session
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)   # the minute at the door is the same every run
	var vo := ValleyOpening.of(v)
	var vop := vo.result_for(slot)
	var tick := int(s.chronicle.call(&"get_tick"))
	var start: Dictionary = s.journey.get("start", {}) if s.journey.get("start") is Dictionary else {}
	var minute := FlagonDoor.valley_minute_of_day(v)
	state["valley"] = {
		"seed": s.world_seed, "sid": s.active_settlement_id, "bg": String((s.journey.get("background", {}) as Dictionary).get("id", "")),
		"chronicle": String(s.chronicle.call(&"state_hash")), "tick": tick, "minute": minute,
		"preset": s.opening_preset_id(), "tie": String((vop.get("tie", {}) as Dictionary).get("kind", "")), "partner": vo.partner_key(slot),
		"hook": String(vop.get("hook", "")),
	}
	if gates:
		_gate("TM01", posmod(tick, 1440) == 900 and minute == 900 and int(start.get("days_before", -1)) >= 0 and vo.partner_of(slot) != 0,
			"New Journey arrives in the valley at 15:00 on the OPENING date, with the background's tie in the valley",
			"%s, %d days before %s; preset %s, tie %s with %s" % [String(s.chronicle.call(&"get_date")), int(start.get("days_before", -1)),
				String(start.get("holiday_name", "")), s.opening_preset_id(), state["valley"]["tie"], state["valley"]["partner"]])

	# The first ten minutes at the Flagon are the evening's (its people come in at dusk): a journey begins at 15:00 since
	# 22 December, so he waits on the green until dusk, as the rest key's card offers it.
	var rq := ValleyRest.of(v)
	rq.open_wait()
	await _frames(3)
	var waits := rq.card_open() and rq.choice_ids().has("wait_dusk")
	if waits:
		rq._card.choice_selected.emit("wait_dusk")
		await _frames(3)
	if rq.card_open():
		rq._card.choice_selected.emit("leave")
		await _frames(2)
	minute = FlagonDoor.valley_minute_of_day(v)
	state["valley"]["dusk"] = minute
	if gates:
		var dusk := ValleyRest.dusk_minute()        # (dusk follows the season since the light does: 20:00 at the harvest)
		_gate("TM01", waits and minute == dusk and dusk >= 16 * 60 and dusk <= 22 * 60, "the wait until dusk brings the valley to dusk", "%02d:%02d of %02d:%02d" % [minute / 60, minute % 60, dusk / 60, dusk % 60])

	# ---- walk to the Flagon's door and use it.
	var door := FlagonDoor.of(v)
	var e := door.entry()
	var od: Vector3 = e.get("out_dir", Vector3.ZERO)
	v.player_actor.global_position = (e.get("outside", Vector3.ZERO) as Vector3) + Vector3(0.0, 0.05, 0.0)
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-od.x, -od.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	var stall := func() -> void: OS.delay_msec(stall_ms)
	if stall_ms > 0:
		process_frame.connect(stall)
	await _physics(2)
	v.action_context_interact()
	var waited := 0
	# Wait in physics frames, not idle frames: the door swaps scenes in a deferred call at the end of a physics step,
	# and a loaded machine runs several physics steps per idle frame, so counting idle frames let the inn run a
	# varying number of sim frames before the test's first input (TM09: run A 8f3eb2a1 was the inn seen 1 frame late).
	while launcher.active_scene_id != "inn" and waited < 600:
		await _physics(1)
		waited += 1
	var sc: Node = launcher.active_world
	if launcher.active_scene_id != "inn" or sc == null:
		_gate("TM02", false, "the Flagon's door takes the player in", "scene=%s" % launcher.active_scene_id)
		return await _end_run(launcher, state)
	var seen_frame := int(sc.bubble.host.frame)
	# The first ten minutes start on the inn's own sim frame INN_START_FRAME (what 20 physics frames from the door
	# always meant), and only once the people hold has let go.
	while int(sc.bubble.host.frame) < INN_START_FRAME:
		await _physics(1)
	while not sc.mview.stream.complete() or bool(sc.bubble.people_hold):
		await _physics(1)
	var b = sc.bubble
	if process_frame.is_connected(stall):
		process_frame.disconnect(stall)
	var info := {"released": int(b.people_released_frame), "start": int(b.host.frame), "seen": seen_frame, "late": int(sc.mview.stream.late),
		"lockstep": bool(sc.mview.stream.lockstep), "lockstep_builds": int(sc.mview.stream.lockstep_builds)}
	run_info[tag] = info
	print("  run %s: inn seen on host frame %d, the people hold let go on host frame %d, the first ten minutes start on host frame %d (stream lockstep=%s, late=%d, main-thread builds=%d)" % [
		tag.to_upper(), info.seen, info.released, info.start, str(info.lockstep), info.late, info.lockstep_builds])
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var pid := int(b.players[slot].person)
	var dir: OpeningArrivalDirector = sc.arrival_director
	var op: Dictionary = b.players[slot].opening
	var inn_min := posmod(int(b.store.tick), 1440)
	if gates:
		_gate("TM02", bool(sc.is_interior()) and dir != null and dir.is_arrival_active(slot) and String(sc.local_preset) == s.opening_preset_id()
			and inn_min == minute and int((op.get("tie", {}) as Dictionary).get("partner", 0)) != 0,
			"the Flagon's door takes the player in; the inn runs the director's ARRIVAL mode for the wizard's preset",
			"preset=%s tie=%s partner=%s inn %02d:%02d hook=\"%s\"" % [String(sc.local_preset), String((op.get("tie", {}) as Dictionary).get("kind", "")),
				String(b.store.first_name(int(op.tie.partner))), inn_min / 60, inn_min % 60, String(op.get("hook", ""))])

	var barks: Array = []
	b.bark_shown.connect(func(sid: int, t: String, _pri: int, _at: Vector3) -> void:
		barks.append({"f": Engine.get_physics_frames(), "sid": sid, "t": t}))
	var responses := {}
	b.dialogue_response.connect(func(who: int, r: Dictionary) -> void:
		if who == pid:
			responses[int(r.get("npc", 0))] = r)
	var f0 := Engine.get_physics_frames()

	# ---- TM03: 30 s from the door. The player steps into the doorway, as the inn's own G-32 gate does.
	b.source_of(slot).send(&"move", {"dir": Vector3(0.0, 0.0, 1.0)})
	await _physics(150)
	b.source_of(slot).send(&"move", {"dir": Vector3.ZERO})
	await _physics(30 * PHYS_HZ - 150)
	var quirk_ids: Array = dir.distinct_quirk_speakers(slot)
	var quirk_names: Array = quirk_ids.map(func(q): return String(b.store.first_name(int(q))))
	quirk_names.sort()
	var quirk_barks := barks.filter(func(r: Dictionary) -> bool: return int(r["sid"]) in quirk_ids)
	state["t30"] = {"barks": barks.size(), "quirk_barks": quirk_barks.size(), "quirk_speakers": quirk_names,
		"greeted": bool(dir.slot_summary(slot).get("showcase_greeted", false))}
	if gates:
		_gate("TM03", quirk_barks.size() >= 2 and quirk_ids.size() >= 2,
			"30 s of sim from the door: >= 2 quirk barks", "bark events=%d, from quirk notables=%d, distinct quirk speakers=%s, sim %.1f s" % [
				barks.size(), quirk_barks.size(), str(quirk_names), float(Engine.get_physics_frames() - f0) / PHYS_HZ])

	# ---- TM04: 2 min from the door: the gallows.
	await _physics(90 * PHYS_HZ)
	var cage: Vector3 = sc.vpos(InnT.gibbet_cage())
	# The eye is the inn door's (InnEvening.door_eye(): the threshold, SPAWN_V), as OPENING.md section 4 asks ("the
	# gibbet is visible from the inn door"). Until session P this used b.spawn_at, which was the door when the test was
	# written (12-16, 5.4 m from the cage) but has been the arrival spot inside the room since first-look rounds
	# three/four and ten (ARRIVE_V, 10.1 m): from there the front wall beside the doorway stands in the line, so the
	# check measured the wrong eye, not the gallows. Not loosened: same ray, same collision, same 1.2 m tolerance.
	# The room-eye ray is reported (room_los) as a control: it must keep hitting the front wall.
	var door_eye: Vector3 = sc.door_eye()
	var dark: Dictionary = sc.dark_poi_sightline_status(door_eye)
	var room_los: bool = bool(sc.dark_poi_sightline_status(b.spawn_at + Vector3(0.0, 1.55, 0.0)).get("los_clear", false))
	var nodes_ok: bool = sc.gibbet_remains != null and sc.gibbet_remains.is_inside_tree() and sc.gibbet_remains.is_visible_in_tree() \
		and sc.gallows_hill_vista != null and sc.gallows_hill_vista.is_inside_tree() and sc.gallows_hill_vista.is_visible_in_tree()
	# The player turns round in the doorway toward the gallows: is it inside the camera's frustum and far plane?
	var eye_now := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to := cage - eye_now
	pc.cam_yaw = atan2(-to.x, -to.z)
	pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await _physics(3)
	var cam: Camera3D = pc.cam
	var in_frustum := cam.is_position_in_frustum(cage)
	var hill_in := cam.is_position_in_frustum(sc.gallows_hill_vista.global_position) if sc.gallows_hill_vista != null else false
	var d_cage := cam.global_position.distance_to(cage)
	state["t120"] = {"dark_visible": bool(dark.get("visible", false)), "los": bool(dark.get("los_clear", false)),
		"dist_door_m": float(dark.get("dist_m", 0.0)), "in_frustum": in_frustum, "barks": barks.size()}
	if gates:
		_gate("TM04", nodes_ok and bool(dark.get("visible", false)) and bool(dark.get("los_clear", false)) and in_frustum
			and d_cage < cam.far,
			"2 min from the door: the gallows is present and in view",
			"gibbet+vista in tree and visible=%s, LOS from the door clear=%s (%.1f m; from the arrival spot in the room %s), in frustum=%s (hill %s), %.1f m < far %.0f m, sim %.1f s" % [
				str(nodes_ok), str(dark.get("los_clear", false)), float(dark.get("dist_m", 0.0)), str(room_los), str(in_frustum), str(hill_in), d_cage, cam.far,
				float(Engine.get_physics_frames() - f0) / PHYS_HZ])

	# ---- TM05: MatterSim props within 100 m of the player.
	var props: Dictionary = sc.matter_prop_distances(a.global_position)
	var near: Array = []
	for pid_s: String in ["hearth", "well", "thatch"]:
		if props.has(pid_s) and bool(props[pid_s]["within_100m"]) and int(props[pid_s]["material_cells"]) > 0:
			near.append("%s %.1f m (%d cells)" % [pid_s, float(props[pid_s]["dist_m"]), int(props[pid_s]["material_cells"])])
	state["props"] = near
	if gates:
		_gate("TM05", not near.is_empty(), "a MatterSim prop with live cells within 100 m of the player", ", ".join(near))

	# ---- TM06: the tie partner, Harl, Tobble's purse.
	var partner: RigActor = b.npcs.get(int(op.tie.partner))
	var tie_line := ""
	if partner != null:
		_place_and_look(sc, a, partner.global_position + Vector3(-2.0, 0.1, -0.2), partner.global_position + Vector3(0.0, 1.3, 0.0))
		await _physics(6)
		sc.send(&"dialogue_choice", {"npc": partner.actor_id, "choice": "open"})
		await _physics(6)
		tie_line = _first_line(responses.get(partner.actor_id, {}), "personal_tie")
		sc.send(&"dialogue_choice", {"npc": partner.actor_id, "choice": "farewell"})
		await _physics(3)
		sc.panel.close()
	var harl: RigActor = b.npcs[b.store.person_by_key(&"harl")]
	_place_and_look(sc, a, harl.global_position + Vector3(-1.5, 0.1, -0.2), harl.global_position + Vector3(0.0, 1.2, 0.0))
	await _physics(4)
	sc.send(&"dialogue_choice", {"npc": harl.actor_id, "choice": "open"})
	await _physics(4)
	var hook_line := _first_line(responses.get(harl.actor_id, {}), "hook")
	sc.send(&"dialogue_choice", {"npc": harl.actor_id, "choice": "farewell"})
	await _physics(2)
	sc.panel.close()
	var tobble: RigActor = b.npcs[b.store.person_by_key(&"tobble")]
	_place_and_look(sc, a, tobble.global_position + Vector3(0.6, 0.15, -0.6), tobble.global_position + Vector3(0.0, 0.9, 0.0))
	await _physics(6)
	sc.send(&"take_item", {"from": tobble.actor_id, "item": "purse"})
	await _physics(10)
	var thefts: Array = b.deed_log.filter(func(d): return d.kind_name == "Theft")
	var witnesses: Array = thefts[0].witnesses if not thefts.is_empty() else []
	var summ: Dictionary = dir.slot_summary(slot)
	state["talk"] = {"tie": tie_line, "hook": hook_line, "thefts": thefts.size(), "witnesses": witnesses.size()}
	if gates:
		_gate("TM06", bool(summ.get("tie_line_delivered", false)) and tie_line != "" and hook_line != "" and bool(summ.get("harl_hook_seen", false))
			and not thefts.is_empty() and not witnesses.is_empty() and bool(summ.get("first_deed_done", false)),
			"scripted talk: the tie partner (tie line), Harl (request hook), Tobble's purse (a witnessed Theft)",
			"%s: \"%s\" | Harl: \"%s\" | thefts=%d witnesses=%d" % [String(b.store.first_name(int(op.tie.partner))), tie_line.substr(0, 60),
				hook_line.substr(0, 60), thefts.size(), witnesses.size()])

	# ---- TM07: the next evening, Mags.
	b.rest_until_evening(true)
	await _physics(10)
	var mags: RigActor = b.npcs[b.store.person_by_key(&"mags")]
	var mags_line := ""
	var mags_present: bool = mags.is_present()
	if mags_present:
		_place_and_look(sc, a, mags.global_position + Vector3(0.0, 0.15, -1.4), mags.global_position + Vector3(0.0, 1.0, 0.0))
		await _physics(6)
		for choice: String in ["open", "topic:your_deeds"]:
			sc.send(&"dialogue_choice", {"npc": mags.actor_id, "choice": choice})
			await _physics(6)
			mags_line = _first_line(responses.get(mags.actor_id, {}), "deed")
			if mags_line != "":
				break
		sc.send(&"dialogue_choice", {"npc": mags.actor_id, "choice": "farewell"})
		await _physics(2)
		sc.panel.close()
	state["mags"] = mags_line
	if gates:
		_gate("TM07", mags_line != "", "the next evening Mags has a deed line about the player",
			"present=%s day %d %02d:00: \"%s\"" % [str(mags_present), int(b.store.day_of(b.store.tick)), int(b.store.hour_of(b.store.tick)), mags_line.substr(0, 90)])

	# ---- TM08: Rusk and the arrest flow.
	var rusk: RigActor = b.npcs[b.store.person_by_key(&"rusk")]
	var arrest_choices: Array = []
	var arrest_line := ""
	for _k in 45:
		if b.store.hour_of(b.store.tick) < 22:
			b.advance_minutes(5)
		await _physics(15)
		if rusk.is_present() and rusk.global_position.distance_to(a.global_position) > 2.0 \
				and String(b.store.goals_of(rusk.actor_id).get("goal", "")) == "arrest":
			_place_and_look(sc, a, rusk.global_position + Vector3(0.0, 0.1, -1.5), rusk.global_position + Vector3(0.0, 1.3, 0.0))
			await _physics(4)
		if b.arrest_opened.keys().any(func(k: String) -> bool: return int(k.get_slice(":", 1)) == pid):
			var rr: Dictionary = responses.get(rusk.actor_id, {})
			arrest_line = _first_line(rr, "")
			arrest_choices = (rr.get("menu", []) as Array).map(func(m): return String((m as Dictionary).get("id", "")))
			break
	state["rusk"] = {"choices": arrest_choices, "line": arrest_line}
	state["director"] = dir.state_digest()
	info["director_state"] = dir.export_state_dict()
	state["deeds"] = b.deed_log.map(func(d): return String(d.kind_name))
	state["inn_tick"] = int(b.store.tick)
	if gates:
		_gate("TM08", "arrest:pay" in arrest_choices and "arrest:jail" in arrest_choices and "arrest:resist" in arrest_choices
			and bool(dir.slot_summary(slot).get("arrest_flow_opened", false)),
			"Rusk: the arrest flow opens with pay / jail / resist", "choices=%s \"%s\"" % [str(arrest_choices), arrest_line.substr(0, 70)])
		print("  run A: %.1f s wall, %d bark events in all, %d game minutes inside" % [
			float(Time.get_ticks_msec() - t_run) / 1000.0, barks.size(), int(sc.interior_elapsed_minutes())])
	return await _end_run(launcher, state)


func _end_run(launcher: RealmLauncher, state: Dictionary) -> Dictionary:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(3)
	var h := RngT.hash_variant(state)
	print("  state hash %s: %s" % [h.substr(0, 16), JSON.stringify(state).substr(0, 600)])
	return {"hash": h, "state": state}


static func _first_line(resp: Dictionary, kind: String) -> String:
	for l_v in resp.get("lines", []):
		var l: Dictionary = l_v
		if kind == "" or String(l.get("kind", "")) == kind:
			return String(l.get("text", ""))
	return ""


func _place_and_look(sc: Node, a: RigActor, pos: Vector3, look_target: Vector3) -> void:
	a.global_position = pos
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	sc.bubble.teleported(a)
	var eye := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to := look_target - eye
	sc.pc.cam_yaw = atan2(-to.x, -to.z)
	sc.pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())
