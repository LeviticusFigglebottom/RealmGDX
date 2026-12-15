extends SceneTree
## AI track captures: the real living valley in a real Forward+ window, High preset, with the sky set to an hour and
## the people left to follow it. Nothing is staged: the hero is moved, the camera is placed, the clock is set.
##   godot --path game --script res://ai/tools/capture_ai.gd -- out=<dir> [only=sq,forge,...]
## Hold the render lock while this runs (TRACK_BRIEF: one window at a time).

var _out := "user://ai_capture"
var _only: Array[String] = []
var _lv: Node
var _res := Vector2i(1920, 1080)
var _log: Array[String] = []
var _cam: Camera3D = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			for s in a.substr(5).split(",", false):
				_only.append(s)
	call_deferred("_run")


func _want(id: String) -> bool:
	return _only.is_empty() or id in _only


func _note(s: String) -> void:
	print("capture: ", s)
	_log.append(s)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.get_size() != _res:
		img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
	var path := "%s/%s.png" % [_out, name]
	var err := img.save_png(path)
	var d: Variant = _lv.get("ai_director")
	_note("%s %s | %s" % ["saved" if err == OK else "FAILED", path, str(d.call("telemetry")) if d != null else ""])


func _world() -> Variant:
	return _lv.get("world")


func _actor() -> Node3D:
	return _lv.get("player_actor") as Node3D


func _director() -> AiDirector:
	return _lv.get("ai_director") as AiDirector


