extends SceneTree
## Out of the water with the ordinary jump (RigActor._leap): the stick at an edge and jump held, or pressed once.
##   LO1  an edge 0.1, 0.5 and 0.95 m over the water, in cloth and in 45 kg of plate: he stands on it and is dry
##   LO2  no tick moves him further than MOST_M, nor up faster than his jump on land
##   LO3  refused: an edge out of reach, a grating over it, a rail on it, a jetty's deck over his head; and without
##        jump, or with no edge before him, he stays afloat; a crowd at the edge: he ends inside nobody
##   LO4  from a shoal, too, and up a beach he can walk he does not jump
##   LO6  in plate he walks up a bed as steep as he can walk on land (his weight used to pin him to it)
##   LO5  planted: with the jump as it was he stays in the water at the very same edge
##   godot --headless --path game --script res://surfaces/tests/test_leap_out.gd

const DT := 1.0 / 60.0
const WATER := 3.0
const MOST_M := 0.09
const KG := 45.0

var _fails := 0
var _n := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 7000


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _box(lo: Vector3, hi: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = (lo + hi) * 0.5
	return b


## A pond of its own at `at`: the bed at `bed`, a wall to the east whose top is `over` the water.
func _pond(at: float, over: float, bed := 1.2) -> void:
	_box(Vector3(at - 8, bed - 1, -4), Vector3(at, bed, 4))
	_box(Vector3(at, bed - 1, -4), Vector3(at + 6, WATER + over, 4))


func _man(at: float, kg: float, feet := WATER - 1.07, from := 1.5) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, Vector3(at - from, feet, 0), PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.climb_out = false               # (the jump alone: where his hands find an edge he climbs, test_climb_out)
	a.slot = _ids - 7000
	a.set_swim_controller(_swim)
	_swim.ensure_slot(a.slot)
	_swim.set_armour_mass(a.slot, kg)
	return a


## Holds the stick east for `s` seconds, and jump while he is in the water (`once`: a single press at the wall).
func _go(a: RigActor, s: float, jump := true, once := false) -> Dictionary:
	var r := {most = 0.0, up = 0.0, leaps = 0}
	var pressed := false
	for i in int(s / DT):
		var was := a.global_position
		var before := a.leaping()
		a.move_dir = Vector3(1, 0, 0) if a.in_water or a.leaping() or i < 2 or a.global_position.y < WATER + 0.05 else Vector3.ZERO
		a.face_yaw = PI * 0.5
		a.swim_vertical = 1.0 if jump and not once and a.in_water else 0.0
		if once and not pressed and a.is_on_wall():
			a.want_jump = true
			pressed = true
		a.tick(DT)
		r.leaps += int(a.leaping() and not before)
		if a.leaping():
			r.most = maxf(float(r.most), was.distance_to(a.global_position))
			r.up = maxf(float(r.up), a.velocity.y)
		await physics_frame
	return r


func _stands(a: RigActor, y: float) -> bool:
	return a.is_on_floor() and not a.in_water and absf(a.global_position.y - y) < 0.06


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(p: Vector3) -> float: return WATER if p.y < WATER and fposmod(p.x, 20.0) >= 12.0 else -INF)
	var x := 0.0
	for over: float in [0.1, 0.5, 0.95]:
		for kg: float in [0.0, KG]:
			x += 20.0
			_pond(x, over)
			await physics_frame
			var a := _man(x, kg)
			var r := await _go(a, 6.0)
			_ok("LO1", _stands(a, WATER + over), "%.2f m over the water, %.0f kg: stands at %.2f after %d jumps" % [over, kg, a.global_position.y - WATER, r.leaps])
			_ok("LO2", float(r.most) < MOST_M and float(r.up) <= RigActor.JUMP_V + 0.01, "%.3f m in the longest tick, up at %.1f m/s at most" % [r.most, r.up])
	x += 20.0
	_pond(x, 0.5)
	await physics_frame
	var one := _man(x, 0.0)
	await _go(one, 5.0, true, true)
	_ok("LO1", _stands(one, WATER + 0.5), "one press at the wall: stands at %.2f" % (one.global_position.y - WATER))
	var others: Array[RigActor] = []
	for name: String in ["a metre and a half over the water", "a grating over the edge", "a rail on the edge", "somebody stands there", "under a jetty", "without jump", "in open water"]:
		x += 20.0
		_pond(x, 1.5 if name.begins_with("a metre") else (4.0 if name == "under a jetty" else 0.5))
		if name.begins_with("a grating"):
			_box(Vector3(x - 8, WATER + 1.0, -4), Vector3(x + 6, WATER + 1.1, 4))
		elif name.begins_with("a rail"):
			for k in 8:
				_box(Vector3(x + 0.05 + 0.4 * k, WATER + 0.5, -4), Vector3(x + 0.15 + 0.4 * k, WATER + 1.7, 4))
		elif name.begins_with("somebody"):
			for z: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
				for deep: float in [0.35, 0.95, 1.55]:
					var other := _man(x, 0.0, WATER + 0.5, -deep)
					other.global_position.z = z
					other.tick(DT)
					others.append(other)
		elif name.begins_with("under"):
			_box(Vector3(x - 3, WATER + 0.65, -4), Vector3(x, WATER + 0.8, 4))
		await physics_frame
		var a := _man(x, 0.0, WATER - 1.07, 7.5 if name.begins_with("in open") else 1.5)
		var r := await _go(a, 1.5 if name.begins_with("in open") else 5.0, name != "without jump")
		if name.begins_with("somebody"):
			var gap := INF
			for other in others:
				gap = minf(gap, Vector2(a.global_position.x, a.global_position.z).distance_to(Vector2(other.global_position.x, other.global_position.z)))
			_ok("LO3", gap > 0.45, "a crowd at the edge: %.2f m from the nearest, %.2f from the wall, %.2f over the water" % [gap, x - a.global_position.x, a.global_position.y - WATER])
			continue
		_ok("LO3", int(r.leaps) == 0 and a.global_position.x < x, "%s: no jump (%.2f from the wall, %.2f over the water)" % [name, x - a.global_position.x, a.global_position.y - WATER])
	x += 20.0
	_pond(x, 0.9, WATER - 0.6)
	await physics_frame
	var shoal := _man(x, 0.0, WATER - 0.6)
	await _go(shoal, 5.0)
	_ok("LO4", _stands(shoal, WATER + 0.9), "from a shoal: stands at %.2f" % (shoal.global_position.y - WATER))
	x += 20.0
	_pond(x + 6.0, 0.6, 1.2)
	var beach := _box(Vector3(x - 6, WATER - 1.4, -4), Vector3(x + 6, WATER - 1.0, 4))
	beach.rotation.z = deg_to_rad(20.0)
	await physics_frame
	var b := _man(x, 0.0, WATER - 1.07, 3.0)
	var rb := await _go(b, 6.0)
	_ok("LO4", int(rb.leaps) == 0 and b.global_position.y > WATER, "a beach: %d jumps, ends %.2f over the water" % [rb.leaps, b.global_position.y - WATER])
	x += 20.0
	_pond(x, 0.95)
	await physics_frame
	var p := _man(x, 0.0)
	p.leap_out = false
	await _go(p, 6.0)
	_ok("LO5", not _stands(p, WATER + 0.95), "planted, the jump as it was: %.2f over the water" % (p.global_position.y - WATER))
	x += 20.0
	_pond(x + 6.0, 0.4, 0.0)
	var bed := _box(Vector3(x - 7, WATER - 1.5, -4), Vector3(x + 6, WATER - 0.9, 4))
	bed.rotation.z = deg_to_rad(44.0)
	await physics_frame
	var deep := _man(x, KG, WATER - 1.07, 3.0)
	await _go(deep, 8.0, false)
	_ok("LO6", deep.global_position.y > WATER - 0.9, "%.0f kg on a bed that rises by 44 degrees, no jump: he walks up it to %.2f under the water" % [KG, WATER - deep.global_position.y])
	print("LEAP OUT: %d checks, %s" % [_n, "PASS" if _fails == 0 else "%d FAILED" % _fails])
	quit(_fails)
