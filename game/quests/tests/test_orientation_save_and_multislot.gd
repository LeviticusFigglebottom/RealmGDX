extends SceneTree
## G-32 Onboarding & "The Road In" State-Machine Hardening:
##   OS01  Every-step Format-3 RLMSAVE save -> reload -> continue across ALL 8 steps (arrival..barrow)
##   OS02  3-slot MULTIPLAYER_READY independence (slot 0 active mid-line, slot 1 skipped, slot 2 offered)
##         across Format-3 RLMSAVE round-trip (zero cross-slot leakage in purse, journal, pins, horse grants)
##   OS03  Skip-and-reload idempotency across all 4 flavours (blade/bow/staff/hybrid): never double-grants
##         coin (75 cp) or horse after reload
##   OS04  G-40 BalanceTelemetryLog first-10-minute pacing integration + 0 orphan node leaks
##
##   godot --headless --path game --script res://quests/tests/test_orientation_save_and_multislot.gd

const U := preload("res://people/tests/t_util.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

const STEP_TRIGGERS := [
	{"step": "arrival", "ops": [["rec", "at_flagon", 1]]},
	{"step": "welcome", "ops": [["rec", "welcomed", 1]]},
	{"step": "rest", "ops": [["rec", "rested", 1], ["fact", "morning", 1]]},
	{"step": "errand", "ops": [["rec", "bought", 1], ["rec", "board_read", 1]]},
	{"step": "yard", "ops": [["rec", "guard", 2], ["rec", "parry", 2], ["rec", "light", 1], ["rec", "heavy", 1], ["rec", "bow", 3], ["rec", "spell", 3]]},
	{"step": "road", "ops": [["fact", "crag_clear", 1]]},
	{"step": "stable", "ops": [["fact", "horse", 1]]},
	{"step": "barrow", "ops": [["rec", "barrow_reached", 1]]},
]

var _horse_grants: Array[int] = []


func _grant_horse(slot: int) -> bool:
	_horse_grants.append(slot)
	return true


func _boot(slots: Array = [0], seed_val: int = 3201) -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"seed": seed_val, "player_slots": slots, "jump_in_year": 1, "threads": 2, "config_overrides": {"world.size": "small"}})
	return s if bool(b.get("ok", false)) else null


