extends SceneTree
## Lane scenes: frames and frame times of the hamlet and the Sunken Vault reached the player's way (title -> realm
## travel through the launcher), at 1920x1080 on the High preset, vsync off.
##   godot --path game --script res://tools/visual_audit/scenes_lane_frames.gd -- out=<dir> --player-session [only=hamlet,dungeon,inn] [perf_s=20] [node_costs]
## Per scene: the start view, the prompt at a station / a resident / a door, F1 help, the pause menu, and a turn
## in place of perf_s seconds (frame time p50 / p99 -> 1% low FPS, draw calls max) written to <out>/scenes_perf.json.

const _BreakdownT := preload("res://tools/visual_audit/draw_breakdown.gd")

var _out := "user://scenes_lane"
var _node_costs_on := false
## lod_off: the hamlet as it was before the scenes lane (every resident on the full physics tick, posed every
## tick), for a before/after in one build.
var _lod_off := false
var _only: PackedStringArray = []
var _perf_s := 20.0
var _launcher: Node
## no_preset: skip the tool's own GraphicsQuality.apply_preset on arrival (the game's own path only).
var _no_preset := false
## direct: the hamlet scene loaded on its own (no title, no launcher), for an environment A/B.
var _direct := false
## env_dump: print the environment, camera environment, compositor and fog in force in every live viewport.
var _env_dump := false
## backdrop_ab: after the hamlet's turn, the same turn with the title backdrop's viewport forced to update ALWAYS
## (as before the fix: it went on drawing behind every scene), for the cost of the title under play.
var _backdrop_ab := false
## title_dump: the title as the game boots it (the launcher as the current scene, the menu's own preset call),
## its environments dumped and a frame saved; then quit.
var _title_dump := false
## stall_probe: the hero beside each market stall, third person, at 16 headings: where the lens ends up inside
## the voxels (or behind them), printed with the hero's position and yaw to reproduce, and a frame of the first.
var _stall_probe := false
## sky_ab: after the hamlet's turn under the AtmosphereRig, the same turn under the old static sky (the rig torn
## down, HamletWorld.build_environment), for the rig's cost in the same run.
var _sky_ab := false
## dp_ab: in the vault's hall, the lamps' shadows as the pool makes them (cube, six passes each) and then as dual
## paraboloid (two passes each), the same turn and the same still frame for each, for the gear-shadow cost question.
var _dp_ab := false
## headings: the hamlet loaded on its own (as perf_probe.gd loads it), a free camera at the hero turned to the
## probe's 8 headings and its overhead pass; per heading frame ms, CPU and GPU render ms, process and physics ms,
## draw calls and primitives, then a draw breakdown and the costliest nodes at the slowest headings.
var _headings := false
## waypost: in the hamlet (through the launcher), a frame of the waypost from 4 m, its arms readable.
var _waypost := false
var _vault_fight := false
## cut_ab: the vault's voxels under InteriorView's cut (round nine). A post between the hero's own lens and him, found in
## the hall; that lens with the cut held at 0 and with it on; then, the view off, one fixed frame with the vault's
## materials as now and as before (voxel_glow.gdshader), and the same again a frame later for the noise floor.
var _cut_ab := false
var _lock_orbit := false  # combat-feel round eleven: lock_orbit: the vault's bones woken, held, and circled locked on
var _spots_file := ""     # combat-feel round eleven: cut_ab spots=<file>: replay every "hero (x, y, z) face_yaw f" line, no early stop
## hand_lens: the vault fight frames with the round-eight lens placed by hand (side-on, 3.2 m) instead of the hero's own.
var _hand_lens := false
## hamlet_hours: the hamlet at noon and at dusk, the green near and far, residents checked against the voxels.
var _hamlet_hours := false
## playthrough (round twelve): the vault played at a player's pace for PLAY_S seconds, the hero driven by the move and
## attack actions (no teleports), a frame every PLAY_EVERY_S plus the key stops: entrance, first fight, a trap firing
## (its caption on the strip), the loot, the alcove, the seals, the way out.
var _playthrough := false
var PLAY_S := 600.0             # play_s=<s>
const PLAY_EVERY_S := 25.0
var _rows: Array = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("perf_s="):
			_perf_s = float(a.substr(7))
		elif a == "lod_off":
			_lod_off = true
		elif a == "node_costs":
			_node_costs_on = true
		elif a == "no_preset":
			_no_preset = true
		elif a == "direct":
			_direct = true
		elif a == "env_dump":
			_env_dump = true
		elif a == "backdrop_ab":
			_backdrop_ab = true
		elif a == "title_dump":
			_title_dump = true
		elif a == "stall_probe":
			_stall_probe = true
		elif a == "sky_ab":
			_sky_ab = true
		elif a == "dp_ab":
			_dp_ab = true
		elif a == "headings":
			_headings = true
		elif a == "waypost":
			_waypost = true
		elif a == "vault_fight":
			_vault_fight = true
		elif a == "cut_ab":
			_cut_ab = true
		elif a == "lock_orbit":
			_lock_orbit = true
		elif a.begins_with("play_s="):
			PLAY_S = float(a.substr(7))
		elif a.begins_with("spots="):
			_spots_file = a.substr(6)
		elif a == "hand_lens":
			_hand_lens = true
		elif a == "hamlet_hours":
			_hamlet_hours = true
		elif a == "playthrough":
			_playthrough = true
	DirAccess.make_dir_recursive_absolute(_out)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _save(nm: String) -> void:
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, nm])
	print("scenes_lane: saved ", nm)


func _key(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _world(scene_file: String) -> Node:
	var w: Variant = _launcher.get("active_world")
	if w is Node and is_instance_valid(w) and String((w as Node).scene_file_path).ends_with(scene_file):
		return w
	return null


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _frames(8)
	if _direct:
		var hd: Node = (load("res://scenes/hamlet/hamlet_demo.tscn") as PackedScene).instantiate()
		root.add_child(hd)
		await _seconds(10.0)
		if not _no_preset:
			load("res://polish/graphics_quality.gd").call("apply_preset", "High", hd, root)
			await _seconds(1.5)
		if _headings:
			await _heading_profile(hd)
			quit()
			return
		_dump_env("hamlet direct")
		await _save("hamlet_direct")
		quit()
		return
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	if _title_dump:
		current_scene = _launcher
		await _seconds(6.0)
		# what main_menu._apply_graphics_settings does at boot: the preset on the current scene
		load("res://polish/graphics_quality.gd").call("apply_preset", "high")
		await _seconds(1.0)
		_dump_env("title")
		await _save("title_after_preset")
		quit()
		return
	await _seconds(4.0)
	# A created hero for slot 0 when no journey registered one (a forced travel skips New Journey): the scenes
	# then show a player's own character, as after the creator.
	if not (HeroLook.creator_for_slot(0).get("appearance") is Dictionary):
		var cr: Dictionary = CreatorRules.default_creator()
		cr["name"] = "Edda Thornwood"
		cr["appearance"] = HeroLook.random_appearance(2412)
		HeroLook.set_creator_for_slot(0, cr)
	for sc: String in ["hamlet", "dungeon", "inn"]:
		if not _only.is_empty() and not (sc in _only):
			continue
		var r: Dictionary = _launcher.call("travel_to_realm", sc, {"force": true})
		await _seconds(10.0)
		var file: String = {"hamlet": "hamlet_demo.tscn", "dungeon": "dungeon.tscn", "inn": "inn_evening.tscn"}[sc]
		var w := _world(file)
		print("scenes_lane: travel %s ok=%s %s" % [sc, w != null, str(r).left(160)])
		if w == null:
			continue
		if not _no_preset:
			var q := load("res://polish/graphics_quality.gd")
			q.call("apply_preset", "High", w, root)
			await _seconds(1.5)
		if _env_dump:
			_dump_env(sc + " via title")
			await _save(sc + "_env_dump")
			continue
		match sc:
			"hamlet":
				await _hamlet(w)
			"dungeon":
				await _dungeon(w)
			"inn":
				await _inn(w)
	var f := FileAccess.open(_out.path_join("scenes_perf.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "resolution": [1920, 1080],
		"preset": "High", "vsync": "off", "rows": _rows}, "  "))
	f.close()
	quit()


func _solid(world: Node, wp: Vector3) -> bool:
	var vol: VoxelVolume = world.get("volume")
	var v: Vector3 = world.call("vox", wp)
	var c := Vector3i(floori(v.x), floori(v.y), floori(v.z))
	var sz := vol.get_size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= sz.x or c.y >= sz.y or c.z >= sz.z:
		return false
	return vol.get_voxel(c.x, c.y, c.z) != 0


## The hamlet at noon and at dusk (round nine): the green from four sides near and far, and every resident checked
## against the voxels (feet on a floor, chest not in a wall); the first few odd ones framed close.
func _hamlet_hours_frames(w: Node, pc: Object, pa: Node3D) -> void:
	var world: Node = w.get("world")
	var hamlet: Dictionary = w.get("hamlet")
	var gc: Vector3i = (hamlet.get("anchors", {}) as Dictionary).get("green_centre", Vector3i.ZERO)
	var centre: Vector3 = world.call("world_pos", Vector3(gc))
	var cam: Camera3D = pc.get("cam")
	pc.call("set_view", &"tp")
	pc.set("camera_override", true)
	var rig: Node = w.get("atmosphere_rig")
	for hr: Array in [["noon", 12.0], ["dusk", 19.4]]:
		var tag: String = hr[0]
		var hour: float = hr[1]
		w.call("set_day_time", hour / 24.0)
		if rig != null:
			rig.call("set_hour", hour, true)
		await _seconds(3.0)
		for k in 4:
			var ang := TAU * float(k) / 4.0 + 0.4
			var dir := Vector3(sin(ang), 0.0, cos(ang))
			for far: bool in [false, true]:
				var r := 26.0 if far else 11.0
				cam.global_position = centre + dir * r + Vector3(0, 9.0 if far else 3.2, 0)
				cam.look_at(centre + Vector3(0, 1.0, 0), Vector3.UP)
				await _frames(6)
				await _save("hamlet_%s_%s_%d" % [tag, "far" if far else "near", k])
		var odd := 0
		var n_res := 0
		for npc: Node in w.get("npc_actors"):
			if not is_instance_valid(npc):
				continue
			n_res += 1
			var f: Vector3 = (npc as Node3D).global_position
			var grounded := false
			for i in 8:
				if _solid(world, f - Vector3(0, 0.05 + 0.05 * i, 0)):
					grounded = true
					break
			var in_wall := _solid(world, f + Vector3(0, 1.2, 0)) or _solid(world, f + Vector3(0, 0.6, 0))
			if grounded and not in_wall:
				continue
			odd += 1
			print("scenes_lane: HAMLET_ODD %s %s at %s: %s%s (full_sim=%s seated=%s)" % [tag, String(npc.name), str(f.snapped(Vector3.ONE * 0.01)),
				"" if grounded else "no floor within 0.45 m ", "chest or hips in voxels" if in_wall else "", str(npc.get("full_sim")), str(npc.get("_seated_now"))])
			if odd <= 3:
				var yaw := float(npc.get("face_yaw"))
				cam.global_position = f + Vector3(sin(yaw), 0, cos(yaw)) * 3.0 + Vector3(0, 1.8, 0)
				cam.look_at(f + Vector3(0, 1.0, 0), Vector3.UP)
				await _frames(6)
				await _save("hamlet_%s_odd_%d" % [tag, odd])
		print("scenes_lane: HAMLET_HOURS %s: %d residents, %d off the floor or in a wall" % [tag, n_res, odd])
	pc.set("camera_override", false)


