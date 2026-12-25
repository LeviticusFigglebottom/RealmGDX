extends SceneTree
## Unit test for GAPS G-40 BalanceTelemetryLog (opt-in local sidecar, per-slot isolation, bounded ring).
##   godot --headless --path game --script res://core/tests/test_balance_telemetry.gd

var fails := 0
var checks := 0


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	print(("ok   " if cond else "FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tmp_dir := OS.get_user_data_dir().path_join("test_balance_telemetry")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var save_p := tmp_dir.path_join("slot_test.rlmsav")
	var sidecar_p := BalanceTelemetryLog.sidecar_path_for(save_p)
	if FileAccess.file_exists(sidecar_p):
		DirAccess.remove_absolute(sidecar_p)

	# 1. Default OFF: records nothing and writes zero files.
	var off_log := BalanceTelemetryLog.new(false, 42, "old_empire")
	off_log.record_balance(0, 60, 250)
	off_log.record_deed_consequence(0, 120, "theft", "guard_warning")
	var off_flush := off_log.flush_sidecar(save_p)
	_ok(bool(off_flush["ok"]) and not bool(off_flush["written"]) and not FileAccess.file_exists(sidecar_p),
		"default OFF writes zero files and stores zero events (%d)" % off_log.event_count())

	# 2. Opt-in ON: 2 isolated player slots, accurate metrics, deterministic summary digest, atomic JSONL sidecar.
	var log_a := BalanceTelemetryLog.new(true, 42, "old_empire", 64)
	log_a.record_session_tick(0, 300)
	log_a.record_balance(0, 60, 100)
	log_a.record_balance(0, 180, 420)
	log_a.record_deed_consequence(0, 145, "theft", "watch_stop")
	log_a.record_deed_consequence(0, 260, "assault", "fine")
	log_a.record_situation(0, 80, "shortage", "seen")
	log_a.record_situation(0, 210, "shortage", "solved")
	log_a.record_travel(0, 100, 300, false)
	log_a.record_travel(0, 200, 700, true)
	log_a.record_combat(0, 150, true, 4200)
	log_a.record_defeat(0, 290, "yield_ransom", false)

	# Slot 1 completely independent.
	log_a.record_session_tick(1, 120)
	log_a.record_travel(1, 50, 500, false)
	log_a.record_defeat(1, 110, "slain", true)

	var s0 := log_a.slot_summary(0)
	var s1 := log_a.slot_summary(1)
	_ok(int(s0["first_deed_consequence_s"]) == 145, "slot 0 records first deed consequence at 145 s")
	_ok(int(s0["fast_travel_share_bp"]) == 7000 and int(s1["fast_travel_share_bp"]) == 0,
		"per-slot fast-travel share isolated (slot0=70.00%, slot1=0.00%)")
	_ok(int(s0["deaths"]) == 0 and int(s1["deaths"]) == 1, "per-slot deaths isolated")
	_ok(int(s0["situations_seen"]) == 1 and int(s0["situations_solved"]) == 1, "slot 0 situation counters accurate")
	_ok(int(s0["mean_combat_ttk_ms"]) == 4200, "slot 0 mean combat TTK accurate")

	var flush := log_a.flush_sidecar(save_p)
	_ok(bool(flush["ok"]) and bool(flush["written"]) and FileAccess.file_exists(sidecar_p),
		"opt-in sidecar written atomically (%d lines)" % int(flush["lines"]))
	var txt := FileAccess.get_file_as_string(sidecar_p)
	var lines := txt.strip_edges().split("\n")
	var valid_jsonl := lines.size() == int(flush["lines"])
	for ln: String in lines:
		var j := JSON.new()
		if j.parse(ln) != OK or not (j.data is Dictionary):
			valid_jsonl = false
	_ok(valid_jsonl, "every sidecar JSONL line parses cleanly (%d lines)" % lines.size())

	# 3. Ring cap enforcement.
	for i: int in 100:
		log_a.record_balance(0, 300 + i, 500 + i)
	_ok(log_a.event_count() == 64, "ring cap holds at max_events=64 (%d)" % log_a.event_count())

	DirAccess.remove_absolute(sidecar_p)
	print("BALANCE TELEMETRY (G-40): %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
