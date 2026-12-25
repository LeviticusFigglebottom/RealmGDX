extends SceneTree
## b-load: the faster valley load paths give the same results as the plain ones (no scene, no renderer):
##   godot --headless --path game --script res://tests/world/test_load_paths.gd
## (a) ValleyLandscapeBuilder._vnoise (hash written out inline) equals the four-_hash2-call form bit for bit.
## (b) The 2 m landscape grid built on worker rows equals a serial build of the same samples (heights, river and
##     road distances, road kinds, min and max height).
## (c) The flora bank started early (start() on workers, finish() later) equals a bank built in one call.
## (d) The field and craft cache keys exist in this build (scripts readable as source or as compiled .gdc), and
##     the field key changes with the seed.
## The whole valley (field, landscape grids, collision, meshes, scene tree, dungeon) cold vs cached and old code vs
## new is compared by tools/perf/load_digest_probe.gd (docs/slice/b-load/README.md).

const F := preload("res://world/grammar/voxel_terrain_field.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


static func _ref_vnoise(x: float, z: float, s: int) -> float:
	var ix := int(floor(x))
	var iz := int(floor(z))
	var fx := x - float(ix)
	var fz := z - float(iz)
	var ux := fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
	var uz := fz * fz * fz * (fz * (fz * 6.0 - 15.0) + 10.0)
	var a := ValleyLandscapeBuilder._hash2(ix, iz, s)
	var b := ValleyLandscapeBuilder._hash2(ix + 1, iz, s)
	var c := ValleyLandscapeBuilder._hash2(ix, iz + 1, s)
	var d := ValleyLandscapeBuilder._hash2(ix + 1, iz + 1, s)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


func _run() -> void:
	print("LOAD PATHS -- inline noise, threaded grid, early flora bank, cache keys")
	var t0 := Time.get_ticks_msec()
	# (a) Points on a lattice with odd steps (negatives, fractions, large coordinates, many seeds); no RNG needed.
	var mism := 0
	var n := 0
	for i in 300:
		for j in 100:
			var x := float(i) * 3.731 - 560.0 + float(j) * 0.0137
			var z := float(j) * 7.919 - 410.0 - float(i) * 0.0091
			var s := (i * 131 + j * 7) % 5000 - 200
			n += 1
			if ValleyLandscapeBuilder._vnoise(x, z, s) != _ref_vnoise(x, z, s):
				mism += 1
	_ok(mism == 0, "_vnoise inline equals the _hash2 form on %d points (mismatches %d)" % [n, mism])

	# (b) The 2 m grid.
	var lb := ValleyLandscapeBuilder.new()
	lb.seed_val = 1
	lb._build_splines_and_buckets()
	lb._precompute_terrain_grid()
	var bad := 0
	var lo := 1e9
	var hi := -1e9
	var g := ValleyLandscapeBuilder.GRID_VERTS
	for iz in g:
		var wz := -ValleyLandscapeBuilder.PLAYABLE_HALF_EXTENT + float(iz) * ValleyLandscapeBuilder.CELL_SIZE
		for ix in g:
			var wx := -ValleyLandscapeBuilder.PLAYABLE_HALF_EXTENT + float(ix) * ValleyLandscapeBuilder.CELL_SIZE
			var idx := iz * g + ix
			var h := lb.sample_height(wx, wz)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			var hf := PackedFloat32Array([h])
			var rv := PackedFloat32Array([lb._query_river_info(wx, wz).x])
			var rd := lb._query_road_info(wx, wz)
			var rdf := PackedFloat32Array([rd.x])
			if lb.height_grid[idx] != hf[0] or lb.river_dist_grid[idx] != rv[0] or lb.road_dist_grid[idx] != rdf[0] or lb.road_kind_grid[idx] != int(rd.y):
				bad += 1
	_ok(bad == 0, "threaded 2 m grid equals the serial samples (%d nodes, %d differ)" % [g * g, bad])
	_ok(lb.min_height == lo and lb.max_height == hi, "grid min/max %.4f / %.4f equal the serial ones" % [lb.min_height, lb.max_height])

	# (c) Flora bank, early start vs one call.
	var mat := StandardMaterial3D.new()
	var b1 := Bank.new()
	b1.build(mat)
	var b2 := Bank.new()
	b2.start()
	b2.finish(mat)
	var same := b1.arrays.size() == b2.arrays.size() and b1.arrays.size() > 0
	for k2: String in b1.arrays:
		var a1: Array = b1.arrays[k2]
		var a2: Array = b2.arrays.get(k2, [])
		if a2.size() != a1.size():
			same = false
			continue
		for m in a1.size():
			if var_to_str(a1[m]) != var_to_str(a2[m]):
				same = false
		if var_to_str(b1.boxes.get(k2, [])) != var_to_str(b2.boxes.get(k2, [])) or var_to_str(b1.voxels.get(k2, [])) != var_to_str(b2.voxels.get(k2, [])):
			same = false
	_ok(same, "flora bank started early equals one built in one call (%d variants)" % b1.arrays.size())

	# (d) Cache keys.
	var missing: Array = []
	for p: String in F.CACHE_INPUTS:
		if F.script_key_bytes(p).size() < 64:
			missing.append(p)
	_ok(missing.is_empty(), "field cache key inputs readable (%s)" % [", ".join(missing) if not missing.is_empty() else "all %d" % F.CACHE_INPUTS.size()])
	if OS.get_environment("REALM_NO_FIELD_CACHE") == "":
		_ok(CraftJob._sources_hash() != "", "craft cache key exists")
		var f1 := F.new()
		f1.landscape = lb
		f1.seed_val = 1
		var k1 := f1._cache_path([])
		f1.seed_val = 2
		var k2 := f1._cache_path([])
		_ok(k1 != "" and k1 != k2, "field cache key exists and changes with the seed")
	print("LOAD_PATHS passed=%d failed=%d (%d ms)" % [_passed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
