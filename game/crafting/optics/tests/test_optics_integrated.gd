extends SceneTree
## Integrated Headless 28-Gate Verification Suite for Medieval Spectacle-Makers,
## Optical Lens-Grinders, Mariner's Spyglasses, Lighthouse Parabolic Mirrors &
## Solar Burning-Glass Ignition natively inside `game/crafting/optics/`.
##
## Run TWICE for 100% bit-identical SHA-256 OPTICS_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/optics/tests/test_optics_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8484848484848484  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL OPTICS, SPECTACLES, SPYGLASSES & LIGHTHOUSES 28-GATE SUITE ===")

	OpticsLensSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_forestry_glass_and_mattersim_annealing()
	_gate_g3_mattersim_solar_burning_glass_ignition()
	_gate_g4_university_cartography_maritime_astronomy_couplings()
	_gate_g5_monopoly_counterfeit_smuggling_and_false_beacon_law()
	_gate_g6_ledger_save_roundtrip_2p_coop_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("OPTICS_DIGEST=%s" % digest)
	print("=== OPTICS, SPYGLASSES & LIGHTHOUSES SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 127) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _make_trial_sim() -> TrialSim:
	var cdata := CcData.new()
	cdata.load_all()
	return TrialSim.new(cdata, 8401)


# ==============================================================================
# Gate G1 (9 Gates): 5 CommandOps + 4x4=16 Voxel Dioramas + 3 Negative Controls
# ==============================================================================

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Optics CommandOps & 4 Optical Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in OpticsLensSim.OPTICS_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"optics_grind_instrument", {"blank_id": 1})
	var bad_type_err := CommandOps.check_args(&"optics_focus_burning_glass", {
		"instrument_id": "not_an_int", "target_material": "dry_oak", "sun_elevation_deg": 65,
	})
	_check(cmds_ok and OpticsLensSim.OPTICS_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Optics CommandOps registered & strict arg schema enforced",
		"ops=%d missing_err=%s type_err=%s" % [OpticsLensSim.OPTICS_COMMANDS.size(), missing_err, bad_type_err])

	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var expected_dirs: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]

	for i in OpticsVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = OpticsVoxelBuilder.ALL_ASSEMBLIES[i]
		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var fac_ok := true
		var p_sz := 0

		for fac_idx in range(4):
			total_builds += 1
			var plan := OpticsVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 37, "facing": fac_idx})
			var pad := _make_padded_volume(plan["lot_size"], OpticsVoxelBuilder.GROUND_PAD_DEPTH)
			var res := OpticsVoxelBuilder.build(plan, pad["vol"], pad["origin"])

			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 \
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness_min"]) < 0.85 \
					or float(pa["cloth_metallic"]) != 0.0:
				cloth_all_ok = false
			if Vector3i(res["door_facing"]) != expected_dirs[fac_idx]:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_f%d" % [aid, fac_idx], String(res["hash"])])

		# Repeatability determinism check
		var p_a := OpticsVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 37, "facing": 0})
		var pad_a := _make_padded_volume(p_a["lot_size"], OpticsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := OpticsVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], OpticsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := OpticsVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 optical diorama builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow, and swaying velvet cloth MUST be caught!
	var nc_p := OpticsVoxelBuilder.plan_for({"assembly_id": &"venetian_spectacle_and_spyglass_shop", "seed": 8499, "facing": 0})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], OpticsVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := OpticsVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"istrian_stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 112, nc_o.y + 68, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var vel_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[vel_id] as Array)[1] = 0.65
	var cloth_neg := OpticsVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet_crimson cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ==============================================================================
# Gate G2 (4 Gates): ForestryGlassworksSim Coupling + Live MatterSim Annealing
# ==============================================================================

func _gate_g2_forestry_glass_and_mattersim_annealing() -> void:
	print("\n[Gate G2] ForestryGlassworksSim Glass-Blank Sourcing & Live C++ MatterSim Thermal Annealing vs Quench Shatter")
	var ch := _make_live_chronicle(127)
	var fsim := ForestryGlassworksSim.new(WORLD_SEED, 2880, 118)
	fsim.bind_chronicle(ch)
	var comp0 := fsim.get_compartment_by_index(0)
	var comp0_id := int(comp0.get("compartment_id", 0))

	var sim := OpticsLensSim.new(WORLD_SEED, 1440 * 12 + 720, 118)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 1440 * 12 + 720)
	ledger.join_player(0, 84001, "Master Optician Matteo", "Murano Wharf", "hearthfolk", 4000)
	sim.attach_subsystems(nf, ledger, fsim)
	sim.join_slot(0, 84001, "Master Optician Matteo", 4000, "hearthfolk", "Murano Wharf")

	# Grant Murano Cristallo Monopoly Charter so Slot 0 can legally source Cristallo
	var ch_r := sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0,
	})
	var b_wald := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "green_forest_waldglas", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": comp0_id,
	})
	var b_cris := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": comp0_id,
	})
	var b_beryl := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "rock_crystal_beryl", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": comp0_id,
	})

	_check(bool(ch_r["ok"]) and bool(b_wald["ok"]) and bool(b_cris["ok"]) and bool(b_beryl["ok"]) \
			and bool(b_cris["forestry_coupled"]) \
			and int(b_wald["purity_bp"]) < int(b_cris["purity_bp"]) \
			and int(b_cris["purity_bp"]) < int(b_beryl["purity_bp"]) \
			and int(b_cris["defect_ppm"]) < int(b_wald["defect_ppm"]),
		"G2.1: ForestryGlassworksSim coupled — Cristallo & Beryl purity strictly beat Waldglas with low defect ppm",
		"wald=%d bp (%d ppm) < cris=%d bp (%d ppm) < beryl=%d bp (%d ppm)" % [
			int(b_wald["purity_bp"]), int(b_wald["defect_ppm"]),
			int(b_cris["purity_bp"]), int(b_cris["defect_ppm"]),
			int(b_beryl["purity_bp"]), int(b_beryl["defect_ppm"])])

	# G2.2: Live C++ MatterSim slow_lehr_anneal (520°C -> 40°C) achieves grade >= 0.94 & survives full 4-stage grinding!
	var mp_ann: Dictionary = b_cris["matter_probe"]
	var g_res := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_cris["blank_id"]),
		"instrument_kind": "mariners_spyglass_galilean",
		"abrasive_tier": "venetian_rouge",
		"mount_material": "brass_mahogany",
	})
	var acct1 := sim.verify_accounting_balance()
	_check(bool(mp_ann["ok"]) and (not bool(mp_ann["thermal_shock_cracked"])) \
			and int(mp_ann["peak_temp_dc"]) >= 5000 and int(mp_ann["end_temp_dc"]) <= 600 \
			and int(mp_ann["steam_cells"]) == 0 and int(mp_ann["annealing_grade_bp"]) >= OpticsLensSim.ANNEAL_PASS_GRADE_BP \
			and bool(g_res["ok"]) and (g_res["stages_completed"] as Array).size() == 4 \
			and int(g_res["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT and bool(g_res["item_promoted"]) \
			and bool(acct1["ok"]) and int(acct1["drift_cp"]) == 0,
		"G2.2: Live MatterSim slow_lehr_anneal (520°C->40°C) achieves >=0.94 grade & survives 4-stage optical grinding",
		"anneal_grade=%d bp peak=%.1f°C end=%.1f°C fig=%d bp drift=%d cp" % [
			int(mp_ann["annealing_grade_bp"]), float(int(mp_ann["peak_temp_dc"])) / 10.0,
			float(int(mp_ann["end_temp_dc"])) / 10.0, int(g_res["figure_accuracy_bp"]), int(acct1["drift_cp"])])

	# G2.3 NegControl: Live C++ MatterSim cold_water_quench triggers steam & thermal_shock_cracked; grinding REJECTED!
	var b_quench := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "cold_water_quench", "supplier_compartment_id": comp0_id,
	})
	var mp_q: Dictionary = b_quench["matter_probe"]
	var bad_grind := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_quench["blank_id"]),
		"instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "tripoli_silt",
		"mount_material": "riveted_horn",
	})
	_check((not bool(b_quench["ok"])) and bool(b_quench["thermal_shock_cracked"]) \
			and int(b_quench["scrap_recovered_cp"]) == OpticsLensSim.SCRAP_GLASS_RECOVERY_CP \
			and int(mp_q["steam_cells"]) > 0 and int(mp_q["annealing_grade_bp"]) < 3000 \
			and (not bool(bad_grind["ok"])) and String(bad_grind["error"]) == "cannot_grind_cracked_blank",
		"G2.3 NegControl: Live MatterSim cold_water_quench shatters blank (steam>0, scrap only) & blocks grinding",
		"steam=%d shock_delta=%.1f°C grade=%d bp grind_err=%s" % [
			int(mp_q["steam_cells"]), float(int(mp_q["thermal_shock_delta_dc"])) / 10.0,
			int(mp_q["annealing_grade_bp"]), String(bad_grind["error"])])

	# G2.4 NegControl: cold_draft_shock also shatters crown blank & preserves 0 cp accounting drift!
	var b_draft := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "green_forest_waldglas", "annealing_mode": "cold_draft_shock", "supplier_compartment_id": comp0_id,
	})
	var acct2 := sim.verify_accounting_balance()
	_check((not bool(b_draft["ok"])) and bool(b_draft["thermal_shock_cracked"]) \
			and int(b_draft["annealing_grade_bp"]) < 3000 \
			and bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G2.4 NegControl: Live MatterSim cold_draft_shock fractures hot blank with exact 0 cp accounting drift",
		"grade=%d bp scrap=%d cp drift=%d cp" % [
			int(b_draft["annealing_grade_bp"]), int(b_draft["scrap_recovered_cp"]), int(acct2["drift_cp"])])

	_digest_parts.append([
		"g2_anneal",
		int(b_cris["purity_bp"]),
		int(mp_ann["annealing_grade_bp"]),
		int(mp_q["steam_cells"]),
		int(g_res["figure_accuracy_bp"]),
	])


# ==============================================================================
# Gate G3 (3 Gates): Live C++ MatterSim Archimedes Solar Burning-Glass Ignition
# ==============================================================================

