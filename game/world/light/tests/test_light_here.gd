extends SceneTree
## LightHere: how bright it is at a place, for the rules.
##   LH1 falls with the distance: 1 beside a torch, less with every step, 0 at its reach
##   LH2 a wall between hides it; with the wall gone (`walls_changed`) it shines again
##   LH3 two lights shine more than one and never more than 1; daylight counts, and only where the sky is
##   LH4 a carried light goes with its bearer and is gone when put out; brightest_near names him, or -1 for a standing one
##   LH5 a fire that goes out leaves the dark; dropped groups leave nothing
##   LH6 asked as a hall full of foes asks it, it costs little (printed, not judged)
## Planted (`-- --plant=<name>`): `glass` (walls hide nothing) LH2 red; `stale` (nothing is told of the wall) LH2 red.
## godot --headless --path game --script res://world/light/tests/test_light_here.gd

var _passed := 0
var _failed := 0


func _ok(id: String, good: bool, what: String) -> void:
	_passed += 1 if good else 0
	_failed += 0 if good else 1
	print("  [%s] %s %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			plant = a.trim_prefix("--plant=")
	var wall := [true]
	var L := LightHere.new()
	L.solid = func(p: Vector3) -> bool: return bool(wall[0]) and p.x > 3.0 and p.x < 3.4 and p.y < 4.0 and plant != "glass"
	L.set_group("hall", [{pos = Vector3(0, 2, 0), reach_m = 8.0, strength = 1.0}])
	var row: Array[float] = []
	for d in 9:
		row.append(L.light_at(Vector3(0, 2, -float(d))))
	var falls := true
	for i in range(1, row.size()):
		falls = falls and (row[i] < row[i - 1] or row[i] == 0.0)
	_ok("LH1", falls and row[0] > 0.99 and row[3] > 0.3 and row[3] < 0.8 and row[8] == 0.0, "by metres: %s" % str(row.map(func(v: float) -> float: return snappedf(v, 0.01))))
	var hid := L.light_at(Vector3(4.6, 2, 0))
	wall[0] = false
	if plant != "stale":
		L.walls_changed("hall")
	var seen := L.light_at(Vector3(4.6, 2, 0))
	_ok("LH2", hid == 0.0 and seen > 0.15, "behind the wall %.2f, without it %.2f" % [hid, seen])
	wall[0] = true
	L.walls_changed()
	var p := Vector3(0, 2, -4)
	var one := L.light_at(p)
	L.set_group("other", [{pos = Vector3(0, 2, -7), reach_m = 8.0, strength = 1.0}])
	var two := L.light_at(p)
	L.daylight = func(q: Vector3) -> float: return 0.8 if q.y > 10.0 else 0.0
	_ok("LH3", two > one and two <= 1.0 and is_equal_approx(L.light_at(p), two) and L.light_at(Vector3(50, 12, 0)) > 0.79 and L.light_at(Vector3(50, 2, 0)) == 0.0, "one %.2f, two %.2f, under the sky %.2f, under a roof %.2f" % [one, two, L.light_at(Vector3(50, 12, 0)), L.light_at(Vector3(50, 2, 0))])
	var far := Vector3(-30, 2, 0)
	var before := L.light_at(far)
	L.carry(1, far + Vector3(1, 0, 0), 7.0, 0.9)
	var with := L.light_at(far)
	var who := L.brightest_near(far, 10.0)
	L.carry(1, far + Vector3(20, 0, 0), 7.0, 0.9)
	var gone_on := L.light_at(far)
	L.put_out(1)
	var stands := L.brightest_near(Vector3(0, 2, -1), 10.0)
	_ok("LH4", before == 0.0 and with > 0.7 and int(who.get("carrier_slot", -2)) == 1 and gone_on == 0.0 and L.brightest_near(far, 10.0).is_empty() and int(stands.get("carrier_slot", -2)) == -1 and (stands.pos as Vector3) == Vector3(0, 2, 0),
		"dark %.2f, he comes %.2f (slot %s), he is gone %.2f; by the wall nobody carries it" % [before, with, str(who.get("carrier_slot", "none")), gone_on])
	var n := L.dim("hall", Vector3(0, 2, 0), 0.5, 0.0)
	L.drop_group("other")
	_ok("LH5", n == 1 and L.light_at(Vector3(0, 2, -1)) == 0.0 and L.dim("other", Vector3.ZERO, 99.0, 1.0) == 0, "out: %.2f" % L.light_at(Vector3(0, 2, -1)))
	var many: Array = []
	for i in 40:
		many.append({pos = Vector3((i % 8) * 5.0, 2, float(i >> 3) * 5.0), reach_m = 8.0, strength = 1.0})
	L.set_group("hall", many)
	L.carry(0, Vector3(10, 2, 10), 7.0)
	var t0 := Time.get_ticks_usec()
	for k in 3000:
		L.light_at(Vector3((k % 30) * 1.2, 1.5, float((k * 7) % 25)))
	print("  LH6 40 lights, 3000 asked: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	print("SUMMARY test_light_here: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
