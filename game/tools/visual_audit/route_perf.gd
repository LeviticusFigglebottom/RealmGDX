extends SceneTree
## Phase 0 route walk and performance paths, through the real launcher (res://scenes/launcher.tscn).
##   godot --path game --script res://tools/visual_audit/route_perf.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> [perf=0] [route=0] [scenes=0] [breakdown=1] [rollover=0] [scenes_only=1 [only=hamlet,inn,dungeon] [experiments=1]] [hide=<node name>,...]
## The valley perf ends with a day-rollover row (WS4 living clock): the sky clock runs through midnight on the square,
## so the Chronicle's day step and its refresh jobs land inside the sampled frames (gate: no frame over 33 ms).
## Route: title -> every title screen -> New Journey -> valley -> quick save -> return to title -> Continue -> hamlet -> inn.
## Perf: fixed 30 s camera paths at 1920x1080 (and one at 2560x1080) on the High preset, vsync off. Writes route.json,
## perf.json and x7*/x8* PNGs. Saves and prefs go to the folders given, never the player's own.

const PATH_SECONDS := 30.0
const _BreakdownT := preload("res://tools/visual_audit/draw_breakdown.gd")

var _out := "user://visual_audit"
var _do_perf := true
var _do_route := true
var _do_scenes := true
var _do_breakdown := false
var _scenes_only := false
var _experiments := false
var _only_scenes: Array[String] = []
var _do_rollover := true
## P1 perf (long=<seconds>): the square walked for that long at 1920x1080 and the valley (highroad then Deepwood)
## for as long again, no 2560 row and no combat row: the worst frames over minutes, not 30 s.
var _long_s := 0.0
## P1 perf (exp=1): the square walk for 20 s under several conditions (as is, a smaller window, no sun shadows, the
## AI director paused, residents hidden) to find where the frame time between draw start and the next frame goes.
var _exp := false
## P1 perf (exp=2): the resident fix measured: square as is, the pose stagger off, the AI director paused, as is
## again (30/30/20/30 s), plus film strips of residents walking 20-30 m and 30-45 m away (8 consecutive frames).
var _exp2 := false
## P1 perf (exp=3): the square's draw calls by part: the peak view of 12 around the square, then each big part hidden
## (and, apart, kept but cast no shadow) for 4 frames; the drop is that part's share. Writes drawcalls.json.
var _exp3 := false
var _hide: Array[String] = []
var _pause: Array[String] = []
var _lv_for_breakdown: Node = null
var _ai_since_load := {}
var _launcher: Node
var _route: Array = []
var _perf: Array = []
var _res := Vector2i(1920, 1080)
var _last_nodes := 0
# Per-frame phase stamps (usec): physics_frame, process_frame, frame_pre_draw, frame_post_draw.
var _st := {&"phys": 0, &"phend": 0, &"proc": 0, &"pend": 0, &"pre": 0, &"post": 0}
var _phys_n := 0   # physics ticks since the last sampled frame
var _prev_proc_us := 0
var _st_prev := {&"phys": 0, &"proc": 0, &"pre": 0, &"post": 0}


func _stamp(k: StringName) -> void:
	if k == &"phys" and _st[&"phys"] <= _st[&"post"]:
		_st_prev = _st.duplicate()
	if k == &"phys":
		_phys_n += 1
	_st[k] = Time.get_ticks_usec()


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a == "perf=0":
			_do_perf = false
		elif a == "route=0":
			_do_route = false
		elif a == "breakdown=1":    # after each valley path: go back to its worst frame and print draw calls by layer
			_do_breakdown = true
		elif a.begins_with("hide="):   # hide nodes by name for the valley paths (what the frame costs without them)
			for nm in a.substr(5).split(",", false):
				_hide.append(nm)
		elif a.begins_with("pause="):  # stop processing nodes by name for the valley paths (find what hitches)
			for nm in a.substr(6).split(",", false):
				_pause.append(nm)
		elif a == "scenes=0":       # skip the hamlet, inn and dungeon rows (the World track's valley-only runs)
			_do_scenes = false
		elif a == "experiments=1":  # scenes_only: also draw calls with shadows off and physics time by node group
			_experiments = true
		elif a == "scenes_only=1":  # title -> hamlet, inn, dungeon straight from the launcher; no valley (WS9 runs)
			_scenes_only = true
		elif a.begins_with("only="):  # scenes_only: a subset, e.g. only=hamlet,inn
			for nm in a.substr(5).split(",", false):
				_only_scenes.append(nm)
		elif a == "exp=1":
			_exp = true
		elif a == "exp=2":
			_exp2 = true
		elif a == "exp=3":
			_exp3 = true
		elif a.begins_with("long="):
			_long_s = float(a.substr(5))
		elif a == "rollover=0":     # skip the WS4 day-rollover row
			_do_rollover = false
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _set_res(res: Vector2i) -> void:
	_res = res
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(res)
	await _frames(8)


func _save(name: String) -> void:
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.get_size() != _res:
		img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
	img.save_png("%s/%s_%dx%d.png" % [_out, name, _res.x, _res.y])
	print("route_perf: saved ", name)


func _step(route: String, ok: bool, how: String) -> void:
	_route.append({"route": route, "ok": ok, "how": how})
	print("route_perf: [%s] %s - %s" % ["ok" if ok else "FAIL", route, how])


func _find(pred: Callable, n: Node = null) -> Node:
	if n == null:
		n = root
	if pred.call(n):
		return n
	for c in n.get_children():
		var r := _find(pred, c)
		if r != null:
			return r
	return null


func _menu() -> Node:
	return _find(func(n: Node) -> bool: return n.has_method("launch_new_world") and n.has_method("show_screen"))


func _valley() -> Node:
	return _find(func(n: Node) -> bool: return n.has_method("action_open_realm_hub") and n.has_method("action_quick_save"))


func _world_named(file: String) -> Node:
	return _find(func(n: Node) -> bool: return String(n.scene_file_path).ends_with(file))


func _write(name: String, doc: Variant) -> void:
	var f := FileAccess.open("%s/%s" % [_out, name], FileAccess.WRITE)
	f.store_string(JSON.stringify(doc, "  "))
	f.close()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("route_perf: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(4.0)
	var menu := _menu()
	_step("Launcher shows the title screen", menu != null and menu.is_inside_tree(), "launcher.tscn mounts MainMenu" if menu != null else "no MainMenu found")
	if menu == null:
		_finish()
		return
	if _scenes_only:
		await _other_scenes()
		_finish()
		return
	if _do_perf:
		await _perf_static("Title screen", 1920, 1080)
	if _do_route:
		await _title_screens(menu)
	# New Journey, as the wizard's last button does it.
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	var res: Dictionary = menu.call("launch_new_world")
	await _seconds(9.0)
	var lv := _valley()
	_step("Title -> New Journey -> Living Valley", lv != null and bool(res.get("ok", false)),
		"launch_new_world: settlement %s, mode %s" % [res.get("settlement_name", "?"), res.get("mode", "?")] if lv != null else "error: %s" % str(res.get("error", res)).left(200))
	if lv == null:
		_finish()
		return
	var pc: Variant = lv.get("player_ctrl")
	pc.set("input_enabled", false)
	var q := load("res://polish/graphics_quality.gd")
	var start_quality := str(q.call("get_current_preset_name"))
	q.call("apply_preset", "High", lv, root)
	var ws: Variant = lv.get("session").get("weather_sim")
	_step("New journey: time of day and quality at the first frame", true, "hour %s, weather %s, graphics preset %s" % [ws.get("hour"), ws.call("get_snapshot").get("state", "?"), start_quality])
	if _do_route:
		await _save("x70_new_journey_first_frame")
		await _valley_route(lv)
	lv = _valley()
	if _do_perf and lv != null:
		(lv.get("player_ctrl") as Object).set("input_enabled", false)
		q.call("apply_preset", "High", lv, root)
		await _valley_perf(lv)
	if _do_scenes:
		await _other_scenes()
	_finish()


func _finish() -> void:
	_write("route.json", _route)
	_write("perf.json", {"gpu": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method")), "vsync": "off", "preset": "High", "rows": _perf,
		"ai_since_load": _ai_since_load})
	quit()


func _title_screens(menu: Node) -> void:
	await _save("x71_title_via_launcher")
	for scr: String in ["new_game", "load_game", "settings", "coop", "codex", "credits"]:
		menu.call("show_screen", scr)
		await _seconds(0.8)
		await _save("x72_title_" + scr)
		if scr == "new_game":
			for i in 6:
				menu.call("set_wizard_step", i)
				await _seconds(0.5)
				await _save("x73_new_journey_step%d" % i)
		if scr == "settings":
			for tab: String in ["graphics", "audio", "controls", "gameplay", "accessibility"]:
				menu.call("select_settings_tab", tab)
				await _seconds(0.4)
				await _save("x74_title_settings_" + tab)
		_step("Title -> " + scr, String(menu.get("current_screen")) == scr, "show_screen")
	menu.call("show_screen", "title")
	await _seconds(0.5)


func _valley_route(lv: Node) -> void:
	var sv: Dictionary = lv.call("action_quick_save", true)
	_step("Valley -> quick save", bool(sv.get("ok", false)), str(sv).left(160))
	var before: Vector3 = (lv.get("player_actor") as Node3D).global_position
	var can := bool(lv.call("can_return_to_menu"))
	lv.call("request_return_to_menu")
	await _seconds(4.0)
	var menu := _menu()
	var back := menu != null and _valley() == null
	_step("Valley -> quit to title", back, "request_return_to_menu (can_return_to_menu=%s)" % can)
	if not back:
		return
	await _save("x75_title_after_return")
	var cont: Dictionary = menu.call("trigger_continue")
	await _seconds(9.0)
	var lv2 := _valley()
	var ok := lv2 != null and bool(cont.get("ok", false))
	var how := str(cont.get("error", "")) if not ok else "Continue loads %s; hero at %s (saved at %s)" % [String(cont.get("path", "")).get_file(),
		(lv2.get("player_actor") as Node3D).global_position.snappedf(0.1), before.snappedf(0.1)]
	_step("Title -> Continue (load that save)", ok, how)
	if lv2 != null:
		(lv2.get("player_ctrl") as Object).set("input_enabled", false)
		await _save("x76_after_continue")


func _other_scenes() -> void:
	for sc: Array in [["hamlet", "hamlet_demo.tscn"], ["inn", "inn_evening.tscn"], ["dungeon", "dungeon.tscn"]]:
		if not _only_scenes.is_empty() and not (String(sc[0]) in _only_scenes):
			continue
		var r: Dictionary = _launcher.call("travel_to_realm", String(sc[0]), {})
		await _seconds(10.0)
		var w := _world_named(String(sc[1]))
		_step("Travel -> %s scene" % sc[0], w != null, str(r).left(180))
		if w != null and (_do_route or _scenes_only):
			await _set_res(Vector2i(1920, 1080))
			await _seconds(1.0)
			await _save("x77_scene_" + String(sc[0]))
			if _do_perf:
				var label := "%s scene, standing where it starts" % String(sc[0]).capitalize()
				await _perf_static(label, 1920, 1080)
				if _do_breakdown:
					var bd: Dictionary = await _BreakdownT.measure(self, w, w, 2)
					(_perf[_perf.size() - 1] as Dictionary)["breakdown"] = bd["layers"]
					print("route_perf: BREAKDOWN %s | %s" % [label.left(40), bd["text"]])
					print("route_perf: CENSUS %s | %s" % [label.left(40), JSON.stringify(_BreakdownT.census(w))])
				if _experiments:
					await _scene_experiments(w, String(sc[0]))
				if _scenes_only:
					await _orbit(String(sc[0]))


func _calls_now() -> int:
	await _frames(4)
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _scene_experiments(w: Node, scene_id: String) -> void:
	var base := await _calls_now()
	var lights: Array = []
	for l: Node in root.find_children("*", "Light3D", true, false):
		if (l as Light3D).shadow_enabled and (l as Light3D).is_visible_in_tree():
			lights.append(l)
	for l: Light3D in lights:
		var k := l.get_class()
		l.shadow_enabled = false
		var c := await _calls_now()
		print("route_perf: EXP %s shadow off %s %s -> %d (saves %d)" % [scene_id, k, l.get_path(), c, base - c])
		l.shadow_enabled = true
	for l: Light3D in lights:
		l.shadow_enabled = false
	var none := await _calls_now()
	for l: Light3D in lights:
		l.shadow_enabled = true
	print("route_perf: EXP %s calls %d, all shadows off %d" % [scene_id, base, none])
	var tg: Dictionary = await _BreakdownT.time_groups(self, w)
	print("route_perf: EXP %s times %s" % [scene_id, JSON.stringify(tg)])
	for sub: Node in w.get_children():
		if sub.get_child_count() > 3 and sub is Node3D:
			var tg2: Dictionary = await _BreakdownT.time_groups(self, sub, 20)
			print("route_perf: EXP %s times under %s %s" % [scene_id, sub.name, JSON.stringify(tg2)])


## A second row per scene: a camera at the start view turns a full circle in place over 30 s (the start view alone
## can hide a costly side of the room).
func _orbit(scene_id: String) -> void:
	var start := root.get_viewport().get_camera_3d()
	if start == null:
		return
	var cam := Camera3D.new()
	cam.name = "RoutePerfOrbitCamera"
	cam.fov = start.fov
	cam.near = start.near
	cam.far = start.far
	cam.cull_mask = start.cull_mask
	cam.environment = start.environment
	cam.attributes = start.attributes
	root.add_child(cam)
	cam.global_transform = start.global_transform
	var pos := start.global_position
	var fwd := -start.global_basis.z
	var yaw0 := atan2(fwd.x, fwd.z)
	cam.make_current()
	await _sample("%s scene, camera turns a full circle at the start" % scene_id.capitalize(), PATH_SECONDS, func(u: float, _t: float) -> void:
		var yaw := yaw0 + u * TAU
		cam.global_position = pos
		cam.look_at(pos + Vector3(sin(yaw), -0.15, cos(yaw)), Vector3.UP))
	if is_instance_valid(start):
		start.make_current()
	cam.queue_free()


# ---------------------------------------------------------------- performance

## P1 perf (round five): what the worst 1% of frames (the 1% low) are made of. Each frame's largest part names it:
## scripts (process), physics (draw end -> next process: the physics ticks, audio, OS), render CPU (draw),
## GPU (measured GPU time over the frame's draw), or sync (process end -> draw start). Means of each part too.
func _worst_made_of(recs: Array) -> Dictionary:
	if recs.is_empty():
		return {}
	var s := recs.duplicate()
	s.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var w := s.slice(0, maxi(1, s.size() / 100))
	var names := ["scripts", "sync", "render_cpu", "physics_etc", "gpu"]
	var dom := {}
	var mean := {"frame": 0.0, "scripts": 0.0, "sync": 0.0, "render_cpu": 0.0, "physics_etc": 0.0, "gpu": 0.0,
		"physics_scripts": 0.0, "ai": 0.0, "nodes_added": 0.0, "pipeline_compiles": 0.0}
	for r: Array in w:
		var parts := [float(r[1]), float(r[2]), float(r[3]), float(r[4]), float(r[5])]
		var best := 0
		for k in parts.size():
			if parts[k] > parts[best]:
				best = k
		dom[names[best]] = int(dom.get(names[best], 0)) + 1
		mean["frame"] += float(r[0])
		for k in parts.size():
			mean[names[k]] += maxf(parts[k], 0.0)
		mean["physics_scripts"] += float(r[6])
		mean["ai"] += float(r[7])
		mean["nodes_added"] += float(r[8])
		mean["pipeline_compiles"] += float(r[9])
	for k: String in mean:
		mean[k] = snappedf(float(mean[k]) / float(w.size()), 0.1)
	return {"frames": w.size(), "dominant": dom, "mean_ms": mean,
		"worst5": w.slice(0, 5).map(func(r: Array) -> String: return "%.1f ms: scripts %.1f sync %.1f render %.1f after %.1f gpu %.1f phys_scr %.1f ai %.1f nodes %+d pipes %d" % r)}

func _sample(label: String, seconds: float, per_frame: Callable) -> void:
	var frames: Array[float] = []
	var calls: Array[int] = []
	var prims := 0
	var worst_calls := -1
	var worst_u := 0.0
	var worst_t := 0.0
	var slow_ms := 0.0
	var slow_u := 0.0
	var over_33: Array[String] = []
	# P1 perf: every frame's phases (ms): process (scripts), process end -> draw start, draw (RenderingServer.draw:
	# scene update, culling, shadows, the viewports, canvas, present), draw end -> the next frame's process start
	# (audio, OS events, physics sync and the physics ticks).
	var ph := {"proc": [], "to_draw": [], "draw": [], "after_draw": []}
	# P1 perf (round five): every frame's parts, to say what the worst 1% are made of: [ms, proc, to_draw, draw,
	# after_draw, gpu, physics scripts, ai, nodes added, draw-time pipeline compiles].
	var recs: Array = []
	var pipes_prev := int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
	RenderingServer.viewport_set_measure_render_time(get_root().get_viewport_rid(), true)
	if not physics_frame.is_connected(_stamp):
		physics_frame.connect(_stamp.bind(&"phys"))
		process_frame.connect(_stamp.bind(&"proc"))
		RenderingServer.frame_pre_draw.connect(_stamp.bind(&"pre"))
		RenderingServer.frame_post_draw.connect(_stamp.bind(&"post"))
		# A node that processes last stamps the end of the frame's _process pass.
		var gd := GDScript.new()
		gd.source_code = "extends Node\nvar cb: Callable\nfunc _process(_d: float) -> void:\n\tcb.call()\n"
		gd.reload()
		var tail := Node.new()
		tail.set_script(gd)
		tail.name = "RoutePerfTail"
		tail.process_priority = 1 << 30
		tail.set(&"cb", _stamp.bind(&"pend"))
		get_root().add_child(tail)
		# P1 perf: and one that runs last in the physics pass (the end of the scripts' _physics_process).
		var gd2 := GDScript.new()
		gd2.source_code = "extends Node\nvar cb: Callable\nfunc _physics_process(_d: float) -> void:\n\tcb.call()\n"
		gd2.reload()
		var ptail := Node.new()
		ptail.set_script(gd2)
		ptail.name = "RoutePerfPhysTail"
		ptail.process_physics_priority = 1 << 30
		ptail.set(&"cb", _stamp.bind(&"phend"))
		get_root().add_child(ptail)
	var ai: Object = _ai_director()
	if ai != null:
		ai.call(&"perf_reset")
	var t0 := Time.get_ticks_usec()
	var last := t0
	await process_frame
	while true:
		var now := Time.get_ticks_usec()
		var t := float(now - t0) / 1e6
		if t >= seconds:
			break
		if per_frame.is_valid():
			per_frame.call(t / seconds, t)
		await process_frame
		var after := Time.get_ticks_usec()
		frames.append(float(after - last) / 1000.0)
		last = after
		calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if calls[calls.size() - 1] > worst_calls and calls.size() > 5:
			worst_calls = calls[calls.size() - 1]
			worst_u = t / seconds
			worst_t = t
		if frames[frames.size() - 1] > slow_ms and frames.size() > 5:
			slow_ms = frames[frames.size() - 1]
			slow_u = t / seconds
		if frames[frames.size() - 1] > 33.0 and frames.size() > 5:
			var hero: Node3D = null
			if _lv_for_breakdown != null:
				hero = _lv_for_breakdown.get("player_actor") as Node3D
			# Why: script time, physics time, nodes added this frame, pipelines compiled this frame.
			var vp_rid := get_root().get_viewport_rid()
			var why := "nav %.1f ms, render cpu %.1f gpu %.1f ms, proc %.1f ms phys %.1f ms nodes %+d pipelines %d/%d/%d vram %.0f MB" % [
				Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(vp_rid),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - _last_nodes,
				int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)),
				int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)),
				int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			]
			# Since the previous process_frame (ms): when drawing started and ended, when physics and process ran.
			why += "; since last proc: proc_end %.1f pre %.1f post %.1f phys %.1f phys_end %.1f proc %.1f (ticks %d) pipes draw %d spec %d" % [
				(_st[&"pend"] - _prev_proc_us) / 1000.0, (_st[&"pre"] - _prev_proc_us) / 1000.0, (_st[&"post"] - _prev_proc_us) / 1000.0,
				(_st[&"phys"] - _prev_proc_us) / 1000.0, (_st[&"phend"] - _prev_proc_us) / 1000.0, (_st[&"proc"] - _prev_proc_us) / 1000.0, _phys_n,
				int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))]
			if ai != null and is_instance_valid(ai):
				var lp: Dictionary = ai.get(&"last_parts")
				var ai_us := 0
				for k: String in lp.keys():
					ai_us += int(lp[k])
				why += "; ai %.1f ms" % (ai_us / 1000.0)
			over_33.append("%.1f ms at u=%.3f%s [%s]" % [frames[frames.size() - 1], t / seconds, (" hero (%.0f, %.0f)" % [hero.global_position.x, hero.global_position.z]) if hero != null else "", why])
		var rec := [frames[frames.size() - 1], -1.0, -1.0, -1.0, -1.0,
			RenderingServer.viewport_get_measured_render_time_gpu(get_root().get_viewport_rid()),
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.0,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - _last_nodes,
			int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)) - pipes_prev]
		pipes_prev = int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))
		if ai != null and is_instance_valid(ai):
			var lp2: Dictionary = ai.get(&"last_parts")
			for k2: String in lp2.keys():
				rec[7] += int(lp2[k2]) / 1000.0
		_last_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if _prev_proc_us > 0 and _st[&"post"] > _st[&"pre"] and _st[&"pre"] >= _st[&"pend"] and _st[&"pend"] > _prev_proc_us:
			rec[1] = (_st[&"pend"] - _prev_proc_us) / 1000.0
			rec[2] = (_st[&"pre"] - _st[&"pend"]) / 1000.0
			rec[3] = (_st[&"post"] - _st[&"pre"]) / 1000.0
			rec[4] = (_st[&"proc"] - _st[&"post"]) / 1000.0
			(ph["proc"] as Array).append((_st[&"pend"] - _prev_proc_us) / 1000.0)
			(ph["to_draw"] as Array).append((_st[&"pre"] - _st[&"pend"]) / 1000.0)
			(ph["draw"] as Array).append((_st[&"post"] - _st[&"pre"]) / 1000.0)
			(ph["after_draw"] as Array).append((_st[&"proc"] - _st[&"post"]) / 1000.0)
		recs.append(rec)
		_prev_proc_us = _st[&"proc"]
		_phys_n = 0
		prims = maxi(prims, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if frames.size() > 10:
		frames = frames.slice(5)   # drop the first frames after the teleport
		calls = calls.slice(5)
		recs = recs.slice(5)
	var s := frames.duplicate()
	s.sort()
	var n := s.size()
	var worst := s.slice(maxi(0, n - maxi(1, n / 100)))
	var worst_avg := 0.0
	for v: float in worst:
		worst_avg += v
	worst_avg /= float(worst.size())
	var total := 0.0
	for v: float in s:
		total += v
	var cs := calls.duplicate()
	cs.sort()
	var row := {"label": label, "resolution": [_res.x, _res.y], "seconds": seconds, "frames": n,
		"frame_ms_p50": snappedf(s[n / 2], 0.01), "frame_ms_p95": snappedf(s[int(n * 0.95)], 0.01), "frame_ms_max": snappedf(s[n - 1], 0.01),
		"fps_avg": snappedf(1000.0 * n / total, 0.1), "fps_1pct_low": snappedf(1000.0 / worst_avg, 0.1), "fps_min": snappedf(1000.0 / s[n - 1], 0.1),
		"draw_calls_max": cs[cs.size() - 1], "draw_calls_p50": cs[cs.size() / 2], "primitives_max": prims}
	row["worst_calls_at_u"] = snappedf(worst_u, 0.001)
	row["slowest_frame_at_u"] = snappedf(slow_u, 0.001)
	row["frames_over_33ms"] = over_33.size()
	var phs := {}
	for k: String in ph:
		var a: Array = (ph[k] as Array).duplicate()
		a.sort()
		if a.size() > 10:
			phs[k] = [snappedf(float(a[a.size() / 2]), 0.1), snappedf(float(a[int(a.size() * 0.95)]), 0.1), snappedf(float(a[int(a.size() * 0.99)]), 0.1), snappedf(float(a[a.size() - 1]), 0.1)]
	row["phases_ms_p50_p95_p99_max"] = phs
	row["frames_over_33ms_where"] = over_33.slice(0, 12)
	row["worst_1pct_made_of"] = _worst_made_of(recs)
	if ai != null and is_instance_valid(ai):
		# The AI director's own share (AiDirector.tick by part): its worst tick and the ticks over 6 ms.
		row["ai_director"] = ai.call(&"perf_summary")
	if _do_breakdown and per_frame.is_valid() and _lv_for_breakdown != null:
		per_frame.call(worst_u, worst_t)
		await _frames(30)
		var bd: Dictionary = await _BreakdownT.measure(self, _lv_for_breakdown, _lv_for_breakdown.get("world") as Node)
		row["breakdown_at_worst"] = bd["layers"]
		row["world_only_at_worst"] = bd["world_only"]
		row["total_at_worst_replayed"] = bd["total"]
		print("route_perf: BREAKDOWN %s | u=%.3f | %s" % [label.left(40), worst_u, bd["text"]])
	_perf.append(row)
	print("route_perf: PERF ", JSON.stringify(row))


func _ai_director() -> Object:
	if _lv_for_breakdown == null or not is_instance_valid(_lv_for_breakdown):
		return null
	var ai: Variant = _lv_for_breakdown.get("ai_director")
	return ai as Object if ai is Object and is_instance_valid(ai) and (ai as Object).has_method(&"perf_summary") else null


func _perf_static(label: String, w: int, h: int) -> void:
	await _set_res(Vector2i(w, h))
	await _sample(label, PATH_SECONDS, Callable())


func _valley_perf(lv: Node) -> void:
	_lv_for_breakdown = lv
	var ai0 := _ai_director()
	if ai0 != null:
		_ai_since_load = ai0.call(&"perf_summary") as Dictionary
		print("route_perf: AI director since the valley loaded ", JSON.stringify(_ai_since_load))
	for nm: String in _hide:
		for hn: Node in root.find_children(nm, "Node3D", true, false):
			(hn as Node3D).visible = false
			print("route_perf: hidden for this run: ", hn.get_path())
	for nm: String in _pause:
		for pn: Node in root.find_children(nm, "Node", true, false):
			pn.process_mode = Node.PROCESS_MODE_DISABLED
			print("route_perf: paused for this run: ", pn.get_path())
	if not _pause.is_empty():
		var names: Array[String] = []
		for c in lv.get_children():
			names.append("%s(%s)" % [c.name, c.get_class()])
		print("route_perf: valley children: ", ", ".join(names))
	var world: Variant = lv.get("world")
	var actor := lv.get("player_actor") as Node3D
	var pc: Variant = lv.get("player_ctrl")
	# noon, clear: the same light as the contact sheet
	lv.call("set_live_weather", "clear")
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.get("biome_id")), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 12
	snap["minute"] = 0
	var relight := func() -> void:
		var c := actor.global_position
		lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(c.x, c.y - 1.2, c.z), "volume_radius": 18.0,
			"volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
	var put := func(x: float, z: float, yaw_dir: Vector2) -> void:
		var y := float(world.call("ground_y_at", x, z)) + 0.05
		world.call("teleport_player", actor, Vector3(x, maxf(y, actor.global_position.y - 0.5) if absf(actor.global_position.x - x) < 1.0 and absf(actor.global_position.z - z) < 1.0 else y + 0.3, z))
		var d := yaw_dir.normalized()
		actor.set("face_yaw", atan2(d.x, d.y))
		pc.set("cam_yaw", atan2(-d.x, -d.y))
	# 1. Belorgard square: walk a 7 m circle while the camera orbits once.
	var laps := maxf(1.0, roundf(_long_s / PATH_SECONDS))
	var square := func(u: float, _t: float) -> void:
		var a := u * TAU * laps
		put.call(sin(a) * 7.0, -3.0 + cos(a) * 7.0, Vector2(cos(a * 2.0), sin(a * 2.0)))
	put.call(0.0, 4.0, Vector2(0, -1))
	await _seconds(2.0)
	relight.call()
	await _set_res(Vector2i(1920, 1080))
	var path_s := _long_s if _long_s > 0.0 else PATH_SECONDS
	if _exp:
		await _square_experiments(lv, square)
		return
	if _exp2:
		await _resident_experiments(lv, square, put)
		return
	if _exp3:
		await _drawcall_census(lv, square)
		return
	await _sample("Valley, Belorgard square, third person (walk a circle, camera orbits)", path_s, square)
	if _long_s <= 0.0:
		await _set_res(Vector2i(2560, 1080))
		await _sample("Valley, Belorgard square, third person (walk a circle, camera orbits)", PATH_SECONDS, square)
		await _set_res(Vector2i(1920, 1080))
	var leg_s := _long_s * 0.5 if _long_s > 0.0 else PATH_SECONDS
	# 2. East highroad at speed: 8 m/s from the crossroads to x = 240.
	var roads: Dictionary = world.call("get_road_splines")
	var hr: PackedVector2Array = roads.get("east_caravan_highroad", PackedVector2Array())
	var along := func(pts: PackedVector2Array, u: float) -> Array:
		var f := clampf(u, 0.0, 0.999) * float(pts.size() - 1)
		var i := int(f)
		var p := pts[i].lerp(pts[i + 1], f - float(i))
		return [p, pts[i + 1] - pts[i]]
	put.call(hr[0].x, hr[0].y, hr[1] - hr[0])
	await _seconds(1.5)
	relight.call()
	await _sample("Valley, east highroad at speed (crossroads to the east edge, 8 m/s)", leg_s, func(u: float, _t: float) -> void:
		var r: Array = along.call(hr, u)
		put.call((r[0] as Vector2).x, (r[0] as Vector2).y, r[1]))
	# 3. Deepwood trail.
	var dw: PackedVector2Array = roads.get("deepwood_glade_trail", PackedVector2Array())
	put.call(dw[0].x, dw[0].y, dw[1] - dw[0])
	await _seconds(1.5)
	relight.call()
	await _sample("Valley, Deepwood trail end to end", leg_s, func(u: float, _t: float) -> void:
		var r: Array = along.call(dw, u)
		put.call((r[0] as Vector2).x, (r[0] as Vector2).y, r[1]))
	if _long_s > 0.0:
		return
	# 4. Combat: stand in the bandit camp with the shield up, camera orbiting.
	var camp: Vector3 = (world.call("get_combat_anchors") as Dictionary).get("watchtower_bandit_camp", {}).get("center", Vector3(-42, 20.6, 172))
	put.call(camp.x + 5.0, camp.z - 5.0, Vector2(-1, 1))
	await _seconds(1.5)
	relight.call()
	var fsm: Variant = actor.get("fsm")
	if fsm != null:
		fsm.call("set_block", true)
	await _sample("Combat encounter (bandit camp, blocking, camera orbits)", PATH_SECONDS, func(u: float, _t: float) -> void:
		pc.set("cam_yaw", u * TAU))
	if fsm != null:
		fsm.call("set_block", false)
	put.call(0.0, 4.0, Vector2(0, -1))
	await _seconds(1.0)
	if _do_rollover:
		await _rollover_perf(lv)


