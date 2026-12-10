extends SceneTree
## M1 Track V gate 1 (exact half): load the slice, region and dungeon volumes into VoxelWorld and check, against
## the VoxelVolume oracle in the same process:
##   - voxels (ids through the palette registry), every sky cell, and every column mesh in VoxelVolume order
##     (raw vertex/normal/colour/uv/uv2/index buffers byte-identical);
##   - the real render path (64^3 section meshes) as a multiset of quads equal to the volume's quads;
##   - sky on change: dig holes in both, VoxelVolume.bake_sky(from, to) vs VoxelWorld.set_voxel + process_sky.
## Also dumps the volumes + palettes to res://cache for the native bench (gdx/tests/vw_tests.exe bench).
## Run: godot --headless --path spikes/world --script res://tools/world_parity.gd -- <out.json> [slice,region,dungeon]

const S := 1.0 / 16.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path: String = args[0] if args.size() > 0 else "user://world_parity.json"
	var which: String = args[1] if args.size() > 1 else "slice,region,dungeon"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://cache"))
	var res := {}
	if "slice" in which:
		var sb := SliceBuilder.new()
		sb.build()
		res["slice"] = _check("slice", sb.volume, sb.pal, 80, Vector3(-SliceBuilder.NX / 2.0, 0, -SliceBuilder.NZ / 2.0))
	if "region" in which:
		var rb := RegionBuilder.new()
		rb.build()
		var cache := "res://cache/region_vox.bin"   # same frozen bytes the capture runs use (voxcache=)
		if FileAccess.file_exists(cache):
			rb.volume.set_data(FileAccess.get_file_as_bytes(cache))
		else:
			_store(cache, rb.volume.get_data())
		res["region"] = _check("region", rb.volume, rb.pal, 80, Vector3(-SliceBuilder.NX / 2.0, 0, -SliceBuilder.NZ / 2.0))
	if "dungeon" in which:
		var db := DungeonBuilder.new()
		db.build()
		res["dungeon"] = _check("dungeon", db.volume, db.pal, 64, Vector3(-DungeonBuilder.NX / 2.0, 0, -DungeonBuilder.NZ / 2.0))
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "  "))
	f.close()
	print("done ", out_path)
	quit()


func _store(path: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(data)
	f.close()


func _check(name: String, vol: VoxelVolume, pal: VoxelPalette, chunk: int, off: Vector3) -> Dictionary:
	var r := {}
	var sz := vol.get_size()
	r["size"] = [sz.x, sz.y, sz.z]
	# dumps for the native bench
	_store("res://cache/%s.bin" % name, vol.get_data())
	var pf := FileAccess.open("res://cache/%s_palette.txt" % name, FileAccess.WRITE)
	for i in range(1, pal._entries.size()):
		var e: Array = pal._entries[i]
		var c: Color = e[0]
		pf.store_line("%d %.12f %.12f %.12f %.12f %.12f %d %.12f" % [i, c.r, c.g, c.b, c.a, float(e[1]), 1 if e[2] else 0, float(e[3])])
	pf.close()
	var t := Time.get_ticks_usec()
	vol.bake_sky()
	r["volume_bake_sky_ms"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	var w := VoxelWorld.new()
	var ids := w.register_volume_palette(vol, false)
	w.import_volume(vol, Vector3i.ZERO, ids)
	r["import_ms"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	w.bake_all_sky(1)   # like for like with the single-threaded VoxelVolume.bake_sky
	r["world_bake_sky_ms_1thread"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	w.bake_all_sky(8)
	r["world_bake_sky_ms_8threads"] = (Time.get_ticks_usec() - t) / 1000.0
	r["stats"] = w.get_stats()
	var c := w.compare_with_volume(vol, chunk, S, off)
	r["compare"] = c
	print(name, " compare: ", c)
	# sky on change: three digs (a crater, a tunnel mouth, a single voxel) applied to both
	var digs := [Vector4(sz.x * 0.5, 0, sz.z * 0.5, 7), Vector4(sz.x * 0.3, 0, sz.z * 0.7, 3), Vector4(sz.x * 0.8, 0, sz.z * 0.2, 0)]
	var sky_ms := []
	var cells := 0
	for d: Vector4 in digs:
		var x := int(d.x)
		var z := int(d.z)
		var y := vol.get_column_top(x, z)
		var rr := int(d.w)
		for dy in range(-rr, rr + 1):
			for dz in range(-rr, rr + 1):
				for dx in range(-rr, rr + 1):
					if dx * dx + dy * dy + dz * dz <= rr * rr:
						vol.set_voxel(x + dx, y + dy, z + dz, 0)
						w.set_voxel(x + dx, y + dy, z + dz, 0)
		vol.bake_sky(Vector3i(x - rr, y - rr, z - rr), Vector3i(x + rr + 1, y + rr + 1, z + rr + 1))
		t = Time.get_ticks_usec()
		while w.sky_pending() > 0:
			cells += w.process_sky(2000)
		sky_ms.append((Time.get_ticks_usec() - t) / 1000.0)
	r["sky_on_change_ms"] = sky_ms
	r["sky_on_change_cells"] = cells
	var c2 := w.compare_with_volume(vol, chunk, S, off)
	r["compare_after_edits"] = c2
	print(name, " after edits: ", c2)
	r["deltas_bytes"] = w.save_deltas().size()
	return r
