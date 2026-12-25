extends SceneTree
## P1 perf: load and door times through the real launcher, windowed (never headless):
##   godot --path game --script res://tools/visual_audit/door_perf.gd -- out=<dir> --saves-root=<dir>/saves --prefs-dir=<dir>/prefs [walk=20] [doors=2] [cont=1] [shots=1]
## Steps: title -> New Journey -> valley; valley -> the Flagon's door -> inn; inn -> its door -> valley (x doors);
## valley -> title -> Continue. Each step: the wall time from the trigger to the first frame drawn with the new
## scene, the launcher's swap phases (RealmLauncher.last_swap_timings), the world's own build stages, and every frame
## over 100 ms in the `walk` seconds after (the hero walks a circle, the camera turns), with the frame's phases.
## Writes doors.json (and a first-frame PNG per step with shots=1).

var _out := "user://visual_audit/doors"
var _walk := 20.0
var _doors := 2
var _do_continue := true
var _shots := true
var _free_probe := false
var _square := false
var _no_inn := false
var _tiles_card_off := false
var _mesh_diff := false   # meshdiff=1: from 1 s to 5 s of each walk, name the meshes that changed in a long frame
var _launcher: Node
var _rows: Array = []
var _res := Vector2i(1920, 1080)
var _post_us: Array[int] = []
var _pre_us: Array[int] = []
## P1 perf: the pipeline monitors at each drawn frame for a while after a trigger (are they per frame or totals?).
var _pipe_log: Array = []
var _pipe_log_left := 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("walk="):
			_walk = float(a.substr(5))
		elif a.begins_with("doors="):
			_doors = int(a.substr(6))
		elif a == "cont=0":
			_do_continue = false
		elif a == "shots=0":
			_shots = false
		elif a == "square=1":      # after New Journey: noon frames of Belorgard's square and the waypost; quit
			_square = true
		elif a == "noinn=1":      # ablation: no Flagon built behind play (launcher.prewarm_inn_on_start off)
			_no_inn = true
		elif a == "meshdiff=1":
			_mesh_diff = true
		elif a == "tilescard=0":   # ablation: the inn's tiles upload behind play, not under the card
			_tiles_card_off = true
		elif a == "freeprobe=1":   # after New Journey: time the valley's teardown, exit from the tree and free; quit
			_free_probe = true
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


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
	return _find(func(n: Node) -> bool: return n.has_method("launch_new_world") and n.has_method("show_screen") and n.is_visible_in_tree())


## The active world (parked worlds stay in the tree: ask the launcher).
func _valley() -> Node:
	var w: Variant = _launcher.get("active_world") if _launcher != null else null
	return w as Node if w is Node and is_instance_valid(w) and (w as Node).has_method("action_quick_save") else null


func _inn() -> Node:
	var w: Variant = _launcher.get("active_world") if _launcher != null else null
	return w as Node if w is Node and is_instance_valid(w) and String((w as Node).scene_file_path).ends_with("inn_evening.tscn") else null


func _on_post() -> void:
	_post_us.append(Time.get_ticks_usec())
	if _pipe_log_left > 0:
		_pipe_log_left -= 1
		_pipe_log.append(_pipes())


## The five pipeline-compilation monitors: canvas, mesh, surface, draw, specialization.
func _pipes() -> Array[int]:
	return [int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))]


func _on_pre() -> void:
	_pre_us.append(Time.get_ticks_usec())


