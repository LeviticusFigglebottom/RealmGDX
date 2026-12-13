extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Master Goldsmiths,
## Lapidary Gem-Cutters, Touchstone Fire-Assay, Cloisonné Enamelling & Crown Jewel Hallmarks
## natively inside `game/crafting/goldsmiths/`.
##
## Run TWICE for 100% bit-identical SHA-256 GOLDSMITH_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/goldsmiths/tests/test_goldsmith_lapidary_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9191919191919191  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL GOLDSMITHS, LAPIDARIES, TOUCHSTONE ASSAY & CROWN JEWELS 30-GATE SUITE ===")

	GoldsmithLapidarySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_mining_mint_optics_and_lapidary()
	_gate_g3_mattersim_cloisonne_and_fire_gilding()
	_gate_g4_touchstone_assay_and_anvil_fraud_law()
	_gate_g5_royal_and_ecclesiastical_commissions()
	_gate_g6_ledger_save_roundtrip_2p_coop_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("GOLDSMITH_DIGEST=%s" % digest)
	print("=== GOLDSMITHS, LAPIDARIES & HALLMARKS SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 137) -> Object:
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
	return TrialSim.new(cdata, 9101)


# ==============================================================================
# Gate G1 (10 Gates): 6 CommandOps + 4x4=16 Voxel Dioramas + RoT & 4 NegControls
# ==============================================================================

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 6 Slot-Scoped Goldsmith CommandOps & 4 Jewel Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in GoldsmithLapidarySim.GOLDSMITH_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"goldsmith_cut_gemstone", {"workshop_id": 1})
	var bad_type_err := CommandOps.check_args(&"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": 1, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue", "kiln_temp_dc": "hot",
	})
	_check(cmds_ok and GoldsmithLapidarySim.GOLDSMITH_COMMANDS.size() == 6 and missing_err != "" and bad_type_err != "",
		"G1.1: All 6 slot-scoped Goldsmith CommandOps registered & strict arg schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [GoldsmithLapidarySim.GOLDSMITH_COMMANDS.size(), missing_err, bad_type_err])

	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var rot_all_ok := true
	var expected_dirs: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]

	for i in GoldsmithVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = GoldsmithVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := GoldsmithVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9100 + i * 41, "facing": fac_idx})
			var pad := _make_padded_volume(plan["lot_size"], GoldsmithVoxelBuilder.GROUND_PAD_DEPTH)
			var res := GoldsmithVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			var rot_v := HeraldryGenerator.validate_arms(res["arms"] as Dictionary)
			if not bool(rot_v["rule_of_tincture_ok"]):
				rot_all_ok = false
			if Vector3i(res["door_facing"]) != expected_dirs[fac_idx]:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_f%d" % [aid, fac_idx], String(res["hash"])])

		# Repeatability determinism check
		var p_a := GoldsmithVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9100 + i * 41, "facing": 0})
		var pad_a := _make_padded_volume(p_a["lot_size"], GoldsmithVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := GoldsmithVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], GoldsmithVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := GoldsmithVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-40s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and rot_all_ok,
		"G1.6: All 16 goldsmith builds verified — shared palette < 255, matte cloth (§3.4) & 100% RoT Heraldry banners",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot=%s" % [total_builds, max_pal, str(cloth_all_ok), str(rot_all_ok)])

	# Negative Controls: injected floater, lot overflow, swaying velvet cloth & RoT colour-on-colour repair!
	var nc_p := GoldsmithVoxelBuilder.plan_for({"assembly_id": &"royal_jewel_house_regalia_vault", "seed": 9199, "facing": 0})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], GoldsmithVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := GoldsmithVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"vault_limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 66, nc_o.y + 72, nc_o.z + 90, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 15, nc_o.z + 30, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var vel_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[vel_id] as Array)[1] = 0.55
	var cloth_neg := GoldsmithVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet_crimson cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))

	var invalid_rot := {"division": "plain", "field_primary": "gules", "field_secondary": "azure", "charge": "crown", "charge_tincture": "azure"}
	var bad_rot_v := HeraldryGenerator.validate_arms(invalid_rot)
	var repaired_plan := GoldsmithVoxelBuilder.plan_for({"assembly_id": &"goldsmiths_hall_touchstone_assay_court", "arms": invalid_rot})
	var fixed_rot_v := HeraldryGenerator.validate_arms(repaired_plan["arms"] as Dictionary)
	_check((not bool(bad_rot_v["rule_of_tincture_ok"])) and bool(fixed_rot_v["rule_of_tincture_ok"]),
		"G1.10 NegControl: colour-on-colour RoT heraldry violation caught & repaired to 100% RoT Goldsmiths' Hall arms",
		"bad_rot=%s fixed_rot=%s" % [str(bad_rot_v["rule_of_tincture_ok"]), str(fixed_rot_v["rule_of_tincture_ok"])])


# ==============================================================================
# Gate G2 (4 Gates): MiningFoundrySim + RoyalMintSim + OpticsLensSim Lapidary
# ==============================================================================

