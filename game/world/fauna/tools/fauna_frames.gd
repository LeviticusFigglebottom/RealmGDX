extends SceneTree
## Frames of the region's fauna (docs/cloud/l/FAUNA.md) for a machine without a GPU: xvfb + the OpenGL 3 driver
## (llvmpipe, Compatibility renderer: colours and light differ from the PC's Forward+). Light on memory: no valley,
## the region design of one seed (default plan), the page under each shot built with the native kernel and meshed as
## the pager meshes it with the look's page material, and the real RegionFaunaView drawing on it.
##
## A shot is "<biome>@<hour>" or "<biome>@<hour>@close" (a close look for insects and motes). A biome the seed's plan
## does not hold is shown by `remap` (the look's picture remap: that slot's biome drawn, and its fauna planned, as the
## named one), stated in frames.json; camera places of remapped shots are not places in that seed's game.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##   --script res://world/fauna/tools/fauna_frames.gd -- out=<dir> [seed=1] [shots=temperate_meadow@10,...] \
##   [remap=pine_upland:alpine,...]

const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Water := preload("res://world/region/region_water.gd")

var _out := "user://fauna_frames"


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var seed_v := 1
	var shot_list: Array = ["temperate_meadow@10", "deepwood@17", "highland_moor@11"]
	var remap := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("seed="):
			seed_v = int(a.substr(5))
		elif a.begins_with("shots="):
			shot_list = Array(a.substr(6).split(","))
		elif a.begins_with("remap="):
			for pr: String in a.substr(6).split(","):
				var kv := pr.split(":")
				if kv.size() == 2:
					remap[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed_v, &"temperate_meadow", false)
	var d := RegionDesign.new()
	d.setup(bel, seed_v, RegionDesign.make_plan(seed_v), true)
	var lk := RegionBiomeLook.new()
	lk.start(d, true, remap)
	print("fauna frames: seed %d biomes %s remap %s" % [seed_v, d.biome_ids, remap])
	var fauna := RegionFauna.new()
	fauna.setup(d, lk, seed_v)
	M.ensure_tables()
	var tables := {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
	var ow := VoxelOverworld.new()
	var page_mat := lk.page_material(ow.terrain_material())
	var wmat := lk.water_material(VoxelOverworld.water_material(ValleyLandscapeBuilder.WATER_LEVEL))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = false       # llvmpipe shadow acne on the terraces
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.fov = 50.0
	root.add_child(cam)
	cam.make_current()
	var index: Array = []
	for spec: String in shot_list:
		var bits := spec.split("@")
		var biome := bits[0]
		var hour := float(bits[1]) if bits.size() > 1 else 11.0
		var close := bits.size() > 2 and bits[2] == "close"
		var pick := _find(fauna, lk, d, biome, hour, close)
		if pick.is_empty():
			print("fauna frames: no %s spot with life at %.1f h" % [biome, hour])
			continue
		var c: Vector2 = pick["c"]
		var pg := RegionGrid.page_at(c.x, c.y)
		var f := RegionPageField.new()
		f.setup_page(d, pg, seed_v, true)
		f.high_priority = true
		f.serial = true
		f.build_page()
		var ti := clampi(int(floor((c.x - f.x0) / F.TILE_M)), 0, F.TILES - 1)
		var tj := clampi(int(floor((c.y - f.z0) / F.TILE_M)), 0, F.TILES - 1)
		var tiles := PackedInt32Array()
		for dj in range(-2, 3):
			for di in range(-2, 3):
				if ti + di >= 0 and ti + di < F.TILES and tj + dj >= 0 and tj + dj < F.TILES:
					tiles.append((tj + dj) * F.TILES + ti + di)
		var fd := {"tiles_h": f.tiles_h, "tiles_r": f.tiles_r, "tiles_m": f.tiles_m, "border": f.border, "x0": f.x0, "z0": f.z0}
		var arrays: Array = (f.native.call(&"mesh_tiles", fd, tables, tiles) as Array)[0]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, page_mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		root.add_child(mi)
		var wmi := MeshInstance3D.new()
		var wb := _water(f, tiles)
		if wb != null:
			wmi.mesh = wb
			wmi.material_override = wmat
			root.add_child(wmi)
		# Air of the biome, the hour's light.
		var air := lk.atmosphere_at(Vector3(c.x, 0, c.y))
		var night := hour >= 20.5 or hour < 5.5
		var sky := Color(String(air["sky_tint"]))
		e.background_color = Color("#0c1424") if night else sky
		e.ambient_light_color = Color("#4a5878") if night else Color("#b8c8d8").lerp(sky, 0.3)
		e.ambient_light_energy = 0.35 if night else 0.75
		e.fog_light_color = Color("#141c2c") if night else Color(String(air["fog_color"]))
		e.fog_density = float(air["fog_density"]) * (2.0 if night else 1.0)
		sun.light_color = Color("#8aa0d0") if night else Color(String(air["light_tint"]))
		sun.light_energy = 0.15 if night else 1.35
		sun.rotation_degrees = Vector3(-38.0 if not night else -60.0, 35.0 + hour * 6.0, 0.0)
		# The fauna, drawn by the real view around a viewer at the camera.
		var view := RegionFaunaView.new()
		root.add_child(view)
		view.setup(fauna, {"visuals": true, "threaded": false, "ground_fn": func(x: float, z: float) -> float: return f.height_at(x, z),
			"hour_fn": func() -> float: return hour, "weather_fn": func() -> Dictionary: return {"state": "clear", "wind": Vector2(0.8, 0.6)}})
		var look_at := Vector3(c.x, f.height_at(c.x, c.y) + (0.4 if close else 1.6), c.y)
		var back := 6.0 if close else 15.0
		var dirv: Vector2 = pick["view_dir"]
		var fr2 := c - dirv * back
		var fr := Vector3(fr2.x, f.height_at(fr2.x, fr2.y) + (1.6 if close else 3.2), fr2.y)
		cam.look_at_from_position(fr, look_at)
		var viewer := {"pos": fr, "gait": "sneak"}
		var t0 := Time.get_ticks_msec()
		while (not view._models_ready or view._crowds.size() < 3) and Time.get_ticks_msec() - t0 < 30000:
			view.tick(1.0 / 30.0, [viewer])
			await process_frame
		for k in 90:
			view.tick(1.0 / 30.0, [viewer])
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var name := "%s_%s%s" % [biome, String.num(hour).replace(".", "h"), "_close" if close else ""]
		var path := "%s/%s.png" % [_out, name]
		img.save_png(path)
		var kinds := {}
		for dd: Dictionary in view.drawn:
			kinds[String(dd["kind"])] = int(kinds.get(String(dd["kind"]), 0)) + int(dd["n"])
		var real := true
		for slot: Variant in remap:
			real = real and String(remap[slot]) != biome
		index.append({"name": name, "png": path.get_file(), "seed": seed_v, "biome": biome, "hour": hour, "remapped": not real,
			"from": [snappedf(fr.x, 0.1), snappedf(fr.y, 0.1), snappedf(fr.z, 0.1)],
			"look_at": [snappedf(look_at.x, 0.1), snappedf(look_at.y, 0.1), snappedf(look_at.z, 0.1)],
			"drawn": kinds, "draw_calls": view.drawn_mesh_count()})
		print("fauna frames: %s" % str(index[-1]))
		view.teardown()
		view.queue_free()
		mi.queue_free()
		wmi.queue_free()
		await process_frame
	var fo := FileAccess.open(_out + "/frames_seed%d.json" % seed_v, FileAccess.WRITE)
	fo.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "seed": seed_v, "remap": remap, "shots": index}, " "))
	fo.close()
	ow.free()
	quit(0)


