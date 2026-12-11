extends SceneTree
## The forest-route numbers against the RELEASE controller (verifier F1). game/tools/walkability.gd counts a
## sampled open-forest route passable when tools/walk_rule.gd finds a capsule path for it; this test builds
## the release scene (rig_village, the v2 region), samples routes the same way (seed 77, pairs 60-160 apart,
## within 1.6x the straight distance), and walks every path the rule passes with the release PlayerController,
## waypoint by waypoint, without jumping. A route the rule passes that the controller does not walk FAILs.
## Also FAILs if the two copies of the rule (spikes/rig/tools, game/tools) differ (line endings aside).
## Run: godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_routes.gd -- [routes=60]
##      [seed=77] [oldrule] [modes=walk,sprint]   (oldrule: proto 0.2's rule, which this test fails; not
##      "legacy", which rig_village reads as proto-0.1)
## Exit code = failures.

const S := 1.0 / 16.0
const WalkRule := preload("res://tools/walk_rule.gd")
var V: Node3D
var P: PlayerController
var B: RegionBuilder


func _initialize() -> void:
	_run.call_deferred()


func _rel() -> void:
	for a in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"jump", &"dodge", &"crouch"]:
		Input.action_release(a)


func wpos(v: Vector3) -> Vector3:
	return (v + V.OFF) * S


## A standing spot over the column: the first upward face going down from a body's height over the ground
## (a ray from the sky stopped on a limb or a trunk top over the column).
func stand(x: float, z: float) -> Vector3:
	var space := P.get_world_3d().direct_space_state
	var g := B.gh(int(x), int(z))
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(wpos(Vector3(x, g + 27, z)), wpos(Vector3(x, g - 8, z)), 1))
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
		return Vector3.INF
	var feet: Vector3 = hit.position + Vector3(0, 0.01, 0)
	var sq := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	sq.shape = cap
	sq.collision_mask = 1
	for h in 13:
		var f := feet + Vector3(0, h * S, 0)
		sq.transform = Transform3D(Basis(), f + Vector3(0, RigActor.HEIGHT * 0.5 + 0.01, 0))
		if space.intersect_shape(sq, 1).is_empty():
			return f
	return Vector3.INF


func place(w: Vector3) -> void:
	P.global_position = w
	P.velocity = Vector3.ZERO
	P.knock = Vector3.ZERO
	P.reset_physics_interpolation()
	V.teleported(w)


