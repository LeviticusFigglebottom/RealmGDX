extends SceneTree
## P1 perf (round eight): a digest of the dungeon's voxel tile meshes (every surface's arrays, in order), so two
## builds of realm_voxel can be shown to mesh the same bytes.
##   godot --headless --path game --script res://tools/perf/mesh_hash.gd


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var w: Node = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate()
	root.add_child(w)
	for _f in 1200:
		await process_frame
		var v := w.find_child("Voxels", true, false)
		if v != null and v.get_child_count() > 0:
			break
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var verts := 0
	for mi: Node in w.find_child("Voxels", true, false).get_children():
		if not (mi is MeshInstance3D) or not ((mi as MeshInstance3D).mesh is ArrayMesh):
			continue
		var m := (mi as MeshInstance3D).mesh as ArrayMesh
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			verts += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
				var arr: Variant = a[slot]
				if arr != null:
					ctx.update(arr.to_byte_array())
	print("MESH_HASH verts %d sha256 %s" % [verts, ctx.finish().hex_encode()])
	# and how long each tile takes to mesh on this thread (merged, then the old mesher)
	var cfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	var vol: VoxelVolume = (w.get("builder") as Object).get("volume")
	for t: Rect2i in w.call("_xz_tiles", vol.get_size(), int(w.get("visual_chunk_voxels"))):
		var t0 := Time.get_ticks_usec()
		var a := vol.build_mesh_merged(t.position, t.end, cfg.voxel_scale, cfg.voxel_offset)
		var t1 := Time.get_ticks_usec()
		var b := vol.build_mesh(t.position, t.end, cfg.voxel_scale, cfg.voxel_offset)
		var t2 := Time.get_ticks_usec()
		print("MESH_TIME tile %s merged %.0f ms, old %.0f ms" % [str(t), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	w.queue_free()
	await process_frame
	quit(0)
