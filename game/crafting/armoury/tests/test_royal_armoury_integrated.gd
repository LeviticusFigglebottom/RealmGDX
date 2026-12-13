extends SceneTree
## Integrated Headless 26-Gate Verification Suite for Royal Armourers, Proof-Tested
## Tournament Plate, Water-Powered Trip-Hammers, Acid-Etched Gilding & Ballistic Proving
## natively inside `game/crafting/armoury/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/armoury/tests/test_royal_armoury_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8383838383838383  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX ROYAL ARMOURERS, WATER TRIP-HAMMERS, QUENCH METALLURGY & BALLISTIC PROVING GATE SUITE ===")

	RoyalArmourySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_mining_billet_and_hydropower_trip_hammer()
	_gate_g3_mattersim_austenitizing_oil_vs_water_quench()
	_gate_g4_m9_ballistic_proof_gilding_heraldry_and_hallmark()
	_gate_g5_strict_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ROYAL ARMOURY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


func _enroll_journeyman_guild(gsim: CraftGuildSim, ledger: ItemLedger, slot: int, slug: String) -> int:
	var gid := gsim.get_guild_id_by_slug(slug)
	gsim.submit_command(slot, &"guild_enroll_apprentice", {"guild_id": gid}, ledger)
	var tasks: Array = gsim.get_guild(gid).get("tasks", [])
	for ti in range(mini(3, tasks.size())):
		gsim.submit_command(slot, &"guild_complete_task", {"guild_id": gid, "task_id": String(tasks[ti])}, ledger)
	return gid


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Armoury CommandOps & 4 Armoury/Proving Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalArmourySim.ARMOURY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"armoury_heat_treat_quench", {"piece_id": 1})
	_check(cmds_ok and RoyalArmourySim.ARMOURY_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Royal Armoury CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [RoyalArmourySim.ARMOURY_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in RoyalArmouryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = RoyalArmouryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := RoyalArmouryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], RoyalArmouryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := RoyalArmouryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Deterministic repeatability check -> bit-identical hash
		var p_a := RoyalArmouryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], RoyalArmouryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := RoyalArmouryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], RoyalArmouryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := RoyalArmouryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 armoury & ballistic proving builds verified — shared palette < 255 & matte non-swaying cloth + live Heraldry (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying heraldic cloth MUST be caught!
	var nc_p := RoyalArmouryVoxelBuilder.plan_for({"assembly_id": &"gothic_plate_etching_and_gilding_bench", "seed": 8399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], RoyalArmouryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := RoyalArmouryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"castle_ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 112, nc_o.y + 66, nc_o.z + 94, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"velvet_crimson"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var cloth_neg := RoyalArmouryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying velvet_crimson cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Arsenals + Live MiningFoundrySim Billets + HydropowerMillsSim Trip-Hammer

func _gate_g2_chronicle_mining_billet_and_hydropower_trip_hammer() -> void:
	print("\n[Gate G2] Live Chronicle Royal Arsenals + MiningFoundrySim Crucible Billets + HydropowerMillsSim Water Trip-Hammer (+3000 bp)")
	var ch := _make_live_chronicle(127)
	var sim := RoyalArmourySim.new(WORLD_SEED, 2880, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var bind_r := sim.bind_chronicle(ch)

	var rot_all_ok := not sim.arsenals.is_empty()
	for ars: Dictionary in sim.arsenals:
		var hv := HeraldryGenerator.validate_arms(ars["patron_arms"])
		if not (bool(hv.get("valid", false)) and bool(hv.get("rule_of_tincture_ok", false))):
			rot_all_ok = false

	_check(bool(bind_r["ok"]) and sim.arsenals.size() >= 3 and String(bind_r["chronicle_state_hash"]) != "" and rot_all_ok,
		"G2.1: Live C++ Chronicle bound into Royal Arsenal seats with 100%% Rule-of-Tincture HeraldryGenerator patron arms",
		"arsenals=%d first=%s (%s)" % [sim.arsenals.size(), String(sim.arsenals[0]["arsenal_name"]), String(sim.arsenals[0]["armoury_school"])])

	var ledger := ItemLedger.new(null, WORLD_SEED, 116, 2880)
	ledger.join_player(0, 81001, "Master Armourer Lorenzo", "Ironhold", "forgefolk", 6000)
	sim.join_slot(0, 81001, "Master Armourer Lorenzo", 6000, "forgefolk")

	# Live MiningFoundrySim: stake hematite claim, shore, excavate, stamp & smelt real Crucible-Steel Billet!
	var msim := MiningFoundrySim.new(WORLD_SEED + 7, 2880, 116)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 81001, "Master Armourer Lorenzo", 4000, "forgefolk")
	var stk := msim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "hematite_iron",
	}, ledger)
	var cid := int(stk["claim_id"])
	msim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": cid, "oak_props": 6, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true,
	}, ledger)
	msim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid, "tons_requested": 10}, ledger)
	msim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid, "ore_type": "hematite_iron", "raw_tons": 8}, ledger)
	var smelt_r := msim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid, "product_kind": "crucible_steel_billet", "ore_units": 6, "charcoal_units": 6, "limestone_flux": 3,
	}, ledger)
	var bullion_id := int(smelt_r.get("bullion_id", 0))

	# Live HydropowerMillsSim: construct Overshot Stone Waterwheel powering our Trip-Hammer!
	var hsim := HydropowerMillsSim.new(WORLD_SEED + 11, 2880, 116)
	hsim.bind_chronicle(ch)
	hsim.join_slot(0, 81001, "Master Armourer Lorenzo", 4000, "forgefolk")
	var fac_r := hsim.submit_command(0, &"mills_construct_facility", {
		"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 2,
	}, ledger)
	var mill_fid := int(fac_r["facility_id"])

	var w_spring := WeatherClimateSim.new(8301, "temperate_meadow", 720, true)
	w_spring.set_weather_override("clear", "Spring", 15, 160, 80, 1500, 10000, 60, 0)

	# Forge Fluted Gothic Steel Plate using BOTH live MiningFoundrySim Crucible Billet + live HydropowerMillsSim Trip-Hammer!
	var f_trip := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0,
		"armour_tier": "fluted_gothic_steel",
		"billet_grade": "crucible_steel",
		"use_trip_hammer": true,
		"mill_facility_id": mill_fid,
	}, {"ledger": ledger, "mining_sim": msim, "mills_sim": hsim, "weather_sim": w_spring})

	# Forge hand-hammered comparison plate (no trip-hammer, market billet since own bullion already consumed!)
	var f_hand := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0,
		"armour_tier": "fluted_gothic_steel",
		"billet_grade": "crucible_steel",
		"use_trip_hammer": false,
	}, {"ledger": ledger, "mining_sim": msim})

	var acct_g2 := sim.verify_accounting_balance()
	_check(bool(smelt_r["ok"]) and bool(f_trip["ok"]) and String(f_trip["billet_source"]) == "mining_foundry_sim" \
			and int(f_trip["billet_bullion_id"]) == bullion_id \
			and String(f_hand["billet_source"]) == "market_stock" \
			and int(f_trip["cost_cp"]) < int(f_hand["cost_cp"]),
		"G2.2: Live MiningFoundrySim Crucible-Steel Billet consumed directly into RoyalArmourySim (no double-spend, billet surcharge saved)",
		"bullion=0x%s trip_cost=%d cp < market_cost=%d cp" % [
			RealmRng.to_hex64(bullion_id).substr(0, 10), int(f_trip["cost_cp"]), int(f_hand["cost_cp"])])

	_check(bool(f_trip["trip_hammer_active"]) and String(f_trip["mill_source"]) == "hydropower_mills_sim" \
			and int(f_trip["forging_speed_bp"]) == 13000 and int(f_hand["forging_speed_bp"]) == 10000 \
			and int(f_trip["grain_uniformity_bp"]) - int(f_hand["grain_uniformity_bp"]) == 3000 \
			and int(f_trip["forge_ticks"]) < int(f_hand["forge_ticks"]) \
			and bool(acct_g2["ok"]) and int(acct_g2["drift_cp"]) == 0,
		"G2.3: Live HydropowerMillsSim Water-Driven Trip-Hammer grants exact +3000 bp forging speed & +3000 bp grain uniformity (0 cp drift)",
		"speed=%d vs %d bp | grain=%d vs %d bp | torque=%d Nm_bp | drift=%d cp" % [
			int(f_trip["forging_speed_bp"]), int(f_hand["forging_speed_bp"]),
			int(f_trip["grain_uniformity_bp"]), int(f_hand["grain_uniformity_bp"]),
			int(f_trip["mill_torque_nm_bp"]), int(acct_g2["drift_cp"])])

	# Negative Control: Summer Drought stalls unbuffered HydropowerMillsSim wheel -> trip_hammer_stalled hand fallback!
	var w_drought := WeatherClimateSim.new(8302, "temperate_meadow", 720, true)
	w_drought.set_weather_override("heatwave", "Summer", 36, 360, 40, 0, 10000, 18, 0)
	var f_stall := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0,
		"armour_tier": "munitions_iron",
		"billet_grade": "bloom_iron",
		"use_trip_hammer": true,
		"mill_facility_id": mill_fid,
	}, {"ledger": ledger, "mills_sim": hsim, "weather_sim": w_drought})
	_check(bool(f_stall["ok"]) and (not bool(f_stall["trip_hammer_active"])) and bool(f_stall["trip_hammer_stalled"]) \
			and int(f_stall["forging_speed_bp"]) == 10000,
		"G2.4 NegControl: Summer Drought stalls unbuffered HydropowerMillsSim wheel -> clean trip_hammer_stalled hand fallback",
		"mill_source=%s speed=%d bp" % [String(f_stall["mill_source"]), int(f_stall["forging_speed_bp"])])

	_digest_parts.append([
		"g2_mining_mills",
		RealmRng.to_hex64(int(f_trip["piece_id"])),
		int(f_trip["forging_speed_bp"]),
		int(f_trip["grain_uniformity_bp"]),
		int(f_stall["trip_hammer_stalled"]),
	])


