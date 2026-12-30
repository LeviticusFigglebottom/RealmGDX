extends SceneTree
## On a bench as the people sit (RigActor.take_seat, BenchSeat).
##   TS1  he walks to it, lets himself down and sits at the people's origin, looking where they look; in no tick does he, or
##        do his eyes, go further than a man does
##   TS2  his thighs lie on the seat and his soles on the floor
##   TS3  he sits still: nobody who walks into him moves him, and he does not fall
##   TS4  a step, jump, blow, dodge and a blow he takes each get him up, and he stands on the floor clear of bench and table
##   TS5  the key he came with does not get him up; let go and pressed again it does
##   TS6  before a table he gets up behind the bench; hemmed in all round he goes back to where he came from
##   TS7  set down elsewhere he sits there no more; beaten down he lies on the floor and not in the bench
##   TS8  what a save writes is a place he can stand
##   TS9  refused: down, and in the middle of a blow
##   TS13 all the way over it one foot is on the floor, and the row sees a man who floats
##   TS14 the same on seats of 0.38, 0.44 and 0.56 m, and there both soles are on the floor as he sits; the row sees legs that do not bend
##   TS11 from behind he swings one leg over after the other: neither foot goes through the bench
##   TS10 planted: held by the ordinary step instead, he does not stay on the seat
##   godot --headless --path game --script res://actors/player/tests/test_take_seat.gd

const DT := 1.0 / 60.0
const SEAT_H := 7.0 / 16.0
const MOST_M := 0.05            # m his body goes in a tick (3 m/s)
const MOST_EYE := 0.06
const HANGS := 0.03             # m the lower sole may be over the floor on the way over the bench
const SINKS := 0.05
const PLANK := 0.0              # m an ankle may be under the seat's top on the way over it

var _fails := 0
var _n := 0
var _root3: Node3D
var _ids := 7400
var _at := 0.0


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


## A floor, a bench along x at _at (its middle 0.12 m behind the people's origin) and, `table`, one before it. He looks to +z there.
func _room(table: bool, seat_h := SEAT_H) -> Vector3:
	_at += 20.0
	_box(Vector3(_at - 6, -1, -6), Vector3(_at + 6, 0, 6))
	_box(Vector3(_at - 1.0, 0, -0.3), Vector3(_at + 1.0, seat_h, 0.06))
	if table:
		_box(Vector3(_at - 1.2, 0, 0.5), Vector3(_at + 1.2, 0.8, 1.3))
	return Vector3(_at, 0, 0)


func _man(at: Vector3, yaw := 0.0) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, yaw, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 7400
	return a


func _eye(a: RigActor) -> Vector3:
	return (a.rig.bones[&"head"] as Node3D).global_position


func _wait(a: RigActor, s: float) -> Dictionary:
	var r := {most = 0.0, eye = 0.0, lowest = INF}
	for i in int(s / DT):
		var was := a.global_position
		var eye := _eye(a)
		a.tick(DT)
		r.most = maxf(float(r.most), was.distance_to(a.global_position))
		r.eye = maxf(float(r.eye), eye.distance_to(_eye(a)))
		r.lowest = minf(float(r.lowest), a.global_position.y)
		await physics_frame
	return r


## He has sat down there.
func _seated(seat: Vector3, from: Vector3) -> RigActor:
	var a := _man(from)
	await _wait(a, 0.2)
	a.take_seat(seat, 0.0)
	await _wait(a, 4.4)
	return a


## How far the lower of his two soles is over the floor (heel or ball of the foot, whichever is lower); 0 once the seat has him.
func _over_floor(a: RigActor, floor_at: Vector3, seat_h := SEAT_H) -> float:
	if (a.rig.bones[&"upper_leg_l"] as Node3D).global_position.y - floor_at.y < seat_h + 0.08:
		return 0.0
	return minf(_sole(a, &"foot_r", floor_at), _sole(a, &"foot_l", floor_at))