func _dc_median(n := 5) -> int:
	var v: Array[int] = []
	for i in n:
		await process_frame
		v.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	v.sort()
	return v[n / 2]


func _geo_count(n: Node) -> int:
	return n.find_children("*", "GeometryInstance3D", true, false).size() + (1 if n is GeometryInstance3D else 0)


func _drawcall_census(lv: Node, square: Callable) -> void:
	# The peak view: 12 stops round the square's circle.
	var best_u := 0.0
	var best := -1
	var stops: Array = []
	for i in 12:
		var u := float(i) / 12.0
		square.call(u, 0.0)
		await _frames(6)
		var dc: int = await _dc_median()
		stops.append([snappedf(u, 0.01), dc])
		if dc > best:
			best = dc
			best_u = u
	square.call(best_u, 0.0)
	await _frames(10)
	var base: int = await _dc_median(7)
	# The parts: the valley's children, the world's, and one level below any part with many meshes.
	var parts: Array[Node] = []
	var world: Node = lv.get("world") as Node
	for c in lv.get_children():
		if c is Node3D and c != world and _geo_count(c) > 0:
			parts.append(c)
	if world != null:
		for c in world.get_children():
			if c is Node3D and _geo_count(c) > 0:
				parts.append(c)
				if _geo_count(c) > 60:
					for g in c.get_children():
						if g is Node3D and _geo_count(g) > 8:
							parts.append(g)
	var rows: Array = []
	for p: Node in parts:
		var n3 := p as Node3D
		if not n3.visible:
			continue
		n3.visible = false
		var hid: int = await _dc_median()
		n3.visible = true
		var geos := p.find_children("*", "GeometryInstance3D", true, false)
		if p is GeometryInstance3D:
			geos.append(p)
		var was: Array = []
		for g: GeometryInstance3D in geos:
			was.append(g.cast_shadow)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var noshadow: int = await _dc_median()
		for i in geos.size():
			(geos[i] as GeometryInstance3D).cast_shadow = was[i]
		rows.append({"part": str(lv.get_path_to(p)), "geos": geos.size(), "hidden_drop": base - hid, "shadow_drop": base - noshadow})
		print("route_perf: DC %s geos=%d hidden_drop=%d shadow_drop=%d" % [lv.get_path_to(p), geos.size(), base - hid, base - noshadow])
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["hidden_drop"]) > int(b["hidden_drop"]))
	# The sun's shadow as a whole.
	var sun: DirectionalLight3D = null
	for l: Node in lv.find_children("*", "DirectionalLight3D", true, false):
		if (l as DirectionalLight3D).shadow_enabled and (l as DirectionalLight3D).visible:
			sun = l
			break
	var no_sun := -1
	if sun != null:
		sun.shadow_enabled = false
		no_sun = await _dc_median()
		sun.shadow_enabled = true
	await _save("drawcalls_peak_view")
	_write("drawcalls.json", {"stops": stops, "peak_u": best_u, "base": base, "sun_shadow_drop": base - no_sun if no_sun >= 0 else -1,
		"sun": str(sun.get_path()) if sun != null else "", "splits": sun.directional_shadow_mode if sun != null else -1,
		"shadow_max_distance": sun.directional_shadow_max_distance if sun != null else -1.0, "parts": rows})


