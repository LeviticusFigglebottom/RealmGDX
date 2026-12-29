extends SceneTree
## QA AUDIT_11 smalls (a sentence begins with a capital, the level a clue points to), the parked world's audio and the frame-spike log.
## Rows 1 to 8 are proved by the lanes that cured them: test_n_evening, test_n_water_rules, test_town_fair, test_m_collectors_live, test_db_trophy, test_toast_whole.
## Run: godot --headless --path game --script res://tests/playtest3/test_audit11_fixes.gd

var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, msg: String, detail := "") -> void:
	if cond:
		_pass += 1
		print("[PASS] [%s] %s%s" % [tag, msg, (" (" + detail + ")") if detail != "" else ""])
	else:
		_fail += 1
		print("[FAIL] [%s] %s%s" % [tag, msg, (" (" + detail + ")") if detail != "" else ""])


func _run() -> void:
	print("=== AUDIT 11 & STEP 4 REGRESSION SUITE ===")
	_test_smalls()
	_test_step4_parking_wayside_and_spikes()
	print("AUDIT11_SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


func _test_smalls() -> void:
	var cap := ChronicleFormat.capitalize_sentences("\"Here is us. south-west, here, is Fenothas.\"")
	_ok("A11-SMALL", cap.contains("Here is us. South-west, here, is Fenothas."),
		"compass direction at sentence start is capitalized", cap)
	var plan := {
		"kind": "mine",
		"levels": [
			{"rooms": {"r0": {"purpose": "mine_gallery", "name": "Entry Gallery"}}},
			{"rooms": {"r1": {"purpose": "mine_junction", "name": "Drift Junction"}}},
		],
	}
	var pz_below := {"model": "basin", "room": "r0"}
	var pz_same := {"model": "basin", "room": "r1"}
	var clue_below := SiteLive.elsewhere(plan, pz_below, "r1")
	var clue_same := SiteLive.elsewhere(plan, pz_same, "r1")
	_ok("A11-SMALL", clue_below.contains("(a level below)") and not clue_same.contains("(a level"),
		"multi-level dungeon clue states when target room is a level below", clue_below)


func _test_step4_parking_wayside_and_spikes() -> void:
	var world := Node3D.new()
	var asp := AudioStreamPlayer.new()
	asp.stream = AudioStreamGenerator.new()
	world.add_child(asp)
	root.add_child(world)
	asp.play()
	var playing_before := asp.playing
	WorldParking.park(world)
	var paused_while_parked := asp.stream_paused
	WorldParking.unpark(world)
	var resumed_after_unpark := not asp.stream_paused
	root.remove_child(world)
	world.free()
	_ok("STEP4-PARK", playing_before and paused_while_parked and resumed_after_unpark,
		"WorldParking.park pauses active AudioStreamPlayers and unpark restores them",
		"before=%s parked=%s resumed=%s" % [playing_before, paused_while_parked, resumed_after_unpark])

	ValleyPlayLog.recent_spikes.clear()
	ValleyPlayLog.note_spike(16.0, "inn", "roam", false)
	ValleyPlayLog.note_spike(125.5, "inn", "combat", false)
	var log_off := BalanceTelemetryLog.new(false, 1, "old_empire")
	log_off.record_frame_spike(0, 60, 125.5, "inn", "combat")
	var log_on := BalanceTelemetryLog.new(true, 1, "old_empire")
	log_on.record_frame_spike(0, 60, 125.5, "inn", "combat")
	_ok("STEP4-SPIKE", ValleyPlayLog.recent_spikes.size() == 1 and float(ValleyPlayLog.recent_spikes[0]["ms"]) == 125.5
		and log_off._events.is_empty() and log_on._events.size() == 1,
		"frame-spike recorder captures >=50ms spikes and respects play_log opt-in",
		"recent=%d off=%d on=%d" % [ValleyPlayLog.recent_spikes.size(), log_off._events.size(), log_on._events.size()])