func _apply_ops(l: OrientationLine, slot: int, ops: Array) -> void:
	for op: Array in ops:
		var kind := String(op[0])
		var key := String(op[1])
		var n := int(op[2])
		for _i in n:
			if kind == "fact":
				l.set_fact(slot, key, 1)
			else:
				l.record(slot, key)


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if fn != "." and fn != "..":
			DirAccess.remove_absolute(dir_path.path_join(fn))
		fn = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(dir_path)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var u = U.new("orientation_save_and_multislot")
	var tmp := OS.get_user_data_dir().path_join("orientation_save_multislot_test")
	_cleanup_dir(tmp)
	DirAccess.make_dir_recursive_absolute(tmp)

	# ------------------------------------------------------------------ OS01: Every-step RLMSAVE save -> reload -> continue
	_horse_grants.clear()
	var vs := _boot([0], 3201)
	u.check(vs != null, "OS01 boot ValleySession cleanly")
	if vs == null:
		quit(u.finish())
		return
	var line := LineT.of(vs)
	line.grant_horse = Callable(self, &"_grant_horse")
	vs.purse.reconcile(0)
	var coin_start := vs.purse.coin(0)
	u.check(line.offer(0, "blade") and line.begin(0), "OS01 offer & begin blade orientation")

	var all_8_steps_ok := true
	var step_details: Array[String] = []
	for idx in STEP_TRIGGERS.size():
		var spec: Dictionary = STEP_TRIGGERS[idx]
		var expected_step := String(spec["step"])
		if line.current_step_id(0) != expected_step:
			all_8_steps_ok = false
			step_details.append("pre_step_%d_got=%s_want=%s" % [idx, line.current_step_id(0), expected_step])
			break
		var before_json := JSON.stringify(line.to_dict(0))
		var before_coin := vs.purse.coin(0)
		var save_p := tmp.path_join("step_%d_%s.rlmsav" % [idx, expected_step])
		var sv := vs.save_valley(save_p, {}, {"label": "os01_%s" % expected_step})
		var val := SaveGame.validate_file(save_p)
		if not bool(sv.get("ok", false)) or not bool(val.get("ok", false)):
			all_8_steps_ok = false
			step_details.append("save_fail_%s" % expected_step)
			break

		var vs_next := ValleySession.new()
		var ld := vs_next.load_valley(save_p)
		if not bool(ld.get("ok", false)):
			all_8_steps_ok = false
			step_details.append("load_fail_%s" % expected_step)
			vs_next.release()
			break
		var line_next := LineT.of(vs_next)
		line_next.grant_horse = Callable(self, &"_grant_horse")
		var after_json := JSON.stringify(line_next.to_dict(0))
		var q_ent := vs_next.quest_log.get_entry(0, LineT.QUEST_PREFIX + expected_step)
		vs_next.purse.reconcile(0)
		if before_json != after_json or line_next.current_step_id(0) != expected_step \
				or String(q_ent.get("status", "")) != "active" or vs_next.purse.coin(0) != before_coin:
			all_8_steps_ok = false
			step_details.append("mismatch_%s" % expected_step)
			vs_next.release()
			break

		# Advance this step on the RELOADED session to prove forward progress never wedges!
		_apply_ops(line_next, 0, spec["ops"] as Array)
		vs.release()
		vs = vs_next
		line = line_next

	vs.purse.reconcile(0)
	u.check(all_8_steps_ok, "OS01 all 8 steps survive Format-3 RLMSAVE save -> fresh reload -> advance", step_details)
	u.check(line.status(0) == LineT.ST_COMPLETE and vs.purse.coin(0) - coin_start == 75,
		"OS01 chained 8-reload walkthrough reaches ST_COMPLETE with exact +75 cp reward", [line.status(0), vs.purse.coin(0) - coin_start])
	vs.release()

	# ------------------------------------------------------------------ OS02: 3-Slot MULTIPLAYER_READY Independence
	_horse_grants.clear()
	var ms := _boot([0, 1, 2], 3202)
	u.check(ms != null, "OS02 boot 3-slot ValleySession [0, 1, 2]")
	var ml := LineT.of(ms)
	ml.grant_horse = Callable(self, &"_grant_horse")
	for s in 3:
		ms.purse.adopt(s)
		ms.purse.reconcile(s)
	var base_c0 := ms.purse.coin(0)
	var base_c1 := ms.purse.coin(1)
	var base_c2 := ms.purse.coin(2)

	ml.offer(0, "blade")
	ml.begin(0)
	ml.offer(1, "bow")
	ml.offer(2, "staff")

	# Slot 0 advances through arrival + welcome + rest + errand -> sits on 'yard' (+10 cp)
	for k in 4:
		_apply_ops(ml, 0, STEP_TRIGGERS[k]["ops"] as Array)
	# Slot 1 skips immediately -> gets full skip rewards (+75 cp) and horse grant
	var skip1_ok := ml.skip(1)
	# Slot 2 stays untouched with offer_pending(2) == true on 'arrival'
	for s in 3:
		ms.purse.reconcile(s)

	u.check(skip1_ok and ml.current_step_id(0) == "yard" and ml.status(1) == LineT.ST_SKIPPED and ml.offer_pending(2) and ml.current_step_id(2) == "arrival",
		"OS02 3 slots hold distinct states simultaneously (s0=yard, s1=skipped, s2=offer_pending@arrival)",
		[ml.current_step_id(0), ml.status(1), ml.offer_pending(2), ml.current_step_id(2)])
	u.check(_horse_grants == [1] and ms.purse.coin(0) - base_c0 == 10 and ms.purse.coin(1) - base_c1 == 75 and ms.purse.coin(2) == base_c2,
		"OS02 rewards & horse grants strictly isolated per slot (s0=+10, s1=+75+horse, s2=+0)",
		[_horse_grants, ms.purse.coin(0) - base_c0, ms.purse.coin(1) - base_c1, ms.purse.coin(2) - base_c2])

	var mp_path := tmp.path_join("multi_slot_3p.rlmsav")
	var mp_snap0 := JSON.stringify(ml.to_dict(0))
	var mp_snap1 := JSON.stringify(ml.to_dict(1))
	var mp_snap2 := JSON.stringify(ml.to_dict(2))
	var mp_sv := ms.save_valley(mp_path, {}, {"label": "os02_3p"})
	var ms2 := ValleySession.new()
	var mp_ld := ms2.load_valley(mp_path)
	var ml2 := LineT.of(ms2)
	ml2.grant_horse = Callable(self, &"_grant_horse")
	for s in 3:
		ms2.purse.reconcile(s)
	u.check(bool(mp_sv.get("ok", false)) and bool(mp_ld.get("ok", false))
		and JSON.stringify(ml2.to_dict(0)) == mp_snap0
		and JSON.stringify(ml2.to_dict(1)) == mp_snap1
		and JSON.stringify(ml2.to_dict(2)) == mp_snap2
		and ms2.purse.coin(0) - base_c0 == 10
		and ms2.purse.coin(1) - base_c1 == 75
		and ms2.purse.coin(2) == base_c2,
		"OS02 3-slot RLMSAVE round-trip preserves every slot's exact orientation state & purse")
	ms.release()
	ms2.release()

	# ------------------------------------------------------------------ OS03: Skip-and-reload idempotency across all 4 flavours
	var flavours_ok := true
	var flav_err: Array[String] = []
	for flav: String in LineT.FLAVOURS:
		_horse_grants.clear()
		var fs := _boot([0], 3210 + LineT.FLAVOURS.find(flav))
		var fl := LineT.of(fs)
		fl.grant_horse = Callable(self, &"_grant_horse")
		fs.purse.reconcile(0)
		var fc0 := fs.purse.coin(0)
		fl.offer(0, flav)
		fl.begin(0)
		_apply_ops(fl, 0, STEP_TRIGGERS[0]["ops"] as Array) # complete arrival
		var sk1 := fl.skip(0)
		var fpath := tmp.path_join("skip_%s.rlmsav" % flav)
		fs.save_valley(fpath, {}, {"label": "os03_%s" % flav})
		var fs2 := ValleySession.new()
		fs2.load_valley(fpath)
		var fl2 := LineT.of(fs2)
		fl2.grant_horse = Callable(self, &"_grant_horse")
		var sk2 := fl2.skip(0) # MUST return false and NOT double-grant coin/horse!
		fs2.purse.reconcile(0)
		if not sk1 or sk2 or fs2.purse.coin(0) - fc0 != 75 or _horse_grants != [0]:
			flavours_ok = false
			flav_err.append("%s:sk1=%s,sk2=%s,dcoin=%d,horses=%s" % [flav, str(sk1), str(sk2), fs2.purse.coin(0) - fc0, str(_horse_grants)])
		fs.release()
		fs2.release()
	u.check(flavours_ok, "OS03 skip -> RLMSAVE reload -> re-skip is strictly idempotent across all 4 flavours", flav_err)

	# ------------------------------------------------------------------ OS04: G-40 Pacing Telemetry + Zero Orphans
	var tel := BalanceTelemetryLog.new(true, 3201, "old_empire")
	tel.record_session_tick(0, 120)
	tel.record_deed_consequence(0, 420, "deliver_grain", "market_price_drop")
	tel.record_session_tick(1, 120)
	var sum0 := tel.slot_summary(0)
	var sum1 := tel.slot_summary(1)
	var t0_conseq := int(sum0.get("first_deed_consequence_s", -1))
	var t1_conseq := int(sum1.get("first_deed_consequence_s", -1))
	u.check(t0_conseq == 420 and t0_conseq <= 1800 and t1_conseq == -1,
		"OS04 G-40 onboarding pacing telemetry verifies <=1800s first-consequence gate per slot", [t0_conseq, t1_conseq])

	_cleanup_dir(tmp)
	await process_frame
	var orphan_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	u.check(orphan_end == orphan_base, "OS04 zero orphan nodes leaked across all orientation sessions", [orphan_base, orphan_end])
	quit(u.finish())
