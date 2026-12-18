extends SceneTree
## Real frames of the region's biome looks (llvmpipe / Compatibility under xvfb; the PC lead re-shoots on the GPU).
## Builds the valley with the region on (seed 1, default plan), points free cameras over biome borders and saves PNGs.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##   --script res://world/region/tools/biome_look_frames.gd -- out=<dir>

var _out := "user://looks_frames"
var _cam: Camera3D
var _vw: ValleyWorld
var _focus: Array[Vector3] = []


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	_vw = ValleyWorld.new()
	root.add_child(_vw)
	_vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg := _vw.region
	if rg == null or rg.look == null:
		print("frames: no region")
		quit(1)
		return
	rg.focus_fn = func() -> Array[Vector3]: return _focus
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9cc8ee")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b8c8d8")
	e.ambient_light_energy = 0.6
	e.fog_enabled = true
	e.fog_light_color = Color("#c8d8e4")
	e.fog_density = 0.0012
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	root.add_child(sun)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_cam.fov = 60.0
	root.add_child(_cam)
	_cam.make_current()
	var lk := rg.look
	# Shots: over each pair of neighbouring biomes on the default plan, and one high overview.
	var shots: Array = []
	var seen := {}
	for a_i in 48:
		var ang := float(a_i) * 0.83
		var dir := Vector2(cos(ang), sin(ang))
		for r_i in range(8, 22):
			var p := dir * float(r_i) * 40.0
			var q := p + dir * 40.0
			var ida := lk.biome_at(Vector3(p.x, 0, p.y))
			var idb := lk.biome_at(Vector3(q.x, 0, q.y))
			if ida == idb:
				continue
			var key := [ida, idb]
			key.sort()
			if seen.has(str(key)):
				continue
			seen[str(key)] = true
			var c := (p + q) * 0.5
			shots.append({"name": "border_%s_%s" % [key[0], key[1]], "look_at": Vector3(c.x, 0, c.y), "from": Vector3(c.x - dir.x * 70.0 - dir.y * 30.0, 0, c.y - dir.y * 70.0 + dir.x * 30.0), "up": 28.0})
			break
		if shots.size() >= 5:
			break
	shots.append({"name": "overview_east", "look_at": Vector3(700, 0, 0), "from": Vector3(330, 0, -60), "up": 120.0})
	var index: Array = []
	for s: Dictionary in shots:
		var at: Vector3 = s["look_at"]
		var fr: Vector3 = s["from"]
		at.y = _vw.ground_y_at(at.x, at.z)
		fr.y = _vw.ground_y_at(fr.x, fr.z) + float(s["up"])
		_focus = [at, fr] as Array[Vector3]
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000:
			await process_frame
			if int(rg.stats["blocks_live"]) >= 6 and Time.get_ticks_msec() - t0 > 8000:
				break
		_cam.look_at_from_position(fr, at)
		await _frames(12)
		var img := root.get_viewport().get_texture().get_image()
		var path := "%s/%s.png" % [_out, s["name"]]
		img.save_png(path)
		var dir3 := (at - fr).normalized()
		index.append({"name": s["name"], "from": [snappedf(fr.x, 0.1), snappedf(fr.y, 0.1), snappedf(fr.z, 0.1)], "look_at": [snappedf(at.x, 0.1), snappedf(at.y, 0.1), snappedf(at.z, 0.1)],
			"dir": [snappedf(dir3.x, 0.01), snappedf(dir3.y, 0.01), snappedf(dir3.z, 0.01)], "biome_from": lk.biome_at(fr), "biome_at": lk.biome_at(at), "blocks_live": rg.stats["blocks_live"]})
		print("frames: %s %s" % [path, str(index[-1])])
	var f := FileAccess.open(_out + "/frames.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "seed": 1, "shots": index}, " "))
	f.close()
	quit(0)
