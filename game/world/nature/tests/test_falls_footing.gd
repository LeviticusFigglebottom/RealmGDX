extends SceneTree
## The falls' cliff of grown rock (FallsRock) under a body's feet, in the valley as the game opens it. The man's own capsule is let down on
## every quarter of a metre round the falls, on each floor there is, and each place asks where he gets to from it: a step or a jump up,
## any way down, out of deep water onto a bank as the game lifts him.
##   FF1 nobody is stuck: every place leads out of the box, or where that measure finds no way (a notch between two steep faces) the game's
##       own man is put down there and works himself out, walking and jumping each way (planted: a pit with walls higher than a jump;
##       and a man who does not work himself free of a notch, RigActor._work_free)
##       The survey lets him down through every floor there is, so it put him into the rock too: its faces hold from outside only, and within
##       a bed he hung between them. The two places held on 30 December lay there, a metre and a third under the bed's top. FF4 has them.
##   FF2 the way up from the pool's bank to the stream above is there (planted: no jump and no step)
##   FF3 the rock is there to be stood on: feet rest on its beds, not in them (planted: without its body)
##   FF4 a place within the rock or up in the fork of a tree, to which no way leads, is one a man does not get into: from eight sides, from the ground or the rock there, walking and jumping (planted: without
##       the rock's body)
## godot --headless --fixed-fps 60 --path game --script res://world/nature/tests/test_falls_footing.gd

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FallsRock := preload("res://world/nature/falls_rock.gd")
const BOX := Rect2(-114.0, -206.0, 60.0, 60.0)
const CELL := 0.25
const RISE := 0.6                       # m a jump gains (RigActor.JUMP_V)
const WADE := 0.9                       # m of water he swims in
const LIFT := 1.0                       # m over the water to which he gets out (RigActor.LEAP_OVER)
const UPPER := 10.95
const POOL := -1.6

var fails := 0
var space: PhysicsDirectSpaceState3D
var body := CapsuleShape3D.new()
var wide := 0
var floors: Array = []                  # per cell: heights of his feet
var firm: Array = []                    # per cell: whether he stands there or slides
var in_tree := {}                      # cell * 8 + floor: what bears him there is a tree or a bush
var on_rock := 0
var world: Node3D
var rise := RISE


func _initialize() -> void:
	_run()


func _ok(good: bool, what: String) -> void:
	fails += int(not good)
	print("%s %s" % ["ok  " if good else "FAIL", what])


func _q(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), at + Vector3.UP * (body.height * 0.5))
	return q


func _free(at: Vector3) -> bool:
	return space.intersect_shape(_q(at), 1).is_empty()


func _at(c: int) -> Vector2:
	return BOX.position + Vector2(float(c % wide), floorf(float(c) / float(wide))) * CELL


## Lets him down everywhere.
func _survey() -> void:
	wide = int(BOX.size.x / CELL) + 1
	floors.clear()
	firm.clear()
	in_tree.clear()
	on_rock = 0
	for c in wide * wide:
		var p := _at(c)
		var hs := PackedFloat32Array()
		var fs := PackedByteArray()
		var from := 40.0
		for level in 5:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, from, p.y), Vector3(p.x, -12.0, p.y), 1)
			ray.hit_from_inside = false
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				break
			var y: float = (hit["position"] as Vector3).y
			from = y - 0.05
			for up: float in [1.0, 0.6, 0.3]:
				var at := Vector3(p.x, y + up, p.y)
				if not _free(at):
					continue
				var q := _q(at)
				q.motion = Vector3.DOWN * 1.6
				var far := space.cast_motion(q)
				var feet := at.y - 1.6 * far[0]
				if far[1] >= 1.0 or (hs.size() > 0 and absf(hs[hs.size() - 1] - feet) < 0.1):
					break
				q = _q(Vector3(p.x, at.y - 1.6 * far[1] - 0.01, p.y))
				var rest := space.get_rest_info(q)
				hs.append(feet)
				fs.append(1 if not rest.is_empty() and (rest["normal"] as Vector3).y >= cos(deg_to_rad(RigActor.SLOPE_MAX_ANGLE_DEG)) else 0)
				var who: Object = hit["collider"]
				if who is Node and String((who as Node).name).begins_with("Flora_"):
					in_tree[c * 8 + hs.size() - 1] = true
				on_rock += int(who is Node and (who as Node).name == &"FallsRockBody")
				break
		floors.append(hs)
		firm.append(fs)


