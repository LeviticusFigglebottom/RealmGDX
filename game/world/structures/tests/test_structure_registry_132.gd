extends SceneTree
## Historic Unified 132 / 132 Structure Registry Full-Catalog Proof Suite (Gates R1-R5).
##
## Run TWICE after `--import` to prove 100% bit-identical SHA-256 DETERMINISTIC_DIGEST across ALL 132 builds:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/structures/tests/test_structure_registry_132.gd
##
## Gates verified:
##   R1. Exact 1-to-1 Bijection: verify_catalog_coverage() proves catalog_count == 132, implemented_count == 132,
##       missing == [], orphans == [], duplicates == [], by_rollout == {M3:5, M4:13, M5:15, M7:16, M8:45, M9:2, M12:36},
##       and exact dark:true parity (18/18).
##   R2. Build ALL 132 / 132 Structures: iterates every single catalog structure ID in sorted order via
##       StructureRegistry.build(id, spec, vol, pal, seed), verifying ok == true, voxel_count > 0, pal < 255,
##       0 floaters, 0 lot overflow, and 132 / 132 pairwise distinct voxel geometry hashes!
##   R3. Cross-Rollout Multi-Builder Shared Palette Coexistence: builds a representative town square spanning
##       ALL 7 ROLLOUTS / ALL 9 BUILDERS simultaneously on ONE shared VoxelVolume (M3 + M4 + M5 + M7 + M8A +
##       M8B + M9 + M12A + M12B), proving palette_count < 255 and 0 ID collisions in both M3-first & M4-first order!
##   R4. Optional `furnish := true` Interior Hook: verifies StructureRegistry.build(&"cottage", ..., true)
##       furnishes the interior via InteriorKitAssembler with 0 floaters, 0 overflow, pal < 255, walkable corridor,
##       and distinct voxel hash vs unfurnished; plus farmstead & safe no-op on open-air well.
##   R5. Negative Controls & Static Hygiene: unknown ID & null/empty volume return ok=false cleanly;
##       injected floater & lot-overflow negative controls caught; static scan proves 0 raw keys,
##       0 player singletons, 0 bare RNG, 0 var_to_bytes, 0 to_dict/from_dict.

const MARGIN := 16
const PAD_Y := 16

var _passed := 0
var _failed := 0
var _digest_ctx: HashingContext = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("VoxelVolume GDExtension not loaded; run --headless --import first.")
		quit(1)
		return

	_digest_ctx = HashingContext.new()
	_digest_ctx.start(HashingContext.HASH_SHA256)
	var t0 := Time.get_ticks_msec()
	print("=== UNIFIED 132 / 132 STRUCTURE REGISTRY FULL-CATALOG PROOF SUITE (R1-R5) ===")

	_gate_r1_exact_bijection()
	_gate_r2_build_all_132_structures()
	_gate_r3_cross_rollout_shared_palette()
	_gate_r4_optional_furnish_hook()
	_gate_r5_negative_controls_and_hygiene()

	var elapsed := Time.get_ticks_msec() - t0
	var digest_hex := _digest_ctx.finish().hex_encode()
	print("DETERMINISTIC_DIGEST=%s" % digest_hex)
	print("=== STRUCTURE REGISTRY 133/133 SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"
	])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


# ===================================================================== Voxel Audit Helpers

