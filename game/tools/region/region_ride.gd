extends "res://tools/visual_audit/route_perf.gd"
## B1 S0: the streamed page measured and looked at in the real game (launcher, New Journey, High, 1920x1080, vsync off).
##   REALM_REGION=1 godot --path game --script res://tools/region/region_ride.gd -- out=<dir> --saves-root=<dir>
##     --prefs-dir=<dir> [shots=0] [ride=0] [control=1] [calls=1]
## ride: the horse is mounted and galloped (9.6 m/s) down the highroad from the crossroads into the page and back, the
## page loading as she goes; control=1: instead, the same ride with every block already live, so the streaming's own
## cost shows.
## With REALM_REGION unset it only rides Belorgard's own road (the basin without any of this).

var _shots := true
var _ride := true
var _control := false
var _calls := false
var _rg: RegionPager = null
var _log: Array = []
var _horse: HorseBody = null
var _rider: RigActor = null
var _path := PackedVector2Array()
var _goal := 1


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a == "shots=0":
			_shots = false
		elif a == "ride=0":
			_ride = false
		elif a == "calls=1":
			_calls = true
		elif a == "control=1":
			_control = true
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	var t0 := Time.get_ticks_msec()
	menu.call("launch_new_world")
	while _valley() == null and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	await _seconds(8.0)
	var lv := _valley()
	if lv == null:
		print("region_ride: no valley")
		quit(1)
		return
	_lv_for_breakdown = lv
	var world: ValleyWorld = lv.get("world")
	_rg = world.region
	_rider = lv.get("player_actor") as RigActor
	var pc := lv.get("player_ctrl") as PlayerController
	pc.set("input_enabled", false)
	# The start choice of "The Road In" and its card stood over the lower half of every picture: answer it as a
	# player who knows these roads would (skip), close the panel if it is up, and step the card aside.
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
		await _seconds(0.5)
		print("region_ride: orientation answered (asking now: %s, card: %s)" % [ValleyOrientation.is_asking(lv), orient.card_beat()])
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = 12
	snap["minute"] = 0
	var relight := func() -> void:
		var c := _rider.global_position
		lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(c.x, c.y - 1.2, c.z), "volume_radius": 18.0,
			"volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
	var put := func(x: float, z: float, d: Vector2) -> void:
		world.teleport_player(_rider, Vector3(x, world.ground_y_at(x, z) + 0.3, z))
		_rider.set("face_yaw", atan2(d.x, d.y))
		pc.set("cam_yaw", atan2(-d.x, -d.y))
	if _rg != null:
		_note("after the load", {"prepare_ms": _rg.stats["prepare_ms"]})
		# Far enough west that the page goes, then back: the cold load with the player standing at the crossroads.
		put.call(-250.0, 0.0, Vector2(1, 0))
		await _until(func() -> bool: return int(_rg.stats["blocks_live"]) == 0, 20.0)
		await _seconds(1.5)
		_note("no block live", {})
		put.call(0.0, 4.0, Vector2(1, 0))
		relight.call()
		_rg.stats["block_job_ms"] = []
		await _sample("Standing at the crossroads while the page loads cold", 15.0, Callable())
		_note("after the cold load", {"block_job_ms": _rg.stats["block_job_ms"]})
	if _calls and _rg != null:
		# What the page adds to a view: the same frame with the pager's nodes shown and hidden.
		for x: float in [0.0, 20.0, 40.0, 80.0, 120.0, 160.0, 200.0, 240.0, 320.0]:
			for d: float in [1.0, -1.0]:
				put.call(x, _road_z(world, x), Vector2(d, 0.0))
				await _seconds(1.2)
				var on := await _calls_now()
				_rg.visible = false
				var off := await _calls_now()
				_rg.visible = true
				print("region_ride: CALLS x %d looking %s: %d with the page, %d without" % [int(x), "east" if d > 0.0 else "west", on, off])
	if _ride:
		var pts: PackedVector2Array = (world.get_road_splines()["east_caravan_highroad"] as PackedVector2Array).duplicate()
		while pts.size() > 2 and pts[0].x < 30.0:
			pts = pts.slice(1)
		if _rg != null:
			pts = pts.slice(0, pts.size() - 4)
			pts.append_array(_rg.design.highroad_from("gate_east").slice(0, -2))
		else:
			pts = pts.slice(0, pts.size() - 2)
		var vm := ValleyMounts.of(lv)
		vm.grant_horse(0)
		_horse = vm.body(0)
		physics_frame.connect(_drive)
		for lap: int in [1 if _control and _rg != null else 0]:
			if lap == 1:
				_rg.load_m = 4000.0
				_rg.unload_m = 5000.0
				await _until(func() -> bool: return int(_rg.stats["blocks_live"]) == 16, 30.0)
				_note("all 16 blocks live", {})
			var d := (pts[2] - pts[0]).normalized()
			if vm.is_mounted(0):
				vm.dismount(0, true)
				await _seconds(0.5)
			put.call(pts[0].x, pts[0].y, d)
			await _seconds(1.0)
			_horse.mode = &"idle"
			_horse.place(Vector3(pts[0].x + 1.6, world.ground_y_at(pts[0].x + 1.6, pts[0].y), pts[0].y), atan2(d.x, d.y))
			await _seconds(0.3)
			print("region_ride: mount ", vm.mount(0))
			relight.call()
			_path = pts
			_goal = 1
			var length := 0.0
			for i in pts.size() - 1:
				length += pts[i].distance_to(pts[i + 1])
			var what := "Basin road only, region off" if _rg == null else ("streaming" if lap == 0 else "control: every block already live")
			var top := [0.0]
			await _sample("Gallop east, %s" % what, length / 10.0 + 3.0, func(_u: float, _t: float) -> void:
				var f := _horse.forward()
				pc.set("cam_yaw", atan2(-f.x, -f.z))
				top[0] = maxf(top[0], _horse.speed))
			_note("ride %d done" % lap, {"top_speed": top[0], "at": str(_horse.global_position)})
			if lap == 0 and _rg != null:
				pts = pts.duplicate()
				pts.reverse()
				# Turned round by hand: a horse asked to go straight back reins back instead of turning.
				var bd := (pts[2] - pts[0]).normalized()
				_horse.place(_horse.global_position, atan2(bd.x, bd.y))
				_path = pts
				_goal = 1
				await _sample("Gallop back west, streaming", length / 10.0 + 3.0, func(_u: float, _t: float) -> void:
					var f := _horse.forward()
					pc.set("cam_yaw", atan2(-f.x, -f.z)))
				_note("back", {"at": str(_horse.global_position)})
				pts = pts.duplicate()
				pts.reverse()
			_path = PackedVector2Array()
			_rider.move_dir = Vector3.ZERO
		vm.dismount(0, true)
		physics_frame.disconnect(_drive)
		await _seconds(1.0)
	if _shots and _rg != null:
		_rg.load_m = 416.0
		_rg.unload_m = 480.0
		for s: Array in [["a_highroad_to_border", 214.0, -22.0, Vector2(1, 0)], ["b_on_border_east", 252.0, -18.0, Vector2(1, 0.05)],
			["c_border_north", 256.0, -40.0, Vector2(0, -1)], ["d_border_south", 256.0, 10.0, Vector2(0, 1)],
			["e_look_back_west", 292.0, -17.0, Vector2(-1, 0)], ["f_diag_back", 300.0, 60.0, Vector2(-1, -0.6)],
			["g_vale", 380.0, -4.0, Vector2(1, 0.15)], ["h_mere", 440.0, 60.0, Vector2(1, 0.2)], ["i_hill_lane", 470.0, -140.0, Vector2(1, -0.2)],
			["j_hill_to_belorgard", 600.0, -150.0, Vector2(-1, 0.35)], ["k_east_end", 730.0, -22.0, Vector2(1, 0)],
			["l_far_from_belorgard", 110.0, -60.0, Vector2(1, 0.1)]]:
			put.call(s[1], s[2], s[3])
			await _seconds(2.5)
			relight.call()
			print("region_ride: %s live %d calls %d" % [s[0], _rg.stats["blocks_live"], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			await _save(s[0])
		# High above the seam, a free camera: what the player never sees but a mistake would show.
		var cam := Camera3D.new()
		GraphicsQuality.see_far(cam)       # as far as a player sees: with the region, to the far ring's end
		root.add_child(cam)
		for s2: Array in [["y_above_seam", Vector3(200, 90, 130), Vector3(290, 0, -40)], ["z_above_page", Vector3(250, 170, 250), Vector3(520, 0, -20)]]:
			cam.global_position = s2[1]
			cam.look_at(s2[2])
			cam.make_current()
			await _seconds(1.5)
			await _save(s2[0])
	if _rg != null:
		for l in _rg.log_lines:
			print("region: ", l)
		print("region: stats ", JSON.stringify(_rg.stats))
	_write("ride.json", {"gpu": RenderingServer.get_video_adapter_name(), "rows": _perf, "notes": _log})
	quit()


func _road_z(world: ValleyWorld, x: float) -> float:
	var best := Vector2(INF, 0.0)
	for poly: PackedVector2Array in [world.landscape.road_splines["east_caravan_highroad"], _rg.design.highroad_from("gate_east")]:
		for p: Vector2 in poly:
			if absf(p.x - x) < best.x:
				best = Vector2(absf(p.x - x), p.y)
	return best.y


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await process_frame


func _note(what: String, more: Dictionary) -> void:
	var mi := OS.get_memory_info()
	var r := {"what": what, "static_mb": snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"buffer_mb": snappedf(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, 0.1),
		"physical_free_mb": int(int(mi.get("free", 0)) / 1048576.0), "blocks_live": _rg.stats["blocks_live"] if _rg != null else 0}
	if _rg != null:
		r["commit_step_us_max"] = _rg.stats["commit_us_max"]
		r["step_max"] = _rg.stats["step_max"]
		_rg.stats["commit_us_max"] = 0
		var cf := _rg.commit_frames.duplicate()
		cf.sort()
		r["commit_frames"] = {"n": cf.size(), "p50": cf[cf.size() / 2] if not cf.is_empty() else 0.0, "max": cf[cf.size() - 1] if not cf.is_empty() else 0.0}
		_rg.commit_frames.clear()
	r.merge(more)
	_log.append(r)
	print("region_ride: NOTE ", JSON.stringify(r))


## The rider's stick: toward the next point of the path, sprinting.
func _drive() -> void:
	if _path.is_empty() or _horse == null:
		return
	var p := Vector2(_horse.global_position.x, _horse.global_position.z)
	while _goal < _path.size() and p.distance_to(_path[_goal]) < 7.0:
		_goal += 1
	_horse.stamina = 100.0
	if _goal >= _path.size():
		_rider.move_dir = Vector3.ZERO
		_rider.sprint = false
		return
	var d := (_path[_goal] - p).normalized()
	_rider.move_dir = Vector3(d.x, 0.0, d.y)
	_rider.sprint = true
	_rider.set("ahead", true)                # the rider asks forward: she may go round a post by herself (HorseBody._way_on)
