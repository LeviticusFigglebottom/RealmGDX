extends SceneTree
## Lane prod-motion: the hamlet's own scene from a standing camera at the hour most of its people are on their way.
##   godot --path game --fixed-fps 60 --script res://tools/motion/hamlet_film.gd -- out=<dir> [frames=16] [every=5]
## near_<n>.jpg: somebody passing close by; far_<n>.jpg: the green from its edge.

var _out := "user://hamlet"
var _n := 16
var _every := 5


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("frames="):
			_n = int(a.substr(7))
		elif a.begins_with("every="):
			_every = int(a.substr(6))
	_run.call_deferred()


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _roll(name: String) -> void:
	for i in _n * _every:
		await process_frame
		if i % _every == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_out, name, i / _every], 0.92)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var h: Node = load("res://scenes/hamlet/hamlet_demo.tscn").instantiate()
	h.set(&"live_clock", true)
	root.add_child(h)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:
		var nv: Variant = h.get("npc_actors")
		if nv is Array and not (nv as Array).is_empty() and h.get("player_actor") != null:
			break
		await process_frame
	var npcs: Array = h.get("npc_actors")
	var player: RigActor = h.get("player_actor")
	if npcs.is_empty() or player == null:
		print("HAMLET FILM: no hamlet")
		quit(1)
		return
	for a: HamletNpcActor in npcs:
		a.set_day_time(0.83)
	await _wait(120)
	var space := root.get_world_3d().direct_space_state
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	var who: HamletNpcActor = null
	var best := INF
	for a: HamletNpcActor in npcs:
		var d := a.global_position.distance_to(player.global_position)
		if a.anim.speed < 0.8 or d >= best or d < 2.5:
			continue
		var f := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
		var mid := a.global_position + f * 1.0
		for side: float in [1.0, -1.0]:
			var eye := mid + Vector3(f.z, 0.0, -f.x) * 4.2 * side + Vector3(0.0, 1.3, 0.0)
			var clear := true
			for k: float in [-1.0, 0.0, 1.0, 2.0]:
				clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, mid + f * k + Vector3(0, 0.8, 0), 1)).is_empty()
			if clear:
				who = a
				best = d
				cam.look_at_from_position(eye, mid + Vector3(0.0, 0.85, 0.0))
				break
	if who != null:
		print("HAMLET FILM: %s, %.1f m from the player, pose_every %.3f, speed %.2f" % [who.name, best, who.pose_every, who.anim.speed])
		cam.make_current()
		await _wait(4)
		await _roll("near")
	else:
		print("HAMLET FILM: nobody walks in the open")
	var mid2 := Vector3.ZERO
	var n := 0
	for a: HamletNpcActor in npcs:
		if a.anim.speed > 0.5 and a.global_position.distance_to(player.global_position) < 30.0:
			mid2 += a.global_position
			n += 1
	if n > 0:
		mid2 /= float(n)
		cam.look_at_from_position(mid2 + Vector3(11.0, 7.0, 11.0), mid2 + Vector3(0.0, 0.6, 0.0))
		cam.make_current()
		await _wait(4)
		await _roll("far")
	quit()
