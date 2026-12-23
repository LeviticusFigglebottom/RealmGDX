extends SceneTree
## Real frames of the region's biome looks through the real shader path (llvmpipe / Compatibility under xvfb; the PC
## lead re-shoots on the GPU). Light on memory: no valley, only the region design (seed 1, default plan), the page
## under each shot built with the native kernel and meshed as the pager meshes it, drawn twice: with the page
## material (look on) and with Belorgard's own terrain material (look off), side by side.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path game \
##   --script res://world/region/tools/biome_look_frames.gd -- out=<dir>

const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Water := preload("res://world/region/region_water.gd")

var _out := "user://looks_frames"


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
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", false)
	var d := RegionDesign.new()
	d.setup(bel, 1, RegionDesign.make_plan(1), true)
	var lk := RegionBiomeLook.new()
	lk.start(d, true)
	M.ensure_tables()
	var tables := {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
	var ow := VoxelOverworld.new()
	var base := ow.terrain_material()
	var page_mat := lk.page_material(base)
	var wbase := VoxelOverworld.water_material(ValleyLandscapeBuilder.WATER_LEVEL)
	var wmat := lk.water_material(wbase)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9cc8ee")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b8c8d8")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.4
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.fov = 62.0
	root.add_child(cam)
	cam.make_current()
	# Shots: borders between neighbouring biomes of the default plan.
	var shots: Array = []
	var seen := {}
	for a_i in 48:
		var ang := float(a_i) * 0.83
		var dir := Vector2(cos(ang), sin(ang))
		for r_i in range(9, 22):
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
			var side := Vector2(-dir.y, dir.x)
			shots.append({"name": "border_%s_%s" % [key[0], key[1]], "at": c, "from": c - side * 85.0 + dir * 10.0})
			break
		if shots.size() >= 4:
			break
	var index: Array = []
	for s: Dictionary in shots:
		var c: Vector2 = s["at"]
		var fr2: Vector2 = s["from"]
		var pg := RegionGrid.page_at(c.x, c.y)
		var f := RegionPageField.new()
		f.setup_page(d, pg, 1, true)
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
		var arrays: Array = (f.native.call(&"mesh_tiles", fd, tables, tiles) as Array)[0] if f.native != null else M.build_tile(f, tiles[0])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		root.add_child(mi)
		var wb := Kit_batch(f, tiles)
		var wmi := MeshInstance3D.new()
		if wb != null:
			wmi.mesh = wb
			root.add_child(wmi)
		var at := Vector3(c.x, f.height_at(c.x, c.y), c.y)
		var fr := Vector3(fr2.x, f.height_at(fr2.x, fr2.y) + 26.0, fr2.y)
		cam.look_at_from_position(fr, at)
		var halves: Array[Image] = []
		for on: bool in [true, false]:
			mesh.surface_set_material(0, page_mat if on else base)
			wmi.material_override = wmat if on else wbase
			await _frames(8)
			halves.append(root.get_viewport().get_texture().get_image())
		var w := halves[0].get_width()
		var h := halves[0].get_height()
		var sheet := Image.create_empty(w, h * 2 + 6, false, Image.FORMAT_RGB8)
		sheet.fill(Color(0.1, 0.1, 0.1))
		for k in 2:
			halves[k].convert(Image.FORMAT_RGB8)
			sheet.blit_rect(halves[k], Rect2i(0, 0, w, h), Vector2i(0, k * (h + 6)))
		sheet.resize(w / 2, (h * 2 + 6) / 2, Image.INTERPOLATE_BILINEAR)
		var path := "%s/%s.png" % [_out, s["name"]]
		sheet.save_png(path)
		var dir3 := (at - fr).normalized()
		index.append({"name": s["name"], "png": path, "from": [snappedf(fr.x, 0.1), snappedf(fr.y, 0.1), snappedf(fr.z, 0.1)],
			"look_at": [snappedf(at.x, 0.1), snappedf(at.y, 0.1), snappedf(at.z, 0.1)], "dir": [snappedf(dir3.x, 0.01), snappedf(dir3.y, 0.01), snappedf(dir3.z, 0.01)],
			"biome_from": lk.biome_at(fr), "biome_at": lk.biome_at(at)})
		print("frames: %s" % str(index[-1]))
		mi.queue_free()
		wmi.queue_free()
		await process_frame
	var fo := FileAccess.open(_out + "/frames.json", FileAccess.WRITE)
	fo.store_string(JSON.stringify({"gpu": RenderingServer.get_video_adapter_name(), "seed": 1, "top": "look on (page material)", "bottom": "look off (Belorgard's material)", "shots": index}, " "))
	fo.close()
	ow.free()
	quit(0)


static func Kit_batch(f: RegionPageField, tiles: PackedInt32Array) -> ArrayMesh:
	var mesh: ArrayMesh = null
	for t in tiles:
		var a := Water.tile(f, t)
		if a.is_empty():
			continue
		if mesh == null:
			mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh
