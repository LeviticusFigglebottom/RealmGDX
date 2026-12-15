extends SceneTree
## World-track capture: the REAL living valley scene with a free camera at named poses (hero parked out of frame
## unless hero=1). Prints draw calls and frame time per pose. Never headless.
##   godot --path game --script res://tools/visual_audit/world_dev_capture.gd -- out=<dir> hour=10 res=1280x720
##       poses="name:x,z,height,look_x,look_z,look_height;..." [terrain_mode=organic] [hero=1] [quality=High]
var _out := "user://world_dev"
var _hour := 10.0
var _res := Vector2i(1280, 720)
var _poses: Array = []
var _hero := false
var _quality := "High"
var _lv: Node


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("hour="):
			_hour = float(a.substr(5))
		elif a.begins_with("res="):
			var p := a.substr(4).split("x")
			_res = Vector2i(int(p[0]), int(p[1]))
		elif a.begins_with("quality="):
			_quality = a.substr(8)
		elif a == "hero=1":
			_hero = true
		elif a == "breakdown=1":
			_breakdown = true
		elif a.begins_with("fly="):
			for seg in a.substr(4).split(";", false):
				var ff := seg.split(",")
				_flights.append(PackedFloat32Array([float(ff[0]), float(ff[1]), float(ff[2]), float(ff[3]), float(ff[4])]))
		elif a.begins_with("poses="):
			for s in a.substr(6).split(";", false):
				var kv := s.split(":")
				var f := kv[1].split(",")
				_poses.append({name = kv[0], x = float(f[0]), z = float(f[1]), h = float(f[2]), lx = float(f[3]), lz = float(f[4]), lh = float(f[5])})
	call_deferred("_run")


var _breakdown := false
var _flights: Array[PackedFloat32Array] = []


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("world_dev_capture: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(_res)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var t0 := Time.get_ticks_msec()
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _frames(4)
	print("dev_capture: scene ready in %d ms" % (Time.get_ticks_msec() - t0))
	var end := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end:
		await process_frame
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", _quality, _lv, root)
	var w: Variant = _lv.get("world")
	var actor := _lv.get("player_actor") as Node3D
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 4000.0
	root.add_child(cam)
	for p: Dictionary in _poses:
		var gy := float(w.call("ground_y_at", p.x, p.z))
		if _hero:
			w.call("teleport_player", actor, Vector3(p.lx, float(w.call("ground_y_at", p.lx, p.lz)) + 0.3, p.lz))
		else:
			# Park the hero near the camera (so distance-based detail follows the view) but behind it.
			var back := Vector2(p.x - p.lx, p.z - p.lz).normalized() * 3.0
			w.call("teleport_player", actor, Vector3(p.x + back.x, float(w.call("ground_y_at", p.x + back.x, p.z + back.y)) + 0.3, p.z + back.y))
		cam.global_position = Vector3(p.x, gy + p.h, p.z)
		cam.look_at(Vector3(p.lx, float(w.call("ground_y_at", p.lx, p.lz)) + p.lh, p.lz))
		cam.make_current()
		_set_hour()
		var e2 := Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < e2:
			cam.make_current()
			await process_frame
		_set_hour()
		await _frames(6)
		var ft: Array[float] = []
		for i in 40:
			var a := Time.get_ticks_usec()
			await process_frame
			ft.append(float(Time.get_ticks_usec() - a) / 1000.0)
		ft.sort()
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img.get_size() != _res:
			img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/%s.png" % [_out, p.name])
		print("dev_capture: %s draws=%d prims=%d frame_ms_p50=%.2f p95=%.2f" % [p.name,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), ft[20], ft[38]])
		if _breakdown:
			await _report_breakdown(w)
	for fl: PackedFloat32Array in _flights:
		await _fly(w, actor, cam, fl)
	quit()


