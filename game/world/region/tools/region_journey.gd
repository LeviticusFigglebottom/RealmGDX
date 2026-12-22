extends "res://world/settlement/tools/settlement_walk.gd"
## The country judged as a player crosses it, in the real game (launcher, New Journey, High, 1920x1080): from Belorgard on
## foot to the road, then on horseback along the roads to every settlement in turn (nearest first, `stops` of them) and
## back into Belorgard, nothing teleported. Every frame of each leg is measured (gdrun -m): median, 99th percentile,
## the 1 % low, frames over 33 ms and the draw calls; a picture every `every` metres of the way and at each gate.
##   REALM_REGION=1 godot --path game --script res://world/region/tools/region_journey.gd -- out=<dir>
##     --saves-root=<dir> --prefs-dir=<dir> [stops=3] [every=140] [shots=1] [back=0] [preset=High] [inn=0]
## Prints one "JOURNEY:" line a leg and writes journey.json. Pictures cost a long frame each: shots=0 for clean numbers.

var _saving: Array[int] = []                # pictures being written: claimed before the end, or the pool frees their lambdas after the scripts (exit 139)
var _stops := 3
var _inn := true                             # inn=0 leaves the Flagon unbuilt: what a small card would hold without it
var _preset := "High"                       # preset=Low|Medium|High|Ultra
var _back := true                            # back=0 ends at the last settlement
var _every := 140.0
var _pics := true
var _rec := false
var _dt := PackedFloat32Array()
var _dc := PackedInt32Array()
var _where := PackedVector2Array()
var _last := 0
var _gone := 0.0
var _at := Vector2.INF
var _pic_n := 0
var _skip := 0
var _pipe_n: Array = []
var _draw_ms := 0.0
var _draw_t0 := 0
var _phys_t0 := 0
var _proc_t0 := 0
var _phys_ms := 0.0
var _proc_ms := 0.0
var _long := 100.0                          # ms: a frame this long is named


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"stops": _stops = int(v)
			"back": _back = v != "0"
			"preset": _preset = v
			"inn": _inn = v != "0"
			"every": _every = float(v)
			"shots": _pics = v != "0"
			"long": _long = float(v)
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	load("res://polish/graphics_quality.gd").call("apply_preset", _preset, null, root)      # before anything is drawn: changing it later makes every pipeline anew (50 s)
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	if not _inn:
		_launcher.set("prewarm_inn_on_start", false)
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	var t0 := Time.get_ticks_msec()
	physics_frame.connect(func() -> void:
		if _phys_t0 == 0:
			_phys_t0 = Time.get_ticks_usec())
	process_frame.connect(func() -> void:
		_proc_t0 = Time.get_ticks_usec()
		_phys_ms = (_proc_t0 - _phys_t0) / 1000.0 if _phys_t0 > 0 else 0.0
		_phys_t0 = 0)
	RenderingServer.frame_pre_draw.connect(func() -> void:
		_draw_t0 = Time.get_ticks_usec()
		_proc_ms = (_draw_t0 - _proc_t0) / 1000.0)
	RenderingServer.frame_post_draw.connect(func() -> void: _draw_ms = (Time.get_ticks_usec() - _draw_t0) / 1000.0)
	var seen := [Time.get_ticks_usec()]
	process_frame.connect(func() -> void:         # from the press of the button to the first step: the frames that stand still
		var n := Time.get_ticks_usec()
		if n - int(seen[0]) > 250000 and not _rec:
			print("JOURNEY: before the ride a frame of %d ms, %.1f s after New Journey, card up %s, pipelines made %s, nodes' process %.0f ms, drawing %.0f ms" % [(n - int(seen[0])) / 1000,
				Time.get_ticks_msec() / 1000.0 - t0 / 1000.0, str(root.disable_3d), str(_pipes(true)), _proc_ms, _draw_ms])
		if not _rec:
			_pipes(false)
		seen[0] = n)
	menu.call("launch_new_world")
	while _valley() == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	print("JOURNEY: load %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _seconds(8.0)
	_lv = _valley()
	_world = _lv.get("world") if _lv != null else null
	_rg = _world.region if _world != null else null
	if _rg == null:
		print("JOURNEY: no country (set REALM_REGION=1)")
		quit(1)
		return
	_rider = _lv.get("player_actor") as RigActor
	_pc = _lv.get("player_ctrl") as PlayerController
	_pc.set("input_enabled", false)
	var orient := ValleyOrientation.of(_lv)
	if orient != null:
		if ValleyOrientation.is_asking(_lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	load("res://polish/graphics_quality.gd").call("apply_preset", _preset, _lv, root)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)       # the preset turns it on again, and Low holds 60: a measured frame is the machine's own
	Engine.max_fps = 0
	var snap: Dictionary = (_lv.get("session").call("sync_weather_to_world", String(_world.biome_id), -1, true) as Dictionary)
	print("JOURNEY: weather %s, seed %d, biomes %s" % [str(snap.get("weather_state")), _rg.design.seed_val, str(_rg.design.biome_ids)])
	var pts := PackedVector2Array()
	var adj: Array = []
	for id: Variant in _rg.design.road_splines:
		_add_poly(pts, adj, _rg.design.road_splines[id] as PackedVector2Array)
	for rec0: Dictionary in _rg.design.settlement_recs:
		for st: Dictionary in rec0["streets"]:
			_add_poly(pts, adj, st["points"] as PackedVector2Array)
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			if not (adj[i] as Array).has(j) and pts[i].distance_to(pts[j]) < 14.0:
				(adj[i] as Array).append(j)
				(adj[j] as Array).append(i)
	preload("res://world/region/tools/buffer_census.gd").take(root, "standing in Belorgard", _rg.sites_kit)
	physics_frame.connect(_drive)
	process_frame.connect(_sample_frame)
	var home := _p2()
	var left: Array = _rg.design.settlement_recs.duplicate()
	var legs: Array = []
	var vm := ValleyMounts.of(_lv)
	var from := "belorgard"
	for stop in mini(_stops, left.size()) + 1:
		var back := stop == mini(_stops, _rg.design.settlement_recs.size())
		if back and not _back:
			break
		var tree := _dijkstra(pts, adj, _nearest(pts, _p2()))
		var dist: PackedFloat32Array = tree[0]
		var prev: PackedInt32Array = tree[1]
		var to := home
		var name_to := "belorgard"
		if not back:
			left.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return dist[_nearest(pts, x["pos"])] < dist[_nearest(pts, y["pos"])])
			var rec: Dictionary = left.pop_front()
			to = rec["pos"]
			name_to = "%s (%s, %s)" % [String(rec.get("name", "")), String(rec["hamlet_id"]), String(rec["trade"])]
		var k := _nearest(pts, to)
		if dist[k] > 1e8:
			print("JOURNEY: no road from %s to %s" % [from, name_to])
			continue
		var path := PackedVector2Array()
		while k >= 0:
			path.append(pts[k])
			k = prev[k]
		path.reverse()
		_begin()
		if stop == 0:
			await _go(path.slice(0, mini(path.size(), 8)), false, "", 2.0)      # on foot to the road
			legs.append(_leg("on foot in Belorgard", 0.0))
			vm.grant_horse(0)
			_horse = vm.body(0)
			var d0 := (path[mini(9, path.size() - 1)] - _p2()).normalized()
			_horse.mode = &"idle"
			_horse.place(Vector3(_p2().x + 1.6, _world.ground_y_at(_p2().x + 1.6, _p2().y), _p2().y), atan2(d0.x, d0.y))
			await _seconds(0.4)
			vm.mount(0)
			path = path.slice(mini(7, path.size() - 1))
			_begin()
		var t1 := Time.get_ticks_msec()
		var ok := await _go(path, true, "", 9.0)
		legs.append(_leg("%s to %s%s" % [from, name_to, "" if ok else " (NOT REACHED)"], (Time.get_ticks_msec() - t1) / 1000.0))
		preload("res://world/region/tools/buffer_census.gd").take(root, "at " + name_to, _rg.sites_kit)
		if not back and _pics:
			_rec = false
			await _seconds(1.0)
			await _shoot("at_%d_%s" % [stop + 1, name_to.get_slice(" ", 0).to_lower()])
		from = name_to
	print("JOURNEY: memory %.0f MB of objects (most %.0f), video %.0f MB (textures %.0f, buffers %.0f), nodes %d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	print("JOURNEY: stuck %d times, pager %s" % [_stuck_n, JSON.stringify(_rg.stats.get("over", {}))])
	_write("journey.json", {"gpu": RenderingServer.get_video_adapter_name(), "legs": legs, "stuck": _stuck_n})
	for id: int in _saving:
		WorkerThreadPool.wait_for_task_completion(id)
	quit()


## Pipelines the renderer has made by where they were asked for (canvas, mesh, surface, draw, specialization), since the last
## frame: one made while drawing holds the frame up.
func _pipes(diff: bool) -> Array:
	var now: Array = []
	for k: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		now.append(int(RenderingServer.get_rendering_info(k)))
	if diff:
		return range(now.size()).map(func(i: int) -> int: return now[i] - int(_pipe_n[i]) if _pipe_n.size() == now.size() else -1)
	_pipe_n = now
	return now


func _begin() -> void:
	_dt.clear()
	_dc.clear()
	_where.clear()
	_last = 0
	_skip = 6                                 # the route was just worked out: that frame is the tool's
	_rec = true


func _sample_frame() -> void:
	if not _rec:
		return
	var now := Time.get_ticks_usec()
	var p := _p2()
	if _at.is_finite():
		_gone += p.distance_to(_at)
	_at = p
	if _skip > 0:
		_skip -= 1
	elif _last > 0:
		_dt.append((now - _last) / 1000.0)
		_dc.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		_where.append(p)
		if now - _last > int(_long * 1000.0):   # the frame's own parts (the physics steps before it are counted in the next one)
			print("JOURNEY: frame of %d ms at (%.0f, %.0f), %.0f s into the run: nodes' process %.0f ms, physics %.0f ms, drawing %.0f ms, pipelines made %s, the pager's longest step %s, loads waiting %d" % [
				(now - _last) / 1000, p.x, p.y, now / 1000000.0, _proc_ms, _phys_ms, _draw_ms, str(_pipes(true)), str(_rg._frame_top), (_rg._queue as Array).size() if _rg.get("_queue") is Array else -1])
	_last = now
	_pipes(false)
	if _pics and _gone > _every:
		_gone = 0.0
		_skip = 4                             # the picture's own long frames are not the game's
		_pic_n += 1
		_shoot("way_%02d_%d_%d" % [_pic_n, int(p.x), int(p.y)])


## Which sets of plants and trees are on show: with every picture, what the living country adds to its draw calls.
func _living() -> Dictionary:
	var out := {"plants": 0, "plants_lite": 0, "small_life": 0, "near": 0, "mid": 0, "shade": 0, "far": 0}
	for host: String in ["GroundCarpet", "FloraField"]:
		var h := root.find_child(host, true, false)
		if h == null:
			continue
		for c: Node in h.get_children():
			var g := c as GeometryInstance3D
			if g == null or not g.visible:
				continue
			var nm := String(g.name)
			var k := "plants"
			if host == "FloraField":
				k = "far" if nm.begins_with("FarTrees_") else ("shade" if nm.ends_with("_shade") else ("near" if nm.ends_with("_near") else "mid"))
			elif nm.contains("fly_") or nm.ends_with("shaft"):
				k = "small_life"
			elif nm.ends_with("lite"):
				k = "plants_lite"
			out[k] = int(out[k]) + 1
	return out


func _shoot(n: String) -> void:
	print("JOURNEY: picture %s: %d calls, sets on show %s" % [n, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), JSON.stringify(_living())])
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_saving.append(WorkerThreadPool.add_task(func() -> void: img.save_jpg("%s/%s.jpg" % [_out, n], 0.92)))


func _leg(what: String, secs: float) -> Dictionary:
	_rec = false
	var s := _dt.duplicate()
	s.sort()
	var n := s.size()
	if n == 0:
		return {"leg": what, "frames": 0}
	var c := _dc.duplicate()
	c.sort()
	var low := 0.0
	var k1 := maxi(1, n / 100)
	for i in k1:
		low += s[n - 1 - i]
	var over := 0
	var worst: Array = []
	for i in n:
		if _dt[i] > 33.3:
			over += 1
			worst.append([snappedf(_dt[i], 0.1), _where[i].round()])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var r := {"leg": what, "seconds": snappedf(secs, 0.1), "frames": n, "median_ms": snappedf(s[n / 2], 0.01), "p99_ms": snappedf(s[mini(n - 1, n * 99 / 100)], 0.01),
		"low1_fps": snappedf(1000.0 * float(k1) / low, 0.1), "max_ms": snappedf(s[n - 1], 0.1), "over_33": over, "calls_median": c[n / 2], "calls_max": c[n - 1],
		"worst": str(worst.slice(0, 5))}
	print("JOURNEY: ", JSON.stringify(r))
	return r
