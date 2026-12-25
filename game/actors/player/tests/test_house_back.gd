extends SceneTree
## The `_step_up` wall-normal gate in game/ (port of spikes/rig/tests/test_houses.gd's stair legs, house 2005 walked
## BACKWARDS; WALKABILITY.md "Physics walk-through"). A v2 cottage is built into a bare world with the game's
## PlayerController (Input actions, the real path) driving its RigActor; the walker climbs the stair and comes back
## down at lateral offsets 0, +-2, +-3, +-4 from the flight's centre line. A leg that needed a mantle (an air step:
## RigActor.air_steps) fails, and so does a leg that does not get up or down.
## Falling back off the stair's foot walking backwards against the wall behind it, the old step-up treated that wall
## as a ledge and hopped 3 voxels toward where the body wanted to go (1 mantle at each of -4 and +4 in the spike).
## The fix climbs only a wall in the way (rig_actor.gd `_step_up`: wall normal . wanted direction <= 0.3).
## In game/ the stair legs alone do not reach that case (the game's backpedal is 0.75x walking speed: 504 of 504
## legs, 0 mantles, with or without the fix), so the gate also builds it directly ("wall behind"): a body in the
## air 1 voxel over the floor, carried back against a wall behind it, wanting to go the other way, with a 3-voxel
## tread just ahead. The old step-up lifted it onto the tread from the air (a mantle); now it lands and steps up
## from the floor (a ground step).
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_house_back.gd -- [only=2005]
##      [modes=back] [n=1] [seed=2005]
## Exit code = failures (0 = PASS).

const S := 1.0 / 16.0
const OFFSETS := [0.0, -2.0, 2.0, -3.0, 3.0, -4.0, 4.0]
var P: PlayerController
var A: RigActor
var world: Node3D
var mat := StandardMaterial3D.new()
var fails := 0
var steered := 0
var tot := {houses = 0, stairs = 0, stair_runs = 0, stair_up_ok = 0, stair_down_ok = 0, stair_mantles = 0}
var modes: Array = [&"back"]
var _keys: Array = []
var _back := false
var _ctx := ""
var _end := Vector3.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _rel() -> void:
	for a in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"jump", &"dodge", &"crouch"]:
		Input.action_release(a)


func stand_at(x: float, z: float, ytop: float, ybot: float) -> Vector3:
	var space := world.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, ytop, z) * S, Vector3(x, ybot, z) * S, 1))
	if hit.is_empty():
		return Vector3.INF
	var feet: Vector3 = hit.position + Vector3(0, 0.01, 0)
	var sq := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	sq.shape = cap
	sq.collision_mask = 1
	for h in 9:
		var f := feet + Vector3(0, h * S, 0)
		sq.transform = Transform3D(Basis(), f + Vector3(0, RigActor.HEIGHT * 0.5 + 0.01, 0))
		if space.intersect_shape(sq, 1).is_empty():
			return f
	return Vector3.INF


func place(p: Vector3) -> void:
	A.global_position = p
	A.velocity = Vector3.ZERO
	A.reset_physics_interpolation()


## Walks toward voxel-space waypoints (x, z), steering each frame (as spikes/rig/tests/test_houses.gd walk()).
func walk(points: Array, tol := 2.0, max_frames := 420, centre: Array = [], floor_y := -INF) -> bool:
	for i in points.size():
		var q: Vector2 = points[i]
		var via: Array = []
		var ok := false
		var best := INF
		var since := 0
		Input.action_press(&"move_back" if _back else &"move_forward")
		for k in _keys:
			Input.action_press(k)
		for f in max_frames:
			var v := A.global_position / S
			var d := Vector2(q.x - v.x, q.y - v.z)
			var landed := i == points.size() - 1 and A.is_on_floor() and v.y < floor_y and d.length() < 8.0
			if (d.length() < tol and A.is_on_floor()) or landed:
				_end = A.global_position / S
				if not via.is_empty():
					q = via.pop_front()
					best = INF
					since = 0
					continue
				ok = true
				break
			if d.length() < best - 0.3:
				best = d.length()
				since = 0
			else:
				since += 1
			if since > 20 and i < centre.size() and q == points[i]:
				via = (centre[i] as Array).duplicate()
				q = via.pop_front()
				best = INF
				since = 0
				steered += 1
				print("  steer-in %s at %s" % [_ctx, (A.global_position / S).round()])
				continue
			P.cam_yaw = atan2(d.x, d.y) if _back else atan2(-d.x, -d.y)
			var a0 := A.air_steps
			var pb := A.global_position / S
			await physics_frame
			if A.air_steps > a0:
				print("    mantle %s: from %s to %s, target %s" % [_ctx, pb.snapped(Vector3.ONE * 0.1), (A.global_position / S).snapped(Vector3.ONE * 0.1), q])
		if not ok:
			_rel()
			return false
	_rel()
	for i in 8:
		await physics_frame
	return true


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var n := 1
	var seed0 := 2005
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("seed="):
			seed0 = int(a.substr(5))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(",")).map(func(x: String) -> int: return int(x))
		elif a.begins_with("modes="):
			modes = Array(a.substr(6).split(",")).map(func(x: String) -> StringName: return StringName(x))
	PlayerController._ensure_actions()
	await _wall_behind()
	var pal := VoxelPalette.new(&"town")
	for i in n:
		if "wall_only" in OS.get_cmdline_user_args():
			break
		if only.is_empty() or (seed0 + i) in only:
			await _house(seed0 + i, pal)
	if "wall_only" in OS.get_cmdline_user_args():
		print("HOUSE BACK %s (wall behind only)" % ("PASS" if fails == 0 else "FAIL"))
		quit(fails)
		return
	if tot.houses == 0 or tot.stairs == 0:
		fails += 1
		print("  FAIL no house with a stair was tested (seed=%d n=%d only=%s)" % [seed0, n, str(only)])
	if steered > 0:
		fails += steered
		print("  FAIL %d steer-ins: an off-centre walker was turned back at a flight" % steered)
	print("HOUSE BACK %s: %s" % ["PASS" if fails == 0 else "FAIL", JSON.stringify(tot)])
	quit(fails)


