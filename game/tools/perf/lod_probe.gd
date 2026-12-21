extends SceneTree
## P1 perf: what the engine's own mesh LODs make of a building prefab (ImporterMesh.generate_lods at run time):
##   godot --headless --path game --script res://tools/perf/lod_probe.gd
func _initialize() -> void:
	var kit := RegionSites.new()
	for t: Array in [["cottage", 9254, "whitewash", "shingle"], ["townhouse", 6095, "plank", "reed_thatch"], ["curtain_wall", 212, "", ""]]:
		var p := {"id": "x", "kind": "structure", "type": t[0], "seed": t[1], "pos": Vector2.ZERO, "rot": 0, "y": 0.0,
			"style": {"culture": "hearthfolk", "biome": "lakeland", "wealth": 2}}
		if t[2] != "":
			p["style"]["look"] = {"walls": t[2], "roof": t[3]}
		var a: Array = kit._variant_arrays(RegionSites.part_key(p), kit.prefab(p))[0]
		var n := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		for ang: Array in [[60.0, 25.0], [25.0, 60.0], [0.0, 0.0]]:
			var t0 := Time.get_ticks_msec()
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
			im.generate_lods(ang[0], ang[1], [])
			var row: Array = []
			for k in im.get_surface_lod_count(0):
				row.append("%.3f:%d" % [im.get_surface_lod_size(0, k), im.get_surface_lod_indices(0, k).size() / 3])
			print("LOD %s %s: %d tris, %d verts, lods %s, %d ms" % [t[0], str(ang), n, (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), str(row), Time.get_ticks_msec() - t0])
	quit()