# ===================================================================== Gate G3: Live C++ MatterSim Austenitizing & Oil-vs-Water Quench Metallurgy

func _gate_g3_mattersim_austenitizing_oil_vs_water_quench() -> void:
	print("\n[Gate G3] Live C++ MatterSim Austenitizing (850°C Warm Linseed Oil + 240°C Straw-Temper -> 54 HRC vs 960°C Cold-Water Crack & <700°C Underheated)")
	var ch := _make_live_chronicle(127)
	var sim := RoyalArmourySim.new(WORLD_SEED + 23, 4320, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 116, 4320)
	ledger.join_player(0, 82001, "Master Metallurgist Konrad", "Ironhold", "forgefolk", 6000)
	sim.join_slot(0, 82001, "Master Metallurgist Konrad", 6000, "forgefolk")

	# Forge 3 identical high-carbon Crucible-Steel Gothic plates under the water trip-hammer!
	var f_oil := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "fluted_gothic_steel", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, {"ledger": ledger})
	var f_water := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "fluted_gothic_steel", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, {"ledger": ledger})
	var f_cold := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "fluted_gothic_steel", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, {"ledger": ledger})

	# 1. POSITIVE CONTROL: 850°C Austenitize + Warm Linseed Oil Quench + 240°C Straw-Temper -> exact 54.0 HRC, 0 cracks!
	var q_oil := sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": int(f_oil["piece_id"]),
		"austenitize_temp_dc": 8500,
		"quench_medium": "warm_linseed_oil",
		"temper_temp_dc": 2400,
	}, {"ledger": ledger})
	var mp_oil: Dictionary = q_oil.get("matter_probe", {})
	_check(bool(q_oil["ok"]) and String(q_oil["heat_status"]) == "spring_tempered_sound" \
			and int(q_oil["hrc_bp"]) == 5400 and int(q_oil["toughness_bp"]) >= 9200 \
			and (not bool(q_oil["cracked"])) and bool(mp_oil.get("is_spring_sound", false)) \
			and int(mp_oil.get("steam_cells", 1)) == 0 and int(mp_oil.get("peak_temp_dc", 0)) >= 8400,
		"G3.1: Live C++ MatterSim 850°C Warm Linseed Oil + 240°C Straw-Temper yields exact 54.00 HRC spring-tempered plate (0 cracks, 0 steam shock)",
		"hrc=%d.%02d tough=%d bp peak=%.1f°C steam=%d" % [
			int(q_oil["hrc_bp"]) / 100, int(q_oil["hrc_bp"]) % 100, int(q_oil["toughness_bp"]),
			float(int(mp_oil["peak_temp_dc"])) / 10.0, int(mp_oil["steam_cells"])])

	# 2. NEGATIVE CONTROL #1: 960°C Overheated High-Carbon Steel plunged into Cold Water -> MatterSim steam explosion & quench_crack_ruined!
	var q_water := sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": int(f_water["piece_id"]),
		"austenitize_temp_dc": 9600,
		"quench_medium": "cold_water",
		"temper_temp_dc": 0,
	}, {"ledger": ledger})
	var mp_water: Dictionary = q_water.get("matter_probe", {})
	var acct_g3 := sim.verify_accounting_balance()
	_check((not bool(q_water["ok"])) and String(q_water.get("error", "")) == "quench_crack_ruined" \
			and bool(q_water.get("cracked", false)) and int(mp_water.get("steam_cells", 0)) > 0 \
			and int(mp_water.get("thermal_shock_delta_dc", 0)) >= 5000 \
			and int(q_water.get("scrap_recovered_cp", 0)) == RoyalArmourySim.ARMOUR_SCRAP_RECOVERY_CP \
			and bool(acct_g3["ok"]) and int(acct_g3["drift_cp"]) == 0,
		"G3.2 NegControl #1 (960°C Cold-Water Plunge): Live C++ MatterSim steam burst & thermal shock -> quench_crack_ruined (+scrap, 0 cp drift)",
		"steam=%d shock=%.1f°C tough=%d bp drift=%d cp" % [
			int(mp_water["steam_cells"]), float(int(mp_water["thermal_shock_delta_dc"])) / 10.0,
			int(q_water["toughness_bp"]), int(acct_g3["drift_cp"])])

	# 3. NEGATIVE CONTROL #2: Underheated Cold Forge (650°C < 700°C) -> underheated_unhardened!
	var q_cold := sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": int(f_cold["piece_id"]),
		"austenitize_temp_dc": 6500,
		"quench_medium": "warm_linseed_oil",
		"temper_temp_dc": 2400,
	}, {"ledger": ledger})
	_check((not bool(q_cold["ok"])) and String(q_cold.get("error", "")) == "underheated_unhardened" \
			and int(q_cold.get("hrc_bp", 9999)) <= 2400 and (not bool(q_cold.get("cracked", true))),
		"G3.3 NegControl #2 (Cold Forge 650°C < 700°C): Fails austenitizing -> underheated_unhardened (<= 24 HRC)",
		"hrc=%d.%02d status=%s" % [int(q_cold["hrc_bp"]) / 100, int(q_cold["hrc_bp"]) % 100, String(q_cold["heat_status"])])

	# 4. Metallurgy & Ballistic Curve Samplers Verification (for Panel 4 Showcase Charts)
	var qt_curve := RoyalArmourySim.sample_quench_temper_curve()
	var bp_curve := RoyalArmourySim.sample_ballistic_proof_curve()
	var hit_240 := false
	for row: Dictionary in qt_curve:
		if int(row["temper_c"]) == 240 and int(row["oil_hrc_bp"]) == 5400 and int(row["oil_toughness_bp"]) >= 9200:
			hit_240 = true
	_check(qt_curve.size() >= 15 and bp_curve.size() >= 9 and hit_240,
		"G3.4: Pure fixed-point Quench-Temper & Ballistic Proof Curve samplers verified (exact 54.0 HRC @ 240°C straw-temper)",
		"qt_pts=%d bp_pts=%d" % [qt_curve.size(), bp_curve.size()])

	_digest_parts.append([
		"g3_mattersim_quench",
		int(q_oil["hrc_bp"]),
		int(mp_oil["steam_cells"]),
		int(mp_water["steam_cells"]),
		int(q_cold["hrc_bp"]),
	])