func _probe_stalls(w: Node, pc: Object, pa: Node3D) -> void:
	var world: Node = w.get("world")
	var hamlet: Dictionary = w.get("hamlet")
	var stalls: Array = (hamlet.get("anchors", {}) as Dictionary).get("stalls", [])
	pc.call("set_view", &"tp")
	var found := 0
	for si in stalls.size():
		var sc: Vector3i = stalls[si]
		var centre: Vector3 = world.call("world_pos", Vector3(sc) + Vector3(0.5, 0.0, 0.5))
		for k in 16:
			var ang := TAU * float(k) / 16.0
			var at := centre + Vector3(sin(ang), 0.0, cos(ang)) * 1.4
			# the hero stands where the ground is (2 m above, then let him settle)
			pa.global_position = at + Vector3(0, 0.3, 0)
			var yaw := ang   # facing away from the stall: the boom swings back over it
			pa.set("face_yaw", yaw)
			pa.rotation.y = yaw
			pc.set("cam_yaw", yaw)
			pc.set("cam_pitch", -0.25)
			await _seconds(0.35)
			var cam: Camera3D = pc.get("cam")
			var lens := cam.global_position
			var head := pa.global_position + Vector3(0, 1.6, 0)
			var inside := _solid(world, lens)
			var crossed := false
			for i in 24:
				if _solid(world, head.lerp(lens, float(i + 1) / 25.0)):
					crossed = true
					break
			if inside or crossed:
				found += 1
				print("scenes_lane: STALL_CLIP stall %d at %s heading %d: hero %s face_yaw %.3f cam_yaw %.3f cam_pitch -0.25 lens %s %s boom %.2f m" % [
					si, str(sc), k, str(pa.global_position.snapped(Vector3.ONE * 0.01)), yaw, yaw, str(lens.snapped(Vector3.ONE * 0.01)),
					"INSIDE voxels" if inside else "behind voxels", head.distance_to(lens)])
				if found <= 2:
					await _save("stall_clip_%d" % found)
	print("scenes_lane: STALL_PROBE %d stalls x 16 headings, %d lens positions in or behind voxels" % [stalls.size(), found])
	pc.call("set_view", &"fp")


func _env_line(e: Environment) -> String:
	if e == null:
		return "null"
	var sky_s := "-"
	if e.sky != null and e.sky.sky_material is ProceduralSkyMaterial:
		var m := e.sky.sky_material as ProceduralSkyMaterial
		sky_s = "top %s horizon %s" % [m.sky_top_color.to_html(false), m.sky_horizon_color.to_html(false)]
	return "%s bg=%d sky[%s] fog=%s d=%.4f col=%s sky_aff=%.2f aerial=%.2f | vol=%s d=%.4f albedo=%s emis=%s len=%.0f | ssao=%s glow=%s sdfgi=%s exp=%.2f" % [
		str(e.get_instance_id()), e.background_mode, sky_s, e.fog_enabled, e.fog_density, e.fog_light_color.to_html(false),
		e.fog_sky_affect, e.fog_aerial_perspective, e.volumetric_fog_enabled, e.volumetric_fog_density,
		e.volumetric_fog_albedo.to_html(false), e.volumetric_fog_emission.to_html(false), e.volumetric_fog_length,
		e.ssao_enabled, e.glow_enabled, e.sdfgi_enabled, e.tonemap_exposure]


## Every live viewport: its World3D's environment (the WorldEnvironment in force), the fallback, the current
## camera's own environment / attributes / compositor, then every WorldEnvironment node and the shader globals.
func _dump_env(tag: String) -> void:
	var vps: Array = [root]
	vps.append_array(root.find_children("*", "SubViewport", true, false))
	for v: Viewport in vps:
		var w3 := v.find_world_3d()
		var cam := v.get_camera_3d()
		var upd := -1
		if v is SubViewport:
			upd = (v as SubViewport).render_target_update_mode
		print("ENV %s | viewport %s own_world=%s update=%d visible_in_tree=%s world=%s" % [tag, str(root.get_path_to(v)),
			v.own_world_3d, upd, str((v.get_parent() as CanvasItem).is_visible_in_tree()) if v.get_parent() is CanvasItem else "-",
			str(w3.get_instance_id()) if w3 != null else "null"])
		if w3 != null:
			print("ENV %s |   world.environment %s" % [tag, _env_line(w3.environment)])
			print("ENV %s |   world.fallback    %s" % [tag, _env_line(w3.fallback_environment)])
			print("ENV %s |   world.camera_attributes %s" % [tag, str(w3.camera_attributes)])
		if cam != null:
			print("ENV %s |   camera %s env %s attrs %s compositor %s" % [tag, str(root.get_path_to(cam)), _env_line(cam.environment),
				str(cam.attributes), str(cam.compositor)])
	for we: Node in root.find_children("*", "WorldEnvironment", true, false):
		var e: Environment = (we as WorldEnvironment).environment
		print("ENV %s | WorldEnvironment %s in world %s: %s" % [tag, str(root.get_path_to(we)),
			str((we as Node).get_viewport().find_world_3d().get_instance_id()), _env_line(e)])
	for fv: Node in root.find_children("*", "FogVolume", true, false):
		print("ENV %s | FogVolume %s" % [tag, str(root.get_path_to(fv))])
	print("ENV %s | shader globals %s" % [tag, str(RenderingServer.global_shader_parameter_get_list())])


## A turn in place over `secs` seconds: frame times and draw calls every frame.
var _phys_t0 := 0


func _on_phys() -> void:
	if _phys_t0 == 0:
		_phys_t0 = Time.get_ticks_usec()


func _perf(label: String, turn: Callable, secs: float) -> void:
	# the game applies the player's prefs on travel (vsync, frame cap): measure uncapped
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var ft: Array[float] = []
	var ph: Array[float] = []
	if not physics_frame.is_connected(_on_phys):
		physics_frame.connect(_on_phys)
	var dc: Array[int] = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	await _frames(10)
	last = Time.get_ticks_usec()
	t0 = last
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		ft.append((now - last) / 1000.0)
		ph.append((now - _phys_t0) / 1000.0 if _phys_t0 != 0 else 0.0)
		_phys_t0 = 0
		last = now
		dc.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		var u := float(now - t0) / (secs * 1e6)
		if u >= 1.0:
			break
		turn.call(u)
	var s := ft.duplicate()
	s.sort()
	var p50: float = s[s.size() / 2]
	var p99: float = s[mini(s.size() - 1, int(s.size() * 0.99))]
	# physics wall time on the frames with a physics step (from the step's start to the frame's process)
	var phs: Array = ph.filter(func(x: float) -> bool: return x > 0.0)
	phs.sort()
	var slow: Array = []
	for i in ft.size():
		if ft[i] > 16.7:
			slow.append("%.1f(phys %.1f)" % [ft[i], ph[i]])
	var dcs := dc.duplicate()
	dcs.sort()
	var row := {"label": label, "frames": ft.size(), "p50_ms": snappedf(p50, 0.01), "p99_ms": snappedf(p99, 0.01),
		"one_pct_low_fps": snappedf(1000.0 / p99, 0.1), "avg_fps": snappedf(1000.0 * ft.size() / maxf(1.0, (last - t0) / 1000.0), 0.1),
		"draw_calls_max": dcs[dcs.size() - 1], "draw_calls_p50": dcs[dcs.size() / 2],
		"physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"phys_wall_p50": snappedf(float(phs[phs.size() / 2]) if not phs.is_empty() else 0.0, 0.01),
		"phys_wall_p99": snappedf(float(phs[mini(phs.size() - 1, int(phs.size() * 0.99))]) if not phs.is_empty() else 0.0, 0.01),
		"frames_with_phys": phs.size(), "slow_frames": slow.slice(0, 40)}
	_rows.append(row)
	print("scenes_lane: PERF ", JSON.stringify(row))


# ------------------------------------------------------------------ hamlet

func _hamlet(w: Node) -> void:
	if _lod_off:
		for c: Node in w.find_children("*", "", true, false):
			if c.has_method(&"refresh") and "full_sim" in c and "casting" in c:
				c.set_process(false)
		for n: Node in w.get("npc_actors"):
			n.set("full_sim", true)
			n.set("pose_every", 0.0)
		print("scenes_lane: LOD OFF (every resident on the full tick)")
	var pc: Object = w.get("player_ctrl")
	var pa: Node3D = w.get("player_actor")
	pc.set("input_enabled", false)
	if _stall_probe:
		await _probe_stalls(w, pc, pa)
		return
	if _hamlet_hours:
		await _hamlet_hours_frames(w, pc, pa)
		return
	await _save("hamlet_01_start")
	if _waypost:
		await _waypost_frame(w, pc)
	var yaw0 := float(pc.get("cam_yaw"))
	# One unmeasured turn first: the first sight of each material compiles its pipeline (a load hitch, not the
	# steady frame rate this measures).
	var t_w := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_w < 5000:
		pc.set("cam_yaw", yaw0 + float(Time.get_ticks_msec() - t_w) / 5000.0 * TAU)
		await process_frame
	await _perf("hamlet: first person, turning a full circle where the journey arrives", func(u: float) -> void:
		pc.set("cam_yaw", yaw0 + u * TAU), _perf_s)
	pc.set("cam_yaw", yaw0)
	await _frames(4)
	if _sky_ab:
		var rig: Node = w.get("atmosphere_rig")
		if rig != null:
			rig.call("teardown")
			rig.get_parent().remove_child(rig)
			rig.free()
			w.set("atmosphere_rig", null)
		(w.get("world") as Node).call("build_environment", 0.0018)
		load("res://polish/graphics_quality.gd").call("apply_preset", "High", w, root)
		await _seconds(1.5)
		await _perf("hamlet: same turn, the old static sky (no AtmosphereRig)", func(u: float) -> void:
			pc.set("cam_yaw", yaw0 + u * TAU), _perf_s)
		pc.set("cam_yaw", yaw0)
		quit()
		return
	if _backdrop_ab:
		for v: Node in root.find_children("TitleBackdropViewport", "SubViewport", true, false):
			print("scenes_lane: title backdrop viewport %s update=%d (forcing ALWAYS for the A/B)" % [str(root.get_path_to(v)), (v as SubViewport).render_target_update_mode])
			(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await _perf("hamlet: same turn, the title backdrop drawing behind (before the fix)", func(u: float) -> void:
				pc.set("cam_yaw", yaw0 + u * TAU), _perf_s)
			(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
		pc.set("cam_yaw", yaw0)
		await _frames(4)
	# The hero from behind where the journey arrives, on the open green.
	pc.call("set_view", &"tp")
	pc.set("cam_pitch", -0.25)
	await _seconds(0.8)
	await _save("hamlet_05_third_person")
	pc.call("set_view", &"fp")
	pc.set("cam_pitch", 0.0)
	# A resident in reach: walk the hero up to the nearest one standing still in the open.
	# (the first one whose prompt is a talk prompt: one by a station gives way to the station, nearer wins)
	var npcs: Array = (w.get("npc_actors") as Array).filter(func(n: Node3D) -> bool: return n.is_visible_in_tree())
	var p0 := pa.global_position
	npcs.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(p0) < b.global_position.distance_to(p0))
	for best: Node3D in npcs.slice(0, 10):
		var dir := (p0 - best.global_position)
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, 1)
		pa.global_position = best.global_position + dir * 1.6 + Vector3(0, 0.05, 0)
		var yaw := atan2(-dir.x, -dir.z)
		pa.set("face_yaw", yaw)
		pa.rotation.y = yaw
		pc.set("cam_yaw", yaw + PI)
		await _seconds(0.5)
		var pairs: Array = w.call("hamlet_prompt_pairs")
		if pairs.is_empty() or not String((pairs[0] as Array)[1]).begins_with("Talk"):
			continue
		await _save("hamlet_02_talk_prompt")
		break
	# The work sites (round four): the three busiest barns, stalls and yards, seen from 7 m on the side of the
	# arrival, for who works where (no more than four to a site) and what they wear.
	var groups := {}
	for n: Node3D in w.get("npc_actors"):
		var lab := String((n.get("schedule_plan") as Dictionary).get("work_label", ""))
		if lab.begins_with("barn_") or lab.begins_with("stall_") or lab.begins_with("farm_") or lab.begins_with("craft_"):
			if not groups.has(lab):
				groups[lab] = []
			(groups[lab] as Array).append(n)
	var labs: Array = groups.keys()
	labs.sort_custom(func(a: String, b: String) -> bool:
		return (groups[a] as Array).size() > (groups[b] as Array).size() if (groups[a] as Array).size() != (groups[b] as Array).size() else a < b)
	for lab: String in labs.slice(0, 3):
		var c := Vector3.ZERO
		for n: Node3D in groups[lab]:
			c += n.global_position
		c /= float((groups[lab] as Array).size())
		var dir := p0 - c
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, 1)
		pa.global_position = c + dir * 7.0 + Vector3(0, 0.3, 0)
		var yaw3 := atan2(-dir.x, -dir.z)
		pa.set("face_yaw", yaw3)
		pa.rotation.y = yaw3
		pc.set("cam_yaw", yaw3 + PI)
		pc.set("cam_pitch", -0.08)
		await _seconds(0.8)
		print("scenes_lane: WORK_SITE %s residents=%d" % [lab, (groups[lab] as Array).size()])
		await _save("hamlet_07_work_" + lab)
	pc.set("cam_pitch", 0.0)
	# A station: the notice board.
	var st: Object = w.get("hamlet_stations")
	for sid: String in ["hamlet_notice_board", "hamlet_wayfarer_hearth"]:
		var rec: Dictionary = st.call("get_station", sid)
		if rec.is_empty():
			continue
		var wp: Vector3 = rec["world_pos"]
		var off := Vector3(1.4, 0.0, 0.6)
		pa.global_position = Vector3(wp.x + off.x, wp.y + 0.1, wp.z + off.z)
		var yaw2 := atan2(-off.x, -off.z)
		pa.set("face_yaw", yaw2)
		pa.rotation.y = yaw2
		pc.set("cam_yaw", yaw2 + PI)
		await _seconds(0.8)
		await _save("hamlet_03_prompt_" + sid)
	await _key(&"toggle_help")
	await _seconds(0.4)
	await _save("hamlet_04_help")
	await _key(&"toggle_help")
	var pm: Variant = w.get("pause_menu")
	if pm != null:
		(pm as Node).call(&"open")
		await _seconds(0.6)
		await _save("hamlet_06_pause")
		(pm as Node).call(&"close")
		paused = false
		await _frames(4)


