extends SceneTree
## RigActor._work_free: who hangs between two faces too steep to stand on works himself out, and nobody climbs by it.
##   WF1 in a notch whose lip is no higher than a jump, player and townsman alike get out; planted, without it: held
##   WF2 out of a ring higher than a jump, out of a cleft that is shut all round, he does not get
##   WF4 it never comes over one who has ground he could walk away on: pressed into a wall, a corner, a gap too narrow for him, at a
##       doorpost, up a ledge, standing on a rim or on a beam, jumping there or not, for six seconds. Planted: a man in a notch among them, over him it comes
##   WF5 it is no way through: a wall a hand thick on the lip, a stride of ground behind it, a gate of bars: he stays before it.
##       Planted: the same notch without the wall, he stands on the ground behind
##   WF3 against the walls of the village, the falls' cliff, the gorge and three dungeons, pressed and jumping from three sides for
##       two and a half seconds, nobody gets more than a jump higher than he gets without it; planted, one who is drawn up his wall: he is told
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_work_free.gd

const Lib := preload("res://tests/saves/home_land_lib.gd")
const JUMP := 0.62                   # m a jump gains (RigActor.JUMP_V)
const S := 0.125

var _fails := 0
var _host := Node3D.new()
var _mat := StandardMaterial3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_fails += int(not good)
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _box(at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.transform = Transform3D(turn, at)
	_host.add_child(b)


## A notch along z: two faces of `deg` that meet at the height 0; the one at -x ends `lip` over it, the other goes on up. Its ends are shut.
func _notch(at: Vector3, deg: float, lip: float) -> void:
	for side: float in [-1.0, 1.0]:
		var high := lip if side < 0.0 else maxf(4.0, lip + 1.0)
		var turn := Basis(Vector3.BACK, side * deg_to_rad(deg))
		var long := high / sin(deg_to_rad(deg))
		_box(at + turn * Vector3(side * long * 0.5, -0.5, 0.0), Vector3(long, 1.0, 4.0), turn)
	for end: float in [-1.0, 1.0]:
		_box(at + Vector3(0.0, 2.0, end * 1.4), Vector3(8.0, 14.0, 0.8))


## Lets a man go at every place, walking at `dirs` and jumping, for `ticks`: [how far he got aside, how much higher he stood or hung at the end]
func _go(at: PackedVector3Array, dirs: PackedVector3Array, ticks: int, player := false, drawn := false) -> Array:
	var men: Array[RigActor] = []
	for i in at.size():
		var a := RigWorld.spawn_actor(_host, at[i], 0.0, _mat, _mat, RigParts.villager(), &"blade", 7900 + i)
		a.collision_mask = 1
		a.collision_layer = 0
		a.standalone = false
		a.slot = 0 if player else -1
		men.append(a)
	var far := PackedFloat32Array()
	var high := PackedFloat32Array()
	var freed := PackedInt32Array()
	var how: Array[String] = []             # where each ended and on how many ticks he had a floor
	var on_floor := PackedInt32Array()
	on_floor.resize(at.size())
	far.resize(at.size())
	high.resize(at.size())
	for t in ticks:
		for i in men.size():
			var a := men[i]
			a.move_dir = dirs[i] if t > 10 else Vector3.ZERO
			a.face_yaw = atan2(dirs[i].x, dirs[i].z)
			a.want_jump = t > 10 and t % 25 == 0
			a.tick(1.0 / 60.0)
			if drawn and i == 0:
				a.global_position.y += 0.03
				a.velocity.y = 0.0
			var d := a.global_position - at[i]
			on_floor[i] += int(a.is_on_floor())
			far[i] = maxf(far[i], Vector2(d.x, d.z).length())
			high[i] = maxf(high[i], d.y)
		await physics_frame
	for i in men.size():
		how.append("%s floor %d wall %d hangs %.2f way %d v %s" % [(men[i].global_position - at[i]).snappedf(0.01), on_floor[i], int(men[i].is_on_wall()), men[i]._wedge_t, men[i]._wedge_way.size(), men[i].velocity.snappedf(0.1)])
		freed.append(men[i].freed)
		men[i].free()
	await physics_frame
	return [far, high, how, freed]


## Places before walls: every `step` metres of `box` where a man has room, up to `most`; [places, ways to the wall].
func _walls(box: Rect2, step: float, most: int, tops: Callable) -> Array:
	var space := root.world_3d.direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = RigActor.RADIUS
	body.height = RigActor.HEIGHT
	var at := PackedVector3Array()
	var ways := PackedVector3Array()
	var x := box.position.x
	while x < box.end.x and at.size() < most:
		var z := box.position.y
		while z < box.end.y and at.size() < most:
			for y: float in tops.call(x, z):
				var foot := Vector3(x, y + 0.05, z)
				for k in 8:
					var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(k) / 8.0)
					var low := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 0.8, foot + Vector3.UP * 0.8 + d * step, 1))
					var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(foot + Vector3.UP * 1.9, foot + Vector3.UP * 1.9 + d * (step + 0.6), 1))
					if low.is_empty() or up.is_empty() or absf((low["normal"] as Vector3).y) > 0.72:
						continue
					var stand := (low["position"] as Vector3) - d * (RigActor.RADIUS + 0.15) - Vector3.UP * 0.75
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = body
					q.collision_mask = 1
					q.transform = Transform3D(Basis(), stand + Vector3.UP * (body.height * 0.5 + 0.03))
					if not space.intersect_shape(q, 1).is_empty():
						continue
					for lean: float in [-0.6, 0.0, 0.6]:
						at.append(stand)
						ways.append(d.rotated(Vector3.UP, lean))
					break
			z += step
		x += step
	return [at, ways]