func _solid_table(pal: VoxelPalette) -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	s.fill(0)
	if pal == null:
		return s
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		s[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	return s


func _check_floating(vol: VoxelVolume, solid: PackedByteArray, x0: int, x1: int,
		y0: int, y1: int, z0: int, z1: int, ground_y_max: int) -> Dictionary:
	var vsz := vol.get_size()
	var vsx := vsz.x
	var vszz := vsz.z
	var data := vol.get_data()
	var sy0 := maxi(y0, ground_y_max)
	var sx := x1 - x0
	var sy := y1 - sy0
	var sz := z1 - z0
	if sx <= 0 or sy <= 0 or sz <= 0:
		return {solid_total = 0, grounded = 0, floating = 0, sample = []}

	var n := sx * sy * sz
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var q := PackedInt32Array()
	var solid_total := 0
	var stride_z := sx
	var stride_y := sx * sz

	var slab_sz := vsx * vszz
	var zero_slab := PackedByteArray()
	zero_slab.resize(slab_sz)
	zero_slab.fill(0)
	for y in range(sy0, y1):
		var vy := y * vszz
		if data.slice(vy * vsx, vy * vsx + slab_sz) == zero_slab:
			continue
		var ly_off := (y - sy0) * stride_y
		var is_base := y <= ground_y_max
		for z in range(z0, z1):
			var row_v := vsx * (z + vy) + x0
			var lz_off := ly_off + (z - z0) * stride_z
			for x_i in sx:
				var id := data[row_v + x_i]
				if id == 0 or solid[id] == 0:
					continue
				solid_total += 1
				var idx := lz_off + x_i
				is_s[idx] = 1
				if is_base:
					visited[idx] = 1

	if sy > 1:
		for z_i in sz:
			var row_base := z_i * stride_z
			for x_i in sx:
				var base_idx := row_base + x_i
				if visited[base_idx] == 1:
					var up_idx := base_idx + stride_y
					if is_s[up_idx] == 1 and visited[up_idx] == 0:
						visited[up_idx] = 1
						q.append(up_idx)

	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0:
			var ni := idx - 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1
				q.append(ni)
		if lx + 1 < sx:
			var ni := idx + 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1
				q.append(ni)
		if lz > 0:
			var ni := idx - stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1
				q.append(ni)
		if lz + 1 < sz:
			var ni := idx + stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1
				q.append(ni)
		if ly > 0:
			var ni := idx - stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1
				q.append(ni)
		if ly + 1 < sy:
			var ni := idx + stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1
				q.append(ni)

	var floating := 0
	var sample: Array = []
	for idx in range(stride_y, n):
		if is_s[idx] == 1 and visited[idx] == 0:
			floating += 1
			if sample.size() < 6:
				var rem := idx % stride_y
				sample.append(Vector3i(x0 + (rem % stride_z), sy0 + (idx / stride_y), z0 + (rem / stride_z)))
	return {solid_total = solid_total, grounded = q.size(), floating = floating, sample = sample}


func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var slab_sz := sx * szz
	var outside := 0
	var sample: Array = []
	var y_lo := origin.y - StructureRegistry.GROUND_PAD_DEPTH
	var y_hi := origin.y + lot.y
	var x_lo := origin.x
	var x_hi := origin.x + lot.x
	var z_lo := origin.z
	var z_hi := origin.z + lot.z
	var zero_slab := PackedByteArray()
	zero_slab.resize(slab_sz)
	zero_slab.fill(0)
	var zero_row := PackedByteArray()
	zero_row.resize(sx)
	zero_row.fill(0)
	var zero_l := PackedByteArray()
	zero_l.resize(maxi(0, x_lo))
	zero_l.fill(0)
	var zero_r := PackedByteArray()
	zero_r.resize(maxi(0, sx - x_hi))
	zero_r.fill(0)

	for y in range(0, sz.y):
		var vy := y * szz
		if data.slice(vy * sx, vy * sx + slab_sz) == zero_slab:
			continue
		var y_in := y >= y_lo and y < y_hi
		for z in range(0, sz.z):
			var row_v := sx * (z + vy)
			if not y_in or z < z_lo or z >= z_hi:
				var row := data.slice(row_v, row_v + sx)
				var nz := sx - row.count(0)
				if nz > 0:
					outside += nz
					if sample.size() < 6:
						for x in sx:
							if row[x] != 0:
								sample.append(Vector3i(x, y, z))
								break
				continue
			if x_lo > 0:
				var left_s := data.slice(row_v, row_v + x_lo)
				if left_s != zero_l:
					outside += x_lo - left_s.count(0)
					if sample.size() < 6:
						sample.append(Vector3i(x_lo - 1, y, z))
			if x_hi < sx:
				var right_s := data.slice(row_v + x_hi, row_v + sx)
				if right_s != zero_r:
					outside += (sx - x_hi) - right_s.count(0)
					if sample.size() < 6:
						sample.append(Vector3i(x_hi, y, z))
	return {outside = outside, sample = sample}


# ===================================================================== Gate R1: Exact 133/133 Bijection

func _gate_r1_exact_bijection() -> void:
	print("\n[Gate R1] Exact 132 / 132 Catalog Bijection, Rollouts & Dark-Flag Parity")
	var cov := StructureRegistry.verify_catalog_coverage()
	var expected_rollouts := {"M3": 5, "M4": 13, "M5": 15, "M7": 16, "M8": 45, "M9": 2, "M12": 36}
	var r_match := true
	var got_r: Dictionary = cov.by_rollout
	for k: String in expected_rollouts:
		if int(got_r.get(k, -1)) != int(expected_rollouts[k]):
			r_match = false

	_check(bool(cov.ok), "R1.1: verify_catalog_coverage().ok == true",
		"catalog=%d types_json=%d impl=%d missing=%d orphans=%d dups=%d" % [
			int(cov.catalog_count), int(cov.types_json_count), int(cov.implemented_count),
			(cov.missing as Array).size(), (cov.orphans as Array).size(), (cov.duplicates as Array).size()
		])
	_check(int(cov.catalog_count) == 132 and int(cov.implemented_count) == 132 and (cov.missing as Array).is_empty(),
		"R1.2: Exact 133/133 catalog-to-builder bijection", "missing=%s orphans=%s" % [str(cov.missing), str(cov.orphans)])
	_check(r_match, "R1.3: Exact by_rollout counts {M3:5, M4:13, M5:15, M7:16, M8:45, M9:2, M12:36}",
		"got=%s" % str(got_r))
	_check((cov.dark_mismatch as Array).is_empty() and int(cov.dark_count) == 18 and cov.dark_catalog == cov.dark_implemented,
		"R1.4: Exact dark:true set match (18/18)", "dark_count=%d mismatch=%s" % [int(cov.dark_count), str(cov.dark_mismatch)])

	var catalog := StructureRegistry.load_catalog()
	var all_sorted := StructureRegistry.list_types()
	var m8_list := StructureRegistry.list_types("M8")
	var m12_seats := StructureRegistry.list_types("M12", "seat")
	var api_ok := (
		catalog.size() == 132
		and all_sorted.size() == 132
		and m8_list.size() == 45
		and m12_seats.size() == 5
		and StructureRegistry.has_type(&"cottage")
		and StructureRegistry.has_type(&"citadel")
		and StructureRegistry.builder_for(&"cottage") == &"m3_hamlet"
		and StructureRegistry.builder_for(&"smithy") == &"m4"
		and StructureRegistry.builder_for(&"watchtower") == &"m5"
		and StructureRegistry.builder_for(&"stone_keep") == &"m7"
		and StructureRegistry.builder_for(&"market_hall") == &"m8_town"
		and StructureRegistry.builder_for(&"cathedral") == &"m8_city"
		and StructureRegistry.builder_for(&"academy") == &"m9"
		and StructureRegistry.builder_for(&"covered_bazaar") == &"m12_craft_civic"
		and StructureRegistry.builder_for(&"aqueduct") == &"m12_grand_sacred"
	)
	_check(api_ok, "R1.5: load_catalog / list_types / has_type / builder_for across all 9 builders",
		"total=%d m8=%d m12_seat=%d by_builder=%s" % [all_sorted.size(), m8_list.size(), m12_seats.size(), str(cov.by_builder)])

	_digest_ctx.update(("R1|cat=%d|impl=%d|dark=%d|m8=%d|m12s=%d\n" % [
		int(cov.catalog_count), int(cov.implemented_count), int(cov.dark_count), m8_list.size(), m12_seats.size()
	]).to_utf8_buffer())


# ===================================================================== Gate R2: Build ALL 132 / 132 Structures

func _gate_r2_build_all_132_structures() -> void:
	print("\n[Gate R2] Build ALL 132 / 132 Structure Types (ok, voxels>0, pal<255, 0 floaters, 0 overflow, 133/133 unique hashes)")
	var all_types := StructureRegistry.list_types()
	var seen_hashes := {}
	var dup_hashes: Array[String] = []
	var built_ok := 0
	var total_floaters := 0
	var total_overflow := 0
	var max_pal := 0
	var failures: Array[String] = []

	for i in all_types.size():
		var tid: StringName = all_types[i]
		var seed_val := 1000 + i * 37
		var lot := StructureRegistry.lot_size_for(tid)
		var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
		var vsz := Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2)
		var vol := VoxelVolume.new()
		vol.create(vsz)
		var pal := VoxelPalette.new(&"empty")

		var res := StructureRegistry.build(tid, {biome = &"temperate_meadow", origin = origin}, vol, pal, seed_val, false)
		var pal_sz := (pal.get("_entries") as Array).size()
		max_pal = maxi(max_pal, pal_sz)
		var solid := _solid_table(pal)
		var actual_lot: Vector3i = res.lot_size
		var fl := _check_floating(vol, solid, origin.x, origin.x + actual_lot.x,
			origin.y - StructureRegistry.GROUND_PAD_DEPTH, origin.y + actual_lot.y,
			origin.z, origin.z + actual_lot.z, origin.y - 1)
		var ov := _check_containment(vol, origin, actual_lot)

		var n_float := int(fl.floating)
		var n_ov := int(ov.outside)
		total_floaters += n_float
		total_overflow += n_ov

		var hhex := String(res.hash_hex)
		if hhex != "":
			if seen_hashes.has(hhex):
				dup_hashes.append("%s==%s" % [String(tid), String(seen_hashes[hhex])])
			else:
				seen_hashes[hhex] = tid

		var one_ok := (
			bool(res.ok)
			and int(res.voxel_count) > 0
			and pal_sz > 1 and pal_sz < 255
			and n_float == 0
			and n_ov == 0
			and hhex.length() == 64
		)
		if one_ok:
			built_ok += 1
		else:
			failures.append("%s(ok=%s vox=%d pal=%d fl=%d ov=%d fl_s=%s ov_s=%s)" % [
				String(tid), str(res.ok), int(res.voxel_count), pal_sz, n_float, n_ov, str(fl.sample), str(ov.sample)
			])

		_digest_ctx.update(("R2|%03d|%s|%s|%s|%d|%d|%s\n" % [
			i, String(tid), String(res.builder_key), String(res.rollout),
			int(res.voxel_count), pal_sz, hhex
		]).to_utf8_buffer())

		if (i + 1) % 33 == 0 or i == all_types.size() - 1:
			print("    ... progress %d / %d built (ok=%d float=%d ov=%d max_pal=%d/255)" % [
				i + 1, all_types.size(), built_ok, total_floaters, total_overflow, max_pal
			])

	_check(built_ok == 132, "R2.1: ALL 132 / 132 structures built cleanly (ok, vox>0, pal<255, 0 float, 0 overflow)",
		"ok=%d/132 max_pal=%d/255 float=%d ov=%d%s" % [
			built_ok, max_pal, total_floaters, total_overflow,
			("" if failures.is_empty() else " FAILS=" + "; ".join(failures.slice(0, 6)))
		])
	_check(seen_hashes.size() == 132 and dup_hashes.is_empty(),
		"R2.2: 132 / 132 pairwise distinct architectural voxel hashes",
		"unique=%d/132 dups=%s" % [seen_hashes.size(), str(dup_hashes)])
	_check(total_floaters == 0, "R2.3: Zero floating solid voxels across ALL 132 structures", "total_floaters=%d" % total_floaters)
	_check(total_overflow == 0, "R2.4: Zero lot overflow voxels across ALL 132 structures", "total_overflow=%d" % total_overflow)