# ------------------------------------------------------------------ dungeon

func _dungeon(w: Node) -> void:
	await _seconds(1.0)
	if _playthrough:
		await _vault_playthrough(w)
		return
	if _lock_orbit:
		await _vault_lock_orbit(w)
		return
	if _cut_ab:
		await _vault_cut_ab(w)
		if not _vault_fight:
			return
	if _vault_fight:
		await _vault_fight_frames(w)
		return
	var hero: Node3D = w.get("vault_hero")
	var hpc: Object = w.get("vault_hero_pc")
	if hpc != null:
		hpc.set("input_enabled", false)
	await _save("dungeon_01_start")
	var turn := func(y0: float) -> Callable:
		if hpc != null:
			return func(u: float) -> void: hpc.set("cam_yaw", y0 + u * TAU)
		return func(u: float) -> void:
			w.set("_yaw", y0 + u * TAU)
			w.call("_apply_look")
	var yaw0 := float(hpc.get("cam_yaw")) if hpc != null else float(w.get("_yaw"))
	await _perf("dungeon: on foot at the entrance, turning a full circle", turn.call(yaw0), _perf_s)
	if hpc != null and _node_costs_on:
		# A/B: the same view through the vault's own camera, and with the hero hidden.
		var pcam: Camera3D = hpc.get("cam")
		var dcam: Camera3D = w.get("_cam")
		hpc.set("cam_yaw", yaw0)
		await _frames(3)
		print("scenes_lane: CAMS pc fov=%.1f near=%.2f far=%.1f attrs=%s env=%s | vault fov=%.1f near=%.2f far=%.1f attrs=%s env=%s" % [
			pcam.fov, pcam.near, pcam.far, str(pcam.attributes), str(pcam.environment), dcam.fov, dcam.near, dcam.far, str(dcam.attributes), str(dcam.environment)])
		await _perf("dungeon AB: entrance still, hero camera", func(_u: float) -> void: pass, 5.0)
		hero.visible = false
		await _perf("dungeon AB: entrance still, hero camera, hero hidden", func(_u: float) -> void: pass, 5.0)
		hero.visible = true
		dcam.global_transform = pcam.global_transform
		dcam.make_current()
		await _perf("dungeon AB: entrance still, vault camera", func(_u: float) -> void: pass, 5.0)
		pcam.make_current()
	if hpc != null:
		hpc.set("cam_yaw", yaw0)
	else:
		w.set("_yaw", yaw0)
		w.call("_apply_look")
	# Hall view orbit for draw calls (the lead's 375 came from the start view in the hall).
	var walker: Node3D = w.get("_walker")
	var rb: Node3D = w.get("reliquary_bridge")
	if rb != null and walker != null:
		var ap: Vector3 = w.call("get_reliquary_altar_position")
		var sp: Dictionary = w.call("dungeon_safe_spawn", ap + Vector3(1.6, 0.4, 0.8))
		if bool(sp.get("ok", false)):
			var body: Node3D = hero if hero != null else walker
			body.global_position = sp["position"]
			w.call("notify_body_teleported", body, body.global_position)
			var d := ap - body.global_position
			if hpc != null:
				hpc.set("cam_yaw", atan2(-d.x, -d.z))
				hpc.set("cam_pitch", -0.25)
			else:
				w.set("_yaw", atan2(-d.x, -d.z))
				w.set("_pitch", -0.25)
				w.call("_apply_look")
			await _seconds(0.8)
			await _save("dungeon_02_prompt_altar")
			if hpc != null:
				var y_tp := float(hpc.get("cam_yaw"))
				hpc.call(&"set_view", &"tp")
				hpc.set("cam_yaw", y_tp + 2.4)
				hpc.set("cam_pitch", -0.3)
				await _seconds(0.8)
				await _save("dungeon_02b_hero_third_person")
				hpc.call(&"set_view", &"fp")
				hpc.set("cam_yaw", y_tp)
				hpc.set("cam_pitch", -0.25)
				await _seconds(0.4)
			if _node_costs_on:
				await _node_costs(w, "altar")
			var yaw1 := float(hpc.get("cam_yaw")) if hpc != null else float(w.get("_yaw"))
			await _perf("dungeon: on foot in the hall by the altar, turning a full circle", turn.call(yaw1), _perf_s)
			if _dp_ab:
				await _dual_paraboloid_ab(w, turn.call(yaw1), hpc, yaw1)
	await _key(&"toggle_help")
	await _seconds(0.4)
	await _save("dungeon_03_help")
	await _key(&"toggle_help")
	var pm: Variant = w.get("vault_pause")
	if pm != null:
		(pm as Node).call(&"open")
		await _seconds(0.6)
		await _save("dungeon_04_pause")
		(pm as Node).call(&"close")
		paused = false
		await _frames(4)
	# The old developer views, for the draw-call budget at the hall start view.
	if hero != null:
		w.set("vault_hero", null)          # the developer camera again (the hero stays where it is)
		(w.get("_cam") as Camera3D).make_current()
	w.call("set_view", &"hall")
	if bool(w.get("_walking")):
		w.call("_toggle_walk")
	w.call("set_view", &"hall")
	var y2 := float(w.get("_yaw"))
	await _perf("dungeon: the hall overview camera, turning a full circle", func(u: float) -> void:
		w.set("_yaw", y2 + u * TAU)
		w.call("_apply_look"), _perf_s)
	w.set("_yaw", y2)
	w.call("_apply_look")
	await _breakdown(w, "hall")


## The vault's skeletons (VaultFight): the bones lying, the first seal set at the altar, the stirring, the rise, the
## opening of the fight, then each skeleton up close. The camera is placed by hand (camera_override).
## A camera spot with room around it: `r` m from `focus` and `h` m above it, the first of 16 bearings (those nearest
## `pref` first) where a 0.6 m ball meets no stone and the lines to the focus and to `also` are clear. INF if none.
func _clear_lens(space: PhysicsDirectSpaceState3D, focus: Vector3, also: Vector3, pref: Vector3, r: float, h: float, ex: Array[RID], avoid: Array = [], vox_hit: Callable = Callable()) -> Vector3:
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.exclude = ex
	var p := Vector3(pref.x, 0.0, pref.z)
	p = p.normalized() if p.length() > 0.01 else Vector3.FORWARD
	# Every bearing and three distances are scored: a shut line to the focus or to `also`, or a figure between,
	# rules a spot out; each shut line to the frame's edges (a metre either side of the focus, and above it) costs
	# a point, and a lens near stone two. The best spot wins (the first of equals, nearest `pref`); INF if none.
	var best_c := Vector3.INF
	var best_cost := 1 << 20
	for rr: float in [r, r * 0.75, r * 0.55]:
		for k in 16:
			var ang := float((k + 1) / 2) * (TAU / 16.0) * (1.0 if k % 2 == 0 else -1.0)
			var c := focus + p.rotated(Vector3.UP, ang) * rr + Vector3(0, h, 0)
			var shut := func(tgt: Vector3) -> bool:
				return not space.intersect_ray(PhysicsRayQueryParameters3D.create(c, tgt, 0xFFFFFFFF, ex)).is_empty() \
						or (vox_hit.is_valid() and bool(vox_hit.call(c, tgt)))
			if shut.call(focus) or shut.call(also):
				continue
			var blocked := false
			for a_v: Variant in avoid:
				var a: Vector3 = a_v
				var cf := Vector2(focus.x - c.x, focus.z - c.z)
				var t := clampf(Vector2(a.x - c.x, a.z - c.z).dot(cf) / maxf(cf.length_squared(), 0.0001), 0.0, 1.0)
				if (Vector2(c.x, c.z) + cf * t).distance_to(Vector2(a.x, a.z)) < 0.7:
					blocked = true
					break
			if blocked:
				continue
			var side := (focus - c).cross(Vector3.UP).normalized()
			var cost := 0
			for tgt: Vector3 in [focus + side * 1.0, focus - side * 1.0, focus + Vector3(0, 0.9, 0)]:
				cost += 1 if shut.call(tgt) else 0
			q.transform = Transform3D(Basis(), c)
			cost += 2 if not space.intersect_shape(q, 1).is_empty() else 0
			if cost < best_cost:
				best_cost = cost
				best_c = c
			if cost == 0:
				return c
	return best_c


## The hero's own third-person lens, snapped (no blend): he faces `yaw` (RigActor.face_yaw) and the lens is behind him.
func _own_lens(hero: Node3D, hpc: Object, yaw: float, pitch := -0.2, look_off := 0.0) -> void:
	hpc.set("camera_override", false)
	hpc.call(&"set_view", &"tp")
	hero.set("face_yaw", yaw)
	hero.rotation.y = yaw
	hpc.set("cam_yaw", yaw + PI + look_off)        # look_off: the lens a little round him, so he does not hide the foe
	hpc.set("cam_pitch", pitch)
	await _frames(2)
	hpc.call(&"_reset_tp_blend")
	hpc.call(&"update_camera", 0.0)


