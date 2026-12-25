extends SceneTree
## M3 Track STAMP headless exit gates + adversarial negative controls:
##   1.  History contrast (CTL vs IGN fire), untouched building continuity (0 diff), abandon-only shell
##       continuity & unfurnished check, burned barn open-wall check, and all 5 history states coverage
##       (with 0 floating 6-connected islands on every state).
##   2.  Determinism (byte-identical SHA-256 across runs + DLL vs JSON CLI + pretty-printed JSON),
##       swappable adapter contract (`plan_for`/`build`, safe default sequential dispatch),
##       CottageGrammar `VoxelPalette(&"cottage")` remap parity (0 flipped solid/glow flags),
##       CottageAdapter/BuildingState/BuildingPlan edge cases (aliases, storey cap, bit-31 seed, small lot,
##       rebuilt->burn, string worn, history-only abandoned, to_dict round-trip), dense volume size guard,
##       and multiplayer/determinism static lint.
##   3.  Geometry & walkability: 0 overlaps/escapes/silent refusals; real voxel floating/buried detector
##       (+ lifted, buried, and 2-lifted negative controls); 6-connected floating solid voxel island gate
##       (+ injected 2x2x2 floater negative control) + fence-in-building & treetop-clip checks;
##       terrain blending (max_step <= 2); fixed WalkRule walk-field (zero 8-10 vox blind spot + 10-vox
##       wall negative control) & road slopes; door orientation; on-foot reachability + strict D1/D3 +
##       interior 3D capsule/stair walkability & 0 overhangs + real voxel barricade negative control;
##       village green prop scale (H1/H4 >= 32, crate inside sr, signs >= 1); edge inputs (E2 explicit facing,
##       E3 west shrine trees, E5 non-grid dense lots, P2 wide building fence clearance, P3 0-road spawn);
##       and multi-seed road-vs-lot clearance + biome differentiation (Toriven, Galunias, Caelunmund, Bramaias, wetland).
##
## Run: godot --headless --quit --path spikes/hamlet --script res://tests/test_hamlet_gates.gd

const WalkRule := preload("res://tools/walk_rule.gd")

var _fails := 0
var _report: Array[String] = []


## Minimal mock adapter verifying HamletStamper ONLY calls plan_for(b, ctx) and build(plan, world, origin, opts).
## Deliberately keeps default `is_thread_safe() == false` so HamletStamper runs it sequentially without extra opts!
class _MinimalAdapter extends HamletPlanAdapter:
	var plan_calls := 0
	var build_calls := 0
	var pal: VoxelPalette
	func _init(p: VoxelPalette) -> void:
		pal = p
	func label() -> String:
		return "MinimalContractAdapter"
	func plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan:
		plan_calls += 1
		var p := BuildingPlan.new()
		p.type = StringName(str(b.get("type", "cottage")))
		p.facing = HamletPlanAdapter.facing_of(b, ctx)
		p.lot = HamletPlanAdapter.lot_rect(b)
		p.seed = int(b.get("plan_seed", 0))
		return p
	func build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, _opts := {}) -> Dictionary:
		build_calls += 1
		var lot := Rect2i(origin.x, origin.z, plan.lot.size.x, plan.lot.size.y)
		var c := lot.get_center()
		var id: int = pal.groups[&"ashlar"][0]
		for y in range(origin.y, origin.y + 4):
			for z in range(c.y - 2, c.y + 3):
				for x in range(c.x - 2, c.x + 3):
					world.set_voxel(x, y, z, id)
		var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[plan.facing]
		return {
			door_world_pos = Vector3i(c.x, origin.y, c.y),
			door_facing = fdir,
			facing = plan.facing,
			has_door = false,
			floors = [{y = origin.y, walkable_cells_bbox = Rect2i(c.x - 2, c.y - 2, 5, 5)}],
			stair_links = [],
			street = Vector3i(c.x + fdir.x * 12, origin.y, c.y + fdir.z * 12),
			footprint = Rect2i(c.x - 2, c.y - 2, 5, 5),
			ground_footprint = Rect2i(c.x - 2, c.y - 2, 5, 5),
			lot = lot,
			hash = plan.seed,
			anchors = {},
		}


## Fast structural stub adapter (thread-safe) for multi-seed terrain/road/fence/green stress tests.
class _FastBoxAdapter extends HamletPlanAdapter:
	var pal: VoxelPalette
	func _init(p: VoxelPalette) -> void:
		pal = p
	func is_thread_safe() -> bool:
		return true
	func label() -> String:
		return "FastBoxAdapter"
	func plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan:
		var p := BuildingPlan.new()
		p.type = StringName(str(b.get("type", "cottage")))
		p.facing = HamletPlanAdapter.facing_of(b, ctx)
		p.lot = HamletPlanAdapter.lot_rect(b)
		p.seed = int(b.get("plan_seed", 0))
		return p
	func build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, _opts := {}) -> Dictionary:
		var lot := Rect2i(origin.x, origin.z, plan.lot.size.x, plan.lot.size.y)
		var c := lot.get_center()
		var hw := 8 if plan.type == &"well" else mini(38, lot.size.x / 3)
		var hd := 8 if plan.type == &"well" else mini(30, lot.size.y / 3)
		var fp := Rect2i(c.x - hw, c.y - hd, hw * 2, hd * 2).intersection(lot)
		var id: int = pal.groups[&"ashlar"][0]
		world.fill_box(Vector3i(fp.position.x, origin.y, fp.position.y),
				Vector3i(fp.end.x - 1, origin.y + 20, fp.end.y - 1), id)
		var fdir: Vector3i = HamletPlanAdapter.FACING_DIRS[plan.facing]
		var dw := Vector3i(c.x + fdir.x * hw, origin.y, c.y + fdir.z * hd)
		return {
			door_world_pos = dw,
			door_facing = fdir,
			facing = plan.facing,
			has_door = false,
			floors = [{y = origin.y, walkable_cells_bbox = fp}],
			stair_links = [],
			street = Vector3i(clampi(dw.x + fdir.x * 16, lot.position.x + 2, lot.end.x - 3), origin.y,
					clampi(dw.z + fdir.z * 16, lot.position.y + 2, lot.end.y - 3)),
			footprint = fp,
			ground_footprint = fp,
			lot = lot,
			hash = plan.seed,
			anchors = {},
		}


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_log("=== M3 HAMLET STAMP EXIT GATES ===")

	var cfg_ctl := {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = -1}
	var cfg_ign := {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = 20, intensity = 200, delay_h = 6}
	var site_ctl := SiteSource.from_chronicle(cfg_ctl)
	var site_ign := SiteSource.from_chronicle(cfg_ign)
	_check("Chronicle sites loaded", not site_ctl.is_empty() and not site_ign.is_empty(),
			"CTL bldgs=%d IGN bldgs=%d" % [site_ctl.get("buildings", []).size(), site_ign.get("buildings", []).size()])

	var s_ctl := HamletStamper.new()
	var res_ctl := s_ctl.stamp(site_ctl)
	var data_ctl := (res_ctl.volume as VoxelVolume).get_data()
	var hash_ctl := _sha256(data_ctl)
	_log("Stamped CTL (%dx%dx%d) in %d ms %s, sha256=%s" % [res_ctl.nx, res_ctl.ny, res_ctl.nz, res_ctl.elapsed_ms, str(res_ctl.timings), hash_ctl.substr(0, 16)])

	var s_ign := HamletStamper.new()
	var res_ign := s_ign.stamp(site_ign)
	var data_ign := (res_ign.volume as VoxelVolume).get_data()
	var hash_ign := _sha256(data_ign)
	_log("Stamped IGN (%dx%dx%d) in %d ms %s, sha256=%s" % [res_ign.nx, res_ign.ny, res_ign.nz, res_ign.elapsed_ms, str(res_ign.timings), hash_ign.substr(0, 16)])

	# ---- GATE 1: HISTORY CONTRAST, CONTINUITY, OPEN BURN & 5-STATE COVERAGE ----
	_gate_history_contrast(res_ctl, data_ctl, hash_ctl, res_ign, data_ign, hash_ign)
	_gate_five_states()

	# ---- GATE 2: DETERMINISM, JSON, ADAPTER CONTRACT, PALETTE REMAP, EDGE CASES & LINT ----
	_gate_determinism_and_contract(cfg_ctl, cfg_ign, site_ctl, hash_ctl, hash_ign, data_ctl)

	# ---- GATE 3: REACHABILITY, GEOMETRY, FLOATING ISLANDS, INTERIORS, GREEN SCALE & NEGATIVE CONTROLS ----
	_gate_reachability_and_geometry("CTL", res_ctl, false)
	_gate_reachability_and_geometry("IGN", res_ign, true)
	_gate_edge_inputs()
	_gate_multiseed_and_biomes()

	_log("=== SUMMARY: %s (%d failures, %.2f s) ===" % [
		"ALL PASS" if _fails == 0 else "FAIL", _fails, float(Time.get_ticks_msec() - t0) / 1000.0
	])
	var out_dir := ProjectSettings.globalize_path("res://results")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var f := FileAccess.open(out_dir.path_join("gates_report.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_report) + "\n")
		f.close()
	quit(0 if _fails == 0 else 1)


# ================================================================== GATE 1

func _gate_history_contrast(ctl: Dictionary, data_ctl: PackedByteArray, hash_ctl: String,
		ign: Dictionary, data_ign: PackedByteArray, hash_ign: String) -> void:
	_log("\n--- GATE 1: History Contrast & Continuity ---")
	var same_dim: bool = int(ctl.nx) == int(ign.nx) and int(ctl.ny) == int(ign.ny) and int(ctl.nz) == int(ign.nz)
	_check("1.0 same volume dimensions", same_dim, "%dx%dx%d vs %dx%dx%d" % [ctl.nx, ctl.ny, ctl.nz, ign.nx, ign.ny, ign.nz])
	var diff_vox := 0
	var non_air_union := 0
	var n := mini(data_ctl.size(), data_ign.size())
	var nx_c := int(ctl.nx)
	var nz_c := int(ctl.nz)
	var sxz := nx_c * nz_c
	var ny_c := int(ctl.ny)
	var per_y_out: Array = []
	per_y_out.resize(ny_c)
	var cmp_y := func(y: int) -> void:
		var base := y * sxz
		var ld := 0
		var ls := 0
		for i in range(base, mini(n, base + sxz)):
			var a := data_ctl[i]
			var b := data_ign[i]
			if a != 0 or b != 0:
				ls += 1
			if a != b:
				ld += 1
		per_y_out[y] = [ld, ls]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(cmp_y, ny_c))
	for y in ny_c:
		var pair: Array = per_y_out[y]
		diff_vox += int(pair[0])
		non_air_union += int(pair[1])
	var pct_total := 100.0 * float(diff_vox) / float(maxi(1, n))
	var pct_solid := 100.0 * float(diff_vox) / float(maxi(1, non_air_union))

	var changed_lots := 0
	var ruined_ign := 0
	var rebuilt_ign := 0
	var expanded_ign := 0
	var abandoned_ign := 0
	var abandoned_ctl := 0
	var converted_ign := 0
	var lot_diffs: Array[String] = []
	var untouched_count := 0
	var untouched_diff_vox := 0
	var abandon_only_count := 0
	var abandon_only_bad := 0
	var b_ctl_arr: Array = ctl.site.buildings
	var b_ign_arr: Array = ign.site.buildings
	var vol_ctl: VoxelVolume = ctl.volume
	var vol_ign: VoxelVolume = ign.volume

	for i in mini(ctl.placed.size(), ign.placed.size()):
		var rc: Dictionary = ctl.placed[i]
		var ri: Dictionary = ign.placed[i]
		var sc: Dictionary = rc.state
		var si: Dictionary = ri.state
		if bool(sc.get("abandoned", false)):
			abandoned_ctl += 1
		if si.get("kind") == &"ruin":
			ruined_ign += 1
		if si.get("kind") == &"rebuilt":
			rebuilt_ign += 1
		if bool(si.get("expanded", false)):
			expanded_ign += 1
		if bool(si.get("abandoned", false)):
			abandoned_ign += 1
		if bool(si.get("converted", false)):
			converted_ign += 1
		var hc: int = int(rc.info.get("hash", 0))
		var hi: int = int(ri.info.get("hash", 0))
		if hc != hi or rc.type != ri.type or sc != si:
			changed_lots += 1
			lot_diffs.append("slot %d: %s/%s -> %s/%s" % [rc.slot, rc.type, sc.kind, ri.type, si.kind])
		# 1.3 Untouched Chronicle building continuity (same type, storeys, flags, history -> 0 diff voxels!).
		var bc: Dictionary = b_ctl_arr[i]
		var bi: Dictionary = b_ign_arr[i]
		var raw_same: bool = String(bc.type) == String(bi.type) and int(bc.storeys) == int(bi.storeys) \
				and bc.flags == bi.flags and bc.history == bi.history and int(bc.burn) == int(bi.burn)
		if raw_same:
			untouched_count += 1
			var fp: Rect2i = rc.info.get("footprint", Rect2i())
			var d_slot := _diff_rect_voxels(data_ctl, data_ign, nx_c, nz_c, ny_c, fp, int(rc.pad_h) + 1)
			if d_slot > 0:
				untouched_diff_vox += d_slot
				_log("    UNTOUCHED MUTATED slot %d (%s): %d diff voxels" % [rc.slot, rc.type, d_slot])
		# 1.4 Abandon-only shell continuity & unfurnished check (not burned/rebuilt/converted, only abandoned!).
		var abn_only: bool = String(bc.type) == String(bi.type) and int(bc.storeys) == int(bi.storeys) \
				and not bool(sc.get("abandoned", false)) and bool(si.get("abandoned", false)) \
				and si.get("kind") == &"standing" and not bool(si.get("converted", false)) and int(si.get("rebuilt_n", 0)) == 0
		if abn_only:
			abandon_only_count += 1
			var fp_c: Rect2i = rc.info.get("footprint", Rect2i())
			var fp_i: Rect2i = ri.info.get("footprint", Rect2i())
			var gfp_c: Rect2i = HamletPlanAdapter.resolve_ground_footprint(rc.info)
			var gfp_i: Rect2i = HamletPlanAdapter.resolve_ground_footprint(ri.info)
			var pcs: Array = ri.info.get("anchors", {}).get(&"pieces", [])
			var ilog: PackedStringArray = ri.info.get("anchors", {}).get(&"interior_log", PackedStringArray())
			var has_cat := false
			for ln: String in ilog:
				if ln.begins_with("cat "):
					has_cat = true
			if fp_c != fp_i or gfp_c != gfp_i or not pcs.is_empty() or has_cat:
				abandon_only_bad += 1
				_log("    ABANDON-ONLY FAIL slot %d: fp %s vs %s, pieces=%d, cat=%s" % [rc.slot, fp_c, fp_i, pcs.size(), str(has_cat)])

	_log("  CTL vs IGN: changed_lots=%d/%d, ruined=%d, rebuilt=%d, expanded=%d, abandoned=%d(ctl:%d), converted=%d" % [
		changed_lots, ctl.placed.size(), ruined_ign, rebuilt_ign, expanded_ign, abandoned_ign, abandoned_ctl, converted_ign
	])
	_log("  Voxel diff: %d / %d total (%.4f%%), %d / %d non-air union (%.4f%%)" % [
		diff_vox, n, pct_total, diff_vox, non_air_union, pct_solid
	])
	_log("  Changed lots: " + "; ".join(lot_diffs))
	_check("1.1 history changes lots (ruined+rebuilt > 0)", changed_lots >= 5 and ruined_ign >= 1 and rebuilt_ign >= 1,
			"changed=%d ruined=%d rebuilt=%d" % [changed_lots, ruined_ign, rebuilt_ign])
	_check("1.2 history produces measurable voxel diff", diff_vox > 100000 and hash_ctl != hash_ign,
			"diff_vox=%d (%.4f%% of non-air)" % [diff_vox, pct_solid])
	_check("1.3 untouched Chronicle buildings have 0 diff voxels", untouched_count >= 8 and untouched_diff_vox == 0,
			"untouched=%d diff_vox=%d" % [untouched_count, untouched_diff_vox])
	_check("1.4 abandon-only buildings keep exact shell & stay unfurnished (0 cats)",
			abandon_only_count >= 2 and abandon_only_bad == 0,
			"abandon_only=%d bad=%d" % [abandon_only_count, abandon_only_bad])

	# 1.5 Burned barn open walls (Belorgard IGN slot 7): exterior wall plank panels actually burned out (>= 50% open!).
	var s7_ctl: Dictionary = ctl.placed[7]
	var s7_ign: Dictionary = ign.placed[7]
	var pal: HamletPalette = ctl.palette
	var plank_ids: Array = pal.groups[&"plank"]
	var gfp7: Rect2i = HamletPlanAdapter.resolve_ground_footprint(s7_ctl.info)
	var pad7: int = int(s7_ctl.pad_h)
	var plank_ctl := 0
	var plank_burned_to_air := 0
	for y in range(pad7 + 10, pad7 + 44):
		for z in range(gfp7.position.y, gfp7.end.y):
			for x in range(gfp7.position.x, gfp7.end.x):
				var vc := vol_ctl.get_voxel(x, y, z)
				if vc in plank_ids:
					plank_ctl += 1
					if vol_ign.get_voxel(x, y, z) == 0:
						plank_burned_to_air += 1
	var open_pct := 100.0 * float(plank_burned_to_air) / float(maxi(1, plank_ctl))
	_check("1.5 burned barn wall planks burn open (>= 50% open air vs standing CTL)",
			plank_ctl > 1000 and open_pct >= 50.0,
			"burned_to_air=%d/%d (%.1f%%)" % [plank_burned_to_air, plank_ctl, open_pct])


func _gate_five_states() -> void:
	_log("\n--- GATE 1b: All 5 Chronicle History States Coverage + 0 Floating Islands ---")
	var pal := HamletPalette.new()
	var ad := GrammarAdapter.new(pal)
	var base_b := {
		slot = 1, type = "cottage", role = "dwelling", lot = [0, 0, 224, 224],
		storeys = 1, condition = 255, burn = 0, flags = [], owner = 11,
		built = 0, plan_rev = 1, plan_seed = 424242, style_culture = 0,
		facing = "south", history = [{tick = 0, year = 0, change = "founded"}],
	}
	var ctx := {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0, palette = pal, tick_now = 5184000}
	var make_vol := func(b: Dictionary) -> Dictionary:
		var v := VoxelVolume.new()
		v.create(Vector3i(224, 176, 224))
		pal.apply_to(v)
		v.fill_box(Vector3i(0, 0, 0), Vector3i(223, 19, 223), pal.groups[&"dirt"][0])
		var plan := ad.plan_for(b, ctx)
		var info := ad.build(plan, v, Vector3i(0, 20, 0), {ground_id = pal.groups[&"dirt"][0]})
		return {vol = v, data = v.get_data(), plan = plan, info = info}

	var ref_r: Dictionary = make_vol.call(base_b)
	var flat_g := PackedInt32Array()
	flat_g.resize(224 * 224)
	flat_g.fill(19)
	var states := [
		{name = "burned/ruin", patch = {condition = 0, burn = 255, flags = ["ruined"], history = [{tick = 0, change = "founded"}, {tick = 1000, change = "burned"}]}},
		{name = "burned/ruin 2-storey", patch = {storeys = 2, condition = 0, burn = 255, flags = ["ruined"], history = [{tick = 0, change = "founded"}, {tick = 1000, change = "burned"}]}},
		{name = "rebuilt", patch = {condition = 255, burn = 0, flags = [], history = [{tick = 0, change = "founded"}, {tick = 1000, change = "burned"}, {tick = 2000, change = "rebuilt"}]}},
		{name = "expanded", patch = {storeys = 2, history = [{tick = 0, change = "founded"}, {tick = 1000, change = "expanded"}]}},
		{name = "cleared", patch = {condition = 0, flags = ["cleared"], history = [{tick = 0, change = "founded"}, {tick = 1000, change = "burned"}, {tick = 2000, change = "cleared"}]}},
		{name = "abandoned", patch = {condition = 160, flags = ["abandoned"], history = [{tick = 0, change = "founded"}, {tick = 1000, change = "abandoned"}]}},
	]
	var char_ids: Array = pal.groups[&"char"]
	var weed_ids: Array = pal.groups[&"weed"]
	var moss_ids: Array = pal.groups[&"moss"]
	for st: Dictionary in states:
		var b := base_b.duplicate(true)
		for k in st.patch:
			b[k] = st.patch[k]
		var r: Dictionary = make_vol.call(b)
		var diff := 0
		var d0: PackedByteArray = ref_r.data
		var d1: PackedByteArray = r.data
		var has_char := 0
		var has_weed := 0
		var has_moss := 0
		var max_y := 0
		for i in d0.size():
			if d0[i] != d1[i]:
				diff += 1
			var id := d1[i]
			if id in char_ids:
				has_char += 1
			elif id in weed_ids:
				has_weed += 1
			elif id in moss_ids:
				has_moss += 1
			if id != 0 and i >= 20 * 224 * 224:
				max_y = maxi(max_y, i / (224 * 224))
		var fl := _check_floating_islands_region(r.data, pal, flat_g, 224, 176, 224, Rect2i(0, 0, 224, 224))
		var ok: bool = diff > 500 and int(fl.islands) == 0
		if st.name.begins_with("burned/ruin"):
			ok = ok and has_char > 200
		elif st.name == "cleared":
			ok = ok and has_weed > 40 and max_y <= 25
		elif st.name == "abandoned":
			var pcs: Array = r.info.get("anchors", {}).get(&"pieces", [])
			ok = ok and (has_moss > 20 or has_weed > 5) and pcs.is_empty()
		elif st.name == "expanded":
			var ep: BuildingPlan = r.plan
			ok = ok and (not ep.extensions.is_empty() or not ep.lean_to.is_empty() or not ep.wing.is_empty() or not ep.porch.is_empty())
		elif st.name == "rebuilt":
			ok = ok and (r.plan as BuildingPlan).condition == &"rebuilt"
		_check("1b state '%s'" % st.name, ok, "diff=%d char=%d weed=%d moss=%d max_y=%d float_isl=%d kind=%s" % [
			diff, has_char, has_weed, has_moss, max_y, fl.islands, str(r.info.get("kind", ""))
		])


# ================================================================== GATE 2

func _gate_determinism_and_contract(cfg_ctl: Dictionary, cfg_ign: Dictionary, site_ctl: Dictionary,
		hash_ctl: String, hash_ign: String, data_ctl: PackedByteArray) -> void:
	_log("\n--- GATE 2: Determinism, JSON, Adapter Contract, Palette Remap, Edge Cases & Lint ---")
	# 2.1 Control negative test (same history = 0 voxel diff & byte-identical SHA-256).
	var site_ctl2 := SiteSource.from_chronicle(cfg_ctl)
	var res_ctl2 := HamletStamper.new().stamp(site_ctl2)
	var data_ctl2 := (res_ctl2.volume as VoxelVolume).get_data()
	var hash_ctl2 := _sha256(data_ctl2)
	var ctrl_diff := 0
	if data_ctl != data_ctl2:
		for i in mini(data_ctl.size(), data_ctl2.size()):
			if data_ctl[i] != data_ctl2[i]:
				ctrl_diff += 1
	_check("2.1 identical history control = 0 diff & identical SHA-256", ctrl_diff == 0 and hash_ctl == hash_ctl2,
			"diff=%d sha=%s vs %s" % [ctrl_diff, hash_ctl.substr(0, 16), hash_ctl2.substr(0, 16)])

	# 2.2 IGN determinism across independent runs.
	var site_ign2 := SiteSource.from_chronicle(cfg_ign)
	var res_ign2 := HamletStamper.new().stamp(site_ign2)
	var hash_ign2 := _sha256((res_ign2.volume as VoxelVolume).get_data())
	_check("2.2 IGN determinism across fresh runs", hash_ign == hash_ign2,
			"sha=%s vs %s" % [hash_ign.substr(0, 16), hash_ign2.substr(0, 16)])

	# 2.3 JSON CLI path byte-identical to GDExtension DLL path!
	var site_json := SiteSource.from_json_text(String(site_ctl.get("json", "")))
	var res_json := HamletStamper.new().stamp(site_json)
	var hash_json := _sha256((res_json.volume as VoxelVolume).get_data())
	_check("2.3 SiteSource JSON path byte-identical to DLL path", hash_json == hash_ctl,
			"json=%s vs dll=%s" % [hash_json.substr(0, 16), hash_ctl.substr(0, 16)])

	# 2.3b Pretty-printed multi-line JSON file support (fixes V1-8).
	var pretty_path := ProjectSettings.globalize_path("res://results/_tmp_pretty_site.json")
	var pf := FileAccess.open(pretty_path, FileAccess.WRITE)
	if pf != null:
		pf.store_string(JSON.stringify(site_json, "  "))
		pf.close()
	var site_pretty := SiteSource.from_json(pretty_path)
	DirAccess.remove_absolute(pretty_path)
	var pretty_ok: bool = not site_pretty.is_empty() and site_pretty.get("buildings", []).size() == site_ctl.buildings.size() \
			and String(site_pretty.get("name", "")) == String(site_ctl.get("name", ""))
	_check("2.3b SiteSource.from_json handles pretty-printed multi-line JSON", pretty_ok,
			"loaded_bldgs=%d name='%s'" % [site_pretty.get("buildings", []).size(), str(site_pretty.get("name", ""))])

	# 2.4 Swappable adapter contract (runs safely with default is_thread_safe() == false without extra opts!) + refusal.
	var pal := HamletPalette.new()
	var mock := _MinimalAdapter.new(pal)
	var res_mock := HamletStamper.new(pal).stamp(site_ctl, mock)
	var ad := GrammarAdapter.new(pal)
	var refused := ad.plan_for({type = "dragon_cathedral", lot = [0, 0, 224, 224], plan_seed = 7}, {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0})
	_check("2.4 swappable plan_adapter (default sequential safe) & refusal",
			mock.plan_calls == site_ctl.buildings.size() and mock.build_calls == site_ctl.buildings.size() and refused.refused != "",
			"mock plan=%d build=%d refused='%s' label='%s'" % [mock.plan_calls, mock.build_calls, refused.refused, res_mock.adapter_label])

	# 2.4b CottageGrammar palette remap parity (VoxelPalette(&"cottage") -> HamletPalette: 0 flipped solid/glow flags!).
	var cot_pal := VoxelPalette.new(&"cottage")
	var remap := HamletPalette.build_remap(cot_pal, pal)
	var src_e: Array = cot_pal.get("_entries")
	var dst_e: Array = pal.get("_entries")
	var flipped_sway := 0
	var flipped_glow := 0
	var unmapped := 0
	for sid in range(1, src_e.size()):
		var did := int(remap[sid])
		if did <= 0 or did >= dst_e.size():
			unmapped += 1
			continue
		if (float(src_e[sid][1]) > 0.0) != (float(dst_e[did][1]) > 0.0):
			flipped_sway += 1
		if bool(src_e[sid][2]) != bool(dst_e[did][2]):
			flipped_glow += 1
	_check("2.4b CottageGrammar palette remap parity (0 flipped sway/glow flags)",
			unmapped == 0 and flipped_sway == 0 and flipped_glow == 0 and pal.surface_of(pal.groups[&"weed"][0]) == VoxelPalette.Surface.GRASS,
			"cottage_ids=%d unmapped=%d flipped_sway=%d flipped_glow=%d weed_surface=%d" % [
				src_e.size() - 1, unmapped, flipped_sway, flipped_glow, pal.surface_of(pal.groups[&"weed"][0])
			])

	# 2.4c CottageAdapter, BuildingState, BuildingPlan contract edge cases (V1-6).
	var ctx0 := {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0, palette = pal}
	var alias_bad := 0
	for al: String in ["smithy", "trading_post", "general_store", "house", "dwelling"]:
		var ap := ad.plan_for({type = al, lot = [0, 0, 224, 224], storeys = 1, plan_seed = 123}, ctx0)
		if ap == null or ap.refused != "":
			alias_bad += 1
	var cap_bad := 0
	for bt: String in ["townhouse", "shop_house"]:
		var cp := ad.plan_for({type = bt, lot = [0, 0, 224, 224], storeys = 1, plan_seed = 456}, ctx0)
		if cp.storeys > 1.0:
			cap_bad += 1
	# Bit-31 plan_seed distinction.
	var p_lo := ad.plan_for({type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 42}, ctx0)
	var p_hi := ad.plan_for({type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 42 | 0x80000000}, ctx0)
	var bit31_distinct := p_lo.to_dict() != p_hi.to_dict()
	# Small lot 64x64 containment (must fit strictly inside 64x64 OR cleanly refuse!) + 40x40 MUST refuse.
	var p64 := ad.plan_for({type = "cottage", lot = [0, 0, 64, 64], storeys = 1, plan_seed = 77}, ctx0)
	var small64_ok := p64.refused != ""
	if p64.refused == "":
		var sv := VoxelVolume.new(); sv.create(Vector3i(96, 128, 96)); pal.apply_to(sv)
		sv.fill_box(Vector3i(0, 0, 0), Vector3i(95, 19, 95), pal.groups[&"dirt"][0])
		var si64 := ad.build(p64, sv, Vector3i(16, 20, 16), {ground_id = pal.groups[&"dirt"][0]})
		small64_ok = (si64.lot as Rect2i).encloses(si64.footprint as Rect2i)
	var p40 := ad.plan_for({type = "cottage", lot = [0, 0, 40, 40], storeys = 1, plan_seed = 77}, ctx0)
	var tiny40_refused := p40.refused != ""
	# BuildingState edge cases: rebuilt->burn200, string "worn", history-only abandoned.
	var st_rb := BuildingState.of({history = [{change = "founded"}, {change = "burned"}, {change = "rebuilt"}], burn = 200, condition = 80, flags = []}, 1000)
	var st_worn := BuildingState.of({condition = "worn", flags = [], history = [{change = "founded"}]}, 1000)
	var st_habn := BuildingState.of({flags = [], history = [{change = "founded"}, {change = "abandoned"}]}, 1000)
	var state_ok := st_rb.kind == &"ruin" and st_worn.condition_name() == &"worn" and st_habn.abandoned
	# BuildingPlan.to_dict / from_dict round-trip of M3 & grammar fields.
	var rt_src := ad.plan_for({type = "cottage", lot = [10, 20, 234, 244], storeys = 2, plan_seed = 999, facing = "east",
			history = [{tick = 0, change = "founded"}]}, ctx0)
	var rt_dst := BuildingPlan.from_dict(rt_src.to_dict())
	var rt_ok := rt_dst.lot == rt_src.lot and rt_dst.facing == rt_src.facing and rt_dst.condition == rt_src.condition \
			and rt_dst.role == rt_src.role and rt_dst.biome == rt_src.biome and rt_dst.state_info == rt_src.state_info \
			and rt_dst.history == rt_src.history
	_check("2.4c CottageAdapter / BuildingState / BuildingPlan edge contract",
			alias_bad == 0 and cap_bad == 0 and bit31_distinct and small64_ok and tiny40_refused and state_ok and rt_ok,
			"alias_bad=%d cap_bad=%d bit31=%s s64=%s r40=%s st=%s rt=%s" % [
				alias_bad, cap_bad, str(bit31_distinct), str(small64_ok), str(tiny40_refused), str(state_ok), str(rt_ok)
			])

	# 2.4d Dense volume size guard refuses multi-GB city allocation cleanly without OOM (V2-F10).
	var huge_site := {centre = [0, 0], footprint = [-6128, -6128, 6128, 6128], buildings = [], roads = []}
	var huge_res := HamletStamper.new(pal).stamp(huge_site)
	_check("2.4d dense volume size guard cleanly refuses oversized city",
			bool(huge_res.get("refused", false)) and String(huge_res.get("error", "")) != "",
			"refused=%s err='%s'" % [str(huge_res.get("refused", false)), String(huge_res.get("error", ""))])

	# 2.5 Multiplayer-ready & determinism lint: no player singleton AND no global unseeded rand*() in hamlet/.
	var bad_hits: Array[String] = []
	var re := RegEx.create_from_string("(?i)(get_node\\([^)]*player|autoload.*player|\\bthe_player\\b|player\\.instance|global_player|\\b(?<!\\.)(randomize|randf|randi|randf_range|randi_range)\\s*\\()")
	var dir := DirAccess.open("res://hamlet")
	if dir != null:
		dir.list_dir_begin()
		var fn := dir.get_next()
		while fn != "":
			if fn.ends_with(".gd"):
				var txt := FileAccess.get_file_as_string("res://hamlet/" + fn)
				for m: RegExMatch in re.search_all(txt):
					bad_hits.append("%s:%s" % [fn, m.get_string()])
			fn = dir.get_next()
	_check("2.5 multiplayer-ready & determinism lint (no player singleton or unseeded rand* in hamlet/)", bad_hits.is_empty(),
			"hits=%d %s" % [bad_hits.size(), str(bad_hits)])


# ================================================================== GATE 3

func _gate_reachability_and_geometry(tag: String, res: Dictionary, run_neg_controls: bool) -> void:
	_log("\n--- GATE 3 (%s): Reachability, Geometry, Floating Islands, Interiors & Green Scale ---" % tag)
	var vol: VoxelVolume = res.volume
	var pal: HamletPalette = res.palette
	var nx: int = res.nx
	var ny: int = res.ny
	var nz: int = res.nz
	var ground: PackedInt32Array = res.ground
	var placed: Array = res.placed

	# 3a. No overlapping buildings, strict lot containment, and 0 unexpectedly empty/refused buildings!
	var overlaps := 0
	var escapes := 0
	var empty_recs := 0
	for i in placed.size():
		var r: Dictionary = placed[i]
		if r.info.is_empty():
			empty_recs += 1
			_log("    EMPTY/REFUSED slot %d (%s)" % [r.slot, r.type])
			continue
		var fp: Rect2i = r.info.get("footprint", Rect2i())
		var lot: Rect2i = r.lot
		if fp.size == Vector2i.ZERO:
			empty_recs += 1
			continue
		if not lot.encloses(fp):
			escapes += 1
			_log("    ESCAPE slot %d: fp=%s lot=%s" % [r.slot, fp, lot])
		for j in range(i + 1, placed.size()):
			var fp2: Rect2i = placed[j].info.get("footprint", Rect2i())
			if fp2.size != Vector2i.ZERO and fp.intersects(fp2):
				overlaps += 1
				_log("    OVERLAP slot %d (%s) vs slot %d (%s)" % [r.slot, fp, placed[j].slot, fp2])
	_check("3a (%s) 0 overlaps, 0 lot escapes, 0 refused buildings" % tag, overlaps == 0 and escapes == 0 and empty_recs == 0,
			"overlaps=%d escapes=%d empty=%d (n=%d)" % [overlaps, escapes, empty_recs, placed.size()])

	# 3b. Real voxel floating & buried detector (+ lifted, buried, and 2-lifted negative controls!).
	var float_res := _check_floating_buried(vol, pal, ground, nx, ny, nz, placed)
	_check("3b (%s) 0 floating / 0 buried buildings (voxel-verified)" % tag,
			float_res.floating == 0 and float_res.buried == 0 and float_res.checked == placed.size(),
			"floating=%d buried=%d checked=%d/%d" % [float_res.floating, float_res.buried, float_res.checked, placed.size()])
	if run_neg_controls:
		var ad := GrammarAdapter.new(pal)
		var b_neg := {slot = 1, type = "cottage", lot = [16, 16, 240, 240], storeys = 1, plan_seed = 777, facing = "south"}
		var p_neg := ad.plan_for(b_neg, {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0, palette = pal})
		var flat_g := PackedInt32Array(); flat_g.resize(256 * 256); flat_g.fill(29)
		# Control 1: Cottage voxels ACTUALLY lifted +6 voxels above pad_h (rec.pad_h stays 29!).
		var v_lift := VoxelVolume.new(); v_lift.create(Vector3i(256, 160, 256)); pal.apply_to(v_lift)
		v_lift.fill_box(Vector3i(0, 0, 0), Vector3i(255, 29, 255), pal.groups[&"dirt"][0])
		var info_l := ad.build(p_neg, v_lift, Vector3i(16, 36, 16), {ground_id = pal.groups[&"dirt"][0]})
		# Clear support column between terrain (29) and lifted base (36) so cottage genuinely floats +6 in air!
		var gfp_l: Rect2i = info_l.ground_footprint
		v_lift.fill_box(Vector3i(gfp_l.position.x, 30, gfp_l.position.y), Vector3i(gfp_l.end.x - 1, 35, gfp_l.end.y - 1), 0)
		var rec_l := {slot = 1, type = "cottage", pad_h = 29, state = {kind = &"standing"}, info = info_l}
		var fb_l := _check_floating_buried(v_lift, pal, flat_g, 256, 160, 256, [rec_l])
		# Control 2: Cottage voxels ACTUALLY buried -6 voxels below pad_h (rec.pad_h stays 29!).
		var v_bury := VoxelVolume.new(); v_bury.create(Vector3i(256, 160, 256)); pal.apply_to(v_bury)
		v_bury.fill_box(Vector3i(0, 0, 0), Vector3i(255, 29, 255), pal.groups[&"dirt"][0])
		var info_b := ad.build(p_neg, v_bury, Vector3i(16, 24, 16), {ground_id = pal.groups[&"dirt"][0]})
		var rec_b := {slot = 2, type = "cottage", pad_h = 29, state = {kind = &"standing"}, info = info_b}
		var fb_b := _check_floating_buried(v_bury, pal, flat_g, 256, 160, 256, [rec_b])
		# Control 3: Two floating buildings -> detector MUST count floating == 2 (not capped at 1!).
		var fb_2 := _check_floating_buried(v_lift, pal, flat_g, 256, 160, 256, [rec_l, rec_l.duplicate(true)])
		_check("3b-NEG floating/buried catches real voxel lift (+6), bury (-6), and 2x lift",
				fb_l.floating == 1 and fb_b.buried == 1 and fb_2.floating == 2,
				"lifted=%d buried=%d two_lifted=%d" % [fb_l.floating, fb_b.buried, fb_2.floating])

	# 3b2. 6-connected floating solid voxel islands across ALL lots (well, shrine, cottages, ruins, fences) & village green
	#      + treetop ceiling clip check (y == ny - 1)!
	var vol_data := vol.get_data()
	var total_float_isl := 0
	var total_float_vox := 0
	var bad_slots: Array[String] = []
	var lot_fl_out: Array = []
	lot_fl_out.resize(placed.size() + 1)
	var green_r := Rect2i(res.centre_local.x - int(HamletStamper.GREEN_R), res.centre_local.y - int(HamletStamper.GREEN_R),
			int(HamletStamper.GREEN_R) * 2, int(HamletStamper.GREEN_R) * 2)
	var check_one_fl := func(i: int) -> void:
		var r := green_r if i == placed.size() else (placed[i].lot as Rect2i).grow(4)
		lot_fl_out[i] = _check_floating_islands_region(vol_data, pal, ground, nx, ny, nz, r)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(check_one_fl, placed.size() + 1))
	for i in placed.size():
		var fl: Dictionary = lot_fl_out[i]
		if int(fl.islands) > 0:
			total_float_isl += int(fl.islands)
			total_float_vox += int(fl.voxels)
			bad_slots.append("slot %d(%s):%d/%d" % [placed[i].slot, placed[i].type, fl.islands, fl.voxels])
	var fl_green: Dictionary = lot_fl_out[placed.size()]
	if int(fl_green.islands) > 0:
		total_float_isl += int(fl_green.islands)
		total_float_vox += int(fl_green.voxels)
		bad_slots.append("green:%d/%d" % [fl_green.islands, fl_green.voxels])
	# Check 0 voxels clipped at top of volume (y == ny - 1) -> V2-P1!
	var top_clips := 0
	var top_base := (ny - 1) * nx * nz
	for i in range(top_base, top_base + nx * nz):
		if vol_data[i] != 0:
			top_clips += 1
	_check("3b2 (%s) 0 floating 6-connected voxel islands (well/shrine/ruins/fences/green) & 0 treetop clips" % tag,
			total_float_isl == 0 and top_clips == 0,
			"islands=%d vox=%d top_clips=%d details=%s" % [total_float_isl, total_float_vox, top_clips, str(bad_slots)])
	if run_neg_controls:
		# Negative control: inject a 2x2x2 floating stone cube in empty air above well plaza -> MUST catch!
		var neg_v := VoxelVolume.new(); neg_v.create(Vector3i(32, 64, 32)); pal.apply_to(neg_v)
		neg_v.fill_box(Vector3i(0, 0, 0), Vector3i(31, 10, 31), pal.groups[&"dirt"][0])
		neg_v.fill_box(Vector3i(12, 24, 12), Vector3i(13, 25, 13), pal.groups[&"stone"][0])
		var fg := PackedInt32Array(); fg.resize(32 * 32); fg.fill(10)
		var fl_neg := _check_floating_islands_region(neg_v.get_data(), pal, fg, 32, 64, 32, Rect2i(0, 0, 32, 32))
		_check("3b2-NEG 6-connected floating detector catches injected 2x2x2 floating block",
				fl_neg.islands == 1 and fl_neg.voxels == 8,
				"islands=%d vox=%d (expected 1/8)" % [fl_neg.islands, fl_neg.voxels])

	# 3c. Natural terrain levelling / no harsh cliffs at lot edges or across terrain.
	var max_step := 0
	var cliff_cols := 0
	for z in range(1, nz - 1):
		var row := z * nx
		for x in range(1, nx - 1):
			var h := ground[row + x]
			var s := maxi(maxi(absi(h - ground[row + x + 1]), absi(h - ground[row + x - 1])),
					maxi(absi(h - ground[row + nx + x]), absi(h - ground[row - nx + x])))
			if s > max_step:
				max_step = s
			if s > 2:
				cliff_cols += 1
	_check("3c (%s) natural terrain blending (no harsh cliffs: max step <= 2)" % tag, max_step <= 2 and cliff_cols == 0,
			"max_step=%d cliff_cols=%d" % [max_step, cliff_cols])

	# 3d. Build solid-surface heightfield (fixed: zero 8-10 vox blind spot!) & check road/lane slopes under WalkRule.
	var wr := _build_walk_field(vol, pal, ground, nx, ny, nz)
	var feas: PackedByteArray = wr.feas
	var rest: PackedFloat32Array = wr.rest
	var road_chk := _check_roads_walkable(res, feas, rest)
	_check("3d (%s) walkable road & lane slopes (WalkRule)" % tag,
			road_chk.blocked == 0 and road_chk.bad_step == 0 and road_chk.max_slope <= 0.6,
			"pts=%d blocked=%d bad_step=%d max_slope=%.3f" % [road_chk.pts, road_chk.blocked, road_chk.bad_step, road_chk.max_slope])
	if run_neg_controls:
		# Negative control for 8-10 vox blind spot: g+3 ledge next to a 10-vox solid wall -> WalkRule MUST reject!
		var wv := VoxelVolume.new(); wv.create(Vector3i(48, 80, 48)); pal.apply_to(wv)
		wv.fill_box(Vector3i(0, 0, 0), Vector3i(47, 20, 47), pal.groups[&"dirt"][0])
		wv.fill_box(Vector3i(10, 21, 10), Vector3i(23, 23, 38), pal.groups[&"stone"][0])   # g+3 ledge
		wv.fill_box(Vector3i(24, 21, 10), Vector3i(32, 30, 38), pal.groups[&"stone"][0])   # 10-vox wall (g+1..g+10)
		var wg := PackedInt32Array(); wg.resize(48 * 48); wg.fill(20)
		var wwr := _build_walk_field(wv, pal, wg, 48, 80, 48)
		var wall_reach := _walk_flood(wwr.feas, wwr.rest, 48, 48, Vector2i(14, 24))
		var climbed_wall := wall_reach[24 * 48 + 28] == 1
		_check("3d-NEG walk-field catches 10-vox solid wall beside g+3 ledge (no 8-10 vox blind spot)",
				not climbed_wall and wwr.gh[24 * 48 + 26] == 30,
				"wall_gh=%d climbed_onto_wall=%s" % [wwr.gh[24 * 48 + 26], str(climbed_wall)])

	# 3e. Door orientation: every non-well building faces its bordering road, lane, or village green.
	var non_well := 0
	var bad_orient := 0
	for rec: Dictionary in placed:
		if rec.type == "well":
			continue
		non_well += 1
		if rec.info.is_empty():
			bad_orient += 1
			continue
		var fdir: Vector3i = rec.info.door_facing
		var lot: Rect2i = rec.lot
		var lot_c := Vector2(lot.get_center())
		var probe := lot_c + Vector2(float(fdir.x) * (float(lot.size.x) * 0.5 + 16.0), float(fdir.z) * (float(lot.size.y) * 0.5 + 16.0))
		var best_d := probe.distance_to(Vector2(res.centre_local)) - (HamletStamper.GREEN_R + 28.0)
		for seg: Dictionary in res.road_segs:
			best_d = minf(best_d, HamletStamper._dist_seg(probe, seg.a, seg.b) - float(seg.hw))
		if best_d > 22.0:
			bad_orient += 1
			_log("    ORIENT slot %d facing=%s probe=%s dist=%.1f" % [rec.slot, rec.facing, probe, best_d])
	_check("3e (%s) doors face roads/lanes/green" % tag, bad_orient == 0,
			"bad_orient=%d / %d" % [bad_orient, non_well])

	# 3f. On-foot reachability + strict D1 (full 12x32 rect) + strict D3 steps + interior 3D capsule/stairs & 0 overhangs!
	var spawn: Vector3i = res.anchors.spawn_road
	var reached := _walk_flood(feas, rest, nx, nz, Vector2i(spawn.x, spawn.z))
	var doors_total := 0
	var doors_reached := 0
	var d1_bad := 0
	var d3_bad := 0
	var int_bad := 0
	var overhang_total := 0
	var missing_tables := 0
	var unreached_list: Array[String] = []
	for rec: Dictionary in placed:
		if rec.info.is_empty():
			continue
		doors_total += 1
		var st_p: Vector3i = rec.info.street
		var ok_reach := _near_reached(reached, nx, nz, Vector2i(st_p.x, st_p.z), 8)
		if ok_reach:
			doors_reached += 1
		else:
			unreached_list.append("slot %d (%s at %s)" % [rec.slot, rec.type, st_p])
		if HamletPlanAdapter.resolve_has_door(rec):
			var dw: Vector3i = rec.info.door_world_pos
			var fdir: Vector3i = rec.info.door_facing
			var lat := Vector3i(absi(fdir.z), 0, absi(fdir.x))
			# Strict D1: contiguous 12-wide x 32-tall clear opening!
			var best_run := 0
			var cur_run := 0
			for dl in range(-8, 9):
				var col_clear := true
				for dy in range(0, 32):
					if _is_solid(vol, pal, dw.x + lat.x * dl, dw.y + dy, dw.z + lat.z * dl):
						col_clear = false
						break
				if col_clear:
					cur_run += 1
					best_run = maxi(best_run, cur_run)
				else:
					cur_run = 0
			if best_run < 12:
				d1_bad += 1
				_log("    D1 slot %d (%s): contig_12x32_w=%d at %s" % [rec.slot, rec.type, best_run, dw])
			# Strict D3: walk from outside steps (d=20) to door threshold (d=0) along centre column: every step rise <= 4!
			var prev_top := int(rec.pad_h)
			var step_fail := false
			for dist_out in range(20, -1, -1):
				var sx := dw.x + fdir.x * dist_out
				var sz := dw.z + fdir.z * dist_out
				var top := int(rec.pad_h)
				for y in range(int(rec.pad_h) + 1, dw.y + 4):
					if _is_solid(vol, pal, sx, y, sz):
						top = y
					else:
						break
				if top - prev_top > 4:
					step_fail = true
					break
				prev_top = top
			if step_fail or (dw.y - 1) - prev_top > 4:
				d3_bad += 1
				_log("    D3 slot %d (%s): step rise > 4 at %s" % [rec.slot, rec.type, dw])
			# Interior checks on standing/rebuilt occupied dwellings (overhangs, tables, 3D capsule flood + stairs!).
			var st_d: Dictionary = rec.state
			if st_d.get("kind", &"standing") in [&"standing", &"rebuilt"] and not bool(st_d.get("abandoned", false)) and rec.type != "barn":
				var anc: Dictionary = rec.info.get("anchors", {})
				var ov := int(anc.get(&"overhangs", 0))
				overhang_total += ov
				for ln: String in anc.get(&"interior_log", PackedStringArray()):
					if ln == "table g: no place":
						missing_tables += 1
						_log("    MISSING TABLE slot %d (%s)" % [rec.slot, rec.type])
				if not _check_interior_capsule(vol, pal, rec):
					int_bad += 1
					_log("    INTERIOR REACH FAIL slot %d (%s)" % [rec.slot, rec.type])
	_check("3f (%s) on-foot reachability, strict D1/D3, interior capsule/stairs, 0 overhangs & tables" % tag,
			doors_reached == doors_total and d1_bad == 0 and d3_bad == 0 and int_bad == 0 and overhang_total == 0 and missing_tables == 0,
			"reached=%d/%d d1_bad=%d d3_bad=%d int_bad=%d overhangs=%d no_table=%d unreached=%s" % [
				doors_reached, doors_total, d1_bad, d3_bad, int_bad, overhang_total, missing_tables, str(unreached_list)
			])
	if run_neg_controls:
		# 3f-NEG: plug the stair landing on an occupied 2-storey cottage -> _check_interior_capsule MUST fail!
		var st_rec: Dictionary = {}
		for rec: Dictionary in placed:
			var st_d: Dictionary = rec.state
			if st_d.get("kind", &"standing") in [&"standing", &"rebuilt"] and not bool(st_d.get("abandoned", false)) \
					and rec.type != "barn" and not rec.info.is_empty() \
					and rec.info.get("floors", []).size() >= 2 and not rec.info.get("stair_links", []).is_empty():
				st_rec = rec
				break
		if not st_rec.is_empty():
			var sl: Dictionary = st_rec.info.stair_links[0]
			var s_to: Vector3i = sl.to
			var s_from: Vector3i = sl.from
			var s_mid := Vector3i((s_from.x + s_to.x) / 2, (s_from.y + s_to.y) / 2, (s_from.z + s_to.z) / 2)
			var saved_st: Array = []
			var stone_st: int = pal.groups[&"stone"][0]
			for pt: Vector3i in [s_mid, s_to]:
				for dy in range(0, 28):
					var yy := pt.y + dy
					if yy < 0 or yy >= ny: continue
					for dz in range(-12, 13):
						var zz := pt.z + dz
						if zz < 0 or zz >= nz: continue
						for dx in range(-12, 13):
							var xx := pt.x + dx
							if xx < 0 or xx >= nx: continue
							saved_st.append([xx, yy, zz, vol.get_voxel(xx, yy, zz)])
							vol.set_voxel(xx, yy, zz, stone_st)
			var st_neg_ok := _check_interior_capsule(vol, pal, st_rec)
			for e: Array in saved_st:
				vol.set_voxel(int(e[0]), int(e[1]), int(e[2]), int(e[3]))
			_check("3f-NEG blocked 2-storey stair FAILS interior 3D capsule flood",
					not st_neg_ok, "slot %d reached_upper=%s (expected false)" % [st_rec.slot, str(st_neg_ok)])

	# 3g-NEG: REAL VOXEL BARRICADE around slot 2 (builds solid stone wall in vol & re-runs _build_walk_field!).
	if run_neg_controls:
		var slot2: Dictionary = {}
		for rec: Dictionary in placed:
			if rec.slot == 2:
				slot2 = rec
				break
		if not slot2.is_empty():
			var lr: Rect2i = slot2.lot
			var x0 := maxi(6, lr.position.x - 4)
			var z0 := maxi(6, lr.position.y - 4)
			var x1 := mini(nx - 7, lr.end.x + 3)
			var z1 := mini(nz - 7, lr.end.y + 3)
			# Snapshot voxels along the perimeter wall so we restore `vol` cleanly afterwards!
			var saved: Array = []
			var stone_id: int = pal.groups[&"stone"][0]
			for z in range(z0, z1 + 1):
				for x in range(x0, x1 + 1):
					var on_ring := x < x0 + 6 or x > x1 - 6 or z < z0 + 6 or z > z1 - 6
					if not on_ring:
						continue
					var g := ground[z * nx + x]
					for y in range(g + 1, mini(ny - 1, g + 22)):
						var old_v := vol.get_voxel(x, y, z)
						saved.append([x, y, z, old_v])
						vol.set_voxel(x, y, z, stone_id)
			var neg_feas := feas.duplicate()
			var neg_rest := rest.duplicate()
			_patch_walk_field_box(vol, pal, ground, nx, ny, nz, Rect2i(x0, z0, x1 - x0 + 1, z1 - z0 + 1), neg_feas, neg_rest)
			var neg_reached := _walk_flood(neg_feas, neg_rest, nx, nz, Vector2i(spawn.x, spawn.z))
			var st2: Vector3i = slot2.info.street
			var ok_neg := _near_reached(neg_reached, nx, nz, Vector2i(st2.x, st2.z), 8)
			# Restore `vol` cleanly.
			for e: Array in saved:
				vol.set_voxel(int(e[0]), int(e[1]), int(e[2]), int(e[3]))
			_check("3g-NEG real voxel barricade ringing slot 2 FAILS reachability via _build_walk_field",
					not ok_neg, "slot 2 reached=%s (expected false)" % str(ok_neg))

	# 3h. Village green prop human scale (H1/H4 >= 32, crate inside sr, signs >= 1).
	var green_ok := _check_green_props_scale(res)
	_check("3h (%s) village green props H1/H4 headroom (>= 32), crate inside sr & signs >= 1" % tag,
			green_ok.ok, green_ok.detail)


func _gate_edge_inputs() -> void:
	_log("\n--- GATE 3i: Adversarial Edge Inputs (E2, E3, E5, P2, P3) ---")
	var pal := HamletPalette.new()
	var fast := _FastBoxAdapter.new(pal)

	# E2: Explicit `b.facing = "north"` MUST be preserved verbatim (not overwritten).
	var site_e2 := {
		centre = [0, 0], footprint = [-256, -256, 256, 256], biome = "temperate_meadow", biome_class = "meadow",
		culture = 0, wealth_tier = 1, name_seed = 11,
		roads = [{from = [0, 0], end = [0, 256]}],
		buildings = [
			{slot = 0, type = "well", lot = [-24, -24, 24, 24], storeys = 1, plan_seed = 1},
			{slot = 1, type = "cottage", lot = [144, -112, 368, 112], storeys = 1, plan_seed = 2, facing = "north"},
		],
	}
	var res_e2 := HamletStamper.new(pal).stamp(site_e2, fast)
	var e2_ok: bool = res_e2.placed[1].facing == &"north" and res_e2.placed[1].info.facing == &"north"
	_check("3i-E2 explicit b.facing preserved verbatim", e2_ok, "got facing=%s" % str(res_e2.placed[1].facing))

	# E3: West-of-green shrine facing `"east"` gets flanking shade trees behind/beside it (> 0 bark/trunk voxels).
	var site_e3 := {
		centre = [0, 0], footprint = [-384, -256, 256, 256], biome = "temperate_meadow", biome_class = "meadow",
		culture = 0, wealth_tier = 1, name_seed = 19,
		roads = [{from = [0, 0], end = [0, 256]}],
		buildings = [
			{slot = 0, type = "well", lot = [-24, -24, 24, 24], storeys = 1, plan_seed = 1},
			{slot = 1, type = "wayside_shrine", lot = [-368, -112, -144, 112], storeys = 1, plan_seed = 3, facing = "east"},
		],
	}
	var res_e3 := HamletStamper.new(pal).stamp(site_e3, GrammarAdapter.new(pal))
	var sr3: Rect2i = res_e3.placed[1].lot
	var tree_ids: Array = pal.groups[&"bark"] + pal.groups[&"pinebark"] + pal.groups[&"birch"]
	var tree_vox := 0
	var v3: VoxelVolume = res_e3.volume
	for y in range(int(res_e3.placed[1].pad_h) + 5, int(res_e3.placed[1].pad_h) + 45):
		for z in range(sr3.position.y, sr3.end.y):
			for x in range(sr3.position.x, sr3.end.x):
				if v3.get_voxel(x, y, z) in tree_ids:
					tree_vox += 1
	_check("3i-E3 west-of-green shrine facing east gets flanking shade trees", tree_vox > 100,
			"shrine_lot_trunk_vox=%d" % tree_vox)

	# E5: Dense non-256-grid lots 8 vox apart -> 0 road/lane columns carved inside any building lot!
	var site_e5 := {
		centre = [0, 0], footprint = [-256, -256, 512, 256], biome = "temperate_meadow", biome_class = "meadow",
		culture = 0, wealth_tier = 1, name_seed = 23,
		roads = [],
		buildings = [
			{slot = 0, type = "cottage", lot = [0, -80, 160, 80], storeys = 1, plan_seed = 10},
			{slot = 1, type = "cottage", lot = [168, -80, 328, 80], storeys = 1, plan_seed = 11},
		],
	}
	var res_e5 := HamletStamper.new(pal).stamp(site_e5, fast)
	var cut_cols := 0
	var seg_hits := 0
	var sk5: PackedByteArray = res_e5.surface_kind
	var nx5: int = res_e5.nx
	for rec: Dictionary in res_e5.placed:
		var lr: Rect2i = rec.lot
		for seg: Dictionary in res_e5.road_segs:
			if HamletStamper._seg_hits_rect(seg.a, seg.b, lr, float(seg.hw)):
				seg_hits += 1
		for z in range(lr.position.y, lr.end.y):
			for x in range(lr.position.x, lr.end.x):
				if sk5[z * nx5 + x] in [1, 2]:
					cut_cols += 1
	_check("3i-E5 dense non-256-grid lots suffer 0 road/lane columns inside lots",
			cut_cols == 0 and seg_hits == 0 and res_e5.road_segs.is_empty(),
			"cut_cols=%d seg_hits=%d road_segs=%d" % [cut_cols, seg_hits, res_e5.road_segs.size()])

	# P2: Wide expanded building near lot edge -> 0 fence posts/rails stamped inside building footprint!
	var site_p2 := {
		centre = [0, 0], footprint = [-256, -256, 256, 256], biome = "temperate_meadow", biome_class = "meadow",
		culture = 0, wealth_tier = 2, name_seed = 31,
		roads = [{from = [0, 0], end = [0, -256]}],
		buildings = [
			{slot = 0, type = "cottage", lot = [-96, -96, 96, 96], storeys = 2, plan_seed = 55,
			 history = [{tick = 0, change = "founded"}, {tick = 100, change = "expanded"}]},
		],
	}
	var res_p2 := HamletStamper.new(pal).stamp(site_p2, GrammarAdapter.new(pal))
	var fl_p2 := _check_floating_islands_region((res_p2.volume as VoxelVolume).get_data(), pal, res_p2.ground, res_p2.nx, res_p2.ny, res_p2.nz,
			(res_p2.placed[0].lot as Rect2i).grow(4))
	_check("3i-P2 tight/wide expanded lot has 0 fence-in-wall & 0 floating voxels",
			fl_p2.islands == 0 and (res_p2.placed[0].lot as Rect2i).encloses(res_p2.placed[0].info.footprint),
			"float_isl=%d fp=%s lot=%s" % [fl_p2.islands, res_p2.placed[0].info.footprint, res_p2.placed[0].lot])

	# P3: 0-road isolated settlement -> spawn_road is clear and WalkRule-feasible!
	var site_p3 := {
		centre = [0, 0], footprint = [-384, -384, 384, 384], biome = "temperate_meadow", biome_class = "meadow",
		culture = 0, wealth_tier = 3, name_seed = 37,
		roads = [],
		buildings = [
			{slot = 0, type = "well", lot = [-24, -24, 24, 24], storeys = 1, plan_seed = 1},
			{slot = 1, type = "cottage", lot = [144, 144, 368, 368], storeys = 1, plan_seed = 2},
		],
	}
	var res_p3 := HamletStamper.new(pal).stamp(site_p3, fast)
	var wr_p3 := _build_walk_field(res_p3.volume, pal, res_p3.ground, res_p3.nx, res_p3.ny, res_p3.nz)
	var sp3: Vector3i = res_p3.anchors.spawn_road
	var p3_feas: bool = wr_p3.feas[sp3.z * res_p3.nx + sp3.x] == 1
	_check("3i-P3 0-road isolated settlement spawn_road is clear & WalkRule-feasible", p3_feas,
			"spawn=%s feas=%d" % [sp3, wr_p3.feas[sp3.z * res_p3.nx + sp3.x]])


func _gate_multiseed_and_biomes() -> void:
	_log("\n--- GATE 3j: Multi-Seed Road-vs-Lot Clearance (V2-F1) & Biome Differentiation (V2-F7) ---")
	var pal := HamletPalette.new()
	var fast := _FastBoxAdapter.new(pal)
	var sites_to_check := [
		{name = "Toriven (6-road forest)", cfg = {preset = "shattered_provinces", seed = 21, settlement = 42, years = 40, ignite_year = -1}, full = false},
		{name = "Galunias (meadow)", cfg = {preset = "frontier_colonies", seed = 7, settlement = 2, years = 40, ignite_year = -1}, full = false},
		{name = "Caelunmund (48-bldg meadow)", cfg = {preset = "old_empire", seed = 1, settlement = 5, years = 40, ignite_year = -1}, full = false},
		{name = "Bramaias (alpine mountain)", cfg = {preset = "shattered_provinces", seed = 21, settlement = 30, years = 40, ignite_year = -1}, full = true},
	]
	var pine_share_mountain := 0.0
	var tile_vox_mountain := 0
	var top_clips_mountain := 0
	for entry: Dictionary in sites_to_check:
		var site := SiteSource.from_chronicle(entry.cfg)
		var ad: HamletPlanAdapter = GrammarAdapter.new(pal) if bool(entry.full) else fast
		var res := HamletStamper.new(pal).stamp(site, ad)
		var wr := _build_road_walk_field(res.volume, pal, res.ground, res.nx, res.ny, res.nz, res.road_segs)
		var rc := _check_roads_walkable(res, wr.feas, wr.rest)
		var green_ok := _check_green_props_scale(res)
		var ok: bool = int(rc.blocked) == 0 and int(rc.bad_step) == 0 and float(rc.max_slope) <= 0.6 and bool(green_ok.ok)
		_check("3j road & green gate on %s" % entry.name, ok,
				"bldgs=%d pts=%d blocked=%d bad_step=%d max_slope=%.3f %s" % [
					res.placed.size(), rc.pts, rc.blocked, rc.bad_step, rc.max_slope, green_ok.detail
				])
		if bool(entry.full):
			# Measure mountain/alpine flora composition, 0 red-tile roofs, and 0 treetop clips (parallel LUT scan!).
			var v: VoxelVolume = res.volume
			var data := v.get_data()
			var cat := PackedByteArray()
			cat.resize(256)
			for id: int in pal.groups[&"pine"]: cat[id] = 1
			for id: int in pal.groups[&"oakleaf"]: cat[id] = 2
			for id: int in pal.groups[&"tile"]: cat[id] = 3
			var sxz_m: int = res.nx * res.nz
			var ny_m: int = res.ny
			var y_counts: Array = []
			y_counts.resize(ny_m)
			var scan_y := func(yy: int) -> void:
				var p_c := 0; var o_c := 0; var t_c := 0
				var base := yy * sxz_m
				for off in sxz_m:
					var c := cat[data[base + off]]
					if c == 1: p_c += 1
					elif c == 2: o_c += 1
					elif c == 3: t_c += 1
				y_counts[yy] = [p_c, o_c, t_c]
			WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(scan_y, ny_m))
			var n_pine := 0; var n_oak := 0
			for yy in ny_m:
				var ct: Array = y_counts[yy]
				n_pine += int(ct[0]); n_oak += int(ct[1]); tile_vox_mountain += int(ct[2])
			pine_share_mountain = 100.0 * float(n_pine) / float(maxi(1, n_pine + n_oak))
			var top_base := (ny_m - 1) * sxz_m
			for off in sxz_m:
				if data[top_base + off] != 0:
					top_clips_mountain += 1
	# Also test wetland biome dressing (reeds + mud + birch).
	var wet_site := {
		centre = [0, 0], footprint = [-384, -384, 384, 384], biome = "fen", biome_class = "wetland",
		culture = 4, wealth_tier = 1, name_seed = 41, roads = [{from = [0, 0], end = [0, 384]}],
		buildings = [
			{slot = 0, type = "well", lot = [-24, -24, 24, 24], storeys = 1, plan_seed = 1},
			{slot = 1, type = "cottage", lot = [144, 144, 368, 368], storeys = 1, plan_seed = 2},
		],
	}
	var res_wet := HamletStamper.new(pal).stamp(wet_site, GrammarAdapter.new(pal))
	var wet_data := (res_wet.volume as VoxelVolume).get_data()
	var reed_ids: Array = pal.groups[&"reed"]
	var mud_ids: Array = pal.groups[&"mud"]
	var birch_ids: Array = pal.groups[&"birchleaf"]
	var n_reed := 0; var n_mud := 0; var n_birch := 0
	for b_id in wet_data:
		if b_id in reed_ids: n_reed += 1
		elif b_id in mud_ids: n_mud += 1
		elif b_id in birch_ids: n_birch += 1
	_check("3j-biome mountain/alpine pine dominance (>= 70%), 0 red tile roofs, 0 treetop clips & wetland reeds/mud/birch",
			pine_share_mountain >= 70.0 and tile_vox_mountain == 0 and top_clips_mountain == 0 and n_reed > 200 and n_mud > 1000 and n_birch > 200,
			"alpine_pine=%.1f%% alpine_tile=%d top_clips=%d wet_reed=%d wet_mud=%d wet_birch=%d" % [
				pine_share_mountain, tile_vox_mountain, top_clips_mountain, n_reed, n_mud, n_birch
			])


# ================================================================== helpers

func _diff_rect_voxels(da: PackedByteArray, db: PackedByteArray, nx: int, nz: int, ny: int, r: Rect2i, y_min: int) -> int:
	var sxz := nx * nz
	var d := 0
	var x0 := maxi(0, r.position.x)
	var x1 := mini(nx, r.end.x)
	var z0 := maxi(0, r.position.y)
	var z1 := mini(nz, r.end.y)
	for y in range(maxi(0, y_min), ny):
		var by := y * sxz
		for z in range(z0, z1):
			var row := by + z * nx
			for x in range(x0, x1):
				if da[row + x] != db[row + x]:
					d += 1
	return d


## Real voxel floating & buried detector:
##   - Checks that building voxels ACTUALLY sit on pad_h + 1 (catches buildings lifted in vol even when pad_h unchanged!)
##   - Checks that terrain solidly supports pad_h - 1 / pad_h - 2 under grounded columns
##   - Checks perimeter terrain within +-1 of pad_h AND that the building's plinth/door isn't buried below pad_h
##     (catches buildings buried in vol even when pad_h unchanged!)
##   - Counts EVERY offending building independently.
func _check_floating_buried(vol: VoxelVolume, pal: HamletPalette, ground: PackedInt32Array,
		nx: int, ny: int, nz: int, placed: Array) -> Dictionary:
	var floating := 0
	var buried := 0
	var checked := 0
	for rec: Dictionary in placed:
		if rec.info.is_empty():
			continue
		var gfp: Rect2i = HamletPlanAdapter.resolve_ground_footprint(rec.info)
		if gfp.size == Vector2i.ZERO:
			continue
		checked += 1
		var pad_h: int = int(rec.pad_h)
		var is_float := false
		var is_buried := false
		var st_d: Dictionary = rec.get("state", {})
		var kind: StringName = st_d.get("kind", &"standing")
		# 1. Inspect actual voxels inside gfp: grounded buildings must touch pad_h + 1 (not hover above air!).
		var cols_base := 0
		var cols_upper := 0
		var unsupp_cols := 0
		for z in range(gfp.position.y, gfp.end.y, 2):
			for x in range(gfp.position.x, gfp.end.x, 2):
				var s_base := _is_solid(vol, pal, x, pad_h + 1, z)
				if s_base:
					cols_base += 1
					if not _is_solid(vol, pal, x, pad_h, z) or not _is_solid(vol, pal, x, pad_h - 1, z):
						unsupp_cols += 1
				else:
					# Check if structure exists above pad_h + 2 with air underneath!
					for yy in range(pad_h + 3, mini(ny, pad_h + 30), 2):
						if _is_solid(vol, pal, x, yy, z):
							cols_upper += 1
							break
		if unsupp_cols > 0:
			is_float = true
		if kind != &"cleared" and cols_base == 0 and cols_upper > 0:
			is_float = true
		# 2. Detect buried buildings in vol:
		#    a) Perimeter terrain > pad_h + 1, OR
		#    b) Door threshold submerged below pad_h + 4 (normal v2 cottage door threshold sits at pad_h + 7..8), OR
		#    c) Standing cottage interior floor submerged (`floors[0].y < pad_h + 4`).
		var bad_perim_hi := 0
		var bad_perim_lo := 0
		var ring := gfp.grow(2)
		for x in range(ring.position.x, ring.end.x, 3):
			for z: int in [ring.position.y, ring.end.y - 1]:
				if x >= 0 and z >= 0 and x < nx and z < nz:
					var gh_v := ground[z * nx + x]
					if gh_v > pad_h + 1:
						bad_perim_hi += 1
					elif gh_v < pad_h - 1:
						bad_perim_lo += 1
		for z in range(ring.position.y, ring.end.y, 3):
			for x: int in [ring.position.x, ring.end.x - 1]:
				if x >= 0 and z >= 0 and x < nx and z < nz:
					var gh_v := ground[z * nx + x]
					if gh_v > pad_h + 1:
						bad_perim_hi += 1
					elif gh_v < pad_h - 1:
						bad_perim_lo += 1
		if bad_perim_hi > 0:
			is_buried = true
		if bad_perim_lo > 0:
			is_float = true
		if HamletPlanAdapter.resolve_has_door(rec):
			var dw: Vector3i = rec.info.door_world_pos
			if dw.y < pad_h + 4:
				is_buried = true
			elif dw.y > pad_h + 10:
				is_float = true
		if is_float:
			floating += 1
		if is_buried:
			buried += 1
	return {floating = floating, buried = buried, checked = checked}


## 6-connected ground-support BFS over a sub-region `rect`: reads directly from `data` (thread-safe & 10x faster!).
func _check_floating_islands_region(data: PackedByteArray, pal: HamletPalette, ground: PackedInt32Array,
		nx: int, ny: int, nz: int, rect: Rect2i) -> Dictionary:
	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	solid_tab.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0

	var x0 := maxi(0, rect.position.x)
	var z0 := maxi(0, rect.position.y)
	var x1 := mini(nx, rect.end.x)
	var z1 := mini(nz, rect.end.y)
	var rw := x1 - x0
	var rd := z1 - z0
	if rw <= 0 or rd <= 0:
		return {islands = 0, voxels = 0}

	var sxz := nx * nz
	var min_g := ny
	for z in range(z0, z1):
		var row := z * nx
		for x in range(x0, x1):
			var gv := ground[row + x]
			if gv < min_g:
				min_g = gv
	var y0 := maxi(0, min_g - 2)
	var y1 := y0
	for y in range(ny - 1, y0, -1):
		var by := y * sxz
		var found := false
		for z in range(z0, z1):
			var row := by + z * nx
			for x in range(x0, x1):
				if data[row + x] != 0:
					found = true
					break
			if found:
				break
		if found:
			y1 = y
			break
	var rh := y1 - y0 + 1
	if rh <= 1:
		return {islands = 0, voxels = 0}

	var stride_y := rw * rd
	var total := rw * rd * rh
	var sol := PackedByteArray()
	sol.resize(total)
	var vis := PackedByteArray()
	vis.resize(total)
	var queue := PackedInt32Array()

	for y in range(y0, y1 + 1):
		var ly := y - y0
		var by := ly * stride_y
		var dby := y * sxz
		for z in range(z0, z1):
			var lz := z - z0
			var bz := by + lz * rw
			var grow := z * nx
			var drow := dby + grow
			for x in range(x0, x1):
				var v := data[drow + x]
				if v == 0 or solid_tab[v] == 0:
					continue
				var lx := x - x0
				var idx := bz + lx
				sol[idx] = 1
				if y <= ground[grow + x] or lx == 0 or lx == rw - 1 or lz == 0 or lz == rd - 1:
					vis[idx] = 1
					queue.append(idx)

	var head := 0
	while head < queue.size():
		var idx := queue[head]
		head += 1
		var ly := idx / stride_y
		var rem := idx - ly * stride_y
		var lz := rem / rw
		var lx := rem - lz * rw
		if lx > 0 and sol[idx - 1] == 1 and vis[idx - 1] == 0:
			vis[idx - 1] = 1; queue.append(idx - 1)
		if lx + 1 < rw and sol[idx + 1] == 1 and vis[idx + 1] == 0:
			vis[idx + 1] = 1; queue.append(idx + 1)
		if lz > 0 and sol[idx - rw] == 1 and vis[idx - rw] == 0:
			vis[idx - rw] = 1; queue.append(idx - rw)
		if lz + 1 < rd and sol[idx + rw] == 1 and vis[idx + rw] == 0:
			vis[idx + rw] = 1; queue.append(idx + rw)
		if ly > 0 and sol[idx - stride_y] == 1 and vis[idx - stride_y] == 0:
			vis[idx - stride_y] = 1; queue.append(idx - stride_y)
		if ly + 1 < rh and sol[idx + stride_y] == 1 and vis[idx + stride_y] == 0:
			vis[idx + stride_y] = 1; queue.append(idx + stride_y)

	# Count disconnected floating islands among unvisited solid voxels!
	var islands := 0
	var fvox := 0
	for i in total:
		if sol[i] == 1 and vis[i] == 0:
			islands += 1
			var iq := PackedInt32Array([i])
			vis[i] = 1
			var ih := 0
			while ih < iq.size():
				var cur := iq[ih]
				ih += 1
				fvox += 1
				var ly := cur / stride_y
				var rem := cur - ly * stride_y
				var lz := rem / rw
				var lx := rem - lz * rw
				if lx > 0 and sol[cur - 1] == 1 and vis[cur - 1] == 0:
					vis[cur - 1] = 1; iq.append(cur - 1)
				if lx + 1 < rw and sol[cur + 1] == 1 and vis[cur + 1] == 0:
					vis[cur + 1] = 1; iq.append(cur + 1)
				if lz > 0 and sol[cur - rw] == 1 and vis[cur - rw] == 0:
					vis[cur - rw] = 1; iq.append(cur - rw)
				if lz + 1 < rd and sol[cur + rw] == 1 and vis[cur + rw] == 0:
					vis[cur + rw] = 1; iq.append(cur + rw)
				if ly > 0 and sol[cur - stride_y] == 1 and vis[cur - stride_y] == 0:
					vis[cur - stride_y] = 1; iq.append(cur - stride_y)
				if ly + 1 < rh and sol[cur + stride_y] == 1 and vis[cur + stride_y] == 0:
					vis[cur + stride_y] = 1; iq.append(cur + stride_y)
	return {islands = islands, voxels = fvox}


func _check_roads_walkable(res: Dictionary, feas: PackedByteArray, rest: PackedFloat32Array) -> Dictionary:
	var nx: int = res.nx
	var nz: int = res.nz
	var pts := 0
	var blocked := 0
	var bad_step := 0
	var max_slope := 0.0
	for seg: Dictionary in res.road_segs:
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var dist_len := a.distance_to(b)
		var steps := maxi(1, int(dist_len / 2.0))
		var prev := Vector2i(-1, -1)
		for k in range(steps + 1):
			var p := a.lerp(b, float(k) / float(steps))
			var c := Vector2i(roundi(p.x), roundi(p.y))
			if c.x < 10 or c.y < 10 or c.x >= nx - 10 or c.y >= nz - 10:
				continue
			if p.distance_to(Vector2(res.centre_local)) < 22.0:
				prev = Vector2i(-1, -1)
				continue
			pts += 1
			var idx := c.y * nx + c.x
			if feas[idx] == 0:
				blocked += 1
			elif prev.x >= 0 and prev != c:
				var d := Vector2(c - prev).length()
				if d > 0.0:
					max_slope = maxf(max_slope, absf(rest[idx] - rest[prev.y * nx + prev.x]) / d)
				if absi(c.x - prev.x) <= 1 and absi(c.y - prev.y) <= 1:
					if not WalkRule.can_step(feas, rest, nx, nz, prev, c):
						bad_step += 1
			prev = c
	return {pts = pts, blocked = blocked, bad_step = bad_step, max_slope = max_slope}


## Canonical 3D capsule interior flood (exact _Walk3D algorithm from walkability.gd / cottages gates.gd):
##   CAP_H = 26, STEP = 4, disc dx^2+dz^2 <= 20 clear on [y+STEP .. y+CAP_H), center clear on [y .. y+CAP_H),
##   support top within dx^2+dz^2 <= 6. Starts just inside front door and confirms ground floor reachability
##   AND upper floor reachability via stairs on 2-storey occupied dwellings!
func _check_interior_capsule(vol: VoxelVolume, pal: HamletPalette, rec: Dictionary) -> bool:
	const CAP_H := 26
	const STEP := 4
	var fp: Rect2i = rec.info.footprint
	var dw: Vector3i = rec.info.door_world_pos
	var fdir: Vector3i = rec.info.door_facing
	var floors: Array = rec.info.get("floors", [])
	if floors.is_empty():
		return true
	var seed := dw - fdir * 6
	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	solid_tab.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	var sz := vol.get_size()
	var box := fp.grow(6)
	var bx0 := maxi(0, box.position.x)
	var bz0 := maxi(0, box.position.y)
	var bx1 := mini(sz.x, box.end.x)
	var bz1 := mini(sz.z, box.end.y)
	var bw := bx1 - bx0
	var bd := bz1 - bz0
	if bw <= 10 or bd <= 10:
		return false
	var y_lo := maxi(0, dw.y - 8)
	var y_hi := dw.y + 84
	for fl: Dictionary in floors:
		y_hi = maxi(y_hi, int(fl.y) + 24)
	y_hi = mini(sz.y - CAP_H - 2, y_hi)
	var ny := mini(sz.y, y_hi + CAP_H + 2) - y_lo
	if ny <= CAP_H + 2:
		return false
	var data := vol.get_data()
	var sx := sz.x
	var sy_stride := sz.x * sz.z
	var pre := PackedInt32Array()
	pre.resize(bw * bd * (ny + 1))
	for lz in bd:
		var wz := bz0 + lz
		for lx in bw:
			var wx := bx0 + lx
			var base := (lz * bw + lx) * (ny + 1)
			var acc := 0
			pre[base] = 0
			var col_off := wx + sx * wz
			for k in ny:
				acc += solid_tab[data[col_off + sy_stride * (y_lo + k)]]
				pre[base + k + 1] = acc
	var tops := {}
	for lz in bd:
		for lx in bw:
			var base := (lz * bw + lx) * (ny + 1)
			var ys := PackedInt32Array()
			for k in range(1, mini(ny - CAP_H, y_hi - y_lo)):
				if pre[base + k] - pre[base + k - 1] == 1 and pre[base + k + 1] - pre[base + k] == 0:
					ys.append(k)
			if not ys.is_empty():
				tops[Vector2i(lx, lz)] = ys
	var offs: Array[Vector2i] = []
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				offs.append(Vector2i(dx, dz))
	var sup: Array[Vector2i] = []
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if dx * dx + dz * dz <= 6:
				sup.append(Vector2i(dx, dz))
	var stands := {}
	for lz in range(5, bd - 5):
		for lx in range(5, bw - 5):
			var cand := {}
			for so: Vector2i in sup:
				var t: Variant = tops.get(Vector2i(lx + so.x, lz + so.y))
				if t != null:
					for k: int in t:
						cand[k] = true
			if cand.is_empty():
				continue
			var base := (lz * bw + lx) * (ny + 1)
			var ys := PackedInt32Array()
			for k: int in cand:
				if pre[base + k + CAP_H] - pre[base + k] != 0:
					continue
				var ok := true
				for of: Vector2i in offs:
					var b2 := ((lz + of.y) * bw + lx + of.x) * (ny + 1)
					if pre[b2 + k + CAP_H] - pre[b2 + k + STEP] != 0:
						ok = false
						break
				if ok:
					ys.append(y_lo + k)
			if not ys.is_empty():
				ys.sort()
				stands[Vector2i(bx0 + lx, bz0 + lz)] = ys
	var best := Vector3i(-1, -1, -1)
	var bdist := 1 << 30
	for dz in range(-12, 13):
		for dx in range(-12, 13):
			var col := Vector2i(seed.x + dx, seed.z + dz)
			if stands.has(col):
				for y: int in stands[col]:
					var d := dx * dx + dz * dz + (y - seed.y) * (y - seed.y)
					if d < bdist:
						bdist = d
						best = Vector3i(col.x, y, col.y)
	if best.x < 0:
		return false
	var seen := {best: true}
	var q: Array[Vector3i] = [best]
	var head := 0
	var dirs4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < q.size():
		var p := q[head]
		head += 1
		for d: Vector2i in dirs4:
			var col := Vector2i(p.x + d.x, p.z + d.y)
			if not stands.has(col):
				continue
			for y: int in stands[col]:
				if y - p.y > STEP or p.y - y > CAP_H:
					continue
				var nxt := Vector3i(col.x, y, col.y)
				if not seen.has(nxt):
					seen[nxt] = true
					q.append(nxt)
	if seen.size() < 40:
		return false
	if floors.size() >= 2 and not rec.info.get("stair_links", []).is_empty():
		var upper_y := int(floors[1].y)
		var up_count := 0
		for p: Vector3i in seen:
			if p.y >= upper_y:
				up_count += 1
		if up_count < 20:
			return false
	return true


func _check_green_props_scale(res: Dictionary) -> Dictionary:
	var vol: VoxelVolume = res.volume
	var pal: HamletPalette = res.palette
	var anc: Dictionary = res.anchors
	var ground: PackedInt32Array = res.ground
	var nx: int = res.nx
	var ny: int = res.ny
	var stalls: Array = anc.get("stalls", [])
	var stall_rects: Array = anc.get("stall_rects", [])
	var signs: Array = anc.get("signs", [])
	var lanterns: Array = anc.get("green_lanterns", [])
	var bad_h1 := 0
	var crate_out := 0
	var bad_h4 := 0
	var bad_sign := 0

	# Check market stall awning headroom (>= y + 32) and strict containment inside `sr`!
	for i in mini(stalls.size(), stall_rects.size()):
		var sc: Vector3i = stalls[i]
		var sr: Rect2i = stall_rects[i]
		var y0 := ground[sc.z * nx + sc.x]
		# Check awning underside across the stall overhang (avoiding posts & counter < y+20): any solid voxel in [y+20..y+31] fails H1!
		var min_overhead := 999
		for z in range(sr.position.y, sr.end.y):
			for x in range(sr.position.x, sr.end.x):
				# Skip the 4 corner post columns (at x in [cx-15..cx-14, cx+10..cx+11] and z in [cz-9..cz-8, cz+8..cz+9]).
				var on_post := ((x >= sc.x - 15 and x <= sc.x - 14) or (x >= sc.x + 10 and x <= sc.x + 11)) \
						and ((z >= sc.z - 9 and z <= sc.z - 8) or (z >= sc.z + 8 and z <= sc.z + 9))
				if on_post:
					continue
				for yy in range(y0 + 20, mini(ny, y0 + 36)):
					if _is_solid(vol, pal, x, yy, z):
						min_overhead = mini(min_overhead, yy - y0)
						break
		if min_overhead < 32:
			bad_h1 += 1
		# Verify NO stall/crate solid voxels escaped outside `sr` within 4-vox halo around `sr`!
		for z in range(sr.position.y - 4, sr.end.y + 4):
			for x in range(sr.position.x - 4, sr.end.x + 4):
				if sr.has_point(Vector2i(x, z)):
					continue
				if x < 0 or z < 0 or x >= nx or z >= res.nz:
					continue
				var g := ground[z * nx + x]
				if _is_solid(vol, pal, x, g + 3, z):
					# Make sure it's not a neighbouring bench/well/sign/lantern; stall crate is right at x = sc.x + 20..23!
					if x >= sr.end.x and x <= sr.end.x + 3 and z >= sr.position.y and z < sr.end.y:
						crate_out += 1

	# Check green lantern posts H4 (lantern bottom >= y + 32)!
	for lp: Vector3i in lanterns:
		var y0 := ground[lp.z * nx + lp.x]
		for yy in range(y0 + 18, mini(ny, y0 + 32)):
			if _is_solid(vol, pal, lp.x + 5, yy, lp.z):
				bad_h4 += 1
				break

	# Check signpost lower arm height (>= y + 32)!
	for sp: Vector3i in signs:
		var y0 := ground[sp.z * nx + sp.x]
		for dz: int in [-6, 6]:
			for yy in range(y0 + 18, mini(ny, y0 + 32)):
				if _is_solid(vol, pal, sp.x, yy, sp.z + dz):
					bad_sign += 1
					break

	var ok := bad_h1 == 0 and crate_out == 0 and bad_h4 == 0 and bad_sign == 0 and signs.size() >= 1 and stalls.size() >= 1 and lanterns.size() >= 1
	return {
		ok = ok,
		detail = "stalls=%d signs=%d lanterns=%d bad_h1=%d crate_out=%d bad_h4=%d bad_sign=%d" % [
			stalls.size(), signs.size(), lanterns.size(), bad_h1, crate_out, bad_h4, bad_sign
		]
	}


## Fixed walk-field builder: scans continuous solid columns upward up to g+36 (eliminating the 8-10 vox solid-wall
## blind spot!), and checks capsule headroom in [top_y + 1 .. top_y + CAP_H].
func _build_walk_field(vol: VoxelVolume, pal: HamletPalette, ground: PackedInt32Array,
		nx: int, ny: int, nz: int) -> Dictionary:
	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	solid_tab.fill(0)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0

	var data := vol.get_data()
	var total := nx * nz
	var sxz := nx * nz
	var row_out: Array = []
	row_out.resize(nz)
	var row_fn := func(z: int) -> void:
		var rgh := PackedInt32Array()
		var rball := PackedByteArray()
		rgh.resize(nx)
		rball.resize(nx)
		var base := z * nx
		for x in nx:
			var g := ground[base + x]
			var top_y := g
			var max_scan := mini(ny - 1, g + 36)
			for y in range(g + 1, max_scan):
				if solid_tab[data[y * sxz + base + x]] == 1:
					top_y = y
				else:
					break
			rgh[x] = top_y
			var blocked := 1 if top_y >= max_scan - 1 else 0
			if blocked == 0:
				for y in range(top_y + 1, mini(ny, top_y + WalkRule.CAP_H + 1)):
					if solid_tab[data[y * sxz + base + x]] == 1:
						blocked = 1
						break
			rball[x] = blocked
		row_out[z] = [rgh, rball]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(row_fn, nz))
	var gh_s := PackedInt32Array()
	var ball := PackedByteArray()
	gh_s.resize(total)
	ball.resize(total)
	for z in nz:
		var pair: Array = row_out[z]
		var rgh: PackedInt32Array = pair[0]
		var rball: PackedByteArray = pair[1]
		var base := z * nx
		for x in nx:
			gh_s[base + x] = rgh[x]
			ball[base + x] = rball[x]
	WalkRule._disc()
	var band := 64
	var n_bands := ceili(float(nz) / float(band))
	var halo := 6
	var band_out: Array = []
	band_out.resize(n_bands)
	var eval_band := func(bi: int) -> void:
		var z0 := bi * band
		var z1 := mini(nz, z0 + band)
		var hz0 := maxi(0, z0 - halo)
		var hz1 := mini(nz, z1 + halo)
		var hnz := hz1 - hz0
		var sub_gh := gh_s.slice(hz0 * nx, hz1 * nx)
		var sub_ball := ball.slice(hz0 * nx, hz1 * nx)
		var sub_rest := WalkRule.rest_heights(sub_gh, nx, hnz)
		var sub_feas := WalkRule.feasible(sub_ball, sub_gh, sub_rest, nx, hnz)
		band_out[bi] = [z0, z1, hz0, sub_rest, sub_feas]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eval_band, n_bands))
	var rest := PackedFloat32Array()
	var feas := PackedByteArray()
	rest.resize(total)
	feas.resize(total)
	for bi in n_bands:
		var b_info: Array = band_out[bi]
		var z0: int = b_info[0]
		var z1: int = b_info[1]
		var hz0: int = b_info[2]
		var sub_rest: PackedFloat32Array = b_info[3]
		var sub_feas: PackedByteArray = b_info[4]
		for z in range(z0, z1):
			var lz := z - hz0
			var dst_b := z * nx
			var src_b := lz * nx
			for x in nx:
				rest[dst_b + x] = sub_rest[src_b + x]
				if z >= 5 and z < nz - 5 and x >= 5 and x < nx - 5:
					feas[dst_b + x] = sub_feas[src_b + x]
	return {gh = gh_s, ball = ball, rest = rest, feas = feas}


## Re-computes _build_walk_field strictly inside a modified box (plus 18-vox halo for WalkRule disc dependency)
## and patches `feas`/`rest` in place: mathematically bit-identical to rebuilding the entire volume!
func _patch_walk_field_box(vol: VoxelVolume, pal: HamletPalette, ground: PackedInt32Array,
		nx: int, ny: int, nz: int, box: Rect2i, feas: PackedByteArray, rest: PackedFloat32Array) -> void:
	var hx0 := maxi(0, box.position.x - 18)
	var hz0 := maxi(0, box.position.y - 18)
	var hx1 := mini(nx, box.end.x + 18)
	var hz1 := mini(nz, box.end.y + 18)
	var sw := hx1 - hx0
	var sd := hz1 - hz0
	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	var data := vol.get_data()
	var sxz := nx * nz
	var sub_gh := PackedInt32Array()
	var sub_ball := PackedByteArray()
	sub_gh.resize(sw * sd)
	sub_ball.resize(sw * sd)
	for lz in sd:
		var wz := hz0 + lz
		var gbase := wz * nx
		var lbase := lz * sw
		for lx in sw:
			var wx := hx0 + lx
			var g := ground[gbase + wx]
			var top_y := g
			var max_scan := mini(ny - 1, g + 36)
			for y in range(g + 1, max_scan):
				if solid_tab[data[y * sxz + gbase + wx]] == 1:
					top_y = y
				else:
					break
			sub_gh[lbase + lx] = top_y
			var blk := 1 if top_y >= max_scan - 1 else 0
			if blk == 0:
				for y in range(top_y + 1, mini(ny, top_y + WalkRule.CAP_H + 1)):
					if solid_tab[data[y * sxz + gbase + wx]] == 1:
						blk = 1
						break
			sub_ball[lbase + lx] = blk
	var sub_rest := WalkRule.rest_heights(sub_gh, sw, sd)
	var sub_feas := WalkRule.feasible(sub_ball, sub_gh, sub_rest, sw, sd)
	var px0 := maxi(5, box.position.x - 12)
	var pz0 := maxi(5, box.position.y - 12)
	var px1 := mini(nx - 5, box.end.x + 12)
	var pz1 := mini(nz - 5, box.end.y + 12)
	for wz in range(pz0, pz1):
		var lz := wz - hz0
		for wx in range(px0, px1):
			var lx := wx - hx0
			rest[wz * nx + wx] = sub_rest[lz * sw + lx]
			feas[wz * nx + wx] = sub_feas[lz * sw + lx]


## Road-corridor WalkRule evaluator: mathematically identical to _build_walk_field at every column queried
## by `_check_roads_walkable` (including WalkRule's 6-cell LOOK ahead and 5-cell capsule disc), 25x faster
## on 2000+ vox multi-seed settlements.
func _build_road_walk_field(vol: VoxelVolume, pal: HamletPalette, ground: PackedInt32Array,
		nx: int, ny: int, nz: int, road_segs: Array) -> Dictionary:
	var total := nx * nz
	var need_col := PackedByteArray()
	var need_eval := PackedByteArray()
	need_col.resize(total)
	need_eval.resize(total)
	for seg: Dictionary in road_segs:
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var steps := maxi(1, int(a.distance_to(b) / 2.0))
		for k in range(steps + 1):
			var p := a.lerp(b, float(k) / float(steps))
			var cx := roundi(p.x)
			var cz := roundi(p.y)
			for dz in range(-14, 15):
				var zz := cz + dz
				if zz < 0 or zz >= nz: continue
				var row := zz * nx
				var in_eval_z := absi(dz) <= 8
				for dx in range(-14, 15):
					var xx := cx + dx
					if xx < 0 or xx >= nx: continue
					need_col[row + xx] = 1
					if in_eval_z and absi(dx) <= 8:
						need_eval[row + xx] = 1
	var solid_tab := PackedByteArray()
	solid_tab.resize(256)
	var entries: Array = pal.get("_entries")
	for i in range(1, mini(256, entries.size())):
		solid_tab[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	var data := vol.get_data()
	var sxz := nx * nz
	var gh_s := PackedInt32Array()
	var ball := PackedByteArray()
	gh_s.resize(total)
	ball.resize(total)
	var col_rows: Array = []
	col_rows.resize(nz)
	var col_fn := func(z: int) -> void:
		var base := z * nx
		var pts: Array = []
		for x in nx:
			if need_col[base + x] == 0:
				continue
			var g := ground[base + x]
			var top_y := g
			var max_scan := mini(ny - 1, g + 36)
			for y in range(g + 1, max_scan):
				if solid_tab[data[y * sxz + base + x]] == 1:
					top_y = y
				else:
					break
			var blk := 1 if top_y >= max_scan - 1 else 0
			if blk == 0:
				for y in range(top_y + 1, mini(ny, top_y + WalkRule.CAP_H + 1)):
					if solid_tab[data[y * sxz + base + x]] == 1:
						blk = 1
						break
			pts.append(Vector3i(x, top_y, blk))
		col_rows[z] = pts
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(col_fn, nz))
	for z in nz:
		var base := z * nx
		for v3: Vector3i in col_rows[z]:
			gh_s[base + v3.x] = v3.y
			ball[base + v3.x] = v3.z
	var offs := WalkRule._disc()
	var rest := PackedFloat32Array()
	var feas := PackedByteArray()
	rest.resize(total)
	feas.resize(total)
	var eval_rows: Array = []
	eval_rows.resize(nz)
	var eval_fn := func(z: int) -> void:
		if z < 5 or z >= nz - 5:
			eval_rows[z] = []
			return
		var base := z * nx
		var out: Array = []
		for x in range(5, nx - 5):
			if need_eval[base + x] == 0:
				continue
			var best := -1e9
			for o: Array in offs:
				var h: float = gh_s[(z + int(o[1])) * nx + x + int(o[0])] + 1 - float(o[2])
				if h > best:
					best = h
			var ok := 0
			if ball[base + x] == 0 and best - float(gh_s[base + x] + 1) <= WalkRule.LIFT:
				ok = 1
				for o: Array in offs:
					if ball[(z + int(o[1])) * nx + x + int(o[0])] == 1:
						ok = 0
						break
			out.append([x, best, ok])
		eval_rows[z] = out
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(eval_fn, nz))
	for z in nz:
		var base := z * nx
		for e: Array in eval_rows[z]:
			var x := int(e[0])
			rest[base + x] = float(e[1])
			feas[base + x] = int(e[2])
	return {gh = gh_s, ball = ball, rest = rest, feas = feas}


func _walk_flood(feas: PackedByteArray, rest: PackedFloat32Array, nx: int, nz: int, start: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(nx * nz)
	var s := start
	if feas[s.y * nx + s.x] == 0:
		var found := false
		for r in range(1, 11):
			for dz in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var q := start + Vector2i(dx, dz)
					if q.x >= 5 and q.y >= 5 and q.x < nx - 5 and q.y < nz - 5 and feas[q.y * nx + q.x] == 1:
						s = q
						found = true
						break
				if found:
					break
			if found:
				break
		if not found:
			return seen
	var qx := PackedInt32Array()
	var qz := PackedInt32Array()
	qx.append(s.x)
	qz.append(s.y)
	seen[s.y * nx + s.x] = 1
	var head := 0
	var nb8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
			Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	while head < qx.size():
		var cx := qx[head]
		var cz := qz[head]
		head += 1
		var cur := Vector2i(cx, cz)
		for d: Vector2i in nb8:
			var q := cur + d
			if q.x < 5 or q.y < 5 or q.x >= nx - 5 or q.y >= nz - 5:
				continue
			var qi := q.y * nx + q.x
			if seen[qi] == 1 or feas[qi] == 0:
				continue
			if d.x != 0 and d.y != 0 and (feas[cz * nx + q.x] == 0 or feas[q.y * nx + cx] == 0):
				continue
			if not WalkRule.can_step(feas, rest, nx, nz, cur, q):
				continue
			seen[qi] = 1
			qx.append(q.x)
			qz.append(q.y)
	return seen


func _near_reached(seen: PackedByteArray, nx: int, nz: int, target: Vector2i, rad: int) -> bool:
	for dz in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var x := target.x + dx
			var z := target.y + dz
			if x >= 0 and z >= 0 and x < nx and z < nz and seen[z * nx + x] == 1:
				return true
	return false


func _is_solid(vol: VoxelVolume, pal: HamletPalette, x: int, y: int, z: int) -> bool:
	var s := vol.get_size()
	if x < 0 or y < 0 or z < 0 or x >= s.x or y >= s.y or z >= s.z:
		return false
	var id := vol.get_voxel(x, y, z)
	if id == 0:
		return false
	var entries: Array = pal.get("_entries")
	return id < entries.size() and float(entries[id][1]) <= 0.0


func _sha256(data: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(data)
	return hc.finish().hex_encode()


func _check(name: String, ok: bool, detail: String) -> void:
	if not ok:
		_fails += 1
	_log("  [%s] %s — %s" % ["PASS" if ok else "FAIL", name, detail])


func _log(s: String) -> void:
	print(s)
	_report.append(s)