# ===================================================================== Gate R3: Cross-Rollout Multi-Builder Shared Palette

func _run_coexistence_square(label: String, placements: Array) -> Dictionary:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(780, 180, 320))
	var shared_pal := VoxelPalette.new(&"empty")
	var first_check_id := -1
	var first_check_col := Color.BLACK
	var all_ok := true
	var counts: Array[String] = []
	var sq_hash_ctx := HashingContext.new()
	sq_hash_ctx.start(HashingContext.HASH_SHA256)

	for idx in placements.size():
		var item: Dictionary = placements[idx]
		var tid: StringName = item.type
		var spec := {
			biome = &"temperate_meadow",
			origin = item.origin,
		}
		if item.has("gore_level"):
			spec["gore_level"] = item.gore_level
		var res := StructureRegistry.build(tid, spec, vol, shared_pal, 3001 + idx * 19, false)
		if idx == 0:
			var p0: VoxelPalette = vol.get_meta(&"m4_palette")
			first_check_id = int(p0.groups[&"ashlar"][0])
			first_check_col = p0.color_of(first_check_id)
		if not bool(res.ok) or int(res.voxel_count) <= 0:
			all_ok = false
		counts.append("%s:%d" % [String(tid), int(res.voxel_count)])
		sq_hash_ctx.update(("%s|%s\n" % [String(tid), String(res.hash_hex)]).to_utf8_buffer())

	var final_pal: VoxelPalette = vol.get_meta(&"m4_palette")
	var pal_n := (final_pal.get("_entries") as Array).size()
	var sync_n := (shared_pal.get("_entries") as Array).size()
	var id_preserved := first_check_id > 0 and first_check_col.is_equal_approx(final_pal.color_of(first_check_id))
	var has_cross_groups := final_pal.groups.has(&"gore") and final_pal.groups.has(&"marble") and final_pal.groups.has(&"copper")
	var sq_hex := sq_hash_ctx.finish().hex_encode()
	_digest_ctx.update(("R3|%s|pal=%d|ok=%s|%s\n" % [label, pal_n, str(all_ok), sq_hex]).to_utf8_buffer())
	return {
		ok = all_ok and id_preserved and has_cross_groups and pal_n < 255 and sync_n == pal_n,
		pal_n = pal_n,
		sync_n = sync_n,
		id_preserved = id_preserved,
		has_cross_groups = has_cross_groups,
		counts = counts,
	}


