extends SceneTree
## Integration test in the reference slice: the village scene loads, the player stands on the
## region's collision and walks 5 m, the three dummies patrol, the sitter sits.
## Ported from spikes/rig: RigVillage (actors/player/rig_village.gd) instances the read-only slice scene.
## Run: godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_village.gd

const WALK_TO := Vector2(196, 214)   # dummy 0's patrol corner (RigVillage.patrols_for, PATROLS in v1)

var fails := 0


func check(ok: bool, msg: String) -> void:
	print(("    ok " if ok else "    x ") + msg)
	if not ok:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	var scene := RigVillage.new()
	root.add_child(scene)
	print("village ready in %d ms" % (Time.get_ticks_msec() - t0))
	var p: RigActor = scene.player
	var starts := []
	for d: NpcDummy in scene.dummies:
		starts.append(d.global_position)
	for i in 60:
		await physics_frame
	check(p.is_on_floor(), "player stands on the slice's ground (y %.2f)" % p.global_position.y)
	var a := p.global_position
	# The walk is along +x to dummy 0's patrol corner (196, 214), as below. The v2 village spawns the hero
	# facing the house's open door instead (rig_village.gd); straight on from there, past the door front, a
	# 2x2-voxel post at voxel (189, 180) stops the walk after 4.6 m. Look down the walk first, as a player would.
	scene.pc.cam_yaw = RigVillage._yaw(RigVillage.SPAWN, WALK_TO) + PI
	await physics_frame
	Input.action_press(&"move_forward")
	var f := 0
	while Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length() < 5.0 and f < 400:
		await physics_frame
		f += 1
	Input.action_release(&"move_forward")
	check(f < 400, "player walks 5 m across the village in %.2f s (y %.2f -> %.2f)" % [f / 60.0, a.y, p.global_position.y])
	# The walk ends on dummy 0's patrol corner (196, 214): step the player back to the spawn so the patrol
	# test measures the NPC, not a player standing in its way.
	p.global_position = scene.spawn_pos
	p.velocity = Vector3.ZERO
	scene.teleported(scene.spawn_pos)
	var travelled := []
	var wps := []                 # per dummy: closest on-floor distance to each waypoint
	for d: NpcDummy in scene.dummies:
		travelled.append(0.0)
		var near := []
		near.resize(d.patrol.size())
		near.fill(99.0)
		wps.append(near)
	var last := []
	for d: NpcDummy in scene.dummies:
		last.append(d.global_position)
	for i in 1500:
		await physics_frame
		for k in scene.dummies.size():
			var d: NpcDummy = scene.dummies[k]
			travelled[k] += d.global_position.distance_to(last[k])
			last[k] = d.global_position
			if d.is_on_floor():
				for w in d.patrol.size():
					var to := d.patrol[w] - d.global_position
					wps[k][w] = minf(wps[k][w], Vector2(to.x, to.z).length())
	for k in scene.dummies.size():
		var d: NpcDummy = scene.dummies[k]
		# Reached = stood on the floor within 0.3 m of the waypoint (the NPC turns at 0.25 m), not just
		# "the target index moved on".
		var reached := 0
		var worst := 0.0
		for w in d.patrol.size():
			worst = maxf(worst, wps[k][w])
			if wps[k][w] < 0.3:
				reached += 1
		check(travelled[k] > 8.0 and reached == d.patrol.size(), "dummy %d patrols: %.1f m, reached %d/%d waypoints on the floor (worst %.2f m)" % [k, travelled[k], reached, d.patrol.size(), worst])
	var thigh := -(scene.sitter.rig.bones[&"upper_leg_r"] as Node3D).basis.y
	check(thigh.z > 0.8, "villager sits by the fire (thigh %s)" % thigh)
	check(scene.respawns == 0, "no fall-through rescues (%d), %d fall guards" % [scene.respawns, p.fall_guards])
	# Every player slot gets the fall-through protection (no player singleton): a second slot's body joins, the
	# spawn probe stands it on the floor, the whole region has collision (a ray every 16 voxels), and when it is
	# put under the ground the safety net brings it back (before, only the window's player was netted).
	var b2 := RigWorld.spawn_actor(scene, scene.spawn_pos + Vector3(1.0, 0.5, 0.0), 0.0, scene.slice.get("_mat_voxel"), scene.slice.get("_mat_glow"))
	b2.slot = 1
	scene.add_player(b2)
	for i in 30:
		await physics_frame
	check(b2.is_on_floor() and scene.spawned, "slot 1's body is stood on the floor by the spawn probe (y %.2f)" % b2.global_position.y)
	var space := scene.get_world_3d().direct_space_state
	var miss := 0
	var cols := 0
	var bld: RegionBuilder = scene.builder
	for z in range(4, bld.nz, 16):
		for x in range(4, bld.nx, 16):
			cols += 1
			var top := (Vector3(x + 0.5, bld.ny + 4, z + 0.5) + scene.OFF) * scene.S
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top - Vector3(0, bld.ny * scene.S + 8.0, 0), 1)).is_empty():
				miss += 1
	check(scene.collision_done() and miss == 0, "collision covers the whole region: %d of %d sampled columns missing" % [miss, cols])
	var r0: int = scene.respawns
	b2.global_position.y = scene.ground_y(b2.global_position) - 2.0
	b2.velocity = Vector3.ZERO
	for i in 12:
		await physics_frame
	check(scene.respawns == r0 + 1 and b2.global_position.y > scene.ground_y(b2.global_position) - 0.5,
		"slot 1 under the ground is caught by its own safety net (%d respawn)" % (scene.respawns - r0))
	print("VILLAGE TESTS: %d failed, %.1f s" % [fails, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(fails)