func _house(sd: int, pal: VoxelPalette) -> void:
	var plan := BuildingPlan.generate(sd, {}, pal)
	var ox := 40
	var oy := 12
	var oz := 30
	var top_y := oy + plan.plate + (int(plan.upper.get("h", 0)) + 8 if plan.storeys > 1.0 else 0) + 40
	var size := Vector3i(plan.length_x() + 80, top_y + 2, plan.length_z() + 3 * plan.bay + 80)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(size.x - 1, oy - 1, size.z - 1), pal.groups[&"dirt"][0])
	var c := CottageBuilder.new(vol, pal, plan, Vector3i(ox, oy, oz))
	c.build()
	world = Node3D.new()
	root.add_child(world)
	RigWorld.add_collision(world, vol.build_collision(Vector2i(0, 0), Vector2i(size.x, size.z), S, Vector3.ZERO))
	await physics_frame
	await physics_frame
	var G := oy + 7
	var U: int = c._y_up if c._up_h > 0 else -1
	var db := plan.door_bay()
	var a := c.x0 + db * plan.bay + 2
	var b := a + plan.bay - 3
	var dx := (a + b + 1) / 2.0
	var dz := float(c.z1)
	tot.houses += 1
	P = RigWorld.spawn_player(world, stand_at(dx, dz + 24, size.y, 0), PI, mat, mat)
	A = P.actor
	for i in 15:
		await physics_frame
	var stairs: Array = c.anchors.get(&"stairs", [])
	if stairs.is_empty():
		print("  house %d has no stair" % sd)
		world.queue_free()
		return
	var st: Dictionary = stairs[0]
	tot.stairs += 1
	var foot: Vector2 = Vector2(st.foot[0])
	var top: Vector2 = Vector2(st.top)
	for mode: StringName in modes:
		for off: float in OFFSETS:
			_keys = [&"sprint"] if mode == &"sprint" else ([&"crouch"] if mode == &"crouch" else [])
			_back = mode == &"back"
			_ctx = "%d %s %+.0f" % [sd, mode, off]
			var up_pts: Array = []
			var dn_pts: Array = []
			var up_c: Array = []
			if st.kind == &"quarter":
				var land := Vector2(top.x + off * 0.5, foot.y + off * 0.5)
				up_pts = [Vector2(foot.x, foot.y + off), land, Vector2(top.x + off, top.y)]
				up_c = [[foot], [foot, Vector2(top.x, foot.y)], [Vector2(top.x, foot.y), top]]
				dn_pts = [land, Vector2(foot.x, foot.y + off)]
			elif absf(top.x - foot.x) > absf(top.y - foot.y):
				up_pts = [Vector2(foot.x, foot.y + off), Vector2(top.x, top.y + off)]
				up_c = [[foot], [foot, top]]
				dn_pts = [Vector2(foot.x, foot.y + off)]
			else:
				up_pts = [Vector2(foot.x + off, foot.y), Vector2(top.x + off, top.y)]
				up_c = [[foot], [foot, top]]
				dn_pts = [Vector2(foot.x + off, foot.y)]
			var fs := Vector3.INF
			for r in [0, 1, 2, 3, 4]:
				for k in (1 if r == 0 else 8):
					var q: Vector2 = foot + Vector2(r, 0).rotated(k * TAU / 8.0)
					if fs == Vector3.INF:
						fs = stand_at(q.x, q.y, G + 20, G - 3)
						if fs != Vector3.INF and absf(fs.y / S - G) > 1.5:
							fs = Vector3.INF
			if fs == Vector3.INF:
				fails += 1
				print("  FAIL stair %d: no standing room at the foot %s" % [sd, foot])
				break
			place(fs)
			for i in 8:
				await physics_frame
			var on_line := stand_at(up_pts[0].x, up_pts[0].y, G + 20, G - 3)
			if on_line != Vector3.INF and absf(on_line.y / S - G) < 1.5:
				place(on_line)
			else:
				await walk([up_pts[0]], 1.5, 120)
			for i in 20:
				await physics_frame
			var air0 := A.air_steps
			var up := await walk(up_pts.slice(1), 2.5, 420, up_c.slice(1))
			var vu := A.global_position / S
			up = up and vu.y >= U - 1.5
			var dn := false
			if up:
				dn = await walk(dn_pts, 2.5, 420, [[foot]] if st.kind != &"quarter" else [[Vector2(top.x, foot.y)], [foot]], G + 2.0)
				dn = dn and _end.y < G + 4.5
			var mant := A.air_steps - air0
			tot.stair_runs += 1
			if up:
				tot.stair_up_ok += 1
			if dn:
				tot.stair_down_ok += 1
			tot.stair_mantles += mant
			if not (up and dn):
				fails += 1
				print("  FAIL stair %d %s w%d %s off %+.0f: up %s down %s at %s (U %d)" % [sd, st.kind, st.width, mode, off, up, dn, (A.global_position / S).round(), U])
			elif mant > 0:
				fails += 1
				print("  FAIL stair %d %s w%d %s off %+.0f: %d mantle(s) on the flight (walking only)" % [sd, st.kind, st.width, mode, off, mant])
			else:
				print("  ok stair %d %s w%d %s off %+.0f" % [sd, st.kind, st.width, mode, off])
			_keys = []
			_back = false
	world.queue_free()


