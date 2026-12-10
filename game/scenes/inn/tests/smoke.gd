extends SceneTree
## Loads the M2 inn headless with a scripted player and steps it (integrator smoke test).
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	AudioServer.set_bus_mute(0, true)
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.auto_local_player = false
	root.add_child(sc)
	await process_frame
	var b = sc.bubble
	var p: Dictionary = b.join_player(0, "Tester", "a red hood", sc._mat_voxel, sc._mat_glow)
	var a: RigActor = p.actor
	print("player ", a.actor_id, " at ", a.global_position, " npcs ", b.npcs.size())
	for id in b.npcs:
		var n = b.npcs[id]
		print("  ", b.store.first_name(id), " mode ", n.mode, " pos ", n.global_position.snapped(Vector3.ONE * 0.01), " act ", n.seat_action, " sit ", n.sitting)
	var t0 := Time.get_ticks_msec()
	for i in 120:
		await physics_frame
	print("120 frames in %d ms; player at %s on_floor %s" % [Time.get_ticks_msec() - t0, a.global_position, a.is_on_floor()])
	print("region timing ", b.region.timing_stats("sim"))
	var tl: Array = b.region.timings
	for r in tl.slice(tl.size()-6): print("  tick ", r)
	print("census_every ", b.region.census_every)
	print("barks ", b.barks.log.size(), " deeds ", b.deed_log.size())
	quit()
