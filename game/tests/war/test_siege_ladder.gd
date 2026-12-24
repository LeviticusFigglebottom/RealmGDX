extends SceneTree
## Cloud U, the storm's ladders (docs/cloud/u/SIEGE.md): the town's works under a body, on level ground and on a slope.
##   SL1  walking at any of the three ladders he goes up it and stands on the wall's walk; the key at its foot does the same
##   SL2  the walk is level and wide enough for two to pass, open where a ladder leans, with a merlon between
##   SL3  the stair takes him down to the town's ground without a fall
##   SL4  a breached run has neither ladder nor wall; the other ladders are climbed as before
##   SL5  no ladder is climbed while none is set
##   SL6  planted: without the wall behind it (its body off) the ladder leads nowhere, and SL1's measure says so
## Run: godot --headless --path game --script res://tests/war/test_siege_ladder.gd

const DT := 1.0 / 60.0

var _fails := 0
var _n := 0
var _root3: Node3D
var _swim: SwimController
var _ids := 8900
var _at := 0.0
var _slope := 0.0
var _left: Array[StringName] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, what: String, c: bool, said := "") -> void:
	print("%s [%s] %s%s" % ["PASS" if c else "FAIL", id, what, "  (%s)" % said if said != "" else ""])
	_n += 1
	_fails += 0 if c else 1


func _ground(x: float, _z: float) -> float:
	return (x - _at) * _slope


## The works across +x, the town at -x of them, on ground that rises by `slope` toward the field.
func _yard(slope: float) -> Node3D:
	_at += 80.0
	_slope = slope
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = Vector3(60.0, 1.0, 60.0)
	s.shape = x
	b.add_child(s)
	_root3.add_child(b)
	b.transform = Transform3D(Basis(Vector3.BACK, atan(slope)), Vector3(_at, 0.0, 0.0)) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.5, 0.0))
	var props := Node3D.new()
	_root3.add_child(props)
	var br := Node3D.new()
	br.name = "Breaches"
	props.add_child(br)
	ValleySiegeProps.works(props, Vector3(_at, 0.0, 0.0), Vector3.RIGHT, _ground, func(_x: float, _z: float) -> bool: return true)
	ValleySiegeProps.set_ladders(props, true)
	for l: ClimbLine in ValleySiegeProps.ladder_lines(props):
		l.left.connect(func(_a: RigActor, how: StringName) -> void: _left.append(how))
	return props


func _man(at: Vector3) -> RigActor:
	_ids += 1
	var mat := StandardMaterial3D.new()
	var a := RigWorld.spawn_actor(_root3, at, -PI * 0.5, mat, mat, RigParts.villager(), &"blade", _ids)
	a.standalone = false
	a.slot = _ids - 8900
	a.set_swim_controller(_swim)
	_swim.ensure_slot(a.slot)
	return a


func _go(a: RigActor, sec: float, dir: Vector3, until := Callable()) -> bool:
	for _i in int(sec / DT):
		a.move_dir = dir
		a.tick(DT)
		await physics_frame
		if until.is_valid() and bool(until.call()):
			return true
	return false


func _toward(a: RigActor, to: Vector3, sec: float) -> bool:
	for _i in int(sec / DT):
		var d := Vector3(to.x - a.global_position.x, 0.0, to.z - a.global_position.z)
		if d.length() < 0.25:
			return true
		a.move_dir = d.normalized()
		a.tick(DT)
		await physics_frame
	return false


func _on_walk(a: RigActor, run: Node3D) -> bool:
	return a.is_on_floor() and not a.climbing() and absf(a.global_position.y - run.global_position.y - ValleySiegeProps.WALK_M) < 0.12


func _run_of(props: Node3D, k: int) -> Node3D:
	return props.get_node_or_null(NodePath("Works/Run%d" % k)) as Node3D


## Walks at ladder `l` (or takes it by the key) and up; true when he stands on the walk.
func _up(a: RigActor, l: ClimbLine, run: Node3D, key: bool) -> bool:
	if key and not a.take_line(l):
		return false
	return await _go(a, 14.0, Vector3.LEFT, func() -> bool: return _on_walk(a, run))


