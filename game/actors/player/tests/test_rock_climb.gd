extends SceneTree
## Climbing a rough wall by key (RockFace, RigActor.take_rock; V75).
##   RK1  at a crag 4 m high, jump and forward: he takes it and stands on it at its end; leaning back 20 degrees and broken by
##        ribs too; in plate slower, or not at all if his wind does not reach
##   RK2  a hand or sole that holds stays where it holds and is ON the wall; the fist is at its hold, no shoulder leaves its socket
##   RK3  sideways he goes along it, round a blunt corner, and stops at its end
##   RK4  it tires: on a wall without end his wind runs out, he slips and falls; hanging still costs wind too
##   RK5  a smooth wall, a slope and a wall no host calls rough are not climbed; a low edge stays the ledge's
##   RK6  jump lets go; pulling down he stands on the ground again
##   RK7  taken up again in mid-wall (a load)
##   godot --headless --path game --script res://actors/player/tests/test_rock_climb.gd

const DT := 1.0 / 60.0
const SOCKET := 0.0635
const EAST := Vector3(1, 0, 0)

var _fails := 0
var _n := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 8200
var _at := 0.0
var _slip := 0.0
var _slid := 0.0
var _fist := 0.0
var _in_air := 0.0
var _most := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _box(size: Vector3, at: Vector3, yaw := 0.0, lean := 0.0, rough := true) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = size
	s.shape = x
	b.add_child(s)
	b.set_meta(&"rough_wall", rough)
	b.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), -lean), at)
	_root3.add_child(b)


## Ground, and a crag whose face is at _at + 1, `high` metres.
func _yard(high: float, lean := 0.0, rough := true) -> void:
	_at += 40.0
	_box(Vector3(24, 1, 24), Vector3(_at, -0.5, 0), 0.0, 0.0, false)
	if lean == 0.0:
		_box(Vector3(6, high, 8), Vector3(_at + 4.0, high * 0.5, 0), 0.0, 0.0, rough)
	else:
		_box(Vector3(12, high * 2.0, 8), Vector3(_at + 1.0 + (6.0 / cos(lean)), 0.0, 0), 0.0, lean, rough)
		_box(Vector3(6, 1, 8), Vector3(_at + 1.0 + high * tan(lean) + 3.0, high - 0.5, 0), 0.0, 0.0, false)


func _man(at: Vector3, kg := 0.0) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 8200
	a.set_swim_controller(_swim)
	_swim.ensure_slot(a.slot)
	(_swim._states[a.slot] as Dictionary)["armour_mass_kg"] = kg
	a.rough_wall = _rough
	return a


func _rough(_at_: Vector3, _nrm: Vector3, col: Object) -> bool:
	return bool(col.get_meta(&"rough_wall", false))


func _go(a: RigActor, s: float, dir: Vector3, until := Callable()) -> float:
	var held: Array[Vector3] = []
	var was := {}
	for i in int(s / DT + 0.5):
		a.move_dir = dir
		a.tick(DT)
		await physics_frame
		for b: StringName in [&"upper_arm_l", &"upper_arm_r"]:
			_slip = maxf(_slip, ((a.rig.bones[b] as Node3D).position - (a.rig.rest[b] as Vector3)).length())
		var f := a.on_line.line as RockFace if a.on_line != null else null
		if f != null and a.on_line.t > 0.7:
			for k in 4:
				if f.off(k) > 0.0:
					continue
				if held.size() == 4 and held[k] != Vector3.INF:
					_slid = maxf(_slid, held[k].distance_to(f.holds[k]))
				var hit := f.wall(f.of(f.holds[k]).y, f.of(f.holds[k]).x)
				if not hit.is_empty():
					_in_air = maxf(_in_air, (hit.position as Vector3).distance_to(f.holds[k]))
				if k < 2:
					var fist := (a.rig.bones[&"hand_r" if k == 0 else &"hand_l"] as Node3D).global_transform * Vector3(0, -2.0 / 16.0, 0)
					_fist = maxf(_fist, fist.distance_to(f.holds[k]))
			held.clear()
			for k in 4:
				held.append(f.holds[k] if f.off(k) == 0.0 else Vector3.INF)
		else:
			held.clear()
		for b: StringName in [&"hand_l", &"hand_r", &"foot_l", &"foot_r", &"head"]:
			var p := (a.rig.bones[b] as Node3D).global_position
			if was.has(b) and f != null:
				_most = maxf(_most, p.distance_to(was[b] as Vector3))
			was[b] = p
		if until.is_valid() and bool(until.call()):
			return float(i) * DT
	return -1.0


