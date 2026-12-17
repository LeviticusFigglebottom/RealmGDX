extends SceneTree
## B1 S0: what one 512 m tile of the valley costs to generate, stage by stage, headless and cold (no field cache).
##   REALM_NO_FIELD_CACHE=1 godot --headless --path game --script res://tools/region/field_bench.gd -- [out=<json>]
## Wall time is on the whole worker pool; `cpu_ms` sums the tasks' own time (what a background budget has to pay).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")


func _initialize() -> void:
	var out := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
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
	if out != "":
		var fo := FileAccess.open(out, FileAccess.WRITE)
		fo.store_string(JSON.stringify(r, "  "))
	quit()