func _gate_g2_mining_mint_optics_and_lapidary() -> void:
	print("\n[Gate G2] MiningFoundrySim + RoyalMintSim Bullion & OpticsLensSim Cristallo Loupe Lapidary Gem Cutting")
	var ch := _make_live_chronicle(137)
	var start_tick := 1440 * 18 + 600
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 119, start_tick)
	ledger.join_player(0, 91001, "Master Goldsmith Benvenuto", "Crownhaven", "imperial", 9000)

	# Boot real MiningFoundrySim, RoyalMintSim & OpticsLensSim!
	var msim := MiningFoundrySim.new(WORLD_SEED + 3, start_tick, 119)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 91001, "Master Goldsmith Benvenuto", 4000, "forgefolk")
	var stake_r := msim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "silver_galena",
	}, ledger)

	var r_mint := RoyalMintSim.new(WORLD_SEED + 5, start_tick, 119)
	r_mint.bind_chronicle(ch)
	r_mint.join_slot(0, 91001, "Master Goldsmith Benvenuto", 4000, "imperial")

	var osim := OpticsLensSim.new(WORLD_SEED + 7, start_tick, 119)
	osim.attach_subsystems(nf, ledger)
	osim.join_slot(0, 91001, "Master Goldsmith Benvenuto", 4000, "imperial", "Crownhaven")
	osim.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var b_cris := osim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var i_loupe := osim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b_cris["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var loupe_id := int(i_loupe["instrument_id"])

	var sim := GoldsmithLapidarySim.new(WORLD_SEED, start_tick, 119)
	sim.bind_chronicle(ch)
	sim.attach_subsystems(nf, ledger, msim, r_mint, osim)
	sim.join_slot(0, 91001, "Master Goldsmith Benvenuto", 9000, "imperial", "Crownhaven")
	var wid := sim.list_workshop_ids()[0]

	# G2.1: Source live alluvial gold, sterling 925‰ & rough ruby veins coupled to MiningFoundrySim + RoyalMintSim!
	var src_ag := sim.submit_command(0, &"goldsmith_source_bullion_and_gems", {
		"workshop_id": wid, "source_kind": "sterling_silver", "units": 2,
	})
	var src_au := sim.submit_command(0, &"goldsmith_source_bullion_and_gems", {
		"workshop_id": wid, "source_kind": "alluvial_gold", "units": 2,
	})
	_check(bool(stake_r["ok"]) and bool(src_ag["ok"]) and bool(src_au["ok"]) \
			and bool(src_ag["mining_coupled"]) and bool(src_ag["mint_coupled"]) \
			and int(src_ag["live_purity_bp"]) >= GoldsmithLapidarySim.STERLING_FINENESS_BP \
			and int(src_au["live_purity_bp"]) >= RoyalMintSim.FLORIN_FINENESS_BP,
		"G2.1: MiningFoundrySim + RoyalMintSim bullion & 925‰ sterling / 960‰ gold standards coupled live",
		"ag_purity=%d bp au_purity=%d bp mining=%s mint=%s" % [
			int(src_ag["live_purity_bp"]), int(src_au["live_purity_bp"]),
			str(src_ag["mining_coupled"]), str(src_ag["mint_coupled"])])

	# G2.2: OpticsLensSim Cristallo Jeweler's Loupe boosts lapidary brilliance +25% (>= 9500 bp)!
	var g_naked := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted", "use_loupe": false,
	})
	var g_loupe := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted",
		"use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	_check(bool(g_naked["ok"]) and bool(g_loupe["ok"]) and bool(g_loupe["optics_coupled"]) \
			and int(g_loupe["loupe_boost_bp"]) == GoldsmithLapidarySim.LOUPE_BRILLIANCE_BOOST_BP \
			and int(g_loupe["brilliance_bp"]) >= GoldsmithLapidarySim.LOUPE_TARGET_BRILLIANCE_BP \
			and int(g_loupe["brilliance_bp"]) > int(g_naked["brilliance_bp"]) + 1500,
		"G2.2: OpticsLensSim Cristallo Loupe lifts lapidary ruby brilliance +25% (>= 9500 bp)",
		"naked=%d bp -> loupe=%d bp (+%d bp boost) optics_coupled=%s" % [
			int(g_naked["brilliance_bp"]), int(g_loupe["brilliance_bp"]),
			int(g_loupe["loupe_boost_bp"]), str(g_loupe["optics_coupled"])])

	# G2.3: Hidden cleavage fracture detection — caught cleanly WITH loupe vs fractured WITHOUT loupe!
	var f_naked := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "alpine_emerald", "cut_style": "table_cut",
		"use_loupe": false, "force_hidden_flaw": true,
	})
	var f_loupe := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "alpine_emerald", "cut_style": "table_cut",
		"use_loupe": true, "loupe_instrument_id": loupe_id, "force_hidden_flaw": true,
	})
	_check(bool(f_naked["cleavage_fractured"]) and (not bool(f_naked["cleavage_caught"])) \
			and bool(f_loupe["cleavage_caught"]) and (not bool(f_loupe["cleavage_fractured"])) \
			and int(f_loupe["brilliance_bp"]) >= GoldsmithLapidarySim.LOUPE_TARGET_BRILLIANCE_BP,
		"G2.3: Cristallo Loupe catches hidden emerald cleavage fracture before setting (vs naked shatter)",
		"naked_frac=%s loupe_caught=%s loupe_bril=%d bp" % [
			str(f_naked["cleavage_fractured"]), str(f_loupe["cleavage_caught"]), int(f_loupe["brilliance_bp"])])

	# G2.4: All 4 gem species & 3 cut styles cut cleanly with exact 0 cp accounting drift!
	var g_sap := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "ceylon_sapphire", "cut_style": "cabochon",
		"use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	var g_gar := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "bohemian_garnet", "cut_style": "table_cut",
		"use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	var acct := sim.verify_accounting_balance()
	_check(bool(g_sap["ok"]) and bool(g_gar["ok"]) and int(g_sap["brilliance_bp"]) >= 9500 \
			and int(g_gar["brilliance_bp"]) >= 9500 and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.4: All 4 gem species (Ruby/Sapphire/Emerald/Garnet) & 3 lapidary cuts verified with 0 cp drift",
		"sap=%d bp gar=%d bp drift=%d cp" % [int(g_sap["brilliance_bp"]), int(g_gar["brilliance_bp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g2_lapidary",
		int(src_ag["live_purity_bp"]),
		int(g_naked["brilliance_bp"]),
		int(g_loupe["brilliance_bp"]),
		int(f_loupe["brilliance_bp"]),
		int(g_sap["brilliance_bp"]),
	])


# ==============================================================================
# Gate G3 (5 Gates): Live C++ MatterSim Cloisonné Enamel & Fire-Gilding Hood
# ==============================================================================

func _gate_g3_mattersim_cloisonne_and_fire_gilding() -> void:
	print("\n[Gate G3] Live C++ MatterSim Cloisonné Enamel Kiln (810°C vs >=1065°C Melt & <520°C Gritty) + Fire-Gilding Hood")
	var start_tick := 1440 * 18 + 600
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 119, start_tick)
	ledger.join_player(0, 91010, "Master Enameller Jean", "Limoges", "imperial", 8000)

	var sim := GoldsmithLapidarySim.new(WORLD_SEED + 11, start_tick, 119)
	sim.attach_subsystems(nf, ledger)
	sim.join_slot(0, 91010, "Master Enameller Jean", 8000, "imperial", "Limoges")
	var wid := sim.list_workshop_ids()[0]

	# G3.1 POSITIVE CONTROL: Live MatterSim 810°C Cloisonné Enamel Vitrification!
	var r_vit := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue",
		"kiln_temp_dc": 8100, "run_live_matter": true,
	})
	var mp_vit: Dictionary = r_vit["matter_probe"]
	_check(bool(r_vit["ok"]) and bool(mp_vit["live_matter"]) and bool(r_vit["enamel_vitrified"]) \
			and bool(r_vit["gold_intact"]) and int(r_vit["gold_cells_melted"]) == 0 \
			and int(r_vit["peak_temp_dc"]) >= GoldsmithLapidarySim.ENAMEL_VITRIFY_MIN_DC \
			and int(r_vit["peak_temp_dc"]) <= GoldsmithLapidarySim.ENAMEL_VITRIFY_MAX_DC,
		"G3.1: Live C++ MatterSim 810°C kiln vitrifies glossy cloisonné enamel with gold wire intact (0 melted)",
		"peak=%.1f°C outcome=%s melted=%d" % [float(int(r_vit["peak_temp_dc"])) / 10.0, String(r_vit["outcome"]), int(r_vit["gold_cells_melted"])])

	# G3.2 NEGATIVE CONTROL #1: Overheating >= 1065°C melts gold in live MatterSim -> gold_filigree_melted_ruin!
	var r_melt := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "crimson_ruby",
		"kiln_temp_dc": 11200, "run_live_matter": true,
	})
	var mp_melt: Dictionary = r_melt["matter_probe"]
	var bad_assay_melt := sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(r_melt["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true,
	})
	_check((not bool(r_melt["ok"])) and String(r_melt["error"]) == "gold_filigree_melted_ruin" \
			and bool(mp_melt["live_matter"]) and (not bool(r_melt["gold_intact"])) \
			and int(r_melt["gold_cells_melted"]) > 0 and int(r_melt["peak_temp_dc"]) >= GoldsmithLapidarySim.GOLD_MELT_RUIN_MIN_DC \
			and int(r_melt["scrap_recovered_cp"]) == GoldsmithLapidarySim.MELT_SCRAP_RECOVERY_CP \
			and (not bool(bad_assay_melt["ok"])) and String(bad_assay_melt["error"]) == "cannot_assay_melted_ruin",
		"G3.2 NegControl (Overheat >=1065°C): Live MatterSim melts gold filigree into scrap ruin & blocks assay",
		"peak=%.1f°C melted_cells=%d scrap=%d cp err=%s" % [
			float(int(r_melt["peak_temp_dc"])) / 10.0, int(r_melt["gold_cells_melted"]),
			int(r_melt["scrap_recovered_cp"]), String(r_melt["error"])])

	# G3.3 NEGATIVE CONTROL #2: Under-firing < 520°C leaves chalky enamel_unfused_gritty -> rejected by Guild Hall!
	var r_cold := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "emerald_green",
		"kiln_temp_dc": 4600, "run_live_matter": true,
	})
	var mp_cold: Dictionary = r_cold["matter_probe"]
	var bad_assay_cold := sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(r_cold["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true,
	})
	_check((not bool(r_cold["ok"])) and String(r_cold["error"]) == "enamel_unfused_gritty" \
			and bool(mp_cold["live_matter"]) and (not bool(r_cold["enamel_vitrified"])) and bool(r_cold["gold_intact"]) \
			and int(r_cold["peak_temp_dc"]) < GoldsmithLapidarySim.ENAMEL_UNDERFIRE_CEIL_DC \
			and (not bool(bad_assay_cold["ok"])) and String(bad_assay_cold["error"]) == "enamel_unfused_gritty_rejected",
		"G3.3 NegControl (Under-fire <520°C): Live MatterSim leaves gritty unfused frit & Guild Hall rejects",
		"peak=%.1f°C err=%s assay_err=%s" % [
			float(int(r_cold["peak_temp_dc"])) / 10.0, String(r_cold["error"]), String(bad_assay_cold["error"])])

	# G3.4 POSITIVE CONTROL: Live MatterSim Fire-Gilding with Open Ventilated Chimney Hood (`0` trapped fumes)!
	var g_vent := sim.submit_command(0, &"goldsmith_fire_gild_plate", {
		"workshop_id": wid, "base_metal": "sterling_925", "hood_ventilated": true,
		"hearth_temp_dc": 3850, "run_live_matter": true,
	})
	_check(bool(g_vent["ok"]) and (not bool(g_vent["quicksilver_fume_hazard"])) \
			and int(g_vent["fume_cells_trapped"]) == 0 and int(g_vent["fume_cells_vented"]) > 0 \
			and int(g_vent["gilding_mirror_bp"]) >= 9400,
		"G3.4: Live MatterSim ventilated chimney hood evacuates mercury vapor cleanly (0 trapped fumes)",
		"vented=%d trapped=%d mirror=%d bp" % [
			int(g_vent["fume_cells_vented"]), int(g_vent["fume_cells_trapped"]), int(g_vent["gilding_mirror_bp"])])

	# G3.5 NEGATIVE CONTROL #3: Unventilated Cellar Fire-Gilding -> quicksilver_fume_hazard!
	var g_haz := sim.submit_command(0, &"goldsmith_fire_gild_plate", {
		"workshop_id": wid, "base_metal": "copper_plate", "hood_ventilated": false,
		"hearth_temp_dc": 3850, "run_live_matter": true,
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(g_haz["ok"])) and String(g_haz["error"]) == "quicksilver_fume_hazard" \
			and bool(g_haz["quicksilver_fume_hazard"]) and int(g_haz["fume_cells_trapped"]) > 0 \
			and int(g_haz["fine_paid_cp"]) == GoldsmithLapidarySim.QUICKSILVER_HAZARD_FINE_CP \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G3.5 NegControl (Unventilated Cellar): Live MatterSim triggers quicksilver_fume_hazard + fine (0 cp drift)",
		"trapped=%d fine=%d cp drift=%d cp" % [
			int(g_haz["fume_cells_trapped"]), int(g_haz["fine_paid_cp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g3_mattersim",
		int(r_vit["peak_temp_dc"]),
		int(r_melt["peak_temp_dc"]),
		int(r_melt["gold_cells_melted"]),
		int(r_cold["peak_temp_dc"]),
		int(g_vent["fume_cells_vented"]),
		int(g_haz["fume_cells_trapped"]),
	])


# ==============================================================================
# Gate G4 (4 Gates): Lydian Touchstone Assay, Paste-Gem Fraud & Anvil-Smashing
# ==============================================================================

func _gate_g4_touchstone_assay_and_anvil_fraud_law() -> void:
	print("\n[Gate G4] Lydian Touchstone Assay, Paste-Gem Fraud, Public Anvil-Smashing, TrialSim (450 cp) & NoticeFeed")
	var start_tick := 1440 * 18 + 600
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 19, 119, start_tick)
	ledger.join_player(0, 91020, "Master Assayer Eleanor", "Crownhaven", "imperial", 6000)
	ledger.join_player(1, 91021, "Alloy-Cutter Jasper", "Crownhaven", "hearthfolk", 6000)
	ledger.join_player(2, 91022, "Paste-Faker Malcor", "Crownhaven", "hearthfolk", 6000)

	var tsim := _make_trial_sim()
	tsim.notice_feed = nf
	var r_mint := RoyalMintSim.new(WORLD_SEED + 19, start_tick, 119)
	var osim := OpticsLensSim.new(WORLD_SEED + 19, start_tick, 119)
	osim.join_slot(0, 91020, "Master Assayer Eleanor", 3000)
	osim.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var b0 := osim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var l0 := osim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(b0["blank_id"]), "instrument_kind": "spectacles_convex_presbyopia",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var loupe_id := int(l0["instrument_id"])

	var sim := GoldsmithLapidarySim.new(WORLD_SEED + 19, start_tick, 119)
	sim.attach_subsystems(nf, ledger, null, r_mint, osim, null, null, null, tsim)
	sim.join_slot(0, 91020, "Master Assayer Eleanor", 6000, "imperial", "Crownhaven")
	sim.join_slot(1, 91021, "Alloy-Cutter Jasper", 6000, "hearthfolk", "Crownhaven")
	sim.join_slot(2, 91022, "Paste-Faker Malcor", 6000, "hearthfolk", "Crownhaven")
	var wid := sim.list_workshop_ids()[0]

	# G4.1 POSITIVE CONTROL: Genuine 22K Crown Gold + Oriental Ruby passes Lydian Touchstone & receives HM-GLD hallmark!
	var gem_real := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted",
		"use_loupe": true, "loupe_instrument_id": loupe_id,
	})
	var wp_real := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue",
		"kiln_temp_dc": 8100, "gem_id": int(gem_real["gem_id"]), "run_live_matter": false,
	})
	var assay_ok := sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_real["workpiece_id"]),
		"claimed_alloy": "gold_22k", "use_loupe": true, "claimed_gem_species": "oriental_ruby", "loupe_instrument_id": loupe_id,
	})
	_check(bool(assay_ok["ok"]) and bool(assay_ok["passed"]) and (not bool(assay_ok["anvil_smashed"])) \
			and String(assay_ok["hallmark_code"]).begins_with("HM-GLD-") and bool(assay_ok["optics_coupled"]),
		"G4.1: Genuine 22K Crown Gold & Oriental Ruby pass Lydian Touchstone + Loupe Assay -> HM-GLD hallmark stamped",
		"hallmark=%s fineness=%d bp streak=%s" % [
			String(assay_ok["hallmark_code"]), int(assay_ok["actual_fineness_bp"]), String(assay_ok["streak_code"])])

	# G4.2 FRAUD NEGATIVE CONTROL #1: Passing 12K Copper-Cut Alloy as 22K Crown Gold -> Anvil-Smashed + TrialSim 450 cp!
	var wp_12k := sim.submit_command(1, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_12k_copper", "enamel_color": "crimson_ruby",
		"kiln_temp_dc": 8050, "run_live_matter": false,
	})
	var assay_12k := sim.submit_command(1, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_12k["workpiece_id"]),
		"claimed_alloy": "gold_22k", "use_loupe": true,
	})
	var s1_st := sim.get_slot_state(1)
	var t1_st := tsim.get_slot_status(1)
	var nf1_toasts := nf.get_toasts(1)
	_check((not bool(assay_12k["ok"])) and String(assay_12k["error"]) == "counterfeit_hallmark_or_gem_fraud" \
			and bool(assay_12k["anvil_smashed"]) and bool(assay_12k["guild_suspended"]) \
			and int(assay_12k["fine_paid_cp"]) == GoldsmithLapidarySim.FRAUD_PROSECUTION_FINE_CP \
			and bool(s1_st["guild_suspended"]) and int(t1_st["completed_trials"]) >= 1 \
			and not nf1_toasts.is_empty(),
		"G4.2 NegControl (12K-as-22K Fraud): Smashed on Guild Assay Anvil + TrialSim 450 cp fine + Guild Suspension + NoticeFeed",
		"reason=%s fine=%d cp verdict=%s notices=%d" % [
			String(assay_12k["fraud_reason"]), int(assay_12k["fine_paid_cp"]),
			String((assay_12k["trial_result"] as Dictionary).get("verdict", "")), nf1_toasts.size()])

	# G4.3 FRAUD NEGATIVE CONTROL #2: Foil-Backed Red Glass Paste Doublet passed as Oriental Ruby -> Anvil-Smashed + TrialSim!
	var gem_paste := sim.submit_command(2, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "cabochon",
		"use_loupe": false, "glass_paste_fake": true,
	})
	var wp_paste := sim.submit_command(2, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue",
		"kiln_temp_dc": 8100, "gem_id": int(gem_paste["gem_id"]), "run_live_matter": false,
	})
	var assay_paste := sim.submit_command(2, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_paste["workpiece_id"]),
		"claimed_alloy": "gold_22k", "use_loupe": true, "claimed_gem_species": "oriental_ruby",
	})
	var t2_st := tsim.get_slot_status(2)
	_check((not bool(assay_paste["ok"])) and String(assay_paste["error"]) == "counterfeit_hallmark_or_gem_fraud" \
			and String(assay_paste["fraud_reason"]) == "foil_backed_glass_paste_as_ruby" \
			and bool(assay_paste["anvil_smashed"]) and int(assay_paste["fine_paid_cp"]) == 450 \
			and int(t2_st["completed_trials"]) >= 1,
		"G4.3 NegControl (Paste-Gem Fraud): Foil-backed red glass doublet caught by Loupe -> Anvil-Smashed + TrialSim 450 cp",
		"reason=%s smashed=%s fine=%d cp" % [
			String(assay_paste["fraud_reason"]), str(assay_paste["anvil_smashed"]), int(assay_paste["fine_paid_cp"])])

	# G4.4: Suspended offender & anvil-smashed pieces strictly blocked from Royal Commissions + 0 cp drift!
	var bad_deliv := sim.submit_command(1, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": int(wp_12k["workpiece_id"]),
		"commission_kind": "cloisonne_reliquary_shrine", "patron_id": 0,
	})
	var acct := sim.verify_accounting_balance()
	_check((not bool(bad_deliv["ok"])) and String(bad_deliv["error"]) == "goldsmith_guild_suspended" \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4: Suspended fraudster & smashed goods blocked from Royal Commissions with exact 0 cp drift",
		"err=%s guild_treasury=%d cp drift=%d cp" % [String(bad_deliv["error"]), int(acct["guild_treasury_cp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g4_assay_fraud",
		String(assay_ok["hallmark_code"]),
		String(assay_12k["fraud_reason"]),
		String(assay_paste["fraud_reason"]),
		int(acct["guild_treasury_cp"]),
	])


# ==============================================================================
# Gate G5 (3 Gates): Royal Commissions -> Abbey, Cathedral, NobleDynasty & ItemLedger
# ==============================================================================

func _gate_g5_royal_and_ecclesiastical_commissions() -> void:
	print("\n[Gate G5] Royal Commissions: Abbey & Cathedral Reliquary (+1600 bp), Dynasty Coronet (+1800 bp), Sterling Chalice")
	var ch := _make_live_chronicle(137)
	var start_tick := 1440 * 18 + 600
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 29, 119, start_tick)
	ledger.join_player(0, 91030, "Royal Jeweller Lorenzo", "Highminster", "imperial", 10000)

	var abbey := MonasticAbbeySim.new(WORLD_SEED + 29, start_tick, 119)
	abbey.sync_from_chronicle(ch)
	var aid := abbey.list_abbey_ids()[0]
	var abbey_piety_before := int(abbey.get_abbey(aid)["piety_bp"])
	var abbey_pilgrims_before := int(abbey.get_abbey(aid)["pilgrim_daily_base"])

	var cath := CathedralMegaprojectSim.new(WORLD_SEED + 29, start_tick, 119)
	cath.sync_from_chronicle(ch)
	var cid := cath.list_cathedral_ids()[0]
	var cath_wonder_before := int(cath.get_cathedral(cid)["wonder_prestige_bp"])

	var dyn := NobleDynastySim.new(WORLD_SEED + 29, start_tick, 119)
	dyn.sync_from_chronicle(ch)
	var hid := dyn.list_house_ids()[0]
	var house_prestige_before := int(dyn.get_house(hid)["prestige_bp"])

	var sim := GoldsmithLapidarySim.new(WORLD_SEED + 29, start_tick, 119)
	sim.bind_chronicle(ch)
	sim.attach_subsystems(nf, ledger, null, null, null, abbey, cath, dyn, null)
	sim.join_slot(0, 91030, "Royal Jeweller Lorenzo", 10000, "imperial", "Highminster")
	var wid := sim.list_workshop_ids()[0]

	# G5.1: Cloisonné Gold Reliquary Shrine -> boosts LIVE Abbey & Cathedral prestige +1600 bp & pilgrimage draw!
	var g_sap := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "ceylon_sapphire", "cut_style": "rose_faceted", "use_loupe": true,
	})
	var wp_rel := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue",
		"kiln_temp_dc": 8100, "gem_id": int(g_sap["gem_id"]), "workpiece_kind": "cloisonne_reliquary_shrine", "run_live_matter": false,
	})
	sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_rel["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true,
	})
	var d_rel := sim.submit_command(0, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": int(wp_rel["workpiece_id"]),
		"commission_kind": "cloisonne_reliquary_shrine", "patron_id": aid,
	})
	var ab_after := abbey.get_abbey(aid)
	var cat_after := cath.get_cathedral(cid)
	_check(bool(d_rel["ok"]) and bool(d_rel["abbey_coupled"]) and bool(d_rel["cathedral_coupled"]) \
			and int(d_rel["abbey_prestige_delta_bp"]) == GoldsmithLapidarySim.SHRINE_PRESTIGE_BOOST_BP \
			and int(d_rel["cathedral_prestige_delta_bp"]) == GoldsmithLapidarySim.SHRINE_PRESTIGE_BOOST_BP \
			and int(ab_after["shrine_prestige_bp"]) == 1600 and int(ab_after["pilgrim_daily_base"]) > abbey_pilgrims_before \
			and int(cat_after["wonder_prestige_bp"]) == cath_wonder_before + 1600 \
			and int(d_rel["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT and bool(d_rel["item_promoted"]),
		"G5.1: Cloisonné Gold Reliquary Shrine lifts LIVE Abbey & Cathedral prestige +1600 bp & pilgrimage draw",
		"abbey_piety=%d->%d cath_wonder=%d->%d pilgrims=%d->%d" % [
			abbey_piety_before, int(ab_after["piety_bp"]), cath_wonder_before, int(cat_after["wonder_prestige_bp"]),
			abbey_pilgrims_before, int(ab_after["pilgrim_daily_base"])])

	# G5.2: Engraved Heraldic Gold Signet Ring & Ruby Coronet -> boosts LIVE NobleDynastySim prestige +1800 bp!
	var g_rub := sim.submit_command(0, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted", "use_loupe": true,
	})
	var wp_cor := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "crimson_ruby",
		"kiln_temp_dc": 8050, "gem_id": int(g_rub["gem_id"]), "workpiece_kind": "heraldic_signet_and_coronet", "run_live_matter": false,
	})
	sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_cor["workpiece_id"]), "claimed_alloy": "gold_22k", "use_loupe": true,
	})
	var d_cor := sim.submit_command(0, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": int(wp_cor["workpiece_id"]),
		"commission_kind": "heraldic_signet_and_coronet", "patron_id": hid,
	})
	var hs_after := dyn.get_house(hid)
	_check(bool(d_cor["ok"]) and bool(d_cor["dynasty_coupled"]) \
			and int(d_cor["dynasty_prestige_delta_bp"]) == GoldsmithLapidarySim.DYNASTY_PRESTIGE_BOOST_BP \
			and int(hs_after["regalia_prestige_bonus_bp"]) == 1800 \
			and int(hs_after["prestige_bp"]) >= mini(10000, house_prestige_before + 1800) \
			and int(d_cor["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT and bool(d_cor["item_promoted"]),
		"G5.2: Engraved Heraldic Gold Signet Ring & Ruby Coronet lifts LIVE NobleDynastySim prestige +1800 bp",
		"house=%s prestige=%d->%d bp item=0x%s" % [
			String(hs_after["name"]), house_prestige_before, int(hs_after["prestige_bp"]),
			RealmRng.to_hex64(int(d_cor["ledger_item_id"])).substr(0, 10)])

	# G5.3: Hallmarked 925‰ Sterling Chalice & Paten (`HM-GLD-...`) + exact 0 cp conservation!
	var wp_ch := sim.submit_command(0, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "sterling_925", "enamel_color": "emerald_green",
		"kiln_temp_dc": 8150, "workpiece_kind": "sterling_chalice_and_paten", "run_live_matter": false,
	})
	var as_ch := sim.submit_command(0, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": int(wp_ch["workpiece_id"]), "claimed_alloy": "sterling_925", "use_loupe": true,
	})
	var d_ch := sim.submit_command(0, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": int(wp_ch["workpiece_id"]),
		"commission_kind": "sterling_chalice_and_paten", "patron_id": aid,
	})
	var acct := sim.verify_accounting_balance()
	_check(bool(as_ch["ok"]) and bool(d_ch["ok"]) and String(d_ch["hallmark_code"]).begins_with("HM-GLD-") \
			and int(d_ch["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT and bool(d_ch["item_promoted"]) \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.3: Hallmarked 925‰ Sterling Chalice & Paten promoted to $i64 ItemLedger with 0 cp drift",
		"hallmark=%s net=%d cp drift=%d cp" % [String(d_ch["hallmark_code"]), int(d_ch["net_payout_cp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g5_commissions",
		int(d_rel["net_payout_cp"]),
		int(d_cor["net_payout_cp"]),
		int(d_ch["net_payout_cp"]),
		int(cat_after["wonder_prestige_bp"]),
		int(hs_after["prestige_bp"]),
	])


# ==============================================================================
# Gate G6 (4 Gates): $i64 ItemModel, Format-3 .rlmsav, 2P Co-op & Static Hygiene
# ==============================================================================

func _gate_g6_ledger_save_roundtrip_2p_coop_and_hygiene() -> void:
	print("\n[Gate G6] $i64 ItemLedger, SaveGame Format-3 .rlmsav Round-Trip, 2P Co-op Isolation & Static Hygiene")
	var start_tick := 1440 * 20 + 600
	var session := GameSession.new(WORLD_SEED + 43, "world-goldsmith-coop", true)
	var s0 := session.join_slot(92001, 6101, 0)
	var s1 := session.join_slot(92002, 6102, 1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 119, start_tick)
	ledger.join_player(0, 92001, "Goldsmith Beatriz", "Crownhaven", "imperial", 5000)
	ledger.join_player(1, 92002, "Goldsmith Henrik", "Aurelia", "hearthfolk", 5000)

	var sim := GoldsmithLapidarySim.new(WORLD_SEED + 43, start_tick, 119)
	sim.attach_subsystems(session.notice_feed, ledger)
	sim.join_slot(0, 92001, "Goldsmith Beatriz", 5000, "imperial", "Crownhaven")
	sim.join_slot(1, 92002, "Goldsmith Henrik", 5000, "hearthfolk", "Aurelia")
	var wid := sim.list_workshop_ids()[0]

	var dispatched: Array[Dictionary] = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatched.append(sim.execute_command(cmd, {"run_live_matter": false}))

	# Slot 0 executes full pipeline via GameSession.bus (CommandBus + PlayerSlots)!
	var c0a := GameCommand.make(92001, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "oriental_ruby", "cut_style": "rose_faceted", "use_loupe": true,
	}, s0, 1)
	var rej0a := session.bus.submit(c0a)
	var fl0 := session.bus.flush()
	var s0_gem_id := int(dispatched[0]["gem_id"])

	var c0b := GameCommand.make(92001, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "gold_22k", "enamel_color": "cobalt_blue",
		"kiln_temp_dc": 8100, "gem_id": s0_gem_id, "workpiece_kind": "cloisonne_reliquary_shrine",
	}, s0, 2)
	session.bus.submit(c0b)
	session.bus.flush()
	var s0_wp_id := int(dispatched[1]["workpiece_id"])

	var c0c := GameCommand.make(92001, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": s0_wp_id, "claimed_alloy": "gold_22k", "use_loupe": true,
	}, s0, 3)
	var c0d := GameCommand.make(92001, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": s0_wp_id, "commission_kind": "cloisonne_reliquary_shrine", "patron_id": 0,
	}, s0, 4)
	session.bus.submit(c0c)
	session.bus.submit(c0d)
	session.bus.flush()
	var s0_ledger_iid := int(dispatched[3]["ledger_item_id"])

	# Snapshot Slot 0 BEFORE Slot 1 acts and attempts actor spoofing + cross-slot workpiece tampering!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	var spoof_cmd := GameCommand.make(92001, &"goldsmith_cut_gemstone", {
		"workshop_id": wid, "gem_species": "bohemian_garnet", "cut_style": "cabochon", "use_loupe": false,
	}, s1, 1)
	var spoof_err := session.bus.submit(spoof_cmd)  # CommandBus MUST reject slot 1 impersonating actor 92001!

	var c1_tamper := GameCommand.make(92002, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": s0_wp_id, "claimed_alloy": "gold_22k", "use_loupe": true,
	}, s1, 1)
	var c1_own_fire := GameCommand.make(92002, &"goldsmith_fire_cloisonne_enamel", {
		"workshop_id": wid, "metal_alloy": "sterling_925", "enamel_color": "emerald_green",
		"kiln_temp_dc": 8150, "workpiece_kind": "sterling_chalice_and_paten",
	}, s1, 2)
	session.bus.submit(c1_tamper)
	session.bus.submit(c1_own_fire)
	session.bus.flush()
	var tamper_res: Dictionary = dispatched[4]
	var s1_wp_id := int(dispatched[5]["workpiece_id"])

	session.bus.submit(GameCommand.make(92002, &"goldsmith_assay_touchstone", {
		"workshop_id": wid, "workpiece_id": s1_wp_id, "claimed_alloy": "sterling_925", "use_loupe": true,
	}, s1, 3))
	session.bus.submit(GameCommand.make(92002, &"goldsmith_deliver_royal_commission", {
		"workshop_id": wid, "workpiece_id": s1_wp_id, "commission_kind": "sterling_chalice_and_paten", "patron_id": 0,
	}, s1, 4))
	session.bus.flush()
	var s1_ledger_iid := int(dispatched[7]["ledger_item_id"])

	var s0_hash_after := sim.slot_hash(0)
	var s0_coin_after := int(sim.get_slot_state(0)["coin_cp"])
	var acct := sim.verify_accounting_balance()

	# G6.1: ItemModel $i64 exact hash round-trip & 0 cp accounting conservation!
	var it0: ItemModel = ledger.get_item(0, s0_ledger_iid)
	var it0_rt_res := ItemModel.from_dict(it0.to_save_dict()) if it0 != null else {"ok": false}
	var it0_rt: ItemModel = it0_rt_res.get("item", null)
	_check(it0 != null and it0.promoted and s0_ledger_iid > RealmRng.MAX_JSON_SAFE_INT \
			and bool(it0_rt_res["ok"]) and it0_rt != null and it0_rt.item_hash() == it0.item_hash() \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G6.1: Promoted $i64 ItemLedger/ItemModel exact hash round-trip & 0 cp conservation",
		"item=0x%s drift=%d cp treasury=%d cp" % [
			RealmRng.to_hex64(s0_ledger_iid).substr(0, 10), int(acct["drift_cp"]), int(acct["guild_treasury_cp"])])

	# G6.2: Lossless export/import_state_dict & SaveGame Format-3 .rlmsav round-trip + bad-magic/CRC rejection!
	var orig_hash := sim.state_hash()
	var sim_dict_rt := GoldsmithLapidarySim.new()
	var imp_r := sim_dict_rt.import_state_dict(sim.export_state_dict())

	var env_res := sim.pack_format3_envelope(ledger, "goldsmith_test_save")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, maxi(0, env_bytes.size() - i64_needle.size())):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 43, 119, start_tick)
	var unp := GoldsmithLapidarySim.unpack_format3_envelope(env_bytes, restored_ledger)
	var sim_f3: GoldsmithLapidarySim = unp.get("sim", null)
	var it0_f3: ItemModel = restored_ledger.get_item(0, s0_ledger_iid)
	var it1_f3: ItemModel = restored_ledger.get_item(1, s1_ledger_iid)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := GoldsmithLapidarySim.unpack_format3_envelope(bad_magic)
	var r_bc := GoldsmithLapidarySim.unpack_format3_envelope(bad_crc)

	_check(bool(imp_r["ok"]) and sim_dict_rt.state_hash() == orig_hash \
			and bool(env_res["ok"]) and bool(unp["ok"]) and sim_f3 != null \
			and sim_f3.state_hash() == orig_hash and found_i64 \
			and it0_f3 != null and it0_f3.item_id == s0_ledger_iid \
			and it1_f3 != null and it1_f3.item_id == s1_ledger_iid \
			and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: export/import_state_dict & SaveGame Format-3 .rlmsav round-trip bit-identical ($i64 + corrupt magic/CRC rejected)",
		"hash=%s bytes=%d $i64=%s" % [orig_hash.substr(0, 12), env_bytes.size(), str(found_i64)])

	# G6.3: Strict 2P Co-op GameSession + CommandBus + PlayerSlots isolation (0 cross-slot leakage!)
	_check(s0 == 0 and s1 == 1 and rej0a == "" and fl0 == 1 \
			and spoof_err != "" and (not bool(tamper_res["ok"])) and String(tamper_res["error"]) == "workpiece_not_owned" \
			and s0_hash_before == s0_hash_after and s0_coin_before == s0_coin_after \
			and ledger.get_item(0, s1_ledger_iid) == null and ledger.get_item(1, s0_ledger_iid) == null,
		"G6.3: Strict 2P Co-op GameSession/CommandBus/PlayerSlots isolation (0 cross-slot leakage, spoof & tamper rejected)",
		"spoof_err=%s tamper_err=%s s0_hash_invariant=%s" % [spoof_err, String(tamper_res["error"]), str(s0_hash_before == s0_hash_after)])

	# G6.4: Static Hygiene Scan across ALL scripts under game/crafting/goldsmiths/**!
	var files := _list_gd_files("res://crafting/goldsmiths")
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