## Whether he gets from floor `ka` of cell `a` to floor `kb` of cell `b`.
func _goes(a: int, ka: int, b: int, kb: int) -> bool:
	var pa := _at(a)
	var pb := _at(b)
	var ya: float = (floors[a] as PackedFloat32Array)[ka]
	var yb: float = (floors[b] as PackedFloat32Array)[kb]
	var water := UPPER if pa.y < -176.0 else POOL
	var most := ya + (rise if (firm[a] as PackedByteArray)[ka] == 1 else 0.02)
	if ya < water - WADE and ya > water - 6.0:
		most = maxf(most, water + LIFT)
	if yb > most:
		return false
	var y := maxf(ya, yb) + 0.04
	if not _free(Vector3(pa.x, y, pa.y)) or not _free(Vector3(pb.x, y, pb.y)):
		return false
	var q := _q(Vector3(pa.x, y, pa.y))             # (the whole way, not its middle only: with steps of 0.75 m he came through the rock's skin)
	q.motion = Vector3(pb.x - pa.x, 0.0, pb.y - pa.y)
	if space.cast_motion(q)[0] < 1.0:
		return false
	# ... and up from the one floor, down onto the other: he fell from a bed's top through its skin onto what lies within.
	for leg: Array in [[Vector3(pa.x, ya + 0.02, pa.y), y - ya - 0.02], [Vector3(pb.x, y, pb.y), yb + 0.02 - y]]:
		if absf(leg[1]) > 0.05:
			q = _q(leg[0])
			q.motion = Vector3(0.0, leg[1], 0.0)
			if space.cast_motion(q)[0] < 1.0:
				return false
	return true


## Every place from which one of `goals` (cell * 8 + floor) is reached.
func _reach(goals: PackedInt32Array) -> Dictionary:
	var got := {}
	var open := goals.duplicate()
	for g in goals:
		got[g] = true
	var n := 0
	while n < open.size():
		var b := open[n] >> 3
		var kb := open[n] & 7
		n += 1
		var bi := b % wide
		var bj := int(floorf(float(b) / float(wide)))
		for far: int in [1, 3]:
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var i := bi + di * far
					var j := bj + dj * far
					if (di == 0 and dj == 0) or i < 0 or j < 0 or i >= wide or j >= wide:
						continue
					var a := j * wide + i
					for ka in (floors[a] as PackedFloat32Array).size():
						var key := a * 8 + ka
						if not got.has(key) and _goes(a, ka, b, kb):
							got[key] = true
							open.append(key)
	return got


## Whether he is within the rock: over him is its skin, and from beneath it is not there (the beds' faces hold from outside only).
func _within(p: Vector3) -> bool:
	var mid := p + Vector3.UP * (body.height * 0.5)
	var sky := Vector3(p.x, 60.0, p.z)
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(sky, mid, 1)).is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, sky, 1)).is_empty()


## Every place a man gets to: let down out of the open sky onto anything but a tree, and from there on foot, jumping, falling, swimming.
func _entered() -> Dictionary:
	var got := {}
	var open := PackedInt32Array()
	for c in floors.size():
		for k in (floors[c] as PackedFloat32Array).size():
			var p := Vector3(_at(c).x, (floors[c] as PackedFloat32Array)[k], _at(c).y)
			var up := _q(p + Vector3.UP * 0.1)
			up.motion = Vector3.UP * 45.0
			if not in_tree.has(c * 8 + k) and not _within(p) and space.cast_motion(up)[0] >= 1.0:
				got[c * 8 + k] = true
				open.append(c * 8 + k)
	var n := 0
	while n < open.size():
		var a := open[n] >> 3
		var ka := open[n] & 7
		n += 1
		for far: int in [1, 3]:
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var i := a % wide + di * far
					var j := int(floorf(float(a) / float(wide))) + dj * far
					if (di == 0 and dj == 0) or i < 0 or j < 0 or i >= wide or j >= wide:
						continue
					var b := j * wide + i
					for kb in (floors[b] as PackedFloat32Array).size():
						if not got.has(b * 8 + kb) and _goes(a, ka, b, kb):
							got[b * 8 + kb] = true
							open.append(b * 8 + kb)
	return got


