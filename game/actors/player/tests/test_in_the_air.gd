extends SceneTree
## Who is in the air, as his body shows it (RigActor._in_the_air; the owner, 25 December: the jump and struck people "T-pose").
##   IA1  a jump, standing and running: he is in the air from the tick he leaves the floor to the tick he is on it, the top of it too,
##        and the pose never lets go on the way
##   IA2  jammed where the engine finds no floor under him (in a cleft of two slabs) he stands: no arms
##        thrown out, however long
##   IA3  down a stair of steps he walks on: his legs go and he never falls; from a ledge of a metre he falls
##   IA4  set down in the air by somebody he falls from there, and not before
##   IA5  sitting he is never in the air
## Planted (RigActor.air_by): by the engine's word alone IA2 is red; by his speed (26 December) IA1 is.
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_in_the_air.gd

const DT := 1.0 / 60.0
const TILT := 1.0              # (57 degrees: he stands on none of it)

var _bad := 0
var _n := 0
var _w: Node3D
var _x := 0.0
var _id := 8800


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_bad += 0 if c else 1


func _box(lo: Vector3, hi: Vector3, tilt := 0.0) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = hi - lo
	s.shape = x
	b.add_child(s)
	_w.add_child(b)
	b.global_position = (lo + hi) * 0.5
	b.rotation.z = tilt


func _man(at: Vector3, yaw := 0.0) -> RigActor:
	_id += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_w, at, yaw, mat, mat, RigParts.villager(), &"", _id)
	a.standalone = false
	return a


func _go(a: RigActor, s: float, each: Callable) -> void:
	for i in roundi(s / DT):
		await physics_frame
		a.tick(DT)
		each.call()


func _jump(running: bool, on := "level") -> Dictionary:
	_x += 40.0
	match on:
		"a slope up", "a slope down":
			var tan_ := 0.45 if on == "a slope up" else -0.45
			var c := ConvexPolygonShape3D.new()
			c.points = PackedVector3Array([Vector3(-4, -9, -4), Vector3(4, -9, -4), Vector3(-4, -9, 14), Vector3(4, -9, 14),
				Vector3(-4, -4 * tan_, -4), Vector3(4, -4 * tan_, -4), Vector3(-4, 14 * tan_, 14), Vector3(4, 14 * tan_, 14)])
			var b := StaticBody3D.new()
			var s := CollisionShape3D.new()
			s.shape = c
			b.add_child(s)
			_w.add_child(b)
			b.global_position = Vector3(_x, 0, 0)
		"steps up", "steps down":
			for i in 24:
				_box(Vector3(_x - 4, -9, -4 + 0.75 * i), Vector3(_x + 4, (0.25 if on == "steps up" else -0.25) * (i - 5), -3.25 + 0.75 * i))
		_:
			_box(Vector3(_x - 4, -1, -4), Vector3(_x + 4, 0, 14))
			if on == "a low ceiling":
				_box(Vector3(_x - 4, 2.05, -4), Vector3(_x + 4, 2.5, 14))
	var a := _man(Vector3(_x, 0.02, 0))
	if running:
		a.command(&"move", {"dir": Vector3(0, 0, 1), "sprint": true})
	await _go(a, 1.0, func() -> void: pass)
	var r := {off = 0, told = 0, drops = 0.0, top = 0.0, was = 0.0, after = 0}
	a.command(&"jump")
	r.arm = []
	await _go(a, 1.2, func() -> void:
		var up_ := ((a.rig.bones[&"lower_arm_l"] as Node3D).global_position - (a.rig.bones[&"upper_arm_l"] as Node3D).global_position).normalized()
		(r.arm as Array).append(roundi(rad_to_deg(acos(clampf(-up_.y, -1.0, 1.0)))))
		var up := not a.is_on_floor()
		r.off += int(up)
		r.told += int(up and a.anim.on_floor)
		if up:
			r.drops = maxf(r.drops, float(r.was) - a.anim.air_w)
			r.top = maxf(r.top, a.anim.air_w)
		r.after += int(not up and not a.anim.on_floor)
		r.was = a.anim.air_w)
	a.free()
	return r