## Of these, those that get higher by it than they would without: more than a jump.
func _climbers(at: PackedVector3Array, ways: PackedVector3Array, drawn := false) -> Array:
	RigActor.works_free = false
	var bare: Array = await _go(at, ways, 150, true)
	RigActor.works_free = true
	var with: Array = await _go(at, ways, 150, true, drawn)
	var out: Array = []
	for i in at.size():
		if (with[1] as PackedFloat32Array)[i] > maxf((bare[1] as PackedFloat32Array)[i], 0.0) + JUMP + 0.1:
			out.append([at[i].snappedf(0.01), snappedf((bare[1] as PackedFloat32Array)[i], 0.01), snappedf((with[1] as PackedFloat32Array)[i], 0.01)])
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.add_child(_host)
	# WF1, WF2
	var at := PackedVector3Array()
	var ways := PackedVector3Array()
	var lips := [0.6, 0.8, 0.95, 7.0]
	for k in lips.size():
		var o := Vector3(float(k) * 14.0, 40.0, 0.0)
		_notch(o, 66.0, float(lips[k]))
		_box(o + Vector3(0.0, -3.0, 0.0), Vector3(13.0, 1.0, 13.0))
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			at.append(o + Vector3(0.0, 1.2, 0.0))
			ways.append(d)
	for player: bool in [true, false]:
		RigActor.works_free = false
		var bare: Array = await _go(at, ways, 240, player)
		RigActor.works_free = true
		var got: Array = await _go(at, ways, 240, player)
		var who := "a player" if player else "a townsman"
		var out: PackedFloat32Array = got[0]
		var was: PackedFloat32Array = bare[0]
		var low := range(9).filter(func(i: int) -> bool: return out[i] > 0.9).size()
		var held := range(9).filter(func(i: int) -> bool: return was[i] < 0.9).size()
		_ok(low == 9, "WF1 %s gets out of %d of 9 notches %s; planted, without it %d of them hold him" % [who, low, out.slice(0, 9), held])
		_ok(held > 0, "WF1 planted: without it %s is held" % who)
		for i in 9:
			if out[i] <= 0.9:
				print("FAIL-LIST ", who, " notch ", i / 3, " way ", i % 3, ": ", (got[2] as Array)[i])
		var more := range(9, 12).filter(func(i: int) -> bool: return out[i] > maxf(was[i], 0.9) or (got[1] as PackedFloat32Array)[i] > maxf((bare[1] as PackedFloat32Array)[i], 0.0) + 0.7)
		_ok(more.is_empty(), "WF2 %s gets out of a cleft whose lip is 7 m up no better by it: aside %s, highest %s; without it %s, %s" % [who, out.slice(9), (got[1] as PackedFloat32Array).slice(9), was.slice(9), (bare[1] as PackedFloat32Array).slice(9)])
	for c: Node in _host.get_children():
		c.free()
	# WF4
	_box(Vector3(0, 39.5, 0), Vector3(40, 1, 40))
	_box(Vector3(-5.5, 41.5, 0), Vector3(1, 3, 12))                    # a wall, a corner
	_box(Vector3(0, 41.5, -5.5), Vector3(12, 3, 1))
	_box(Vector3(2.7, 41.5, 3), Vector3(5, 3, 0.3))                    # a gap of 0.4 m
	_box(Vector3(8.1, 41.5, 3), Vector3(5, 3, 0.3))
	_box(Vector3(12, 40.5, 0), Vector3(3, 1, 3))                       # a block to stand on the rim of
	_box(Vector3(16, 40.9, 0), Vector3(0.2, 0.2, 6))                   # a beam
	_box(Vector3(-12.05, 41.5, 3), Vector3(5, 3, 0.3))                 # a doorway of 0.9 m with a lintel
	_box(Vector3(-6.15, 41.5, 3), Vector3(5, 3, 0.3))
	_box(Vector3(-9.1, 42.5, 3), Vector3(0.9, 1.0, 0.3))
	_box(Vector3(-15, 40.6, -8), Vector3(3, 1.2, 3))                   # a ledge he climbs with his hands
	_notch(Vector3(0, 60, 0), 66.0, 0.6)
	var spots := PackedVector3Array([Vector3(-4.6, 40.05, 1), Vector3(-4.6, 40.05, -4.6), Vector3(5.4, 40.05, 2.4), Vector3(10.45, 41.05, 0), Vector3(16, 41.05, 0), Vector3(-9.4, 40.05, 2.4), Vector3(-15, 40.05, -5.9), Vector3(0, 61.2, 0)])
	var press := PackedVector3Array([Vector3.LEFT, Vector3(-1, 0, -1).normalized(), Vector3.BACK, Vector3.ZERO, Vector3.ZERO, Vector3(-0.5, 0, 0.5).normalized(), Vector3.FORWARD, Vector3.RIGHT])
	for player: bool in [true, false]:
		var got: Array = await _go(spots, press, 360, player)
		var n: PackedInt32Array = got[3]
		var never := n.slice(0, 7).count(0) == 7
		_ok(never, "WF4 %s: it comes over him so often at a wall, in a corner, before a gap, on a rim, on a beam, at a doorpost, on a ledge he climbs: %s %s" % ["a player" if player else "a townsman", n.slice(0, 7), "" if never else str(got[2])])
		_ok(n[7] > 0, "WF4 planted: in a notch it does, %d times" % n[7])
	for c: Node in _host.get_children():
		c.free()
	# WF5: the lip of a notch, ground behind it, and between them nothing, a thin wall, a gate of bars
	var lip_x := -0.6 / tan(deg_to_rad(66.0))
	var before := PackedVector3Array()
	var to_it := PackedVector3Array()
	for k in 3:
		var o := Vector3(float(k) * 14.0, 40.0, 0.0)
		_notch(o, 66.0, 0.6)
		_box(o + Vector3(lip_x - 3.0, 0.1, 0.0), Vector3(6.0, 1.0, 4.0))
		if k == 1:
			_box(o + Vector3(lip_x - 0.05, 2.1, 0.0), Vector3(0.1, 3.0, 4.0))
		elif k == 2:
			for q in 7:
				_box(o + Vector3(lip_x - 0.05, 2.1, -0.9 + 0.3 * float(q)), Vector3(0.05, 3.0, 0.05))
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			before.append(o + Vector3(0.1, 1.2, 0.0))
			to_it.append(d)
	for player: bool in [true, false]:
		var got: Array = await _go(before, to_it, 360, player)
		var out: PackedFloat32Array = got[0]
		_ok(range(3, 9).all(func(i: int) -> bool: return out[i] < 1.2), "WF5 %s does not come through a thin wall or a gate: aside %s" % ["a player" if player else "a townsman", out.slice(3)])
		_ok(range(3).any(func(i: int) -> bool: return out[i] > 1.2), "WF5 planted: with nothing between he is on the ground behind: %s" % out.slice(0, 3))
	for c: Node in _host.get_children():
		c.free()
	# WF3 dungeons
	for row: Array in [["crypt", 3], ["barrow", 2], ["sewer", 3]]:
		var rec := SiteDungeonRecord.from_dict({site_id = "walls_%s" % row[0], seed = 4100, kind = row[0], tier = row[1], size = "delve"})
		rec["size"] = "delve"
		var b := SiteDungeonBuilder.build_level(SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({})), 0)
		var vol: VoxelVolume = b["volume"]
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		var sz := vol.get_size()
		sh.set_faces(vol.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO))
		cs.shape = sh
		body.add_child(cs)
		_host.add_child(body)
		for _i in 3:
			await physics_frame
		var mids := PackedVector3Array()
		for r: Dictionary in (b["rooms"] as Dictionary).values():
			var c := Vector3i(r["centre"])      # (voxels of the volume)
			mids.append(Vector3(c) * S)
		var places := PackedVector3Array()
		var sides := PackedVector3Array()
		for m in mids:
			var got: Array = _walls(Rect2(m.x - 5.0, m.z - 5.0, 10.0, 10.0), 1.6, 9, func(_x: float, _z: float) -> Array: return [m.y])
			places.append_array(got[0])
			sides.append_array(got[1])
		if places.is_empty():
			var m0 := mids[0]
			var space := root.world_3d.direct_space_state
			var seen: Array = []
			for d: Vector3 in [Vector3.DOWN, Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
				seen.append(space.intersect_ray(PhysicsRayQueryParameters3D.create(m0 + Vector3.UP * 0.8, m0 + Vector3.UP * 0.8 + d * 30.0, 1)).get("position", "nothing"))
			print("FAIL-LIST %s: %d rooms, %d corners of the body, volume %s, from the first room's middle %s one sees %s" % [row[0], mids.size(), sh.get_faces().size(), sz, m0, seen])
		var up := await _climbers(places, sides)
		_ok(up.is_empty() and places.size() > 60, "WF3 %s: %d times against its walls, nobody climbs one by it %s" % [row[0], places.size(), up.slice(0, 6)])
		body.free()
	# WF3 village, cliff, gorge
	var dir := OS.get_user_data_dir().path_join("work_free")
	DirAccess.make_dir_recursive_absolute(dir)
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	for _i in 60:
		await physics_frame
	var ground := func(x: float, z: float) -> Array: return [lv.world.ground_y_at(x, z)]
	for w: Array in [["the village", Rect2(-70, -60, 140, 120), 3.0], ["the falls' cliff", Rect2(-112, -200, 56, 54), 1.6]]:
		var got: Array = _walls(w[1], w[2], 90, ground)
		var up := await _climbers(got[0], got[1])
		_ok(up.is_empty() and (got[0] as PackedVector3Array).size() > 60, "WF3 %s: %d times against its walls, nobody climbs one by it %s" % [w[0], (got[0] as PackedVector3Array).size(), up.slice(0, 6)])
		if w[0] == "the village":
			var told := await _climbers((got[0] as PackedVector3Array).slice(0, 3), (got[1] as PackedVector3Array).slice(0, 3), true)
			_ok(told.size() == 1, "WF3 planted: one of three is drawn up the wall, %d told" % told.size())
	await Lib.close(self, lv)
	print("test_work_free: %s" % ("PASS" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