## His own lens, standing `dist` m off `target` and facing it, on the first of 16 bearings where his feet are clear
## floor (not stone, not a pressure plate) and the lens sees `target` past him (no voxel on the line, the hero not on
## it). True when such a bearing was found; he stays there.
## `off_shield`: the target must show on his sword side of the picture (his right, clear of the shield on his left arm).
func _see_from(w: Node, hero: Node3D, hpc: Object, target: Vector3, dist: float, pitch := -0.25, look_off := 0.4, pref := Vector3.ZERO, off_shield := false) -> bool:
	var vb: DungeonBuilder = w.get("builder")
	var cfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	var vf: Node = w.get("vault_fight")
	var plates: Array[Vector2] = vf.call(&"trap_points", cfg) if vf != null else ([] as Array[Vector2])
	var vox := func(p: Vector3) -> Vector3: return p / cfg.voxel_scale - cfg.voxel_offset
	var solid := func(p: Vector3) -> bool:
		var v: Vector3 = vox.call(p)
		return vb.solid(floori(v.x), floori(v.y), floori(v.z))
	var line_clear := func(a: Vector3, b: Vector3) -> bool:
		var n := maxi(2, int(ceil(a.distance_to(b) / cfg.voxel_scale)))
		for i in range(1, n - 3):              # (the last few voxels are the target's own floor)
			if solid.call(a.lerp(b, float(i) / float(n))):
				return false
		return true
	var base := pref - target
	base.y = 0.0
	var a0 := atan2(base.x, base.z) if base.length() > 0.1 else 0.0
	for k in 16:
		var ang := a0 + float((k + 1) / 2) * (TAU / 16.0) * (1.0 if k % 2 == 0 else -1.0)
		var dir := Vector3(sin(ang), 0.0, cos(ang))
		var feet := target + dir * dist
		feet.y = target.y
		if solid.call(feet + Vector3(0, 0.1, 0)) or solid.call(feet + Vector3(0, 1.0, 0)) or not solid.call(feet - Vector3(0, 0.08, 0)):
			continue
		var fv: Vector3 = vox.call(feet)
		var on_plate := false
		for pl: Vector2 in plates:
			on_plate = on_plate or Vector2(fv.x, fv.z).distance_to(pl) < 32.0
		if on_plate:
			continue
		hero.global_position = feet + Vector3(0, 0.05, 0)
		w.call("notify_body_teleported", hero, hero.global_position)
		for off: float in [look_off, -look_off, look_off * 1.5, -look_off * 1.5]:
			await _own_lens(hero, hpc, atan2(-dir.x, -dir.z), pitch, off)
			await _frames(2)
			var cam: Camera3D = hpc.get("cam")
			var lens := cam.global_position
			if lens.distance_to(feet) < 1.5:
				continue                       # (pulled into his own view)
			var aim := target + Vector3(0, 0.3, 0)
			if not bool(line_clear.call(lens, aim)):
				continue
			# the hero not across it: the line passes at least 0.45 m from his body's axis
			var d := aim - lens
			var t := clampf((feet - lens).dot(d) / d.length_squared(), 0.0, 1.0)
			var close := lens + d * t
			if Vector2(close.x - feet.x, close.z - feet.z).length() < 0.45 and close.y < feet.y + 1.9:
				continue
			if off_shield:
				var vw := float(cam.get_viewport().get_visible_rect().size.x)
				var tx := cam.unproject_position(aim).x
				var hx := cam.unproject_position(feet + Vector3(0, 1.1, 0)).x
				if tx < hx + 0.12 * vw:
					continue                   # (behind him or on his shield side)
			print("scenes_lane: SEE_FROM %s from %s (%.1f m), lens %s" % [str(target.snapped(Vector3.ONE * 0.01)), str(feet.snapped(Vector3.ONE * 0.01)), dist, str(lens.snapped(Vector3.ONE * 0.01))])
			return true
	print("scenes_lane: SEE_FROM no bearing sees %s from %.1f m" % [str(target.snapped(Vector3.ONE * 0.01)), dist])
	return false


## Walks the hero toward `goal` by the move action, the camera turned toward it (the movement is camera-relative), until
## within `near` m, `give_up` s pass, or a foe comes within 2.2 m (then it fights: faces the foe, the attack action).
## Saves a frame every PLAY_EVERY_S on the run clock. Returns the distance left.
var _play_t0 := 0
var _play_next := 0.0
var _play_n := 0
var _play_log: Array = []

func _play_tick(tag: String) -> void:
	var t := float(Time.get_ticks_msec() - _play_t0) / 1000.0
	if t >= _play_next:
		_play_next += PLAY_EVERY_S
		_play_n += 1
		await _save("play_%02d_t%03d_%s" % [_play_n, int(t), tag])


## A walkable route over the vault's floor from `a` to `b` (world metres), as a player would pick it: a breadth-first
## search on a 0.5 m grid of floor cells with 1.8 m of headroom and a body's width clear of stone, then thinned to
## the turns. Empty when there is none.
func _vault_route(w: Node, a: Vector3, b: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var vb: DungeonBuilder = w.get("builder")
	var cfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	if vb == null or cfg == null:
		return out
	const STEP := 8
	var to_v := func(p: Vector3) -> Vector3: return p / cfg.voxel_scale - cfg.voxel_offset
	var to_w := func(v: Vector3) -> Vector3: return (v + cfg.voxel_offset) * cfg.voxel_scale
	var av: Vector3 = to_v.call(a)
	var bv: Vector3 = to_v.call(b)
	var fy0 := floori(av.y + 0.1)
	# a cell's floor: the standing height within 6 voxels of its neighbour's (a stair step), -9999 when none
	var floor_at := func(x: int, z: int, near_y: int) -> int:
		for dy: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6]:
			var fy := near_y + dy
			if not vb.solid(x, fy - 1, z) or vb.solid(x, fy, z):
				continue
			var ok := true
			for dx: int in [-4, 0, 4]:
				for dz: int in [-4, 0, 4]:
					for y: int in [fy + 1, fy + 10, fy + 20, fy + 28]:
						if vb.solid(x + dx, y, z + dz):
							ok = false
			if ok:
				return fy
		return -9999
	var start := Vector2i(roundi(av.x / STEP), roundi(av.z / STEP))
	var goal := Vector2i(roundi(bv.x / STEP), roundi(bv.z / STEP))
	var prev := {start: start}
	var fys := {start: fy0}
	var q: Array[Vector2i] = [start]
	var best_c := start
	var best_d := INF
	var qi := 0
	while qi < q.size() and qi < 40000:
		var c: Vector2i = q[qi]
		qi += 1
		var dd := Vector2(c - goal).length()
		if dd < best_d:
			best_d = dd
			best_c = c
		if c == goal:
			break
		for n: Vector2i in [c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)]:
			if prev.has(n):
				continue
			var nfy: int = floor_at.call(n.x * STEP, n.y * STEP, int(fys[c]))
			if nfy == -9999:
				continue
			fys[n] = nfy
			prev[n] = c
			q.append(n)
	var cells: Array[Vector2i] = []
	var cur := best_c
	while cur != start:
		cells.push_front(cur)
		cur = prev[cur]
	# thin to the turns
	var last_dir := Vector2i.ZERO
	for i in cells.size():
		var dir := cells[i] - (cells[i - 1] if i > 0 else start)
		if i == cells.size() - 1 or (i + 1 < cells.size() and cells[i + 1] - cells[i] != dir):
			out.append(to_w.call(Vector3(cells[i].x * STEP + 0.5, float(fys[cells[i]]), cells[i].y * STEP + 0.5)))
		last_dir = dir
	return out


func _play_walk(w: Node, hero: Node3D, hpc: Object, goal: Vector3, near: float, give_up: float, tag: String) -> float:
	# along the route's turns, then the goal itself
	var route := _vault_route(w, hero.global_position, goal)
	for i in maxi(0, route.size() - 1):
		await _play_walk_straight(w, hero, hpc, route[i], 0.45, 20.0, tag)
	return await _play_walk_straight(w, hero, hpc, goal, near, give_up, tag)


func _play_walk_straight(w: Node, hero: Node3D, hpc: Object, goal: Vector3, near: float, give_up: float, tag: String) -> float:
	var vf: Node = w.get("vault_fight")
	var best: DungeonBestiary = vf.get("bestiary") if vf != null else null
	var sl := int(w.get("local_slot"))
	var t_end := Time.get_ticks_msec() + int(give_up * 1000.0)
	var last_p := hero.global_position
	var last_check := Time.get_ticks_msec()
	var side := 1.0
	while Time.get_ticks_msec() < t_end and float(Time.get_ticks_msec() - _play_t0) / 1000.0 < PLAY_S:
		await _play_tick(tag)
		# a foe close by: fight it
		var foe := Vector3.INF
		if best != null:
			for r_v: Variant in best.get_lock_on_candidates(sl, false):
				var r: Dictionary = r_v
				if bool(r.get("valid", false)):
					var f: Vector3 = r.get("feet", r["point"])
					if f.distance_to(hero.global_position) < 2.2 and (foe == Vector3.INF or f.distance_to(hero.global_position) < foe.distance_to(hero.global_position)):
						foe = f
		var target := foe if foe != Vector3.INF else goal
		var d := target - hero.global_position
		d.y = 0.0
		if foe == Vector3.INF and d.length() < near:
			Input.action_release(&"move_forward")
			return d.length()
		hpc.set("cam_yaw", atan2(d.x, d.z) + PI)   # (as _own_lens: the lens behind him, looking where he goes)
		if foe != Vector3.INF:
			Input.action_release(&"move_forward")
			hero.set("face_yaw", atan2(d.x, d.z))
			if d.length() > 1.3:
				Input.action_press(&"move_forward")
			_play_log.append("fight")
			Input.action_press(&"attack")
			await _frames(3)
			Input.action_release(&"attack")
			await _seconds(0.35)
			continue
		Input.action_press(&"move_forward")
		await _frames(2)
		if Time.get_ticks_msec() - last_check > 2500:
			if hero.global_position.distance_to(last_p) < 0.5:
				# stuck on a post or a wall: a side step, alternating sides
				Input.action_release(&"move_forward")
				var act := &"move_right" if side > 0.0 else &"move_left"
				Input.action_press(act)
				await _seconds(0.8)
				Input.action_release(act)
				side = -side
			last_p = hero.global_position
			last_check = Time.get_ticks_msec()
	Input.action_release(&"move_forward")
	var dl := goal - hero.global_position
	dl.y = 0.0
	return dl.length()


func _vault_playthrough(w: Node) -> void:
	var hero: Node3D = w.get("vault_hero")
	var hpc: Object = w.get("vault_hero_pc")
	if hero == null or hpc == null:
		print("scenes_lane: PLAY no hero")
		return
	hpc.set("input_enabled", true)
	hpc.call(&"set_view", &"tp")
	_play_t0 = Time.get_ticks_msec()
	_play_next = 0.0
	await _save("play_stop_01_entrance")
	var hw: Node = w.get("hazards_warden")
	var stops: Array = []
	# the first fight: the nearest heap of bones (the fight mounts a little after the scene: wait for it, up to 20 s)
	var vf: Node = w.get("vault_fight")
	for _i in 200:
		if vf != null and vf.get("bestiary") != null:
			break
		await _seconds(0.1)
		vf = w.get("vault_fight")
	if vf != null and vf.get("bestiary") != null:
		var best: DungeonBestiary = vf.get("bestiary")
		var hp := Vector3.INF
		for rec: Dictionary in best.occupants:
			var c := best.cell_to_world(rec.cell as Vector3)
			if hp == Vector3.INF or c.distance_to(hero.global_position) < hp.distance_to(hero.global_position):
				hp = c
		if hp != Vector3.INF:
			stops.append(["first_fight", hp, 1.6])
	if hw != null:
		var tps: Dictionary = hw.get("_trap_positions")
		for tid: Variant in tps:
			stops.append(["trap", tps[tid] as Vector3, 0.35])
			break
	stops.append(["loot", w.call("get_reliquary_altar_position") as Vector3, 1.4])
	var al: Node = w.get("alcove_sanctuary")
	if al != null:
		stops.append(["alcove", al.call("get_station_position", "alchemy_bench") as Vector3, 2.4])
	stops.append(["seals", w.call("get_reliquary_altar_position") as Vector3, 1.6])
	for n: Node in w.find_children("*", "", true, false):
		if n is RealmTravelWaypost3D:
			stops.append(["way_out", (n as Node3D).global_position, 1.6])
			break
	var si := 1
	for st: Array in stops:
		var left := await _play_walk(w, hero, hpc, st[1] as Vector3, float(st[2]), 120.0, String(st[0]))
		si += 1
		print("scenes_lane: PLAY stop %s reached=%s (%.1f m left) t=%.0f s" % [st[0], left < float(st[2]) + 0.3, left, float(Time.get_ticks_msec() - _play_t0) / 1000.0])
		match String(st[0]):
			"first_fight":
				await _play_walk(w, hero, hpc, hero.global_position, 0.1, 40.0, "fight")
				await _save("play_stop_%02d_first_fight" % si)
			"trap":
				await _seconds(0.6)
				await _save("play_stop_%02d_trap_caption" % si)
				await _seconds(3.0)            # (the hurt line follows the trap's own sound caption)
				await _save("play_stop_%02d_trap_caption_b" % si)
			"loot":
				await _key(&"interact")
				await _seconds(1.0)
				await _save("play_stop_%02d_loot" % si)
				w.call("action_close_reliquary")
			"alcove":
				await _key(&"interact")
				await _seconds(1.0)
				await _save("play_stop_%02d_alcove" % si)
				w.call("action_close_alchemy_alcove")
			"seals":
				await _seconds(0.5)
				await _save("play_stop_%02d_seals" % si)
				# the first seal, set as the panel sets it: the bones wake, and he fights where he stands
				var rbr: Node = w.get("reliquary_bridge")
				if rbr != null and vf != null:
					rbr.call("action_inspect_rune_obelisk", 0)
					rbr.call("action_turn_rune_ring", 0, 0, 1)
					rbr.call("action_align_rune_obelisk", 0)
					rbr.call("close_panel") if rbr.has_method(&"close_panel") else w.call("action_close_reliquary")
					await _seconds(1.6)
					await _save("play_stop_%02d_bones_stir" % si)
					var foes: DungeonBestiary = vf.get("bestiary")
					for round in 6:
						var near_f := Vector3.INF
						for r_v: Variant in foes.get_lock_on_candidates(int(w.get("local_slot")), false):
							var fp: Vector3 = (r_v as Dictionary).get("feet", (r_v as Dictionary).get("point", Vector3.INF))
							if bool((r_v as Dictionary).get("valid", false)) and (near_f == Vector3.INF or fp.distance_to(hero.global_position) < near_f.distance_to(hero.global_position)):
								near_f = fp
						if near_f == Vector3.INF:
							break
						await _play_walk(w, hero, hpc, near_f, 0.4, 9.0, "fight")
						await _save("play_stop_%02d_fight_%d" % [si, round])
					print("scenes_lane: PLAY fight %d swings, state %s, hero hp %s" % [_play_log.size(), str(vf.call("state")), str(hero.get("vitals").get("hp"))])
			"way_out":
				await _save("play_stop_%02d_way_out" % si)
	# the rest of the ten minutes at a player's pace: wander the hall between the stops, frames every 25 s
	var k := 0
	while float(Time.get_ticks_msec() - _play_t0) / 1000.0 < PLAY_S and not stops.is_empty():
		var st2: Array = stops[k % stops.size()]
		await _play_walk(w, hero, hpc, st2[1] as Vector3, 2.0, 60.0, "walk")
		k += 1
	print("scenes_lane: PLAY done %d frames, %d fight swings, %.0f s" % [_play_n, _play_log.size(), float(Time.get_ticks_msec() - _play_t0) / 1000.0])


