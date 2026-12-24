extends SceneTree
## Where two lands meet, in the real game: the borders of a country that differ most in colour, each from a traveller's eye and from
## twenty-six metres up, over the trees. GPU:
##   REALM_REGION=1 godot --path game --script res://world/region/tools/border_frames.gd -- out=<dir> [seed=1] [climate=temperate] [n=2] [hour=12] [quit_s=200]
## Writes border_s<seed>_<land>_<land>_<low|high>.png.

const Lib := preload("res://tests/saves/home_land_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var out := String(args.get("out", "user://border_frames"))
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("border_frames")
	DirAccess.make_dir_recursive_absolute(tmp)
	create_timer(String(args.get("quit_s", "200")).to_float()).timeout.connect(func() -> void:
		print("BF stopped: watchdog")
		quit(3))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	var sd := int(args.get("seed", "1"))
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": sd, "overrides": {"world.climate": String(args.get("climate", "temperate"))}})
	var w := lv.world
	var rg: RegionPager = w.region
	if rg == null:
		print("BF no country")
		quit(2)
		return
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 62.0
	root.add_child(cam)
	cam.make_current()
	lv.player_actor.visible = false
	for b: Dictionary in _borders(rg.design).slice(0, int(args.get("n", "2"))):
		var c: Vector2 = b["at"]
		var dir: Vector2 = b["dir"]
		# Across it at a slant, so that the picture holds the line itself from near to far.
		var at := c - dir * 26.0 - dir.orthogonal() * 38.0
		w.teleport_player(lv.player_actor, Vector3(at.x, w.ground_y_at(at.x, at.y) + 0.3, at.y))
		var till := Time.get_ticks_msec() + 45000
		while Time.get_ticks_msec() < till and not rg.collision_live(at.x, at.y):
			await process_frame
		till = Time.get_ticks_msec() + 9000
		while Time.get_ticks_msec() < till:
			await process_frame
		var to := c + dir.orthogonal() * 34.0
		for up: Array in [["low", 1.8], ["high", 26.0]]:
			var eye := Vector3(at.x, w.ground_y_at(at.x, at.y) + float(up[1]), at.y)
			cam.global_position = eye
			cam.look_at(Vector3(to.x, w.ground_y_at(to.x, to.y) + 1.0, to.y), Vector3.UP)
			var snap: Dictionary = (lv.session.sync_weather_to_world(String(w.biome_id), -1, true) as Dictionary).duplicate(true)
			snap["hour"] = int(args.get("hour", "12"))
			snap["minute"] = 0
			lv.atmosphere_rig.apply_snapshot(snap, {"target_center": eye, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
			till = Time.get_ticks_msec() + 2000
			while Time.get_ticks_msec() < till:
				await process_frame
			for n: Node in root.find_children("*", "CanvasLayer", true, false):      # the arrival's page came up since
				(n as CanvasLayer).visible = false
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/border_s%d_%s_%s_%s.png" % [out, sd, b["a"], b["b"], up[0]])
		print("BF %s to %s at (%.0f, %.0f), %.2f apart in colour" % [b["a"], b["b"], c.x, c.y, b["apart"]])
	print("BF done")
	quit(0)


## The borders on even dry ground, those most unlike in colour first, each pair of lands once.
func _borders(d: RegionDesign) -> Array:
	var lk := RegionBiomeLook.new()
	lk.start(d)
	lk.wait()
	var ms := VoxelTerrainField.Mat.MEADOW * 4 + 1
	var best := {}
	for i in 90:
		var dir := Vector2.from_angle(float(i) * 0.7)
		for r in range(11, 30):
			var p := dir * float(r) * 40.0
			var q := p + dir * 40.0
			if maxf(absf(p.x), absf(p.y)) < 420.0 or not d.extent().grow(-160.0).has_point(q):
				continue
			var a := lk.biome_at(Vector3(p.x, 0.0, p.y))
			var b := lk.biome_at(Vector3(q.x, 0.0, q.y))
			if a == b:
				continue
			var lo := p
			var hi := q
			for s in 6:
				var m := (lo + hi) * 0.5
				if lk.biome_at(Vector3(m.x, 0.0, m.y)) == a:
					lo = m
				else:
					hi = m
			var c := (lo + hi) * 0.5
			var flat := true
			var h0 := d.sample_height(c.x, c.y)
			for k in 12:
				var e := c + Vector2.from_angle(float(k) * TAU / 12.0) * 45.0
				flat = flat and absf(d.sample_height(e.x, e.y) - h0) < 7.0 and d.water_at(e.x, e.y) <= RegionDesign.NO_WATER
			if not flat:
				continue
			var ca := lk.ground_colour(p.x - dir.x * 60.0, 0.0, p.y - dir.y * 60.0, ms, false, false).linear_to_srgb()
			var cb := lk.ground_colour(q.x + dir.x * 60.0, 0.0, q.y + dir.y * 60.0, ms, false, false).linear_to_srgb()
			var apart := Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length()
			var key := a + "|" + b if a < b else b + "|" + a
			if not best.has(key) or apart > float(best[key]["apart"]):
				best[key] = {"at": c, "dir": dir, "a": a, "b": b, "apart": apart}
	var list: Array = best.values()
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["apart"]) > float(y["apart"]))
	return list
