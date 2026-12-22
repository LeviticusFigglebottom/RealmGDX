extends SceneTree
## P1 perf: what a town house is made of and what its far forms save: whole, without its rooms (HouseShell), that in
## coarse voxels (VoxelCraftJob.halved), and the plain faces a shadow needs (VoxelVolume.build_collision of the shell).
##   godot --headless --path game --script res://tools/perf/lod_probe.gd
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
const S := Craft.S


static func _n(m: ArrayMesh) -> String:
	var v := 0
	var t := 0
	for si in m.get_surface_count():
		v += m.surface_get_array_len(si)
		t += m.surface_get_array_index_len(si) / 3
	return "%6d verts %6d tris" % [v, t]


func _initialize() -> void:
	var craft := Craft.new()
	for t: Array in [["cottage", 9254, "whitewash", "shingle"], ["townhouse", 6095, "plank", "reed_thatch"], ["shop_house", 9449, "oak", "thatch_steep"], ["croft", 10658, "plank", "bark"],
			["curtain_wall", 212, "", ""], ["wall_tower", 212, "", ""], ["chapel", 102, "", ""]]:
		var style := {"culture": "hearthfolk", "biome": "lakeland", "wealth": 2}
		if t[2] != "":
			style["look"] = {"walls": t[2], "roof": t[3]}
		var g: Dictionary = craft.grow_structure(t[0], t[1], style)
		var vol: VoxelVolume = g["vol"]
		var vs := vol.get_size()
		var full := Craft.mesh_of(vol, Vector2i.ZERO, Vector2i(vs.x, vs.z), S, Vector3.ZERO)
		var st := {}
		var shell := HouseShell.closed(vol, func(v: VoxelVolume) -> void: Job.palette_like(v, g, style), st)
		var sm := Craft.mesh_of(shell, Vector2i.ZERO, Vector2i(vs.x, vs.z), S, Vector3.ZERO)
		shell.set_meta(&"m4_palette", vol.get_meta(&"m4_palette")) if vol.has_meta(&"m4_palette") else null
		var half := Job.halved({"vol": shell, "meta": g["meta"]}, style)
		half.set_palette_entry(HouseShell.FILL_ID, HouseShell.FILL, 0.0, false)
		var hs := half.get_size()
		var cm := Craft.mesh_of(half, Vector2i.ZERO, Vector2i(hs.x, hs.z), S * 2.0, Vector3.ZERO)
		var sh: PackedVector3Array = shell.build_collision(Vector2i.ZERO, Vector2i(vs.x, vs.z), S, Vector3.ZERO)
		print("SHELL %-12s whole %s; shell %s; coarse shell %s; shadow %6d tris; rooms %d of %d cells, %.0f ms" % [t[0], _n(full), _n(sm), _n(cm), sh.size() / 3, st["rooms"], st["cells"], st["ms"]])
	quit()
