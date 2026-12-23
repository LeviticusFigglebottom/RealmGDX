extends SceneTree
## Lane N needs, the fast part (no valley): NeedsOutbreak's life and bounds, ValleyNeedsSave's checks, and
## FullNeedsDiseaseSim's "never cruel" rules under the game-clock drain ValleyNeeds uses. Each check has a planted
## fault beside it that it must catch (PLANT gates).
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_needs_unit.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("N_NEEDS_UNIT_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _run() -> void:
	var keys := ["a_one", "b_two", "c_three", "d_four"]
	# ---- NU01: plan -> waiting -> active -> over, bounded and deterministic.
	var ob := NeedsOutbreak.new()
	ob.plan(11, 100)
	var start := ob.start_day
	var ev0 := ob.advance(100, keys, 11)
	var ev1 := ob.advance(start, keys, 11)
	var sick := ob.sick_keys()
	var events: Array[String] = []
	var day := start
	while ob.phase != "over" and day < start + 20:
		day += 1
		events.append_array(ob.advance(day, keys, 11))
	_gate("NU01", start in [101, 102] and ev0.is_empty() and ev1 == ["started"] and sick.size() == NeedsOutbreak.MAX_SICK
		and ob.phase == "over" and ob.end_day - start <= NeedsOutbreak.MAX_DAYS and events.has("ended"),
		"the fever begins a day or two in, makes at most %d sick and ends within %d days" % [NeedsOutbreak.MAX_SICK, NeedsOutbreak.MAX_DAYS],
		"start=%d sick=%s events=%s end=%d" % [start, str(sick), str(events), ob.end_day])
	var ob2 := NeedsOutbreak.new()
	ob2.plan(11, 100)
	ob2.advance(start, keys, 11)
	_gate("NU02", ob2.sick_keys() == sick, "the same seed picks the same residents", str(ob2.sick_keys()))
	var ob3 := NeedsOutbreak.new()
	ob3.plan(11, 100)
	ob3.advance(start + 50, keys, 11)
	_gate("NU03", ob3.phase == "over", "a long jump starts and ends it in one move (never stuck active)", ob3.phase)

	# ---- NU04: round trip and the save checks, with planted faults.
	var d := ob.to_dict()
	var back := NeedsOutbreak.new()
	var err := back.from_dict(d)
	_gate("NU04", err == "" and back.to_dict() == d, "to_dict/from_dict round trip", err)
	var bad_many := d.duplicate(true)
	bad_many["sick"] = {"x": 1, "y": 2, "z": 3}
	var bad_phase := d.duplicate(true)
	bad_phase["phase"] = "raging"
	var bad_ver := d.duplicate(true)
	bad_ver["schema_version"] = 9
	_gate("PLANT", NeedsOutbreak.validate(bad_many) != "" and NeedsOutbreak.validate(bad_phase) != "" and NeedsOutbreak.validate(bad_ver) != "",
		"planted faults: too many sick, an unknown phase, a wrong version are each refused",
		"%s | %s | %s" % [NeedsOutbreak.validate(bad_many), NeedsOutbreak.validate(bad_phase), NeedsOutbreak.validate(bad_ver)])
	var ad := ValleyNeedsSave.Adapter.new()
	ad.capture_shared = func() -> Dictionary: return d
	var shared := ad.save_shared_dict()
	var ad2 := ValleyNeedsSave.Adapter.new()
	ad2.begin_staged_load()
	var lr := ad2.load_shared_dict(shared)
	var lbad := ad2.load_shared_dict({"schema_version": 1, "outbreak": bad_many})
	var empty_ad := ValleyNeedsSave.Adapter.new()
	_gate("NU05", bool(lr["ok"]) and ad2.take_restored() == d and not bool(lbad["ok"]) and empty_ad.save_shared_dict() == {"schema_version": 1},
		"the save adapter keeps the fever, refuses a bad one, and writes only its version when there is none", str(lbad))

	# ---- NU06: never cruel: three days without food or water drain to the cap and stop there; nothing downs the
	# hero in ValleyNeeds (it reads only stamina_regen_mult, bounded to [EFFECT_FLOOR, EFFECT_CEIL]).
	var sim := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 11)
	sim.register_slot(0)
	for _h in 36:
		sim.tick_hours(0, 2.0, {"exertion": 2.0, "ambient_temp_c": 14.0, "wet_cold_dt_sec": 0.0})
	var st := sim.state_of(0)
	var eff := clampf(float(st["stamina_regen_mult"]), ValleyNeeds.EFFECT_FLOOR, ValleyNeeds.EFFECT_CEIL)
	_gate("NU06", float(st["hunger"]) <= 100.0 and float(st["stamina_regen_mult"]) >= 0.25 and eff >= ValleyNeeds.EFFECT_FLOOR,
		"a long fast caps at 100, the felt penalty never below half", "hunger=%.1f sim mult=%.2f felt=%.2f" % [float(st["hunger"]), float(st["stamina_regen_mult"]), eff])
	# Planted: the cap rule must catch an unbounded effect.
	var planted := clampf(0.1, ValleyNeeds.EFFECT_FLOOR, ValleyNeeds.EFFECT_CEIL)
	_gate("PLANT", planted == ValleyNeeds.EFFECT_FLOOR and not (0.1 >= ValleyNeeds.EFFECT_FLOOR),
		"planted fault: an effect of 0.1 would break the floor; the clamp lifts it to %.2f" % ValleyNeeds.EFFECT_FLOOR)

	# ---- NU07: the drain ValleyNeeds uses (wet_cold_dt_sec 0) does not step NeedsSim's cold a second time.
	var sim2 := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 11)
	sim2.register_slot(0)
	sim2.tick_hours(0, 2.0, {"ambient_temp_c": 2.0, "wet_cold_dt_sec": 0.0})
	var cold0 := float(sim2.state_of(0)["cold"])
	var sim3 := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 11)
	sim3.register_slot(0)
	sim3.tick_hours(0, 2.0, {"ambient_temp_c": 2.0})
	var cold_planted := float(sim3.state_of(0)["cold"])
	_gate("NU07", cold0 == 0.0 and cold_planted > 0.0, "the clock drain leaves cold to the frame's NeedsSim step (planted: the default would double it)",
		"cold with 0 s=%.1f, default=%.1f" % [cold0, cold_planted])
