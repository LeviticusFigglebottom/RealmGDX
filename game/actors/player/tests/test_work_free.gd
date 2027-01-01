extends SceneTree
## RigActor._work_free: who hangs between two faces too steep to stand on works himself out, and nobody climbs by it.
##   WF1 a player in a notch whose lip is no higher than a jump: from where he came to rest he tries eight ways, each with and without
##       jumping. He is free if within three seconds two neighbouring ways, one of them the open side, bring him to ground he stands on
##       and can walk on from; one way out of eight is held. A townsman tries nothing: on the one way he goes he gets out within four
##       seconds, or this frees him. The 66 degree notches are invented, the plant among them too. Level ground goes on behind their
##       lips since 30 December, evening: before there was the slanting end of a box and a drop, no ground anybody walks on. The two shapes
##       measured at the falls (ground of 58 and of 61 degrees against upright rock, 90 and 94) stand beside them as rows, not as the plant: as two plain faces they hold nobody, with
##       it or without. The plant that counts is on the real rock: test_falls_footing.gd, FF1.
##       Until 31 December a townsman was out when he was 0.9 m aside: on the way along the notch its end wall stops him at 0.78 m, standing
##       on the level ground behind the lip. Now he is out when he stands on ground he can walk on, as a player is, and 0.9 m aside is not enough.
##       A townsman who runs up the steep face (RigActor._step_up; MOTION's to cure) is not out by that: CLIMBED.
##       What the row asked before (until 30 December, midday): that a player gets out on EACH of three fixed ways, jumping. Two of them led
##       into the high wall and into the closed end: he had a floor there to jump from, was held by nothing and had only to turn round,
##       and WF4 forbids that it comes over one who walks into a wall. So it was a wrong question, not one too hard: what was asked of one
##       way is now asked of all, from the place of rest, and "out" is now ground to walk on, where 0.9 m aside was enough before.
##       With a drop of 3 m behind the lip in place of ground (the shape these rows had first) nobody is set over the drop, and he does
##       not stay for good: two ways bring him out, onto ground or off the edge on his own feet
##   WF2 out of a ring higher than a jump, out of a cleft that is shut all round, he does not get
##   WF4 it never comes over one who has ground he could walk away on: pressed into a wall, a corner, a gap too narrow for him, at a
##       doorpost, up a ledge, standing on a rim or on a beam, jumping there or not, for six seconds. Planted: a man in a notch among them, over him it comes
##   WF5 it is no way through: a wall a hand thick on the lip, a stride of ground behind it, a gate of bars: he stays before it.
##       Planted: the same notch without the wall, he stands on the ground behind
##   WF6 a fall ends where something holds him: he lands later with no speed he never had. Planted: without it he does
##   WF3 against the walls of the village, the falls' cliff, the gorge and three dungeons, pressed and jumping from three sides for
##       two and a half seconds, nobody gets more than a jump higher than he gets without it; planted, one who is drawn up his wall: he is told
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_work_free.gd

var _wait := 0.0                     # another wait for all of them (0: their own)
var _again := 0.0
const Lib := preload("res://tests/saves/home_land_lib.gd")
const JUMP := 0.62                   # m a jump gains (RigActor.JUMP_V)
const CLIMBED := 1.0                 # m over where he was let down (1.2 m over the notch's bottom): no lip here and no jump brings him there
const S := RigActor.S                # metres to a voxel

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
func _notch(at: Vector3, low_deg: float, lip: float, high_deg := -1.0) -> void:
	for side: float in [-1.0, 1.0]:
		var deg := low_deg if side < 0.0 or high_deg < 0.0 else high_deg
		var high := lip if side < 0.0 else maxf(4.0, lip + 1.0)
		var turn := Basis(Vector3.BACK, side * deg_to_rad(deg))
		var long := high / sin(deg_to_rad(deg))
		_box(at + turn * Vector3(side * long * 0.5, -0.5, 0.0), Vector3(long, 1.0, 4.0), turn)
	for end: float in [-1.0, 1.0]:
		_box(at + Vector3(0.0, 2.0, end * 1.4), Vector3(8.0, 14.0, 0.8))


## The ground that goes on level behind the lip of such a notch.
func _behind(at: Vector3, low_deg: float, lip: float) -> void:
	_box(at + Vector3(-lip / tan(deg_to_rad(low_deg)) - 3.0, lip - 0.5, 0.0), Vector3(6.0, 1.0, 4.0))


