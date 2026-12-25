extends SceneTree
## M0 perf spike (a): VoxelVolume meshing / collision / sky cost per 64^3 section, on the real region
## (RegionBuilder, 768 x 256 x 704). Usage:
##   godot --headless --path spikes/perf --script res://tools/perf_a.gd -- <out.json> [reps=5]
## Writes the built region voxels to res://cache/region.bin for spike (c).

const PC := preload("res://tools/perf_common.gd")
const S := 1.0 / 16.0
const N := 64
const P := 66   # padded section (1 voxel of neighbour each side, as in the M1 "66^3 padded mesher copy")

var R := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "res://results/a.json"
	var reps: int = int(args[1]) if args.size() > 1 else 5
	R.reps = reps
	R.processor_count = OS.get_processor_count()
	R.processor_name = OS.get_processor_name()
	R.engine = Engine.get_version_info().string

	var t := Time.get_ticks_usec()
	var b := RegionBuilder.new()
	b.build()
	R.region_build_ms = (Time.get_ticks_usec() - t) / 1000.0
	var vol: VoxelVolume = b.volume
	var sz := vol.get_size()
	R.region_size = str(sz)
	var data := vol.get_data()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://cache"))
	var f := FileAccess.open("res://cache/region.bin", FileAccess.WRITE)
	f.store_buffer(data)
	f.close()

	var sx := sz.x / N
	var sy := sz.y / N
	var sz_ := sz.z / N
	R.sections = {x = sx, y = sy, z = sz_, total = sx * sy * sz_}

	# --- A1: column regions (64 x 64 x full 256 height = 4 stacked sections), exactly as build_chunks does.
	var col_mesh := []
	var col_coll := []
	var col_faces := 0
	var col_commit := []
	for rep in reps:
		for cz in sz_:
			for cx in sx:
				var a := Vector2i(cx * N, cz * N)
				var e := a + Vector2i(N, N)
				var t0 := Time.get_ticks_usec()
				var m := vol.build_mesh(a, e, S, Vector3.ZERO)
				var t1 := Time.get_ticks_usec()
				var c := vol.build_collision(a, e, S, Vector3.ZERO)
				var t2 := Time.get_ticks_usec()
				col_mesh.append(t1 - t0)
				col_coll.append(t2 - t1)
				if rep == 0:
					# Re-commit the same arrays into a fresh ArrayMesh: the serial, main-thread share of
					# build_mesh/build_chunks (RenderingServer surface packing; dummy renderer in headless).
					var arrs := []
					for s in m.get_surface_count():
						col_faces += m.surface_get_array_index_len(s) / 6
						arrs.append(m.surface_get_arrays(s))
					var tc := Time.get_ticks_usec()
					var am := ArrayMesh.new()
					for ar in arrs:
						am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
					col_commit.append(Time.get_ticks_usec() - tc)
	R.column64_arraymesh_commit_only = PC.stats(col_commit)
	R.column64_full_height_build_mesh = PC.stats(col_mesh)
	R.column64_full_height_build_collision = PC.stats(col_coll)
	R.region_total_faces = col_faces

	# --- A2: isolated padded 64^3 sections (66^3 copy), mesh the core columns 1..65.
	var kinds := {empty = 0, full = 0, mixed = 0}
	var sec_mesh := []
	var sec_coll := []
	var sec_sky_iso := []
	var sec_mc := []        # mesh + collision per section (one sample per section per rep)
	var mixed_list := []
	var faces_per_sec := []
	var pal := b.pal
	for iy in sy:
		for iz in sz_:
			for ix in sx:
				var buf := _extract(data, sz, ix * N, iy * N, iz * N)
				var core_air := _core_air(data, sz, ix * N, iy * N, iz * N)
				if core_air == N * N * N:
					kinds.empty += 1
					continue
				if core_air == 0:
					kinds.full += 1
				else:
					kinds.mixed += 1
					mixed_list.append(Vector3i(ix, iy, iz))
				var sv := VoxelVolume.new()
				sv.create(Vector3i(P, P, P))
				pal.apply_to(sv)
				sv.set_data(buf)
				for rep in reps:
					var t0 := Time.get_ticks_usec()
					var m := sv.build_mesh(Vector2i(1, 1), Vector2i(P - 1, P - 1), S, Vector3.ZERO)
					var t1 := Time.get_ticks_usec()
					sv.build_collision(Vector2i(1, 1), Vector2i(P - 1, P - 1), S, Vector3.ZERO)
					var t2 := Time.get_ticks_usec()
					sv.bake_sky()
					var t3 := Time.get_ticks_usec()
					sec_mesh.append(t1 - t0)
					sec_coll.append(t2 - t1)
					sec_sky_iso.append(t3 - t2)
					sec_mc.append(t2 - t0)
					if rep == 0:
						var fc := 0
						for s in m.get_surface_count():
							fc += m.surface_get_array_index_len(s) / 6
						faces_per_sec.append(fc)
	R.section_kinds = kinds
	R.section_build_mesh = PC.stats(sec_mesh)
	R.section_build_collision = PC.stats(sec_coll)
	R.section_mesh_plus_collision = PC.stats(sec_mc)
	R.section_bake_sky_isolated_66 = PC.stats(sec_sky_iso)
	faces_per_sec.sort()
	R.section_faces = {median = faces_per_sec[faces_per_sec.size() / 2], max = faces_per_sec[-1]}

	# --- A3: sky with neighbour occupancy: bake_sky(section) on the whole region (recomputes the
	# section's occupancy, then sky cells over the section +-24 cells (8^3 cells) around it).
	vol.bake_sky()
	var sky_sec := []
	var step := maxi(1, mixed_list.size() / 48)
	var sampled := 0
	for i in range(0, mixed_list.size(), step):
		var s: Vector3i = mixed_list[i]
		var lo := s * N
		sampled += 1
		for rep in reps:
			var t0 := Time.get_ticks_usec()
			vol.bake_sky(lo, lo + Vector3i(N, N, N))
			sky_sec.append(Time.get_ticks_usec() - t0)
	R.section_bake_sky_with_neighbours = PC.stats(sky_sec)
	R.section_bake_sky_with_neighbours_sampled_sections = sampled
	# A single dug voxel (a "sky only on change" update): one 8^3 cell + its +-24-cell neighbourhood.
	var dig := []
	for rep in reps * 4:
		var x := 100 + rep * 29
		var z := 120 + rep * 23
		var y := vol.get_column_top(x, z)
		var t0 := Time.get_ticks_usec()
		vol.bake_sky(Vector3i(x, y, z), Vector3i(x + 1, y + 1, z + 1))
		dig.append(Time.get_ticks_usec() - t0)
	R.bake_sky_single_voxel_change = PC.stats(dig)
	var whole := []
	for rep in reps:
		var t0 := Time.get_ticks_usec()
		vol.bake_sky()
		whole.append(Time.get_ticks_usec() - t0)
	R.bake_sky_whole_region = PC.stats(whole)

	# --- A4: build_chunks (threaded, std::thread x hardware_concurrency) over the whole region.
	for coll in [false, true]:
		var bc := []
		var nchunks := 0
		for rep in reps:
			var t0 := Time.get_ticks_usec()
			var arr := vol.build_chunks(N, S, Vector3.ZERO, coll)
			bc.append(Time.get_ticks_usec() - t0)
			nchunks = arr.size()
		R["build_chunks64_region_collision_%s" % coll] = PC.stats(bc)
		R["build_chunks64_region_nonempty_chunks"] = nchunks
	# Serial equivalent of the same work: sum of the A1 column costs per rep.
	R.serial_region_mesh_plus_collision_ms = snappedf((PC.stats(col_mesh).total_ms + PC.stats(col_coll).total_ms) / reps, 0.01)

	R.mem_end = PC.proc_mem()
	PC.save_json(out_path, R)
	print("PERF_A done -> ", out_path)
	print(JSON.stringify(R))
	quit()


func _extract(data: PackedByteArray, sz: Vector3i, x0: int, y0: int, z0: int) -> PackedByteArray:
	var out := PackedByteArray()
	var zero := PackedByteArray()
	zero.resize(P)
	for y in range(y0 - 1, y0 + N + 1):
		for z in range(z0 - 1, z0 + N + 1):
			if y < 0 or y >= sz.y or z < 0 or z >= sz.z:
				out.append_array(zero)
				continue
			var xa := x0 - 1
			var xb := x0 + N + 1
			var lo := maxi(xa, 0)
			var hi := mini(xb, sz.x)
			var base := sz.x * (z + sz.z * y)
			if lo > xa:
				out.append_array(zero.slice(0, lo - xa))
			out.append_array(data.slice(base + lo, base + hi))
			if hi < xb:
				out.append_array(zero.slice(0, xb - hi))
	return out


func _core_air(data: PackedByteArray, sz: Vector3i, x0: int, y0: int, z0: int) -> int:
	var n := 0
	for y in range(y0, y0 + N):
		for z in range(z0, z0 + N):
			var base := sz.x * (z + sz.z * y) + x0
			n += data.slice(base, base + N).count(0)
	return n