## The wall-behind case, built directly: floor top at y 8, a wall for x < 20, a tread 3 voxels high from x 31.
## The body starts with its back to the wall (capsule touching it), its feet 1 voxel over the floor, falling and
## carried toward the wall (velocity -2 m/s in x), and wants to walk away from it (+x) facing the wall (walking
## backwards, as on the stair). Each of 4 starts (z offsets) runs 40 frames. A mantle (RigActor.air_steps) fails.
func _wall_behind() -> void:
	var size := Vector3i(64, 40, 40)
	var vol := VoxelVolume.new()
	vol.create(size)
	var pal := VoxelPalette.new(&"town")
	pal.apply_to(vol)
	var solid: int = pal.groups[&"dirt"][0]
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(size.x - 1, 7, size.z - 1), solid)          # floor, top y 8
	vol.fill_box(Vector3i(0, 8, 0), Vector3i(19, size.y - 1, size.z - 1), solid)          # wall, face x 20
	vol.fill_box(Vector3i(31, 8, 0), Vector3i(size.x - 1, 10, size.z - 1), solid)          # tread, top y 11
	world = Node3D.new()
	root.add_child(world)
	RigWorld.add_collision(world, vol.build_collision(Vector2i(0, 0), Vector2i(size.x, size.z), S, Vector3.ZERO))
	await physics_frame
	await physics_frame
	var mantles := 0
	var climbed := 0
	for k in 4:
		var a := RigWorld.spawn_actor(world, Vector3(20.0 + RigActor.RADIUS / S + 0.05, 9.0, 12.0 + 4.0 * k) * S, -PI * 0.5, mat, mat)
		a.face_yaw = -PI * 0.5                  # facing the wall (-x): moving +x is walking backwards
		await physics_frame
		a.global_position = Vector3(20.0 + RigActor.RADIUS / S + 0.05, 9.0, 12.0 + 4.0 * k) * S
		a.velocity = Vector3(-2.0, -1.0, 0.0)
		a.move_dir = Vector3(1, 0, 0)
		var air0 := a.air_steps
		var g0 := a.ground_steps
		for f in 40:
			a.move_dir = Vector3(1, 0, 0)
			await physics_frame
		var m := a.air_steps - air0
		mantles += m
		var on_tread := a.global_position.y / S > 10.5
		if on_tread:
			climbed += 1
		print("  wall behind %d: mantles %d, ground steps %d, ended at %s (on the tread %s)" % [k, m, a.ground_steps - g0, (a.global_position / S).snapped(Vector3.ONE * 0.1), on_tread])
		a.queue_free()
	if mantles > 0:
		fails += 1
		print("  FAIL wall behind: %d mantle(s): the step-up climbed a wall behind the body" % mantles)
	else:
		print("  ok wall behind: 0 mantles in 4 starts (%d of 4 then walked up onto the tread)" % climbed)
	world.queue_free()
	await physics_frame