## Lets a man go at every place, walking at `dirs` and jumping, for `ticks`: [how far he got aside, how much higher he came, how he ended, how often he
## worked himself free, the ticks on end he stood on ground he can walk on]. `told`: that last is asked, and out of the notch he jumps no more.
func _go(at: PackedVector3Array, dirs: PackedVector3Array, ticks: int, player := false, drawn := false, told := false) -> Array:
	var men: Array[RigActor] = []
	assert(at.size() == dirs.size())
	for i in at.size():
		var a := RigWorld.spawn_actor(_host, at[i], 0.0, _mat, _mat, RigParts.villager(), &"blade", 7900 + i)
		a.collision_mask = 1
		a.collision_layer = 0
		a.standalone = false
		a.slot = 0 if player else -1
		a.wedge_wait = _wait
		a.wedge_again = _again
		men.append(a)
	var far := PackedFloat32Array()
	var high := PackedFloat32Array()
	var freed := PackedInt32Array()
	var how: Array[String] = []             # where each ended and on how many ticks he had a floor
	var on_floor := PackedInt32Array()
	var stood := PackedInt32Array()          # the longest he stood on ground he could walk on from
	var stands := PackedInt32Array()
	on_floor.resize(at.size())
	stood.resize(at.size())
	stands.resize(at.size())
	far.resize(at.size())
	high.resize(at.size())
	for t in ticks:
		for i in men.size():
			var a := men[i]
			a.move_dir = dirs[i] if t > 10 else Vector3.ZERO
			a.face_yaw = atan2(dirs[i].x, dirs[i].z)
			a.want_jump = t > 10 and t % 25 == 0 and (not told or Vector2(a.global_position.x - at[i].x, a.global_position.z - at[i].z).length() < RigActor.RADIUS * 2.0)
			a.tick(1.0 / 60.0)
			if drawn and i == 0:
				a.global_position.y += 0.03
				a.velocity.y = 0.0
			var d := a.global_position - at[i]
			on_floor[i] += int(a.is_on_floor())
			stands[i] = stands[i] + 1 if told and _walks_on(a, at[i]) else 0
			stood[i] = maxi(stood[i], stands[i])
			far[i] = maxf(far[i], Vector2(d.x, d.z).length())
			high[i] = maxf(high[i], d.y)
		await physics_frame
	for i in men.size():
		how.append("%s freed %d stood %d floor %d wall %d hangs %.2f way %d v %s" % [(men[i].global_position - at[i]).snappedf(0.01), men[i].freed, stood[i], on_floor[i], int(men[i].is_on_wall()), men[i]._wedge_t, men[i]._wedge_way.size(), men[i].velocity.snappedf(0.1)])
		freed.append(men[i].freed)
		men[i].free()
	await physics_frame
	return [far, high, how, freed, stood]


## Whether he stands on ground he can walk on from, away from `rest`: level under his middle, and half a metre on it goes on somewhere.
func _walks_on(a: RigActor, rest: Vector3) -> bool:
	if not a.is_on_floor() or Vector2(a.global_position.x - rest.x, a.global_position.z - rest.z).length() < RigActor.RADIUS * 2.0:
		return false
	var space := root.world_3d.direct_space_state
	var least := cos(a.floor_max_angle)
	var under := func(p: Vector3) -> bool:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN * 0.4, 1))
		return not hit.is_empty() and (hit["normal"] as Vector3).y > least
	if not under.call(a.global_position):
		return false
	for k in 8:
		var d := Vector3.LEFT.rotated(Vector3.UP, TAU * float(k) / 8.0) * 0.5
		if not a.test_move(a.global_transform.translated(Vector3.UP * 0.05), d) and under.call(a.global_position + d):
			return true
	return false