func _gate_r3_cross_rollout_shared_palette() -> void:
	print("\n[Gate R3] Cross-Rollout Multi-Builder Shared Palette Coexistence (ALL 7 Rollouts / ALL 9 Builders on ONE VoxelVolume)")
	var m3_first := [
		{type = &"cottage",   origin = Vector3i(8, 16, 8)},      # M3 (m3_hamlet)
		{type = &"well",      origin = Vector3i(140, 16, 8)},    # M3 (m3_hamlet kit)
		{type = &"smithy",    origin = Vector3i(230, 16, 8)},    # M4 (m4)
		{type = &"gallows",   origin = Vector3i(360, 16, 8), gore_level = &"full"}, # M5 (m5 + dark/gore)
		{type = &"bakery",    origin = Vector3i(480, 16, 8)},    # M7 (m7 + marble)
		{type = &"cistern",   origin = Vector3i(610, 16, 8)},    # M8A (m8_town)
		{type = &"hermitage", origin = Vector3i(8, 16, 160)},    # M8B (m8_city + copper)
		{type = &"alchemist", origin = Vector3i(140, 16, 160)},  # M9 (m9)
		{type = &"dovecote",  origin = Vector3i(280, 16, 160)},  # M12A (m12_craft_civic)
		{type = &"holy_well", origin = Vector3i(420, 16, 160)},  # M12B (m12_grand_sacred)
	]
	var r_a := _run_coexistence_square("m3_first", m3_first)
	_check(bool(r_a.ok), "R3.1: ALL 7 Rollouts / 9 Builders coexist (M3-first) on ONE VoxelVolume < 255 & 0 ID collisions",
		"pal=%d/255 sync=%d id_ok=%s groups_ok=%s" % [int(r_a.pal_n), int(r_a.sync_n), str(r_a.id_preserved), str(r_a.has_cross_groups)])

	var m4_first := [
		{type = &"granary",   origin = Vector3i(8, 16, 8)},      # M4
		{type = &"gallows",   origin = Vector3i(140, 16, 8), gore_level = &"full"}, # M5
		{type = &"bakery",    origin = Vector3i(260, 16, 8)},    # M7
		{type = &"cistern",   origin = Vector3i(390, 16, 8)},    # M8A
		{type = &"hermitage", origin = Vector3i(530, 16, 8)},    # M8B
		{type = &"alchemist", origin = Vector3i(8, 16, 160)},    # M9
		{type = &"dovecote",  origin = Vector3i(140, 16, 160)},  # M12A
		{type = &"holy_well", origin = Vector3i(280, 16, 160)},  # M12B
		{type = &"cottage",   origin = Vector3i(420, 16, 160)},  # M3
		{type = &"well",      origin = Vector3i(560, 16, 160)},  # M3
	]
	var r_b := _run_coexistence_square("m4_first", m4_first)
	_check(bool(r_b.ok), "R3.2: ALL 7 Rollouts / 9 Builders coexist (M4-first) on ONE VoxelVolume < 255 & 0 ID collisions",
		"pal=%d/255 sync=%d id_ok=%s groups_ok=%s" % [int(r_b.pal_n), int(r_b.sync_n), str(r_b.id_preserved), str(r_b.has_cross_groups)])


