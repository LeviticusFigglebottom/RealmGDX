extends SceneTree
## The whole man is in the third-person frame (HeroFraming).
##   FR1  standing, crouched, running (wider lens), locked, on a slope down (the lens lifted), a tall and a short body: his soles
##        have FEET_LEAST of the height below them, his head is near the middle
##   FR2  planted: the lens 5.7 degrees above the line, as it was, puts them on the edge
##   FR3  a short boom leaves the lens as it was; nothing jumps from one pitch to the next
##   FR4  row() is what a real camera shows
##   godot --headless --path game --script res://actors/player/tests/test_hero_framing.gd

const WAS := 0.10
var _fails := 0
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _run() -> void:
	var was_worst := 0.0
	for r: Array in [["standing", 1.40, 4.0, 0.0, 52.0, 1.0, 1.625], ["crouched", 1.08, 4.0, 0.0, 52.0, 1.0, 1.35], ["running", 1.40, 4.0, 0.0, 56.0, 1.0, 1.6],
			["locked", 1.45, 4.0, 0.0, 52.0, 1.0, 1.625], ["a slope down", 1.40, 4.0, 0.5, 52.0, 1.0, 1.625], ["tall", 1.40, 4.0, 0.0, 52.0, 1.2, 1.625], ["the wheel in", 1.40, 3.2, 0.0, 52.0, 1.0, 1.625]]:
		var low := 0.0
		var head := Vector2(1.0, 0.0)
		for deg in range(-30, 11, 2):
			var p := deg_to_rad(float(deg))
			var h := float(r[1]) * float(r[5])
			var d := float(r[2]) * float(r[5])
			var up := HeroFraming.look_above(WAS, p, h, d, r[3], r[4])
			low = maxf(low, HeroFraming.row(0.0, up, p, h, d, r[3], r[4]))
			if deg >= -20 and deg <= -4:
				var at := HeroFraming.row(float(r[6]) * float(r[5]), up, p, h, d, r[3], r[4])
				head = Vector2(minf(head.x, at), maxf(head.y, at))
			if r[0] == "standing":
				was_worst = maxf(was_worst, HeroFraming.row(0.0, WAS, p, h, d, r[3], r[4]))
		_ok("FR1", low <= 1.0 - HeroFraming.FEET_LEAST and head.x > 0.33 and head.y < 0.62, "%s: his soles at %.3f of the height at most, the top of his head %.2f to %.2f" % [r[0], low, head.x, head.y])
	_ok("FR2", was_worst > 1.0 - HeroFraming.FEET_LEAST, "planted, the lens as it was: his soles at %.3f" % was_worst)
	var near := HeroFraming.look_above(WAS, -0.2, 1.4, 1.5, 0.0, 52.0)
	_ok("FR3", is_equal_approx(near, WAS), "a boom of 1.5 m: the profile's own %.1f degrees" % rad_to_deg(near))
	var boom_jump := 0.0
	for i in 80:
		boom_jump = maxf(boom_jump, absf(HeroFraming.look_above(WAS, -0.24, 1.4, 1.4 + i * 0.02, 0.0, 52.0) - HeroFraming.look_above(WAS, -0.24, 1.4, 1.42 + i * 0.02, 0.0, 52.0)))
	_ok("FR3", boom_jump < 0.02, "two centimetres of boom turn it %.2f degrees at most" % rad_to_deg(boom_jump))
	var jump := 0.0
	var last := NAN
	for i in 200:
		var a := HeroFraming.look_above(WAS, lerpf(-0.9, 0.5, i / 199.0), 1.4, 4.0, 0.0, 52.0)
		if not is_nan(last):
			jump = maxf(jump, absf(a - last))
		last = a
	_ok("FR3", jump < 0.01, "from one pitch to the next %.2f degrees at most" % rad_to_deg(jump))
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1680, 720)]:
		var vp := SubViewport.new()
		vp.size = size
		root.add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 52.0
		vp.add_child(cam)
		cam.basis = Basis.from_euler(Vector3(-0.24, 0.0, 0.0))
		cam.position = Vector3(0, 1.4, 0) + cam.basis.z * 4.0
		var up := HeroFraming.look_above(WAS, -0.24, 1.4, 4.0, 0.0, 52.0)
		cam.basis = Basis.from_euler(Vector3(-0.24 + up, 0.0, 0.0))
		cam.make_current()
		await process_frame
		var seen := cam.unproject_position(Vector3.ZERO).y / float(size.y)
		var told := HeroFraming.row(0.0, up, -0.24, 1.4, 4.0, 0.0, 52.0)
		_ok("FR4", absf(seen - told) < 0.005, "%d by %d: a real camera shows his soles at %.3f, told %.3f" % [size.x, size.y, seen, told])
		vp.queue_free()
	print("HERO FRAMING: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(_fails)