## A player let down at `drop` comes to rest without any help, then tries eight ways from there, the first the open side (-x), each with
## and without jumping, three seconds: [free, the ways that brought him out, where he rested].
func _tries(drop: Vector3, works: bool) -> Array:
	RigActor.works_free = false
	var one := RigWorld.spawn_actor(_host, drop, 0.0, _mat, _mat, RigParts.villager(), &"blade", 7800)
	one.collision_mask = 1
	one.collision_layer = 0
	one.standalone = false
	one.slot = 0
	for _t in 90:
		one.move_dir = Vector3.ZERO
		one.tick(1.0 / 60.0)
		await physics_frame
	var rest := one.global_position
	one.free()
	RigActor.works_free = works
	var men: Array[RigActor] = []
	for i in 16:
		var a := RigWorld.spawn_actor(_host, rest, 0.0, _mat, _mat, RigParts.villager(), &"blade", 7810 + i)
		a.collision_mask = 1
		a.collision_layer = 0
		a.standalone = false
		a.slot = 0
		a.wedge_wait = _wait
		a.wedge_again = _again
		men.append(a)
	var stood := PackedInt32Array()
	stood.resize(16)
	var out: Array[bool] = [false, false, false, false, false, false, false, false]
	for t in 180:
		for i in 16:
			var a := men[i]
			a.move_dir = Vector3.LEFT.rotated(Vector3.UP, TAU * float(i >> 1) / 8.0)
			a.face_yaw = atan2(a.move_dir.x, a.move_dir.z)
			a.want_jump = (i & 1) == 1 and t % 25 == 5
			a.tick(1.0 / 60.0)
			stood[i] = stood[i] + 1 if _walks_on(a, rest) else 0
			if stood[i] >= 6:
				out[i >> 1] = true
		await physics_frame
	for a in men:
		a.free()
	await physics_frame
	RigActor.works_free = true
	return [out[0] and (out[1] or out[7]), range(8).filter(func(k: int) -> bool: return out[k]), rest]


## The same notch with the slanting end of its lip and a drop behind it, no ground to stand on. A player held there tries the eight ways:
## [the ways that brought him out of it (onto ground, or off the edge on his own feet), where the rule set him with nothing under him].
func _by_the_drop(drop: Vector3) -> Array:
	var men: Array[RigActor] = []
	for i in 16:
		var a := RigWorld.spawn_actor(_host, drop, 0.0, _mat, _mat, RigParts.villager(), &"blade", 7830 + i)
		a.collision_mask = 1
		a.collision_layer = 0
		a.standalone = false
		a.slot = 0
		men.append(a)
	var out := {}
	var thrown: Array[Vector3] = []
	for t in 270:
		for i in 16:
			var a := men[i]
			var had := a.freed
			a.move_dir = Vector3.LEFT.rotated(Vector3.UP, TAU * float(i >> 1) / 8.0) if t >= 90 else Vector3.ZERO
			a.want_jump = (i & 1) == 1 and t % 25 == 5 and t >= 90
			a.tick(1.0 / 60.0)
			if a.freed > had and _void_under(a._wedge_way[-1]):
				thrown.append((a._wedge_way[-1] - drop).snappedf(0.01))
			if a.global_position.y < drop.y - 2.5 or _walks_on(a, drop):
				out[i >> 1] = true
		await physics_frame
	for a in men:
		a.free()
	await physics_frame
	return [out.keys(), thrown]


## Nothing within 1.2 m under a man's round foot there.
func _void_under(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var foot := CylinderShape3D.new()
	foot.radius = RigActor.RADIUS
	foot.height = 1.2
	q.shape = foot
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), p + Vector3.DOWN * 0.5)
	return root.world_3d.direct_space_state.intersect_shape(q, 1).is_empty()


## How fast a player is said to have fallen who hung three seconds in a cleft and then drops a metre onto a floor. `hung` false: who only drops it.
func _lands_with(held_by_it: bool, hung := true) -> float:
	if hung:
		_notch(Vector3(0, 40, 0), 66.0, 7.0)
	else:
		_box(Vector3(0, 40.3, 0), Vector3(6, 1, 6))
	await physics_frame
	RigActor.works_free = held_by_it
	var a := RigWorld.spawn_actor(_host, Vector3(0, 40.8, 0), 0.0, _mat, _mat, RigParts.villager(), &"blade", 7850)
	a.collision_mask = 1
	a.collision_layer = 0
	a.standalone = false
	a.slot = 0
	var told := PackedFloat32Array()
	a.landed.connect(func(_hit: float, speed: float) -> void: told.append(speed))
	for _t in 180:
		a.move_dir = Vector3.FORWARD if hung else Vector3.ZERO      # (pressed to its closed end; who hangs still has a floor now and then, and his fall begins anew)
		a.tick(1.0 / 60.0)
		await physics_frame
	a.move_dir = Vector3.ZERO
	for c: Node in _host.get_children():
		if c != a:
			c.free()
	_box(a.global_position + Vector3.DOWN * 1.5, Vector3(6, 1, 6))
	await physics_frame
	told.clear()
	for _t in 60:
		a.tick(1.0 / 60.0)
		await physics_frame
	a.free()
	for c: Node in _host.get_children():
		c.free()
	RigActor.works_free = true
	await physics_frame
	return told[0] if not told.is_empty() else -1.0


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
	await _rows()
	print("%s: %s" % [(get_script() as Script).resource_path.get_file().get_basename(), "PASS" if _fails == 0 else "%d FAILED" % _fails])
	quit(1 if _fails > 0 else 0)


