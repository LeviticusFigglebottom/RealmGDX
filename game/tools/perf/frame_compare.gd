extends "res://tools/visual_audit/route_perf.gd"
## One start of the game as a player makes it, measured, to compare two engines (tools/perf/pack_project.gd: the same pack, this as
## the main loop, a window): title, New Journey, the valley. Prints FRAMES lines: milliseconds from the engine's start to the title,
## to the first frame of play with no card up, then the frames of three fixed views and of a turn on the spot.
##   <engine> -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> [tag=<text>]      Cold: an empty user folder. Warm: the same again.
const VIEW_FRAMES := 600

var _tag := ""


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("tag="):
			_tag = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	while _menu() == null:
		await process_frame
	await _frames(3)
	var title := Time.get_ticks_msec()
	await _seconds(3.0)
	_menu().call("start_new_game_flow", 1)
	await _seconds(1.0)
	var asked := Time.get_ticks_msec()
	_menu().call("launch_new_world")
	while _valley() == null or _card():
		await process_frame
		if Time.get_ticks_msec() - asked > 180000:
			print("FRAMES %s the valley did not come" % _tag)
			quit(1)
			return
	print("FRAMES %s start: title after %d ms, play %d ms after asking" % [_tag, title, Time.get_ticks_msec() - asked])
	var lv := _valley()
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	var world: ValleyWorld = lv.get("world")
	var rider := lv.get("player_actor") as RigActor
	var pc := lv.get("player_ctrl") as PlayerController
	pc.set("input_enabled", false)
	await _seconds(20.0)                       # what is still built behind play (the inn, the shaders) is over for both
	for v: Array in [["square", Vector2(-4.0, -8.0), 0.0], ["road", Vector2(-62.0, 2.0), -PI * 0.5], ["meadow", Vector2(40.0, 60.0), PI * 0.75]]:
		var at: Vector2 = v[1]
		world.teleport_player(rider, Vector3(at.x, world.ground_y_at(at.x, at.y) + 0.3, at.y))
		pc.set("cam_yaw", float(v[2]))
		await _seconds(2.0)
		await _measure(String(v[0]), Callable())
	await _measure("turning", func(i: int) -> void: pc.set("cam_yaw", TAU * i / float(VIEW_FRAMES)))
	quit()


func _card() -> bool:
	return _find(func(n: Node) -> bool: return n is LoadingVeil and bool(n.get("visible"))) != null


func _measure(what: String, each: Callable) -> void:
	var vr := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	var ms: Array[float] = []
	var gpu: Array[float] = []
	var was := Time.get_ticks_usec()
	for i in VIEW_FRAMES:
		if each.is_valid():
			each.call(i)
		await process_frame
		ms.append((Time.get_ticks_usec() - was) / 1000.0)
		was = Time.get_ticks_usec()
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vr))
	ms.sort()
	gpu.sort()
	print("FRAMES %s %s: median %.2f ms, slowest hundredth %.2f, slowest %.2f, GPU %.2f, draws %d" % [_tag, what, ms[VIEW_FRAMES / 2], ms[int(VIEW_FRAMES * 0.99)], ms[-1],
		gpu[VIEW_FRAMES / 2], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
