extends SceneTree
## FoeWater: the way a foe is sent round by is the water's alone. It is looked for every 0.4 s, and it used to be held against the place the
## hero stands at NOW: whenever he had moved, his old place counted as a ford, and the foe's own step (round a house, a stone, a friend) was
## thrown away for the straight line to it. In every fight, on dry land (the crag's camp, 1 January).
##   FF1  dry land, he stands: the walker's own step is left alone
##   FF2  dry land, he moves, over two seconds: every step is left alone
##   FF3  water between them: he is sent to the ford, also while the hero moves on the other bank
##   FF4  he has gone away from the water: once it is looked at again the steps are the walker's own again
##   FF5  planted: the way held against his place of now, as it was: on dry land the step is thrown away
## Run: godot --headless --path game --script res://scenes/valley/tests/test_foe_ford.gd

const FORD := Vector2(5.0, 20.0)
const DT := 1.0 / 60.0

var _p := 0
var _f := 0


## The same rule over a brook of its own: two metres wide at x 4 to 6, a ford at z 20.
class Brook extends FoeWater:
	var wet := false

	func depth(x: float, z: float) -> float:
		return 2.0 if wet and x > 4.0 and x < 6.0 and absf(z - FORD.y) > 1.5 else 0.0

	func way(a: Vector2, b: Vector2) -> Vector2:
		return b if clear(a, b) else FORD


func _initialize() -> void:
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])


## Steps of `n` frames in which the walker's own way is thrown away. `moves`: how the hero goes, m/s. `old`: the rule as it was.
func _steps(w: FoeWater, rec: Dictionary, him: Vector3, moves: Vector3, n: int, old := false) -> int:
	var lost := 0
	var at := Vector3.ZERO
	for i in n:
		him += moves * DT
		var mine := at + Vector3(0.03, 0.0, -0.04)          # he goes round something
		if old and rec.has("fw_way"):
			rec["fw_round"] = (rec["fw_way"] as Vector2).distance_to(Vector2(him.x, him.z)) > 0.01
		lost += int(not w.step(null, rec, at, mine, him, 3.0, DT).is_equal_approx(mine))
	return lost


func _run() -> void:
	var world := ValleyWorld.new()
	var w := Brook.new(world)
	var him := Vector3(8.0, 0.0, 0.0)
	var still := _steps(w, {"state": "chase", "yaw": 0.0}, him, Vector3.ZERO, 120)
	_ok(still == 0, "FF1 dry land, he stands: %d of 120 steps thrown away" % still)
	var run := _steps(w, {"state": "chase", "yaw": 0.0}, him, Vector3(0, 0, 3), 120)
	_ok(run == 0, "FF2 dry land, he moves: %d of 120" % run)
	w.wet = true
	var rec := {"state": "chase", "yaw": 0.0}
	var sent := _steps(w, rec, him, Vector3(0, 0, 3), 120)
	var to := w.step(null, rec, Vector3.ZERO, Vector3(0.03, 0, -0.04), him, 3.0, DT)
	_ok(sent == 120 and Vector2(to.x, to.z).normalized().dot(FORD.normalized()) > 0.999, "FF3 a brook between them: %d of 120 go to the ford, the last to %s" % [sent, to])
	w.wet = false
	_steps(w, rec, him, Vector3.ZERO, 30)
	var after := _steps(w, rec, him, Vector3(0, 0, 3), 120)
	_ok(after == 0, "FF4 no water between them any more: %d of 120" % after)
	var old := _steps(w, {"state": "chase", "yaw": 0.0}, him, Vector3(0, 0, 3), 120, true)
	_ok(old > 60, "FF5 planted, the rule as it was: %d of 120" % old)
	world.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(0 if _f == 0 and _p == 5 else 1)