func _resident_experiments(lv: Node, square: Callable, put: Callable) -> void:
	var lbl := "Square exp2: "
	# A B A B: the PC is shared, so each case is sampled twice, interleaved.
	var ai: Variant = lv.get("ai_director")
	for rep in 2:
		await _sample(lbl + "as is", 30.0, square)
		ValleyResidents.pose_stagger = false
		await _sample(lbl + "pose stagger off", 30.0, square)
		ValleyResidents.pose_stagger = true
		if ai is Node:
			# Really paused: LivingValley calls AiDirector.tick itself, so the reference is taken away as well
			# (exp=1's "paused" only stopped the director's children: its tick still ran).
			(ai as Node).process_mode = Node.PROCESS_MODE_DISABLED
			lv.set("ai_director", null)
			await _sample(lbl + "AI director detached (no tick, no rigs)", 20.0, square)
			lv.set("ai_director", ai)
			(ai as Node).process_mode = Node.PROCESS_MODE_INHERIT
	# Film strips: stand still at the square's south side looking north, find walkers at two distance bands.
	put.call(0.0, 12.0, Vector2(0, -1))
	await _seconds(2.0)
	# Nothing moves but the world: is the cost in the camera's motion (culling, streaming) or always there?
	await _sample(lbl + "standing still, looking north", 20.0, func(_u: float, _t: float) -> void: pass)
	for every in [2, 3, 1]:
		await _strip(ai, every)


