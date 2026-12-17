extends SceneTree
## B1 S0: what one 512 m tile of the valley costs to generate, stage by stage, headless and cold (no field cache).
##   REALM_NO_FIELD_CACHE=1 godot --headless --path game --script res://tools/region/field_bench.gd
## Wall time is on the whole worker pool; `cpu_ms` sums the tasks' own time (what a background budget has to pay).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")


func _initialize() -> void:
	var r := {}
	var mem0 := OS.get_static_memory_usage()
	var L := ValleyLandscapeBuilder.new()
	var t := Time.get_ticks_usec()
	L.prepare(1, &"temperate_meadow", false)
	r["prepare_ms"] = (Time.get_ticks_usec() - t) / 1000
	var f: F = L.voxel_field
	r["steps"] = f.build_steps
	r["digest"] = f.digest()
	r["static_mem_field_mb"] = snappedf((OS.get_static_memory_usage() - mem0) / 1048576.0, 0.1)
	# One tile alone on this thread.
	f._set_pads(L.site_plan.pads())
	var one := PackedFloat32Array()
	for k: int in [0, 27, 36, 63]:
		t = Time.get_ticks_usec()
		f._tile_task(k)
		one.append((Time.get_ticks_usec() - t) / 1000.0)
	r["tile64_task_ms"] = one
	var rows: Array = []
	rows.resize(F.DG)
	t = Time.get_ticks_usec()
	for j in range(0, 64, 4):
		f._design_row_task(j * 8, rows)
	r["design_row_ms"] = (Time.get_ticks_usec() - t) / 16000.0
	M.ensure_tables()
	var mesh_ms := PackedFloat32Array()
	var verts := 0
	var idx := 0
	mesh_ms.resize(64)
	var res: Array = []
	res.resize(64)
	t = Time.get_ticks_usec()
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
		res[k] = M.build_tile(f, k), 64)
	WorkerThreadPool.wait_for_group_task_completion(grp)
	r["mesh_all_wall_ms"] = (Time.get_ticks_usec() - t) / 1000
	for k in 64:
		verts += (res[k][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		idx += (res[k][Mesh.ARRAY_INDEX] as PackedInt32Array).size()
	r["mesh_verts"] = verts
	r["mesh_tris"] = idx / 3
	var m1 := PackedFloat32Array()
	for k: int in [0, 27, 36, 63]:
		t = Time.get_ticks_usec()
		M.build_tile(f, k)
		m1.append((Time.get_ticks_usec() - t) / 1000.0)
	r["mesh_task_ms"] = m1
	t = Time.get_ticks_usec()
	f.collision_heights()
	r["collision_heights_ms"] = (Time.get_ticks_usec() - t) / 1000
	print("field_bench ", JSON.stringify(r))
	# The region page beside it: GDScript against the native kernel, per 64 m tile on one thread.
	var rd := RegionDesign.new()
	rd.setup(L, 1)
	for native: bool in [false, true]:
		var pg := RegionPageField.new()
		pg.setup_page(rd, Vector2i(1, 0), 1, native)
		if native and pg.native == null:
			continue
		var q := {"native": native}
		t = Time.get_ticks_usec()
		pg.build_page()
		q["build_wall_ms"] = (Time.get_ticks_usec() - t) / 1000
		q["steps"] = pg.timings
		q["digest"] = pg.digest()
		var tables := {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
		var fd := {"tiles_h": pg.tiles_h, "tiles_r": pg.tiles_r, "tiles_m": pg.tiles_m, "border": pg.border, "x0": pg.x0, "z0": pg.z0}
		var c_us := 0
		var m_us := 0
		for k in range(0, 64, 4):
			t = Time.get_ticks_usec()
			pg.cells_of(k % 8 * 256, k / 8 * 256, 256, 256, [])
			c_us += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			if native:
				pg.native.call(&"mesh_tiles", fd, tables, PackedInt32Array([k]))
			else:
				M.build_tile(pg, k)
			m_us += Time.get_ticks_usec() - t
		q["cells_tile_ms"] = c_us / 16000.0
		q["mesh_tile_ms"] = m_us / 16000.0
		if native:                            # what a page's ground weighs
			var page_verts := 0
			for k in 64:
				var arrs: Array = (pg.native.call(&"mesh_tiles", fd, tables, PackedInt32Array([k])) as Array)[0]
				page_verts += (arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			q["ground_verts"] = page_verts
		print("page_bench ", JSON.stringify(q))
	quit()