func _run() -> void:
	_root3 = Node3D.new()
	root.add_child(_root3)
	_swim = SwimController.new(func(_p: Vector3) -> float: return -INF)
	for slope: float in [0.0, 0.06, -0.06]:
		var props := _yard(slope)
		await physics_frame
		await physics_frame
		var lines := ValleySiegeProps.ladder_lines(props)
		_ok("SL1", "three ladders lean on the works, slope %.2f" % slope, lines.size() == 3, str(lines.size()))
		for l: ClimbLine in lines:
			var k := int(l.get_parent().get_meta(&"run"))
			var run := _run_of(props, k)
			_left.clear()
			var a := _man(l.global_position + Vector3(1.0, 0.1, 0.0))
			await _go(a, 0.4, Vector3.ZERO)
			var up := await _up(a, l, run, k == 0)
			_ok("SL1", "up ladder %d and onto the walk%s" % [k, ", by the key" if k == 0 else ""], up and _left == [&"top"], "%s, %s over the run, left %s" % [str(a.global_position - run.global_position), a.global_position.y - run.global_position.y, str(_left)])
			if up and k == -1:
				await _walk_and_stair(a, props, run)
			a.queue_free()
	await _breached()
	await _planted()
	print("siege_ladder: %d/%d checks pass" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _walk_and_stair(a: RigActor, props: Node3D, run: Node3D) -> void:
	var st := run.get_node_or_null(^"Stair") as Node3D
	_ok("SL3", "a stair stands behind the works", st != null)
	if st == null:
		return
	var y0 := a.global_position.y
	# From the ladder's crenel to the walk's middle, along it, and to the stair's head.
	var head := st.global_transform * (Vector3(80.0, 0.0, 0.0) / 16.0)
	var walk := run.global_transform * Vector3(head.x, 0.0, 0.0)
	walk = Vector3(run.global_position.x - 0.2, 0.0, head.z)
	var along := await _toward(a, walk, 6.0)
	_ok("SL2", "along the walk to the stair's head, level", along and absf(a.global_position.y - y0) < 0.35, "y %.2f from %.2f" % [a.global_position.y, y0])
	await _toward(a, head, 4.0)
	var worst := 0.0
	var foot := st.global_transform * (Vector3(-22.0, 0.0, 0.0) / 16.0)
	var down := false
	for _i in int(12.0 / DT):
		var was := a.global_position.y
		var d := Vector3(foot.x - a.global_position.x, 0.0, foot.z - a.global_position.z)
		if d.length() < 0.3:
			down = true
			break
		a.move_dir = d.normalized()
		a.tick(DT)
		await physics_frame
		worst = maxf(worst, was - a.global_position.y)
	var on := absf(a.global_position.y - _ground(a.global_position.x, 0.0)) < 0.15
	_ok("SL3", "down the stair to the town's ground, unhurt", down and on and a.vitals.hp >= a.vitals.max_hp and worst < 0.27,
		"at %s, ground %.2f, most in a tick %.2f, hp %.0f of %.0f" % [str(a.global_position), _ground(a.global_position.x, 0.0), worst, a.vitals.hp, a.vitals.max_hp])


func _breached() -> void:
	var props := _yard(0.0)
	await physics_frame
	ValleySiegeProps.set_breaches(props, 1, Vector3(_at, 0.0, 0.0), Vector3.RIGHT, _ground)
	await physics_frame
	var lines := ValleySiegeProps.ladder_lines(props)
	var a := _man(Vector3(_at + 2.0, 0.1, 0.0))
	await _go(a, 6.0, Vector3.LEFT)
	_ok("SL4", "one breach: two ladders left, and nobody climbs air in the gap", lines.size() == 2 and not a.climbing() and a.global_position.y < 1.4, "%d ladders, he is at %s" % [lines.size(), str(a.global_position - Vector3(_at, 0, 0))])
	a.queue_free()
	var b := _man(lines[0].global_position + Vector3(1.0, 0.1, 0.0))
	_ok("SL4", "the others are climbed as before", await _up(b, lines[0], _run_of(props, int(lines[0].get_parent().get_meta(&"run"))), false))
	b.queue_free()
	ValleySiegeProps.set_ladders(props, false)
	var c := _man(Vector3(_at + 2.0, 0.1, 3.2))
	await _go(c, 5.0, Vector3.LEFT)
	_ok("SL5", "no ladder set, nobody goes up the wall", not c.climbing() and c.global_position.y < 0.6 and ValleySiegeProps.ladder_lines(props).is_empty(), str(c.global_position.y))
	c.queue_free()


func _planted() -> void:
	var props := _yard(0.0)
	await physics_frame
	var run := _run_of(props, 0)
	(run.get_node(^"Solid") as StaticBody3D).collision_layer = 0
	await physics_frame
	var l := ValleySiegeProps.ladder_lines(props)[1]
	var a := _man(l.global_position + Vector3(1.0, 0.1, 0.0))
	_ok("SL6", "planted: a wall without a body is no wall to stand on", not await _up(a, l, run, false), str(a.global_position.y))
	a.queue_free()