func _save(name: String) -> void:
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, name])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("door_perf: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(_res)
	RenderingServer.frame_post_draw.connect(_on_post)
	RenderingServer.frame_pre_draw.connect(_on_pre)
	var t_boot := Time.get_ticks_usec()
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	if _no_inn:
		_launcher.set("prewarm_inn_on_start", false)
	if _tiles_card_off:
		_launcher.set("inn_tiles_behind_card", false)
	var boot := await _until_drawn(t_boot, func() -> bool: return _menu() != null)
	var q := load("res://polish/graphics_quality.gd")
	var start_q := str(q.call("get_current_preset_name"))
	q.call("apply_preset", "High", null, root)     # the brief measures on High; new worlds read the current preset
	_rows.append({"step": "boot -> title", "first_frame_ms": boot["first_frame_ms"], "preset_at_boot": start_q})
	await _seconds(2.0)
	var menu := _menu()
	if menu == null:
		_finish("no title screen")
		return
	# 1. New Journey, as the wizard's last button does it.
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	await _step("New Journey -> first valley frame", func() -> void: menu.call("launch_new_world"), func() -> bool: return _valley() != null, "new_journey")
	await _after_load("valley")
	if _square:
		await _square_frames()
		_finish("square")
		return
	if _free_probe:
		await _probe_free()
		_finish("freeprobe")
		return
	for i in _doors:
		var lv := _valley()
		if lv == null:
			break
		var door: Variant = lv.get_node_or_null("FlagonDoor")
		if door == null:
			door = FlagonDoor.of(lv)
		var e: Dictionary = door.call("entry")
		var actor := lv.get("player_actor") as Node3D
		if not e.is_empty() and actor != null:
			(lv.get("world") as Object).call("teleport_player", actor, (e["outside"] as Vector3) + Vector3(0, 0.1, 0))
			await _seconds(1.0)
		await _step("Valley -> Flagon door -> first inn frame (%d)" % (i + 1), func() -> void: door.call("enter"), func() -> bool: return _inn() != null and _valley() == null, "door_in_%d" % (i + 1))
		await _after_load("inn")
		var inn := _inn()
		if inn == null:
			break
		await _step("Inn -> its door -> first valley frame (%d)" % (i + 1), func() -> void: inn.call("action_leave_interior"), func() -> bool: return _valley() != null and _inn() == null, "door_out_%d" % (i + 1))
		await _after_load("valley")
	if _do_continue:
		var lv2 := _valley()
		if lv2 != null:
			lv2.call("action_quick_save", true)
			await _seconds(0.5)
			lv2.call("request_return_to_menu")
			await _seconds(3.0)
			var m := _menu()
			if m != null:
				await _step("Title -> Continue -> first valley frame", func() -> void: m.call("trigger_continue"), func() -> bool: return _valley() != null, "continue")
				await _after_load("valley")
	_finish("")


## Waits until `ready_pred` holds and a frame has been drawn after it; returns the wall time from `t0`.
func _until_drawn(t0: int, ready_pred: Callable, timeout_s: float = 180.0) -> Dictionary:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while not ready_pred.call() and Time.get_ticks_msec() < end:
		await process_frame
	var n0 := _post_us.size()
	while _post_us.size() <= n0 and Time.get_ticks_msec() < end:
		await process_frame
	var t1: int = _post_us[_post_us.size() - 1] if _post_us.size() > n0 else Time.get_ticks_usec()
	return {"first_frame_ms": (t1 - t0) / 1000, "ok": bool(ready_pred.call())}


func _step(label: String, trigger: Callable, ready_pred: Callable, shot: String) -> void:
	await RenderingServer.frame_post_draw
	var n_before := _post_us.size()
	var t0 := Time.get_ticks_usec()
	var f0 := Engine.get_process_frames()
	_pipe_log = [_pipes()]
	_pipe_log_left = 400
	LoadTrace.reset()
	var veil0: Object = _launcher.call(&"loading_veil") if _launcher.has_method(&"loading_veil") else null
	var pumped0 := int(veil0.get(&"pumped")) if veil0 != null and veil0.get(&"pumped") != null else 0
	if veil0 != null and _shots and veil0.get(&"pump_capture_dir") != null:
		veil0.set(&"pump_capture_dir", "%s/pump_%s" % [_out, shot])
		DirAccess.make_dir_recursive_absolute("%s/pump_%s" % [_out, shot])
	trigger.call()
	var veil: Object = _launcher.call(&"loading_veil") if _launcher.has_method(&"loading_veil") else null
	var raised0 := int(veil.get(&"raised")) if veil != null else 0
	var seen := false
	if _shots and veil != null:
		for i in 30:
			await process_frame
			seen = seen or bool(veil.call(&"is_up"))
			if bool(veil.call(&"is_up")) and float((veil.get_child(0) as Control).modulate.a) > 0.99:
				break
		if not ready_pred.call():
			await _save("veil_" + shot)
	var r := await _until_drawn(t0, ready_pred)
	var t_first := Time.get_ticks_usec()
	# The frozen time: the longest gap between two drawn frames from the trigger to the first new frame.
	var longest := 0
	var gaps: Array[int] = []
	var prev := t0
	for i in range(n_before, _post_us.size()):
		var g := _post_us[i] - prev
		gaps.append(g / 1000)
		longest = maxi(longest, g)
		prev = _post_us[i]
	# The first new frame split: trigger -> its draw start (swap + freeing the old world + deferred work) and the
	# draw itself (pipelines, shadows: render_first_ms).
	var pre_first := 0
	for pu: int in _pre_us:
		if pu <= _post_us[_post_us.size() - 1]:
			pre_first = pu
	var row := {"step": label, "to_draw_start_ms": (pre_first - t0) / 1000, "render_first_ms": (_post_us[_post_us.size() - 1] - pre_first) / 1000, "first_frame_ms": r["first_frame_ms"], "ok": r["ok"], "longest_frozen_ms": longest / 1000,
		"frames_drawn_until_first": gaps.size(), "process_frames": Engine.get_process_frames() - f0,
		"loading_screen_seen": seen or (veil != null and int(veil.get(&"raised")) > raised0)}
	row["prewarm_inn_ms"] = int(_launcher.get("last_prewarm_ms"))
	row["inn_sweep"] = _launcher.get("last_inn_sweep")
	var sti: Variant = _launcher.get("last_staged_inn")
	row["staged_inn"] = (sti as Dictionary).duplicate(true) if sti is Dictionary else {}
	if veil != null:
		var end := Time.get_ticks_msec() + 5000
		while bool(veil.call(&"is_up")) and Time.get_ticks_msec() < end:
			await process_frame
		row["veil_down_ms"] = (Time.get_ticks_usec() - t0) / 1000
		row["veil_after_first_ms"] = (Time.get_ticks_usec() - t_first) / 1000
		if veil.get(&"pumped") != null:
			row["veil_pumped_frames"] = int(veil.get(&"pumped")) - pumped0
			row["veil_sweep"] = veil.get(&"last_sweep")
			veil.set(&"pump_capture_dir", "")
	var vt: Variant = _launcher.get("last_veiled_timings")
	if vt is Dictionary and not (vt as Dictionary).is_empty():
		row["veiled"] = (vt as Dictionary).duplicate()
		row["veiled"]["raise_after_trigger_ms"] = (int(vt["raised_at_us"]) - t0) / 1000
		(row["veiled"] as Dictionary).erase("raised_at_us")
		_launcher.set("last_veiled_timings", {})
	var sw: Variant = _launcher.get("last_swap_timings")
	if sw is Dictionary:
		row["swap"] = (sw as Dictionary).duplicate()
	var w: Node = _valley()
	if w != null and w.get("world") != null:
		row["world_stages"] = (w.get("world") as Object).get("build_timings")
		row["valley_ready"] = w.get("ready_timings")
		var who: Variant = w.get("hud_orchestrator")
		if who is Object and is_instance_valid(who):
			row["whud_ms"] = ((who as Object).get("build_ms") as Dictionary).duplicate()
		var ow: Variant = (w.get("world") as Object).get("overworld")
		if ow != null and (ow as Object).get("stats") is Dictionary:
			var keep := {}
			var st: Dictionary = (ow as Object).get("stats")
			for k: String in st:
				if k.ends_with("_ms") or k.begins_with("t_") or k == "craft_cache" or k == "slow_prefabs":
					keep[k] = st[k]
			row["overworld_stats"] = keep
	row["trace"] = LoadTrace.snapshot()
	var inn := _inn()
	if inn != null and inn.get("load_ms") != null:
		row["inn_ready"] = inn.get("load_ms")
	_rows.append(row)
	print("door_perf: STEP ", JSON.stringify(row))
	await _save("first_" + shot)


## The seconds after a load: the hero walks a 4 m circle where it stands and the camera turns; frames over 100 ms
## (and over 33 ms) with their phases.
func _after_load(kind: String) -> void:
	var lv := _valley() if kind == "valley" else _inn()
	if lv == null:
		return
	var q := load("res://polish/graphics_quality.gd")
	if str(q.call("get_current_preset_name")) != "High":
		q.call("apply_preset", "High", lv, root)
	var actor: Node3D = lv.get("player_actor") as Node3D
	var pc: Variant = lv.get("player_ctrl")
	if pc != null:
		(pc as Object).set("input_enabled", false)
	var center := actor.global_position if actor != null else Vector3.ZERO
	var frames: Array[float] = []
	var over_100: Array[String] = []
	var over_33 := 0
	var t0 := Time.get_ticks_usec()
	var last := t0
	var last_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var inn_diag := func() -> String:
		if kind != "inn" or lv.get("bubble") == null:
			return ""
		var b: Object = lv.get("bubble")
		var st: Variant = lv.get("mview").get("stream") if lv.get("mview") != null else null
		var sd := ""
		if st != null:
			sd = " stream %d/%d lockstep_builds %d late %d" % [int((st as Object).call("ready_count")), int((st as Object).call("total")),
				int((st as Object).get("lockstep_builds")), int((st as Object).get("late"))]
		return " bubble host %.1f people %.1f slow_ticks %d%s" % [float((b.get("perf") as Dictionary).get("host", 0.0)),
			float((b.get("perf") as Dictionary).get("people", 0.0)), (b.get("slow_ticks") as Array).size(), sd]
	var diag0: String = inn_diag.call()
	# P1 perf: which load-trace spans (the parked inn's steps, ...) and how many new player pages ran in a long frame.
	var spans_prev := LoadTrace.snapshot()
	var pages_of := func() -> int:
		var wh: Variant = lv.get("hud_orchestrator") if lv.get("hud_orchestrator") != null else lv.get("world_hud")
		if wh == null or not is_instance_valid(wh) or (wh as Object).get("screens_host") == null:
			return 0
		return ((wh as Object).get("screens_host").get("page_build_ms") as Dictionary).size()
	var pages_prev: int = pages_of.call()
	# P1 perf (round six): a long frame's phases, to name what is not script time: when drawing started and ended and
	# how many physics ticks ran since the frame before, the renderer's measured CPU and GPU times, new pipelines.
	var stp := {"pre": 0, "post": 0, "ph": 0}
	var on_pre := func() -> void:
		stp["pre"] = Time.get_ticks_usec()
	var on_post := func() -> void:
		stp["post"] = Time.get_ticks_usec()
	var on_ph := func() -> void:
		stp["ph"] = int(stp["ph"]) + 1
	RenderingServer.frame_pre_draw.connect(on_pre)
	RenderingServer.frame_post_draw.connect(on_post)
	physics_frame.connect(on_ph)
	var vp_rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var pipes_prev := _pipes()
	var buf_prev := Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)
	var mesh_prev := {}
	# The parked Flagon's next build step (staged behind play), before and after each frame.
	var inn_step := func() -> String:
		var pi: Variant = _launcher.get("_inn_build") if _launcher != null else null
		if pi == null:
			pi = _launcher.get("_parked_inn") if _launcher != null else null
		if pi == null or not is_instance_valid(pi) or not (pi as Object).has_method(&"build_steps_left"):
			return "-"
		var sts: Array = (pi as Object).get("_steps")
		return "%s (%d left)" % [String((sts[0] as Array)[0]) if not sts.is_empty() else "done", sts.size()]
	var inn_step_prev: String = inn_step.call()
	while true:
		var t := float(Time.get_ticks_usec() - t0) / 1e6
		if t >= _walk:
			break
		if pc != null and is_instance_valid(pc):
			(pc as Object).set("cam_yaw", t * 0.6)
		if kind == "valley" and actor != null and is_instance_valid(actor) and lv.get("world") != null:
			var a := t * 0.5
			var p := center + Vector3(sin(a) * 4.0, 0.0, cos(a) * 4.0 - 4.0)
			var gy := float((lv.get("world") as Object).call("ground_y_at", p.x, p.z)) + 0.05
			actor.global_position = Vector3(p.x, gy, p.z)
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := float(now - last) / 1000.0
		last = now
		frames.append(dt)
		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var spans_now := LoadTrace.snapshot()
		var pages_now: int = pages_of.call()
		var pipes_now := _pipes()
		var buf_now := Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)
		var mesh_now := {}
		if _mesh_diff and t >= 1.0 and t <= 5.0:
			# Every mesh and multimesh in the tree (the parked inn too): its RID, surfaces and bounds, so a mesh
			# rebuilt in place (same ArrayMesh, new surfaces) shows as well as a new one.
			for g: Node in root.find_children("*", "GeometryInstance3D", true, false):
				var m: Resource = null
				if g is MeshInstance3D:
					m = (g as MeshInstance3D).mesh
				elif g is MultiMeshInstance3D:
					m = (g as MultiMeshInstance3D).multimesh
				if m == null:
					continue
				var sig := str(m.get_rid().get_id())
				if m is Mesh:
					sig += "|%d|%s" % [(m as Mesh).get_surface_count(), str((m as Mesh).get_aabb())]
				else:
					sig += "|%d|%s" % [(m as MultiMesh).instance_count, str((m as MultiMesh).mesh.get_rid().get_id() if (m as MultiMesh).mesh != null else 0)]
				mesh_now[g.get_instance_id()] = sig
		if dt > 33.0:
			over_33 += 1
		if dt > 100.0:
			var ran: Array[String] = []
			for k: String in spans_now:
				var d := float(spans_now[k]) - float(spans_prev.get(k, 0.0))
				if d >= 5.0:
					ran.append("%s %.0f" % [k, d])
			over_100.append("%.0f ms at %.1f s [proc %.1f phys %.1f nodes %+d pipelines c/m/s/d/sp %s%s pages %+d spans %s]" % [dt, t,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				nodes - last_nodes, "/".join(_pipes().map(func(x: int) -> String: return str(x))), inn_diag.call(),
				pages_now - pages_prev, ", ".join(ran)])
			over_100[over_100.size() - 1] += " phases [draw from %.1f to %.1f ms after the last frame, physics ticks %d, render cpu %.1f gpu %.1f ms, new pipelines %s]" % [
				float(int(stp["pre"]) - (now - int(dt * 1000.0))) / 1000.0, float(int(stp["post"]) - (now - int(dt * 1000.0))) / 1000.0, int(stp["ph"]),
				RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu(),
				RenderingServer.viewport_get_measured_render_time_gpu(vp_rid),
				"/".join(range(5).map(func(i: int) -> String: return str(pipes_now[i] - pipes_prev[i])))]
			over_100[over_100.size() - 1] += " buffers %+.1f MB inn step %s -> %s" % [(buf_now - buf_prev) / 1048576.0, inn_step_prev, inn_step.call()]
			if not mesh_prev.is_empty():
				var changed: Array[String] = []
				for id: int in mesh_now:
					if String(mesh_prev.get(id, "")) != String(mesh_now[id]):
						var nd := instance_from_id(id) as Node
						if nd != null and changed.size() < 16:
							changed.append("%s %s" % [str(root.get_path_to(nd)).right(70), nd.get_class()])
				changed.append("(%d of %d changed)" % [mesh_now.keys().filter(func(id: int) -> bool: return String(mesh_prev.get(id, "")) != String(mesh_now[id])).size(), mesh_now.size()])
				over_100[over_100.size() - 1] += " meshes changed %s" % str(changed)
			# Wall clock of the frame's end, so an outside sampler (tools/perf/main_thread_sampler.py) can line up with it.
			over_100[over_100.size() - 1] += " wall %.3f" % Time.get_unix_time_from_system()
		stp["ph"] = 0
		buf_prev = buf_now
		inn_step_prev = inn_step.call()
		mesh_prev = mesh_now
		pipes_prev = pipes_now
		last_nodes = nodes
		spans_prev = spans_now
		pages_prev = pages_now
	RenderingServer.frame_pre_draw.disconnect(on_pre)
	RenderingServer.frame_post_draw.disconnect(on_post)
	physics_frame.disconnect(on_ph)
	if pc != null and is_instance_valid(pc):
		(pc as Object).set("input_enabled", true)
	var s := frames.duplicate()
	s.sort()
	var n := s.size()
	if n == 0:
		return
	var worst := s.slice(maxi(0, n - maxi(1, n / 100)))
	var wa := 0.0
	for v: float in worst:
		wa += v
	wa /= float(worst.size())
	var tot := 0.0
	for v: float in s:
		tot += v
	var row: Dictionary = _rows[_rows.size() - 1]
	# The pipeline monitors per drawn frame since the trigger, only where they changed: [frame index, c, m, s, d, sp].
	var pl: Array = []
	var prev_p: Array = []
	for i in _pipe_log.size():
		if _pipe_log[i] != prev_p:
			pl.append([i] + _pipe_log[i])
			prev_p = _pipe_log[i]
	row["pipelines_by_frame"] = pl.slice(0, 40)
	if kind == "inn":
		row["inn_diag"] = [diag0, inn_diag.call()]
	row["after"] = {"seconds": _walk, "frames": n, "fps_avg": snappedf(1000.0 * n / tot, 0.1), "fps_1pct_low": snappedf(1000.0 / wa, 0.1),
		"frame_ms_p50": snappedf(s[n / 2], 0.1), "frame_ms_max": snappedf(s[n - 1], 0.1), "frames_over_33ms": over_33,
		"frames_over_100ms": over_100.size(), "over_100ms": over_100.slice(0, 16),
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)}
	print("door_perf: AFTER ", JSON.stringify(row["after"]))