func _gate_g3_mattersim_solar_burning_glass_ignition() -> void:
	print("\n[Gate G3] Live C++ MatterSim Archimedes Convex Solar Burning-Glass (Clear Noon >=520°C vs Overcast/Fog/Night <65°C)")
	var sim := OpticsLensSim.new(WORLD_SEED + 7, 1440 * 14 + 720, 118)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 118, 1440 * 14 + 720)
	ledger.join_player(0, 84010, "Master Archimedes", "Syracuse Quay", "hearthfolk", 3000)
	sim.attach_subsystems(nf, ledger)
	sim.join_slot(0, 84010, "Master Archimedes", 3000, "hearthfolk", "Syracuse Quay")

	var b_r := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "rock_crystal_beryl", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var bg_r := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_r["blank_id"]),
		"instrument_kind": "archimedes_burning_glass",
		"abrasive_tier": "venetian_rouge",
		"mount_material": "brass_mahogany",
	})
	var bg_id := int(bg_r["instrument_id"])

	# G3.1 POSITIVE CONTROL: Clear Noon Sunshine (`WeatherClimateSim` clear, hour=12, sun_elevation=68) -> >= 520°C & spreading MatterSim fire!
	var w_sun := WeatherClimateSim.new(8411, "temperate_meadow", 1440 * 10 + 12 * 60, true)
	w_sun.set_weather_override("clear", "Summer", 12, 60, 180, 290, 0, 800, 0)
	var burn_sun := sim.submit_command(0, &"optics_focus_burning_glass", {
		"instrument_id": bg_id, "target_material": "dry_oak", "sun_elevation_deg": 68,
	}, {"weather": w_sun, "run_live_matter": true})
	_check(bool(burn_sun["ok"]) and bool(burn_sun["ignited"]) \
			and int(burn_sun["peak_focal_temp_dc"]) >= OpticsLensSim.BURN_IGNITION_MIN_DC \
			and int(burn_sun["fire_cells_ignited"]) > 0 and int(burn_sun["fire_spread_cells"]) > 0,
		"G3.1: Clear noon WeatherClimateSim + Live MatterSim Burning-Glass reaches >=520°C & ignites spreading fire",
		"peak=%.1f°C fire=%d spread=%d irr=%d bp" % [
			float(int(burn_sun["peak_focal_temp_dc"])) / 10.0,
			int(burn_sun["fire_cells_ignited"]), int(burn_sun["fire_spread_cells"]), int(burn_sun["solar_irradiance_bps"])])

	# G3.2 NEGATIVE CONTROL: Overcast Sky (`WeatherClimateSim` overcast, cloud>=8000 bp) -> < 65°C, 0 ignitions!
	var w_ovc := WeatherClimateSim.new(8412, "temperate_meadow", 1440 * 10 + 12 * 60, true)
	w_ovc.set_weather_override("overcast", "Autumn", 12, 110, 220, 150, 0, 500, 0)
	var burn_ovc := sim.submit_command(0, &"optics_focus_burning_glass", {
		"instrument_id": bg_id, "target_material": "dry_hemp", "sun_elevation_deg": 60,
	}, {"weather": w_ovc, "run_live_matter": true})
	_check(bool(burn_ovc["ok"]) and (not bool(burn_ovc["ignited"])) \
			and int(burn_ovc["peak_focal_temp_dc"]) < OpticsLensSim.OVERCAST_MAX_TEMP_DC \
			and int(burn_ovc["fire_cells_ignited"]) == 0,
		"G3.2 NegControl (Overcast Sky): Live MatterSim Burning-Glass stays <65°C with strictly 0 ignitions",
		"peak=%.1f°C fire=%d cloud=%d bp irr=%d bp" % [
			float(int(burn_ovc["peak_focal_temp_dc"])) / 10.0,
			int(burn_ovc["fire_cells_ignited"]), int(burn_ovc["cloud_coverage_bps"]), int(burn_ovc["solar_irradiance_bps"])])

	# G3.3 NEGATIVE CONTROL: Coastal Fog & Night (`WeatherClimateSim` fog, hour=22) -> < 65°C, 0 ignitions!
	var w_fog := WeatherClimateSim.new(8413, "coastal_cliffs", 1440 * 10 + 22 * 60, true)
	w_fog.set_weather_override("fog", "Autumn", 22, 80, 200, 120, 350, 65, 0)
	var burn_fog := sim.submit_command(0, &"optics_focus_burning_glass", {
		"instrument_id": bg_id, "target_material": "tarred_pitch", "sun_elevation_deg": 0,
	}, {"weather": w_fog, "run_live_matter": true})
	_check(bool(burn_fog["ok"]) and (not bool(burn_fog["ignited"])) \
			and int(burn_fog["peak_focal_temp_dc"]) < OpticsLensSim.OVERCAST_MAX_TEMP_DC \
			and int(burn_fog["fire_cells_ignited"]) == 0 and int(burn_fog["solar_irradiance_bps"]) == 0,
		"G3.3 NegControl (Coastal Fog/Night): Live MatterSim Burning-Glass stays <65°C with 0 irradiance & 0 ignitions",
		"peak=%.1f°C fire=%d irr=%d bp" % [
			float(int(burn_fog["peak_focal_temp_dc"])) / 10.0,
			int(burn_fog["fire_cells_ignited"]), int(burn_fog["solar_irradiance_bps"])])

	_digest_parts.append([
		"g3_burning_glass",
		int(burn_sun["peak_focal_temp_dc"]),
		int(burn_sun["fire_cells_ignited"]),
		int(burn_ovc["peak_focal_temp_dc"]),
		int(burn_fog["peak_focal_temp_dc"]),
	])


# ==============================================================================
# Gate G4 (4 Gates): Live Couplings to University, Cartography, Maritime, Astronomy
# ==============================================================================

