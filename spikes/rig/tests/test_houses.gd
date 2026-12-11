extends SceneTree
## Walk-through test of generated v2 cottages with the RELEASE player controller (docs/WALKABILITY.md,
## "physics"). The geometric harness (game/tools/walkability.gd) models the capsule; this one drives the
## real PlayerController/RigActor (step-up, capsule, floor snap) over the real voxel collision:
##   door    street -> up the front steps -> 10 voxels inside the doorway (the keep-clear zone is 14
##           deep and the capsule's radius 4.5), walking only (no jump)
##   stair   foot -> upper floor -> foot, on the flight's centre line and 2-3 voxels to either side
##           (rubbing the wall or the balustrade side), walking only
##   npc     a villager standing 3 inside the doorway; the player walks in from the top step and the
##           villager makes way (NpcDummy.make_way)
## Run: godot --headless --path spikes/rig --fixed-fps 60 --script res://tests/test_houses.gd -- [n=24] [seed=2000]
##      [only=2003,2009] [kit=overworld]   (the village house: seed=70 n=1 kit=overworld)
## Exit code = failures. Writes res://tests/results_houses.json.

const S := 1.0 / 16.0
const OFFSETS := [0.0, -2.0, 2.0, -3.0, 3.0]
var P: PlayerController
var world: Node3D
var mat := StandardMaterial3D.new()
var fails := 0
var steered := 0             # legs where the walker, blocked on an off-centre line, steered to the centre
var tot := {houses = 0, door_ok = 0, stairs = 0, stair_runs = 0, stair_up_ok = 0, stair_down_ok = 0, npc_ok = 0, npc_runs = 0}
var detail: Array = []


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
	P.global_position = p
	P.velocity = Vector3.ZERO
	P.reset_physics_interpolation()


## Walks toward voxel-space waypoints (x, z), steering each frame; true if each is reached within tol.
## Walks through `points`. `centre` (optional, one per point): where a player blocked on the way to that
## point steers instead (a boxed flight holds the body within 1.5 voxels of its centre line: walking in
## at +-3 the player meets the newel post and steers in, as anyone would). Blocked = no progress for
## 20 frames.
func walk(points: Array, tol := 2.0, max_frames := 420, centre: Array = []) -> bool:
	for i in points.size():
		var q: Vector2 = points[i]
		var via: Array = []                # the steer-in path, once blocked: back to the centre line, then on
		var ok := false
		var best := INF
		var since := 0
		Input.action_press(&"move_forward")
		for f in max_frames:
			var v := P.global_position / S
			var d := Vector2(q.x - v.x, q.y - v.z)
			if d.length() < tol:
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
				continue
			P.cam_yaw = atan2(-d.x, -d.y)
			await physics_frame
		if not ok:
			_rel()
			return false
	_rel()
	for i in 8:
		await physics_frame
	return true


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var n := 24
	var seed0 := 2000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("seed="):
			seed0 = int(a.substr(5))
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = Array(a.substr(5).split(",")).map(func(x: String) -> int: return int(x))
	var kit := &"town"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kit="):
			kit = StringName(a.substr(4))
	var pal := VoxelPalette.new(kit)                   # kit=overworld: the village's palette (rig_village)
	for i in n:
		if only.is_empty() or (seed0 + i) in only:
			await _house(seed0 + i, pal)
	var ok := fails == 0
	tot.steered_in = steered
	print("HOUSES %s: %s" % ["PASS" if ok else "FAIL", JSON.stringify(tot)])
	var f := FileAccess.open("res://tests/results_houses.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({totals = tot, failures = fails, houses = detail}, "\t"))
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
	var rec := {seed = sd, storeys = plan.storeys}
	tot.houses += 1
	P = RigWorld.spawn_player(world, stand_at(dx, dz + 24, size.y, 0), PI, mat, mat)
	for i in 15:
		await physics_frame
	# 1. Street -> door -> inside, walking only.
	var door := await walk([Vector2(dx, dz + 6), Vector2(dx, dz - 4), Vector2(dx, dz - 10)])
	var vin := P.global_position / S
	door = door and absf(vin.y - G) < 2.5 and P.air_steps == 0
	rec.door = door
	if door:
		tot.door_ok += 1
	else:
		fails += 1
		print("  FAIL door %d: ended at %s (floor %d), step-ups %d, mantles %d" % [sd, vin.round(), G, P.ground_steps, P.air_steps])
	# 2. Stairs at offsets from the centre line.
	var stairs: Array = c.anchors.get(&"stairs", [])
	if not stairs.is_empty():
		var st: Dictionary = stairs[0]
		tot.stairs += 1
		var foot: Vector2 = Vector2(st.foot[0]) + Vector2(0.5, 0.5)
		var top: Vector2 = Vector2(st.top) + Vector2(0.5, 0.5)
		var runs: Array = []
		for off: float in OFFSETS:
			var up_pts: Array = []
			var dn_pts: Array = []
			var up_c: Array = []
			if st.kind == &"quarter":
				var land := Vector2(top.x + off * 0.5, foot.y + off * 0.5)   # the corner: half the offset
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
			for r in [0, 1, 2, 3, 4]:                  # the planner serves the foot within 3 (cottage_interior)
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
			var air0 := P.air_steps
			# The approach to the offset line at the foot is best effort (furniture near the foot can block
			# the exact point); the climb itself must succeed from wherever that leaves the player.
			await walk([up_pts[0]], 2.5, 120)
			var up := await walk(up_pts.slice(1), 2.5, 420, up_c.slice(1))
			var vu := P.global_position / S
			up = up and vu.y >= U - 1.5
			var dn := false
			if up:
				dn = await walk(dn_pts, 2.5, 420, [[foot]] if st.kind != &"quarter" else [[Vector2(top.x, foot.y)], [foot]])
				# Off the flight: at the foot point, on the floor or resting on the first nose (the foot is
				# 5.5 from the first tread and the capsule's radius 4.5).
				dn = dn and P.global_position.y / S < G + 4.5
			tot.stair_runs += 1
			if up:
				tot.stair_up_ok += 1
			if dn:
				tot.stair_down_ok += 1
			runs.append({off = off, up = up, down = dn, mantles = P.air_steps - air0})
			if not (up and dn):
				fails += 1
				print("  FAIL stair %d %s w%d off %+.0f: up %s down %s at %s (U %d)" % [sd, st.kind, st.width, off, up, dn, (P.global_position / S).round(), U])
		rec.stair = {kind = st.kind, width = st.width, runs = runs}
	# 3. A villager in the doorway makes way.
	place(stand_at(dx, dz + 4, G + 20, G - 3))
	for i in 8:
		await physics_frame
	var npc := RigWorld.spawn_dummy(world, stand_at(dx, dz - 3, G + 20, G - 3), 0.0, mat, mat, {}, 7, &"")
	for i in 15:
		await physics_frame
	var passed := await walk([Vector2(dx, dz - 10)], 2.5, 300)
	tot.npc_runs += 1
	rec.npc = passed
	if passed:
		tot.npc_ok += 1
	else:
		fails += 1
		print("  FAIL npc %d: player %s npc %s" % [sd, (P.global_position / S).round(), (npc.global_position / S).round()])
	detail.append(rec)
	print("H %d st %.1f door %s stair %s npc %s" % [sd, plan.storeys, door, str(rec.get("stair", {}).get("runs", []).map(func(r: Dictionary) -> String: return "%+.0f:%s%s" % [r.off, "U" if r.up else "u", "D" if r.down else "d"])), passed])
	world.queue_free()
	P = null
	await physics_frame
	await physics_frame
