extends "res://tests/slice_ws2/test_first_ten_minutes.gd"
## TM09 under forced adversarial timing (docs/slice/tm09/README.md). The same first ten minutes from New Journey
## as test_first_ten_minutes.gd, twice in one process: run A as the machine gives it, run B with the inn room's
## background collision workers slowed hard and unevenly (CollisionStream.test_delay_ms / test_delay_uneven), so
## they finish late and out of order, as on a loaded or memory-starved machine, and the main thread stalled on
## every idle frame across the door. The sim must not notice.
##   TS01  the stress bites: in run B the workers were behind the stream's schedule (chunks due before done)
##   TS02  the people hold lets go on the same sim frame in both runs (the room's collision, frame by frame,
##         does not depend on when the workers finish)
##   TS03  the two runs give the same state hash (TM09 under stress)
##   TS04  run B also stalls the main thread on every idle frame across the door (the engine then runs several
##         physics steps per idle frame): the test's first input still lands on the same inn sim frame
##
##   godot --headless --path game --script res://tests/slice_ws2/test_first_ten_minutes_stress.gd

const StreamT := preload("res://actors/player/collision_stream.gd")
const STRESS_DELAY_MS := 150         # per background chunk, x1..x5 by chunk (0.15-0.75 s each, ~23 chunks)
const STALL_MS := 120                # main-thread stall per idle frame across the door (several physics steps each)


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- SLICE WS2 THE FIRST TEN MINUTES, STRESS (TM09 under adversarial streaming)")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("slice_ws2_ftm_stress_tmp_%d" % OS.get_process_id())
	DoorTest._rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	StreamT.test_delay_ms = 0
	StreamT.test_delay_uneven = false
	var ra: Dictionary = await _one_run("a", false)
	StreamT.test_delay_ms = STRESS_DELAY_MS
	StreamT.test_delay_uneven = true
	stall_ms = STALL_MS
	var rb: Dictionary = await _one_run("b", false)
	StreamT.test_delay_ms = 0
	StreamT.test_delay_uneven = false
	stall_ms = 0
	var ia: Dictionary = run_info.get("a", {})
	var ib: Dictionary = run_info.get("b", {})
	_gate("TS01", int(ib.get("late", 0)) > 0,
		"the stress bites: run B's collision workers fell behind the stream's schedule",
		"chunks due before a worker had them: A=%d B=%d" % [int(ia.get("late", -1)), int(ib.get("late", -1))])
	_gate("TS02", int(ia.get("released", -1)) >= 0 and int(ia.get("released", -1)) == int(ib.get("released", -2)),
		"the people hold lets go on the same sim frame in both runs",
		"host frame A=%d B=%d (main-thread builds A=%d B=%d)" % [int(ia.get("released", -1)), int(ib.get("released", -1)),
			int(ia.get("lockstep_builds", -1)), int(ib.get("lockstep_builds", -1))])
	_gate("TS04", int(ia.get("start", -1)) >= 0 and int(ia.get("start", -1)) == int(ib.get("start", -2)),
		"the first ten minutes start on the same inn sim frame in both runs",
		"host frame A=%d B=%d (inn seen on A=%d B=%d)" % [int(ia.get("start", -1)), int(ib.get("start", -1)),
			int(ia.get("seen", -1)), int(ib.get("seen", -1))])
	var ha := String(ra.get("hash", "a"))
	var hb := String(rb.get("hash", "b"))
	_gate("TS03", ha == hb and ha.length() == 64, "the two runs (B under adversarial streaming) give the same state hash",
		"A=%s B=%s" % [ha.substr(0, 16), hb.substr(0, 16)])
	if ha != hb:
		for k: String in (ra.get("state", {}) as Dictionary).keys():
			if JSON.stringify(ra["state"][k]) != JSON.stringify((rb.get("state", {}) as Dictionary).get(k)):
				printerr("  differs: %s A=%s B=%s" % [k, JSON.stringify(ra["state"][k]).substr(0, 300), JSON.stringify((rb.get("state", {}) as Dictionary).get(k)).substr(0, 300)])
		_print_director_diff(ia, ib)
	DoorTest._rm_tree(_tmp_root)
	print("==========================================================================")
	print("SLICE_WS2_FIRST_TEN_MINUTES_STRESS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	for f: String in _failures:
		printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