## WF1, WF2, WF4, WF5: what is built here (test_work_free_notch.gd runs them).
func _notches() -> void:
	var at := PackedVector3Array()
	var ways := PackedVector3Array()
	var lips := [0.6, 0.8, 0.95, 7.0]
	for k in lips.size():
		var o := Vector3(float(k) * 14.0, 40.0, 0.0)
		_notch(o, 66.0, float(lips[k]))
		if k < 3:
			_behind(o, 66.0, float(lips[k]))
		_box(o + Vector3(0.0, -3.0, 0.0), Vector3(13.0, 1.0, 13.0))
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
			at.append(o + Vector3(0.0, 1.2, 0.0))
			ways.append(d)
	for player: bool in [true, false]:
		RigActor.works_free = false
		var bare: Array = await _go(at, ways, 240, player, false, not player)
		RigActor.works_free = true
		var got: Array = await _go(at, ways, 240, player, false, not player)
		var who := "a player" if player else "a townsman"
		var out: PackedFloat32Array = got[0]
		var was: PackedFloat32Array = bare[0]
		var up: PackedFloat32Array = got[1]
		var ran := range(9).filter(func(i: int) -> bool: return up[i] > CLIMBED)
		var stood: PackedInt32Array = got[4]
		var low := range(9).filter(func(i: int) -> bool: return stood[i] >= 6 and up[i] <= CLIMBED).size()
		if not player:
			_ok(low == 9, "WF1 %s gets out of %d of 9 notches on his own way: ticks he stood behind the lip %s, aside %s; up the steep face he ran, which is no way out, at %s" % [who, low, stood.slice(0, 9), out.slice(0, 9), ran])
			var held := range(9).filter(func(i: int) -> bool: return (bare[4] as PackedInt32Array)[i] < 6).size()
			_ok(held > 0, "WF1 planted: without it a townsman stays in %d of the 9" % held)
		for i in 9:
			if not player and (stood[i] < 6 or up[i] > CLIMBED):
				print("FAIL-LIST ", who, " notch ", i / 3, " way ", i % 3, ": ", (got[2] as Array)[i])
		var more := range(9, 12).filter(func(i: int) -> bool: return out[i] > maxf(was[i], 0.9) or (got[1] as PackedFloat32Array)[i] > maxf((bare[1] as PackedFloat32Array)[i], 0.0) + 0.7)
		var climbs := range(9, 12).filter(func(i: int) -> bool: return up[i] > CLIMBED)
		_ok(climbs.is_empty(), "WF2 %s runs up the faces of the cleft on ways %s (with it off: highest %s)" % [who, climbs, (bare[1] as PackedFloat32Array).slice(9)])
		_ok(more.is_empty(), "WF2 %s gets out of a cleft whose lip is 7 m up no better by it: aside %s, highest %s; without it %s, %s" % [who, out.slice(9), (got[1] as PackedFloat32Array).slice(9), was.slice(9), (bare[1] as PackedFloat32Array).slice(9)])
	for k in 3:
		var tried: Array = await _tries(Vector3(float(k) * 14.0, 41.2, 0.0), true)
		_ok(tried[0], "WF1 a player in the notch with a lip of %.2f: ways that bring him out (0 the open side) %s, he rested at %s" % [lips[k], tried[1], tried[2]])
	for c: Node in _host.get_children():
		c.free()
	# WF1, the drop behind the lip
	for lip: float in [0.6, 0.8, 0.95]:
		_notch(Vector3(0, 40, 0), 66.0, lip)
		_box(Vector3(0, 37, 0), Vector3(13, 1, 13))
		await physics_frame
		var by: Array = await _by_the_drop(Vector3(0, 41.2, 0))
		_ok((by[1] as Array).is_empty() and (by[0] as Array).size() >= 2, "WF1 a player in the notch of %.2f with a drop of 3 m behind it: he does not stay, ways out %s; set over the drop by it at %s" % [lip, by[0], by[1]])
		_ok(_void_under(Vector3(-2.5, 41, 0)) and not _void_under(Vector3(0, 40.4, 0)), "WF1 planted: a place over the drop is known for one")
		for c: Node in _host.get_children():
			c.free()
	# WF6
	var soft: float = await _lands_with(true)
	var hard: float = await _lands_with(false)
	var fair: float = await _lands_with(true, false)
	_ok(fair > 2.0 and soft > 0.0 and soft < fair + 1.0, "WF6 a player who hung for three seconds and drops a metre lands with %.1f m/s; who only drops it, with %.1f" % [soft, fair])
	_ok(hard > fair + 3.0, "WF6 planted: without it he lands with %.1f m/s" % hard)
	# WF1, planted: a lip of 1.0 m is 0.58 m over his feet as he hangs, a hand less than a jump, and without a floor he has none
	_notch(Vector3(0, 40, 0), 66.0, 1.0)
	_behind(Vector3(0, 40, 0), 66.0, 1.0)
	await physics_frame
	var helped: Array = await _tries(Vector3(0, 41.5, 0), true)
	var alone: Array = await _tries(Vector3(0, 41.5, 0), false)
	_ok(helped[0], "WF1 a player in the notch with a lip of 1.00: ways that bring him out %s, he rested at %s" % [helped[1], helped[2]])
	_ok(not alone[0], "WF1 planted: without it he is held there, ways out %s" % [alone[1]])
	for c: Node in _host.get_children():
		c.free()
	# WF1, the two shapes of the falls
	for shape: Array in [[58.0, 90.0], [61.0, 94.0]]:
		_notch(Vector3(0, 40, 0), shape[0], 0.6, shape[1])
		_box(Vector3(-4.0, 40.1, 0.0) - Vector3(0.6 / tan(deg_to_rad(shape[0])), 0, 0), Vector3(8.0, 1.0, 4.0))
		await physics_frame
		var free: Array = await _tries(Vector3(-0.1, 41.2, 0.0), true)
		_ok(free[0], "WF1 a player between ground of %d degrees and rock of %d: ways that bring him out %s, he rested at %s" % [shape[0], shape[1], free[1], free[2]])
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
	var press := PackedVector3Array([Vector3.LEFT, Vector3(-1, 0, -1).normalized(), Vector3.BACK, Vector3.ZERO, Vector3.ZERO, Vector3(-0.5, 0, 0.5).normalized(), Vector3.FORWARD, Vector3.FORWARD])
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
		RigActor.works_free = false                      # (a townsman steps up the high face behind him and is gone, with it and without: RigActor._step_up)
		var bare: Array = await _go(before, to_it, 360, player)
		RigActor.works_free = true
		var got: Array = await _go(before, to_it, 360, player)
		var out: PackedFloat32Array = got[0]
		var was: PackedFloat32Array = bare[0]
		_ok(range(3, 9).all(func(i: int) -> bool: return out[i] < maxf(1.2, was[i] + 0.5)), "WF5 %s does not come through a thin wall or a gate by it: aside %s, without it %s" % ["a player" if player else "a townsman", out.slice(3), was.slice(3)])
		_ok(range(3).any(func(i: int) -> bool: return out[i] > 1.2), "WF5 planted: with nothing between he is on the ground behind: %s" % out.slice(0, 3))
	for c: Node in _host.get_children():
		c.free()


