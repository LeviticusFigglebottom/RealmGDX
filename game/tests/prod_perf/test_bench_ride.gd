extends SceneTree
## The benchmark ride's own arithmetic, and that nothing of it runs unasked (game/scenes/bench_ride.gd).
const B := preload("res://scenes/bench_ride.gd")
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	var ms := PackedFloat32Array()
	for i in 198:
		ms.append(10.0)
	ms.append(50.0)
	ms.append(150.0)
	var s := B.summary(ms)
	_ok(int(s["over_33"]) == 2 and int(s["over_100"]) == 1 and is_equal_approx(float(s["worst_ms"]), 150.0), "hitches are counted (%s)" % str(s))
	_ok(is_equal_approx(float(s["low1_fps"]), 10.0) and is_equal_approx(float(s["avg_fps"]), snappedf(200000.0 / 2180.0, 0.1)), "the 1 % low is the mean of the slowest hundredth, the average is frames over time")
	_ok(B.summary(PackedFloat32Array()).is_empty(), "an empty leg has no numbers")
	var way := PackedVector2Array([Vector2(300, 0), Vector2(200, 0), Vector2(100, 0), Vector2(0, 0)])
	var cut: Array = B._split(way, Vector2.ZERO, 120.0)
	_ok((cut[0] as PackedVector2Array)[-1] == Vector2(100, 0) and (cut[1] as PackedVector2Array)[0] == Vector2(100, 0), "the way is cut where the town begins")
	_ok(not B.wanted(PackedStringArray(["--flow-probe", "--saves-root=x"])) and B.wanted(PackedStringArray(["--bench-ride=a.json"])) and B.attach_if_requested(root, PackedStringArray()) == null,
		"it is inert unless asked for")
	print("BENCH RIDE: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(0 if fails == 0 else 1)
