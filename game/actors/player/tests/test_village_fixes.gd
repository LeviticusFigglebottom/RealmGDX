extends SceneTree
## Gates for the M2 verifier's village findings (RigVillage, the slice region) with the real PlayerController.
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_village_fixes.gd -- [v1]
##   V1  walk between the trees: across each of the 4 densest 64-voxel forest cells (away from buildings) from 8
##       headings, 5 m, steering round what is in the way as a player does, no jumps; at most 1 in 10 may not get
##       through. The verifier's measure (5 s straight ahead without steering, v1: 21 of 26 stopped within 3 m) is
##       printed too: a straight line through any wood meets a trunk
##   V2  a body shoved into the thickest trunk is out of it within 12 frames (pushed out or caught by the safety net,
##       which only knew "1 m under the terrain top": one stood 18 voxels into a trunk for 900 frames)
##   V3  FallNet does not put a body back on a spot that did not hold: the second catch uses another spot (a village
##       body was respawned about 20 times at the same spot); a body in the ground with a bad spot in its ring is put
##       on a good one
## `v1` (control: the reference world) must FAIL V1.

const S := 1.0 / 16.0
const FallNetT := preload("res://actors/player/fall_net.gd")
var sc: RigVillage
var bld
var pc: PlayerController
var a0: RigActor
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	print(("    ok " if ok else "    x ") + msg)
	if not ok:
		fails += 1


func vox(w: Vector3) -> Vector3:
	return (w / S - Vector3(sc.OFF)).snapped(Vector3.ONE * 0.1)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func face(y: float) -> void:
	pc.cam_yaw = wrapf(y + PI, -PI, PI)
	pc.cam_pitch = 0.0


func place(c: Vector2, yaw := 0.0) -> void:
	a0.global_position = sc.at(c)
	a0.velocity = Vector3.ZERO
	a0.knock = Vector3.ZERO
	a0.rotation.y = yaw
	a0.face_yaw = yaw
	a0.reset_physics_interpolation()
	sc.teleported(a0.global_position, a0)
	face(yaw)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	_net_unit()
	sc = RigVillage.new()
	sc.v1 = "v1" in OS.get_cmdline_user_args()
	root.add_child(sc)
	bld = sc.builder
	pc = sc.pc
	a0 = pc.actor
	while not sc.collision_done() or not sc.spawned:
		await frames(10)
	await frames(10)
	var trunks := _trunk_columns()
	await _forest(trunks)
	await _in_trunk(trunks)
	print("VILLAGE FIXES: %s (%d failed); %s world; safety-net respawns %d" % ["PASS" if fails == 0 else "FAIL", fails, "v1" if sc.v1 else "v2", sc.respawns])
	quit(fails)


## Columns (voxel x, z) inside a tree trunk: solid at 12 and 20 over the ground with air 8 to either side at 12
## (the M2 verifier's density measure), away from the region's structures and the village house.
func _trunk_columns() -> Array:
	var boxes: Array = []
	for bb: Rect2i in bld.get("_struct_boxes"):
		boxes.append(bb.grow(10))
	var hb: Dictionary = bld.house_box()
	boxes.append(Rect2i(hb.x0 - 24, hb.z0 - 24, hb.x1 - hb.x0 + 48, hb.z1 - hb.z0 + 64))
	var out := []
	for z in range(0, bld.nz, 4):
		for x in range(0, bld.nx, 4):
			if boxes.any(func(bb: Rect2i) -> bool: return bb.has_point(Vector2i(x, z))):
				continue
			var g: int = bld.gh(x, z)
			if sc.solid_v(x, g + 12, z) and sc.solid_v(x, g + 20, z) and not sc.solid_v(x + 8, g + 12, z) and not sc.solid_v(x - 8, g + 12, z):
				out.append(Vector2i(x, z))
	return out


## Walks with the real controller toward a goal as a player would: straight at it, and when stopped for a quarter
## second, a half-second sidestep 50 degrees off (alternating sides), then at the goal again. No jumping.
func _walk_to(goal: Vector2, frames_max: int) -> float:
	var last := a0.global_position
	var side := 1.0
	var detour := 0
	var yaw := 0.0
	for f in frames_max:
		var v := vox(a0.global_position)
		var to := goal - Vector2(v.x, v.z)
		if to.length() < 16.0:
			return to.length() * S
		if detour > 0:
			detour -= 1
		elif f % 15 == 14:
			if a0.global_position.distance_to(last) < 0.05:
				detour = 30
				side = -side
				yaw = atan2(to.x, to.y) + side * deg_to_rad(50.0)
			last = a0.global_position
		if detour == 0:
			yaw = atan2(to.x, to.y)
		face(yaw)
		Input.action_press(&"move_forward")
		await physics_frame
	Input.action_release(&"move_forward")
	var v2 := vox(a0.global_position)
	return (goal - Vector2(v2.x, v2.z)).length() * S


