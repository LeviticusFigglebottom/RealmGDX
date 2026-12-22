extends SceneTree
## P1 perf: a town house's coarse far mesh (VoxelCraftJob.halved, VoxelCraft.coarse_arrays) against the full one:
##   godot --headless --path game --script res://tools/perf/lod_probe.gd
## The engine's own mesh LODs were tried first (ImporterMesh.generate_lods): none for a cottage, a quarter off a
## townhouse, half a second each; the merged voxel faces do not simplify.
const Job := preload("res://world/grammar/voxel_craft_job.gd")


func _initialize() -> void:
	var craft := VoxelCraftT.new()
	for t: Array in [["cottage", 9254, "whitewash", "shingle"], ["townhouse", 6095, "plank", "reed_thatch"], ["curtain_wall", 212, "", ""]]:
		var style := {"culture": "hearthfolk", "biome": "lakeland", "wealth": 2}
		if t[2] != "":
			style["look"] = {"walls": t[2], "roof": t[3]}
		var g: Dictionary = craft.grow_structure(t[0], t[1], style)
		var full: ArrayMesh = craft.finish_structure(g)["mesh"]
		var n := 0
		for si in full.get_surface_count():
			n += full.surface_get_array_index_len(si) / 3
		var t0 := Time.get_ticks_msec()
		var half := Job.halved(g, style)
		var t1 := Time.get_ticks_msec()
		var c: Array = craft.coarse_arrays(g, half)
		var m := 0
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for a: Variant in c:
			if a != null:
				m += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				for v: Vector3 in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					lo = lo.min(v)
					hi = hi.max(v)
		print("COARSE %s: volume %s, %d tris -> %d, halving %d ms, meshing %d ms; box %s to %s, full %s to %s" % [t[0], str((g["vol"] as VoxelVolume).get_size()), n, m,
			t1 - t0, Time.get_ticks_msec() - t1, str(lo), str(hi), str(full.get_aabb().position), str(full.get_aabb().end)])
	quit()


const VoxelCraftT := preload("res://world/grammar/voxel_craft.gd")
