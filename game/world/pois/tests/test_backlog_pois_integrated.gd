extends SceneTree
## Integrated Headless Gate Suite + Negative Controls for the 5 Missing Backlog Biome POI Builders
## (`docs/BACKLOG.md` lines 38-44, `data/biomes/_pois.json`, `game/world/pois/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST (Windows PowerShell 5.1):
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/pois/tests/test_backlog_pois_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 12
const WORLD_SEED := 4242424242424242   # > 2^51, exercises lossless $i64
const BIG_POI_ID := 1311768467463790593 # 0x123456789ABCDEF1 + 272 (> 2^53)

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX BACKLOG 5 BIOME POIS INTEGRATED HEADLESS GATE SUITE ===")

	var reg := PoiRegistry.new(WORLD_SEED, 2880, true)

	_gate_p1_contracts_and_commands(reg)
	_gate_p2_4way_geometry_and_palettes(reg)
	await _gate_p3_rig_actor_walkability(reg)
	_gate_p4_gore_isolation(reg)
	_gate_p5_mattersim_charcoal_smoulder_flare(reg)
	_gate_p6_migrating_dunes_and_chronicle_caravan(reg)
	await _gate_p7_mirage_shrine_time_gate_and_water_bowl(reg)
	_gate_p8_format3_save_roundtrip_i64()
	_gate_p9_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== BACKLOG POIS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate P1: Contract & CommandOps

func _gate_p1_contracts_and_commands(reg: PoiRegistry) -> void:
	print("\n[Gate P1] Catalogue Contract Match vs data/biomes/_pois.json & CommandOps")
	var val := reg.validate_backlog_contracts()
	_check(bool(val["ok"]) and (val["matched"] as Array).size() == 5,
		"P1.1: All 5 backlog POI IDs match data/biomes/_pois.json & biome JSON contracts",
		"matched=%s total_cat=%d errors=%s" % [str(val["matched"]), int(val["catalogue_total"]), str(val["errors"])])

	var cmds_ok := true
	for row: Array in PoiRegistry.POI_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok, "P1.2: Slot-scoped POI CommandOps registered cleanly", "ops=%d" % PoiRegistry.POI_COMMANDS.size())
	_digest_parts.append(["p1_contracts", val["matched"], int(val["catalogue_total"])])


# ===================================================================== Gate P2: 4-Way Facing (5x4=20), 0 Floaters, 0 Overflow, Palette < 255