## Up to the wall and hold of it.
func _take(a: RigActor) -> bool:
	await _go(a, 1.2, EAST, func() -> bool: return a.is_on_wall())
	a.command(&"jump", {})
	await _go(a, 0.02, EAST)
	if OS.has_environment("RK_TRACE"):
		for up: float in [0.4, 0.7, 1.0, 1.3, 1.5]:
			var from := a.global_position + Vector3.UP * up
			var h := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + EAST, 1, [a.get_rid()]))
			print("   ", up, " ", h.get("position"), " ", h.get("normal"), " line ", a.on_line, " at ", a.global_position, " vy ", a.velocity.y)
	await _go(a, 0.13, EAST)
	return a.on_line != null


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(_p: Vector3) -> float: return -INF)
	await physics_frame
	for row: Array in [["a crag 4 m", 0.0, 0.0], ["leaning back 20 degrees", deg_to_rad(20.0), 0.0], ["broken by ribs", 0.0, 0.0], ["in plate", 0.0, 40.0]]:
		var high := 2.6 if float(row[2]) > 0.0 else 4.0
		_yard(high, row[1])
		if String(row[0]).contains("ribs"):
			for k in 6:
				_box(Vector3(0.3, 0.35, 8), Vector3(_at + 1.07, 0.6 + k * 0.62, 0), 0.0, 0.2)
		var a := _man(Vector3(_at, 0.02, 0), row[2])
		await physics_frame
		var took := await _take(a)
		if not took:
			print("   at %s from %.1f, climb %s, on wall %s" % [a.global_position, _at, a.climb, a.is_on_wall()])
		var up := await _go(a, 24.0, EAST, func() -> bool: return not a.climbing())
		await _go(a, 0.3, EAST)
		_ok("RK1", took and up > 0.0 and absf(a.global_position.y - (5.48 if float(row[1]) > 0.0 else high)) < 0.15 and a.vitals.stamina > 0.0, "%s: taken %s, up after %.1f s, he stands at %.2f with %.0f wind" % [row[0], took, up, a.global_position.y, a.vitals.stamina])
		a.queue_free()
	_ok("RK2", _slid < 0.001 and _in_air < 0.03, "a hold slides %.4f m at most and is %.3f m off the wall" % [_slid, _in_air])
	_ok("RK2", _fist < 0.09 and _slip <= SOCKET, "a fist is %.3f m from its hold, a shoulder %.3f m out" % [_fist, _slip])
	_ok("RK2", _most < 0.11, "the furthest a limb goes in a tick: %.3f m" % _most)

	_yard(8.0)
	var c := _man(Vector3(_at, 0.02, 0))
	await physics_frame
	await _take(c)
	await _go(c, 1.5, EAST)
	var y0 := c.global_position.y
	await _go(c, 3.0, Vector3(0, 0, 1))
	_ok("RK3", c.on_line != null and c.global_position.z > 0.7 and absf(c.global_position.y - y0) < 0.12, "sideways 3 s: %.2f m along, %.2f m up or down" % [c.global_position.z, c.global_position.y - y0])
	c.vitals.stamina = c.vitals.max_stamina
	await _go(c, 6.0, Vector3(0, 0, 1))
	c.vitals.stamina = c.vitals.max_stamina
	await _go(c, 6.0, Vector3(0, 0, 1))
	_ok("RK3", c.on_line != null and c.global_position.z < 4.1, "at its end he stops: %.2f of 4" % c.global_position.z)
	c.command(&"jump", {})
	await _go(c, 1.6, Vector3.ZERO)
	_ok("RK6", c.on_line == null and c.global_position.y < 0.1, "jump lets go: he is at %.2f" % c.global_position.y)
	c.queue_free()

	_yard(60.0)
	var d := _man(Vector3(_at, 0.02, 0))
	await physics_frame
	await _take(d)
	await _go(d, 1.0, EAST)
	var w0 := d.vitals.stamina
	await _go(d, 2.0, Vector3.ZERO)
	_ok("RK4", d.on_line != null and d.vitals.stamina < w0 - 1.0, "hanging still for 2 s costs %.1f wind" % (w0 - d.vitals.stamina))
	await _go(d, 2.5, -EAST, func() -> bool: return d.on_line == null)
	await _go(d, 0.4, Vector3.ZERO)
	_ok("RK6", d.on_line == null and d.global_position.y < 0.1, "pulling down he stands on the ground: %.2f" % d.global_position.y)
	d.vitals.stamina = d.vitals.max_stamina
	d.global_position = Vector3(_at + 0.4, 0.02, 0)
	await _take(d)
	var top := [0.0]
	var fell := await _go(d, 60.0, EAST, func() -> bool: top[0] = maxf(top[0], d.global_position.y); return d.on_line == null)
	_ok("RK4", fell > 0.0 and float(top[0]) > 5.0 and float(top[0]) < 14.0, "a wall without end: %.1f m up after %.1f s his hands slip" % [top[0], fell])
	await _go(d, 3.0, Vector3.ZERO)
	d.queue_free()

	for row: Array in [["a smooth wall", 6.0, 0.0, false], ["a slope of 55 degrees", 6.0, deg_to_rad(35.0), true]]:
		_yard(row[1], row[2], row[3])
		var s := _man(Vector3(_at, 0.02, 0))
		await physics_frame
		var t := await _take(s)
		_ok("RK5", not t, "%s: taken %s" % [row[0], t])
		s.queue_free()
	_yard(1.2)
	var l := _man(Vector3(_at, 0.02, 0))
	await physics_frame
	await _take(l)
	var by_ledge := l.on_line == null
	await _go(l, 2.0, EAST)
	_ok("RK5", by_ledge and l.global_position.y > 1.1, "an edge at 1.2 m stays the ledge's: he is at %.2f" % l.global_position.y)
	l.queue_free()

	_yard(8.0)
	var r := _man(Vector3(_at + 0.64, 3.0, 0))
	await physics_frame
	r.hangs_to = EAST                             # (as ValleyWater.restore_body sets it)
	r.hangs_t = 0.5
	await _go(r, 0.05, Vector3.ZERO)
	_ok("RK7", r.on_line != null, "in mid-wall he has it again")
	await _go(r, 1.0, Vector3.ZERO)
	_ok("RK7", r.on_line != null and absf(r.global_position.y - 3.1) < 0.15, "and hangs at %.2f" % r.global_position.y)
	r.queue_free()
	var q := _man(Vector3(_at + 0.64, 3.0, 2.0))
	await _go(q, 1.6, Vector3.ZERO)
	_ok("RK7", q.on_line == null and q.global_position.y < 0.1, "planted, without it he falls: %.2f" % q.global_position.y)
	q.queue_free()
	print("ROCK CLIMB: %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(_fails)