## How far a sole is over the floor, heel or ball, whichever is lower.
func _sole(a: RigActor, side: StringName, floor_at: Vector3) -> float:
	var low := INF
	var ankle := ((a.rig.rest[&"hips"] as Vector3).y + (a.rig.rest[&"upper_leg_l"] as Vector3).y + (a.rig.rest[&"lower_leg_l"] as Vector3).y + (a.rig.rest[&"foot_l"] as Vector3).y) * a.rig.scale.y
	var f := a.rig.bones[side] as Node3D
	var turn := f.global_basis.orthonormalized()
	for z: float in [-0.04, 0.13]:
		low = minf(low, (f.global_position + turn * Vector3(0.0, -ankle, z)).y - floor_at.y)
	return low


## Over a bench `h` high and back: [the lower sole over the floor at worst, in it, the worse sole's distance from it as he sits, the thigh over the seat].
func _on_height(h: float) -> Array[float]:
	var mid := _room(true, h)
	var a := _man(mid + Vector3(0, 0, -0.8))
	await _wait(a, 0.3)
	a.take_seat(mid + Vector3(0.0, h - SEAT_H, 0.0), 0.0, mid.y)
	var r: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for up in 2:
		for i in 240:
			a.tick(DT)
			var low := _over_floor(a, mid, h)
			r[0] = maxf(r[0], low)
			r[1] = maxf(r[1], -low)
			await physics_frame
		if up == 0:
			for side: StringName in [&"foot_r", &"foot_l"]:
				r[2] = maxf(r[2], absf(_sole(a, side, mid)))
			r[3] = (a.rig.bones[&"upper_leg_l"] as Node3D).global_position.y - mid.y - h
			a.leave_seat()
	a.queue_free()
	return r