func _gate_g4_university_cartography_maritime_astronomy_couplings() -> void:
	print("\n[Gate G4] Live Cross-System Couplings: University (+25%), Cartography/Maritime Spyglass (+100%), Astronomy Telescope (+14d), Pharos Lighthouse (-65%)")
	var ch := _make_live_chronicle(127)
	var start_tick := 1440 * 14 + 720
	var sim := OpticsLensSim.new(WORLD_SEED + 19, start_tick, 118)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 19, 118, start_tick)
	ledger.join_player(0, 84020, "Master Galileo", "Padua Port", "hearthfolk", 8000)

	# Boot ALL 4 live world sims!
	var univ := UniversityScholasticSim.new(WORLD_SEED + 19, start_tick, 118)
	univ.sync_from_chronicle(ch)
	univ.register_slot(0, "Magister Anselm", "hearthfolk", 2500, 84020)
	var uid0 := univ.list_university_ids()[0]
	univ.submit_command(0, &"univ_matriculate_and_study", {
		"university_id": uid0, "faculty_id": "natural_philosophy", "action": "matriculate",
	})

	var w_fog := WeatherClimateSim.new(8421, "coastal_cliffs", start_tick, true)
	w_fog.set_weather_override("fog", "Autumn", 11, 180, 210, 115, 2200, 65, 0)
	var msim := MaritimeShippingSim.new(WORLD_SEED + 19, start_tick)
	msim.sync_from_chronicle(ch)
	msim.sync_weather_from_climate(w_fog)
	var lane_keys := msim.sea_lanes.keys()
	lane_keys.sort()
	var lane0: Dictionary = msim.sea_lanes[lane_keys[0]]
	var orig_port := int(lane0["from_id"])
	var dest_port := int(lane0["to_id"])
	msim.set_port_lighthouse(dest_port, false, false)

	var csim := CartographySim.new(WORLD_SEED + 19, start_tick, 118)
	csim.sync_from_chronicle(ch)
	csim.join_slot(0, 84020, "Scout Galileo")

	var astro := AstronomyOmensSim.new(4207, 0, "clear")
	var scan_all := astro.scan_celestial_events(25, 420)
	var target_omen_day := 60
	var comets_arr: Array = scan_all.get("comets", [])
	var sol_arr: Array = scan_all.get("solar_eclipses", [])
	if not comets_arr.is_empty():
		target_omen_day = int((comets_arr[0] as Dictionary)["total_days"])
	elif not sol_arr.is_empty():
		target_omen_day = int((sol_arr[0] as Dictionary)["total_days"])
	# Position scan start 10 days before the live comet/eclipse -> missed by 3d naked eye, CAUGHT by +14d telescope!
	var scan_day0 := maxi(1, target_omen_day - 10)

	sim.attach_subsystems(nf, ledger, null, w_fog, astro, msim, csim, univ)
	sim.join_slot(0, 84020, "Master Galileo", 8000, "hearthfolk", "Padua Port")
	sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0,
	})

	# G4.1: UniversityScholasticSim Reading Spectacles (+25% velocity & elder eyesight restoration!)
	var u_before := sim.apply_spectacles_to_university(0, univ, 64, ledger)
	var b_sp := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_sp := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_sp["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "tripoli_silt", "mount_material": "riveted_horn",
	})
	var u_after := sim.apply_spectacles_to_university(0, univ, 64, ledger)
	_check(bool(i_sp["ok"]) and bool(u_after["university_coupled"]) \
			and (not bool(u_before["spectacles_equipped"])) and (not bool(u_before["eyesight_retirement_halted"])) \
			and bool(u_after["spectacles_equipped"]) and bool(u_after["eyesight_retirement_halted"]) \
			and int(u_after["velocity_boost_bp"]) == OpticsLensSim.SPECTACLE_VELOCITY_BOOST_BP \
			and int(u_after["assisted_velocity_bp"]) == 12500 \
			and int(u_after["assisted_mastery_gain_bp"]) > int(u_before["unassisted_mastery_gain_bp"]),
		"G4.1: UniversityScholasticSim reading spectacles halt elder retirement & boost velocity +25% (7000->12500 bp)",
		"univ=%s mastery=%d->%d bp pages/d=%d->%d" % [
			String(u_after["university_name"]),
			int(u_before["unassisted_mastery_gain_bp"]), int(u_after["assisted_mastery_gain_bp"]),
			int(u_before["unassisted_pages_per_day"]), int(u_after["assisted_pages_per_day"])])

	# G4.2: CartographySim & MaritimeShippingSim Mariner's Spyglass (+100% scout radius & early pirate/shoal warning!)
	var sc_before := sim.evaluate_spyglass_scouting(0, 32, 32, csim, msim, orig_port, dest_port, ledger)
	var b_sg := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_sg := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_sg["blank_id"]), "instrument_kind": "mariners_spyglass_galilean",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var sc_after := sim.evaluate_spyglass_scouting(0, 32, 32, csim, msim, orig_port, dest_port, ledger)
	_check(bool(i_sg["ok"]) and bool(sc_after["cartography_coupled"]) and bool(sc_after["maritime_coupled"]) \
			and (not bool(sc_before["has_spyglass"])) and bool(sc_after["has_spyglass"]) \
			and int(sc_after["spyglass_sight_radius_tenths"]) == int(sc_after["base_sight_radius_tenths"]) * 2 \
			and int(sc_after["spyglass_horizon_m"]) == int(sc_after["base_horizon_m"]) * 2 \
			and bool(sc_after["early_pirate_shoal_warning"]) \
			and int(sc_after["maritime_spyglass_hazard_bps"]) < int(sc_after["maritime_base_hazard_bps"]),
		"G4.2: CartographySim & MaritimeShippingSim Spyglass doubles (+100%) sight radius & grants early shoal/pirate warning",
		"horizon=%dm->%dm maritime_haz=%d->%d bp" % [
			int(sc_after["base_horizon_m"]), int(sc_after["spyglass_horizon_m"]),
			int(sc_after["maritime_base_hazard_bps"]), int(sc_after["maritime_spyglass_hazard_bps"])])

	# G4.3: AstronomyOmensSim Celestial Telescope (+14d advance comet/eclipse omen forecast, moons & sunspots!)
	var a_before := sim.observe_heavens_with_telescope(0, astro, scan_day0, ledger)
	var b_tl := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "rock_crystal_beryl", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_tl := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_tl["blank_id"]), "instrument_kind": "celestial_refracting_telescope",
		"abrasive_tier": "venetian_rouge", "mount_material": "gilded_walnut",
	})
	var a_after := sim.observe_heavens_with_telescope(0, astro, scan_day0, ledger)
	_check(bool(i_tl["ok"]) and bool(a_after["astro_coupled"]) and (not bool(a_before["has_telescope"])) \
			and bool(a_after["has_telescope"]) \
			and int(a_after["advance_omen_bonus_days"]) == OpticsLensSim.TELESCOPE_ADVANCE_OMEN_DAYS \
			and int(a_after["effective_horizon_days"]) == int(a_after["naked_eye_horizon_days"]) + 14 \
			and (a_after["naked_eye_events"] as Array).size() == 0 \
			and (a_after["telescope_events"] as Array).size() >= 1 \
			and int(a_after["faint_moons_resolved"]) == 4 and int(a_after["sunspot_groups_projected"]) >= 2 \
			and bool(a_after["false_omen_panic_prevented"]),
		"G4.3: AstronomyOmensSim Telescope grants +14d advance comet/eclipse forecast, 4 moons, sunspots & halts false-omen panics",
		"horizon=%dd->%dd events=%d->%d moons=%d sunspots=%d" % [
			int(a_after["naked_eye_horizon_days"]), int(a_after["effective_horizon_days"]),
			(a_after["naked_eye_events"] as Array).size(), (a_after["telescope_events"] as Array).size(),
			int(a_after["faint_moons_resolved"]), int(a_after["sunspot_groups_projected"])])

	# G4.4: MaritimeShippingSim & WeatherClimateSim Pharos Parabolic Lighthouse (-65% coastal fog/gale wreck risk!)
	var lh_before := sim.evaluate_lighthouse_protection(orig_port, dest_port, msim, w_fog)
	var b_lh := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_lh := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_lh["blank_id"]), "instrument_kind": "pharos_parabolic_mirror",
		"abrasive_tier": "venetian_rouge", "mount_material": "speculum_bronze",
	})
	var op_lh := sim.submit_command(0, &"optics_operate_lighthouse", {
		"port_id": dest_port, "action": "install_and_light", "fuel_kind": "olive_oil",
		"mirror_instrument_id": int(i_lh["instrument_id"]),
	})
	var lh_after := sim.evaluate_lighthouse_protection(orig_port, dest_port, msim, w_fog)
	var raw_h := int(lh_after["raw_fog_gale_hazard_bps"])
	var expected_prot := (raw_h * (OpticsLensSim.BPS_MAX - OpticsLensSim.LIGHTHOUSE_WRECK_CUT_BP)) / OpticsLensSim.BPS_MAX
	_check(bool(i_lh["ok"]) and bool(op_lh["ok"]) and bool(op_lh["maritime_synced"]) \
			and (not bool(lh_before["pharos_parabolic_lit"])) and bool(lh_after["pharos_parabolic_lit"]) \
			and bool(lh_after["maritime_engine_lighthouse_lit"]) \
			and int(lh_after["wreck_cut_bp"]) == OpticsLensSim.LIGHTHOUSE_WRECK_CUT_BP \
			and int(lh_after["protected_wreck_hazard_bps"]) == expected_prot \
			and int(lh_after["protected_wreck_hazard_bps"]) < int(lh_before["protected_wreck_hazard_bps"]),
		"G4.4: Pharos Parabolic Lighthouse cuts coastal fog/gale shipwreck probability by exact -65% on live MaritimeShippingSim",
		"weather=%s raw=%d bp -> protected=%d bp (-65%%)" % [
			String(lh_after["weather_state"]), raw_h, int(lh_after["protected_wreck_hazard_bps"])])

	_digest_parts.append([
		"g4_couplings",
		int(u_after["assisted_velocity_bp"]),
		int(sc_after["spyglass_horizon_m"]),
		(a_after["telescope_events"] as Array).size(),
		int(lh_after["protected_wreck_hazard_bps"]),
	])


