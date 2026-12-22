extends SceneTree
## RegionPager._reach: the order the country is built in round somebody who rides.
##   R1  who stands or walks slowly: the plain distance, as ever
##   R2  at the gallop the house ahead comes before a nearer one behind or beside
##   R3  never more than the distance, so nothing that was loaded is left out; two riders: the sooner of the two
##   R4  carried off (an arrival, a map journey): no speed is made of it
##   godot --headless --path game --script res://world/region/tests/test_region_ride.gd

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _house(x: float, z: float) -> Rect2:
	return Rect2(x - 6.0, z - 6.0, 12.0, 12.0)


func _initialize() -> void:
	var p := RegionPager.new()
	var at := Vector3.ZERO
	p._note_ride([at] as Array[Vector3], 0.016)
	var ahead := _house(90.0, 0.0)
	var behind := _house(-60.0, 0.0)
	var beside := _house(0.0, 60.0)
	var here: Array[Vector3] = [at]
	_ok("R1", p._reach(ahead, here) == p._distance(ahead, here), "standing: %.0f m" % p._reach(ahead, here))
	for i in 120:
		at.x += 1.5 / 60.0
		here = [at]
		p._note_ride(here, 1.0 / 60.0)
	_ok("R1", p._reach(ahead, here) == p._distance(ahead, here), "walking slowly: the distance")
	for i in 180:
		at.x += 14.0 / 60.0
		here = [at]
		p._note_ride(here, 1.0 / 60.0)
	ahead = _house(at.x + 90.0, 0.0)
	behind = _house(at.x - 60.0, 0.0)
	beside = _house(at.x, 60.0)
	_ok("R2", p._reach(ahead, here) < p._reach(behind, here) and p._reach(ahead, here) < p._reach(beside, here), "at 14 m/s: 84 m ahead counts %.0f, 54 m behind %.0f, 54 m beside %.0f" % [p._reach(ahead, here), p._reach(behind, here), p._reach(beside, here)])
	var more := 0
	for i in 400:
		var h := _house(at.x + float(i % 20) * 20.0 - 200.0, float(i / 20) * 20.0 - 200.0)
		more += 1 if p._reach(h, here) > p._distance(h, here) + 0.001 else 0
	_ok("R3", more == 0, "400 places, none further than its distance")
	var two: Array[Vector3] = [at, Vector3(1000.0, 0.0, 0.0)]
	p._note_ride(two, 1.0 / 60.0)
	_ok("R3", p._reach(_house(1020.0, 0.0), two) < 15.0, "a second player counts for himself")
	for i in 120:
		two = [two[0] + Vector3(14.0 / 60.0, 0, 0), two[1]]
		p._note_ride(two, 1.0 / 60.0)
	two = [two[0] + Vector3(0.0, 0.0, 700.0), two[1]]
	p._note_ride(two, 1.0 / 60.0)
	_ok("R4", p._ride[0].length() == 0.0, "carried 700 m in a frame: no speed")
	p.free()
	print("REGION RIDE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