func _rows() -> void:
	await _land()


## WF3 in the dungeons (test_work_free_crypt.gd, _barrow.gd, _sewer.gd; test_work_free_dungeons.gd is all three, longer than a cloud run may take).
func _dungeons(rows: Array = [["crypt", 3], ["barrow", 2], ["sewer", 3]]) -> void:
	for row: Array in rows:
		var rec := SiteDungeonRecord.from_dict({site_id = "walls_%s" % row[0], seed = 4100, kind = row[0], tier = row[1], size = "delve"})
		rec["size"] = "delve"
		var b := SiteDungeonBuilder.build_level(SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({})), 0)
		var vol: VoxelVolume = b["volume"]
		var body := StaticBody3D.new()
		var sz := vol.get_size()
		var skin := vol.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
		ValleySiteDungeons._as_shape(body, 0, skin)      # as the game mounts it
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
			print("FAIL-LIST %s: %d rooms, %d corners of the body, volume %s, from the first room's middle %s one sees %s" % [row[0], mids.size(), skin.size(), sz, m0, seen])
		var up: Array = []
		for k in range(0, places.size(), 40):
			up.append_array(await _climbers(places.slice(k, k + 40), sides.slice(k, k + 40)))
			print("WF3 %s: %d of %d places tried, %d climbed, %d s" % [row[0], mini(k + 40, places.size()), places.size(), up.size(), Time.get_ticks_msec() / 1000])
		_ok(up.is_empty() and places.size() > 60, "WF3 %s: %d times against its walls, nobody climbs one by it %s" % [row[0], places.size(), up.slice(0, 6)])
		body.free()


## WF3 in the village and at the falls' cliff.
func _land() -> void:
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