# ===================================================================== Gate G4: Live M9ArmourMaterials + M9DirectionalCombat 140J Ballistic Proof + Gilding + Heraldry + Hallmark

func _gate_g4_m9_ballistic_proof_gilding_heraldry_and_hallmark() -> void:
	print("\n[Gate G4] Live M9ArmourMaterials & M9DirectionalCombat 140J Windlass Crossbow Proving + Fire-Gilt Heraldry + $i64 ItemLedger & CraftGuildSim Hallmark")
	var ch := _make_live_chronicle(127)
	var sim := RoyalArmourySim.new(WORLD_SEED + 41, 5760, 117)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var gsim := CraftGuildSim.new(WORLD_SEED + 41, 5760, 117)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)

	var am := M9ArmourMaterials.new()
	var csim := M9DirectionalCombat.new(8341)

	var ledger := ItemLedger.new(null, WORLD_SEED + 41, 117, 5760)
	ledger.join_player(0, 83001, "Royal Master Armourer Sigismund", "Ironhold", "forgefolk", 6000)
	sim.join_slot(0, 83001, "Royal Master Armourer Sigismund", 6000, "forgefolk")
	gsim.join_slot(0, 83001, "Royal Master Armourer Sigismund", 1500, "forgefolk")
	var smiths_gid := _enroll_journeyman_guild(gsim, ledger, 0, "smiths")

	var ctx := {"ledger": ledger, "armour_sys": am, "combat_sim": csim, "guild_sim": gsim}

	# 1. POSITIVE CONTROL: Royal Fire-Gilt Gothic Garniture forged from Crucible Steel under Trip-Hammer, 850°C Oil + 240°C Straw -> 140 J Arbalest Proof!
	var f_royal := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "royal_gilt_garniture", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, ctx)
	var royal_pid := int(f_royal["piece_id"])
	sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": royal_pid, "austenitize_temp_dc": 8500, "quench_medium": "warm_linseed_oil", "temper_temp_dc": 2400,
	}, ctx)
	var pr_pass := sim.submit_command(0, &"armoury_ballistic_proof_test", {
		"piece_id": royal_pid, "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)

	_check(bool(pr_pass["ok"]) and String(pr_pass["status"]) == "proof_mark_stamped" \
			and int(pr_pass["stopping_energy_j_bp"]) >= 14000 \
			and int(pr_pass["proof_value_bonus_bp"]) == RoyalArmourySim.PROOF_MARK_VALUE_BONUS_BP \
			and int(pr_pass["pierce_mitigation_upgrade_bp"]) == RoyalArmourySim.PROOF_MARK_PIERCE_UPGRADE_BP \
			and int(pr_pass["upgraded_pierce_bp"]) > int(pr_pass["m9_pierce_red_bp"]) \
			and bool(pr_pass.get("m9_equip_ok", false)) \
			and bool((pr_pass.get("m9_combat_check", {}) as Dictionary).get("ok", false)) \
			and String(pr_pass["proof_mark_code"]).begins_with("PM-DC-"),
		"G4.1: Live M9ArmourMaterials + M9DirectionalCombat 140J Arbalest Proof -> proof_mark_stamped (+2200 bp value, +1800 bp pierce upgrade!)",
		"stamp=%s stop=%d.%02dJ dent=%d.%dmm pierce=%d->%d bp" % [
			String(pr_pass["proof_mark_code"]), int(pr_pass["stopping_energy_j_bp"]) / 100, int(pr_pass["stopping_energy_j_bp"]) % 100,
			int(pr_pass["proof_dent_mm_d"]) / 10, int(pr_pass["proof_dent_mm_d"]) % 10,
			int(pr_pass["m9_pierce_red_bp"]), int(pr_pass["upgraded_pierce_bp"])])

	# 2. NEGATIVE CONTROL: Cheap Bog-Iron Munitions Breastplate shot with 140J Arbalest -> failed_proof_punctured + Guild Fraud Fine & Blocked from Etching/Delivery!
	var f_bog := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "munitions_iron", "billet_grade": "bog_iron", "use_trip_hammer": false,
	}, ctx)
	var bog_pid := int(f_bog["piece_id"])
	var pr_fail := sim.submit_command(0, &"armoury_ballistic_proof_test", {
		"piece_id": bog_pid, "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)
	var nc_gild := sim.submit_command(0, &"armoury_etch_gild_and_heraldry", {
		"piece_id": bog_pid, "acid_etch": true, "fire_gild": true, "blued_channels": true, "forge_poleaxe_companion": false,
	}, ctx)
	var nc_deliv := sim.submit_command(0, &"armoury_deliver_royal_contract", {
		"piece_id": bog_pid, "submit_guild_hallmark": false, "guild_id": 0,
	}, ctx)
	_check((not bool(pr_fail["ok"])) and String(pr_fail.get("error", "")) == "failed_proof_punctured" \
			and int(pr_fail["stopping_energy_j_bp"]) < 14000 and int(pr_fail["guild_fine_cp"]) == RoyalArmourySim.GUILD_PROOF_FRAUD_FINE_CP \
			and (not bool(nc_gild["ok"])) and String(nc_gild["error"]) == "piece_not_proof_certified" \
			and (not bool(nc_deliv["ok"])) and String(nc_deliv["error"]) == "piece_not_proof_certified",
		"G4.2 NegControl: Bog-iron plate punctured cleanly by 140J bodkin -> failed_proof_punctured, -95 cp Guild fine & rejected by Royal Arsenal",
		"stop=%d.%02dJ < 140J fine=%d cp gild_err=%s" % [
			int(pr_fail["stopping_energy_j_bp"]) / 100, int(pr_fail["stopping_energy_j_bp"]) % 100,
			int(pr_fail["guild_fine_cp"]), String(nc_gild["error"])])

	# 3. Acid-Etched Fire-Gilding, Blued Channels, Live Heraldry & Promoted $i64 ItemLedger Tournament Harness + Companion Pattern-Welded Poleaxe!
	var eg_r := sim.submit_command(0, &"armoury_etch_gild_and_heraldry", {
		"piece_id": royal_pid,
		"acid_etch": true,
		"fire_gild": true,
		"blued_channels": true,
		"forge_poleaxe_companion": true,
	}, ctx)
	var lid := int(eg_r.get("ledger_item_id", 0))
	var pa_lid := int(eg_r.get("poleaxe_ledger_item_id", 0))
	var h_item: ItemModel = ledger.get_item(0, lid)
	var pa_item: ItemModel = ledger.get_item(0, pa_lid)

	_check(bool(eg_r["ok"]) and bool(eg_r["heraldry_rot_valid"]) and String(eg_r["heraldry_blazon"]) != "" \
			and lid > RealmRng.MAX_JSON_SAFE_INT and pa_lid > RealmRng.MAX_JSON_SAFE_INT \
			and h_item != null and h_item.promoted and pa_item != null and pa_item.promoted \
			and bool((eg_r.get("poleaxe_combat", {}) as Dictionary).get("ok", false)),
		"G4.3: Fire-Gilt & Blued Tournament Garniture + Pattern-Welded Poleaxe promoted as $i64 ItemLedger relics with live HeraldryGenerator Patron Arms",
		"harness=0x%s poleaxe=0x%s blazon=%s" % [
			RealmRng.to_hex64(lid).substr(0, 10), RealmRng.to_hex64(pa_lid).substr(0, 10), String(eg_r["heraldry_blazon"])])

	# 4. Royal Arsenal Contract Delivery + Live CraftGuildSim ("smiths") $i64 Masterwork Hallmark + NoticeFeed Gazette!
	var del_r := sim.submit_command(0, &"armoury_deliver_royal_contract", {
		"piece_id": royal_pid, "submit_guild_hallmark": true, "guild_id": smiths_gid,
	}, ctx)
	var hm_res: Dictionary = del_r.get("hallmark_result", {})
	var toasts := nf.get_toasts(0)
	var acct_g4 := sim.verify_accounting_balance()

	_check(bool(del_r["ok"]) and bool(del_r["hallmark_ok"]) \
			and int(hm_res.get("hallmark_id", 0)) > RealmRng.MAX_JSON_SAFE_INT \
			and ("guild_hallmarked" in h_item.quirks) \
			and gsim.get_rank(0, smiths_gid) == CraftGuildSim.RANK_MASTER \
			and int(del_r["net_contract_cp"]) > 1200 and toasts.size() >= 1 \
			and bool(acct_g4["ok"]) and int(acct_g4["drift_cp"]) == 0,
		"G4.4: Royal Arsenal contract delivered + CraftGuildSim ('smiths') $i64 Hallmark stamped + NoticeFeed Royal Commission gazette (0 cp drift)",
		"stamp=%s net=%d cp rank=MASTER drift=%d cp" % [
			String(hm_res.get("hallmark_stamp", "")), int(del_r["net_contract_cp"]), int(acct_g4["drift_cp"])])

	_digest_parts.append([
		"g4_proof_gild_hallmark",
		String(pr_pass["proof_mark_code"]),
		RealmRng.to_hex64(lid),
		RealmRng.to_hex64(pa_lid),
		String(hm_res.get("hallmark_stamp", "")),
		int(del_r["net_contract_cp"]),
	])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation (Master Royal Armourer vs Shoddy Munitions Pedlar)

func _gate_g5_strict_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Royal Armourer vs Slot 1 Shoddy Munitions Pedlar — ZERO Bleed)")
	var ch := _make_live_chronicle(127)
	var sim := RoyalArmourySim.new(WORLD_SEED + 59, 7200, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var am := M9ArmourMaterials.new()
	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 118, 7200)
	ledger.join_player(0, 84001, "Master Royal Armourer Aldric", "Ironhold", "forgefolk", 6000)
	ledger.join_player(1, 84002, "Shoddy Munitions Pedlar Grubb", "Ironhold", "hearthfolk", 6000)
	sim.join_slot(0, 84001, "Master Royal Armourer Aldric", 6000, "forgefolk")
	sim.join_slot(1, 84002, "Shoddy Munitions Pedlar Grubb", 6000, "hearthfolk")
	var ctx := {"ledger": ledger, "armour_sys": am}

	# Slot 0: Forges trip-hammered oil-quenched 54 HRC Gothic steel -> passes 140J proof -> gilds -> delivers Royal Garniture!
	var s0_f := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "royal_gilt_garniture", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, ctx)
	var s0_pid := int(s0_f["piece_id"])
	var s0_q := sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": s0_pid, "austenitize_temp_dc": 8500, "quench_medium": "warm_linseed_oil", "temper_temp_dc": 2400,
	}, ctx)
	var s0_p := sim.submit_command(0, &"armoury_ballistic_proof_test", {
		"piece_id": s0_pid, "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)
	var s0_g := sim.submit_command(0, &"armoury_etch_gild_and_heraldry", {
		"piece_id": s0_pid, "acid_etch": true, "fire_gild": true, "blued_channels": true, "forge_poleaxe_companion": true,
	}, ctx)
	var s0_d := sim.submit_command(0, &"armoury_deliver_royal_contract", {
		"piece_id": s0_pid, "submit_guild_hallmark": false, "guild_id": 0,
	}, ctx)
	var s0_snap_before := sim.get_slot_state(0)

	# Slot 1: Shoddy Munitions Pedlar ruins overheated steel in cold water (quench_crack_ruined) & fails 140J proof with bog-iron (failed_proof_punctured + fine)!
	var s1_f1 := sim.submit_command(1, &"armoury_forge_billet_plate", {
		"arsenal_index": 1, "armour_tier": "fluted_gothic_steel", "billet_grade": "crucible_steel", "use_trip_hammer": false,
	}, ctx)
	var s1_q1 := sim.submit_command(1, &"armoury_heat_treat_quench", {
		"piece_id": int(s1_f1["piece_id"]), "austenitize_temp_dc": 9600, "quench_medium": "cold_water", "temper_temp_dc": 0,
	}, ctx)
	var s1_f2 := sim.submit_command(1, &"armoury_forge_billet_plate", {
		"arsenal_index": 1, "armour_tier": "munitions_iron", "billet_grade": "bog_iron", "use_trip_hammer": false,
	}, ctx)
	var s1_p2 := sim.submit_command(1, &"armoury_ballistic_proof_test", {
		"piece_id": int(s1_f2["piece_id"]), "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)

	var s0_snap_after := sim.get_slot_state(0)
	var s1_snap := sim.get_slot_state(1)
	var acct := sim.verify_accounting_balance()

	_check(bool(s0_q["ok"]) and bool(s0_p["ok"]) and bool(s0_g["ok"]) and bool(s0_d["ok"]) \
			and (not bool(s1_q1["ok"])) and String(s1_q1["error"]) == "quench_crack_ruined" \
			and (not bool(s1_p2["ok"])) and String(s1_p2["error"]) == "failed_proof_punctured" \
			and int(s1_snap["quench_cracks_count"]) == 1 and int(s1_snap["proof_failed_count"]) == 1 and int(s1_snap["fines_paid_cp"]) > 0 \
			and int(s0_snap_after["quench_cracks_count"]) == 0 and int(s0_snap_after["proof_failed_count"]) == 0 \
			and int(s0_snap_after["fines_paid_cp"]) == 0 and int(s0_snap_after["coin_cp"]) == int(s0_snap_before["coin_cp"]) \
			and int(s0_snap_after["royal_prestige"]) == int(s0_snap_before["royal_prestige"]) \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.1: Strict 2P Co-op Isolation — Slot 1 quench-crack + punctured bog-iron fines cause ZERO bleed into Slot 0 (0 cp drift)",
		"s0_cracks=%d s0_fails=%d s0_fines=%d | s1_cracks=%d s1_fails=%d s1_fines=%d drift=%d cp" % [
			int(s0_snap_after["quench_cracks_count"]), int(s0_snap_after["proof_failed_count"]), int(s0_snap_after["fines_paid_cp"]),
			int(s1_snap["quench_cracks_count"]), int(s1_snap["proof_failed_count"]), int(s1_snap["fines_paid_cp"]), int(acct["drift_cp"])])

	# Negative Control: Cross-slot tampering strictly rejected!
	var nc_q := sim.submit_command(1, &"armoury_heat_treat_quench", {
		"piece_id": s0_pid, "austenitize_temp_dc": 9600, "quench_medium": "cold_water", "temper_temp_dc": 0,
	}, ctx)
	var nc_p := sim.submit_command(1, &"armoury_ballistic_proof_test", {
		"piece_id": s0_pid, "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)
	_check(String(nc_q.get("error", "")) == "piece_not_owned" and String(nc_p.get("error", "")) == "piece_not_owned",
		"G5.2 NegControl: Cross-slot quench & proof tampering strictly rejected (piece_not_owned)",
		"q_err=%s p_err=%s" % [String(nc_q["error"]), String(nc_p["error"])])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash().substr(0, 16), int(acct["guild_treasury_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (ECON + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var sim := RoyalArmourySim.new(WORLD_SEED + 83, 8640, 119)
	sim.bind_chronicle(ch)

	var am := M9ArmourMaterials.new()
	var ledger := ItemLedger.new(null, WORLD_SEED + 83, 119, 8640)
	ledger.join_player(0, 85001, "Grand Armourer Otto", "Ironhold", "forgefolk", 6000)
	ledger.join_player(1, 85002, "Journeyman Ulf", "Ironhold", "hearthfolk", 4000)
	sim.join_slot(0, 85001, "Grand Armourer Otto", 6000, "forgefolk")
	sim.join_slot(1, 85002, "Journeyman Ulf", 4000, "hearthfolk")
	var ctx := {"ledger": ledger, "armour_sys": am}

	var f_r := sim.submit_command(0, &"armoury_forge_billet_plate", {
		"arsenal_index": 0, "armour_tier": "royal_gilt_garniture", "billet_grade": "crucible_steel", "use_trip_hammer": true,
	}, ctx)
	var pid := int(f_r["piece_id"])
	sim.submit_command(0, &"armoury_heat_treat_quench", {
		"piece_id": pid, "austenitize_temp_dc": 8500, "quench_medium": "warm_linseed_oil", "temper_temp_dc": 2400,
	}, ctx)
	sim.submit_command(0, &"armoury_ballistic_proof_test", {
		"piece_id": pid, "proof_tier": "arbalest_140j", "bolt_energy_j_bp": 14000,
	}, ctx)
	var eg_r := sim.submit_command(0, &"armoury_etch_gild_and_heraldry", {
		"piece_id": pid, "acid_etch": true, "fire_gild": true, "blued_channels": true, "forge_poleaxe_companion": true,
	}, ctx)
	sim.submit_command(0, &"armoury_deliver_royal_contract", {
		"piece_id": pid, "submit_guild_hallmark": false, "guild_id": 0,
	}, ctx)

	var h_lid := int(eg_r["ledger_item_id"])
	var pa_lid := int(eg_r["poleaxe_ledger_item_id"])

	# 1. Direct export_state_dict() / import_state_dict() lossless $i64 JSON round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := RoyalArmourySim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 83 \
			and sim_json.pieces.has(pid) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "royal_armoury_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_royal_armoury_test.rlmsav")
	if tmp_path == "realmgdx_royal_armoury_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://royal_armoury_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 83, 119, 8640)
	var unp := RoyalArmourySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: RoyalArmourySim = unp.get("sim", null)
	var h_rt: ItemModel = restored_ledger.get_item(0, h_lid)
	var pa_rt: ItemModel = restored_ledger.get_item(0, pa_lid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := RoyalArmourySim.unpack_format3_envelope(bad_magic)
	var r_bc := RoyalArmourySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and h_rt != null and h_rt.item_id == h_lid and h_rt.promoted \
		and pa_rt != null and pa_rt.item_id == pa_lid and pa_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/armoury/**!
	var files := _list_gd_files("res://crafting/armoury")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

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
			if rx_tdf.search(code_part) != null:
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(h_lid),
		RealmRng.to_hex64(pa_lid),
	])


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
	var z0 := origin.z
	var y0 := origin.y - pad_depth
	var lx := lot.x
	var lz := lot.z
	var ly := lot.y + pad_depth
	var n := lx * ly * lz
	var visited := PackedByteArray()
	visited.resize(n)
	var queue := PackedInt32Array()
	queue.resize(n)
	var qh := 0
	var qt := 0

	var sx := sz.x
	var szz := sz.z
	var total_solid := 0
	var ground_seed := 0
	var gy_rel := ground_y - y0

	for ry in range(ly):
		var wy := y0 + ry
		var wy_base := wy * szz
		var ry_base := ry * lz
		for rz in range(lz):
			var wz := z0 + rz
			var row_w := sx * (wz + wy_base)
			var row_r := lx * (rz + ry_base)
			for rx in range(lx):
				if data[x0 + rx + row_w] != 0:
					total_solid += 1
					if ry <= gy_rel:
						var idx := rx + row_r
						visited[idx] = 1
						queue[qt] = idx
						qt += 1
						ground_seed += 1

	var stride_z := lx
	var stride_y := lx * lz
	while qh < qt:
		var cur := queue[qh]
		qh += 1
		var ry := cur / stride_y
		var rem := cur - ry * stride_y
		var rz := rem / stride_z
		var rx := rem - rz * stride_z
		var wy := y0 + ry
		var wz := z0 + rz
		var wx := x0 + rx

		if rx > 0:
			var ni := cur - 1
			if visited[ni] == 0 and data[(wx - 1) + sx * (wz + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rx + 1 < lx:
			var ni := cur + 1
			if visited[ni] == 0 and data[(wx + 1) + sx * (wz + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rz > 0:
			var ni := cur - stride_z
			if visited[ni] == 0 and data[wx + sx * ((wz - 1) + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if rz + 1 < lz:
			var ni := cur + stride_z
			if visited[ni] == 0 and data[wx + sx * ((wz + 1) + wy * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if ry > 0:
			var ni := cur - stride_y
			if visited[ni] == 0 and data[wx + sx * (wz + (wy - 1) * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1
		if ry + 1 < ly:
			var ni := cur + stride_y
			if visited[ni] == 0 and data[wx + sx * (wz + (wy + 1) * szz)] != 0:
				visited[ni] = 1
				queue[qt] = ni
				qt += 1

	return {"floating": total_solid - qt, "total_solid": total_solid, "grounded": qt, "ground_seed": ground_seed}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var chunks: Array = vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var non_empty := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null and m.get_surface_count() > 0:
			non_empty += 1
	return {"ok": non_empty > 0, "chunks": chunks.size(), "non_empty": non_empty}
