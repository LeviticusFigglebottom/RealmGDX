extends SceneTree
## The valley's daily systems follow the Chronicle; they never move it (cloud T, 2026-12-21).
##   WD1  ValleySession.advance_world_days(3) leaves the Chronicle's tick where it is (the M13 crafts used to run it
##        another day per day: every in-scene midnight skipped a whole Chronicle day).
##   WD2  ...while the M13 systems still catch up by those days.
##   WD3  a deed's 3 days move the Chronicle to the third midnight on (Chronicle.advance_days ends on a midnight); it
##        used to run 3 more with an M13 slot joined.
##   WD4  planted fault: the old call (M13Session.advance_ticks with the Chronicle) does move it, so WD1 and WD3
##        would see the bug if it came back.
##   godot --headless --path game --script res://scenes/valley/tests/test_world_days_follow.gd

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		print("  FAIL: %s%s" % [label, (" - " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _tick(s: Object) -> int:
	return int(s.chronicle.call(&"get_tick"))


func _run() -> void:
	print("=== test_world_days_follow ===")
	var s := ValleySessionT.new()
	var b := s.boot({"seed": 16101, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0],
		"starting_coin": 600, "advance_join_day": false})
	if not bool(b.get("ok", false)):
		print("  FAIL: boot %s" % str(b))
		s.release()
		quit(1)
		return
	_ok(0 in s.m13_session.active_slots(), "WD0 the lead slot has joined the M13 systems (the bug's precondition)")

	var t0 := _tick(s)
	var m13_t0 := int(s.m13_session.current_tick)
	s.advance_world_days(3)
	var t1 := _tick(s)
	_ok(t1 == t0, "WD1 advance_world_days(3) leaves the Chronicle alone", "tick %d -> %d" % [t0, t1])
	_ok(int(s.m13_session.current_tick) == m13_t0 + 3 * 1440, "WD2 the M13 systems caught up by 3 days",
		"%d -> %d" % [m13_t0, int(s.m13_session.current_tick)])

	var t2 := _tick(s)
	var d := s.perform_deed(0, "none", {"advance_days": 3})
	var t3 := _tick(s)
	_ok(t3 - t2 > 2 * 1440 and t3 - t2 <= 3 * 1440 and posmod(t3, 1440) == 0, "WD3 a deed's 3 days move the Chronicle to the third midnight on (not the sixth)", "%s: %d -> %d (%d min)" % [
		str(d.get("ok", d.get("error", ""))), t2, t3, t3 - t2])

	var t4 := _tick(s)
	s.m13_session.advance_ticks(1440, s.chronicle)
	_ok(_tick(s) - t4 == 1440, "WD4 planted fault: passing the Chronicle to M13Session.advance_ticks moves it a day",
		"%d -> %d" % [t4, _tick(s)])

	s.release()
	print("WORLD_DAYS_FOLLOW: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