## Of these places, those a man gets into who comes at them from outside: from eight sides, walking and jumping, two seconds and a half.
func _broken_into(places: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mat := StandardMaterial3D.new()
	for p in places:
		var men: Array[RigActor] = []
		for turn in 8:
			var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(turn) / 8.0) * 1.6
			var down := PhysicsRayQueryParameters3D.create(Vector3(p.x + d.x, 60.0, p.z + d.z), Vector3(p.x + d.x, -12.0, p.z + d.z), 1)
			var hit := space.intersect_ray(down)
			while not hit.is_empty() and String((hit["collider"] as Node).name).begins_with("Flora_"):      # he comes over the ground: put down on the crown he was in the fork at once
				down.exclude = down.exclude + [hit["rid"]]
				hit = space.intersect_ray(down)
			if hit.is_empty():
				continue
			var a := RigWorld.spawn_actor(world, (hit["position"] as Vector3) + Vector3.UP * 0.4, 0.0, mat, mat, RigParts.villager(), &"blade", 7950 + turn)
			a.standalone = false
			a.collision_layer = 0
			men.append(a)
		var got := false
		for i in 150:
			for a in men:
				var to := Vector3(p.x - a.global_position.x, 0.0, p.z - a.global_position.z)
				a.move_dir = to.normalized() if to.length() > 0.1 else Vector3.ZERO
				a.want_jump = i % 20 == 10
				a.tick(1.0 / 60.0)
				got = got or a.global_position.distance_to(p) < 0.4
			await physics_frame
		for a in men:
			a.queue_free()
		await physics_frame
		if got:
			out.append(p)
	return out


func _edge(c: int) -> bool:
	var i := c % wide
	var j := int(floorf(float(c) / float(wide)))
	return i < 2 or j < 2 or i >= wide - 2 or j >= wide - 2


## [the places from which no way leads out, those of them within the rock or up in a tree's fork, where no way leads in]
func _stuck() -> Array[PackedVector3Array]:
	var goals := PackedInt32Array()
	for c in floors.size():
		if _edge(c):
			for k in (floors[c] as PackedFloat32Array).size():
				goals.append(c * 8 + k)
	var got := _reach(goals)
	var there := _entered()
	var out := PackedVector3Array()
	var shut := PackedVector3Array()
	for c in floors.size():
		for k in (floors[c] as PackedFloat32Array).size():
			if not got.has(c * 8 + k):
				var p := Vector3(_at(c).x, (floors[c] as PackedFloat32Array)[k], _at(c).y)
				if there.has(c * 8 + k) or not _within(p) and not in_tree.has(c * 8 + k):
					out.append(p)
				else:
					shut.append(p)
	return [out, shut]


## Of these places, those the man himself does not get a metre and a quarter away from.
func _held(places: PackedVector3Array, tell := false) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mat := StandardMaterial3D.new()
	for p in places:
		var free := false
		var how := ""
		for turn in 8:
			var a := RigWorld.spawn_actor(world, p + Vector3.UP * 0.05, 0.0, mat, mat, RigParts.villager(), &"blade", 7900)
			a.standalone = false
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * float(turn) / 8.0)
			for i in 150:                      # (out of a notch he works himself hand over hand: a second and more)
				a.move_dir = dir if i > 15 else Vector3.ZERO
				a.face_yaw = atan2(dir.x, dir.z)
				a.want_jump = i > 15 and i % 20 == 0
				a.tick(1.0 / 60.0)
				await physics_frame
				if Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() > 1.25:
					free = true
					break
			var by := ""                             # what he touches: whose, how steep, and the steps he made in the air
			for t in a.get_slide_collision_count():
				var hit := a.get_slide_collision(t)
				var who: Object = hit.get_collider()
				by += " %s %d deg" % [(who as Node).name if who is Node else &"?", roundi(rad_to_deg(acos(clampf(hit.get_normal().y, -1.0, 1.0))))]
			how += " [%s floor %s, hangs %.1f s, way %s, air steps %d, touches%s]" % [(a.global_position - p).snappedf(0.01), a.is_on_floor(), a._wedge_t, a._wedge_way, a.air_steps, by]
			a.queue_free()
			await physics_frame
			if free:
				break
		if not free:
			out.append(p)
			if tell and out.size() < 4:
				print("FAIL-LIST ", p, how)
	return out


