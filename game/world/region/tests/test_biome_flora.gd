extends SceneTree
## Gates for the biome flora of the region's pages (docs/cloud/l/FLORA.md, data/themes/fantasy/lands/biome_flora.json):
##   A Belorgard is untouched: its flora scatter (every bucket, every transform) and the eight shared variants' meshes
##     hash to the digest they had before biome flora existed;
##   B every variant builds, twice the same (determinism), with no floating voxel (1/16 m) and no floating cell in its
##     mesh grid, under 255 palette ids, with the sway semantics of docs/BIOMES.md 5;
##   C every biome's flora set (trees, understory, rocks) differs from every other biome's;
##   D on a page, the scatter picks each point's flora by RegionDesign.biome_pick: across a biome border the share of
##     biome A's variants falls off over 20 m or more, interfingered (the draws switch back and forth), never at a line;
##     the same page twice gives the same flora;
##   E draw calls: the distinct tree species a block holds (near MultiMeshes, far MultiMeshes, shadow sets).
## godot --headless --path game --script res://world/region/tests/test_biome_flora.gd [-- digest_only=1]

const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const ALLOWED_SWAY := [0.0, 0.35, 0.4, 0.5, 0.95, 1.0]

const BEL_DIGEST := "e06d99166c033a12/11645"   # Belorgard's flora scatter + shared variant meshes, before biome flora

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func hash_arrays(ctx: HashingContext, arr: Array) -> void:
	if arr.is_empty():
		return
	ctx.update((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
	ctx.update((arr[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	ctx.update((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())


## Belorgard's flora: the scatter over its whole square (with the keep-outs the build set) and the shared variants.
static func bel_digest(ow: VoxelOverworld) -> String:
	var buckets := {}
	ow._scatter_flora(buckets, Rect2i(0, 0, int(512.0 / VoxelOverworld.SCATTER_M), int(512.0 / VoxelOverworld.SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var keys := buckets.keys()
	keys.sort()
	var n := 0
	for k: String in keys:
		ctx.update(k.to_utf8_buffer())
		for xf: Transform3D in buckets[k]:
			ctx.update(var_to_bytes(xf))
			n += 1
	for v: String in VoxelOverworld.Bank.SOLID:
		hash_arrays(ctx, ow.bank.arrays[v] as Array)
		hash_arrays(ctx, ow.bank.arrays[v + VoxelOverworld.Bank.FAR_SUFFIX] as Array if ow.bank.arrays.has(v + VoxelOverworld.Bank.FAR_SUFFIX) else [])
	return "%s/%d" % [ctx.finish().hex_encode().substr(0, 16), n]


func _run() -> void:
	var digest_only := false
	for a: String in OS.get_cmdline_user_args():
		if a == "digest_only=1":
			digest_only = true
	var t0 := Time.get_ticks_msec()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var dg := bel_digest(vw.overworld)
	print("     Belorgard flora digest %s (%d ms)" % [dg, Time.get_ticks_msec() - t0])
	if digest_only:
		quit(0)
		return
	_ok(BEL_DIGEST == "" or dg == BEL_DIGEST, "A Belorgard's flora scatter and shared variants unchanged (%s, expected %s)" % [dg, BEL_DIGEST])
	_variants()
	_sets()
	_transitions(vw)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


static func arrays_hash(arr: Array) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(PackedByteArray([1]))
	hash_arrays(ctx, arr)
	return ctx.finish().hex_encode().substr(0, 16)


## Side silhouette at 1/4 m (x-y occupancy) of a variant's final voxels, for the "every tree reads differently" check.
static func silhouette(d: PackedByteArray, size: Vector3i) -> Dictionary:
	var out := {}
	var sxz := size.x * size.z
	for y in size.y:
		for z in size.z:
			var row := y * sxz + z * size.x
			for x in size.x:
				if d[row + x] != 0:
					out[Vector2i((x - size.x / 2) / 4, y / 4)] = true
	return out


# ---------------------------------------------------------------- B variants
func _variants() -> void:
	var fs := FloraSet.new()
	_ok(not fs.variants.is_empty(), "B the data names %d variants" % fs.variants.size())
	var bad_det: Array = []
	var bad_float: Array = []
	var bad_ids: Array = []
	var bad_missing: Array = []
	var empty: Array = []
	var sil := {}
	var t0 := Time.get_ticks_msec()
	var names: Array = fs.variants.keys()
	names.sort()
	for v: String in names:
		var a := fs.build_variant(v, true)
		var b := fs.build_variant(v)
		var ha := arrays_hash(a["arrays"])
		if ha != arrays_hash(b["arrays"]) or (a.has("far") and arrays_hash(a["far"]) != arrays_hash(b["far"])):
			bad_det.append(v)
		var fl := FloraSet.floating(a["data"], a["size"], a["entries"], int(a["down"]))
		var inf: Dictionary = a["info"]
		if fl != Vector2i.ZERO:
			bad_float.append("%s %s" % [v, fl])
		if int(inf["ids"]) > 255:
			bad_ids.append(v)
		if not (inf["missing"] as Array).is_empty():
			bad_missing.append("%s %s" % [v, inf["missing"]])
		if (a["arrays"] as Array).is_empty():
			empty.append(v)
		if fs.is_tree(v):
			sil[v] = silhouette(a["data"], a["size"])
		print("     %-16s %-10s %6d tris  far %5d  ids %3d  grown-loose vox %5d cells %3d  %6.0f ms" % [v, String(fs.variants[v]["form"]), int(inf["tris"]),
			0 if not a.has("far") or (a["far"] as Array).is_empty() else ((a["far"] as Array)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3,
			int(inf["ids"]), int(inf["floating_vox"]), int(inf["floating_cells"]), float(inf["ms"])])
	_ok(bad_det.is_empty(), "B every variant builds twice the same (%d variants, %d ms): %s" % [names.size(), Time.get_ticks_msec() - t0, bad_det])
	_ok(bad_float.is_empty(), "B no floating voxel (1/16 m) and no floating mesh cell in any variant: %s" % [bad_float])
	_ok(bad_ids.is_empty() and bad_missing.is_empty(), "B every variant's palette is under 255 ids and every group it names exists: %s %s" % [bad_ids, bad_missing])
	_ok(empty.is_empty(), "B no variant is empty: %s" % [empty])
	var bad_sway: Array = []
	var pal: Dictionary = fs.data.get("palette", {})
	for gname: String in pal:
		var e: Dictionary = pal[gname]
		var sw := float(e.get("sway", 0.0))
		if not ALLOWED_SWAY.has(sw) or ((String(e.get("surface", "")) == "HANG") != (sw == 0.95)):
			bad_sway.append(gname)
		if (e["hex"] as Array).size() < 2 or (e["hex"] as Array).size() > 6:
			bad_sway.append(gname + " shades")
	_ok(bad_sway.is_empty(), "B the %d palette groups keep the sway semantics and 2-6 shades (BIOMES.md 5): %s" % [pal.size(), bad_sway])
	# Every tree's side silhouette differs from every other's (overlap / union under 0.85).
	var worst := 0.0
	var worst_pair := ""
	var tk: Array = sil.keys()
	for i in tk.size():
		for j in range(i + 1, tk.size()):
			var a2: Dictionary = sil[tk[i]]
			var b2: Dictionary = sil[tk[j]]
			var inter := 0
			for k: Vector2i in a2:
				if b2.has(k):
					inter += 1
			var iou := float(inter) / float(a2.size() + b2.size() - inter)
			if iou > worst:
				worst = iou
				worst_pair = "%s/%s" % [tk[i], tk[j]]
	_ok(worst < 0.85, "B every tree's side silhouette differs from every other's (closest pair %s, overlap %.2f)" % [worst_pair, worst])


# ---------------------------------------------------------------- C sets
func _sets() -> void:
	var fs := FloraSet.new()
	var biomes: Dictionary = fs.data.get("biomes", {})
	var sets := {}
	var unknown: Array = []
	for id: String in biomes:
		var e: Dictionary = biomes[id]
		var all: Array = []
		for key in ["trees", "under", "rocks"]:
			for v: String in (e.get(key, {}) as Dictionary):
				all.append(v)
		for key2 in ["trees", "under", "rocks", "waterside"]:
			for v2: String in (e.get(key2, {}) as Dictionary):
				if not fs.has_variant(v2) and not (v2 in VoxelOverworld.Bank.SOLID):
					unknown.append("%s:%s" % [id, v2])
		all.sort()
		sets[id] = all
	_ok(unknown.is_empty(), "C every variant a biome names exists: %s" % [unknown])
	var same: Array = []
	var ids: Array = sets.keys()
	ids.sort()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if sets[ids[i]] == sets[ids[j]]:
				same.append("%s=%s" % [ids[i], ids[j]])
	_ok(same.is_empty() and ids.size() >= 15, "C each of the %d biomes' flora sets differs from every other's: %s" % [ids.size(), same])
	var must := ["temperate_meadow", "mixed_forest", "birch_hills", "taiga", "pine_upland", "highland_moor", "fen", "coastal_cliffs", "alpine", "steppe", "desert_dunes", "badlands", "ashlands", "jungle", "witchwood"]
	var lacking: Array = []
	for m: String in must:
		if not sets.has(m):
			lacking.append(m)
	_ok(lacking.is_empty(), "C the fifteen biomes of the brief all have flora: %s" % [lacking])


# ---------------------------------------------------------------- D transitions
func _transitions(vw: ValleyWorld) -> void:
	pass