# ===================================================================== Gate R4: Optional furnish := true Interior Hook

func _gate_r4_optional_furnish_hook() -> void:
	print("\n[Gate R4] Optional furnish := true InteriorKitAssembler Hook")
	var lot := StructureRegistry.lot_size_for(&"cottage")
	var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vsz := Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2)

	var vol_empty := VoxelVolume.new()
	vol_empty.create(vsz)
	var pal_empty := VoxelPalette.new(&"empty")
	var r_un := StructureRegistry.build(&"cottage", {
		biome = &"temperate_meadow",
		wealth = &"wealthy",
		origin = origin,
	}, vol_empty, pal_empty, 4401, false)

	var vol_furn := VoxelVolume.new()
	vol_furn.create(vsz)
	var pal_furn := VoxelPalette.new(&"empty")
	var r_fn := StructureRegistry.build(&"cottage", {
		biome = &"temperate_meadow",
		wealth = &"wealthy",
		traits = {Bold = 80, Pious = 70},
		origin = origin,
	}, vol_furn, pal_furn, 4401, true)

	var pal_n := (pal_furn.get("_entries") as Array).size()
	var fl_fn := _check_floating(vol_furn, _solid_table(pal_furn), origin.x, origin.x + lot.x,
		origin.y - StructureRegistry.GROUND_PAD_DEPTH, origin.y + lot.y, origin.z, origin.z + lot.z, origin.y - 1)
	var ov_fn := _check_containment(vol_furn, origin, lot)
	var fres: Dictionary = r_fn.furnish_result
	var added_vox := int(r_fn.voxel_count) - int(r_un.voxel_count)
	var cottage_ok := (
		bool(r_un.ok) and not bool(r_un.furnished)
		and bool(r_fn.ok) and bool(r_fn.furnished)
		and int(fres.get("prop_count", 0)) >= 4
		and bool(fres.get("walkable", false))
		and added_vox > 300
		and String(r_fn.hash_hex) != String(r_un.hash_hex)
		and int(fl_fn.floating) == 0
		and int(ov_fn.outside) == 0
		and pal_n < 255
	)
	_check(cottage_ok, "R4.1: StructureRegistry.build(&'cottage', ..., furnish=true) via InteriorKitAssembler",
		"props=%d added_vox=%d walkable=%s float=%d ov=%d pal=%d/255" % [
			int(fres.get("prop_count", 0)), added_vox, str(fres.get("walkable", false)),
			int(fl_fn.floating), int(ov_fn.outside), pal_n
		])

	# Also verify furnish=true on farmstead (0 floaters) and safe non-room no-op on well.
	var lot_f := StructureRegistry.lot_size_for(&"farmstead")
	var vol_fm := VoxelVolume.new()
	vol_fm.create(Vector3i(lot_f.x + MARGIN * 2, lot_f.y + PAD_Y + 8, lot_f.z + MARGIN * 2))
	var pal_fm := VoxelPalette.new(&"empty")
	var r_fm := StructureRegistry.build(&"farmstead", {biome = &"mixed_forest", origin = origin}, vol_fm, pal_fm, 4402, true)
	var fl_fm := _check_floating(vol_fm, _solid_table(pal_fm), origin.x, origin.x + lot_f.x,
		origin.y - StructureRegistry.GROUND_PAD_DEPTH, origin.y + lot_f.y, origin.z, origin.z + lot_f.z, origin.y - 1)
	_check(bool(r_fm.ok) and bool(r_fm.furnished) and int(fl_fm.floating) == 0 and (pal_fm.get("_entries") as Array).size() < 255,
		"R4.2: StructureRegistry.build(&'farmstead', ..., furnish=true) succeeds with 0 floaters",
		"props=%d float=%d pal=%d/255" % [int((r_fm.furnish_result as Dictionary).get("prop_count", 0)), int(fl_fm.floating), (pal_fm.get("_entries") as Array).size()])

	var lot_w := StructureRegistry.lot_size_for(&"well")
	var vol_w := VoxelVolume.new()
	vol_w.create(Vector3i(lot_w.x + MARGIN * 2, lot_w.y + PAD_Y + 8, lot_w.z + MARGIN * 2))
	var r_w := StructureRegistry.build(&"well", {biome = &"temperate_meadow", origin = origin}, vol_w, null, 4403, true)
	_check(bool(r_w.ok) and not bool(r_w.furnished),
		"R4.3: Open-air structure (&'well') safely skips furnishing without error", "ok=%s furnished=%s" % [str(r_w.ok), str(r_w.furnished)])

	_digest_ctx.update(("R4|un=%s|fn=%s|fm=%s|w=%s\n" % [
		String(r_un.hash_hex), String(r_fn.hash_hex), String(r_fm.hash_hex), String(r_w.hash_hex)
	]).to_utf8_buffer())