## Eight consecutive drawn frames of one walking resident posed every `every` frames, cropped and set side by side:
## `strip_every<n>.png`. Stepping would show as limbs frozen while the body slides.
func _strip(ai: Variant, every: int) -> void:
	var res: Variant = (ai as Object).get("residents") if ai is Object else null
	var cam := root.get_viewport().get_camera_3d()
	if res == null or cam == null:
		print("route_perf: strip: no residents or camera")
		return
	var pick: Variant = null
	for t in 1800:
		for a: Variant in (res as Object).get("agents"):
			var rig: Variant = a.get("rig")
			if rig == null or not (rig as Node3D).visible or float(a.get("speed_now")) <= 0.0:
				continue
			var p: Vector3 = (rig as Node3D).global_position + Vector3(0, 0.9, 0)
			if int(a.get("pose_every")) == every and cam.is_position_in_frustum(p):
				pick = a
				break
		if pick != null:
			break
		await process_frame
	if pick == null:
		print("route_perf: strip every %d: no walker found" % every)
		return
	var tiles: Array[Image] = []
	var seen_every: Array = []
	for f in 8:
		await RenderingServer.frame_post_draw
		var rig3 := pick.get("rig") as Node3D
		var p3 := rig3.global_position + Vector3(0, 0.9, 0)
		var sp := cam.unproject_position(p3)
		var vp_sz := root.get_viewport().get_visible_rect().size
		var img := root.get_texture().get_image()
		var k := float(img.get_width()) / vp_sz.x
		var px_m := absf(cam.unproject_position(rig3.global_position).y - cam.unproject_position(rig3.global_position + Vector3(0, 1.0, 0)).y)
		var h := int(clampf(px_m * 2.6, 40.0, 600.0) * k)   # the whole figure (about 1.8 m) with a margin
		var w := int(h * 0.6)
		var r := Rect2i(int(sp.x * k) - w / 2, int(sp.y * k) - h / 2, w, h).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var tile := img.get_region(r)
		tile.resize(120, 200, Image.INTERPOLATE_LANCZOS)
		tiles.append(tile)
		seen_every.append(int(pick.get("pose_every")))
	var strip := Image.create(120 * tiles.size(), 200, false, tiles[0].get_format())
	for i in tiles.size():
		strip.blit_rect(tiles[i], Rect2i(0, 0, 120, 200), Vector2i(120 * i, 0))
	var nm := "strip_every%d" % every
	strip.save_png("%s/%s.png" % [_out, nm])
	print("route_perf: saved %s resident %s pose_every %s" % [nm, String(pick.get("key")), str(seen_every)])