## Draw calls each world layer costs at the current pose: hide it, count, show it again.
func _report_breakdown(w: Variant) -> void:
	var ow := (w as Node).find_child("VoxelOverworld", true, false)
	if ow == null:
		return
	var layers := {"terrain": [], "ring": [], "trees_near": [], "trees_far": [], "undergrowth": [], "cover": [], "craft": [],
		"boundary": [], "water": [], "pbr_arch": [], "lights": []}
	for n: Node in ow.find_children("*", "GeometryInstance3D", true, false):
		var nm := String(n.name)
		var parent := String(n.get_parent().name)
		if parent == "VoxelTerrain":
			layers["terrain"].append(n)
		elif nm == "MountainHorizonVista2km":
			layers["ring"].append(n)
		elif nm == "VoxelWater":
			layers["water"].append(n)
		elif nm.begins_with("Craft_"):
			layers["craft"].append(n)
		elif nm.begins_with("Boundary_"):
			layers["boundary"].append(n)
		elif parent == "VoxelFlora":
			if nm.contains("_far_"):
				layers["trees_far"].append(n)
			elif nm.begins_with("thicket") or nm.begins_with("rocks") or nm.begins_with("deadfall"):
				layers["undergrowth"].append(n)
			elif nm.contains("_c"):
				layers["cover"].append(n)
			else:
				layers["trees_near"].append(n)
	var arch := (w as Node).find_child("ValleyArchitecture", true, false)
	if arch != null:
		layers["pbr_arch"].append(arch)
	await _frames(4)
	var base := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var line := "dev_capture: breakdown total=%d" % base
	for k: String in layers:
		var list: Array = layers[k]
		if list.is_empty():
			continue
		var was: Array = []
		for n: Node3D in list:
			was.append(n.visible)
			n.visible = false
		await _frames(4)
		line += " %s=%d(n=%d)" % [k, base - int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), list.size()]
		for i in list.size():
			(list[i] as Node3D).visible = was[i]
	await _frames(4)
	print(line)


## Flies the camera (and the parked hero) along a line at a fixed speed and reports every frame over 25 ms.
func _fly(w: Variant, actor: Node3D, cam: Camera3D, fl: PackedFloat32Array) -> void:
	var a := Vector2(fl[0], fl[1])
	var b := Vector2(fl[2], fl[3])
	var speed := fl[4]
	var total := a.distance_to(b)
	var dir := (b - a).normalized()
	var d := 0.0
	var worst := 0.0
	var spikes: Array[String] = []
	var ft: Array[float] = []
	var last := Time.get_ticks_usec()
	var frame := 0
	while d < total:
		var p := a + dir * d
		var gy := float(w.call("ground_y_at", p.x, p.y))
		if frame % 20 == 0:
			w.call("teleport_player", actor, Vector3(p.x - dir.x * 3.0, float(w.call("ground_y_at", p.x - dir.x * 3.0, p.y - dir.y * 3.0)) + 0.3, p.y - dir.y * 3.0))
		cam.global_position = Vector3(p.x, gy + 2.0, p.y)
		cam.look_at(Vector3(p.x + dir.x * 30.0, gy + 1.0, p.y + dir.y * 30.0))
		cam.make_current()
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		last = now
		frame += 1
		if frame > 5:
			ft.append(ms)
			worst = maxf(worst, ms)
			if ms > 25.0:
				spikes.append("%.0fms@(%.0f,%.0f)" % [ms, p.x, p.y])
		d += speed * minf(ms, 50.0) / 1000.0
	ft.sort()
	print("dev_capture: fly (%.0f,%.0f)->(%.0f,%.0f) %.0f m/s frames=%d p50=%.2f p99=%.2f worst=%.1f ms 1%%low=%.1f fps spikes=%s" % [a.x, a.y, b.x, b.y,
		speed, ft.size(), ft[ft.size() / 2], ft[int(float(ft.size()) * 0.99)], worst, 1000.0 / ft[int(float(ft.size()) * 0.99)], str(spikes.slice(0, 12))])


func _set_hour() -> void:
	var session: Variant = _lv.get("session")
	var w: Variant = _lv.get("world")
	var rig: Variant = _lv.get("atmosphere_rig")
	if rig == null or session == null:
		return
	var snap: Dictionary = (session.call("sync_weather_to_world", String(w.get("biome_id")), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = int(_hour)
	snap["minute"] = int((_hour - floor(_hour)) * 60.0)
	rig.call("set_hour", _hour, true)
	var c := (_lv.get("player_actor") as Node3D).global_position
	rig.call("apply_snapshot", snap, {"target_center": Vector3(c.x, c.y - 1.2, c.z), "volume_radius": 18.0, "volume_height": 13.0,
		"apply_shader_globals": true, "precip_density_scale": 1.0})