func _vault_cut_ab(w: Node) -> void:
	w.call("mount_vault_fight", true)
	await _frames(4)
	var hero: Node3D = w.get("vault_hero")
	var hpc: Object = w.get("vault_hero_pc")
	var vf: Node = w.get("vault_fight")
	var vb: DungeonBuilder = w.get("builder")
	var vcfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	if hero == null or hpc == null or vf == null or vb == null:
		print("scenes_lane: CUT_AB no hero, controller or fight")
		return
	hpc.set("input_enabled", false)
	await _own_lens(hero, hpc, float(hero.get("face_yaw")))
	await _frames(3)
	var view: InteriorView = hpc.get("interior")
	print("scenes_lane: CUT_AB view on the controller: %s" % str(view != null))
	if view == null:
		return
	var best: DungeonBestiary = vf.get("bestiary")
	var solid_at := func(p: Vector3) -> bool:
		var v := p / vcfg.voxel_scale - vcfg.voxel_offset
		return vb.solid(floori(v.x), floori(v.y), floori(v.z))
	# Fraction along a->b of the first solid voxel (every voxel along the line), -1 when the line is clear.
	var first_solid := func(a: Vector3, b: Vector3) -> float:
		var n := maxi(2, int(ceil(a.distance_to(b) / vcfg.voxel_scale)))
		for i in range(1, n):
			if solid_at.call(a.lerp(b, float(i) / float(n))):
				return float(i) / float(n)
		return -1.0
	# Candidates on the hall's floor: a post (a thin solid, clear a metre either side) between where his lens would be
	# and his chest. The lens itself is then read off the controller, and the line checked again from it.
	var reach: Dictionary = vf.get("_reach")
	var cands: Array = []
	for p_v: Variant in reach.keys():
		var p: Vector3i = p_v
		if p.x % 8 != 0 or p.z % 8 != 0:
			continue
		var feet := best.cell_to_world(Vector3(p))
		var chest := feet + Vector3(0, 1.2, 0)
		for k in 16:
			var yaw := TAU * float(k) / 16.0
			var back := -Vector3(sin(yaw), 0.0, cos(yaw))
			var right := back.cross(Vector3.UP).normalized()
			# (the lens rides about 2 m over his feet, 3.2 m back, a shoulder to one side: try both shoulders and none)
			for lat: float in [0.0, 0.7, -0.7]:
				var guess := feet + Vector3(0, 2.0, 0) + back * 3.2 + right * lat
				if solid_at.call(guess):
					continue
				var f: float = first_solid.call(guess, chest)
				if f < 0.2 or f > 0.8:
					continue
				var side := (chest - guess).cross(Vector3.UP).normalized()
				if float(first_solid.call(guess + side * 0.9, chest + side * 0.9)) >= 0.0 or float(first_solid.call(guess - side * 0.9, chest - side * 0.9)) >= 0.0:
					continue
				cands.append([feet, yaw, absf(f - 0.5)])
				break
	cands.sort_custom(func(x: Array, y: Array) -> bool: return float(x[2]) < float(y[2]))
	if _spots_file != "":
		await _vault_spots_census(w, hero, hpc, view, first_solid)
		return
	print("scenes_lane: CUT_AB %d candidate spots with a post between lens and hero" % cands.size())
	var found := false
	var tries := 0
	var pulled_in := 0                              # the lens in his own view (a post or wall close behind him)
	for c: Array in cands.slice(0, 240):
		hero.global_position = (c[0] as Vector3) + Vector3(0, 0.05, 0)
		w.call("notify_body_teleported", hero, hero.global_position)
		await _own_lens(hero, hpc, float(c[1]))
		await _frames(2)
		var cam: Camera3D = hpc.get("cam")
		var lens := cam.global_position
		var chest := hero.global_position + Vector3(0, 1.2, 0)
		var f: float = first_solid.call(lens, chest)
		if tries < 8:
			print("scenes_lane: CUT_AB try hero %s yaw %.2f lens %s (%.2f m from the chest) first solid at %.2f, lens in stone %s, cut %.2f, view %s" % [
				str(hero.global_position.snapped(Vector3.ONE * 0.01)), float(c[1]), str(lens.snapped(Vector3.ONE * 0.01)), lens.distance_to(chest), f,
				str(solid_at.call(lens)), view.cut, String(hpc.get("view"))])
		tries += 1
		if lens.distance_to(chest) < 1.0:
			pulled_in += 1
			print("scenes_lane: CUT_AB pulled hero %s face_yaw %.3f cam_yaw %.3f lens %s" % [str(hero.global_position.snapped(Vector3.ONE * 0.01)), float(c[1]), float(c[1]) + PI, str(lens.snapped(Vector3.ONE * 0.01))])
		if f > 0.15 and f < 0.85 and lens.distance_to(chest) > 2.0 and not bool(solid_at.call(lens)) and view.cut > 0.99:
			found = true
			print("scenes_lane: CUT_AB hero %s yaw %.3f lens %s (%.2f m), a post %.2f of the way to his chest" % [
				str(hero.global_position.snapped(Vector3.ONE * 0.01)), float(c[1]), str(lens.snapped(Vector3.ONE * 0.01)), lens.distance_to(chest), f])
			break
	print("scenes_lane: CUT_AB %d spots tried, %d with the lens pulled into his own view" % [tries, pulled_in])
	var held := InteriorView.new()                  # never followed: its cut stays 0
	var forced: InteriorView = null
	if not found:
		# His own lens never stood behind a post (it pulls into his own view, or goes round): the shader is shown on
		# a hand-placed lens behind a post, as round eight's fight lens stood, with a view whose cut is forced to 1.
		print("scenes_lane: CUT_AB no spot where his own lens stands behind a post; a hand-placed lens instead")
		for c: Array in cands:
			var feet: Vector3 = c[0]
			var yaw := float(c[1])
			var back := -Vector3(sin(yaw), 0.0, cos(yaw))
			var chest := feet + Vector3(0, 1.2, 0)
			for lat: float in [0.0, 0.7, -0.7]:
				var at := feet + Vector3(0, 2.0, 0) + back * 3.2 + back.cross(Vector3.UP).normalized() * lat
				var f: float = first_solid.call(at, chest)
				if bool(solid_at.call(at)) or f < 0.2 or f > 0.8:
					continue
				hero.global_position = feet + Vector3(0, 0.05, 0)
				w.call("notify_body_teleported", hero, hero.global_position)
				await _own_lens(hero, hpc, yaw)
				hpc.set("camera_override", true)
				var cm: Camera3D = hpc.get("cam")
				cm.global_position = at
				cm.look_at(chest, Vector3.UP)
				found = true
				print("scenes_lane: CUT_AB hand lens %s, hero %s, a post %.2f of the way to his chest" % [str(at.snapped(Vector3.ONE * 0.01)), str(feet.snapped(Vector3.ONE * 0.01)), f])
				break
			if found:
				break
		if not found:
			return
		forced = InteriorView.new()
		forced.cut = 1.0
		forced.material().set_shader_parameter(&"hero", hero.global_position)
		forced.material().set_shader_parameter(&"foe", hero.global_position + Vector3(0, 1, 0))
	w.call("use_interior_view", held)
	await _frames(3)
	var mv: ShaderMaterial = w.get("_mat_voxel")
	print("scenes_lane: CUT_AB cut held off: canopy_cut %s" % str(mv.get_shader_parameter(&"canopy_cut")))
	await _save("vault_cut_01_post_cut_held_off")
	w.call("use_interior_view", forced)
	await _frames(3)
	print("scenes_lane: CUT_AB cut on: view.cut %.2f canopy_cut %s" % [view.cut, str(mv.get_shader_parameter(&"canopy_cut"))])
	await _save("vault_cut_02_post_cut_on")
	w.call("use_interior_view", null)
	# The view off: the same lens held by hand (the controller then says `follow(off)`), the vault's materials as now,
	# then as before (the glow surfaces back on voxel_glow.gdshader), then as now again.
	var cam2: Camera3D = hpc.get("cam")
	var keep := cam2.global_transform
	hpc.set("camera_override", true)
	w.call("use_interior_view", null)
	hpc.call(&"enter_interior", null)              # no view at all (the controller's own word, as on the way out)
	await _frames(3)
	cam2.global_transform = keep
	await _frames(3)
	print("scenes_lane: CUT_AB view off: view.cut %.2f canopy_cut %s" % [view.cut, str(mv.get_shader_parameter(&"canopy_cut"))])
	var mg: ShaderMaterial = w.get("_mat_glow")
	var now_sh := mg.shader
	await _frames(1)
	await _save("vault_cut_03_off_now_a")
	mg.shader = load("res://shaders/voxel_glow.gdshader")
	await _frames(1)
	await _save("vault_cut_04_off_before")
	mg.shader = now_sh
	await _frames(1)
	await _save("vault_cut_05_off_now_b")
	hpc.call(&"enter_interior", view)
	hpc.set("camera_override", false)


