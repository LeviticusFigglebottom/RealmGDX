extends SceneTree
## The hero walks round a post, a trunk and somebody standing there, as a person does (HeroWay).
##   HW1  walked at a post, a trunk and a person, dead ahead and off the middle, and run at a trunk: he is by it, loses less than
##        LOST_S against an open way, and comes back to his line's direction
##   HW2  a wall met squarely stays a wall: he is not led along it; a corner he stands in is not left by itself
##   HW3  through a gap a body wide he goes straight
##   HW4  nobody is led off an edge: a post on a bridge without a rail does not put him in the river
##   HW5  behind his shield and against a locked foe his way is his own
##   HW6  no jerk: his heading never turns faster than TURN in a tick
##   HW7  planted: without the rule he still stands at the post
##   HW8  a stair a lane wide and a slope of 25 degrees are walked straight up; planted (a stair taken for a wall) he leaves it
##   godot --headless --path game --script res://actors/player/tests/test_hero_way.gd

const DT := 1.0 / 60.0
const LOST_S := 0.5
const TURN := 0.12

var _fails := 0
var _n := 0
var _root3: Node3D
var _ids := 7100
var _x := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _solid(shape: Shape3D, at: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	s.shape = shape
	b.add_child(s)
	_root3.add_child(b)
	b.global_position = at


func _box_of(size: Vector3) -> StaticBody3D:
	var x := BoxShape3D.new()
	x.size = size
	_solid(x, Vector3.ZERO)
	return _root3.get_child(_root3.get_child_count() - 1) as StaticBody3D


func _box(lo: Vector3, hi: Vector3) -> void:
	var x := BoxShape3D.new()
	x.size = hi - lo
	_solid(x, (lo + hi) * 0.5)


func _round(r: float, at: Vector3) -> void:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = 2.4
	_solid(c, at + Vector3.UP * 1.2)


func _man(at: Vector3, slot: int) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, 0.0, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = slot
	return a


## A fresh ground `wide` metres to each side; he stands at its south end and will go north (+z).
func _ground(wide := 5.0) -> RigActor:
	_x += 40.0
	_box(Vector3(_x - wide, -1, -3), Vector3(_x + wide, 0, 14))
	return _man(Vector3(_x, 0.02, 0), 0)


func _go(a: RigActor, s: float, run := false) -> Dictionary:
	var r := {turn = 0.0, side = 0.0, at6 = -1.0}
	var was := 0.0
	for i in int(s / DT):
		a.move_dir = Vector3(0, 0, 1)
		a.face_yaw = 0.0
		a.sprint = run
		a.tick(DT)
		r.turn = maxf(float(r.turn), absf(a._way.bend - was))
		was = a._way.bend
		r.side = maxf(float(r.side), absf(a.global_position.x - _x))
		if float(r.at6) < 0.0 and a.global_position.z > 6.0:
			r.at6 = i * DT
		await physics_frame
	return r


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	await physics_frame
	var free := _ground()
	await physics_frame
	var open_walk: float = (await _go(free, 5.0)).at6
	free.queue_free()
	free = _ground()
	await physics_frame
	var open_run: float = (await _go(free, 3.0, true)).at6
	free.queue_free()
	var worst := 0.0
	for row: Array in [["a post", 0.0], ["a post", 0.15], ["a post", -0.3], ["a trunk", 0.0], ["a trunk", 0.3], ["a trunk, at a run", 0.1], ["a person", 0.0], ["a person", -0.2]]:
		var a := _ground()
		var at := Vector3(_x + float(row[1]), 0.0, 3.5)
		var other: RigActor = null
		match String(row[0]):
			"a post":
				_box(at - Vector3(0.12, 0, 0.12), at + Vector3(0.12, 2.0, 0.12))
			"a person":
				other = _man(at + Vector3.UP * 0.02, -1)
				a.anim.ready = false
			_:
				_round(0.35, at)
		await physics_frame
		var run: bool = String(row[0]).ends_with("run")
		var r := await _go(a, 5.0, run)
		var lost: float = float(r.at6) - (open_run if run else open_walk)
		worst = maxf(worst, r.turn)
		_ok("HW1", float(r.at6) > 0.0 and lost < LOST_S and absf(a._way.bend) < 0.01 and float(r.side) < 1.2, "%s, %.2f m off the middle: by it after %.2f s, %.2f lost, %.2f m aside at most" % [row[0], row[1], r.at6, lost, r.side])
		a.queue_free()
		if other != null:
			other.queue_free()
	var w := _ground()
	_box(Vector3(_x - 5, 0, 3), Vector3(_x + 5, 3, 3.5))
	await physics_frame
	var rw := await _go(w, 3.0)
	_ok("HW2", float(rw.side) < 0.15, "a wall: %.2f m aside" % rw.side)
	w.queue_free()
	w = _ground()
	_box(Vector3(_x - 5, 0, 3), Vector3(_x + 5, 3, 3.5))
	_box(Vector3(_x + 0.5, 0, 0), Vector3(_x + 0.9, 3, 3))
	await physics_frame
	rw = await _go(w, 3.0)
	_ok("HW2", float(rw.side) < 0.2, "a corner: %.2f m aside" % rw.side)
	w.queue_free()
	var g := _ground()
	_box(Vector3(_x - 5, 0, 3), Vector3(_x - 0.42, 3, 3.4))
	_box(Vector3(_x + 0.42, 0, 3), Vector3(_x + 5, 3, 3.4))
	await physics_frame
	var rg := await _go(g, 5.0)
	_ok("HW3", float(rg.at6) > 0.0 and float(rg.side) < 0.1, "a gap of 0.84 m: through after %.2f s, %.2f m aside" % [rg.at6, rg.side])
	g.queue_free()
	var b := _ground(0.55)
	_box(Vector3(_x - 0.15, 0, 3), Vector3(_x + 0.15, 2, 3.3))
	await physics_frame
	var rb := await _go(b, 5.0)
	_ok("HW4", b.global_position.y > -0.1, "a post on a bridge 1.1 m wide: he is at %.2f, %.2f m aside" % [b.global_position.y, rb.side])
	b.queue_free()
	for what: String in ["shield", "locked"]:
		var a := _ground()
		_round(0.35, Vector3(_x, 0, 3.0))
		await physics_frame
		if what == "shield":
			a.command(&"block", {"on": true})
		else:
			a.rival_at = Vector3(_x, 0, 6)
		var r := await _go(a, 3.0)
		_ok("HW5", absf(a._way.bend) < 0.001 and float(r.side) < 0.3, "%s: %.2f m aside" % [what, r.side])
		a.queue_free()
	var f := _ground()
	var foe := _man(Vector3(_x, 0.02, 3.5), -1)
	f.anim.ready = true
	await physics_frame
	var rf := await _go(f, 3.0)
	_ok("HW5", float(rf.side) < 0.1 and f.global_position.z < 3.5, "his weapon up, he walks up to somebody, not round them: %.2f m aside" % rf.side)
	f.queue_free()
	foe.queue_free()
	_ok("HW6", worst < TURN, "his way turns %.3f rad in a tick at most" % worst)
	for what: String in ["stair", "slope", "planted"]:
		HeroWay.stairs = what != "planted"
		var a := _ground()
		if what == "slope":
			var q := _box_of(Vector3(3.0, 0.4, 7.0))
			q.rotation.x = -deg_to_rad(25.0)
			q.global_position = Vector3(_x, 0.0, 4.2)
		else:
			for i in 6:
				_box(Vector3(_x - 0.35, 0.0, 2.0 + 0.3 * i), Vector3(_x + 1.1, 0.25 * (i + 1), 6.0))
		await physics_frame
		var r := await _go(a, 2.9)
		if what == "planted":
			_ok("HW8", float(r.side) > 0.15, "planted, a stair is a wall: %.2f m aside" % r.side)
		else:
			_ok("HW8", float(r.side) < 0.05 and a.global_position.y > 1.0, "a %s: %.2f m aside, %.2f m up" % [what, r.side, a.global_position.y])
		a.queue_free()
	HeroWay.stairs = true
	HeroWay.on = false
	var p := _ground()
	_box(Vector3(_x - 0.12, 0, 3.4), Vector3(_x + 0.12, 2, 3.6))
	await physics_frame
	var rp := await _go(p, 5.0)
	_ok("HW7", float(rp.at6) < 0.0 or float(rp.at6) - open_walk > LOST_S, "planted, without the rule: by it after %.2f s (open way %.2f)" % [rp.at6, open_walk])
	HeroWay.on = true
	print("HERO WAY: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(0 if _fails == 0 else 1)
