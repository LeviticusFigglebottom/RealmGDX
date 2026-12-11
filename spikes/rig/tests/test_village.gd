extends SceneTree
## Integration test in the reference slice: the village scene loads, the player stands on the
## region's collision and walks 5 m, the three dummies patrol, the sitter sits.
## Run: godot --headless --fixed-fps 60 --path spikes/rig --script res://tests/test_village.gd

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
	var scene: Node = load("res://scenes/rig/rig_village.tscn").instantiate()
	root.add_child(scene)
	print("village ready in %d ms" % (Time.get_ticks_msec() - t0))
	var p: PlayerController = scene.player
	var starts := []
	for d: NpcDummy in scene.dummies:
		starts.append(d.global_position)
	for i in 60:
		await physics_frame
	check(p.is_on_floor(), "player stands on the slice's ground (y %.2f)" % p.global_position.y)
	var a := p.global_position
	Input.action_press(&"move_forward")
	var f := 0
	while Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length() < 5.0 and f < 400:
		await physics_frame
		f += 1
	Input.action_release(&"move_forward")
	check(f < 400, "player walks 5 m across the village in %.2f s (y %.2f -> %.2f)" % [f / 60.0, a.y, p.global_position.y])
	# The release spawn now faces the v2 house's door, so 5 m puts the player on dummy 0's patrol line, where
	# it stands still and blocks a waypoint (NPCs only make way for a player walking at them). The patrol
	# checks below are about the NPCs' own navigation, so the player goes back to where it started.
	p.global_position = a
	p.velocity = Vector3.ZERO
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
	print("VILLAGE TESTS: %d failed, %.1f s" % [fails, (Time.get_ticks_msec() - t0) / 1000.0])
	quit(fails)