func _vault_fight_frames(w: Node) -> void:
	var t0 := Time.get_ticks_msec()
	var summ: Dictionary = w.call("mount_vault_fight", true)
	print("scenes_lane: VAULT_FIGHT mount ms=%d %s" % [Time.get_ticks_msec() - t0, str(summ).left(400)])
	var vf: Node = w.get("vault_fight")
	var hero: Node3D = w.get("vault_hero")
	var hpc: Object = w.get("vault_hero_pc")
	if vf == null or hero == null or hpc == null:
		print("scenes_lane: VAULT_FIGHT not mounted")
		return
	hpc.set("input_enabled", false)
	var best: DungeonBestiary = vf.get("bestiary")
	# The travel post at the stair head, seen from where the player comes down (the hero's spawn).
	var cam0: Camera3D = hpc.get("cam")
	for n: Node in w.find_children("*", "", true, false):
		if n is RealmTravelWaypost3D:
			var pp := (n as Node3D).global_position
			hpc.call(&"set_view", &"tp")
			hpc.set("camera_override", true)
			hero.visible = false
			cam0.global_position = hero.global_position + Vector3(0, 1.7, 0)
			cam0.look_at(pp + Vector3(0, 1.3, 0), Vector3.UP)
			print("scenes_lane: VAULT_POST at %s, %.1f m from the spawn" % [str(pp), pp.distance_to(hero.global_position)])
			await _frames(10)
			await _save("vault_post_stair_head")
			hero.visible = true
			hpc.set("camera_override", false)
			break
	var ap: Vector3 = w.call("get_reliquary_altar_position")
	var sp: Dictionary = w.call("dungeon_safe_spawn", ap + Vector3(1.0, 0.4, 0.9))
	if bool(sp.get("ok", false)):
		hero.global_position = sp["position"]
		w.call("notify_body_teleported", hero, hero.global_position)
	var mid := Vector3.ZERO
	for rec: Dictionary in best.occupants:
		mid += best.cell_to_world(rec.cell as Vector3)
		print("scenes_lane: VAULT_FIGHT bones %s at %s, %.1f m from the hero" % [String(rec.id), str(best.cell_to_world(rec.cell as Vector3)),
			best.cell_to_world(rec.cell as Vector3).distance_to(hero.global_position)])
	mid /= maxf(1.0, float(best.occupants.size()))
	var cam: Camera3D = hpc.get("cam")
	hpc.call(&"set_view", &"tp")
	hpc.set("camera_override", true)
	var space := (hero as Node3D).get_world_3d().direct_space_state
	var hex: Array[RID] = []
	if hero is CollisionObject3D:
		hex.append((hero as CollisionObject3D).get_rid())
	# The bones before the seal as a player meets them: standing 3 m off one heap, at eye height, nothing between
	# (the heap nearest the hero that has such a spot; the hero is out of the picture, this is his view).
	var heap_cam := Vector3.INF
	var heaps: Array = []
	for rec: Dictionary in best.occupants:
		heaps.append(best.cell_to_world(rec.cell as Vector3))
	heaps.sort_custom(func(x: Vector3, y: Vector3) -> bool: return x.distance_to(hero.global_position) < y.distance_to(hero.global_position))
	for hp: Vector3 in heaps:
		heap_cam = _clear_lens(space, hp + Vector3(0, 0.3, 0), hp + Vector3(0, 0.05, 0), hero.global_position - hp, 3.0, 1.35, hex)
		if heap_cam.is_finite():
			mid = hp
			break
	var heap_seen := {}
	var from_hero := func() -> void:
		if not _hand_lens and heap_seen.get("ok", false):
			hero.global_position = heap_seen.feet
			w.call("notify_body_teleported", hero, hero.global_position)
			await _own_lens(hero, hpc, float(heap_seen.yaw), -0.25, float(heap_seen.off))
			return
		if not _hand_lens:
			# Round ten: from where a heap is seen (no stone on the line from his lens, he not across it).
			for hp2: Vector3 in heaps:
				if await _see_from(w, hero, hpc, hp2, 2.2, -0.3, 0.4, hero.global_position, true):
					mid = hp2
					heap_seen = {"ok": true, "feet": hero.global_position, "yaw": float(hero.get("face_yaw")),
						"off": wrapf(float(hpc.get("cam_yaw")) - float(hero.get("face_yaw")) - PI, -PI, PI)}
					return
			# His own lens at fight distance: he stands 2 m off the heap on the clear bearing, facing it.
			var away := (heap_cam - mid) if heap_cam.is_finite() else (hero.global_position - mid)
			away.y = 0.0
			away = away.normalized() if away.length() > 0.01 else Vector3.BACK
			# (off the pressure plates: a plate under him springs its trap and writes to the strip)
			var cfg0: DungeonSceneConfig = w.call("_ensure_scene_config")
			var plates0: Array[Vector2] = vf.call(&"trap_points", cfg0)
			for turn_i in 16:
				var at0: Vector3 = (mid + away * 2.0) / cfg0.voxel_scale - cfg0.voxel_offset
				var clear := true
				for pl0: Vector2 in plates0:
					clear = clear and Vector2(at0.x, at0.z).distance_to(pl0) >= 32.0
				if clear:
					break
				away = away.rotated(Vector3.UP, 0.4 * (1.0 if turn_i % 2 == 0 else -1.0) * float(turn_i + 1))
			hero.global_position = mid + away * 2.0 + Vector3(0, 0.05, 0)
			w.call("notify_body_teleported", hero, hero.global_position)
			await _own_lens(hero, hpc, atan2(-away.x, -away.z), -0.3, 0.45)
			return
		if heap_cam.is_finite():
			cam.global_position = heap_cam
		else:
			cam.global_position = mid + (hero.global_position - mid).normalized() * 3.0 + Vector3(0, 1.6, 0)
		cam.look_at(mid + Vector3(0, 0.2, 0), Vector3.UP)
	hero.visible = _hand_lens == false
	print("scenes_lane: VAULT_FIGHT heap view at %s, %.1f m from the heap" % [str(heap_cam), heap_cam.distance_to(mid) if heap_cam.is_finite() else -1.0])
	await from_hero.call()
	await _frames(12)
	await _save("vault_fight_01_bones")
	var rb: Object = w.get("reliquary_bridge")
	rb.call("action_inspect_rune_obelisk", 0)
	rb.call("action_turn_rune_ring", 0, 0, 1)
	rb.call("action_align_rune_obelisk", 0)
	print("scenes_lane: VAULT_FIGHT seal %s state %s" % [str(rb.call("get_puzzle_progress").get("locks_engaged")), str(vf.call("state"))])
	await _seconds(0.5)
	await from_hero.call()
	await _save("vault_fight_02_stirring")
	await _seconds(0.9)
	await _save("vault_fight_03_rising")
	hero.visible = true
	await _seconds(1.6)
	await from_hero.call()
	await _save("vault_fight_04_opening")
	print("scenes_lane: VAULT_FIGHT after %s hero_hp=%s" % [str(vf.call("state")), str(hero.get("vitals").get("hp") if hero.get("vitals") != null else "?")])
	# The fight, as a player has it: the hero walks up to the nearest skeleton and strikes (ActionFSM.begin_attack:
	# the real strike path, RigActor.strike_host -> DungeonFight). Frames: the first blow landing, a skeleton falling
	# apart, its one reassembly, the last one down, then the next seal set.
	var fight: DungeonFight = vf.get("fight")
	var sl := int(w.get("local_slot"))
	var shots := {}
	# The lens on a blow: side-on to the line from the hero to the foe, 3.2 m off their middle, with room around
	# it (no post or table between, the lens not against stone), so blade and skeleton both read.
	# Props with no collider (braziers, stands) stand in the lens's way as the figures do.
	# The vault's voxels themselves (timber posts and beams carry no collider): a line through any solid voxel is shut.
	var vb: DungeonBuilder = w.get("builder")
	var vcfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	var vox_hit := func(a: Vector3, b2: Vector3) -> bool:
		if vb == null or vcfg == null:
			return false
		var va := a / vcfg.voxel_scale - vcfg.voxel_offset
		var vbb := b2 / vcfg.voxel_scale - vcfg.voxel_offset
		var n := int(ceil(va.distance_to(vbb) / 2.0))
		for i in range(1, n):
			var q := va.lerp(vbb, float(i) / float(n))
			if vb.solid(floori(q.x), floori(q.y), floori(q.z)):
				return true
		return false
	var props: Array = []
	for f: Vector2 in vf.call(&"_fire_points", w.call("_ensure_scene_config")):
		props.append(best.cell_to_world(Vector3(f.x, 0.0, f.y)))
	var lens := func(foe_at: Vector3) -> void:
		var d := foe_at - hero.global_position
		d.y = 0.0
		d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
		if not _hand_lens:
			await _own_lens(hero, hpc, atan2(d.x, d.z), -0.2, 0.45)
			return
		var middle := foe_at.lerp(hero.global_position, 0.5) + Vector3(0, 1.0, 0)
		var others: Array = props.duplicate()
		for rec: Dictionary in best.occupants:
			var o_at: Vector3 = rec.get("drawn_at", best.cell_to_world(rec.cell as Vector3))
			if bool(rec.alive) and o_at.distance_to(foe_at) > 0.5:
				others.append(o_at)
		var c: Vector3 = _clear_lens(space, middle, foe_at + Vector3(0, 0.9, 0), d.cross(Vector3.UP), 3.2, 0.7, hex, others, vox_hit)
		if not c.is_finite():
			c = _clear_lens(space, middle, foe_at + Vector3(0, 0.9, 0), -d.cross(Vector3.UP), 3.2, 0.7, hex, others, vox_hit)
		if not c.is_finite():
			c = _clear_lens(space, middle, foe_at + Vector3(0, 0.9, 0), -d, 2.6, 0.9, hex, others, vox_hit)
		if not c.is_finite():
			c = hero.global_position + Vector3(0, 2.4, 0) - d * 2.2
		cam.global_position = c
		cam.look_at(middle, Vector3.UP)
	# The hero meets them on open floor: of the hall's standing cells near the heaps, the one with the most floor
	# around it (the walkable cells reach furthest in all sixteen directions), off the pressure plates.
	var reach: Dictionary = vf.get("_reach")
	var plates: Array[Vector2] = vf.call(&"trap_points", w.call("_ensure_scene_config"))
	var heap_cells: Array = summ.get("heaps", [])
	var hc := Vector2.ZERO
	for c_v: Variant in heap_cells:
		hc += Vector2((c_v as Vector3i).x, (c_v as Vector3i).z)
	hc /= maxf(1.0, float(heap_cells.size()))
	var open_at := Vector3.INF
	var best_open := -1
	var best_cell := Vector3i.ZERO
	for p_v: Variant in reach.keys():
		var p: Vector3i = p_v
		if p.x % 4 != 0 or p.z % 4 != 0 or Vector2(p.x, p.z).distance_to(hc) > 200.0:
			continue
		var by_plate := false
		for t: Vector2 in plates:
			by_plate = by_plate or Vector2(p.x, p.z).distance_to(t) < 32.0
		if by_plate:
			continue
		var open := 0
		for r in range(4, 72, 4):
			var all_in := true
			for k in 16:
				var ang := TAU * float(k) / 16.0
				if not reach.has(Vector3i(p.x + roundi(cos(ang) * r), p.y, p.z + roundi(sin(ang) * r))):
					all_in = false
					break
			if not all_in:
				break
			open = r
		if open > best_open:
			best_open = open
			best_cell = p
	if best_open > 0:
		open_at = best.cell_to_world(Vector3(best_cell))
	print("scenes_lane: VAULT_FIGHT open floor %s, %.1f m of floor all round" % [str(open_at), float(best_open) / 16.0])
	if open_at.is_finite():
		hero.global_position = open_at + Vector3(0, 0.05, 0)
		w.call("notify_body_teleported", hero, hero.global_position)
	var waited := 0.0
	var t_end := Time.get_ticks_msec() + 95000
	var fell_at: Dictionary = {}
	while Time.get_ticks_msec() < t_end:
		var row: Dictionary = {}
		var bd := INF
		for r_v: Variant in best.get_lock_on_candidates(sl, false):
			var r: Dictionary = r_v
			if bool(r.get("valid", false)):
				var f: Vector3 = r.get("feet", r["point"])
				var dd := f.distance_to(hero.global_position)
				if dd < bd:
					bd = dd
					row = r
		var alive := 0
		for rec: Dictionary in best.occupants:
			if bool(rec.alive):
				alive += 1
			if bool(rec.alive) and fell_at.has(String(rec.id)) and not shots.has("reassembled"):
				shots["reassembled"] = true
				var ra: Vector3 = rec.get("drawn_at", best.cell_to_world(rec.cell as Vector3))
				if _hand_lens or not await _see_from(w, hero, hpc, ra, 1.8, -0.15, 0.4, hero.global_position):
					await lens.call(ra)
				await _seconds(0.3)
				await _save("vault_fight_07_reassembled")
			elif not fell_at.has(String(rec.id)) and not bool(rec.alive):
				fell_at[String(rec.id)] = true
				if not shots.has("falling"):
					shots["falling"] = true
					await lens.call(best.cell_to_world(rec.cell as Vector3))
					await _seconds(0.45)
					await _save("vault_fight_06_falling_apart")
			if bool(rec.get("risen", false)) and bool(rec.alive) and not shots.has("reassembled"):
				shots["reassembled"] = true
				var rb2: Vector3 = rec.get("drawn_at", best.cell_to_world(rec.cell as Vector3))
				if _hand_lens or not await _see_from(w, hero, hpc, rb2, 1.8, -0.15, 0.4, hero.global_position):
					await lens.call(rb2)
				await _frames(3)
				await _save("vault_fight_07_reassembled")
		var waiting := 0                      # down, but their bones will stand again (the one reassembly)
		for rec: Dictionary in best.occupants:
			if not bool(rec.alive) and float(rec.rise_at) >= 0.0 and not bool(rec.bones_broken):
				waiting += 1
		if row.is_empty():
			if alive == 0 and waiting == 0 and fell_at.size() >= best.occupants.size():
				break
			await _seconds(0.3)
			continue
		var feet: Vector3 = row.get("feet", row["point"])
		var to := Vector3(feet.x - hero.global_position.x, 0.0, feet.z - hero.global_position.z)
		if to.length() > 1.3 and waited < 5.0:
			waited += 0.2                       # (they come to him: the hero holds the open floor)
			await _seconds(0.2)
			continue
		if to.length() > 1.3:
			hero.global_position = feet - to.normalized() * 1.1 + Vector3(0, 0.05, 0)
			w.call("notify_body_teleported", hero, hero.global_position)
		waited = 0.0
		hero.face_yaw = atan2(to.x, to.z)
		hero.rotation.y = hero.face_yaw
		hpc.set("cam_yaw", hero.face_yaw + PI)
		await lens.call(feet)
		var before_hits := int(shots.get("hits", 0))
		if hero.fsm != null and not hero.fsm.is_busy():
			hero.fsm.begin_attack(&"right")
		var t_sw := Time.get_ticks_msec() + 1400
		while Time.get_ticks_msec() < t_sw:
			await _frames(1)
			var last: Dictionary = fight.last_of(sl)
			if bool(last.get("hit", false)) and not shots.has("blow"):
				shots["blow"] = true
				await _save("vault_fight_05_blow_lands")
				print("scenes_lane: VAULT_FIGHT blow %s" % str(last).left(300))
			if hero.fsm == null or not hero.fsm.is_busy():
				break
		shots["hits"] = before_hits + 1
		await _frames(2)
	var stv: Dictionary = vf.call("state")
	print("scenes_lane: VAULT_FIGHT end %s swings=%d" % [str(stv), int(shots.get("hits", 0))])
	var last_at := hero.global_position + Vector3(sin(hero.face_yaw), 0, cos(hero.face_yaw)) * 1.2
	await lens.call(last_at)
	await _seconds(1.2)
	await _save("vault_fight_08_last_down")
	# The seals go on: the second set at the altar, the prompt counts it.
	hero.global_position = sp.get("position", hero.global_position) if bool(sp.get("ok", false)) else hero.global_position
	w.call("notify_body_teleported", hero, hero.global_position)
	rb.call("action_balance_sluice_sequence", 0)
	if int(rb.call("get_puzzle_progress").get("locks_engaged", 0)) < 2:
		rb.call("action_ignite_brazier", 0)
		rb.call("action_align_mirror_relay", 0)
	print("scenes_lane: VAULT_FIGHT seals %s" % str(rb.call("get_puzzle_progress").get("locks_engaged")))
	var to_altar := ap - hero.global_position
	hero.face_yaw = atan2(to_altar.x, to_altar.z)
	if _hand_lens:
		cam.global_position = hero.global_position + Vector3(0, 2.2, 0) - Vector3(to_altar.x, 0, to_altar.z).normalized() * 2.4
		cam.look_at(ap + Vector3(0, 0.8, 0), Vector3.UP)
	else:
		if not await _see_from(w, hero, hpc, ap, 2.4, -0.3, 0.5, hero.global_position):
			await _own_lens(hero, hpc, atan2(to_altar.x, to_altar.z), -0.25)
	await _seconds(0.8)
	await _save("vault_fight_09_seals_continue")
	hpc.set("camera_override", false)