## [places on the pool's banks, those of them that get up to the stream's level]
func _way_up() -> Array[int]:
	var goals := PackedInt32Array()
	for c in floors.size():
		for k in (floors[c] as PackedFloat32Array).size():
			if (floors[c] as PackedFloat32Array)[k] > UPPER and _at(c).y < -180.0:
				goals.append(c * 8 + k)
	var got := _reach(goals)
	var foot := 0
	var up := 0
	for c in floors.size():
		var p := _at(c)
		if p.x < -98.0 or p.x > -70.0 or p.y < -168.0 or p.y > -156.0:
			continue
		for k in (floors[c] as PackedFloat32Array).size():
			if (floors[c] as PackedFloat32Array)[k] < 1.0:
				foot += 1
				up += int(got.has(c * 8 + k))
	return [foot, up]


func _run() -> void:
	body.radius = RigActor.RADIUS
	body.height = RigActor.HEIGHT
	var dir := OS.get_user_data_dir().path_join("falls_footing")
	DirAccess.make_dir_recursive_absolute(dir)
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	world = Node3D.new()
	lv.add_child(world)
	space = root.world_3d.direct_space_state
	var rock := lv.world.overworld.find_child("FallsRockBody", true, false) as StaticBody3D
	_survey()
	var places := 0
	for hs: PackedFloat32Array in floors:
		places += hs.size()
	var both := _stuck()
	var doubt := both[0]
	var shut := both[1]
	print("     in doubt %s; where no way leads, within the rock or up a tree %s" % [doubt, shut])
	var stuck := await _held(doubt, true)
	for p in stuck:
		print("     held at %s" % p)
	var into := await _broken_into(shut)
	RigActor.works_free = false
	var wedged := await _held(doubt)
	RigActor.works_free = true
	var way := _way_up()
	var stood := on_rock
	rise = 0.02
	var lame := _way_up()
	rise = RISE
	# A pit, a metre inside, its walls a metre and a half high.
	var pit := StaticBody3D.new()
	pit.collision_layer = 1
	for side in 4:
		var o := pit.create_shape_owner(pit)
		var wall := BoxShape3D.new()
		wall.size = Vector3(2.0, 3.0, 0.3)
		pit.shape_owner_add_shape(o, wall)
		pit.shape_owner_set_transform(o, Transform3D(Basis(Vector3.UP, PI * 0.5 * float(side)), Basis(Vector3.UP, PI * 0.5 * float(side)) * Vector3(0.0, 0.0, 0.85)))
	lv.add_child(pit)
	pit.global_position = Vector3(-60.0, lv.world.landscape.voxel_field.surface_at(-60.0, -152.0), -152.0)
	if is_instance_valid(rock):
		rock.collision_layer = 0
	for _i in 3:
		await physics_frame
	var bare := await _broken_into(shut)
	_survey()
	var pitted := PackedVector3Array()
	for p in _stuck()[0]:
		if Vector2(p.x + 60.0, p.z + 152.0).length() < 1.0:
			pitted.append(p)
	var caught := await _held(pitted)
	_ok(places > 40000 and stuck.is_empty() and caught.size() > 0, "FF1 %d of %d places round the falls hold a man %s (%d looked into); planted, a pit: %d of %d" % [stuck.size(), places, stuck.slice(0, 12), doubt.size(), caught.size(), pitted.size()])
	_ok(wedged.size() > stuck.size(), "FF1 planted, he does not work himself free: %d of them hold him, %d with it %s" % [wedged.size(), stuck.size(), wedged.slice(0, 12)])
	_ok(way[1] > 0 and way[1] * 10 > way[0] * 9, "FF2 %d of %d places at the pool get up to the stream; planted, no jump: %d" % [way[1], way[0], lame[1]])
	_ok(is_instance_valid(rock) and stood > 500 and on_rock == 0, "FF3 %d places on the rock itself; planted, its body gone: %d" % [stood, on_rock])
	_ok(into.is_empty() and (shut.is_empty() or bare.size() > 0), "FF4 %d places lie within the rock itself or up a tree, where no way leads; men who come at them from outside get into %d %s; planted, the rock's body gone: into %d" % [shut.size(), into.size(), into, bare.size()])
	await Lib.close(self, lv)
	print("test_falls_footing: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)
