extends SceneTree
## The lock lets go of a foe whose gaze is winding up, and comes back when it is over (LockOnTargeter).
## godot --headless --path game --script res://actors/player/tests/test_lock_averts.gd

const HERO := Vector3.ZERO
const CAM := Vector3(0, 1.6, 3)
const DT := 1.0 / 60.0
var _p := 0
var _f := 0
var rows: Array[Dictionary] = []
var no_rid: Array[RID] = []


func _rows(_slot: int) -> Array:
	return rows


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _step(l: LockOnTargeter, n: int) -> void:
	for i in n:
		l.update(DT, null, HERO, CAM, null, no_rid)


func _fresh(with_gaze_field := true) -> LockOnTargeter:
	rows = [{"id": "boss", "point": Vector3(0, 1.5, -4), "valid": true}, {"id": "rat", "point": Vector3(2.5, 0.4, -4), "valid": true}]
	if with_gaze_field:
		rows[0]["gaze_s"] = 0.0
	var l := LockOnTargeter.new(0)
	l.add_provider(_rows)
	l.acquire(null, HERO, CAM, Vector3.FORWARD, null, no_rid)
	return l


func _initialize() -> void:
	var l := _fresh()
	var had := l.target_id
	_step(l, 5)
	rows[0]["gaze_s"] = 1.2
	_step(l, 1)
	var gone := l.target_id
	var tried := l.acquire(null, HERO, CAM, Vector3.FORWARD, null, no_rid)
	_ok("LA1", had == "boss" and gone == "" and tried and l.target_id == "rat", "locked on %s; as the gaze begins on '%s'; pressed again he gets %s, not the gazer" % [had, gone, l.target_id])
	rows[0]["gaze_s"] = 0.0
	_step(l, 3)
	_ok("LA2", l.target_id == "rat", "what he locked himself meanwhile stays: %s" % l.target_id)
	l = _fresh()
	rows[0]["gaze_s"] = 1.2
	_step(l, 60)
	var during := l.target_id
	rows[0]["gaze_s"] = 0.0
	_step(l, 2)
	_ok("LA3", during == "" and l.target_id == "boss", "during the gaze '%s', after it the lock is on %s again" % [during, l.target_id])
	l = _fresh()
	rows[0]["gaze_s"] = 1.2
	_step(l, 5)
	rows[0]["valid"] = false
	rows[0]["gaze_s"] = 0.0
	_step(l, 2)
	var dead := l.target_id
	rows[0]["valid"] = true
	_step(l, 2)
	_ok("LA4", dead == "" and l.target_id == "", "slain in his gaze: no lock on him (%s), nor later (%s)" % [dead, l.target_id])
	l = _fresh()
	rows[0]["gaze_s"] = 1.2
	_step(l, 5)
	l.clear()
	rows[0]["gaze_s"] = 0.0
	_step(l, 2)
	_ok("LA5", l.target_id == "", "let go by hand during the gaze it does not come back")
	# Planted: a foe whose row does not tell of its gaze keeps the lock, so LA1 can fail.
	l = _fresh(false)
	_step(l, 60)
	_ok("LA6", l.target_id == "boss", "planted, a row without gaze_s: the lock stays on %s" % l.target_id)
	print("LOCK_AVERTS_SUMMARY: passed=%d failed=%d" % [_p, _f])
	quit(int(_f > 0))