## Draw calls of each drawn node near the camera (hide it: its whole cost; shadow casting off: its shadow passes).
func _omni_mode(w: Node, mode: OmniLight3D.ShadowMode) -> int:
	var n := 0
	for o: Node in w.find_children("*", "OmniLight3D", true, false):
		(o as OmniLight3D).omni_shadow_mode = mode
		if (o as OmniLight3D).shadow_enabled:
			n += 1
	return n


func _dual_paraboloid_ab(w: Node, turn: Callable, hpc: Object, yaw: float) -> void:
	for pass_i in 2:
		var mode := OmniLight3D.SHADOW_CUBE if pass_i == 0 else OmniLight3D.SHADOW_DUAL_PARABOLOID
		var tag := "cube" if pass_i == 0 else "dual_paraboloid"
		_omni_mode(w, mode)
		if hpc != null:
			hpc.set("cam_yaw", yaw)
		await _seconds(0.6)
		print("scenes_lane: DP_AB %s shadowed_omnis=%d" % [tag, _omni_mode(w, mode)])
		await _save("dp_ab_%s" % tag)
		var omnis := w.find_children("*", "OmniLight3D", true, false)
		await _perf("dungeon DP_AB %s: hall by the altar, turning a full circle" % tag,
				func(u: float) -> void:
					for o: Node in omnis:
						(o as OmniLight3D).omni_shadow_mode = mode
					turn.call(u), _perf_s)
	_omni_mode(w, OmniLight3D.SHADOW_CUBE)


