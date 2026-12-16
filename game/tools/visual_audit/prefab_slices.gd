extends SceneTree
## Headless look at a voxel-craft prefab: writes orthographic views of its volume as PNG (no renderer needed).
##   godot --headless --path game --script res://tools/visual_audit/prefab_slices.gd -- kind=tavern_hall seed=11 out=<dir> [scale=3]
## Views: front (looking -Z), east side (looking -X), back (looking +Z), plan cut at cut_y (voxels above ground,
## default 20), section cut at cut_z (default 0, looking -Z) and section cut at cut_x (looking +X). Nearer voxels
## are lighter; voxel colours are the palette's.

func _initialize() -> void:
	var kind := "tavern_hall"
	var sd := 11
	var out := "user://prefab_slices"
	var sc := 3
	var cut_y := 20
	var cut_z := 0
	var cut_x := 0
	var structure := false
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"kind": kind = kv[1]
			"seed": sd = int(kv[1])
			"out": out = kv[1]
			"scale": sc = int(kv[1])
			"cut_y": cut_y = int(kv[1])
			"cut_z": cut_z = int(kv[1])
			"cut_x": cut_x = int(kv[1])
			"structure": structure = kv[1] == "1"
	DirAccess.make_dir_recursive_absolute(out)
	var craft: RefCounted = load("res://world/grammar/voxel_craft.gd").new()
	var pf: Dictionary = craft.call("build_prop", kind, sd)
	var vol: VoxelVolume = pf["vol"]
	var gy := int(pf.get("gy", 8))
	var sz := vol.get_size()
	var data := vol.get_data()
	var pal: VoxelPalette = craft.get("pal")
	var cols := {}
	var cx := sz.x / 2
	var cz := sz.z / 2
	var get := func(x: int, y: int, z: int) -> int:
		if x < 0 or y < 0 or z < 0 or x >= sz.x or y >= sz.y or z >= sz.z:
			return 0
		return data[x + sz.x * (z + sz.z * y)]
	var colour := func(id_v: int) -> Color:
		if not cols.has(id_v):
			cols[id_v] = (pal.get("_entries")[id_v] as Array)[0] as Color
		return cols[id_v]
	# view(name, w, h, sampler(u, v) -> [id, depth 0..1])
	var views := {
		"front": [sz.x, sz.y, func(u: int, v: int) -> Array:
			for d in sz.z:
				var i: int = get.call(u, v, sz.z - 1 - d)
				if i != 0:
					return [i, float(d) / float(sz.z)]
			return [0, 1.0]],
		"back": [sz.x, sz.y, func(u: int, v: int) -> Array:
			for d in sz.z:
				var i: int = get.call(sz.x - 1 - u, v, d)
				if i != 0:
					return [i, float(d) / float(sz.z)]
			return [0, 1.0]],
		"east": [sz.z, sz.y, func(u: int, v: int) -> Array:
			for d in sz.x:
				var i: int = get.call(sz.x - 1 - d, v, sz.z - 1 - u)
				if i != 0:
					return [i, float(d) / float(sz.x)]
			return [0, 1.0]],
		"plan": [sz.x, sz.z, func(u: int, v: int) -> Array:
			for d in range(0, gy + cut_y + 1):
				var i: int = get.call(u, gy + cut_y - d, v)
				if i != 0:
					return [i, float(d) / float(gy + cut_y + 1)]
			return [0, 1.0]],
		"section_z": [sz.x, sz.y, func(u: int, v: int) -> Array:
			for d in range(0, cz + cut_z + 1):
				var i: int = get.call(u, v, cz + cut_z - d)
				if i != 0:
					return [i, float(d) / float(sz.z)]
			return [0, 1.0]],
		"section_x": [sz.z, sz.y, func(u: int, v: int) -> Array:
			for d in range(0, sz.x - (cx + cut_x)):
				var i: int = get.call(cx + cut_x + d, v, u)
				if i != 0:
					return [i, float(d) / float(sz.x)]
			return [0, 1.0]],
	}
	for vn: String in views:
		var w: int = views[vn][0]
		var h: int = views[vn][1]
		var smp: Callable = views[vn][2]
		var img := Image.create(w * sc, h * sc, false, Image.FORMAT_RGB8)
		for v in h:
			for u in w:
				var r: Array = smp.call(u, v)
				var c := Color(0.62, 0.74, 0.86)
				if int(r[0]) != 0:
					c = (colour.call(int(r[0])) as Color) * (1.0 - 0.55 * float(r[1]))
					c.a = 1.0
				var py := (h - 1 - v) if vn != "plan" else v
				img.fill_rect(Rect2i(u * sc, py * sc, sc, sc), c)
		img.save_png("%s/%s_%s.png" % [out, kind, vn])
	print("prefab_slices: %s seed %d size %s lights %d -> %s" % [kind, sd, str(sz), (pf["lights"] as Array).size(), out])
	quit()