func _clear(a: RigActor) -> bool:
	return absf(a.global_position.y) < 0.06 and not a.test_move(a.global_transform.translated(Vector3.UP * 0.06), Vector3.ZERO) and a.bench == null and a.sitting == &"" and not a.held_still


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	await physics_frame
	for from: Vector3 in [Vector3(0.3, 0, 2.0), Vector3(1.9, 0, 0.0), Vector3(0.2, 0, -1.8)]:
		var seat := _room(false)
		var a := _man(seat + from)
		await _wait(a, 0.3)
		var took := a.take_seat(seat, 0.0)
		var r := await _wait(a, 4.4)
		_ok("TS1", took and a.bench != null and a.bench.phase == BenchSeat.SITS and a.global_position.distance_to(seat) < 0.002 and absf(angle_difference(a.rotation.y, 0.0)) < 0.01 and float(r.most) < MOST_M and float(r.eye) < MOST_EYE,
			"from %s: at %s, turned %.2f, in a tick %.3f m, his eyes %.3f m" % [from, a.global_position - seat, a.rotation.y, r.most, r.eye])
		var thigh := (a.rig.bones[&"upper_leg_l"] as Node3D).global_position.y
		var foot := (a.rig.bones[&"foot_l"] as Node3D).global_position.y
		_ok("TS2", thigh - SEAT_H > -0.01 and thigh - SEAT_H < 0.16 and foot > -0.02 and foot < 0.2, "the hip %.3f m over the seat, the ankle %.3f m over the floor" % [thigh - SEAT_H, foot])
		var other := _man(seat + Vector3(0, 0, 1.6), PI)
		for i in 90:
			other.move_dir = Vector3(0, 0, -1)
			other.tick(DT)
			a.tick(DT)
			await physics_frame
		_ok("TS3", a.global_position.distance_to(seat) < 0.002, "pushed for a second and a half: %s" % (a.global_position - seat))
		other.queue_free()
		await physics_frame
		a.leave_seat()
		r = await _wait(a, 1.4)
		_ok("TS4", _clear(a) and float(r.most) < MOST_M and float(r.eye) < MOST_EYE, "told to: stands at %s, in a tick %.3f m, his eyes %.3f m" % [a.global_position - seat, r.most, r.eye])
		a.queue_free()
	for what: String in ["step", "jump", "attack_press", "dodge", "sit", "struck"]:
		var seat := _room(false)
		var a := await _seated(seat, seat + Vector3(0.4, 0, 1.4))
		var sat := a.on_seat()
		var hp := a.vitals.hp
		match what:
			"step":
				a.move_dir = Vector3(1, 0, 0)
			"struck":
				a.receive_hit({kind = &"swing", push = Vector3(0, 0, -1), damage = 6.0, dir = Vector3(1, 0, 0), heavy = false, knock = 1.0, swing = 1, zone = &"torso", dtype = "cut", point = seat + Vector3.UP, attacker_id = 99})
			_:
				a.command(StringName(what), {"dir": Vector3(0, 0, 1)} if what == "dodge" else ({"pose": &""} if what == "sit" else {}))
		await _wait(a, 0.2)
		a.move_dir = Vector3.ZERO
		await _wait(a, 1.4)
		_ok("TS4", sat and _clear(a) and (what != "struck" or a.vitals.hp < hp), "%s: sat %s, stands at %s, hp %.0f of %.0f" % [what, sat, a.global_position - seat, a.vitals.hp, hp])
		a.queue_free()
	var over := _room(true)
	var o := _man(over + Vector3(0, 0, -0.8))
	await _wait(o, 0.3)
	o.take_seat(over, 0.0)
	var deep := -INF
	var hangs := 0.0
	var sinks := 0.0
	var where := ""
	for up in 2:
		for i in 240:
			o.tick(DT)
			for side: StringName in [&"foot_r", &"foot_l"]:
				var p := (o.rig.bones[side] as Node3D).global_position - over
				if o.on_seat() and p.z > -0.3 and p.z < 0.06:
					deep = maxf(deep, SEAT_H - p.y)
			var low := _over_floor(o, over)
			if low > hangs:
				hangs = low
				where = "%s at %.2f" % ["getting up" if up == 1 else "sitting down", o.bench._x if o.bench != null else 0.0]
			sinks = maxf(sinks, -low)
			await physics_frame
		if up == 0:
			o.leave_seat()
	_ok("TS11", _clear(o) and deep < PLANK, "over the bench and back: the lowest ankle over it was %.3f m above its top" % -deep)
	_ok("TS13", hangs < HANGS and sinks < SINKS, "one foot is on the floor all the way over and back, or he is on the seat: %.3f m over it at worst (%s), %.3f m in it" % [hangs, where, sinks])
	BenchSeat.floats = true
	hangs = 0.0
	o.take_seat(over, 0.0)
	for i in 240:
		o.tick(DT)
		hangs = maxf(hangs, _over_floor(o, over))
		await physics_frame
	BenchSeat.floats = false
	for h: float in [0.38, 0.44, 0.56]:
		var r := await _on_height(h)
		_ok("TS14", r[0] < HANGS and r[1] < SINKS and r[2] < HANGS and r[3] > -0.01 and r[3] < 0.16, "a seat of %.2f m: on the way %.3f m over the floor at worst and %.3f m in it; as he sits his soles are %.3f m from it, his hip %.3f m over the seat" % [h, r[0], r[1], r[2], r[3]])
	BenchSeat.bends = false
	for h: float in [0.44, 0.56]:                    # (the pose by itself is 4 cm over the floor on a bench of 0.44; on 0.38 the two errors cancel)
		var r := await _on_height(h)
		_ok("TS14", r[2] > HANGS, "planted, legs that do not bend are seen on a seat of %.2f m: %.3f m" % [h, r[2]])
	BenchSeat.bends = true
	_ok("TS13", hangs > HANGS, "planted, he floats, and the row sees it: %.3f m" % hangs)
	o.queue_free()
	for at_s: float in [0.3, 0.9, 1.4]:
		var mid := _room(true)
		var q := _man(mid + Vector3(0, 0, -0.8))
		await _wait(q, 0.3)
		q.take_seat(mid, 0.0)
		await _wait(q, at_s)
		var knee := (q.rig.bones[&"upper_leg_r"] as Node3D).rotation.x
		q.leave_seat()
		q.tick(DT)
		var jump := absf(angle_difference(knee, (q.rig.bones[&"upper_leg_r"] as Node3D).rotation.x))
		var r2 := await _wait(q, 2.2)
		_ok("TS11", _clear(q) and jump < 0.35 and float(r2.most) < MOST_M, "called back %.1f s after he began: stands at %s, his thigh turned %.2f in that tick, %.3f m in a tick" % [at_s, q.global_position - mid, jump, r2.most])
		q.queue_free()
	var held := _room(false)
	var h := _man(held + Vector3(0, 0, 1.5))
	await _wait(h, 0.2)
	h.move_dir = Vector3(0, 0, -1)
	h.take_seat(held, 0.0)
	await _wait(h, 3.0)
	var stayed := h.on_seat()
	h.move_dir = Vector3.ZERO
	await _wait(h, 0.1)
	h.move_dir = Vector3(0, 0, 1)
	await _wait(h, 1.2)
	_ok("TS5", stayed and h.bench == null and h.global_position.z > held.z + 0.6, "the key held: sat %s; pressed again: at %s" % [stayed, h.global_position - held])
	h.queue_free()
	var t := _room(true)
	var b := await _seated(t, t + Vector3(0.3, 0, -1.6))
	var sat_b := b.on_seat()
	var safe := b.stand_place()
	b.leave_seat()
	await _wait(b, 2.4)
	_ok("TS6", sat_b and _clear(b) and b.global_position.z < t.z - 0.3, "before a table: sat %s, stands at %s" % [sat_b, b.global_position - t])
	b.queue_free()
	await physics_frame                   # (he is gone only then, and stood a hand from there)
	await physics_frame
	var probe := _man(safe)
	await _wait(probe, 0.3)
	_ok("TS8", safe.distance_to(t) > 0.4 and probe.global_position.distance_to(safe) < 0.08 and not probe.test_move(probe.global_transform.translated(Vector3.UP * 0.06), Vector3.ZERO), "a save on the bench writes %s, there he stands at %s" % [safe - t, probe.global_position - t])
	probe.queue_free()
	var c := _room(true)
	var d := await _seated(c, c + Vector3(0.3, 0, -1.6))
	var was := d.bench.came_from
	_box(Vector3(_at - 2.5, 0, -1.35), Vector3(_at + 2.5, 2.2, -0.35))      # somebody has put a dresser behind him
	_box(Vector3(_at - 2.5, 0, -0.35), Vector3(_at - 0.42, 2.2, 0.5))
	_box(Vector3(_at + 0.42, 0, -0.35), Vector3(_at + 2.5, 2.2, 0.5))
	_box(Vector3(_at - 2.5, 0, 0.8), Vector3(_at + 2.5, 2.2, 1.7))
	await physics_frame
	d.leave_seat()
	await _wait(d, 2.4)
	_ok("TS6", _clear(d) and d.global_position.distance_to(was) < 0.1, "hemmed in: stands at %s, came from %s" % [d.global_position - c, was - c])
	d.queue_free()
	var e := _room(false)
	var f := await _seated(e, e + Vector3(0, 0, 1.4))
	f.global_position = e + Vector3(4, 0.05, 3)
	await _wait(f, 0.4)
	_ok("TS7", _clear(f) and f.global_position.distance_to(e + Vector3(4, 0, 3)) < 0.1, "set down elsewhere: at %s" % (f.global_position - e))
	f.queue_free()
	var g := _room(false)
	var k := await _seated(g, g + Vector3(0, 0, 1.4))
	for i in 60:                               # (no single blow fells a player)
		if not k.is_down():
			k.receive_hit({kind = &"swing", push = Vector3(0, 0, -1), damage = 40.0, dir = Vector3(1, 0, 0), heavy = true, knock = 1.0, swing = 1, zone = &"torso", dtype = "cut", point = g + Vector3.UP, attacker_id = 99 + i})
		await _wait(k, 0.05)
	await _wait(k, 1.6)
	_ok("TS7", k.is_down() and k.bench == null and absf(k.global_position.y) < 0.08 and k.global_position.distance_to(g) > 0.4, "beaten down: %s, at %s" % [k.is_down(), k.global_position - g])
	_ok("TS9", not k.take_seat(g, 0.0), "down he takes no seat")
	k.queue_free()
	var m := _man(g + Vector3(0, 0, 3))
	await _wait(m, 0.2)
	m.command(&"attack_press", {"dir": &"right"})
	await _wait(m, 0.1)
	_ok("TS9", not m.take_seat(g, 0.0), "in a blow he takes no seat (%s)" % m.fsm.state)
	m.queue_free()
	var p := _man(g + Vector3(0, 0.0, 0.0))
	await _wait(p, 0.5)
	_ok("TS10", p.global_position.distance_to(g) > 0.03, "without it he does not stay there: %s" % (p.global_position - g))
	print("test_take_seat: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)
