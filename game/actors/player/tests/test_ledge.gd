extends SceneTree
## Up a ledge on dry land (RigActor._seek_ledge, the climb out of the water's hands and body).
##   LG1  standing before a wall of 0.9, 1.2 and 1.45 m he takes its edge with jump and stands on it; the way is one motion
##   LG2  a wall of 1.9 m he catches in the jump and stands on it; 2.4 m he does not get up
##   LG3  what a jump clears is jumped, not climbed (0.55 m); without jump a wall is only a wall
##   LG4  refused: a ceiling over it, a rail on its edge, somebody standing there; behind his shield; in a blow; crouched
##   LG5  no shoulder leaves its socket by more than SOCKET, and each hand that holds lies on the edge
##   LG6  after it he has his weapon in the hand again
##   LG8  a blind gallery (a parapet, 0.4 m of floor, a wall) 2.4 m up takes nobody (its height does: there is room for a body on it)
##   LG7  planted: without the rule he stands before the same wall as before
##   godot --headless --path game --script res://actors/player/tests/test_ledge.gd

const DT := 1.0 / 60.0
const MOST_M := 0.09
const SOCKET := 0.0635

var _fails := 0
var _n := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 7000
var _at := 0.0
var _slip := 0.0
var _off := 0.0
var _held := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _box(lo: Vector3, hi: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = (lo + hi) * 0.5


## Ground, a wall `high` metres to the east with room on it, and a man `from` metres before it. Returns the man; the wall's x is _at.
func _yard(high: float, from := 1.0) -> RigActor:
	_at += 24.0
	_box(Vector3(_at - 8, -1, -4), Vector3(_at + 6, 0, 4))
	_box(Vector3(_at, 0, -4), Vector3(_at + 6, high, 4))
	return _man(Vector3(_at - from, 0.02, 0))


func _man(at: Vector3) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 7000
	a.set_swim_controller(_swim)
	_swim.ensure_slot(a.slot)
	return a


## He goes east for `s` seconds and presses jump when `press` says so (seconds from the start; below 0 never).
func _go(a: RigActor, s: float, press: float) -> Dictionary:
	var r := {climbed = false, most = 0.0, top = 0.0}
	for i in int(s / DT):
		var was := a.global_position
		a.move_dir = Vector3(1, 0, 0) if a.climbing() or a.global_position.x < _at + 0.8 else Vector3.ZERO
		a.face_yaw = PI * 0.5
		if press >= 0.0 and i == int(press / DT):
			a.want_jump = true
		a.tick(DT)
		if a.climbing():
			r.climbed = true
			r.most = maxf(float(r.most), was.distance_to(a.global_position))
			_look(a)
		r.top = maxf(float(r.top), a.global_position.y)
		await physics_frame
	return r


func _look(a: RigActor) -> void:
	var u := float(a.climb.t) / float(a.climb.dur)
	for side: StringName in [&"_l", &"_r"]:
		var up := StringName("upper_arm" + side)
		_slip = maxf(_slip, ((a.rig.bones[up] as Node3D).position - (a.rig.rest[up] as Vector3)).length())
		var grips: Dictionary = a.climb.get("grips", {})
		if grips.has(side) and u > 0.35 and u < 0.6:
			var fist := (a.rig.bones[StringName("hand" + side)] as Node3D).global_transform * Vector3(0, -2.0 / 16.0, 0)
			_held += 1
			_off = maxf(_off, fist.distance_to((grips[side] as Vector3) + (a.climb.dir as Vector3) * RigActor.GRIP_IN.x + Vector3(0.0, RigActor.GRIP_IN.y, 0.0)))


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(_p: Vector3) -> float: return -INF)
	await physics_frame
	for high: float in [0.9, 1.2, 1.45]:
		var a := _yard(high)
		await physics_frame
		var r := await _go(a, 3.4, 0.9)
		_ok("LG1", r.climbed and absf(a.global_position.y - high) < 0.06 and a.is_on_floor() and float(r.most) < MOST_M,
			"%.2f m: climbed %s, stands at %.2f, the furthest in a tick %.3f m" % [high, r.climbed, a.global_position.y, r.most])
		if high == 1.2:
			_ok("LG6", not a.rig.stowed, "his weapon is in the hand again")
		a.queue_free()
	for row: Array in [[1.9, true], [2.4, false]]:
		var a := _yard(row[0])
		await physics_frame
		var r := await _go(a, 3.6, 0.9)
		_ok("LG2", r.climbed == row[1] and (absf(a.global_position.y - float(row[0])) < 0.06) == row[1],
			"%.2f m: climbed %s, ends at %.2f" % [row[0], r.climbed, a.global_position.y])
		a.queue_free()
	for row: Array in [[0.55, 0.9, true], [1.2, -1.0, false]]:
		var a := _yard(row[0])
		await physics_frame
		var r := await _go(a, 2.6, row[1])
		_ok("LG3", not r.climbed and (a.global_position.y > float(row[0]) - 0.06) == row[2], "%.2f m, jump %s: climbed %s, ends at %.2f" % [row[0], row[1] >= 0.0, r.climbed, a.global_position.y])
		a.queue_free()
	for what: String in ["a ceiling", "a rail", "somebody", "shield", "a blow", "crouched"]:
		var a := _yard(1.2)
		var other: RigActor = null
		match what:
			"a ceiling":
				_box(Vector3(_at - 0.2, 2.3, -4), Vector3(_at + 6, 2.5, 4))
			"a rail":
				_box(Vector3(_at, 1.2, -4), Vector3(_at + 0.1, 2.4, 4))
			"somebody":
				for z: float in [-0.9, -0.45, 0.0, 0.45, 0.9]:
					other = _man(Vector3(_at + 0.35, 1.22, z))
		await physics_frame
		if what == "shield":
			a.command(&"block", {"on": true})
		var climbed := false
		for i in 150:
			a.move_dir = Vector3(1, 0, 0)
			a.face_yaw = PI * 0.5
			if what == "crouched":
				a.command(&"crouch", {"on": true})
			if what == "a blow" and i == 50:
				a.command(&"attack_press", {"dir": &"right"})
			if i == 54:
				a.want_jump = true
			a.tick(DT)
			climbed = climbed or a.climbing()
			await physics_frame
		_ok("LG4", not climbed, "%s: climbed %s (state %d)" % [what, climbed, a.fsm.state])
		a.queue_free()
	for high: float in [2.4]:
		_at += 24.0
		_box(Vector3(_at - 8, -1, -4), Vector3(_at + 6, 0, 4))
		_box(Vector3(_at, 0, -4), Vector3(_at + 0.65, high, 4))
		_box(Vector3(_at, high, -4), Vector3(_at + 0.25, high + 0.25, 4))
		_box(Vector3(_at + 0.65, 0, -4), Vector3(_at + 1.0, high + 3.0, 4))
		var a := _man(Vector3(_at - 1.0, 0.02, 0))
		await physics_frame
		var r := await _go(a, 3.6, 0.9)
		_ok("LG8", not r.climbed and a.global_position.y < 0.3, "a gallery %.1f m up: climbed %s, ends at %.2f" % [high, r.climbed, a.global_position.y])
		a.queue_free()
	_ok("LG5", _slip <= SOCKET and _held > 40 and _off < 0.05, "a shoulder left its socket by %.3f m at most; %d looks at a holding hand, the furthest from its hold %.3f m" % [_slip, _held, _off])
	var p := _yard(1.45)                 # (the hop of before got onto 1.2 m by itself)
	p.climb_ledges = false
	await physics_frame
	var q := await _go(p, 2.6, 0.9)
	_ok("LG7", not q.climbed and p.global_position.y < 0.9, "planted, without the rule: climbed %s, ends at %.2f" % [q.climbed, p.global_position.y])
	print("LEDGE: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(0 if _fails == 0 else 1)