## The cell where `biome` rules (weight >= 0.9) with the most life showing at `hour` within 40 m of its centre: a
## ground herd for a far shot, motes for a close one. {c: centre to look at, view_dir}.
static func _find(fauna: RegionFauna, lk: RegionBiomeLook, d: RegionDesign, biome: String, hour: float, close: bool) -> Dictionary:
	var phase := fauna.phase_at(hour)
	var best := {}
	var best_s := 0.0
	var c0 := fauna.cell_at(-d.half + 200.0, -d.half + 200.0)
	var c1 := fauna.cell_at(d.half - 200.0, d.half - 200.0)
	for cz in range(c0.y, c1.y + 1, 2):
		for cx in range(c0.x, c1.x + 1, 2):
			var cc := Vector2i(cx, cz)
			var ctr := fauna.cell_centre(cc)
			if float(lk.weights_at(Vector3(ctr.x, 0, ctr.y)).get(biome, 0.0)) < 0.9:
				continue
			var plan := fauna.cell_plan(cc)
			var focus := Vector2.INF
			var score := 0.0
			for g: Dictionary in plan:
				if not fauna.group_shows(g, phase, "clear"):
					continue
				var cls := String(g["cls"])
				if (cls == "ground" and not close) or (cls == "motes" and close):
					if focus == Vector2.INF:
						focus = g["c"]
					score += 3.0 + float((g["m"] as Array).size()) * 0.1
			if focus == Vector2.INF:
				continue
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dz == 0:
						continue
					for g2: Dictionary in fauna.cell_plan(cc + Vector2i(dx, dz)):
						if fauna.group_shows(g2, phase, "clear"):
							score += 1.0 if String(g2["cls"]) == "flock" else 0.5
			if score > best_s:
				best_s = score
				best = {"c": focus, "view_dir": Vector2(0.6, 0.8)}
	return best


static func _water(f: RegionPageField, tiles: PackedInt32Array) -> ArrayMesh:
	var mesh: ArrayMesh = null
	for t in tiles:
		var a := Water.tile(f, t)
		if a.is_empty():
			continue
		if mesh == null:
			mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh
