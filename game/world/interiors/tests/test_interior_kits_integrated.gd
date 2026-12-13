extends SceneTree
## Integrated Headless Gate Suite for Procedural Room-Slot Interior Furnishing Kits & Personality Clutter
## (`game/world/interiors/`).
##
## Gates:
##   G0. Canonical `DataRoot` + `data/structures/_vocab.json` room vocabulary contract & static hygiene lint
##       (0 raw keys, 0 player singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict).
##   G1. All 16 `FurnitureOps` × (+Z, +X): 0 floaters, 0 swaying props, rot_diff=true + floating negative control.
##   G2. All 8 room archetypes × 4 cardinal facings (32 builds): 0 floaters, 0 overflow, palette < 255,
##       walkable clearance >= 12w × >= 32h, 4/4 distinct hashes + 6/6 biome variation.
##   G3. Wealth tier variation across all 8 archetypes (`poor != modest != wealthy` hashes + strict
##       monotonic prop counts: poor < modest < wealthy).
##   G4. Personality-driven clutter (`Bold`, `Pious`, `Greedy`, `Kind`, `Ambitious`, `Honest` >= 50):
##       distinct voxel hashes + neutral/sub-threshold negative control skipping extreme props + multi-trait.
##   G5. Live `RigActor` physics walkthrough (doorway -> center -> focal anchor) across all 8 densely
##       furnished rooms (0 falls, 100% arrived) + deliberately blocked doorway negative control!
##   G6. Live furnishing directly inside real `M4StructureBuilder` cottage shells (0 floaters,
##       0 wall/shell overwrites, palette < 255, live RigActor walkthrough through cottage front door!).
##
## Run TWICE after `--import` and assert 100% bit-identical `DETERMINISTIC_DIGEST`:
##   godot --headless --path game --script res://world/interiors/tests/test_interior_kits_integrated.gd

const VOX := 1.0 / 16.0
const MARGIN := 12
const PAD_Y := 16

var _passed := 0
var _failed := 0
var _digest_data := {
	vocab = {},
	ops = {},
	archetype_facings = {},
	biomes = {},
	wealth = {},
	traits = {},
	m4_shell = {},
	controls = {},
}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"VoxelVolume"):
		push_error("VoxelVolume GDExtension not loaded; run --headless --import first.")
		quit(1)
		return
	var t0 := Time.get_ticks_msec()
	print("=== INTERIOR FURNISHING KITS & PERSONALITY CLUTTER GATE SUITE ===")

	_gate_vocab_and_static_hygiene()
	_gate_all_16_furniture_ops()
	_gate_8_archetypes_x4_facings_and_6_biomes()
	_gate_wealth_tier_monotonicity()
	_gate_personality_clutter_and_neg_control()
	await _gate_live_rig_actor_walkthroughs()
	await _gate_live_m4_cottage_shell_furnishing()

	var elapsed := Time.get_ticks_msec() - t0
	var digest := RealmRng.hash_variant(_digest_data)
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


# ===================================================================== helpers

func _solid_table(pal: VoxelPalette) -> PackedByteArray:
	var s := PackedByteArray()
	s.resize(256)
	s.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		s[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	return s


func _hash_volume(vol: VoxelVolume) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(vol.get_data())
	return ctx.finish().hex_encode()


func _build_padded_room(spec: Dictionary) -> Dictionary:
	var plan := InteriorKitAssembler.plan_room(spec)
	var lot: Vector3i = plan.lot_size
	var origin := Vector3i(MARGIN, PAD_Y, MARGIN)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(lot.x + MARGIN * 2, lot.y + PAD_Y + 8, lot.z + MARGIN * 2))
	var res := InteriorKitAssembler.build_room(plan, vol, origin)
	return {plan = plan, vol = vol, origin = origin, lot = lot, res = res}


func _check_floating(vol: VoxelVolume, solid: PackedByteArray, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, ground_y_max: int) -> Dictionary:
	var vsz := vol.get_size()
	var vsx := vsz.x
	var vszz := vsz.z
	var data := vol.get_data()
	var ys := maxi(y0, ground_y_max)
	if ys >= y1:
		return {solid_total = 0, grounded = 0, floating = 0, sample = []}
	var sx := x1 - x0
	var sy := y1 - ys
	var sz := z1 - z0
	var n := sx * sy * sz
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var solid_above := 0
	var stride_z := sx
	var stride_y := sx * sz

	for y in range(ys, y1):
		var vy := y * vszz
		var ly_off := (y - ys) * stride_y
		var grounded_layer := y <= ground_y_max
		for z in range(z0, z1):
			var row_v := vsx * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				var id := data[x + row_v]
				if id == 0 or solid[id] == 0:
					continue
				var idx := lz_off + (x - x0)
				is_s[idx] = 1
				if grounded_layer:
					visited[idx] = 1
				else:
					solid_above += 1

	var q := PackedInt32Array()
	q.resize(solid_above)
	var q_tail := 0
	if ys <= ground_y_max and sy > 1:
		for idx in stride_y:
			if is_s[idx] == 1:
				var up := idx + stride_y
				if is_s[up] == 1 and visited[up] == 0:
					visited[up] = 1
					q[q_tail] = up
					q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0:
			var ni := idx - 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if lx + 1 < sx:
			var ni := idx + 1
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if lz > 0:
			var ni := idx - stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if lz + 1 < sz:
			var ni := idx + stride_z
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if ly > 0:
			var ni := idx - stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if ly + 1 < sy:
			var ni := idx + stride_y
			if visited[ni] == 0 and is_s[ni] == 1:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	var floating := 0
	var sample: Array = []
	for idx in range(stride_y if ys <= ground_y_max else 0, n):
		if is_s[idx] == 1 and visited[idx] == 0:
			floating += 1
			if sample.size() < 8:
				var rem := idx % stride_y
				sample.append(Vector3i(x0 + (rem % stride_z), ys + (idx / stride_y), z0 + (rem / stride_z)))
	return {solid_total = solid_above, grounded = q_tail, floating = floating, sample = sample}


func _check_containment(vol: VoxelVolume, origin: Vector3i, lot: Vector3i) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var y_lo := origin.y - InteriorKitAssembler.GROUND_PAD_DEPTH
	var y_hi := origin.y + lot.y
	var x_lo := origin.x
	var x_hi := origin.x + lot.x
	var z_lo := origin.z
	var z_hi := origin.z + lot.z
	for y in range(0, sz.y):
		var y_in := y >= y_lo and y < y_hi
		var vy := y * szz
		for z in range(0, sz.z):
			var yz_in := y_in and z >= z_lo and z < z_hi
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x_lo):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x_hi, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {outside = outside}


func _list_gd_recursive(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(dir_path)
	if da == null:
		return out
	for f: String in da.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in da.get_directories():
		out.append_array(_list_gd_recursive(dir_path.path_join(sub)))
	out.sort()
	return out


# ===================================================================== G0: Vocab Contract & Static Hygiene

func _gate_vocab_and_static_hygiene() -> void:
	print("\n[G0] Canonical _vocab.json Contract & Static Hygiene Lint")
	var vocab := InteriorKitAssembler.load_vocab()
	var schema_ok := String(vocab.get("schema", "")) == "realm-structures-vocab/1"
	var rooms: Dictionary = vocab.get("rooms", {})
	_check(schema_ok and rooms.size() >= 30, "DataRoot loads data/structures/_vocab.json", "schema=%s rooms=%d" % [vocab.get("schema", ""), rooms.size()])

	var all_bound := true
	for arch: StringName in InteriorKitAssembler.ROOM_ARCHETYPES:
		var vs := InteriorKitAssembler.archetype_vocab_spec(arch)
		var ok := bool(vs.primary_exists) and not (vs.kits as Array).is_empty() and not (vs.slots as Dictionary).is_empty()
		if not ok:
			all_bound = false
		_digest_data.vocab[String(arch)] = [vs.primary_room, vs.secondary_rooms, (vs.kits as Array).size()]
	_check(all_bound and InteriorKitAssembler.ROOM_ARCHETYPES.size() == 8,
		"All 8 room archetypes bind cleanly to canonical _vocab.json rooms",
		"archetypes=%d" % InteriorKitAssembler.ROOM_ARCHETYPES.size())

	# Static hygiene lint across ALL scripts under game/world/interiors/**
	var root_dir := ProjectSettings.globalize_path("res://world/interiors")
	var files := _list_gd_recursive(root_dir)
	var rng_re := RegEx.new()
	rng_re.compile("(?<![.\\w])(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\\b")
	var raw_key_re := RegEx.new()
	raw_key_re.compile("(Input\\.is_key_pressed|Input\\.is_physical_key_pressed|InputEventKey|\\bKEY_[A-Z0-9_]+)")
	var ser_re := RegEx.new()
	ser_re.compile("\\b(var_to_bytes|bytes_to_var)\\b|func\\s+(to_dict|from_dict)\\s*\\(")
	var singleton_re := RegEx.new()
	singleton_re.compile("(/root/Player|static\\s+var\\s+(the_)?player\\b|PlayerController\\.(instance|current|singleton)|get_first_node_in_group\\s*\\(&?\"player\")")

	var hits: Array[String] = []
	for fp: String in files:
		if fp.ends_with("test_interior_kits_integrated.gd"):
			continue  # test file defines the regex patterns themselves
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for idx in lines.size():
			var ln := lines[idx].strip_edges()
			if ln.begins_with("#"):
				continue
			if rng_re.search(ln) != null:
				hits.append("%s:%d raw_rng" % [fp.get_file(), idx + 1])
			if raw_key_re.search(ln) != null:
				hits.append("%s:%d raw_key" % [fp.get_file(), idx + 1])
			if ser_re.search(ln) != null:
				hits.append("%s:%d forbidden_ser_or_save_hook" % [fp.get_file(), idx + 1])
			if singleton_re.search(ln) != null:
				hits.append("%s:%d player_singleton" % [fp.get_file(), idx + 1])
	_check(files.size() >= 3 and hits.is_empty(),
		"Static hygiene across game/world/interiors/** (0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict)",
		"files=%d hits=%s" % [files.size(), str(hits)])


# ===================================================================== G1: All 16 FurnitureOps × (+Z, +X)

func _gate_all_16_furniture_ops() -> void:
	print("\n[G1] All 16 FurnitureOps × (+Z, +X) — 0 Floaters, 0 Sway, Rotation Distinctness")
	_check(FurnitureOps.OP_NAMES.size() == 16, "FurnitureOps exposes exactly 16 ops", "count=%d" % FurnitureOps.OP_NAMES.size())
	var prof := M4BiomeData.profile(&"temperate_meadow")
	var pal: VoxelPalette = prof.palette
	var solid := _solid_table(pal)
	var entries: Array = pal.get("_entries")

	for op_name: StringName in FurnitureOps.OP_NAMES:
		var vol_z := VoxelVolume.new()
		vol_z.create(Vector3i(96, 64, 96))
		pal.apply_to(vol_z)
		vol_z.fill_box(Vector3i(0, 0, 0), Vector3i(95, 15, 95), pal.groups[&"plank"][0])
		var res_z := FurnitureOps.place(op_name, vol_z, pal, Vector3i(48, 16, 48), {facing = Vector3i(0, 0, 1), materials = prof.materials, wealth = &"wealthy", seed = 77})
		var fl_z := _check_floating(vol_z, solid, 0, 96, 0, 64, 0, 96, 15)
		var hz := _hash_volume(vol_z)

		# Verify 0 swaying voxels placed above floor
		var sway_hits := 0
		var d_z := vol_z.get_data()
		for y in range(16, 64):
			var yb := y * 96
			for z in 96:
				var rb := 96 * (z + yb)
				for x in 96:
					var id := d_z[x + rb]
					if id != 0 and float(entries[id][1]) > 0.0:
						sway_hits += 1

		var vol_x := VoxelVolume.new()
		vol_x.create(Vector3i(96, 64, 96))
		pal.apply_to(vol_x)
		vol_x.fill_box(Vector3i(0, 0, 0), Vector3i(95, 15, 95), pal.groups[&"plank"][0])
		var res_x := FurnitureOps.place(op_name, vol_x, pal, Vector3i(48, 16, 48), {facing = Vector3i(1, 0, 0), materials = prof.materials, wealth = &"wealthy", seed = 77})
		var fl_x := _check_floating(vol_x, solid, 0, 96, 0, 64, 0, 96, 15)
		var hx := _hash_volume(vol_x)

		var rot_diff := hz != hx
		var ok := int(res_z.voxels) > 20 and int(res_x.voxels) > 20 and int(fl_z.floating) == 0 and int(fl_x.floating) == 0 and sway_hits == 0 and rot_diff
		_digest_data.ops[String(op_name)] = [hz.substr(0, 16), hx.substr(0, 16), int(res_z.voxels)]
		_check(ok, "Op %-24s" % op_name, "vox=%d float(+Z)=%d float(+X)=%d sway=%d rot_diff=%s" % [
			int(res_z.voxels), int(fl_z.floating), int(fl_x.floating), sway_hits, str(rot_diff)])

	# Negative control: inject 1 floating stone voxel -> MUST be detected!
	var vneg := VoxelVolume.new()
	vneg.create(Vector3i(64, 48, 64))
	pal.apply_to(vneg)
	vneg.fill_box(Vector3i(0, 0, 0), Vector3i(63, 15, 63), pal.groups[&"plank"][0])
	FurnitureOps.storage_chest(vneg, pal, Vector3i(32, 16, 32), {materials = prof.materials})
	vneg.set_voxel(32, 36, 32, pal.groups[&"stone"][0])
	var fneg := _check_floating(vneg, solid, 0, 64, 0, 48, 0, 64, 15)
	_check(int(fneg.floating) == 1, "NegControl: floating furniture voxel detected", "floating=%d" % int(fneg.floating))
	_digest_data.controls["floating_voxel"] = int(fneg.floating) == 1


# ===================================================================== G2: 8 Room Archetypes × 4 Facings + 6 Biomes

func _gate_8_archetypes_x4_facings_and_6_biomes() -> void:
	print("\n[G2] All 8 Room Archetypes × 4 Facings (32 builds) + 6 Biomes")
	var ai := 0
	for arch: StringName in InteriorKitAssembler.ROOM_ARCHETYPES:
		ai += 1
		var flt_sum := 0
		var ovf_sum := 0
		var clip_sum := 0
		var pal_max := 0
		var walk_ok := true
		var facing_ok := true
		var hashes := {}
		var h_list: Array[String] = []
		var min_w := 999
		var min_h := 999
		for fac: Vector3i in InteriorKitAssembler.CARDINAL_FACINGS:
			var b := _build_padded_room({
				archetype = arch,
				biome = &"temperate_meadow",
				wealth = &"modest",
				facing = fac,
				seed = 1000 + ai * 31,
			})
			var res: Dictionary = b.res
			var solid := _solid_table(res.palette)
			var fl := _check_floating(b.vol, solid, b.origin.x, b.origin.x + b.lot.x,
					b.origin.y - InteriorKitAssembler.GROUND_PAD_DEPTH, b.origin.y + b.lot.y,
					b.origin.z, b.origin.z + b.lot.z, b.origin.y - 1)
			var ovf := _check_containment(b.vol, b.origin, b.lot)
			flt_sum += int(fl.floating)
			ovf_sum += int(ovf.outside)
			clip_sum += int(res.clipped_attempts)
			pal_max = maxi(pal_max, int(res.palette_count))
			min_w = mini(min_w, int(res.min_corridor_width))
			min_h = mini(min_h, int(res.min_headroom))
			if not bool(res.walkable):
				walk_ok = false
			if Vector3i(res.door_facing) != fac:
				facing_ok = false
			var rh := String(res.hash)
			hashes[rh] = true
			h_list.append(rh.substr(0, 12))
		var ok := flt_sum == 0 and ovf_sum == 0 and clip_sum == 0 and pal_max < 255 and walk_ok and facing_ok and hashes.size() == 4
		_digest_data.archetype_facings[String(arch)] = h_list
		_check(ok, "Room %-18s ×4 facings" % arch, "float=%d ovf=%d pal=%d<255 corr=%dw×%dh distinct=%d/4" % [
			flt_sum, ovf_sum, pal_max, min_w, min_h, hashes.size()])

	# All 6 M4 biomes produce distinct furnished rooms with 0 floaters and palette < 255
	var b_hashes := {}
	var b_flt := 0
	var b_pal_max := 0
	for bid: StringName in M4BiomeData.M4_BIOMES:
		var b := _build_padded_room({
			archetype = &"cottage_living",
			biome = bid,
			wealth = &"modest",
			facing = Vector3i(0, 0, 1),
			seed = 2026,
		})
		var res: Dictionary = b.res
		var solid := _solid_table(res.palette)
		var fl := _check_floating(b.vol, solid, b.origin.x, b.origin.x + b.lot.x,
				b.origin.y - InteriorKitAssembler.GROUND_PAD_DEPTH, b.origin.y + b.lot.y,
				b.origin.z, b.origin.z + b.lot.z, b.origin.y - 1)
		b_flt += int(fl.floating)
		b_pal_max = maxi(b_pal_max, int(res.palette_count))
		var rh := String(res.hash)
		b_hashes[rh] = true
		_digest_data.biomes[String(bid)] = rh.substr(0, 16)
	_check(b_hashes.size() == 6 and b_flt == 0 and b_pal_max < 255,
		"All 6 M4 biomes produce pairwise-distinct furnished interiors",
		"distinct=%d/6 float=%d max_pal=%d<255" % [b_hashes.size(), b_flt, b_pal_max])


# ===================================================================== G3: Wealth Tier Variation & Monotonicity

func _gate_wealth_tier_monotonicity() -> void:
	print("\n[G3] Wealth Tier Variation (poor != modest != wealthy) & Prop Count Monotonicity")
	var idx := 0
	for arch: StringName in InteriorKitAssembler.ROOM_ARCHETYPES:
		idx += 1
		var p: Dictionary = _build_padded_room({archetype = arch, biome = &"mixed_forest", wealth = &"poor", seed = 3100 + idx}).res
		var m: Dictionary = _build_padded_room({archetype = arch, biome = &"mixed_forest", wealth = &"modest", seed = 3100 + idx}).res
		var w: Dictionary = _build_padded_room({archetype = arch, biome = &"mixed_forest", wealth = &"wealthy", seed = 3100 + idx}).res
		var hashes_diff := String(p.hash) != String(m.hash) and String(m.hash) != String(w.hash) and String(p.hash) != String(w.hash)
		var mono := int(p.prop_count) < int(m.prop_count) and int(m.prop_count) < int(w.prop_count)
		var all_walk := bool(p.walkable) and bool(m.walkable) and bool(w.walkable)
		_digest_data.wealth[String(arch)] = [int(p.prop_count), int(m.prop_count), int(w.prop_count),
			String(p.hash).substr(0, 10), String(m.hash).substr(0, 10), String(w.hash).substr(0, 10)]
		_check(hashes_diff and mono and all_walk, "Wealth %-18s" % arch, "props=%d<%d<%d hashes_diff=%s walkable=%s" % [
			int(p.prop_count), int(m.prop_count), int(w.prop_count), str(hashes_diff), str(all_walk)])


# ===================================================================== G4: Personality-Driven Clutter + Negative Control

func _gate_personality_clutter_and_neg_control() -> void:
	print("\n[G4] Personality-Driven Clutter (Bold/Pious/Greedy/Kind/Ambitious/Honest) + Neutral Negative Control")
	var base_empty := _build_padded_room({archetype = &"cottage_living", biome = &"temperate_meadow", wealth = &"modest", seed = 4444, traits = {}})
	var base_zero := _build_padded_room({archetype = &"cottage_living", biome = &"temperate_meadow", wealth = &"modest", seed = 4444,
		traits = {Bold = 0, Kind = 0, Greedy = 0, Pious = 0, Honest = 0, Ambitious = 0}})
	var base_sub49 := _build_padded_room({archetype = &"cottage_living", biome = &"temperate_meadow", wealth = &"modest", seed = 4444,
		traits = {Bold = 49, Kind = 49, Greedy = 49, Pious = 49, Honest = 49, Ambitious = 49}})
	var neg_ok := (base_empty.res.trait_props_placed as Array).is_empty() \
		and (base_zero.res.trait_props_placed as Array).is_empty() \
		and (base_sub49.res.trait_props_placed as Array).is_empty() \
		and String(base_empty.res.hash) == String(base_zero.res.hash) \
		and String(base_empty.res.hash) == String(base_sub49.res.hash)
	_check(neg_ok, "NegControl: neutral (0) & sub-threshold (49) traits skip ALL extreme personality props",
		"trait_props=%d hash_match=%s" % [(base_sub49.res.trait_props_placed as Array).size(), str(String(base_empty.res.hash) == String(base_sub49.res.hash))])
	_digest_data.controls["neutral_traits_skip"] = neg_ok

	var trait_cases := [
		[&"Bold",      &"trait_bold_trophy"],
		[&"Pious",     &"trait_pious_shrine"],
		[&"Greedy",    &"trait_greedy_strongbox"],
		[&"Kind",      &"trait_kind_hospitality"],
		[&"Ambitious", &"trait_ambitious_map_lectern"],
		[&"Honest",    &"trait_honest_scales"],
	]
	var seen_hashes := {String(base_empty.res.hash): true}
	var all_traits_ok := true
	for tc: Array in trait_cases:
		var ax: StringName = tc[0]
		var expected_tag: StringName = tc[1]
		var tr := {}
		tr[ax] = 80
		var b := _build_padded_room({archetype = &"cottage_living", biome = &"temperate_meadow", wealth = &"modest", seed = 4444, traits = tr})
		var res: Dictionary = b.res
		var solid := _solid_table(res.palette)
		var fl := _check_floating(b.vol, solid, b.origin.x, b.origin.x + b.lot.x,
				b.origin.y - InteriorKitAssembler.GROUND_PAD_DEPTH, b.origin.y + b.lot.y,
				b.origin.z, b.origin.z + b.lot.z, b.origin.y - 1)
		var tprops: Array = res.trait_props_placed
		var tag_hit := tprops.size() == 1 and StringName(tprops[0].tag) == expected_tag
		var rh := String(res.hash)
		seen_hashes[rh] = true
		var ok := tag_hit and int(fl.floating) == 0 and bool(res.walkable) and rh != String(base_empty.res.hash)
		if not ok:
			all_traits_ok = false
		_digest_data.traits[String(ax)] = [String(expected_tag), rh.substr(0, 14)]
		_check(ok, "Trait %-10s (>=50)" % ax, "tag=%s float=%d walkable=%s hash=%s" % [
			String(tprops[0].tag) if not tprops.is_empty() else "NONE", int(fl.floating), str(res.walkable), rh.substr(0, 10)])

	_check(all_traits_ok and seen_hashes.size() == 7,
		"All 6 personality traits + neutral yield 7/7 pairwise distinct room hashes",
		"distinct=%d/7" % seen_hashes.size())

	# Multi-trait noble solar test (Bold + Pious + Ambitious together!)
	var b_multi := _build_padded_room({
		archetype = &"noble_solar",
		biome = &"temperate_meadow",
		wealth = &"wealthy",
		seed = 5555,
		traits = {Bold = 85, Pious = 70, Ambitious = 90},
	})
	var solid_m := _solid_table(b_multi.res.palette)
	var fl_m := _check_floating(b_multi.vol, solid_m, b_multi.origin.x, b_multi.origin.x + b_multi.lot.x,
			b_multi.origin.y - InteriorKitAssembler.GROUND_PAD_DEPTH, b_multi.origin.y + b_multi.lot.y,
			b_multi.origin.z, b_multi.origin.z + b_multi.lot.z, b_multi.origin.y - 1)
	_check((b_multi.res.trait_props_placed as Array).size() == 3 and int(fl_m.floating) == 0 and bool(b_multi.res.walkable),
		"Multi-trait wealthy noble_solar places all 3 personality props cleanly",
		"trait_props=%d float=%d walkable=%s" % [(b_multi.res.trait_props_placed as Array).size(), int(fl_m.floating), str(b_multi.res.walkable)])
	_digest_data.traits["multi_noble"] = String(b_multi.res.hash).substr(0, 16)


# ===================================================================== G5: Live RigActor Physics Walkthroughs + Blocked Doorway Negative Control

func _gate_live_rig_actor_walkthroughs() -> void:
	print("\n[G5] Live RigActor Physics Walkthroughs (All 8 Furnished Rooms) + Blocked-Doorway Negative Control")
	var ai := 0
	for arch: StringName in InteriorKitAssembler.ROOM_ARCHETYPES:
		ai += 1
		var b := _build_padded_room({
			archetype = arch,
			biome = M4BiomeData.M4_BIOMES[ai % M4BiomeData.M4_BIOMES.size()],
			wealth = &"wealthy",
			facing = Vector3i(0, 0, 1),
			seed = 6000 + ai * 19,
			traits = {Bold = 75, Ambitious = 65},
		})
		var wr: Dictionary = await _run_rig_actor_walk(b.vol, b.origin, b.lot, b.res.walk_waypoints_world)
		_check(bool(wr.arrived) and int(wr.falls) == 0 and int(wr.air_steps) == 0,
			"RigActor walk %-18s" % arch, "arrived=%s wp=%d/%d dist=%.2fm falls=%d g_steps=%d air=%d" % [
				str(wr.arrived), int(wr.wp_reached), int(wr.wp_total), float(wr.dist_m),
				int(wr.falls), int(wr.ground_steps), int(wr.air_steps)])

	# Negative control: deliberately block the doorway with a solid stone wall -> MUST FAIL walkability!
	var b_blk := _build_padded_room({
		archetype = &"cottage_living",
		biome = &"temperate_meadow",
		wealth = &"modest",
		facing = Vector3i(0, 0, 1),
		seed = 6099,
	})
	var dp: Vector3i = b_blk.res.door_world_pos
	var stone_id: int = (b_blk.res.palette as VoxelPalette).groups[&"ashlar"][0]
	for y in range(dp.y, dp.y + 28):
		for x in range(dp.x - 10, dp.x + 11):
			for z in range(dp.z - 2, dp.z + 3):
				b_blk.vol.set_voxel(x, y, z, stone_id)
	var wr_blk: Dictionary = await _run_rig_actor_walk(b_blk.vol, b_blk.origin, b_blk.lot, b_blk.res.walk_waypoints_world)
	var neg_blk_ok := not bool(wr_blk.arrived)
	_check(neg_blk_ok, "NegControl: deliberately blocked doorway prevents RigActor arrival",
		"arrived=%s wp=%d/%d" % [str(wr_blk.arrived), int(wr_blk.wp_reached), int(wr_blk.wp_total)])
	_digest_data.controls["blocked_doorway_fails"] = neg_blk_ok


func _run_rig_actor_walk(vol: VoxelVolume, origin: Vector3i, lot: Vector3i, waypoints: Array) -> Dictionary:
	var scene := Node3D.new()
	root.add_child(scene)

	var step := 64
	for z in range(origin.z, origin.z + lot.z, step):
		for x in range(origin.x, origin.x + lot.x, step):
			var faces := vol.build_collision(
				Vector2i(x, z),
				Vector2i(mini(x + step, origin.x + lot.x), mini(z + step, origin.z + lot.z)),
				VOX, Vector3.ZERO)
			if not faces.is_empty():
				RigWorld.add_collision(scene, faces)

	var host := ActorHost.new()
	host.paused = true
	scene.add_child(host)

	var start_v: Vector3i = waypoints[0]
	var start_pos := Vector3((float(start_v.x) + 0.5) * VOX, (float(start_v.y) + 0.5) * VOX, (float(start_v.z) + 0.5) * VOX)
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_0777)
	actor.step_over = true
	var slot := host.join_player(actor)
	var src := host.source_for(slot)

	await physics_frame
	await physics_frame
	for _s in 12:
		host.step(1.0 / 60.0)
		await physics_frame

	var wp_idx := 1
	var falls := 0
	var kill_y := float(origin.y - 2) * VOX
	for _f in 320:
		if wp_idx >= waypoints.size():
			break
		var tgt_v: Vector3i = waypoints[wp_idx]
		var tgt := Vector3((float(tgt_v.x) + 0.5) * VOX, (float(tgt_v.y) + 0.5) * VOX, (float(tgt_v.z) + 0.5) * VOX)
		var delta := Vector3(tgt.x - actor.global_position.x, 0.0, tgt.z - actor.global_position.z)
		if delta.length() <= 0.32:
			wp_idx += 1
			continue
		src.send(&"move", {"dir": delta.normalized()})
		host.step(1.0 / 60.0)
		await physics_frame
		if actor.global_position.y < kill_y:
			falls += 1
			break

	var arrived := wp_idx >= waypoints.size()
	var dist_m := Vector2(actor.global_position.x - start_pos.x, actor.global_position.z - start_pos.z).length()
	var gs := actor.ground_steps
	var asteps := actor.air_steps
	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		arrived = arrived,
		wp_reached = wp_idx - 1,
		wp_total = waypoints.size() - 1,
		falls = falls,
		dist_m = dist_m,
		ground_steps = gs,
		air_steps = asteps,
	}


# ===================================================================== G6: Live Furnishing Inside Real M4StructureBuilder Cottage Shells

func _gate_live_m4_cottage_shell_furnishing() -> void:
	print("\n[G6] Live Furnishing Inside Real M4StructureBuilder Cottage Shells (0 Floaters, 0 Wall Overwrites, pal<255)")
	var shell_specs := [
		[&"temperate_meadow", 5, 3, &"cottage_living", &"wealthy", {Bold = 80, Pious = 70}],
		[&"pine_upland",      4, 3, &"scholar_study",  &"modest",  {Ambitious = 85}],
	]
	for sp: Array in shell_specs:
		var bid: StringName = sp[0]
		var bx: int = int(sp[1])
		var bz: int = int(sp[2])
		var arch: StringName = sp[3]
		var wlth: StringName = sp[4]
		var tr: Dictionary = sp[5]

		var sh := InteriorKitAssembler.build_m4_cottage_shell(bid, 7100 + bx * 13, bx, bz)
		var vol: VoxelVolume = sh.volume
		var pal: VoxelPalette = sh.palette
		var before_data := vol.get_data().duplicate()

		var f_res := InteriorKitAssembler.furnish_shell(vol, pal, sh.shell_info, {
			archetype = arch,
			biome = bid,
			wealth = wlth,
			traits = tr,
			seed = 7100 + bx * 13,
		})

		# Verify ZERO pre-existing shell/wall/floor/roof/door voxels were overwritten!
		var after_data := vol.get_data()
		var overwritten := 0
		var added := 0
		for i in before_data.size():
			var b_id := before_data[i]
			var a_id := after_data[i]
			if b_id != 0 and a_id != b_id:
				overwritten += 1
			elif b_id == 0 and a_id != 0:
				added += 1

		var solid := _solid_table(pal)
		var o: Vector3i = sh.origin
		var lot: Vector3i = sh.lot_size
		var fl := _check_floating(vol, solid, o.x, o.x + lot.x, o.y - InteriorKitAssembler.GROUND_PAD_DEPTH, o.y + lot.y, o.z, o.z + lot.z, o.y - 1)
		var pal_cnt := int(f_res.palette_count)
		var wr: Dictionary = await _run_rig_actor_walk(vol, o, lot, f_res.walk_waypoints_world)

		var ok := overwritten == 0 and added > 500 and int(fl.floating) == 0 and pal_cnt < 255 \
			and int(f_res.prop_count) >= 4 and bool(f_res.walkable) and bool(wr.arrived) and int(wr.falls) == 0
		var sh_hash := _hash_volume(vol)
		_digest_data.m4_shell["%s_%dx%d" % [String(bid), bx, bz]] = [sh_hash.substr(0, 16), int(f_res.prop_count), added]
		_check(ok, "M4 Cottage Shell %s (%dx%d, %s/%s)" % [String(bid), bx, bz, String(arch), String(wlth)],
			"props=%d added_vox=%d wall_overwrites=%d float=%d pal=%d<255 rig_arrived=%s falls=%d" % [
				int(f_res.prop_count), added, overwritten, int(fl.floating), pal_cnt, str(wr.arrived), int(wr.falls)])