# ==============================================================================
# Gate G5 (4 Gates): Murano Monopoly, Smuggling, Counterfeit Assay & False-Beacon TrialSim
# ==============================================================================

func _gate_g5_monopoly_counterfeit_smuggling_and_false_beacon_law() -> void:
	print("\n[Gate G5] Murano Cristallo Monopoly, Secret Smuggling, Counterfeit Leaded-Glass Assay & False-Beacon Wrecking TrialSim")
	var ch := _make_live_chronicle(127)
	var start_tick := 1440 * 16 + 720
	var sim := OpticsLensSim.new(WORLD_SEED + 31, start_tick, 118)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim()
	tsim.notice_feed = nf
	var msim := MaritimeShippingSim.new(WORLD_SEED + 31, start_tick)
	msim.sync_from_chronicle(ch)
	var w_fog := WeatherClimateSim.new(8431, "coastal_cliffs", start_tick, true)
	w_fog.set_weather_override("storm", "Winter", 20, 240, 210, 60, 9000, 90, 0)
	msim.sync_weather_from_climate(w_fog)
	var lane_keys := msim.sea_lanes.keys()
	lane_keys.sort()
	var lane0: Dictionary = msim.sea_lanes[lane_keys[0]]
	var orig_port := int(lane0["from_id"])
	var dest_port := int(lane0["to_id"])

	sim.attach_subsystems(nf, null, null, w_fog, null, msim, null, null, tsim)
	sim.join_slot(0, 84030, "Warden Lorenzo", 4000, "hearthfolk", "Murano")
	sim.join_slot(1, 84031, "Smuggler Vane", 4000, "hearthfolk", "Wreckers Point")

	# G5.1: Murano Monopoly Charter enforcement + Guild Secret Smuggling prosecution in TrialSim!
	var blocked := sim.submit_command(1, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var smuggled := sim.submit_command(1, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
		"bypass_charter_smuggle": true,
	}, {"run_live_matter": false})
	var sm_audit := sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "guild_secret_smuggling", "target_id": int(smuggled["blank_id"]), "accused_slot": 1,
	})
	var sm_tr: Dictionary = sm_audit["trial_result"]
	_check((not bool(blocked["ok"])) and String(blocked["error"]) == "cristallo_monopoly_charter_required" \
			and bool(smuggled["ok"]) and bool(smuggled["smuggled_guild_secret"]) \
			and bool(sm_audit["ok"]) and bool(sm_audit["smuggling_confirmed"]) \
			and int(sm_audit["fine_collected_cp"]) == OpticsLensSim.SMUGGLING_FINE_CP \
			and bool(sm_tr.get("ok", false)) and bool(sm_tr.get("trial_started", false)),
		"G5.1: Murano monopoly blocks unchartered Cristallo; illicit secret-smuggling prosecuted via live TrialSim",
		"fine=%d cp verdict=%s" % [int(sm_audit["fine_collected_cp"]), String(sm_tr.get("verdict", ""))])

	# G5.2: Counterfeit Leaded-Glass Fraud Assay catches n=1.618 lead flint disguised as Cristallo!
	var fake_b := sim.submit_command(1, &"optics_commission_blank", {
		"glass_kind": "lead_flint_crystal", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
		"label_as_cristallo": true,
	}, {"run_live_matter": false})
	var cf_audit := sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "counterfeit_assay", "target_id": int(fake_b["blank_id"]), "accused_slot": 1,
	})
	var cf_tr: Dictionary = cf_audit["trial_result"]
	_check(bool(fake_b["ok"]) and bool(cf_audit["ok"]) and bool(cf_audit["counterfeit_detected"]) \
			and int(cf_audit["refractive_index_milli"]) >= OpticsLensSim.COUNTERFEIT_LEAD_RI_MIN \
			and int(cf_audit["fine_collected_cp"]) == OpticsLensSim.COUNTERFEIT_FINE_CP \
			and bool(cf_tr.get("ok", false)),
		"G5.2: Refraction-index assay (n=1.618 >= 1.590) exposes counterfeit leaded glass & prosecutes in TrialSim",
		"n=%d.%03d ppm=%d fine=%d cp verdict=%s" % [
			int(cf_audit["refractive_index_milli"]) / 1000, int(cf_audit["refractive_index_milli"]) % 1000,
			int(cf_audit["defect_ppm"]), int(cf_audit["fine_collected_cp"]), String(cf_tr.get("verdict", ""))])

	# G5.3: False-Beacon Wrecking Sabotage disables lighthouse, spikes storm wreck hazard & escalates to Admiralty TrialSim!
	sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0,
	})
	var b_m := sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_m := sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_m["blank_id"]), "instrument_kind": "pharos_parabolic_mirror",
		"abrasive_tier": "venetian_rouge", "mount_material": "speculum_bronze",
	})
	sim.submit_command(0, &"optics_operate_lighthouse", {
		"port_id": dest_port, "action": "install_and_light", "fuel_kind": "sea_coal",
		"mirror_instrument_id": int(i_m["instrument_id"]),
	})
	var prot_ok := sim.evaluate_lighthouse_protection(orig_port, dest_port, msim, w_fog)
	var sab_r := sim.submit_command(1, &"optics_operate_lighthouse", {
		"port_id": dest_port, "action": "shift_false_beacon", "fuel_kind": "sea_coal",
	})
	var prot_sab := sim.evaluate_lighthouse_protection(orig_port, dest_port, msim, w_fog)
	var fb_prosec := sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "false_beacon_prosecution", "target_id": dest_port, "accused_slot": 1,
	})
	var fb_tr: Dictionary = fb_prosec["trial_result"]
	var acct5 := sim.verify_accounting_balance()
	_check(bool(sab_r["ok"]) and bool(sab_r["admiralty_crime_triggered"]) \
			and (not bool(prot_sab["pharos_parabolic_lit"])) and bool(prot_sab["sabotaged"]) \
			and int(prot_sab["protected_wreck_hazard_bps"]) > int(prot_ok["protected_wreck_hazard_bps"]) \
			and bool(fb_prosec["ok"]) and int(fb_prosec["restitution_cp"]) == OpticsLensSim.FALSE_BEACON_RESTITUTION_CP \
			and int(fb_prosec["forfeiture_cp"]) == OpticsLensSim.FALSE_BEACON_FORFEITURE_CP \
			and bool(fb_tr.get("ok", false)) and bool(acct5["ok"]) and int(acct5["drift_cp"]) == 0,
		"G5.3: False-Beacon Wrecking surges storm hazard & escalates to TrialSim with restitution + forfeiture (0 cp drift)",
		"haz=%d->%d bp rest=%d cp forf=%d cp verdict=%s" % [
			int(prot_ok["protected_wreck_hazard_bps"]), int(prot_sab["protected_wreck_hazard_bps"]),
			int(fb_prosec["restitution_cp"]), int(fb_prosec["forfeiture_cp"]), String(fb_tr.get("verdict", ""))])

	# G5.4 NegControl: Authentic Chartered Venetian Cristallo passes counterfeit assay CLEANLY (0 fines)!
	var legit_audit := sim.submit_command(0, &"optics_audit_guild_or_beacon", {
		"audit_kind": "counterfeit_assay", "target_id": int(b_m["blank_id"]), "accused_slot": 0,
	})
	_check(bool(legit_audit["ok"]) and (not bool(legit_audit["counterfeit_detected"])) \
			and int(legit_audit["fine_collected_cp"]) == 0 and int(legit_audit["refractive_index_milli"]) == 1525,
		"G5.4 NegControl: Authentic Murano Cristallo (n=1.525) passes refraction assay with 0 fraud flags & 0 fine",
		"n=1.525 detected=%s fine=%d cp" % [str(legit_audit["counterfeit_detected"]), int(legit_audit["fine_collected_cp"])])

	_digest_parts.append([
		"g5_law",
		int(sm_audit["fine_collected_cp"]),
		int(cf_audit["fine_collected_cp"]),
		int(fb_prosec["restitution_cp"]) + int(fb_prosec["forfeiture_cp"]),
		String(fb_tr.get("verdict", "")),
	])


