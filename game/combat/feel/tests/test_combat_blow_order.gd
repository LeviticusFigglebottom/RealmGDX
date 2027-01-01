extends SceneTree
## P3 combat-feel round four: the order of a blow (headless, the real Living Valley, real presses):
##   wind-up -> strike -> the blade meets the body -> damage, hit-stop, contact beat (all on that tick) -> follow-through.
##   BO-01  the press is answered at once: the body is winding up on the next physics tick
##   BO-02  light, heavy, riposte and kill, third and first person: no damage before the strike, and none on its first tick
##   BO-03  damage comes inside the strike's active frames, and the hit-stop begins on the same tick
##   BO-04  third person: the edge is in the body (or at its closest pass) when the damage lands
##   BO-05  the pose of the contact is the pose the hit-stop holds
##   BO-06  a swing that is broken off before the steel arrives does no damage
##   BO-07  a barrow skeleton's blow falls with its weapon arm at the end of its strike, and not before
##   BO-08  a bandit's blade is touching the hero in the tick his blow is decided
##   BO-09  a fallen fighter lies a while before he leaves, and the lock stays on the fall for a moment
##   godot --headless --fixed-fps 60 --path game --script res://combat/feel/tests/test_combat_blow_order.gd

var _passed := 0
var _failed := 0
var _lv: LivingValley = null
var _beats: Array = []
var _hits: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, title: String, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, str(detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s -- %s" % [id, title, str(detail)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _stand(p: Vector3, face_to: Vector3) -> void:
	var y := float(_lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	_lv.world.teleport_player(_lv.player_actor, Vector3(p.x, y, p.z))
	_lv.player_actor.velocity = Vector3.ZERO
	_look(face_to)


func _look(face_to: Vector3) -> void:
	var p := _lv.player_actor.global_position
	_lv.player_actor.face_yaw = atan2(face_to.x - p.x, face_to.z - p.z)


## A script error would leave the script without quit(): the wall clock ends it.
func _process(_d: float) -> bool:
	if Time.get_ticks_msec() > 600000:
		printerr("test_combat_blow_order: wall clock limit")
		quit(3)
	return false


## Presses an attack for real and follows it tick by tick.
func _swing(id: String, heavy: bool, break_off := false) -> Dictionary:
	var a := _lv.player_actor
	var out := {"press_to_windup": -1, "strike": -1, "damage": -1, "stop": -1, "contact": -1, "moved_in_stop": 0.0}
	_beats.clear()
	_hits.clear()
	a.command(&"attack_press", {"dir": &"auto"})
	if not heavy:
		a.command(&"attack_release", {})
	var a1 := 0.0
	var held := -1.0
	for i in 110:
		if heavy and i == 20:
			a.command(&"attack_release", {})
		await physics_frame
		var st := a.fsm.state
		if int(out.press_to_windup) < 0 and st == ActionFSM.State.WINDUP:
			out.press_to_windup = i
		if int(out.strike) < 0 and st == ActionFSM.State.ACTIVE:
			out.strike = i
			a1 = float(a.style.clip(a.fsm.clip).active[1])
			if break_off:
				a.fsm.stagger(0.4)
		if int(out.contact) < 0 and _beats.any(func(b: Dictionary) -> bool: return String(b.kind) == "contact"):
			out.contact = i
		if int(out.damage) < 0 and _hits.has(id):
			out.damage = i
			out["clip_t"] = a.fsm.clip_t
			out["a1"] = a1
			out["gap"] = float(_lv.last_melee_swing.get("contact_gap_m", INF))
			held = a.fsm.clip_t
		if int(out.stop) < 0 and a.fsm.hitstop > 0.0:
			out.stop = i
		if held >= 0.0 and a.fsm.hitstop > 0.0:
			out.moved_in_stop = maxf(float(out.moved_in_stop), absf(a.fsm.clip_t - held))
		if i > 12 and st == ActionFSM.State.IDLE:
			break
	return out


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("test_blow_order_%d" % Time.get_ticks_msec())
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.valley_seed = 11
	_lv.autosave_root = tmp.path_join("saves")
	_lv.prefs_dir = tmp.path_join("prefs")
	_lv.enable_autosave = false
	root.add_child(_lv)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and (_lv.player_actor == null or _lv.combat_encounters == null or not _lv._ready_done):
		await process_frame
	await _physics(30)
	_lv.player_ctrl.input_enabled = false
	_lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	_lv.action_select_weapon_slot(1)
	var a := _lv.player_actor
	a.anim_event.connect(func(kind: StringName, info: Dictionary) -> void:
		_beats.append({"kind": kind, "info": info}))
	_lv.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: _hits.append(String(h.target_id)))
	await _physics(4)

	var rows := {}
	for view: StringName in [&"tp", &"fp"]:
		_lv.player_ctrl.set_view(view)
		await _physics(10)
		for kind: String in ["light", "heavy", "riposte", "kill"]:
			var id := "dummy_timber" if kind in ["light", "heavy"] else "bandit_skirmisher"
			var f: Dictionary = _lv.combat_encounters._targets_by_id[id]
			if id != "dummy_timber":
				f["alive"] = true
				f["hp"] = 4.0 if kind == "kill" else float(f["max_hp"])
				f["state"] = "staggered"
				f["stagger_t"] = 30.0
				f["corpse_t"] = -1.0
				f["loot_dropped"] = true
				(f["actor"] as EncounterActor).stand_up(f["pos"], float(f.get("yaw", 0.0)))
			var post: Vector3 = f["pos"]
			_stand(post + Vector3(0.0, 0.0, 1.5), post)
			if _lv.player_ctrl.view == &"fp":
				_lv.player_ctrl.cam_yaw = a.face_yaw + PI
			await _physics(8)
			a.vitals.reset()
			_look(f["pos"])
			rows["%s %s" % [view, kind]] = await _swing(id, kind == "heavy")
			await _physics(30)
	var press_ok := true
	var order_ok := true
	var inside_ok := true
	var edge_ok := true
	var pose_ok := true
	var d1 := {}
	var d2 := {}
	for k: String in rows.keys():
		var r: Dictionary = rows[k]
		press_ok = press_ok and int(r.press_to_windup) in [0, 1]
		order_ok = order_ok and int(r.strike) > 0 and int(r.damage) > int(r.strike)
		inside_ok = inside_ok and float(r.get("clip_t", 9.0)) <= float(r.get("a1", 0.0)) + 0.001 and int(r.stop) == int(r.damage) and int(r.contact) == int(r.damage)
		if k.begins_with("tp"):
			edge_ok = edge_ok and float(r.get("gap", INF)) <= 0.12
			d2[k] = "%.0f cm" % (float(r.get("gap", INF)) * 100.0)
		pose_ok = pose_ok and float(r.moved_in_stop) < 0.0005
		d1[k] = "press %d strike %d damage %d stop %d (+%d ms after the strike began)" % [r.press_to_windup, r.strike, r.damage, r.stop, roundi((int(r.damage) - int(r.strike)) * 1000.0 / 60.0)]
	_gate("BO-01", press_ok, "the wind-up answers the press on the next tick")
	_gate("BO-02", order_ok, "the damage comes after the strike has begun, never on its first tick", d1)
	_gate("BO-03", inside_ok, "damage, contact beat and hit-stop share one tick inside the strike's active frames")
	_gate("BO-04", edge_ok, "third person: the edge has met the body when the damage lands (gap; negative is inside)", d2)
	_gate("BO-05", pose_ok, "the hit-stop holds the contact pose")

	_lv.player_ctrl.set_view(&"tp")
	var tp: Vector3 = _lv.combat_encounters.get_target_status("dummy_timber")["pos"]
	_stand(tp + Vector3(0, 0, 1.5), tp)
	await _physics(8)
	var off := await _swing("dummy_timber", false, true)
	_gate("BO-06", int(off.strike) > 0 and int(off.damage) < 0, "a strike broken off before the steel arrives does nothing", off)

	# ---- a bandit's blow: his blade is on the hero in the tick it is decided
	var sks: Dictionary = _lv.combat_encounters._targets_by_id["bandit_skirmisher"]
	sks["hp"] = float(sks["max_hp"])
	sks["alive"] = true
	sks["corpse_t"] = -1.0
	sks["state"] = "chase"
	sks["stagger_t"] = 0.0
	(sks["actor"] as EncounterActor).stand_up(sks["pos"], float(sks.get("yaw", 0.0)))
	var gaps: Array = []
	_lv.combat_encounters.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		var f: Dictionary = _lv.combat_encounters._targets_by_id.get(String(ev.get("attacker_id", "")), {})
		var ea := f.get("actor", null) as EncounterActor
		if ea == null or String(ev.get("result", "")) in ["missed", "dodged"] or bool(f.get("ranged", false)) or StringName(ea.spec.get("seg", &"")) != &"":
			return
		var d := INF
		for hb: Hurtbox in a._hurt_areas():
			d = minf(d, float(RigActor._seg_hb_dist(ea.weapon_segment(), hb)[0]))
		gaps.append(snappedf(d, 0.01)))
	_stand((sks["pos"] as Vector3) + Vector3(0.0, 0.0, 2.0), sks["pos"])
	for i in 1500:
		await physics_frame
		a.vitals.reset()
		if gaps.size() >= 3:
			break
	_gate("BO-08", gaps.size() >= 3 and float(gaps.max()) <= 0.15, "a bandit's blade is on the hero when his blow is decided (m)", gaps)

	# ---- a kill has an ending: the body falls, lies by its loot, then leaves; the locked view stays on the fall
	var body := sks["actor"] as EncounterActor
	var targeter := LockOnTargeter.new(0)
	var tgt_rows := func(_slot: int) -> Array:
		return _lv.combat_encounters.get_lock_on_candidates(0).filter(func(r: Dictionary) -> bool: return String(r.id) == "bandit_skirmisher")
	targeter.add_provider(tgt_rows)
	for r: Dictionary in tgt_rows.call(0):
		targeter._set_target(r)
	_lv.combat_encounters._apply_damage_to_target(sks, {"raw_damage": 9999.0, "source": "melee", "hit_dir": Vector3.FORWARD, "hit_pos": sks["pos"]})
	targeter.update(0.3, null, a.global_position, a.global_position, null, [] as Array[RID])
	var lingers := targeter.has_target()
	targeter.update(0.3, null, a.global_position, a.global_position, null, [] as Array[RID])
	targeter.update(0.3, null, a.global_position, a.global_position, null, [] as Array[RID])
	var lets_go := not targeter.has_target()
	var seen_s := 0.0
	var low := 0.0
	for i in 1000:
		_lv.combat_encounters._tick_corpse(sks, 0.05)
		if body.visible:
			seen_s += 0.05
			if float(sks["corpse_t"]) > 3.0:
				low = minf(low, body.global_position.y - (sks["pos"] as Vector3).y)
	_gate("BO-09", lingers and lets_go and seen_s > 25.0 and not body.visible and low > -0.3 and body.dead,
		"a fallen fighter lies where he fell, then leaves; the lock lingers on the fall and lets go", {"seen_s": seen_s, "lingers": lingers, "lets_go": lets_go, "low": low})

	# ---- the barrow
	await _physics(30)
	_lv.action_toggle_dungeon()
	await _physics(60)
	var best: DungeonBestiary = _lv.world.dungeon_bestiary
	var sk: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if sk.is_empty() and String(rec.species) == "skeleton":
			sk = rec
		else:
			rec.hold_t = 1e9
	var sp := best.cell_to_world(sk.cell)
	sk.hold_t = 0.0
	var stand := Vector3i(-1, 0, 0)
	for k in 16:
		if stand.x < 0:
			stand = best._stand_at(Vector3(sk.cell) + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * 22.0)
	_lv.world.teleport_player(a, best.cell_to_world(Vector3(stand)) + Vector3(0.0, 0.05, 0.0))
	await _physics(4)
	a.face_yaw = atan2(sp.x - a.global_position.x, sp.z - a.global_position.z)
	# (he stands in the king's hall: the king rises, and those of his hall stand back, reeling without end, until he calls
	# them or one of them is struck (DbBossLive._provoked). This one comes as one that was struck; the king is parked above.)
	sk.erase("db_held")
	sk.reel_t = 0.0
	var blows: Array = []
	best.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		if String(ev.attacker_id) == String(sk.id):
			blows.append([float(sk.hold_t), String(ev.result)]))
	var early := 0
	for i in 900:
		await process_frame
		a.vitals.reset()
		# (headless the barrow draws nothing, so the test poses the body as _sync_visuals would)
		OccupantBody.pose(sk, best.cell_to_world(sk.cell), 1.0 / 60.0, best.sim_time, best._cur_windup(sk), best._quarry_gap(sk), 45.0)
		if not blows.is_empty():
			break
		if float(sk.hold_t) > OccupantBody.STRIKE_S and float((sk.body as Dictionary).arm) > 0.3:
			early += 1
	var hit_arm := float((OccupantBody.ARM["skeleton"] as Dictionary).hit)
	var drawn := float((sk.body as Dictionary).arm)
	_gate("BO-07", not blows.is_empty() and float(blows[0][0]) <= 0.0 and drawn > hit_arm - 0.5 and early == 0,
		"the skeleton's blow falls as its arm comes down", {"blow": blows, "arm_after": drawn, "awake": sk.awake, "state": sk.ai.state, "m": snappedf(a.global_position.distance_to(best.cell_to_world(sk.cell)), 0.01)})
	print("test_combat_blow_order: %d passed, %d failed" % [_passed, _failed])
	_lv.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)