func _square_experiments(lv: Node, square: Callable) -> void:
	var lbl := "Square exp: "
	await _sample(lbl + "as is", 20.0, square)
	await _set_res(Vector2i(1280, 720))
	await _sample(lbl + "1280x720 window", 20.0, square)
	await _set_res(Vector2i(1920, 1080))
	var suns: Array = []
	for l: Node in root.find_children("*", "DirectionalLight3D", true, false):
		if (l as Light3D).shadow_enabled:
			suns.append(l)
			(l as Light3D).shadow_enabled = false
	await _sample(lbl + "sun shadows off", 20.0, square)
	for l: Light3D in suns:
		l.shadow_enabled = true
	var ai: Variant = lv.get("ai_director")
	if ai is Node:
		(ai as Node).process_mode = Node.PROCESS_MODE_DISABLED
		await _sample(lbl + "AI director paused", 20.0, square)
		(ai as Node).process_mode = Node.PROCESS_MODE_INHERIT
	var env: Environment = root.get_viewport().get_camera_3d().get_world_3d().environment if root.get_viewport().get_camera_3d() != null else null
	if env == null:
		for we: Node in root.find_children("*", "WorldEnvironment", true, false):
			env = (we as WorldEnvironment).environment
	if env != null:
		var vf := env.volumetric_fog_enabled
		var ss := env.ssao_enabled
		var sl := env.sdfgi_enabled
		var gl := env.glow_enabled
		env.volumetric_fog_enabled = false
		env.ssao_enabled = false
		env.sdfgi_enabled = false
		env.glow_enabled = false
		await _sample(lbl + "fog/ssao/sdfgi/glow off", 20.0, square)
		env.volumetric_fog_enabled = vf
		env.ssao_enabled = ss
		env.sdfgi_enabled = sl
		env.glow_enabled = gl
	await _sample(lbl + "as is (again)", 20.0, square)