func _gate_p2_4way_geometry_and_palettes(reg: PoiRegistry) -> void:
	print("\n[Gate P2] 4-Way Facing (5x4=20), 0 Floaters, 0 Lot Overflow, Palette < 255 & Negative Controls")
	var facings: Array[Vector3i] = [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]
	var total_builds := 0
	var max_pal := 0

	for i in BacklogPoisBuilder.ALL_POIS.size():
		var pid: StringName = BacklogPoisBuilder.ALL_POIS[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var ctx := {
				"seed": 1100 + i * 31,
				"facing": fac,
				"gore_level": &"low",
				"hour_of_day": 18.5,
				"dune_bury_depth": 0.45,
			}
			var plan := reg.plan_poi(pid, ctx)
			var pad := _make_padded_volume(plan["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
			var res := reg.build_poi(pid, pad["vol"], pad["origin"], ctx)

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255 or p_sz > 225:
				pal_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["p2_%s_%d_%d" % [pid, fac.x, fac.z], String(res["hash"])])

		# Determinism check: building twice with identical seed yields bit-identical hash
		var p_a := reg.plan_poi(pid, {"seed": 1100 + i * 31, "hour_of_day": 18.5, "dune_bury_depth": 0.45})
		var pad_a := _make_padded_volume(p_a["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
		var r_a := reg.build_poi(pid, pad_a["vol"], pad_a["origin"], {"seed": 1100 + i * 31, "hour_of_day": 18.5, "dune_bury_depth": 0.45})
		var pad_b := _make_padded_volume(p_a["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
		var r_b := reg.build_poi(pid, pad_b["vol"], pad_b["origin"], {"seed": 1100 + i * 31, "hour_of_day": 18.5, "dune_bury_depth": 0.45})
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "P2 4-way %-26s" % pid, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 20 and max_pal < 255, "P2 Total 5x4=20 builds verified", "builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative controls: floating voxel & lot overflow detection
	var nc_plan := reg.plan_poi(&"woodcutters_camp", {"seed": 1299})
	var nc_pad := _make_padded_volume(nc_plan["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
	var nc_res := reg.build_poi(&"woodcutters_camp", nc_pad["vol"], nc_pad["origin"], {"seed": 1299})
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_orig: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_orig.x + 68, nc_orig.y + 72, nc_orig.z + 64, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "P2 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_orig.x - 3, nc_orig.y + 4, nc_orig.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "P2 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate P3: Real RigActor Walkability & Collision Sweep

func _gate_p3_rig_actor_walkability(reg: PoiRegistry) -> void:
	print("\n[Gate P3] Real RigActor Walkability & Collision Sweep on All 5 POIs (0 falls)")
	for i in BacklogPoisBuilder.ALL_POIS.size():
		var pid: StringName = BacklogPoisBuilder.ALL_POIS[i]
		var ctx := {
			"seed": 2200 + i * 17,
			"hour_of_day": 18.5,
			"dune_bury_depth": 0.45,
			"gore_level": &"low",
		}
		var plan := reg.plan_poi(pid, ctx)
		var pad := _make_padded_volume(plan["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
		var res := reg.build_poi(pid, pad["vol"], pad["origin"], ctx)
		var wps: Array[Vector3i] = res["walk_waypoints_world"]
		var sw: Dictionary = await _test_rig_actor_route(res, wps, true, 260)
		var ok := bool(sw["arrived"]) and int(sw["falls"]) == 0 and int(sw["missing_cols"]) == 0
		_check(ok, "P3 RigActor %-24s" % pid, "arrived=%s dist=%.2fm falls=%d air=%d cov=%d/%d" % [
			str(sw["arrived"]), float(sw["dist_m"]), int(sw["falls"]), int(sw["air_steps"]),
			int(sw["cols_tested"]) - int(sw["missing_cols"]), int(sw["cols_tested"])])
		_digest_parts.append(["p3_walk_%s" % pid, bool(sw["arrived"]), int(sw["falls"]), int(sw["missing_cols"])])

	# Negative Control P3: omitting collision MUST fail coverage & fall!
	var nc_p := reg.plan_poi(&"mirage_shrine", {"seed": 2299, "hour_of_day": 18.5})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
	var nc_r := reg.build_poi(&"mirage_shrine", nc_pad["vol"], nc_pad["origin"], {"seed": 2299, "hour_of_day": 18.5})
	var sw_nc: Dictionary = await _test_rig_actor_route(nc_r, nc_r["walk_waypoints_world"], false, 90)
	_check(int(sw_nc["missing_cols"]) > 0 and int(sw_nc["falls"]) > 0,
		"P3 NegControl: omitting collision fails coverage & causes fall",
		"missing_cols=%d falls=%d" % [int(sw_nc["missing_cols"]), int(sw_nc["falls"])])


# ===================================================================== Gate P4: Strict content.gore Isolation

func _gate_p4_gore_isolation(reg: PoiRegistry) -> void:
	print("\n[Gate P4] Strict content.gore (off/low/full) Isolation & Non-Dark Immutability")
	for i in BacklogPoisBuilder.DARK_POIS.size():
		var pid: StringName = BacklogPoisBuilder.DARK_POIS[i]
		var base_ctx := {"seed": 3100 + i * 41, "dune_bury_depth": 0.45}
		var bo := _build_with_ctx(reg, pid, base_ctx.merged({"gore_level": &"off"}, true))
		var bl := _build_with_ctx(reg, pid, base_ctx.merged({"gore_level": &"low"}, true))
		var bf := _build_with_ctx(reg, pid, base_ctx.merged({"gore_level": &"full"}, true))

		var anchors: Array = bf["dark_anchors"]
		var d_ol := _diff_against_dark_anchors(bo, bl, anchors)
		var d_lf := _diff_against_dark_anchors(bl, bf, anchors)
		var d_of := _diff_against_dark_anchors(bo, bf, anchors)

		var off_stain := _count_group_voxels(bo, &"stain")
		var off_gore := _count_group_voxels(bo, &"gore")
		var low_stain := _count_group_voxels(bl, &"stain")
		var low_gore := _count_group_voxels(bl, &"gore")
		var full_gore := _count_group_voxels(bf, &"gore")

		var flt_o := int(_check_floating(bo)["floating"])
		var flt_l := int(_check_floating(bl)["floating"])
		var flt_f := int(_check_floating(bf)["floating"])

		var distinct_3 := String(bo["hash"]) != String(bl["hash"]) and String(bl["hash"]) != String(bf["hash"]) and String(bo["hash"]) != String(bf["hash"])
		var zero_leaks := int(d_ol["outside"]) == 0 and int(d_lf["outside"]) == 0 and int(d_of["outside"]) == 0
		var inside_pos := int(d_ol["inside"]) > 0 and int(d_lf["inside"]) > 0 and int(d_of["inside"]) > 0
		var pal_rules := off_stain == 0 and off_gore == 0 and low_stain > 0 and low_gore == 0 and full_gore > 0
		var ok := not anchors.is_empty() and distinct_3 and zero_leaks and inside_pos and pal_rules and flt_o == 0 and flt_l == 0 and flt_f == 0

		_check(ok, "P4 Dark POI %-22s" % pid, "anchors=%d in(ol/lf)=%d/%d leaks=0 stain(o/l)=%d/%d gore(o/l/f)=%d/%d/%d flt=%d/%d/%d" % [
			anchors.size(), int(d_ol["inside"]), int(d_lf["inside"]), off_stain, low_stain, off_gore, low_gore, full_gore, flt_o, flt_l, flt_f])
		_digest_parts.append(["p4_dark_%s" % pid, String(bo["hash"]), String(bl["hash"]), String(bf["hash"])])

	# 4-way rotated gore isolation on BOTH dark POIs (2 x 4 = 8 rotated checks)
	var rot_leaks := 0
	for pid: StringName in BacklogPoisBuilder.DARK_POIS:
		for fac: Vector3i in [Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(-1, 0, 0)]:
			var bo := _build_with_ctx(reg, pid, {"seed": 3333, "facing": fac, "dune_bury_depth": 0.45, "gore_level": &"off"})
			var bf := _build_with_ctx(reg, pid, {"seed": 3333, "facing": fac, "dune_bury_depth": 0.45, "gore_level": &"full"})
			var dr := _diff_against_dark_anchors(bo, bf, bf["dark_anchors"])
			if int(dr["outside"]) > 0 or int(dr["inside"]) == 0:
				rot_leaks += maxi(1, int(dr["outside"]))
	_check(rot_leaks == 0, "P4: 4-way rotated gore isolation across both dark POIs (8 cases)", "leaks=%d" % rot_leaks)

	# Non-dark immutability on woodcutters_camp, charcoal_burners_clearing, mirage_shrine
	var nondark_ok := true
	for pid: StringName in BacklogPoisBuilder.NON_DARK_POIS:
		var bo := _build_with_ctx(reg, pid, {"seed": 3500, "hour_of_day": 18.5, "gore_level": &"off"})
		var bl := _build_with_ctx(reg, pid, {"seed": 3500, "hour_of_day": 18.5, "gore_level": &"low"})
		var bf := _build_with_ctx(reg, pid, {"seed": 3500, "hour_of_day": 18.5, "gore_level": &"full"})
		if not (bo["dark_anchors"] as Array).is_empty() or String(bo["hash"]) != String(bl["hash"]) or String(bo["hash"]) != String(bf["hash"]):
			nondark_ok = false
	_check(nondark_ok, "P4: All 3 non-dark POIs immutable across off/low/full (0 dark_anchors)", "ok=%s" % str(nondark_ok))

	# Gore/stain palette entries strictly matte (sway == 0.0, glow == false)
	var gore_matte_ok := true
	for bm: StringName in [&"mixed_forest", &"desert_dunes"]:
		var prof := BacklogPoisBuilder.poi_profile(bm)
		var pal: VoxelPalette = prof["palette"]
		var entries: Array = pal.get("_entries")
		for g: StringName in [&"gore", &"stain"]:
			for id_v: Variant in pal.groups.get(g, []):
				var id := int(id_v)
				if float(entries[id][1]) > 0.0 or bool(entries[id][2]):
					gore_matte_ok = false
	_check(gore_matte_ok, "P4: gore/stain palette groups never sway or glow (STYLE §7.2)", "ok=%s" % str(gore_matte_ok))

	# Negative Control P4: inject 1 synthetic gore voxel OUTSIDE dark_anchors -> MUST catch!
	var nc_o := _build_with_ctx(reg, &"hunting_lodge", {"seed": 3999, "gore_level": &"off"})
	var nc_f := _build_with_ctx(reg, &"hunting_lodge", {"seed": 3999, "gore_level": &"full"})
	var nc_orig: Vector3i = nc_f["lot_origin"]
	var gore_id: int = (nc_f["palette"] as VoxelPalette).groups[&"gore"][0]
	(nc_f["volume"] as VoxelVolume).set_voxel(nc_orig.x + 12, nc_orig.y - 1, nc_orig.z + 12, gore_id)
	var nc_diff := _diff_against_dark_anchors(nc_o, nc_f, nc_f["dark_anchors"])
	_check(int(nc_diff["outside"]) == 1, "P4 NegControl: leaked gore voxel outside dark_anchors caught", "outside=%d" % int(nc_diff["outside"]))


# ===================================================================== Gate P5: Live C++ MatterSim Charcoal Smoulder -> Flare

func _gate_p5_mattersim_charcoal_smoulder_flare(reg: PoiRegistry) -> void:
	print("\n[Gate P5] Live C++ MatterSim Smoulder -> Flare Combustion on charcoal_burners_clearing")
	var clamp_id := BIG_POI_ID + 11
	var sim_ctx := reg.create_charcoal_clamp_sim(clamp_id, 17.0)
	_check(bool(sim_ctx["ok"]), "P5.1: Live C++ MatterSim charcoal clamp kiln instantiated", "mat_count=%d" % (sim_ctx.get("mat_ids", {}) as Dictionary).size())

	# Phase 1: Undisturbed sealed smoulder (negative control: must NOT flare!)
	var smoulder := reg.step_charcoal_smoulder(sim_ctx, 20)
	var smoulder_ok: bool = bool(smoulder["ok"]) and sim_ctx["mode"] == &"smouldering" \
		and int(smoulder["peak_fire_cells"]) == 0 and int(smoulder["peak_smoke_cells"]) > 0 \
		and float(smoulder["peak_temp_c"]) >= 120.0 and float(smoulder["peak_temp_c"]) < 250.0
	_check(smoulder_ok, "P5.2: Sealed clamp holds steady smoulder (0 fire cells, smoke active, T<250C)",
		"mode=%s fire=%d smoke=%d peak_T=%.1fC" % [
			smoulder["mode"], int(smoulder["peak_fire_cells"]), int(smoulder["peak_smoke_cells"]), float(smoulder["peak_temp_c"])])

	# Phase 2: Disturb / oxygen-vent earth blanket -> live C++ MatterSim combustion flare!
	var flare := reg.trigger_charcoal_flare(sim_ctx, 0, 44)
	var flare_ok: bool = bool(flare["ok"]) and sim_ctx["mode"] == &"flaring" \
		and int(flare["peak_fire_cells"]) > 0 and int(flare["fire_ticks"]) >= 3 \
		and float(flare["peak_temp_c"]) >= 600.0 \
		and float(flare["peak_temp_c"]) > float(smoulder["peak_temp_c"]) + 300.0 \
		and int(flare["peak_smoke_cells"]) > 0
	_check(flare_ok, "P5.3: Oxygen-vented clamp flares in live C++ MatterSim (smouldering->flaring)",
		"trans=%s peak_fire=%d fire_ticks=%d peak_T=%.1fC smoke=%d ash=%d" % [
			flare["state_transition"], int(flare["peak_fire_cells"]), int(flare["fire_ticks"]),
			float(flare["peak_temp_c"]), int(flare["peak_smoke_cells"]), int(flare["end_ash_cells"])])

	# Phase 3: Quench / douse flare with water
	var douse := reg.douse_charcoal_flare(sim_ctx, 0, 20)
	_check(bool(douse["ok"]) and sim_ctx["mode"] == &"smouldering" and int(douse["end_fire_cells"]) == 0,
		"P5.4: Water quench suppresses charcoal clamp flare cleanly",
		"mode=%s end_fire=%d peak_T=%.1fC" % [douse["mode"], int(douse["end_fire_cells"]), float(douse["peak_temp_c"])])

	# Verify voxel builder reflects smouldering vs flaring visual states distinctly
	var b_sm := _build_with_ctx(reg, &"charcoal_burners_clearing", {"seed": 5001, "clamp_mode": &"smouldering"})
	var b_fl := _build_with_ctx(reg, &"charcoal_burners_clearing", {"seed": 5001, "clamp_mode": &"flaring"})
	_check(String(b_sm["hash"]) != String(b_fl["hash"]) and int(_check_floating(b_fl)["floating"]) == 0,
		"P5.5: Charcoal clearing voxel build distinguishes smouldering vs flaring (0 floaters)",
		"sm_hot=%d fl_hot=%d" % [_count_group_voxels(b_sm, &"hot"), _count_group_voxels(b_fl, &"hot")])

	_digest_parts.append(["p5_clamp", String(flare["state_transition"]), int(flare["peak_fire_cells"]), snappedf(float(flare["peak_temp_c"]), 1.0), String(b_fl["hash"])])


# ===================================================================== Gate P6: Migrating Dunes & Chronicle Caravan Cargo

func _gate_p6_migrating_dunes_and_chronicle_caravan(reg: PoiRegistry) -> void:
	print("\n[Gate P6] migrating_dunes Bury/Reveal Cycle & Live Chronicle Caravan-Loss Cargo Salvage")
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ch_ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 7, DataRoot.schema_path(), {"world.size": "small"}))
	ch.call(&"advance_days", 15)

	var car_id := BIG_POI_ID + 22
	var b_open := _build_with_ctx(reg, &"sand_swallowed_caravan", {"seed": 6001, "poi_instance_id": car_id, "dune_bury_depth": 0.0, "gore_level": &"low", "chronicle": ch})
	var b_half := _build_with_ctx(reg, &"sand_swallowed_caravan", {"seed": 6001, "poi_instance_id": car_id, "dune_bury_depth": 0.50, "gore_level": &"low", "chronicle": ch})
	var b_deep := _build_with_ctx(reg, &"sand_swallowed_caravan", {"seed": 6001, "poi_instance_id": car_id, "dune_bury_depth": 0.95, "gore_level": &"low", "chronicle": ch})

	var s_open := _count_group_voxels(b_open, &"dunesand")
	var s_half := _count_group_voxels(b_half, &"dunesand")
	var s_deep := _count_group_voxels(b_deep, &"dunesand")
	var r_open: Array = b_open["reachable_chest_ids"]
	var r_half: Array = b_half["reachable_chest_ids"]
	var r_deep: Array = b_deep["reachable_chest_ids"]
	var flt_all := int(_check_floating(b_open)["floating"]) + int(_check_floating(b_half)["floating"]) + int(_check_floating(b_deep)["floating"])

	var dunes_ok := s_open < s_half and s_half < s_deep \
		and r_open.size() == 3 and r_half.size() == 2 and r_deep.size() == 0 \
		and String(b_open["hash"]) != String(b_half["hash"]) and String(b_half["hash"]) != String(b_deep["hash"]) \
		and flt_all == 0
	_check(dunes_ok, "P6.1: migrating_dunes smoothly alters sand coverage & reachable chests (0.0/0.5/0.95)",
		"sand=%d<%d<%d chests=%d/%d/%d flt=%d" % [s_open, s_half, s_deep, r_open.size(), r_half.size(), r_deep.size(), flt_all])

	# Seasonal deterministic migrating_dunes oscillation check across 90-day season
	var d_day0 := BacklogPoisBuilder.migrating_dunes_depth(0, WORLD_SEED, car_id)
	var d_day45 := BacklogPoisBuilder.migrating_dunes_depth(45, WORLD_SEED, car_id)
	var d_day90 := BacklogPoisBuilder.migrating_dunes_depth(90, WORLD_SEED, car_id)
	_check(absf(d_day0 - d_day90) <= 0.002 and absf(d_day0 - d_day45) >= 0.25,
		"P6.2: Seasonal migrating_dunes cycle deterministic & periodic (90-day season)",
		"d0=%.3f d45=%.3f d90=%.3f" % [d_day0, d_day45, d_day90])

	# Live Chronicle caravan-loss cargo manifest & salvage gating into ItemLedger
	var manifest: Dictionary = b_half["caravan_manifest"]
	var man_ok := ch_ok and bool(manifest.get("ok", false)) and bool(manifest.get("chronicle_bound", false)) \
		and int(manifest.get("caravan_id", 0)) > RealmRng.MAX_JSON_SAFE_INT \
		and (manifest.get("cargo_rows", []) as Array).size() == 4 \
		and int(manifest.get("total_value_cp", 0)) > 0
	_check(man_ok, "P6.3: Live Chronicle caravan-loss cargo manifest bound to settlements & prices",
		"route='%s -> %s' cause=%s rows=%d total=%dcp" % [
			String(manifest.get("origin_settlement_name", "?")),
			String(manifest.get("destination_settlement_name", "?")),
			String(manifest.get("cause", "?")),
			(manifest.get("cargo_rows", []) as Array).size(),
			int(manifest.get("total_value_cp", 0))])

	var ledger := ItemLedger.new(null, WORLD_SEED, 100, 2880)
	ledger.join_player(0, 10001, "DuneScout_0")
	# Attempt salvaging buried guild strongbox at depth 0.50 (max_bury=0.30) -> MUST REJECT!
	var buried_try := reg.salvage_caravan_chest(0, car_id, "chest_guild_strongbox", ledger, 0.50, ch)
	# Salvage uncovered lead wagon chest at depth 0.50 (max_bury=0.85) -> MUST SUCCEED!
	var ok_try := reg.salvage_caravan_chest(0, car_id, "chest_lead_wagon", ledger, 0.50, ch)
	# Duplicate salvage of same chest -> MUST REJECT!
	var dup_try := reg.salvage_caravan_chest(0, car_id, "chest_lead_wagon", ledger, 0.50, ch)
	# Uncover strongbox at depth 0.15 -> MUST SUCCEED!
	var unburied_try := reg.salvage_caravan_chest(0, car_id, "chest_guild_strongbox", ledger, 0.15, ch)
	var salv_ok := (not bool(buried_try["ok"])) and String(buried_try["error"]) == "chest_buried_by_migrating_dunes" \
		and bool(ok_try["ok"]) and int(ok_try["coin_cp"]) > 0 \
		and (not bool(dup_try["ok"])) and String(dup_try["error"]) == "chest_already_salvaged" \
		and bool(unburied_try["ok"])
	_check(salv_ok, "P6.4: Caravan salvage enforces bury depth, credits ItemLedger & blocks dupes",
		"buried=%s ok_coin=%d dup=%s unburied=%s" % [
			String(buried_try["error"]), int(ok_try.get("coin_cp", 0)), String(dup_try["error"]), str(unburied_try["ok"])])

	_digest_parts.append(["p6_caravan", String(b_open["hash"]), String(b_half["hash"]), String(b_deep["hash"]), RealmRng.to_hex64(int(manifest["caravan_id"]))])


# ===================================================================== Gate P7: Mirage Shrine Dawn/Dusk Solidity + 2-Player water_bowl

func _gate_p7_mirage_shrine_time_gate_and_water_bowl(reg: PoiRegistry) -> void:
	print("\n[Gate P7] mirage_shrine Dawn/Dusk Solidity Gate + 2-Player water_bowl ItemLedger & Anti-Dupe")
	var shrine_id := BIG_POI_ID + 33

	var b_0630 := _build_with_ctx(reg, &"mirage_shrine", {"seed": 7001, "poi_instance_id": shrine_id, "hour_of_day": 6.5})
	var b_1200 := _build_with_ctx(reg, &"mirage_shrine", {"seed": 7001, "poi_instance_id": shrine_id, "hour_of_day": 12.0})
	var b_1830 := _build_with_ctx(reg, &"mirage_shrine", {"seed": 7001, "poi_instance_id": shrine_id, "hour_of_day": 18.5})
	var b_2300 := _build_with_ctx(reg, &"mirage_shrine", {"seed": 7001, "poi_instance_id": shrine_id, "hour_of_day": 23.0})

	var solid_0630 := _count_solid_above_ground_in_radius(b_0630, 32.0)
	var solid_1200 := _count_solid_above_ground_in_radius(b_1200, 32.0)
	var solid_1830 := _count_solid_above_ground_in_radius(b_1830, 32.0)
	var solid_2300 := _count_solid_above_ground_in_radius(b_2300, 32.0)

	# Boundary verification
	var bnd_ok := (not bool(BacklogPoisBuilder.mirage_phase_for_hour(5.99)["is_solid"])) \
		and bool(BacklogPoisBuilder.mirage_phase_for_hour(6.0)["is_solid"]) \
		and (not bool(BacklogPoisBuilder.mirage_phase_for_hour(7.0)["is_solid"])) \
		and (not bool(BacklogPoisBuilder.mirage_phase_for_hour(17.99)["is_solid"])) \
		and bool(BacklogPoisBuilder.mirage_phase_for_hour(18.0)["is_solid"]) \
		and (not bool(BacklogPoisBuilder.mirage_phase_for_hour(19.0)["is_solid"]))

	var time_ok: bool = bool(b_0630["is_solid"]) and (not bool(b_1200["is_solid"])) \
		and bool(b_1830["is_solid"]) and (not bool(b_2300["is_solid"])) \
		and b_0630["mirage_phase"] == &"solid_dawn" and b_1200["mirage_phase"] == &"heat_haze" \
		and b_1830["mirage_phase"] == &"solid_dusk" and b_2300["mirage_phase"] == &"heat_haze" \
		and solid_0630 > 12000 and solid_1830 == solid_0630 \
		and solid_1200 == 0 and solid_2300 == 0 \
		and bool((b_1200["heat_haze_fx"] as Dictionary)["enabled"]) \
		and (not bool((b_1830["heat_haze_fx"] as Dictionary)["enabled"])) \
		and int(_check_floating(b_1200)["floating"]) == 0 \
		and bnd_ok
	_check(time_ok, "P7.1: Mirage Shrine solidity gate (06:30/18:30 solid, 12:00/23:00 0 solid shrine vox, boundaries exact)",
		"shrine_solid(06:30/12:00/18:30/23:00)=%d/%d/%d/%d bnd=%s" % [solid_0630, solid_1200, solid_1830, solid_2300, str(bnd_ok)])

	# Physics proof: at 12:00 heat-haze, RigActor walks unobstructed straight across empty shrine center!
	var sw_haze: Dictionary = await _test_rig_actor_route(b_1200, b_1200["walk_waypoints_world"], true, 240)
	_check(bool(sw_haze["arrived"]) and int(sw_haze["falls"]) == 0,
		"P7.2: RigActor walks unobstructed through center during 12:00 non-solid heat-haze phase",
		"arrived=%s dist=%.2fm falls=%d" % [str(sw_haze["arrived"]), float(sw_haze["dist_m"]), int(sw_haze["falls"])])

	# 2-Player (slot 0 vs slot 1) `water_bowl` lost-heirloom claims into canonical ItemLedger + anti-dupe!
	var ledger := ItemLedger.new(null, WORLD_SEED, 100, 2880)
	ledger.join_player(0, 20001, "Pilgrim_Zero", "Al-Qasr Oasis", "hearthfolk", 50)
	ledger.join_player(1, 20002, "Pilgrim_One", "Harrow Ford", "hearthfolk", 50)

	# Negative control: offering water at noon heat-haze MUST fail!
	var noon_res := reg.interact_mirage_water_bowl(0, shrine_id, 12.0, 5, ledger)
	# Slot 0 claims at dawn (06:30, day 5)
	var s0_dawn := reg.interact_mirage_water_bowl(0, shrine_id, 6.5, 5, ledger)
	# Anti-dupe guard: slot 0 repeats same cycle (06:45, day 5) -> MUST REJECT!
	var s0_dupe := reg.interact_mirage_water_bowl(0, shrine_id, 6.75, 5, ledger)
	# Slot 1 independently claims in same dawn window (06:30, day 5) -> MUST SUCCEED with distinct $i64 item!
	var s1_dawn := reg.interact_mirage_water_bowl(1, shrine_id, 6.5, 5, ledger)
	# Anti-dupe guard on slot 1 -> MUST REJECT!
	var s1_dupe := reg.interact_mirage_water_bowl(1, shrine_id, 6.80, 5, ledger)
	# Next cycle (dusk 18:30, day 5): slot 0 can claim again!
	var s0_dusk := reg.interact_mirage_water_bowl(0, shrine_id, 18.5, 5, ledger)

	var iid0 := int(s0_dawn.get("item_id", 0))
	var iid1 := int(s1_dawn.get("item_id", 0))
	var iid0_dusk := int(s0_dusk.get("item_id", 0))
	var it0: ItemModel = ledger.get_item(0, iid0)
	var it1: ItemModel = ledger.get_item(1, iid1)
	var it0_dusk: ItemModel = ledger.get_item(0, iid0_dusk)

	var bowl_ok := (not bool(noon_res["ok"])) and String(noon_res["error"]) == "shrine_not_solid_heat_haze" \
		and bool(s0_dawn["ok"]) and bool(s1_dawn["ok"]) and bool(s0_dusk["ok"]) \
		and (not bool(s0_dupe["ok"])) and String(s0_dupe["error"]) == "already_claimed_this_cycle" \
		and (not bool(s1_dupe["ok"])) and String(s1_dupe["error"]) == "already_claimed_this_cycle" \
		and iid0 > RealmRng.MAX_JSON_SAFE_INT and iid1 > RealmRng.MAX_JSON_SAFE_INT \
		and iid0 != iid1 and iid0 != iid0_dusk \
		and it0 != null and it1 != null and it0_dusk != null \
		and it0.promoted and it1.promoted \
		and ledger.list_items(0).size() == 2 and ledger.list_items(1).size() == 1 \
		and ledger.get_item(0, iid1) == null and ledger.get_item(1, iid0) == null
	_check(bowl_ok, "P7.3: 2-player water_bowl lost-heirloom claims into ItemLedger + anti-dupe & slot isolation",
		"slot0_items=%d ('%s') slot1_items=%d ('%s') noon=%s dupe=%s" % [
			ledger.list_items(0).size(), String(s0_dawn.get("display_name", "?")),
			ledger.list_items(1).size(), String(s1_dawn.get("display_name", "?")),
			String(noon_res["error"]), String(s0_dupe["error"])])

	_digest_parts.append(["p7_mirage", String(b_0630["hash"]), String(b_1200["hash"]), String(b_1830["hash"]),
		RealmRng.to_hex64(iid0), RealmRng.to_hex64(iid1), RealmRng.to_hex64(iid0_dusk)])


# ===================================================================== Gate P8: Format-3 .rlmsav Serialization Round-Trip ($i64)

func _gate_p8_format3_save_roundtrip_i64() -> void:
	print("\n[Gate P8] State Serialization (export_state_dict/import_state_dict) via SaveGame Format-3 .rlmsav ($i64)")
	var reg := PoiRegistry.new(WORLD_SEED, 4320, true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 100, 4320)
	ledger.join_player(0, 30001, "Archivist_0")
	ledger.join_player(1, 30002, "Archivist_1")

	# Populate live POI state with > 2^53 64-bit IDs across Mirage Shrine, Caravan & Clamp
	var pad_m := _make_padded_volume(BacklogPoisBuilder.LOT_SIZES[&"mirage_shrine"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
	reg.build_poi(&"mirage_shrine", pad_m["vol"], pad_m["origin"], {"poi_instance_id": BIG_POI_ID, "hour_of_day": 6.5, "day_index": 3})
	var claim0 := reg.interact_mirage_water_bowl(0, BIG_POI_ID, 6.5, 3, ledger)
	var claim1 := reg.interact_mirage_water_bowl(1, BIG_POI_ID, 6.5, 3, ledger)

	var pad_c := _make_padded_volume(BacklogPoisBuilder.LOT_SIZES[&"sand_swallowed_caravan"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
	reg.build_poi(&"sand_swallowed_caravan", pad_c["vol"], pad_c["origin"], {"poi_instance_id": BIG_POI_ID + 1, "dune_bury_depth": 0.2})
	var salv0 := reg.salvage_caravan_chest(0, BIG_POI_ID + 1, "chest_lead_wagon", ledger, 0.2)

	# 1. Direct export_state_dict / import_state_dict round-trip + tamper negative control
	var snap := reg.export_state_dict(true)
	var reg_dict := PoiRegistry.new(1, 0, true)
	var imp_ok := reg_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 999999
	var imp_tamper := PoiRegistry.new(1, 0, true).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and reg_dict.state_hash() == reg.state_hash() and reg_dict.world_seed == WORLD_SEED
			and (not bool(imp_tamper["ok"])) and String(imp_tamper["error"]) == "checksum_mismatch",
		"P8.1: export_state_dict / import_state_dict exact round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [reg_dict.state_hash().substr(0, 16), String(imp_tamper["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (PSLT + LDGR + TRVL + END_) with $i64!
	var env_res := reg.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://backlog_pois_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	# Verify JSON payload inside envelope actually used lossless `$i64` tags for > 2^53 integers!
	var snap_json_bytes: PackedByteArray = SaveGame.encode_json_payload(snap)["bytes"]
	var has_i64_tag := snap_json_bytes.get_string_from_utf8().find("\"$i64\"") >= 0
	# Also verify the binary `.rlmsav` bytes literally contain `"$i64"` inside the TRVL payload!
	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_in_bin = true
			break
	has_i64_tag = has_i64_tag and found_in_bin

	var restored_ledger := ItemLedger.new(null, WORLD_SEED, 100, 4320)
	var unp := PoiRegistry.unpack_format3_envelope(disk_bytes, restored_ledger)
	var reg_rt: PoiRegistry = unp.get("registry", null)

	# Corrupt magic & corrupt CRC negative controls
	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := PoiRegistry.unpack_format3_envelope(bad_magic)
	var r_bc := PoiRegistry.unpack_format3_envelope(bad_crc)

	var iid0 := int(claim0.get("item_id", 0))
	var iid1 := int(claim1.get("item_id", 0))
	# Anti-dupe MUST persist across Format-3 reload!
	var post_reload_dupe := reg_rt.interact_mirage_water_bowl(0, BIG_POI_ID, 6.5, 3, restored_ledger) if reg_rt != null else {"ok": true}

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and reg_rt != null \
		and bool(unp.get("ledger_restored", false)) and has_i64_tag \
		and reg_rt.state_hash() == reg.state_hash() and reg_rt.world_seed == WORLD_SEED \
		and int((reg_rt.instances[str(BIG_POI_ID)] as Dictionary)["poi_instance_id"]) == BIG_POI_ID \
		and restored_ledger.get_item(0, iid0) != null and restored_ledger.get_item(1, iid1) != null \
		and bool(salv0["ok"]) and (not bool(post_reload_dupe["ok"])) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "P8.2: SaveGame Format-3 .rlmsav round-trip (PSLT+LDGR+TRVL+END_, $i64 lossless, corrupt rejected)",
		"bytes=%d $i64=%s hash=%s post_dupe=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(has_i64_tag), reg_rt.state_hash().substr(0, 16) if reg_rt != null else "?",
			String(post_reload_dupe.get("error", "")), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["p8_format3", reg.state_hash(), env_bytes.size(), RealmRng.to_hex64(iid0), RealmRng.to_hex64(iid1)])


# ===================================================================== Gate P9: Static Hygiene Scan

func _gate_p9_static_hygiene() -> void:
	print("\n[Gate P9] Static Hygiene Scan Across game/world/pois/**")
	var files := _list_gd_files("res://world/pois")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"P9 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ===================================================================== Shared Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _build_with_ctx(reg: PoiRegistry, pid: StringName, ctx: Dictionary) -> Dictionary:
	var plan := reg.plan_poi(pid, ctx)
	var pad := _make_padded_volume(plan["lot_size"], BacklogPoisBuilder.GROUND_PAD_DEPTH)
	return reg.build_poi(pid, pad["vol"], pad["origin"], ctx)


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 12))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _count_solid_above_ground_in_radius(b: Dictionary, rad: float) -> int:
	var vol: VoxelVolume = b["volume"]
	var pal: VoxelPalette = b["palette"]
	var entries: Array = pal.get("_entries")
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(0)
	for i in range(1, mini(256, entries.size())):
		solid[i] = 1 if float(entries[i][1]) <= 0.0 else 0
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var cx := float(origin.x) + float(lot.x) * 0.5
	var cz := float(origin.z) + float(lot.z) * 0.5
	var sz := vol.get_size()
	var data := vol.get_data()
	var cnt := 0
	for y in range(origin.y, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if Vector2(float(x) - cx, float(z) - cz).length() > rad:
					continue
				var id := data[x + row_v]
				if id != 0 and solid[id] == 1:
					cnt += 1
	return cnt


func _count_group_voxels(b: Dictionary, group: StringName) -> int:
	var pal: VoxelPalette = b["palette"]
	if not pal.groups.has(group):
		return 0
	var ids := {}
	for v: Variant in pal.groups[group]:
		ids[int(v)] = true
	var vol: VoxelVolume = b["volume"]
	var cnt := 0
	for x: int in vol.get_data():
		if ids.has(x):
			cnt += 1
	return cnt


func _diff_against_dark_anchors(b_a: Dictionary, b_b: Dictionary, anchors: Array) -> Dictionary:
	var va: VoxelVolume = b_a["volume"]
	var vb: VoxelVolume = b_b["volume"]
	var da: PackedByteArray = va.get_data()
	var db: PackedByteArray = vb.get_data()
	var sz := va.get_size()
	var inside := 0
	var outside := 0
	for y in sz.y:
		var vy := y * sz.z
		for z in sz.z:
			var row := sz.x * (z + vy)
			for x in sz.x:
				var i := x + row
				if da[i] != db[i]:
					var in_a := false
					for an: Dictionary in anchors:
						var mn: Vector3i = an["min_p"]
						var mx: Vector3i = an["max_p"]
						if x >= mn.x and x <= mx.x and y >= mn.y and y <= mx.y and z >= mn.z and z <= mx.z:
							in_a = true
							break
					if in_a:
						inside += 1
					else:
						outside += 1
	return {"inside": inside, "outside": outside}


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 12))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 12))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1}


## Real RigActor multi-waypoint physics walk & collision coverage test via ActorHost + CommandBus.
func _test_rig_actor_route(b: Dictionary, waypoints_vox: Array[Vector3i], enable_collision: bool, max_frames_per_leg: int = 240) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var scene := Node3D.new()
	root.add_child(scene)

	if enable_collision:
		var step := 64
		for z in range(origin.z, origin.z + lot.z, step):
			for x in range(origin.x, origin.x + lot.x, step):
				var faces := vol.build_collision(
					Vector2i(x, z),
					Vector2i(mini(x + step, origin.x + lot.x), mini(z + step, origin.z + lot.z)),
					VOX, Vector3.ZERO)
				RigWorld.add_collision(scene, faces)

	var host := ActorHost.new()
	host.paused = true
	scene.add_child(host)

	var start_v: Vector3i = waypoints_vox[0]
	var start_pos := Vector3((float(start_v.x) + 0.5) * VOX, (float(start_v.y) + 0.5) * VOX, (float(start_v.z) + 0.5) * VOX)
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var actor := RigWorld.spawn_actor(scene, start_pos, PI, mat, glow, RigParts.villager(RigWorld.look(0)), &"", 0x0001_0000_0000_2026)
	actor.step_over = true
	var slot := host.join_player(actor)
	var src := host.source_for(slot)

	await physics_frame
	await physics_frame

	# Collision coverage ray sweep across lot columns (every 8 vox)
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var cols_tested := 0
	var missing_cols := 0
	var top_y := float(origin.y + lot.y + 4) * VOX
	var bot_y := float(origin.y - BacklogPoisBuilder.GROUND_PAD_DEPTH - 8) * VOX
	for z in range(origin.z + 4, origin.z + lot.z - 4, 8):
		for x in range(origin.x + 4, origin.x + lot.x - 4, 8):
			cols_tested += 1
			var from := Vector3((x + 0.5) * VOX, top_y, (z + 0.5) * VOX)
			var to := Vector3((x + 0.5) * VOX, bot_y, (z + 0.5) * VOX)
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
				missing_cols += 1

	for _s in 12:
		host.step(1.0 / 60.0)
		await physics_frame

	var arrived := true
	var falls := 0
	var kill_y := float(origin.y - 8) * VOX
	var total_dist := 0.0
	var prev_p := actor.global_position
	if actor.global_position.y < kill_y:
		falls += 1
		arrived = false

	if falls == 0:
		for wi in range(1, waypoints_vox.size()):
			var tv: Vector3i = waypoints_vox[wi]
			var target_pos := Vector3((float(tv.x) + 0.5) * VOX, (float(tv.y) + 0.5) * VOX, (float(tv.z) + 0.5) * VOX)
			var leg_ok := false
			for _f in max_frames_per_leg:
				var diff := Vector3(target_pos.x - actor.global_position.x, 0.0, target_pos.z - actor.global_position.z)
				if diff.length() <= 0.42:
					leg_ok = true
					break
				src.send(&"move", {"dir": diff.normalized()})
				host.step(1.0 / 60.0)
				await physics_frame
				total_dist += Vector2(actor.global_position.x - prev_p.x, actor.global_position.z - prev_p.z).length()
				prev_p = actor.global_position
				if actor.global_position.y < kill_y:
					falls += 1
					break
			if not leg_ok:
				arrived = false
				break

	var asteps := actor.air_steps
	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		"arrived": arrived,
		"falls": falls,
		"dist_m": total_dist,
		"air_steps": asteps,
		"cols_tested": cols_tested,
		"missing_cols": missing_cols,
	}