## Third-person noon frames of the square: [name, hero x, z, look dir x, z].
const SQUARE_VIEWS := [
	["sq_from_flagon", -14.0, -14.0, 1.0, 0.6],
	["sq_from_south", 0.0, 6.0, 0.0, -1.0],
	["sq_east_waypost", 14.0, -5.0, 1.0, -0.2],
	["sq_waypost_close", 19.5, -3.5, 1.0, -0.8],
	["sq_from_east", 20.0, -12.0, -1.0, 0.2],
]


func _square_frames() -> void:
	var lv := _valley()
	var world: Object = lv.get("world")
	var actor := lv.get("player_actor") as Node3D
	var pc: Object = lv.get("player_ctrl")
	pc.set("input_enabled", false)
	lv.call("set_live_weather", "clear")
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.get("biome_id")), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 12
	snap["minute"] = 0
	for v: Array in SQUARE_VIEWS:
		var x := float(v[1])
		var z := float(v[2])
		world.call("teleport_player", actor, Vector3(x, float(world.call("ground_y_at", x, z)) + 0.3, z))
		var d := Vector2(float(v[3]), float(v[4])).normalized()
		actor.set("face_yaw", atan2(d.x, d.y))
		pc.set("cam_yaw", atan2(-d.x, -d.y))
		lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": actor.global_position, "volume_radius": 18.0,
			"volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
		await _seconds(2.5)
		await _save(String(v[0]))
		_rows.append({"step": "square frame " + String(v[0]), "draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})


func _probe_free() -> void:
	var lv := _valley()
	var t0 := Time.get_ticks_usec()
	_launcher.call("_teardown_realm_travel_waypost")
	lv.call("prepare_for_teardown")
	var t1 := Time.get_ticks_usec()
	var n_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var per: Array = []
	_probe_children(lv, 0, String(lv.name), per)
	var t2 := Time.get_ticks_usec()
	lv.get_parent().remove_child(lv)
	lv.free()
	var t3 := Time.get_ticks_usec()
	per.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var row := {"step": "free probe", "prepare_ms": (t1 - t0) / 1000, "children_ms": (t2 - t1) / 1000, "root_ms": (t3 - t2) / 1000,
		"nodes_before": n_nodes, "top_children [total, exit_tree, free, name, nodes]": per.slice(0, 40)}
	_rows.append(row)
	print("door_perf: FREE ", JSON.stringify(row))


## Frees `n`'s children one by one (deepest first for big ones), timing each: [ms, ms exit tree, ms free, path, nodes].
func _probe_children(n: Node, depth: int, path: String, per: Array) -> void:
	for c: Node in n.get_children():
		var p := path + "/" + String(c.name) + "(" + c.get_class() + ")"
		var nn := _count(c)
		if depth > 0 and nn > 20:
			_probe_children(c, depth - 1, p, per)
		var ta := Time.get_ticks_usec()
		n.remove_child(c)
		var tb := Time.get_ticks_usec()
		c.free()
		var tc := Time.get_ticks_usec()
		per.append([(tc - ta) / 1000, (tb - ta) / 1000, (tc - tb) / 1000, p, nn])


func _count(n: Node) -> int:
	var k := 1
	for c in n.get_children():
		k += _count(c)
	return k


func _finish(err: String) -> void:
	var f := FileAccess.open("%s/doors.json" % _out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "error": err, "walk_s": _walk, "rows": _rows}, "  "))
	f.close()
	# P1 perf (round ten): the staged steps that ran in the last walk (their summed ms since the last step's reset)
	print("door_perf: TRACE_END ", JSON.stringify(LoadTrace.snapshot()))
	print("door_perf: done ", err)
	quit()