# ===================================================================== Gate R5: Negative Controls & Static Hygiene

func _gate_r5_negative_controls_and_hygiene() -> void:
	print("\n[Gate R5] Negative Controls & Static Hygiene Lint")
	var vol := VoxelVolume.new()
	vol.create(Vector3i(64, 64, 64))
	var r_bad_id := StructureRegistry.build(&"nonexistent_ziggurat", {}, vol, null, 1, false)
	var r_empty_id := StructureRegistry.build(&"", {}, vol, null, 1, false)
	var r_null_vol := StructureRegistry.build(&"cottage", {}, null, null, 1, false)
	var empty_vol := VoxelVolume.new()
	var r_zero_vol := StructureRegistry.build(&"cottage", {}, empty_vol, null, 1, false)
	var plan_bad: Variant = StructureRegistry.plan_for(&"nonexistent_ziggurat", {})

	var neg_api_ok := (
		not StructureRegistry.has_type(&"nonexistent_ziggurat")
		and StructureRegistry.builder_for(&"nonexistent_ziggurat") == &""
		and (plan_bad is Dictionary and (plan_bad as Dictionary).is_empty())
		and not bool(r_bad_id.ok)
		and not bool(r_empty_id.ok)
		and not bool(r_null_vol.ok)
		and not bool(r_zero_vol.ok)
	)
	_check(neg_api_ok, "R5.1 NegControl: unknown IDs & null/empty volumes fail cleanly (ok=false, 0 crash)",
		"err_bad=%s err_null=%s" % [String(r_bad_id.get("error", "")), String(r_null_vol.get("error", ""))])

	# Detector negative controls: inject 1 floating voxel & 1 out-of-lot voxel and prove our detectors catch them!
	var lot_nc := StructureRegistry.lot_size_for(&"well")
	var orig_nc := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vol_nc := VoxelVolume.new()
	vol_nc.create(Vector3i(lot_nc.x + MARGIN * 2, lot_nc.y + PAD_Y + 8, lot_nc.z + MARGIN * 2))
	var pal_nc := VoxelPalette.new(&"empty")
	StructureRegistry.build(&"well", {origin = orig_nc}, vol_nc, pal_nc, 99, false)
	var solid_id := int(pal_nc.groups[&"ashlar"][0])
	vol_nc.set_voxel(orig_nc.x + 6, orig_nc.y + 60, orig_nc.z + 6, solid_id)   # floating!
	vol_nc.set_voxel(2, orig_nc.y + 4, 2, solid_id)                             # out-of-lot!
	var fl_nc := _check_floating(vol_nc, _solid_table(pal_nc), orig_nc.x, orig_nc.x + lot_nc.x,
		orig_nc.y - StructureRegistry.GROUND_PAD_DEPTH, orig_nc.y + lot_nc.y, orig_nc.z, orig_nc.z + lot_nc.z, orig_nc.y - 1)
	var ov_nc := _check_containment(vol_nc, orig_nc, lot_nc)
	_check(int(fl_nc.floating) >= 1 and int(ov_nc.outside) >= 1,
		"R5.2 NegControl: floater & lot-overflow detectors catch injected violations",
		"caught_float=%d caught_ov=%d" % [int(fl_nc.floating), int(ov_nc.outside)])

	# Static Hygiene Scan across owned registry & tool scripts (0 raw keys, 0 singletons, 0 bare RNG, 0 var_to_bytes, 0 to_dict/from_dict).
	var scan_paths: Array[String] = [
		ProjectSettings.globalize_path("res://world/structures/structure_registry.gd"),
		ProjectSettings.globalize_path("res://world/structures/tests/test_structure_registry_132.gd"),
		ProjectSettings.globalize_path("res://world/structures/tools/capture_132_poster.gd"),
	]
	var rng_key_re := RegEx.new()
	rng_key_re.compile("\\b(" + "rand" + "f|" + "rand" + "i|" + "rand" + "f_range|" + "rand" + "i_range|"
		+ "rand" + "omize|" + "rand" + "fn|" + "RandomNumber" + "Generator|"
		+ "KEY" + "_[A-Z0-9_]+|" + "MOUSE_" + "BUTTON_[A-Z0-9_]+)\\b")
	var dict_re := RegEx.new()
	dict_re.compile("\\bfunc\\s+(" + "to_" + "dict|" + "from_" + "dict)\\b")
	var forbidden: Array[String] = [
		"Pla" + "yer.",
		"/root/" + "Player",
		"get_" + "player(",
		"get_first_node_" + "in_group",
		"var_to_" + "bytes",
		"store_" + "var",
	]
	var hits: Array[String] = []
	var scanned := 0
	for fp: String in scan_paths:
		if not FileAccess.file_exists(fp):
			continue
		scanned += 1
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li].split("#")[0].strip_edges()
			if ln == "":
				continue
			if rng_key_re.search(ln) != null:
				hits.append("%s:%d forbidden RNG/KEY/MOUSE" % [fp.get_file(), li + 1])
			if dict_re.search(ln) != null:
				hits.append("%s:%d forbidden to_dict/from_dict" % [fp.get_file(), li + 1])
			for pat: String in forbidden:
				if ln.find(pat) >= 0:
					hits.append("%s:%d matched '%s'" % [fp.get_file(), li + 1, pat])
	_check(hits.is_empty() and scanned >= 2,
		"R5.3 Static Hygiene: 0 raw keys, 0 singletons, 0 bare RNG, 0 binary-var serialization, 0 dict-codec hooks",
		"scanned=%d files, hits=%d%s" % [scanned, hits.size(), ("" if hits.is_empty() else " [" + "; ".join(hits) + "]")])
	_digest_ctx.update(("R5|neg=%s|det=%d:%d|hyg=%d\n" % [str(neg_api_ok), int(fl_nc.floating), int(ov_nc.outside), hits.size()]).to_utf8_buffer())