# ==============================================================================
# Gate G6 (4 Gates): $i64 ItemLedger, Save Round-Trip, 2P Co-op GameSession/CommandBus & Static Hygiene
# ==============================================================================

func _gate_g6_ledger_save_roundtrip_2p_coop_and_hygiene() -> void:
	print("\n[Gate G6] $i64 ItemLedger Conservation, SaveGame Format-3 Round-Trip, 2P Co-op GameSession/CommandBus Isolation & Hygiene")
	var start_tick := 1440 * 20 + 720
	var session := GameSession.new(WORLD_SEED + 43, "optics-coop-test", true)
	var s0 := session.join_slot(91001, 1001, 0)
	var s1 := session.join_slot(91002, 1002, 1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 118, start_tick)
	ledger.join_player(0, 91001, "Optician Giulia", "Murano", "hearthfolk", 4000)
	ledger.join_player(1, 91002, "Optician Marco", "Genoa", "forgefolk", 4000)

	var sim := OpticsLensSim.new(WORLD_SEED + 43, start_tick, 118)
	sim.attach_subsystems(session.notice_feed, ledger)
	sim.join_slot(0, 91001, "Optician Giulia", 4000, "hearthfolk", "Murano")
	sim.join_slot(1, 91002, "Optician Marco", 4000, "forgefolk", "Genoa")

	# Route SIM commands natively through GameSession.bus (CommandBus + PlayerSlots)!
	var dispatched_results: Array[Dictionary] = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatched_results.append(sim.execute_command(cmd, {"run_live_matter": false}))

	# Slot 0 commissions charter, blank & grinds Spyglass via CommandBus!
	var c0a := GameCommand.make(91001, &"optics_audit_guild_or_beacon", {
		"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0,
	}, s0, 1)
	var c0b := GameCommand.make(91001, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, s0, 2)
	var rej0a := session.bus.submit(c0a)
	var rej0b := session.bus.submit(c0b)
	var fl0 := session.bus.flush()
	var s0_blank_id := int(dispatched_results[1]["blank_id"])

	var c0c := GameCommand.make(91001, &"optics_grind_instrument", {
		"blank_id": s0_blank_id, "instrument_kind": "mariners_spyglass_galilean",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	}, s0, 3)
	session.bus.submit(c0c)
	session.bus.flush()
	var s0_inst_id := int(dispatched_results[2]["instrument_id"])
	var s0_ledger_iid := int(dispatched_results[2]["ledger_item_id"])

	# Snapshot Slot 0 hash BEFORE Player 1 operates & attempts cross-slot sabotage!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1 executes its own independent workshop via CommandBus AND tries spoofing Slot 0 actor + tampering with Slot 0 blank!
	var spoof_cmd := GameCommand.make(91001, &"optics_commission_blank", {
		"glass_kind": "green_forest_waldglas", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, s1, 1)
	var spoof_err := session.bus.submit(spoof_cmd)  # CommandBus MUST reject slot 1 impersonating actor 91001!

	var c1a := GameCommand.make(91002, &"optics_commission_blank", {
		"glass_kind": "green_forest_waldglas", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, s1, 1)
	var c1_tamper := GameCommand.make(91002, &"optics_grind_instrument", {
		"blank_id": s0_blank_id, "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "coarse_emery", "mount_material": "riveted_horn",
	}, s1, 2)
	session.bus.submit(c1a)
	session.bus.submit(c1_tamper)
	session.bus.flush()
	var s1_blank_id := int(dispatched_results[3]["blank_id"])
	var tamper_res: Dictionary = dispatched_results[4]

	var c1b := GameCommand.make(91002, &"optics_grind_instrument", {
		"blank_id": s1_blank_id, "instrument_kind": "spectacles_tinted_amber",
		"abrasive_tier": "tripoli_silt", "mount_material": "riveted_horn",
	}, s1, 3)
	session.bus.submit(c1b)
	session.bus.flush()
	var s1_ledger_iid := int(dispatched_results[5]["ledger_item_id"])

	var s0_hash_after := sim.slot_hash(0)
	var s0_coin_after := int(sim.get_slot_state(0)["coin_cp"])
	var acct := sim.verify_accounting_balance()

	# G6.1: ItemModel $i64 round-trip & 0 cp accounting conservation!
	var it0: ItemModel = ledger.get_item(0, s0_ledger_iid)
	var it0_dict := it0.to_save_dict() if it0 != null else {}
	var it0_rt_res := ItemModel.from_dict(it0_dict)
	var it0_rt: ItemModel = it0_rt_res.get("item", null)
	_check(it0 != null and it0.promoted and s0_ledger_iid > RealmRng.MAX_JSON_SAFE_INT \
			and bool(it0_rt_res["ok"]) and it0_rt != null and it0_rt.item_hash() == it0.item_hash() \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G6.1: Promoted $i64 ItemLedger/ItemModel exact hash round-trip & 0 cp integer accounting conservation",
		"item=0x%s drift=%d cp treasury=%d cp" % [
			RealmRng.to_hex64(s0_ledger_iid).substr(0, 10), int(acct["drift_cp"]), int(acct["guild_treasury_cp"])])

	# G6.2: Full export_state_dict() / import_state_dict() + SaveGame Format-3 .rlmsav round-trip + bad magic/CRC rejection!
	var orig_hash := sim.state_hash()
	var exported := sim.export_state_dict()
	var sim_dict_rt := OpticsLensSim.new()
	var imp_r := sim_dict_rt.import_state_dict(exported)

	var env_res := sim.pack_format3_envelope(ledger, "optics_test_save")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, maxi(0, env_bytes.size() - i64_needle.size())):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 43, 118, start_tick)
	var unp := OpticsLensSim.unpack_format3_envelope(env_bytes, restored_ledger)
	var sim_f3: OpticsLensSim = unp.get("sim", null)
	var it0_f3: ItemModel = restored_ledger.get_item(0, s0_ledger_iid)
	var it1_f3: ItemModel = restored_ledger.get_item(1, s1_ledger_iid)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := OpticsLensSim.unpack_format3_envelope(bad_magic)
	var r_bc := OpticsLensSim.unpack_format3_envelope(bad_crc)

	_check(bool(imp_r["ok"]) and sim_dict_rt.state_hash() == orig_hash \
			and bool(env_res["ok"]) and bool(unp["ok"]) and sim_f3 != null \
			and sim_f3.state_hash() == orig_hash and found_i64 \
			and it0_f3 != null and it0_f3.item_id == s0_ledger_iid \
			and it1_f3 != null and it1_f3.item_id == s1_ledger_iid \
			and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: export/import_state_dict & SaveGame Format-3 .rlmsav round-trip bit-identical ($i64 + bad-magic/CRC rejected)",
		"hash=%s bytes=%d $i64=%s" % [orig_hash.substr(0, 12), env_bytes.size(), str(found_i64)])

	# G6.3: Strict 2P Co-op GameSession + CommandBus + PlayerSlots isolation (0 leakage!)
	_check(s0 == 0 and s1 == 1 and rej0a == "" and rej0b == "" and fl0 == 2 \
			and spoof_err != "" and (not bool(tamper_res["ok"])) and String(tamper_res["error"]) == "blank_not_owned" \
			and s0_hash_before == s0_hash_after and s0_coin_before == s0_coin_after \
			and ledger.get_item(0, s1_ledger_iid) == null and ledger.get_item(1, s0_ledger_iid) == null \
			and s0_inst_id != 0,
		"G6.3: Strict 2P Co-op GameSession/CommandBus/PlayerSlots isolation (0 cross-slot leakage, spoof & tamper rejected)",
		"spoof_err=%s tamper_err=%s s0_hash_invariant=%s" % [spoof_err, String(tamper_res["error"]), str(s0_hash_before == s0_hash_after)])

	# G6.4: Static Hygiene Scan across ALL scripts under game/crafting/optics/**!
	var files := _list_gd_files("res://crafting/optics")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save|load)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var code_part := lines[li].split("#")[0].strip_edges()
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
			if rx_tdf.search(code_part) != null:
				hits.append("forbidden_save_fn:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.4 Static Hygiene: 0 raw RNG, 0 raw keys, 0 var_to_bytes, 0 singletons, 0 forbidden save names across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_save_coop",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(s0_ledger_iid),
		RealmRng.to_hex64(s1_ledger_iid),
	])


# ==============================================================================
# Shared Voxel Verification Helpers
# ==============================================================================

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


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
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


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
	var pad_depth := int(b.get("ground_pad_depth", 10))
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
		var cur := q[head]
		head += 1
		var rem := cur % stride_y
		var cy := cur / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1
				q[q_tail] = ni
				q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surf := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null and m.get_surface_count() > 0:
			surf += m.get_surface_count()
	return {"ok": surf > 0, "surfaces": surf}