func _node_costs(w: Node, tag: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var cam := root.get_viewport().get_camera_3d()
	await _frames(6)
	var base := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var rows: Array = []
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g.global_position.distance_to(cam.global_position) > 40.0:
			continue
		g.visible = false
		await _frames(2)
		var c1 := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		g.visible = true
		var sh := 0
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and base - c1 > 1:
			var cs := g.cast_shadow
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			await _frames(2)
			sh = base - int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			g.cast_shadow = cs
		if base - c1 >= 3:
			var surf := 0
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
				surf = (g as MeshInstance3D).mesh.get_surface_count()
			rows.append([base - c1, sh, str(w.get_path_to(g)), g.get_class(), surf, snappedf(g.global_position.distance_to(cam.global_position), 0.1)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	print("scenes_lane: NODECOST %s base=%d" % [tag, base])
	for v: Node in root.find_children("*", "SubViewport", true, false):
		var rid := (v as SubViewport).get_viewport_rid()
		print("scenes_lane: SUBVIEWPORT %s %s update=%d draws=%d shadow_draws=%d" % [tag, root.get_path_to(v), (v as SubViewport).render_target_update_mode,
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	for r: Array in rows.slice(0, 60):
		print("scenes_lane: NODECOST %s %d (shadow %d) %s %s surf=%d d=%.1f" % [tag, r[0], r[1], r[2], r[3], r[4], r[5]])
	await _frames(4)


func _breakdown(w: Node, tag: String) -> void:
	var bd: Dictionary = await _BreakdownT.measure(self, w, w, 3)
	print("scenes_lane: BREAKDOWN %s %s" % [tag, bd["text"]])
	var base := int(bd["total"])
	for l: Node in root.find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if not li.shadow_enabled or not li.is_visible_in_tree():
			continue
		li.shadow_enabled = false
		await _frames(4)
		var c := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		li.shadow_enabled = true
		print("scenes_lane: SHADOW %s %s %s saves %d" % [tag, li.get_class(), w.get_path_to(li), base - c])
	await _frames(4)


## The probe's poses (tests/overhaul_checks/perf_probe.gd): eye 1.6 m above the hero, looking 10 m out at 1.4 m.
func _heading_profile(w: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vp_rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	var pa: Node3D = w.get("player_actor")
	var focus := pa.global_position
	var cam := Camera3D.new()
	cam.name = "HeadingProfileCamera"
	cam.fov = 70.0
	root.add_child(cam)
	cam.make_current()
	var poses: Array = []
	for k in 8:
		var yaw := TAU * float(k) / 8.0
		poses.append({name = "heading_%d" % (k * 45), pos = focus + Vector3(0, 1.6, 0), look = focus + Vector3(sin(yaw) * 10.0, 1.4, cos(yaw) * 10.0)})
	poses.append({name = "overhead", pos = focus + Vector3(0, 40, -40), look = focus})
	var worst: Array = []
	for rep in 2:   # the first pass compiles pipelines; the second is the one that counts
		for p: Dictionary in poses:
			cam.global_position = p.pos
			cam.look_at(p.look, Vector3.UP)
			var ft: Array = []
			var cpu: Array = []
			var gpu: Array = []
			var prc: Array = []
			var phy: Array = []
			var dcs: Array = []
			var prims: Array = []
			var last := Time.get_ticks_usec()
			for f in 120:
				await process_frame
				var now := Time.get_ticks_usec()
				ft.append((now - last) / 1000.0)
				last = now
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp_rid) + RenderingServer.get_frame_setup_time_cpu())
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp_rid))
				prc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
				phy.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
				dcs.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
				prims.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			if rep == 0:
				continue
			var row := {"pose": p.name, "frame": _stats(ft), "render_cpu": _stats(cpu), "render_gpu": _stats(gpu),
				"process": _stats(prc), "physics": _stats(phy), "draw_calls": _stats(dcs), "primitives_m": snappedf(float(_stats(prims)["p50"]) / 1e6, 0.01)}
			print("scenes_lane: HEADING ", JSON.stringify(row))
			_rows.append(row)
			worst.append([float(row["frame"]["p99"]), p])
	worst.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for wp: Array in worst.slice(0, 2):
		var p: Dictionary = wp[1]
		cam.global_position = p.pos
		cam.look_at(p.look, Vector3.UP)
		await _frames(10)
		await _save("hamlet_heading_" + String(p.name).trim_prefix("heading_"))
		await _breakdown(w, String(p.name))
		if _node_costs_on:
			await _node_costs(w, String(p.name))
	await _cpu_by_child(w, cam, poses[0])
	var f := FileAccess.open(_out.path_join("hamlet_headings.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "rows": _rows}, "  "))
	f.close()


## Where the main thread goes: each direct child of the scene (and the residents together) stopped in turn for
## 90 frames, against the same pose with everything running; the drop in frame, process and physics ms is its cost.
func _cpu_by_child(w: Node, cam: Camera3D, pose: Dictionary) -> void:
	cam.global_position = pose.pos
	cam.look_at(pose.look, Vector3.UP)
	var groups: Array = [["(all running)", []]]
	for c: Node in w.get_children():
		if c is Node and c.process_mode != Node.PROCESS_MODE_DISABLED:
			groups.append([String(c.name), [c]])
	var res: Array = []
	for n: Variant in w.get("npc_actors"):
		if n is Node:
			res.append(n)
	groups.append(["(every resident)", res])
	var base := {}
	for g: Array in groups:
		var nodes: Array = g[1]
		var keep: Array = []
		for n: Node in nodes:
			keep.append(n.process_mode)
			n.process_mode = Node.PROCESS_MODE_DISABLED
		await _frames(20)
		var fr := 0.0
		var pr := 0.0
		var ph := 0.0
		var last := Time.get_ticks_usec()
		for i in 90:
			await process_frame
			var now := Time.get_ticks_usec()
			fr += (now - last) / 1000.0
			last = now
			pr += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		for i in nodes.size():
			(nodes[i] as Node).process_mode = keep[i]
		var row := {"stopped": g[0], "frame_ms": snappedf(fr / 90.0, 0.01), "process_ms": snappedf(pr / 90.0, 0.01), "physics_ms": snappedf(ph / 90.0, 0.01)}
		if base.is_empty():
			base = row
		else:
			row["saves_frame"] = snappedf(float(base["frame_ms"]) - float(row["frame_ms"]), 0.01)
			row["saves_process"] = snappedf(float(base["process_ms"]) - float(row["process_ms"]), 0.01)
			row["saves_physics"] = snappedf(float(base["physics_ms"]) - float(row["physics_ms"]), 0.01)
		print("scenes_lane: CPU ", JSON.stringify(row))
	await _frames(20)


func _stats(a: Array) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	return {"p50": snappedf(float(s[s.size() / 2]), 0.01), "p99": snappedf(float(s[mini(s.size() - 1, int(s.size() * 0.99))]), 0.01),
		"max": snappedf(float(s[s.size() - 1]), 0.01)}


## The waypost where the hamlet's travel arrives, from 4 m in front of it, a little above eye height.
func _waypost_frame(w: Node, pc: Object) -> void:
	var wp: Variant = _launcher.call("get_realm_travel_waypost") if _launcher != null else null
	if not (wp is Node3D) or not is_instance_valid(wp):
		print("scenes_lane: WAYPOST none in the hamlet")
		return
	var post := wp as Node3D
	var cam: Camera3D = pc.get("cam")
	var keep := cam.global_transform
	pc.set("camera_override", true)
	for k in 2:
		var yaw := deg_to_rad(post.rotation_degrees.y) + PI * 0.25 + PI * float(k)
		cam.global_position = post.global_position + Vector3(sin(yaw) * 4.0, 2.2, cos(yaw) * 4.0)
		cam.look_at(post.global_position + Vector3(0, 2.0, 0), Vector3.UP)
		await _frames(8)
		await _save("hamlet_08_waypost_%d" % k)
	cam.global_transform = keep
	pc.set("camera_override", false)
	# A player at the hearth, first person: where the post's arms are against the eyes (first-look's frame 23).
	var st: Variant = w.get("hamlet_stations")
	var hero: Variant = w.get("player_actor")
	if not (st is Object and hero is Node3D):
		print("scenes_lane: HEARTH_POST no stations or hero")
	if st is Object and hero is Node3D:
		var hearth_at := Vector3.INF
		for site: Dictionary in (st as Object).call(&"pick_sites"):
			if String(site.site_id) == "hamlet_wayfarer_hearth":
				hearth_at = site.pos
		if not hearth_at.is_finite():
			print("scenes_lane: HEARTH_POST no hearth site")
		if hearth_at.is_finite():
			var me := hearth_at + (post.global_position - hearth_at).normalized() * 1.6
			(hero as Node3D).global_position = me + Vector3(0, 0.3, 0)
			pc.call(&"set_view", &"fp")
			var eye := me + Vector3(0, 1.62, 0)
			var arms := 99.0
			for n: Node in post.find_children("*", "MeshInstance3D", true, false):
				var aabb := (n as MeshInstance3D).get_aabb()
				var c := (n as MeshInstance3D).global_transform * aabb.get_center()
				if absf(c.y - eye.y) < 0.6:
					arms = minf(arms, Vector2(c.x - eye.x, c.z - eye.z).length())
			print("scenes_lane: HEARTH_POST hearth->post %.2f m, stand->post %.2f m, nearest post part at eye height %.2f m" % [
				Vector2(hearth_at.x - post.global_position.x, hearth_at.z - post.global_position.z).length(),
				Vector2(me.x - post.global_position.x, me.z - post.global_position.z).length(), arms])
			for k in 2:
				var look := hearth_at if k == 0 else post.global_position + Vector3(0, 1.6, 0)
				var to := look - eye
				pc.set("cam_yaw", atan2(-to.x, -to.z))
				pc.set("cam_pitch", clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.5, 0.5))
				await _frames(10)
				await _save("hamlet_08_hearth_fp_%s" % ("hearth" if k == 0 else "post"))


# ------------------------------------------------------------------ inn (captions)

func _inn(w: Node) -> void:
	await _seconds(12.0)
	await _save("inn_01_captions")
	# The inn's own ambient tells and barks (what the evening sends on its own, sent now so the frame shows them):
	# a tell, a gesture alone, spoken words with a stage direction inside.
	var bubble: Object = w.get("bubble")
	var ids: Array = (bubble.get("npcs") as Dictionary).keys() if bubble != null else []
	ids.sort()
	if ids.size() >= 3:
		(bubble.get("barks") as Object).emit_signal(&"tell", int(ids[0]), "stare")
		await _seconds(0.6)
		bubble.call(&"_on_bark", int(ids[1]), "*fidgets*", 1, "idle", 6.0)
		await _seconds(0.6)
		bubble.call(&"_on_bark", int(ids[2]), "Truly, truly, *hums a little tune* a fine night for it.", 1, "idle", 6.0)
		await _seconds(1.2)
	await _save("inn_02_captions_ambient")


## Combat-feel round eleven: the scenes lane's list of spots (lines "hero (x, y, z) face_yaw f"), each one stood on with the
## hero's own lens, and counted: the lens under 1 m from his chest (pulled into his own view), and why (a post: room
## past it; a wall: none).
func _vault_spots_census(w: Node, hero: Node3D, hpc: Object, view: InteriorView, first_solid: Callable) -> void:
	var f := FileAccess.open(_spots_file, FileAccess.READ)
	if f == null:
		print("scenes_lane: SPOTS cannot read %s" % _spots_file)
		return
	var re := RegEx.create_from_string("hero \\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\\) face_yaw ([-0-9.]+)")
	var spots: Array = []
	while not f.eof_reached():
		var m := re.search(f.get_line())
		if m != null:
			spots.append([Vector3(float(m.get_string(1)), float(m.get_string(2)), float(m.get_string(3))), float(m.get_string(4))])
	var pulled := 0
	var own := 0
	for sp: Array in spots:
		hero.global_position = sp[0] as Vector3
		w.call("notify_body_teleported", hero, hero.global_position)
		await _own_lens(hero, hpc, float(sp[1]))
		await _frames(2)
		var cam: Camera3D = hpc.get("cam")
		var lens := cam.global_position
		var chest := hero.global_position + Vector3(0, 1.2, 0)
		var d := lens.distance_to(chest)
		var ov := float(hpc.get("own_view_t"))
		if d < 1.0:
			pulled += 1
		if ov > 0.5:
			own += 1
		print("scenes_lane: SPOTS hero %s face_yaw %.3f lens %s %.2f m from the chest, own_view %.2f, boom %.2f, post on the line %.2f, cut %.2f" % [
			str(hero.global_position.snapped(Vector3.ONE * 0.01)), float(sp[1]), str(lens.snapped(Vector3.ONE * 0.01)), d, ov,
			float(hpc.get("cam_hit_distance")), float(first_solid.call(lens, chest)), view.cut])
	print("scenes_lane: SPOTS %d spots, %d with the lens under 1 m from his chest, %d in his own view" % [spots.size(), pulled, own])


## Combat-feel round eleven (lead: Dark Souls lock-on): the vault's bones woken and stood, then held still; locked on the
## nearest he circles it at 2.5 m and 5 m (three quarters round each, 1.5 m/s at 30 fps), then dodges to one side. A
## frame every 10th step (every 3rd in the dodge) and a line: both in frame, how far round from behind him the lens is.
func _vault_lock_orbit(w: Node) -> void:
	w.call("mount_vault_fight", true)
	await _frames(4)
	var hero: Node3D = w.get("vault_hero")
	var hpc: Object = w.get("vault_hero_pc")
	var vf: Node = w.get("vault_fight")
	if hero == null or hpc == null or vf == null:
		print("scenes_lane: ORBIT no hero, controller or fight")
		return
	hpc.set("input_enabled", false)
	var best: DungeonBestiary = vf.get("bestiary")
	best.wake_dormant(0.0)
	await _seconds(3.0)
	best.process_mode = Node.PROCESS_MODE_DISABLED
	best.hold_still = true                   # (the vault ticks the bones itself: this is what holds them)
	var lk: Object = hpc.get("lock")
	var foe_at := Vector3.INF
	for r: Dictionary in lk.call("candidates", self):
		var pt: Vector3 = r.get("point", Vector3.INF)
		if bool(r.get("valid", true)) and pt.is_finite() and (not foe_at.is_finite() or pt.distance_to(hero.global_position) < foe_at.distance_to(hero.global_position)):
			foe_at = pt
	if not foe_at.is_finite():
		print("scenes_lane: ORBIT no bones to lock on")
		return
	var space := hero.get_world_3d().direct_space_state
	var floor_at := func(p: Vector3) -> Vector3:
		var fl := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.5, 0.0), p - Vector3(0.0, 2.5, 0.0), 1, [(hero as CollisionObject3D).get_rid()]))
		return Vector3(p.x, (fl["position"] as Vector3).y + 0.05, p.z) if not fl.is_empty() else p
	var start_ang := atan2(hero.global_position.x - foe_at.x, hero.global_position.z - foe_at.z)
	var on_ring := func(ang: float, rad: float) -> Vector3:
		return floor_at.call(foe_at + Vector3(sin(ang), 0.0, cos(ang)) * rad)
	var face := func(p: Vector3) -> float: return atan2(foe_at.x - p.x, foe_at.z - p.z)
	var p0: Vector3 = on_ring.call(start_ang, 2.5)
	hero.global_position = p0
	w.call("notify_body_teleported", hero, p0)
	await _own_lens(hero, hpc, float(face.call(p0)))
	await _frames(10)
	if bool(hpc.call("is_locked")):
		hpc.call("press_lock_on")
	hpc.call("press_lock_on")
	print("scenes_lane: ORBIT vault foe at %s, locked %s on %s" % [str(foe_at.snapped(Vector3.ONE * 0.01)), str(hpc.call("is_locked")), str(lk.get("target_id"))])
	if not bool(hpc.call("is_locked")):         # why not: each candidate against the acquire rule (range, angle, sight)
		var eye: Vector3 = hpc.call(&"_lock_eye")
		var syaw := float(hpc.get("cam_yaw")) + float(hpc.get("_int_walk_off"))
		var fwd := Vector3(-sin(syaw), 0.0, -cos(syaw))
		for r: Dictionary in lk.call("candidates", self):
			var pt: Vector3 = r.get("point", Vector3.INF)
			var q := PhysicsRayQueryParameters3D.create(eye, pt, 1, hpc.call(&"_sight_exclude"))
			var hit := space.intersect_ray(q)
			print("scenes_lane: ORBIT why %s valid %s dist %.2f angle %.1f sight %s (hit %s at %s) walk_off %.2f" % [str(r.get("id")), str(r.get("valid")),
				Vector2(pt.x - hero.global_position.x, pt.z - hero.global_position.z).length(), LockOnTargeter.side_angle_deg(hero.global_position, fwd, pt),
				str(hit.is_empty()), str(hit.get("collider")), str((hit.get("position", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.01)), float(hpc.get("_int_walk_off"))])
	var plan: Array = []
	for rad: float in [2.5, 5.0]:
		var steps := int(TAU * 0.75 * rad / 0.05)
		for i in steps:
			plan.append([start_ang + TAU * 0.75 * float(i) / float(steps), rad])
	var dodge_at := plan.size()
	for i in 45:
		plan.append(null)
	Engine.max_fps = 30
	var cam: Camera3D = hpc.get("cam")
	var n := 0
	var both := 0
	var step := 0
	for e: Variant in plan:
		if e == null:
			if step == dodge_at:
				var fy := float(hero.get("face_yaw"))
				hero.call("command", &"dodge", {"dir": Vector3(cos(fy), 0.0, -sin(fy))})
		else:
			var p: Vector3 = on_ring.call(float(e[0]), float(e[1]))
			hero.global_position = p
			hero.set("velocity", Vector3.ZERO)
		hero.call("command", &"look", {"yaw": face.call(hero.global_position)})
		await process_frame
		if step % (3 if e == null else 10) == 0:
			await RenderingServer.frame_post_draw
			var vp := root.get_visible_rect().size
			var seen := func(q: Vector3) -> bool:
				if cam.is_position_behind(q):
					return false
				var s2 := cam.unproject_position(q)
				return s2.x > 0.0 and s2.y > 0.0 and s2.x < vp.x and s2.y < vp.y
			var in_both: bool = seen.call(hero.global_position + Vector3(0.0, 1.0, 0.0)) and seen.call(foe_at)
			var lens := cam.global_position
			var to_hero := Vector2(hero.global_position.x - lens.x, hero.global_position.z - lens.z)
			var to_foe := Vector2(foe_at.x - hero.global_position.x, foe_at.z - hero.global_position.z)
			both += 1 if in_both else 0
			root.get_texture().get_image().save_png("%s/orbit_vault_%03d.png" % [_out, n])
			print("scenes_lane: ORBIT vault %03d %s r %.1f both in frame %s, lens %.0f deg round from behind him, boom %.2f, own_view %.2f, locked %s" % [n,
				"dodge" if e == null else "circle", hero.global_position.distance_to(Vector3(foe_at.x, hero.global_position.y, foe_at.z)), str(in_both),
				rad_to_deg(absf(to_hero.angle_to(to_foe))), float(hpc.get("cam_hit_distance")), float(hpc.get("own_view_t")), str(hpc.call("is_locked"))])
			n += 1
		step += 1
	Engine.max_fps = 0
	print("scenes_lane: ORBIT vault both in frame %d of %d" % [both, n])