func _forest(trunks: Array) -> void:
	print("V1 forest: walk between the trees")
	var per := {}
	for t: Vector2i in trunks:
		var k := Vector2i(t.x / 64, t.y / 64)
		per[k] = int(per.get(k, 0)) + 1
	var cells := per.keys()
	cells.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return int(per[p]) > int(per[q]))
	var straight := 0
	var stopped := []
	var routes := 0
	var failed := []
	for k: Vector2i in cells.slice(0, 4):
		var ctr := Vector2(k.x * 64 + 32, k.y * 64 + 32)
		for h in 8:
			var yaw := h * TAU / 8.0
			var dir := Vector2(sin(yaw), cos(yaw))
			var from := ctr - dir * 40.0
			var goal := ctr + dir * 40.0
			if from.x < 4 or from.y < 4 or from.x > bld.nx - 4 or from.y > bld.nz - 4 or goal.x < 4 or goal.y < 4 or goal.x > bld.nx - 4 or goal.y > bld.nz - 4:
				continue
			# the verifier's measure: 5 s straight ahead, no steering
			place(from, yaw)
			await frames(2)
			var p0 := a0.global_position
			Input.action_press(&"move_forward")
			await frames(300)
			Input.action_release(&"move_forward")
			straight += 1
			var d := Vector2(a0.global_position.x - p0.x, a0.global_position.z - p0.z).length()
			if d < 3.0:
				stopped.append("%s h%d %.1f m" % [ctr, h, d])
			# a player's walk: through the cell to the far side (5 m), steering round what is in the way
			place(from, yaw)
			await frames(2)
			var left := await _walk_to(goal, 900)
			routes += 1
			if left > 1.0:
				failed.append("%s h%d %.1f m short at %s" % [ctr, h, left, vox(a0.global_position)])
	print("    (5 s straight ahead without steering: %d of %d stopped within 3 m %s)" % [stopped.size(), straight, stopped])
	check(routes >= 20 and failed.size() * 10 <= routes, "%d walks across the 4 densest forest cells %s (5 m, steering round trunks, no jumps), %d did not get through %s" % [
		routes, cells.slice(0, 4).map(func(k: Vector2i) -> String: return "%s:%d" % [k, per[k]]), failed.size(), failed])


func _in_trunk(trunks: Array) -> void:
	print("V2 a body pushed into a trunk")
	if trunks.is_empty():
		check(false, "a trunk to test with")
		return
	# the thickest trunk (most solid columns round it at chest height)
	var t: Vector2i = trunks[0]
	var best := -1
	for c: Vector2i in trunks:
		var g: int = bld.gh(c.x, c.y)
		var n := 0
		for dz in range(-5, 6):
			for dx in range(-5, 6):
				n += 1 if sc.solid_v(c.x + dx, g + 16, c.y + dz) else 0
		if n > best:
			best = n
			t = c
	var g0: int = bld.gh(t.x, t.y)
	var side := Vector2(t.x + 16.5, t.y + 0.5)
	place(side, 0.0)                                    # beside the trunk first: its last safe spots are there
	await frames(60)
	var r0 := sc.respawns
	a0.global_position = (Vector3(t.x + 0.5, g0 + 3, t.y + 0.5) + sc.OFF) * S     # shoved into it (no teleported())
	a0.velocity = Vector3.ZERO
	a0.reset_physics_interpolation()
	var caught_at := -1
	var embedded := 0
	for f in 180:
		await physics_frame
		if sc.respawns > r0 and caught_at < 0:
			caught_at = f
		if sc.out_of_world(a0.global_position) != "":
			embedded += 1
	var why: String = sc.out_of_world(a0.global_position)
	check(why == "" and embedded <= 12 and sc.respawns - r0 <= 2, "a body shoved into a trunk (%d solid columns round it) spent %d frames in it, caught at frame %d (%d respawns), now %s at %s" % [
		best, embedded, caught_at, sc.respawns - r0, "in the world" if why == "" else why, vox(a0.global_position)])


## FallNet alone: a body caught again soon after a respawn is not put back on the same spot.
func _net_unit() -> void:
	print("V3 FallNet: a respawn spot that does not hold is not used again")
	var body := CharacterBody3D.new()
	root.add_child(body)
	var net := FallNetT.new("Gate")
	net.probe = func(p: Vector3) -> String: return "in the bad place" if p.x > 40.0 else ""
	var spawn := Vector3(0, 0, 0)
	var spot := Vector3(5, 0, 0)
	var bad := Vector3(50, 0, 0)
	net.track(body, spawn)
	body.global_position = spot
	net.teleported(body, spot)
	var to := []
	for k in 3:
		body.global_position = bad                 # the body ends up in the bad place again right after each respawn
		for f in FallNetT.UNDER_FRAMES:
			net.check(body)
		to.append(body.global_position.round())
	check(to[0].x == 5.0 and to[1].x == 0.0 and to[2].x == 0.0 and net.bad_spots >= 1, "respawned at %s, then at %s, then at %s (the spot it did not stay on is marked bad: %d)" % [to[0], to[1], to[2], net.bad_spots])
	body.queue_free()
