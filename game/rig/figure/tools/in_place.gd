extends "res://ai/tools/capture_ai.gd"
## People where they live, in the game's own light: the square (whole, then residents at 6 m and at talk distance) and the
## inn's regulars at their seats. Nothing is staged but the camera. Windowed, under the render lock.
##   godot --path game --script res://rig/figure/tools/in_place.gd -- out=<dir> only=square,inn [hour=19.5]


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	_res = Vector2i(1600, 900)
	DisplayServer.window_set_size(_res)
	AudioServer.set_bus_mute(0, true)
	if "fps" in _only:
		for on: bool in [true, false]:
			await _cost(on)
		quit()
		return
	if _want("inn"):
		await _inn()
	if _want("square"):
		await _square()
	quit()


func _square() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	_lv.get("player_ctrl").set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	var square := Vector2(0.0, -6.0)
	await _place(0.0, 7.0, square)
	var hour := 10.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hour="):
			hour = float(arg.get_slice("=", 1))
	await _set_hour(hour)
	await _seconds(4.0)
	await _save("square")
	_note("draw calls %.0f" % await _draw_calls())
	var hero := _actor()
	var f := -hero.global_basis.z if false else Vector3(sin(float(hero.get("face_yaw"))), 0, cos(float(hero.get("face_yaw"))))
	for shot: Array in [["hero_talk", 1.9, 1.55, 35.0], ["hero_6m", 6.0, 1.6, 45.0]]:
		await _free_cam(hero.global_position + f.rotated(Vector3.UP, 0.45) * float(shot[1]) + Vector3.UP * float(shot[2]), hero.global_position + Vector3.UP * (1.3 if shot[1] < 3.0 else 0.9), shot[3])
		await _seconds(1.5)
		await _save(shot[0])
	var who: Array = []
	for a: ValleyResidents.Agent in _director().residents.agents:
		if a.rig != null and Vector2(a.pos.x, a.pos.z).distance_to(square) < 22.0:
			who.append(a)
	who.sort_custom(func(x: ValleyResidents.Agent, y: ValleyResidents.Agent) -> bool: return Vector2(x.pos.x, x.pos.z).distance_to(square) < Vector2(y.pos.x, y.pos.z).distance_to(square))
	var i := 0
	for a: ValleyResidents.Agent in who.slice(0, 5):
		var rig := a.rig as Node3D
		for shot: Array in [["6m", 6.0, 1.6, 40.0, 0.9], ["talk", 1.9, 1.5, 35.0, 1.32]]:
			var fwd := rig.global_basis.z.rotated(Vector3.UP, 0.4)
			await _free_cam(rig.global_position + fwd * float(shot[1]) + Vector3.UP * float(shot[2]), rig.global_position + Vector3.UP * float(shot[4]), shot[3])
			await _seconds(1.6)
			fwd = rig.global_basis.z.rotated(Vector3.UP, 0.4)
			await _free_cam(rig.global_position + fwd * float(shot[1]) + Vector3.UP * float(shot[2]), rig.global_position + Vector3.UP * float(shot[4]), shot[3])
			await _save("resident%d_%s" % [i, shot[0]])
		_note("resident%d is %s (%s)" % [i, a.speaker, a.activity])
		i += 1
	_lv.queue_free()
	await _frames(5)


func _inn() -> void:
	var sc: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for k in 200:
		await _frames(1)
		if sc.get("bubble") != null and not (sc.get("bubble").get("npcs") as Dictionary).is_empty():
			break
	await _seconds(6.0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("inn_door.png"))
	var npcs: Dictionary = sc.get("bubble").get("npcs")
	for id: int in npcs:
		var n: RigActor = npcs[id]
		if not n.visible:
			continue
		var head := (n.rig.bones[&"head"] as Node3D).global_position
		var fwd := n.rig.global_basis.z.rotated(Vector3.UP, 0.35)
		await _free_cam(head + fwd * 1.9 + Vector3.UP * 0.25, head + Vector3.DOWN * 0.25, 45.0)
		await _seconds(1.2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("inn_%s.png" % n.name))
		_note("inn %s sitting=%s floor=%s air=%.2f sit=%.2f y=%.3f anim=%s" % [n.name, n.sitting, n.is_on_floor(), n.anim.air_w, n.anim.sit_w, n.global_position.y, n.get("activity")])
	sc.queue_free()
	_cam = null
	await _frames(5)


## The square at ten in the morning with sculpted people and with the old parts: frame times at 1080p High, vsync off.
## Only under the measuring lock (gdrun -m), alone on the machine.
func _cost(on: bool) -> void:
	FigureModel.enabled = on
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	_lv.get("player_ctrl").set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	await _place(0.0, 7.0, Vector2(0.0, -6.0))
	await _set_hour(10.0)
	await _seconds(12.0)
	var ms: Array[float] = []
	var last := Time.get_ticks_usec()
	while ms.size() < 1500:
		await process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
	ms.sort()
	var sum := 0.0
	for m in ms:
		sum += m
	var worst := 0.0
	for m: float in ms.slice(1485):
		worst += m / 15.0
	_note("COST sculpted=%s: mean %.2f ms (%.0f fps), 1%% low %.1f fps, draw calls %.0f, triangles %.0f" % [on, sum / 1500.0, 1500000.0 / sum, 1000.0 / worst,
		await _draw_calls(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	_lv.queue_free()
	await _frames(10)
