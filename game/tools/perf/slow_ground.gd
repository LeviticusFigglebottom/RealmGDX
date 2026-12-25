extends SceneTree
## Where an arrival out in the country waits: page, block, commit queue or a site's houses, twice a second.
##   REALM_REGION=1 godot --headless --path game --script res://tools/perf/slow_ground.gd -- --saves-root=<dir> --prefs-dir=<dir> [biomes=a,b,c] [only=x,z] [carry=neither|order|growers|both|all]
## only=: there, 700 m off, and there again; places=x,z;x,z: each once. knobs=<JSON of [knob, value] pairs>: the world asked for. carry=: which of the two cures of a held arrival work (the pager's held_sites_first and
## held_alone); empty user://cache first, or the houses of an earlier run come from disk.
## view=off: he may look anywhere, and the hold waits for every place round about. turn=<dir>: let go, he turns once round in eight
## seconds; what comes to stand before his eyes is told (POPPED), with pictures as he is let go and at each quarter.
var PLACES: Array[Vector2] = [Vector2(-10, 620), Vector2(-320, 59.5), Vector2(-72, 858), Vector2(287, -610), Vector2(-390, 177), Vector2(287, -610)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await create_timer(2.0).timeout
	var menu: Node = launcher.get("menu_node")
	menu.call("start_new_game_flow", 1)
	await create_timer(1.0).timeout
	menu.call("set_world_seed", 1)
	for u: String in OS.get_cmdline_user_args():
		if u.begins_with("biomes="):                         # the lands Nature's tour asks for
			print("GROUND set ", (menu.get("schema_config") as Object).call("set_knob", "biomes.enabled", Array(u.get_slice("=", 1).split(",")), true))
		elif u.begins_with("knobs="):
			for kv: Array in JSON.parse_string(u.trim_prefix("knobs=")):
				print("GROUND set ", (menu.get("schema_config") as Object).call("set_knob", kv[0], kv[1], true))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	menu.call("launch_new_world")
	var until := Time.get_ticks_msec() + 300000
	while launcher.get("active_world") == null and Time.get_ticks_msec() < until:
		await process_frame
	var lv := launcher.get("active_world") as LivingValley
	await create_timer(8.0).timeout
	var vw := lv.world
	var rg := vw.region
	print("GROUND country %s, visuals %s" % [rg != null, rg != null and rg.visuals])
	var who: Node3D = lv.player_actor
	print("GROUND who ", who)
	for u: String in OS.get_cmdline_user_args():
		var v := u.get_slice("=", 1)
		if u.begins_with("only="):
			var at := Vector2(v.get_slice(",", 0).to_float(), v.get_slice(",", 1).to_float())
			PLACES.assign([at, Vector2(-390, 177), at])
		elif u.begins_with("places="):                       # x,z;x,z: each once
			PLACES.assign(Array(v.split(";")).map(func(q: String) -> Vector2: return Vector2(q.get_slice(",", 0).to_float(), q.get_slice(",", 1).to_float())))
		elif u == "view=off":
			rg.view_fn = Callable()
		elif u.begins_with("turn="):
			_pics = v
			DirAccess.make_dir_recursive_absolute(v)
		elif u.begins_with("carry="):
			rg.set(&"held_sites_first", v in ["order", "both", "all"])
			rg.set(&"held_alone", v in ["growers", "both", "all"])
			rg.set(&"steps_own_share", v in ["both", "all"])
			rg.set(&"held_reads", v == "all")
	print("GROUND order %s, held alone %s, growers %d, held growers %d" % [rg.held_sites_first, rg.held_alone, rg.growers, rg.held_growers])
	for p: Vector2 in PLACES:
		var from := rg.log_lines.size()
		var t0 := Time.get_ticks_msec()
		var sites: Array = rg.site_runs.filter(func(r: Variant) -> bool: return r.rect.grow(8.0).has_point(p))
		print("GROUND -> %s: sites on it %s, sites in 60 m %d of %d" % [p, sites.map(func(r: Variant) -> Array: return [r.keys, r.rect, r.state]),
			rg.site_runs.filter(func(r: Variant) -> bool: return r.rect.grow(60.0).has_point(p)).size(), rg.site_runs.size()])
		vw.arrive(who, Vector3(p.x, vw.ground_y_at(p.x, p.y) + 0.3, p.y))
		var last := ""
		_watch_start(rg)
		while Time.get_ticks_msec() - t0 < 120000:
			for _i in 30:
				await process_frame
				_watch(vw, rg, who, p, t0)
				if not vw.is_held(who):
					break
			var b: Variant = rg.block_at(p.x, p.y)
			var working := rg.site_runs.filter(func(r: Variant) -> bool: return r.state == 1).size()
			var building := rg.pages.values().filter(func(g: Variant) -> bool: return g.task >= 0).map(func(g: Variant) -> Vector2i: return g.id)
			var s := "page ready %s building %s, block state %s (place %d of %d), misc %d, uploading %s, sites working %d grow %d, near states %s, live round %s, held %s" % [
				b != null and b.page.ready, building, b.state if b != null else -9, rg._commit.find(b), rg._commit.size(), rg._misc_steps.size(), rg._uploading(), working, rg._grow.size(),
				sites.map(func(r: Variant) -> int: return r.state), vw._ground_live_round(p.x, p.y), vw.is_held(who)]
			if s != last:
				print("GROUND   %6d ms %s" % [Time.get_ticks_msec() - t0, s])
				last = s
			if not vw.is_held(who):
				break
		print("GROUND %s came in %d ms; memory now %.0f MB, most so far %.0f MB, video %.0f MB" % [p, Time.get_ticks_msec() - t0, OS.get_static_memory_usage() / 1e6,
			OS.get_static_memory_peak_usage() / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6])
		if _pics != "":
			await _turn(lv, rg, p)
		_watch_print(rg)
		for l: String in rg.log_lines.slice(from).filter(func(x: String) -> bool: return not x.contains("let go")).slice(0, 14):
			print("GROUND      log ", l.left(170))
	print("GROUND steps starved: %s (frames with steps to do, frames whose budget was gone before the first); over budget %s" % [rg.stats.get("starved", [0, 0]), rg.stats.get("over", {})])
	quit()


var _pics := ""


func _picture(what: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_pics.path_join(what + ".png"))


func _turn(lv: LivingValley, rg: RegionPager, p: Vector2) -> void:
	var cam := root.get_camera_3d()
	var stood := {}
	for run in rg.site_runs:
		stood[run] = run.state == RegionPager.LIVE or rg.far_sites.has(run.block.page.id)
	var owed := rg.site_runs.filter(func(r: RegionPager.SiteRun) -> bool: return not stood[r] and RegionGrid.rect_distance(r.rect, p.x, p.y) <= rg.load_m).size()
	print("GROUND let go with %d places round about still to come" % owed)
	await _picture("%d_%d_let_go" % [p.x, p.y])
	var yaw := lv.player_ctrl.cam_yaw
	var t0 := Time.get_ticks_msec()
	var quarter := 1
	var popped := 0
	var last := 0
	while Time.get_ticks_msec() - t0 < 12000:
		await process_frame
		var s := (Time.get_ticks_msec() - t0) / 1000.0
		lv.player_ctrl.cam_yaw = yaw + TAU * minf(s / 8.0, 1.0)
		var v: Array = lv.world._player_view()
		for run: RegionPager.SiteRun in stood:
			if not stood[run] and (run.state == RegionPager.LIVE or rg.far_sites.has(run.block.page.id)):
				stood[run] = true
				last = Time.get_ticks_msec() - t0
				var d := RegionGrid.rect_distance(run.rect, p.x, p.y)
				var c := run.rect.get_center()
				if d <= rg.load_m and rg._in_view(run, v) and cam != null and cam.is_position_in_frustum(Vector3(c.x, rg.design.design_height(c.x, c.y) + 4.0, c.y)):
					popped += 1
					print("GROUND POPPED %s %.0f m off, %d ms after he was let go" % [run.st["id"], d, last])
		if quarter < 4 and s >= quarter * 2.0:
			await _picture("%d_%d_quarter_%d" % [p.x, p.y, quarter])
			quarter += 1
	print("GROUND turned once round: %d came to stand before his eyes; the last of all stood after %d ms" % [popped, last])


# ---- what holds him, frame by frame: which condition is still open, and where the frame's time and the queue's head stand
var _w := {}
var _w_steps := {}
var _w_last := 0
var _w_marks := [0, 0, 0]              # us: nodes' turns begin, drawing begins, drawing ends
var _w_steps0 := 0


func _watch_start(rg: RegionPager) -> void:
	_w = {"frames": 0, "frame ms": 0.0, "pager ms": 0.0}
	_w_steps = {}
	var per: Dictionary = rg.stats.get("steps", {})
	for k: String in per:
		_w_steps[k] = [int(per[k][0]), int(per[k][2])]
	_w_last = Time.get_ticks_usec()
	_w_steps0 = Engine.get_physics_frames()
	if not RenderingServer.frame_pre_draw.is_connected(_mark_draw):
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
		RenderingServer.frame_pre_draw.connect(_mark_draw)
		RenderingServer.frame_post_draw.connect(func() -> void: _w_marks[2] = Time.get_ticks_usec())


func _mark_draw() -> void:
	_w_marks[1] = Time.get_ticks_usec()


func _add(k: String, v: float) -> void:
	_w[k] = float(_w.get(k, 0.0)) + v


func _watch(vw: ValleyWorld, rg: RegionPager, who: Node3D, p: Vector2, t0: int) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _w_last) / 1000.0
	_w_last = now
	_add("frames", 1)
	_add("frame ms", ms)
	_add("pager ms", rg.frame_us / 1000.0)
	# The frame that just ended, in its parts: nodes' own turns, drawing on this side, and what lies between (physics, the wait for the card).
	if _w_marks.size() == 3 and _w_marks[2] >= _w_marks[1] and _w_marks[1] >= _w_marks[0]:
		_add("part: nodes' turns ms", (_w_marks[1] - _w_marks[0]) / 1000.0)
		_add("part: drawing, this side ms", (_w_marks[2] - _w_marks[1]) / 1000.0)
		_add("part: physics and the wait ms", maxf(0.0, now - _w_marks[2]) / 1000.0)
	_w_marks[0] = now
	var vr := root.get_viewport_rid()
	_add("card ms", RenderingServer.viewport_get_measured_render_time_gpu(vr))
	_add("physics ms", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 * float(Engine.get_physics_frames() - _w_steps0))
	_w_steps0 = Engine.get_physics_frames()
	if not vw.is_held(who):
		return
	var at := Vector3(p.x, vw.ground_y_at(p.x, p.y), p.y)
	var ff: FloraField = vw.overworld.field_nodes
	var near := 0
	var far := 0
	for run: Variant in rg.site_runs:
		var d := RegionGrid.rect_distance(run.rect, p.x, p.y)
		if run.state != 3:
			near += int(d <= RegionPager.HOUSES_WHOLE_M)
			far += int(d > RegionPager.HOUSES_WHOLE_M and d <= rg.load_m and not rg.far_sites.has(run.block.page.id))
	var opens := {"ground": not vw._ground_live_round(p.x, p.y), "carpet": vw.ground_carpet != null and not vw.ground_carpet.stands_at(at),
		"flora": ff != null and not ff.stands_at(at), "near houses": near > 0, "silhouettes": far > 0}
	for k: String in opens:
		if opens[k]:
			_add("open " + k + " ms", ms)
			_w["until " + k] = Time.get_ticks_msec() - t0
	var head := "nothing queued"
	if not rg._misc_steps.is_empty():
		head = str(rg._misc_steps[0].get_method())
	elif not rg._commit.is_empty() and not rg._commit[0].steps.is_empty():
		head = str(rg._commit[0].steps[0].get_method())
	_add("head %s%s ms" % [head, " (waits)" if head != "nothing queued" and rg._must_wait(rg._misc_steps[0] if not rg._misc_steps.is_empty() else rg._commit[0].steps[0]) else ""], ms)


func _watch_print(rg: RegionPager) -> void:
	for k: String in _w:
		print("WATCH %-46s %8.0f" % [k, float(_w[k])])
	var per: Dictionary = rg.stats.get("steps", {})
	var rows: Array = []
	for k: String in per:
		var b: Array = _w_steps.get(k, [0, 0])
		rows.append([int(per[k][2]) - int(b[1]), int(per[k][0]) - int(b[0]), k])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows.slice(0, 12):
		print("WATCH step %-30s %5d times, %7.1f ms" % [row[2], row[1], row[0] / 1000.0])