## WS4: the frame cost of the living clock's day rollover. The Chronicle is moved to 23:00 and the sky set running
## from there with a short day (1 game hour = 3 real seconds), so midnight falls 3 s into a 12 s sample on the
## square; the Chronicle's day step and its refresh jobs (news, prices and quests, weather) each take one frame.
func _rollover_perf(lv: Node) -> void:
	var clock: Variant = lv.get("living_clock")
	var rig: Variant = lv.get("atmosphere_rig")
	if clock == null or rig == null:
		_step("Day rollover frame (living clock)", false, "the valley has no living_clock or atmosphere_rig")
		return
	var ch: Object = lv.get("session").get("chronicle")
	var t := int(ch.call("get_tick"))
	var to_23 := posmod(23 * 60 - posmod(t, 1440), 1440)
	if to_23 > 0:
		clock.call("advance_minutes", to_23)
	clock.call("flush_jobs")
	var old_len := float(rig.get("day_length_min"))
	rig.call("set_day_length_min", 1.2)
	rig.call("set_hour", 23.0, false)
	clock.call("bind_rig", rig)
	clock.call("reset_perf")
	await _sample("Day rollover on the square (living clock: Chronicle day step + refresh jobs)", 12.0, Callable())
	var perf: Dictionary = clock.call("perf_report")
	_perf[_perf.size() - 1]["living_clock"] = perf
	_step("Day rollover frame (living clock)", int(perf.get("days_crossed", 0)) >= 1,
		"rollover step %.2f ms, worst clock frame %.2f ms, jobs %s" % [float(perf.get("max_rollover_step_usec", 0)) / 1000.0,
		float(perf.get("max_frame_usec", 0)) / 1000.0, str(perf.get("job_max_usec", {}))])
	rig.call("set_day_length_min", old_len)