## The sky is set the way the audit sheet sets it (the valley clock does not run at baseline); the AI clock follows it.
func _set_hour(hour: float) -> void:
	var session: Variant = _lv.get("session")
	var w: Variant = _world()
	var snap: Dictionary = (session.call("sync_weather_to_world", String(w.get("biome_id")), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = int(hour)
	snap["minute"] = int(round((hour - floorf(hour)) * 60.0))
	var c := _actor().global_position
	var rig: Variant = _lv.get("atmosphere_rig")
	if rig != null:
		rig.call("apply_snapshot", snap, {"target_center": Vector3(c.x, c.y - 1.2, c.z), "volume_radius": 18.0, "volume_height": 13.0,
			"apply_shader_globals": true, "precip_density_scale": 1.0})
	# Minutes are not in the rig's telemetry, so a part-hour is pinned on the AI clock directly.
	var d := _director()
	if d != null:
		if absf(hour - floorf(hour)) > 0.001:
			d.set_hour(hour, 0)
		elif d.clock.mode == ValleyClock.MODE_FIXED:
			d.clock.bind_source(d._read_sky_clock)
	await _seconds(2.2)      # the clock polls the sky twice a second; bodies are built one a frame


func _place(x: float, z: float, look: Vector2, pitch := -0.09) -> void:
	var w: Variant = _world()
	var y := float(w.call("ground_y_at", x, z)) + 0.4
	var a := _actor()
	w.call("teleport_player", a, Vector3(x, y, z))
	var d := (look - Vector2(x, z)).normalized()
	a.set("face_yaw", atan2(d.x, d.y))
	a.rotation.y = atan2(d.x, d.y)
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("camera_override", false)
	if _cam != null:
		_cam.clear_current()
		(pc.get("cam") as Camera3D).make_current()
	if String(pc.get("view")) != "tp":
		pc.call("set_view", &"tp")
	pc.set("cam_yaw", atan2(-d.x, -d.y))
	pc.set("cam_pitch", pitch)
	await _seconds(1.6)


## Frames the residents doing one of `activities` from the town-cross side (buildings ring the cross, so this looks at
## their fronts). `turn` swings the camera round them; the hero stands out of frame behind the camera.
func _shoot_activity(activities: Variant, dist: float, height: float, name: String, turn := 0.0) -> void:
	var d := _director()
	var want: Array = activities if activities is Array else [activities]
	var who: Array[ValleyResidents.Agent] = []
	var centre := Vector3.ZERO
	for a: ValleyResidents.Agent in d.residents.agents:
		if (a.activity in want or a.zone in want) and a.phase == ValleyResidents.PH_AT:
			who.append(a)
			centre += a.pos
	if who.is_empty():
		_note("no resident is %s at %s" % [str(want), d.clock.hhmm()])
		return
	centre /= float(who.size())
	var out := Vector3(-centre.x, 0.0, -centre.z)
	out = (out.normalized() if out.length() > 0.5 else Vector3.BACK).rotated(Vector3.UP, turn)
	var eye := centre + out * dist
	var hero := eye + out * 4.0
	_world().call("teleport_player", _actor(), _g(hero.x, hero.z, 0.4))
	await _seconds(1.2)
	await _free_cam(Vector3(eye.x, centre.y + height, eye.z), centre + Vector3(0.0, 0.85, 0.0), 52.0)
	await _seconds(0.6)
	await _save(name)
	for a: ValleyResidents.Agent in who:
		_note("%s is %s (%s) pose=%s holding=%s" % [a.speaker, a.activity, a.zone, String(a.pose_kind), String(a.held_r)])


## A free camera at `eye` looking at `target` (the hero stays where it was placed).
func _free_cam(eye: Vector3, target: Vector3, fov := 55.0) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.name = "AiCaptureCam"
		root.add_child(_cam)
	_cam.fov = fov
	_cam.far = 900.0
	_cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(target, Vector3.UP)
	_cam.make_current()
	await _frames(6)


func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(_world().call("ground_y_at", x, z)) + up, z)


func _draw_calls(frames := 20) -> float:
	var total := 0.0
	for i in frames:
		await RenderingServer.frame_post_draw
		total += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	return total / float(frames)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_ai: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(_res)
	_note("gpu: %s | %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	_lv.get("player_ctrl").set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	var q := load("res://polish/graphics_quality.gd")
	q.call("apply_preset", "High", _lv, root)
	await _frames(10)
	_note("as the game starts: ai clock %s (%s)" % [_director().clock.hhmm(), String(_director().clock.mode)])
	var square := Vector2(0.0, -6.0)
	var d := _director()
	var P := d.places

	# The baseline square pose (shot 07) at the four schedule hours.
	for hour: int in [6, 12, 18, 0]:
		var id := "sq%02d" % hour
		if not _want(id) and not _want("sq"):
			continue
		await _place(0.0, 7.0, square)
		await _set_hour(float(hour))
		await _seconds(1.0)
		await _save("square_%02d00" % hour)

	if _want("high"):
		# The same four hours from above the market cross, so the whole town can be read at once.
		for hour: int in [6, 12, 18, 0]:
			await _place(0.0, 7.0, square)
			await _set_hour(float(hour))
			await _free_cam(_g(4.0, 30.0, 30.0), _g(-6.0, -12.0, 0.0), 60.0)
			await _seconds(0.8)
			await _save("town_%02d00_high" % hour)

	if _want("forge"):
		await _place(14.0, 8.0, P.zone_origin("forge"))
		await _set_hour(9.0)
		await _shoot_activity("smith_hammering", 4.2, 1.6, "forge_0900_smith_at_the_anvil", 0.9)

	if _want("market"):
		await _place(-3.0, 9.0, Vector2(17.0, -4.0))
		await _set_hour(10.0)
		await _free_cam(_g(0.0, 5.0, 3.6), _g(17.0, -3.5, 1.0), 62.0)
		await _seconds(1.0)
		await _save("market_1000_stalls_open")
		await _shoot_activity("stall_front", 4.5, 1.6, "market_1000_vendor_calling", 0.3)

	if _want("inn"):
		var inn := P.zone_origin("inn_tables")
		await _place(inn.x + 9.0, inn.y + 9.0, inn)
		await _set_hour(19.0)
		await _seconds(1.5)
		var drinking := ["inn_tables", "inn_bar"]
		await _shoot_activity(drinking, 9.5, 3.4, "tavern_1900_benches", 0.25)
		await _shoot_activity(drinking, 5.5, 1.7, "tavern_1900_close", -0.5)

	if _want("yard"):
		var y := P.zone_origin("yard")
		await _place(y.x - 9.0, y.y + 2.0, y)
		await _set_hour(12.0)
		await _shoot_activity(["yard"], 6.0, 1.7, "yard_1200_drilling_recruits", 0.5)

	if _want("shrine"):
		var s := P.zone_origin("shrine")
		await _place(s.x - 8.0, s.y + 3.0, s)
		await _set_hour(9.0)
		await _shoot_activity("kneeling_prayer", 5.0, 1.5, "shrine_0900_kneeling", 0.6)

	if _want("well"):
		var wl := P.zone_origin("well")
		await _place(wl.x + 8.0, wl.y + 8.0, wl)
		await _set_hour(12.0)
		await _free_cam(_g(wl.x + 7.0, wl.y + 7.5, 2.4), _g(wl.x, wl.y + 2.0, 0.8), 58.0)
		await _seconds(1.0)
		await _save("well_1200_bench_and_children")

	if _want("night"):
		await _place(0.0, 7.0, square)
		await _set_hour(0.0)
		var best: ValleyResidents.Agent = null
		for a: ValleyResidents.Agent in d.residents.agents:
			if a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK:
				if bool(a.act.get("patrol", false)):
					best = a
					break
		if best != null:
			await _place(best.pos.x + 5.0, best.pos.z + 5.0, Vector2(best.pos.x, best.pos.z))
			await _seconds(1.0)
			var fwd := Vector3(sin(best.yaw), 0.0, cos(best.yaw))
			await _free_cam(best.pos + fwd * 4.0 + Vector3(1.2, 1.6, 0.0), best.pos + Vector3(0, 1.1, 0), 55.0)
			await _save("night_0000_watch_with_lantern")

	if _want("caption"):
		await _place(0.0, 7.0, square)
		await _set_hour(12.0)
		var who: ValleyResidents.Agent = null
		for a: ValleyResidents.Agent in d.residents.agents:
			if a.activity == "stall_front" and a.phase == ValleyResidents.PH_AT:
				who = a
				break
		if who != null:
			var out := Vector2(sin(who.yaw), cos(who.yaw))
			await _place(who.pos.x + out.x * 3.0, who.pos.z + out.y * 3.0, Vector2(who.pos.x, who.pos.z))
			d.gate.now_s += 60.0
			var line := d.gate.pick_line(who.speaker, who.activity, 12.0, who.eid)
			var ok := d.gate.say(who.speaker, line, {"speaker_pos": who.pos, "listener_pos": _actor().global_position})
			var ok2 := d.gate.say("Hobb Ironhand", "Mind the sparks.", {})
			_note("caption: %s said=%s second_refused=%s visible=%d" % [who.speaker, str(ok), str(not ok2), (_lv.get("caption_strip") as CaptionStrip).visible_caption_count()])
			await _seconds(0.5)
			await _save("caption_one_line_real_name")

	if _want("road"):
		await _place(60.0, -4.0, Vector2(120.0, -8.0))
		await _set_hour(10.0)
		var cart: RoadTraffic.Group = null
		for g: RoadTraffic.Group in d.traffic.groups:
			if g.is_cart and g.road == "east_caravan_highroad":
				cart = g
		if cart != null:
			var fwd := Vector3(sin(cart.yaw), 0.0, cos(cart.yaw))
			var side := Vector3(fwd.z, 0.0, -fwd.x)
			var hp := cart.pos + fwd * 14.0 + side * 2.5
			await _place(hp.x, hp.z, Vector2(cart.pos.x, cart.pos.z))
			await _seconds(1.5)
			fwd = Vector3(sin(cart.yaw), 0.0, cos(cart.yaw))
			side = Vector3(fwd.z, 0.0, -fwd.x)
			await _free_cam(cart.pos + fwd * 6.5 + side * 4.0 + Vector3(0, 1.9, 0), cart.pos - fwd * 1.5 + Vector3(0, 1.0, 0), 55.0)
			await _save("road_1000_cart_and_carter")
		var walker: RoadTraffic.Group = null
		for g: RoadTraffic.Group in d.traffic.groups:
			if not g.is_cart and g.moving and g.mules == 0:
				walker = g
				break
		if walker != null:
			var wf := Vector3(sin(walker.yaw), 0.0, cos(walker.yaw))
			var hp2 := walker.pos + wf * 9.0
			await _place(hp2.x, hp2.z, Vector2(walker.pos.x, walker.pos.z))
			await _seconds(1.2)
			wf = Vector3(sin(walker.yaw), 0.0, cos(walker.yaw))
			await _free_cam(walker.pos + wf * 4.5 + Vector3(1.0, 1.6, 0.0), walker.pos + Vector3(0, 1.0, 0), 55.0)
			await _save("road_1000_%s" % walker.type)

	if _want("wagon"):
		# The four-wheel wagon behind its pair, and whoever is on foot nearest to it.
		await _set_hour(10.0)
		var wg: RoadTraffic.Group = null
		for g: RoadTraffic.Group in d.traffic.groups:
			if g.wagon:
				wg = g
		if wg != null:
			var wfw := Vector3(sin(wg.yaw), 0.0, cos(wg.yaw))
			var hp3 := wg.pos + wfw * 16.0
			await _place(hp3.x, hp3.z, Vector2(wg.pos.x, wg.pos.z))
			await _seconds(2.0)
			wfw = Vector3(sin(wg.yaw), 0.0, cos(wg.yaw))
			var wside := Vector3(wfw.z, 0.0, -wfw.x)
			await _free_cam(wg.pos + wfw * 5.0 + wside * 5.5 + Vector3(0, 2.0, 0), wg.pos - wfw * 2.2 + Vector3(0, 1.0, 0), 55.0)
			await _save("road_1000_wagon_and_pair")
			await _free_cam(wg.pos - wfw * 3.2 + wside * 3.6 + Vector3(0, 1.1, 0), wg.pos - wfw * 3.0 + Vector3(0, 0.8, 0), 50.0)
			await _save("road_1000_wagon_wheels_close")
			_note("wagon on %s: mules=%d people=%d drawn=%s" % [wg.road, wg.mules, wg.people, str(wg.drawn)])
		else:
			_note("no wagon group")

	if _want("stop"):
		# Travellers who have stopped at a wayside vignette.
		await _set_hour(13.0)
		var halted: RoadTraffic.Group = null
		var endt := Time.get_ticks_msec() + 45000
		while Time.get_ticks_msec() < endt and halted == null:
			await _seconds(0.5)
			for g: RoadTraffic.Group in d.traffic.groups:
				if g.stop_i >= 0 and g.stop_t > 1.0 and g.stop_dwell - g.stop_t > 12.0:
					halted = g
					break
			if halted == null:
				# Nobody has reached one yet: let the road run on.
				for _k in 40:
					d.traffic.tick(0.25, [])
		if halted != null:
			var hf := Vector3(sin(halted.yaw), 0.0, cos(halted.yaw))
			var hp4 := halted.pos + hf * 12.0 + Vector3(hf.z, 0.0, -hf.x) * 6.0
			await _place(hp4.x, hp4.z, Vector2(halted.pos.x, halted.pos.z))
			await _seconds(1.5)
			await _free_cam(halted.pos + hf * 4.0 + Vector3(hf.z, 0.0, -hf.x) * 4.0 + Vector3(0, 1.7, 0), halted.pos + Vector3(0, 0.9, 0), 55.0)
			var kind_s := String((((d.traffic.stops[halted.road] as Array)[halted.stop_i]) as Dictionary)["kind"]) if halted.stop_i >= 0 else "wayside"
			await _save("road_1300_travellers_stopped_at_%s" % kind_s)
		else:
			_note("no group stopped at a vignette in 45 s")

	for sp_name: String in ["boar", "fox", "crow", "rabbit"]:
		if not _want(sp_name) and not _want("beasts"):
			continue
		await _set_hour(8.0)
		var an := d.wildlife.nearest(sp_name, Vector3(0, 0, 0))
		if an == null:
			_note("no %s in this valley" % sp_name)
			continue
		var far := 26.0 if sp_name in ["boar", "fox"] else 14.0
		await _place(an.pos.x + far, an.pos.y + far * 0.3, an.pos)
		await _seconds(2.5)
		var close := 3.4 if sp_name in ["boar", "fox"] else 1.6
		await _free_cam(_g(an.pos.x + close, an.pos.y + close * 0.55, 0.75 if sp_name in ["boar", "fox"] else 0.4), _g(an.pos.x, an.pos.y, 0.35 if sp_name in ["boar", "fox"] else 0.15), 40.0)
		await _save("wildlife_0800_%s" % sp_name)
		_note("%s: state=%d frame=%s head_down=%s" % [sp_name, an.state, WildlifeHerds.frame_of(an), str(an.head_down)])
		# A few seconds on: the same animals, to see them step.
		await _seconds(4.0)
		await _free_cam(_g(an.pos.x + close * 1.5, an.pos.y + close * 0.8, 1.1 if sp_name in ["boar", "fox"] else 0.5), _g(an.pos.x, an.pos.y, 0.3), 46.0)
		await _save("wildlife_0800_%s_b" % sp_name)

	if _want("deer"):
		await _set_hour(8.0)
		var deer := d.wildlife.nearest("deer", Vector3(60, 0, -90))
		if deer != null:
			await _place(deer.pos.x + 26.0, deer.pos.y + 8.0, deer.pos)
			await _seconds(1.5)
			await _free_cam(_g(deer.pos.x + 9.0, deer.pos.y + 4.0, 1.5), _g(deer.pos.x, deer.pos.y, 0.7), 45.0)
			await _save("wildlife_0800_deer_grazing")
			var a := _actor()
			_world().call("teleport_player", a, _g(deer.pos.x + 7.0, deer.pos.y + 2.0, 0.4))
			a.set("sprint", true)
			a.set("velocity", Vector3(-5.0, 0.0, 0.0))
			await _seconds(0.9)
			await _save("wildlife_0800_deer_bolting")
			a.set("sprint", false)
			a.set("velocity", Vector3.ZERO)

	if _want("combat"):
		await _combat_shots()

	if _want("perf"):
		await _place(0.0, 7.0, square)
		await _set_hour(12.0)
		await _seconds(2.0)
		var with_ai := await _draw_calls()
		var tel := str(d.telemetry())
		d.set_characters_visible(false)
		await _frames(8)
		var without_ai := await _draw_calls()
		var ce := _lv.get("combat_encounters") as Node3D
		ce.visible = false
		await _frames(8)
		var without_all := await _draw_calls()
		ce.visible = true
		d.set_characters_visible(true)
		await _frames(8)
		_note("PERF market peak 12:00 square pose: draw_calls=%.0f without_ai_characters=%.0f without_ai_and_combat_npcs=%.0f -> ai_characters=%.0f combat_npcs=%.0f fps=%d | %s" % [
			with_ai, without_ai, without_all, with_ai - without_ai, without_ai - without_all, int(Engine.get_frames_per_second()), tel])
		var m := P.zone_origin("market")
		await _place(m.x + 6.0, m.y + 10.0, Vector2(m.x - 2.0, m.y + 4.0))
		await _seconds(2.0)
		with_ai = await _draw_calls()
		tel = str(d.telemetry())
		d.set_characters_visible(false)
		await _frames(8)
		without_ai = await _draw_calls()
		d.set_characters_visible(true)
		await _frames(8)
		_note("PERF market peak 12:00 in the stalls: draw_calls=%.0f without_ai_characters=%.0f -> ai_characters=%.0f fps=%d | %s" % [
			with_ai, without_ai, with_ai - without_ai, int(Engine.get_frames_per_second()), tel])
		await _save("perf_market_peak_1200")

	# The log goes to stdout as "capture: ..." lines; the caller keeps it.
	quit()


func _combat_shots() -> void:
	var ce: Node = _lv.get("combat_encounters")
	if ce == null:
		return
	await _set_hour(15.0)
	# Walk in on the bandit camp from the north and wait for the first wind-up.
	var camp := Vector2(-42.0, 172.0)
	await _place(camp.x + 6.0, camp.y - 14.0, camp)
	var saved_alert := false
	var saved_windup := false
	var end := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < end and not saved_windup:
		await process_frame
		for f: Dictionary in (ce.get("_fighters") as Array):
			if String(f["kind"]) != "bandit" or not bool(f["alive"]):
				continue
			var fp: Vector3 = f["pos"]
			var st := String(f["state"])
			var fwd := Vector3(sin(float(f["yaw"])), 0.0, cos(float(f["yaw"])))
			if st == "alert" and not saved_alert:
				saved_alert = true
				await _free_cam(_actor().global_position + Vector3(1.5, 2.0, -3.5), fp + Vector3(0, 1.2, 0), 55.0)
				await _save("combat_bandits_alert_before_first_attack")
			if st == "windup" and float(f["state_t"]) >= float(f["windup_sec"]) * 0.55 and not bool(f.get("ranged", false)):
				saved_windup = true
				var side := Vector3(fwd.z, 0.0, -fwd.x)
				await _free_cam(fp + fwd * 2.6 + side * 2.6 + Vector3(0, 1.5, 0), fp + Vector3(0, 1.2, 0), 55.0)
				await _save("combat_bandit_windup_%s" % String(f.get("attack_id", "attack")))
				break
	_note("combat: alert_seen=%s windup_seen=%s in_combat=%s" % [str(saved_alert), str(saved_windup), str(ce.call("is_player_in_combat"))])
	# Mid-fight: the hero stands his ground with his guard up, swings between their blows, and the camera stands off
	# to the side so the outlaw kit on all three can be read.
	var hero := _actor() as RigActor
	var shots := 0
	var swing_cd := 0.0
	end = Time.get_ticks_msec() + 30000
	var last := Time.get_ticks_msec()
	while Time.get_ticks_msec() < end and shots < 3:
		await process_frame
		var dtm := float(Time.get_ticks_msec() - last) / 1000.0
		last = Time.get_ticks_msec()
		var near: Dictionary = {}
		var nd := INF
		var centre := hero.global_position
		var alive := 0
		for f: Dictionary in (ce.get("_fighters") as Array):
			if String(f["kind"]) != "bandit" or not bool(f["alive"]):
				continue
			alive += 1
			centre += f["pos"] as Vector3
			var dd := (f["pos"] as Vector3).distance_to(hero.global_position)
			if dd < nd:
				nd = dd
				near = f
		if near.is_empty():
			break
		centre /= float(alive + 1)
		var to := (near["pos"] as Vector3) - hero.global_position
		hero.face_yaw = atan2(to.x, to.z)
		swing_cd -= dtm
		var threat := String(near["state"]) in ["windup", "active"]
		if threat:
			hero._set_block(true, &"")
		else:
			hero._set_block(false, &"")
			if swing_cd <= 0.0 and nd < 2.4:
				swing_cd = 1.6
				_lv.call("action_perform_melee_swing", false)
		if threat and nd < 3.0 and float(near.get("windup_clock", 0.0)) >= float(near["windup_sec"]) * 0.7 and swing_cd < 1.0:
			var across := Vector3(to.z, 0.0, -to.x).normalized()
			await _free_cam(centre + across * (5.2 + float(shots)) + Vector3(0, 1.7 + 0.5 * float(shots), 0), centre + Vector3(0, 1.0, 0), 55.0)
			await _save("combat_bandit_camp_midfight_%d" % (shots + 1))
			shots += 1
			swing_cd = 2.2
	hero._set_block(false, &"")
	_note("combat: midfight_shots=%d swing_results=%s bandit_kits=%s" % [shots, str(ce.get("swing_results")), str((ce.get("_fighters") as Array).map(func(f: Dictionary) -> String: return String(f.get("gear_kit", "?"))))])
	# The wolves: circle and lunge.
	var den := Vector2(108.0, 136.0)
	await _place(den.x - 12.0, den.y - 10.0, den)
	end = Time.get_ticks_msec() + 20000
	var wolf_saved := false
	while Time.get_ticks_msec() < end and not wolf_saved:
		await process_frame
		var circling := 0
		for w: Dictionary in (ce.get("_wolves") as Array):
			if String(w["state"]) in ["circle", "windup"]:
				circling += 1
		for w: Dictionary in (ce.get("_wolves") as Array):
			if String(w["state"]) == "windup" and float(w["state_t"]) >= 0.25 and circling >= 2:
				wolf_saved = true
				var ap := _actor().global_position
				var wp: Vector3 = w["pos"]
				var back := Vector3(ap.x - wp.x, 0.0, ap.z - wp.z).normalized().rotated(Vector3.UP, 0.7)
				await _free_cam(ap + back * 4.2 + Vector3(0.0, 2.1, 0.0), (ap + wp) * 0.5 + Vector3(0, 0.7, 0), 62.0)
				await _save("combat_wolves_flank_and_lunge_windup")
				break
	_note("combat: wolves_seen=%s" % str(wolf_saved))