## Follow voxel (x, z) waypoints, steering each frame; false when no progress for 90 frames.
func follow(pts: Array, keys: Array) -> bool:
	for k in keys:
		Input.action_press(k)
	for q: Vector2 in pts:
		var best := INF
		var since := 0
		while true:
			var v: Vector3 = V.vox(P.global_position)
			var d := Vector2(q.x - v.x, q.y - v.z)
			if d.length() < 2.0:
				break
			if d.length() < best - 0.25:
				best = d.length()
				since = 0
			else:
				since += 1
			if since > 90:
				_rel()
				return false
			P.cam_yaw = atan2(-d.x, -d.y)
			await physics_frame
	_rel()
	for i in 6:
		await physics_frame
	return true


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var routes := 60
	var seed := 77
	var modes: Array = [&"walk"]
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("routes="):
			routes = int(a.substr(7))
		elif a.begins_with("seed="):
			seed = int(a.substr(5))
		elif a.begins_with("modes="):
			modes = Array(a.substr(6).split(",")).map(func(x: String) -> StringName: return StringName(x))
	WalkRule.LEGACY = "oldrule" in args
	var fails := 0
	# The rule's two copies must agree byte for byte.
	var mine := FileAccess.get_file_as_string("res://tools/walk_rule.gd")
	var theirs_path := ProjectSettings.globalize_path("res://").path_join("../../game/tools/walk_rule.gd").simplify_path()
	if FileAccess.file_exists(theirs_path):
		if FileAccess.get_file_as_string(theirs_path).replace("\r", "") != mine.replace("\r", ""):
			fails += 1
			print("  FAIL walk_rule.gd differs from %s" % theirs_path)
		else:
			print("ROUTES walk_rule.gd identical to game/tools/walk_rule.gd")
	else:
		print("ROUTES (game/tools/walk_rule.gd not found next to this project: parity not checked)")
	V = load("res://scenes/rig/rig_village.tscn").instantiate()
	root.add_child(V)
	while not V.spawned:
		await physics_frame
	P = V.player
	B = V.builder
	for d in V.dummies:
		d.queue_free()
	V.dummies.clear()
	if V.sitter:
		V.sitter.queue_free()
	var w := 0
	while not V.collision_done() and w < 60 * 180:
		await physics_frame
		w += 1
	# The harness's grid (game/tools/walkability.gd _region): ground heights, body-band blocking, forest.
	var nx := B.nx
	var nz := B.nz
	var N := nx * nz
	var solid := PackedByteArray()
	solid.resize(256)
	var e: Array = B.pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		solid[i] = 1 if float(e[i][1]) <= 0.0 else 0
	var gh := PackedInt32Array()
	gh.resize(N)
	var ball := PackedByteArray()
	ball.resize(N)
	var inforest := PackedByteArray()
	inforest.resize(N)
	for z in nz:
		for x in nx:
			var i := z * nx + x
			var g := B.gh(x, z)
			gh[i] = g
			var wl := B.water[i] if i < B.water.size() else -1.0
			if wl >= 0.0 and wl - (g + 1) > 20.0:
				ball[i] = 1
			else:
				for y in range(g + 1 + 4, g + 1 + 26):
					if solid[B.volume.get_voxel(x, y, z)] == 1:
						ball[i] = 1
						break
			if B.mat[i] == 5:
				inforest[i] = 1
	var rest := WalkRule.rest_heights(gh, nx, nz)
	var feas := WalkRule.feasible(ball, gh, rest, nx, nz)
	var pts: Array[int] = []
	for i in N:
		if inforest[i] == 1 and feas[i] == 1:
			pts.append(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var samples := 0
	var passable := 0
	var walked := 0
	var tries := 0
	var t0 := Time.get_ticks_msec()
	while samples < routes and tries < 40000 and pts.size() > 0:
		tries += 1
		var a: int = pts[rng.randi() % pts.size()]
		var b: int = pts[rng.randi() % pts.size()]
		var pa := Vector2i(a % nx, a / nx)
		var pb := Vector2i(b % nx, b / nx)
		var dist := Vector2(pa).distance_to(Vector2(pb))
		if dist < 60.0 or dist > 160.0:
			continue
		samples += 1
		var path: Array = []
		if not WalkRule.corridor(feas, rest, nx, nz, pa, pb, dist * 1.6, path):
			continue
		passable += 1
		var wps: Array = []
		for k in range(3, path.size(), 3):
			wps.append(Vector2(path[k]) + Vector2(0.5, 0.5))
		wps.append(Vector2(pb) + Vector2(0.5, 0.5))
		var ok := true
		for mode: StringName in modes:
			var s := stand(pa.x + 0.5, pa.y + 0.5)
			if s == Vector3.INF:
				ok = false
				print("  FAIL route %s-%s: the rule's start centre has no room for the capsule" % [pa, pb])
				break
			place(s)
			for i in 6:
				await physics_frame
			var keys: Array = [&"move_forward"] + ([&"sprint"] if mode == &"sprint" else [])
			if not await follow(wps, keys):
				ok = false
				var v: Vector3 = V.vox(P.global_position)
				var c := Vector2i(int(v.x), int(v.z))
				var ci := c.y * nx + c.x
				print("  FAIL route %s-%s %s: stuck at %s (ground %d, rest %.1f, highest column within the radius %+d)" % [pa, pb, mode, c, gh[ci], rest[ci], _max_rise(gh, nx, c)])
				break
		if ok:
			walked += 1
		else:
			fails += 1
	print("ROUTES %s: rule %s, %d sampled (seed %d), rule-passable %d, walked by the release controller %d (%s), %.0f s" % [
			"PASS" if fails == 0 else "FAIL", "oldrule (proto 0.2)" if WalkRule.LEGACY else "walk_rule", samples, seed, passable, walked, ",".join(modes), (Time.get_ticks_msec() - t0) / 1000.0])
	quit(fails)


func _max_rise(gh: PackedInt32Array, nx: int, c: Vector2i) -> int:
	var m := -999
	for dz in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dz * dz <= 20:
				m = maxi(m, gh[(c.y + dz) * nx + c.x + dx] - gh[c.y * nx + c.x])
	return m
