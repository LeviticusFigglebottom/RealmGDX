extends SceneTree
## The first line in saves (G-32):
##   OS01  a real save and load at each of its eight steps, going on in the loaded session to the end (+60 coppers and 40 for the crag, once)
##   OS02  three players at three places of the line in one save, nothing of one in another
##   OS03  let go, saved, read: nothing is paid, and he may still say yes
##   OS04  BalanceTelemetryLog first-10-minute pacing and 0 orphan nodes
##
##   godot --headless --path game --script res://quests/tests/test_orientation_save_and_multislot.gd

const U := preload("res://people/tests/t_util.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

## The step he stands at, and the fact that takes him off it.
const STEP_TRIGGERS := [
	{"step": "flagon", "facts": ["at_flagon", "spoke"]},
	{"step": "ask", "facts": ["heard", "yes"]},
	{"step": "aldric", "facts": ["aldric"]},
	{"step": "crag", "facts": ["gorm", "crag"]},
	{"step": "wagon", "facts": ["tally"]},
	{"step": "barrow", "facts": ["met"]},
	{"step": "clear", "facts": ["sent"]},
	{"step": "home", "facts": ["home"]},
]


func _boot(slots: Array = [0], seed_val: int = 3201) -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"seed": seed_val, "player_slots": slots, "jump_in_year": 1, "threads": 2, "config_overrides": {"world.size": "small"}})
	return s if bool(b.get("ok", false)) else null


func _apply_ops(l: OrientationLine, slot: int, names: Array) -> void:
	for n: String in names:
		l.set_fact(slot, n)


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
	var vs := _boot([0], 3201)
	u.check(vs != null, "OS01 boot ValleySession cleanly")
	if vs == null:
		quit(u.finish())
		return
	var line := LineT.of(vs)
	vs.purse.reconcile(0)
	var coin_start := vs.purse.coin(0)
	u.check(line.offer(0, "blade") and line.begin(0), "OS01 the line is offered and begun")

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
		var after_json := JSON.stringify(line_next.to_dict(0))
		var q_ent := vs_next.quest_log.get_entry(0, line_next.entry_id(0))
		vs_next.purse.reconcile(0)
		if before_json != after_json or line_next.current_step_id(0) != expected_step \
				or String(q_ent.get("status", "")) != "active" or vs_next.purse.coin(0) != before_coin:
			all_8_steps_ok = false
			step_details.append("mismatch_%s" % expected_step)
			vs_next.release()
			break

		# Advance this step on the RELOADED session to prove forward progress never wedges!
		_apply_ops(line_next, 0, spec["facts"] as Array)
		vs.release()
		vs = vs_next
		line = line_next

	vs.purse.reconcile(0)
	u.check(all_8_steps_ok, "OS01 all 8 steps survive Format-3 RLMSAVE save -> fresh reload -> advance", step_details)
	u.check(line.status(0) == LineT.ST_COMPLETE and vs.purse.coin(0) - coin_start == 100,
		"OS01 chained 8-reload walkthrough reaches ST_COMPLETE with exact +100 cp reward", [line.status(0), vs.purse.coin(0) - coin_start])
	vs.release()

	# ------------------------------------------------------------------ OS02: 3-Slot MULTIPLAYER_READY Independence
	var ms := _boot([0, 1, 2], 3202)
	u.check(ms != null, "OS02 boot 3-slot ValleySession [0, 1, 2]")
	var ml := LineT.of(ms)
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

	# Slot 0 has said yes and seen Ser Aldric; slot 1 brings the boy home; slot 2 is offered and nothing more
	for k in 3:
		_apply_ops(ml, 0, STEP_TRIGGERS[k]["facts"] as Array)
	for k in 8:
		_apply_ops(ml, 1, STEP_TRIGGERS[k]["facts"] as Array)
	for s in 3:
		ms.purse.reconcile(s)

	u.check(ml.current_step_id(0) == "crag" and ml.status(1) == LineT.ST_COMPLETE and ml.offer_pending(2) and ml.current_step_id(2) == "flagon",
		"OS02 3 slots stand at three places at once", [ml.current_step_id(0), ml.status(1), ml.offer_pending(2), ml.current_step_id(2)])
	u.check(ms.purse.coin(0) == base_c0 and ms.purse.coin(1) - base_c1 == 100 and ms.purse.coin(2) == base_c2, "OS02 only the one who brought him home is paid",
		[ms.purse.coin(0) - base_c0, ms.purse.coin(1) - base_c1, ms.purse.coin(2) - base_c2])

	var mp_path := tmp.path_join("multi_slot_3p.rlmsav")
	var mp_snap0 := JSON.stringify(ml.to_dict(0))
	var mp_snap1 := JSON.stringify(ml.to_dict(1))
	var mp_snap2 := JSON.stringify(ml.to_dict(2))
	var mp_sv := ms.save_valley(mp_path, {}, {"label": "os02_3p"})
	var ms2 := ValleySession.new()
	var mp_ld := ms2.load_valley(mp_path)
	var ml2 := LineT.of(ms2)
	for s in 3:
		ms2.purse.reconcile(s)
	u.check(bool(mp_sv.get("ok", false)) and bool(mp_ld.get("ok", false))
		and JSON.stringify(ml2.to_dict(0)) == mp_snap0
		and JSON.stringify(ml2.to_dict(1)) == mp_snap1
		and JSON.stringify(ml2.to_dict(2)) == mp_snap2
		and ms2.purse.coin(0) == base_c0
		and ms2.purse.coin(1) - base_c1 == 100
		and ms2.purse.coin(2) == base_c2,
		"OS02 3-slot RLMSAVE round-trip preserves every slot's exact orientation state & purse")
	ms.release()
	ms2.release()

	# ------------------------------------------------------------------ OS03: let go, saved and read: once, and nothing is paid
	var err: Array = []
	for flav: String in LineT.FLAVOURS:
		var fs := _boot([0], 3210 + LineT.FLAVOURS.find(flav))
		var fl := LineT.of(fs)
		fs.purse.reconcile(0)
		var fc0 := fs.purse.coin(0)
		fl.offer(0, flav)
		fl.begin(0)
		_apply_ops(fl, 0, ["spoke", "heard", "yes"])
		var one := fl.let_go(0)
		var fpath := tmp.path_join("let_go_%s.rlmsav" % flav)
		fs.save_valley(fpath, {}, {"label": "os03_%s" % flav})
		var fs2 := ValleySession.new()
		fs2.load_valley(fpath)
		var fl2 := LineT.of(fs2)
		var two := fl2.let_go(0)
		fs2.purse.reconcile(0)
		if not one or two or fs2.purse.coin(0) != fc0 or fl2.status(0) != LineT.ST_WAITING or not fl2.set_fact(0, "yes") or fl2.current_step_id(0) != "aldric":
			err.append([flav, one, two, fs2.purse.coin(0) - fc0, fl2.status(0)])
		fs.release()
		fs2.release()
	u.check(err.is_empty(), "OS03 let go, saved and read again: once, unpaid, and he may still say yes", err)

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