## In a cleft between two slabs steeper than any floor.
func _jam() -> Dictionary:
	_x += 40.0
	_box(Vector3(_x - 4, -2, -4), Vector3(_x + 4, -1, 4))
	_box(Vector3(_x - 1.8, 0.9, -1), Vector3(_x + 0.2, 1.1, 1), -TILT)
	_box(Vector3(_x - 0.2, 0.9, -1), Vector3(_x + 1.8, 1.1, 1), TILT)
	var a := _man(Vector3(_x, 1.2, 0))
	var r := {off = 0, most = 0.0, y = 0.0, t = 0}
	await _go(a, 3.0, func() -> void:
		r.t += 1
		if int(r.t) > 60:
			r.off += int(not a.is_on_floor())
			r.most = maxf(r.most, a.anim.air_w)
			r.y = a.global_position.y)
	a.free()
	return r


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_w = Node3D.new()
	root.add_child(_w)
	await physics_frame
	for running: bool in [false, true]:
		var how := "running" if running else "standing"
		var r := await _jump(running)
		_ok("IA1", int(r.off) > 35 and int(r.told) == 0 and float(r.drops) <= 0.0 and float(r.top) > 0.95 and int(r.after) == 0,
			"%s: %d ticks off the floor, %d told as standing, the pose lets go %.2f, at the most %.2f, %d ticks in the air on the floor" % [how, r.off, r.told, r.drops, r.top, r.after])
		RigActor.air_by = &"speed"
		var arm: Array = r.arm
		r = await _jump(running)
		print("      his left upper arm, degrees off the plumb line, a tick each: now %s\n      by his speed %s" % [arm, r.arm])
		_ok("IA1", int(r.told) > 0 and float(r.drops) > 0.1, "planted, by his speed, %s: %d ticks told as standing, the pose lets go %.2f a tick" % [how, r.told, r.drops])
		RigActor.air_by = &""
	for on: String in ["a slope up", "a slope down", "steps up", "steps down", "a low ceiling"]:
		var r := await _jump(true, on)
		_ok("IA1", int(r.off) > 8 and int(r.told) == 0 and float(r.drops) <= 0.0 and int(r.after) == 0,
			"running, %s: %d ticks off the floor, %d told as standing, the pose lets go %.2f, %d ticks in the air on the floor" % [on, r.off, r.told, r.drops, r.after])
	var j := await _jam()
	_ok("IA2", int(j.off) > 100 and float(j.most) < 0.1, "jammed at y %.2f: %d of 120 ticks the engine finds no floor, the pose of a fall %.2f" % [j.y, j.off, j.most])
	RigActor.air_by = &"floor"
	j = await _jam()
	_ok("IA2", float(j.most) > 0.9, "planted, by the engine's word: %.2f" % j.most)
	RigActor.air_by = &""

	_x += 40.0
	for i in 8:
		_box(Vector3(_x - 2, -6, float(i) * 0.4), Vector3(_x + 2, 2.0 - 0.25 * float(i + 1), float(i + 1) * 0.4))
	_box(Vector3(_x - 2, -6, -4), Vector3(_x + 2, 2, 0))
	_box(Vector3(_x - 2, -6, 3.2), Vector3(_x + 2, 0, 6))
	_box(Vector3(_x - 2, -6, 6), Vector3(_x + 2, -1, 12))
	var a := _man(Vector3(_x, 2.02, -1.5))
	a.command(&"move", {"dir": Vector3(0, 0, 1)})
	var st := {stair = 0.0, slow = INF, fall = 0.0, off = 0}
	await _go(a, 4.5, func() -> void:
		var z := a.global_position.z
		if z > 0.2 and z < 3.6:
			st.off += int(not a.is_on_floor())
			st.stair = maxf(st.stair, a.anim.air_w)
			st.slow = minf(st.slow, a.anim.gait_w)
		elif z > 6.0:
			st.fall = maxf(st.fall, a.anim.air_w))
	_ok("IA3", float(st.stair) < 0.05 and float(st.slow) > 0.8, "down eight steps (%d ticks off the floor): the pose of a fall %.2f, his stride no less than %.2f" % [st.off, st.stair, st.slow])
	_ok("IA3", float(st.fall) > 0.5, "from a ledge of a metre: %.2f" % st.fall)
	a.free()

	_x += 40.0
	_box(Vector3(_x - 4, -1, -4), Vector3(_x + 4, 0, 4))
	a = _man(Vector3(_x, 0.02, 0))
	await _go(a, 0.5, func() -> void: pass)
	a.global_position.y = 0.1
	var low := {most = 0.0}
	await _go(a, 0.5, func() -> void: low.most = maxf(low.most, a.anim.air_w))
	a.global_position.y = 2.5
	var high := {most = 0.0, first = true}
	await _go(a, 1.0, func() -> void: high.most = maxf(high.most, a.anim.air_w))
	_ok("IA4", float(low.most) < 0.05 and float(high.most) > 0.9, "set down a hand over the floor %.2f, set down 2.5 m over it %.2f" % [low.most, high.most])
	a.command(&"sit", {"pose": &"sit"})
	a.global_position.y = 1.5
	var sits := {most = 0.0}
	await _go(a, 0.2, func() -> void: pass)
	await _go(a, 0.8, func() -> void: sits.most = maxf(sits.most, float(int(not a.anim.on_floor))))
	_ok("IA5", float(sits.most) == 0.0, "sitting, with no floor under him, he is not told to fall")
	a.free()
	print("IN THE AIR: %d rows, %d red" % [_n, _bad])
	quit(_bad)
