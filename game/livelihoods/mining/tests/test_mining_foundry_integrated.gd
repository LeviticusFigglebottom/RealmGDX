extends SceneTree
## Integrated Headless 26-Gate Verification Suite for Deep Mining, Vein Prospecting,
## Waterwheel Ore Stamping, Blast-Furnace Smelting, Timber Shoring & Subterranean Hazards
## natively inside `game/livelihoods/mining/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/mining/tests/test_mining_foundry_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7373737373737373  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX DEEP MINING, BLAST-FURNACE SMELTING & SUBTERRANEAN HAZARDS GATE SUITE ===")

	MiningFoundrySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_prospecting_silver_rush_and_bust()
	_gate_g3_shoring_cavein_and_weather_flooding()
	_gate_g4_mattersim_firedamp_stamper_and_blast_furnace()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== MINING & FOUNDRY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 109) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Mining Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Mining CommandOps & 4 Mining/Foundry Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in MiningFoundrySim.MINING_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"mining_smelt_bullion", {"claim_id": 1})
	_check(cmds_ok and MiningFoundrySim.MINING_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Mining/Foundry CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [MiningFoundrySim.MINING_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in MiningFoundryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = MiningFoundryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := MiningFoundryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], MiningFoundryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := MiningFoundryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := MiningFoundryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 7100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], MiningFoundryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := MiningFoundryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], MiningFoundryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := MiningFoundryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-28s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 mining/foundry diorama builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := MiningFoundryVoxelBuilder.plan_for({"assembly_id": &"blast_furnace_bloomery_yard", "seed": 7199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], MiningFoundryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := MiningFoundryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"basalt"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 20, nc_o.y + 68, nc_o.z + 90, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"burlap"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.55
	var cloth_neg := MiningFoundryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying burlap cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Prospecting, Silver Rush Boom & Seam Exhaustion Bust

func _gate_g2_chronicle_prospecting_silver_rush_and_bust() -> void:
	print("\n[Gate G2] Live Chronicle Prospecting (7 Ore Types x 3 Strata), $i64 Claims, Silver Rush Boom & Exhausted Bust")
	var ch := _make_live_chronicle(109)
	var sim := MiningFoundrySim.new(WORLD_SEED, 2880, 114)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)

	# Verify mountain, hill & bog geological terrain coverage + all 7 ores x 3 strata surveys!
	var terrains_seen := {}
	for s_v in (b_res.get("settlements", []) as Array):
		terrains_seen[String((s_v as Dictionary)["geology_terrain"])] = true
	var survey_ok_cnt := 0
	for ore_id: String in MiningFoundrySim.ORE_ORDER:
		for st_id: String in MiningFoundrySim.STRATA_ORDER:
			var s_idx := 0 if ore_id in ["hematite_iron", "silver_galena", "meteoric_steel"] else (2 if ore_id == "bog_iron" and sim.settlements.size() >= 3 else (1 if sim.settlements.size() >= 2 else 0))
			var sv := sim.survey_ore_prospect(s_idx, st_id, ore_id)
			if bool(sv["ok"]) and int(sv["purity_bp"]) >= 3500 and int(sv["reserve_tons"]) >= 8:
				survey_ok_cnt += 1

	_check(bool(b_res["ok"]) and sim.settlements.size() >= 3 and terrains_seen.size() == 3 and survey_ok_cnt == 21,
		"G2.1: Live Chronicle bound across mountain/hill/bog regions; all 7 ore types x 3 strata surveyed (21/21)",
		"settlements=%d terrains=%s surveys=%d/21" % [sim.settlements.size(), str(terrains_seen.keys()), survey_ok_cnt])

	# Stake a rich deep_seam silver_galena claim -> sparks Silver Rush Boom + $i64 claim ID + NoticeFeed event.OreStrike!
	sim.join_slot(0, 81001, "Master Prospector Bram", 3000, "forgefolk")
	var pop_before := int(sim.settlements[0]["population"])
	var stk := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0,
		"stratum_id": "deep_seam",
		"ore_type": "silver_galena",
		"claim_name": "Argent Crown Deep Vein",
	})
	var claim_id := int(stk.get("claim_id", 0))
	var deed_id := int(stk.get("deed_id", 0))
	var cl := sim.get_claim(claim_id)
	var pop_after := int(sim.settlements[0]["population"])
	var arrival_q: Array[Dictionary] = nf.pop_arrival_digest(0, int(cl["chronicle_settlement_id"]))
	var has_rush_notice := false
	for item: Dictionary in arrival_q:
		if String(item.get("text", "")).contains("SILVER RUSH"):
			has_rush_notice = true

	_check(bool(stk["ok"]) and claim_id > RealmRng.MAX_JSON_SAFE_INT and deed_id > RealmRng.MAX_JSON_SAFE_INT \
			and bool(stk["silver_rush_triggered"]) and String(cl["rush_stage"]) == "silver_rush_boom" \
			and int(cl["claim_valuation_cp"]) > int(cl["base_valuation_cp"]) \
			and pop_after == pop_before + MiningFoundrySim.SILVER_RUSH_IMMIGRANT_INFLUX \
			and has_rush_notice,
		"G2.2: Rich silver_galena strike mints $i64 Crown Claim & triggers Silver Rush (+180 miners, +65%% valuation, NoticeFeed OreStrike)",
		"claim=0x%s purity=%d bp val=%d->%d cp pop=%d->%d" % [
			RealmRng.to_hex64(claim_id).substr(0, 12), int(cl["purity_bp"]),
			int(cl["base_valuation_cp"]), int(cl["claim_valuation_cp"]), pop_before, pop_after])

	# Shore + equip safety gear & mine the seam down to 0 tons -> transitions to exhausted_bust!
	sim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": claim_id,
		"oak_props": 14,
		"install_pump": true,
		"equip_safety_lantern": true,
		"dig_vent_adit": true,
	})
	var bust_res := sim.submit_command(0, &"mining_excavate_shift", {
		"claim_id": claim_id,
		"tons_requested": 999,
	})
	var cl_bust := sim.get_claim(claim_id)
	_check(bool(bust_res["ok"]) and bool(bust_res["went_bust"]) \
			and int(cl_bust["reserve_tons"]) == 0 and String(cl_bust["status"]) == "exhausted_bust" \
			and (not bool(cl_bust["silver_rush_active"])) and int(cl_bust["claim_valuation_cp"]) < 50,
		"G2.3: Exhausting seam to 0 tons transitions Silver Rush Boom -> exhausted_bust & slashes claim valuation",
		"extracted=%dt rem=%dt status=%s val=%d cp" % [
			int(bust_res["extracted_tons"]), int(cl_bust["reserve_tons"]), String(cl_bust["status"]), int(cl_bust["claim_valuation_cp"])])

	# Negative Control: Extracting on exhausted_bust seam MUST be cleanly rejected!
	var stock_before := int((sim.get_slot_state(0)["raw_ore_stock"] as Dictionary).get("silver_galena", 0))
	var nc_empty := sim.submit_command(0, &"mining_excavate_shift", {
		"claim_id": claim_id,
		"tons_requested": 10,
	})
	var stock_after := int((sim.get_slot_state(0)["raw_ore_stock"] as Dictionary).get("silver_galena", 0))
	_check((not bool(nc_empty["ok"])) and String(nc_empty.get("error", "")) == "seam_exhausted_bust" and stock_after == stock_before,
		"G2.4 NegControl: Extracting on exhausted_bust seam cleanly rejected with seam_exhausted_bust (0 ore added)",
		"err=%s stock=%d" % [String(nc_empty.get("error", "")), stock_after])

	_digest_parts.append(["g2_prospect_rush", RealmRng.to_hex64(claim_id), int(cl["purity_bp"]), int(bust_res["extracted_tons"])])


# ===================================================================== Gate G3: Tunnel Shoring Collapse & Live WeatherClimateSim Flooding

func _gate_g3_shoring_cavein_and_weather_flooding() -> void:
	print("\n[Gate G3] Tunnel Shoring vs Cave-In Collapse & Live WeatherClimateSim Heavy Rain Flooding vs Drainage Pump")
	var ch := _make_live_chronicle(109)
	var sim := MiningFoundrySim.new(WORLD_SEED + 19, 4320, 115)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 82001, "Engineer Aldric", 4000, "forgefolk")

	# 1. Unshored deep excavation -> drops stability <= 3000 -> shaft_collapsed + blocks further digging!
	var stk_a := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0,
		"stratum_id": "deep_seam",
		"ore_type": "hematite_iron",
		"claim_name": "Unshored Pit A",
	})
	var cid_a := int(stk_a["claim_id"])
	# Equip safety lantern + vent adit ONLY (ZERO oak pit-props!) so collapse is purely structural!
	sim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": cid_a,
		"oak_props": 0,
		"install_pump": true,
		"equip_safety_lantern": true,
		"dig_vent_adit": true,
	})
	var shift_col := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_a, "tons_requested": 8})
	var blocked_col := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_a, "tons_requested": 4})
	var toasts_0 := nf.get_toasts(0)
	_check((not bool(shift_col["ok"])) and String(shift_col.get("error", "")) == "shaft_collapsed" \
			and bool(sim.get_claim(cid_a)["shaft_collapsed"]) \
			and (not bool(blocked_col["ok"])) and String(blocked_col.get("error", "")) == "shaft_collapsed" \
			and int(sim.get_slot_state(0)["crew_injuries"]) >= 1 and toasts_0.size() >= 1,
		"G3.1: Unshored deep excavation triggers shaft_collapsed, injures crew, emits rescue alert & blocks further digging",
		"stab=%d bp blocked_err=%s injuries=%d" % [
			int(sim.get_claim(cid_a)["stability_bp"]), String(blocked_col.get("error", "")), int(sim.get_slot_state(0)["crew_injuries"])])

	# 2. Clear & shore with seasoned oak pit-props -> reopens drift & maintains high stability across shifts!
	var shore_ok := sim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": cid_a,
		"oak_props": 12,
		"install_pump": false,
		"equip_safety_lantern": false,
		"dig_vent_adit": false,
	})
	var dig_reopen := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_a, "tons_requested": 8})
	_check(bool(shore_ok["ok"]) and bool(shore_ok["cleared_collapse"]) \
			and (not bool(sim.get_claim(cid_a)["shaft_collapsed"])) \
			and bool(dig_reopen["ok"]) and int(dig_reopen["extracted_tons"]) == 8 \
			and int(dig_reopen["stability_bp"]) >= 7500,
		"G3.2: Seasoned oak pit-props clear collapse (deed.Rescue), restore stability & sustain safe deep extraction",
		"reopened_stab=%d bp extracted=%dt" % [int(dig_reopen["stability_bp"]), int(dig_reopen["extracted_tons"])])

	# 3. Live WeatherClimateSim heavy storm rain floods unpumped deep gallery!
	var wsim := WeatherClimateSim.new(9911, "pine_upland", 720, true)
	wsim.set_weather_override("storm", "Autumn", 15, 280, 210, 60, 9400, 90, 0)

	var stk_b := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0,
		"stratum_id": "deep_seam",
		"ore_type": "hematite_iron",
		"claim_name": "Flood-Prone Gallery B",
	})
	var cid_b := int(stk_b["claim_id"])
	# Shored + safety lit, but NO drainage pump!
	sim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": cid_b,
		"oak_props": 12,
		"install_pump": false,
		"equip_safety_lantern": true,
		"dig_vent_adit": true,
	})
	var wet1 := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_b, "tons_requested": 6}, null, wsim)
	var wet2 := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_b, "tons_requested": 6}, null, wsim)
	var flooded_hit := (not bool(wet1["ok"]) and String(wet1.get("error", "")) == "gallery_flooded") \
		or (not bool(wet2["ok"]) and String(wet2.get("error", "")) == "gallery_flooded")
	var blocked_flood := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_b, "tons_requested": 4}, null, wsim)
	_check(flooded_hit and bool(sim.get_claim(cid_b)["gallery_flooded"]) \
			and (not bool(blocked_flood["ok"])) and String(blocked_flood.get("error", "")) == "gallery_flooded",
		"G3.3: Live WeatherClimateSim heavy storm raises sump >= 7000 bp -> triggers gallery_flooded & blocks excavation",
		"weather=%s sump=%d bp err=%s" % [String(wsim.weather_state), int(sim.get_claim(cid_b)["sump_level_bp"]), String(blocked_flood.get("error", ""))])

	# 4. Install wooden rag-and-chain drainage pump -> drains gallery & keeps sump dry across torrential storms!
	var pump_ok := sim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": cid_b,
		"oak_props": 0,
		"install_pump": true,
		"equip_safety_lantern": false,
		"dig_vent_adit": false,
	})
	var dry_storm_1 := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_b, "tons_requested": 8}, null, wsim)
	var dry_storm_2 := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_b, "tons_requested": 8}, null, wsim)
	_check(bool(pump_ok["ok"]) and bool(pump_ok["drained_flood"]) \
			and bool(dry_storm_1["ok"]) and bool(dry_storm_2["ok"]) \
			and (not bool(sim.get_claim(cid_b)["gallery_flooded"])) \
			and int(sim.get_claim(cid_b)["sump_level_bp"]) < 3000,
		"G3.4: Rag-and-chain drainage pump drains flood & keeps deep gallery dry (< 3000 bp) through heavy storms",
		"sump_after_2_storm_shifts=%d bp" % int(sim.get_claim(cid_b)["sump_level_bp"]))

	_digest_parts.append(["g3_hazards", int(dig_reopen["stability_bp"]), int(sim.get_claim(cid_b)["sump_level_bp"])])


# ===================================================================== Gate G4: Live C++ MatterSim Firedamp & Blast-Furnace Smelting + $i64 ItemLedger Bullion

func _gate_g4_mattersim_firedamp_stamper_and_blast_furnace() -> void:
	print("\n[Gate G4] Live C++ MatterSim Firedamp (>= 800°C) vs Safety Lantern, Stamper +25%% & Blast-Furnace (>= 1100°C) $i64 Bullion")
	var ch := _make_live_chronicle(109)
	var sim := MiningFoundrySim.new(WORLD_SEED + 37, 5760, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 116, 5760)
	ledger.join_player(0, 83001, "Smelter-Master Torin", "Oakhaven", "forgefolk", 4500)
	sim.join_slot(0, 83001, "Smelter-Master Torin", 4500, "forgefolk")

	# 1. Live C++ MatterSim Firedamp Methane Pocket Ignition (>= 800°C flash) vs Safety Lantern + Vent Adit safe pass!
	var mp_blast := MiningFoundrySim.run_firedamp_matter_probe(8400, false, false)
	var mp_safe := MiningFoundrySim.run_firedamp_matter_probe(8400, true, true)
	_check(bool(mp_blast["ok"]) and bool(mp_blast["ignited"]) and int(mp_blast["peak_temp_dc"]) >= 8000 and int(mp_blast["fire_cells"]) > 0 \
			and bool(mp_safe["ok"]) and (not bool(mp_safe["ignited"])) and int(mp_safe["fire_cells"]) == 0 and int(mp_safe["peak_temp_dc"]) < 1200,
		"G4.1: Live C++ MatterSim open torch ignites deep firedamp (>= 800°C flash!) vs Safety Lantern + vent adit safe pass (0 fire)",
		"torch=%.1f°C (fire=%d) vs safety=%.1f°C (fire=%d)" % [
			float(int(mp_blast["peak_temp_dc"])) / 10.0, int(mp_blast["fire_cells"]),
			float(int(mp_safe["peak_temp_dc"])) / 10.0, int(mp_safe["fire_cells"])])

	# 2. Stake Hematite Iron + Silver Galena seams, engineer safely, extract & run Waterwheel Ore Stamper (+2500 bp yield)!
	var stk_fe := sim.submit_command(0, &"mining_prospect_and_stake", {"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "hematite_iron"}, ledger)
	var stk_ag := sim.submit_command(0, &"mining_prospect_and_stake", {"settlement_index": 0, "stratum_id": "deep_seam", "ore_type": "silver_galena"}, ledger)
	var cid_fe := int(stk_fe["claim_id"])
	var cid_ag := int(stk_ag["claim_id"])

	for cid: int in [cid_fe, cid_ag]:
		sim.submit_command(0, &"mining_shore_and_equip", {
			"claim_id": cid, "oak_props": 12, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true,
		}, ledger)
	sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_fe, "tons_requested": 16})
	sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid_ag, "tons_requested": 12})

	var purity_pre_stamp := int(sim.get_claim(cid_fe)["purity_bp"])
	var stp_fe := sim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid_fe, "ore_type": "hematite_iron", "raw_tons": 12})
	var stp_ag := sim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid_ag, "ore_type": "silver_galena", "raw_tons": 8})
	_check(bool(stp_fe["ok"]) and int(stp_fe["stamped_units_produced"]) == 15 \
			and bool(stp_ag["ok"]) and int(stp_ag["stamped_units_produced"]) == 10 \
			and int(stp_fe["claim_purity_bp"]) == purity_pre_stamp + MiningFoundrySim.STAMPER_PURITY_BONUS_BP,
		"G4.2: Waterwheel Ore Stamper Mill boosts refined yield by +2500 bp (12t->15u, 8t->10u) & purity +600 bp",
		"fe=12->%d ag=8->%d purity=%d->%d bp" % [
			int(stp_fe["stamped_units_produced"]), int(stp_ag["stamped_units_produced"]),
			purity_pre_stamp, int(stp_fe["claim_purity_bp"])])

	# 3. Fluxed Blast-Furnace Smelting (live C++ MatterSim >= 1100°C!) -> promoted $i64 ItemLedger Crucible-Steel Billet & Stamped Silver Ingot!
	var sm_steel := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid_fe,
		"product_kind": "crucible_steel_billet",
		"ore_units": 6,
		"charcoal_units": 6,
		"limestone_flux": 3,
	}, ledger)
	var sm_silver := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid_ag,
		"product_kind": "crown_silver_ingot",
		"ore_units": 4,
		"charcoal_units": 6,
		"limestone_flux": 3,
	}, ledger)

	var steel_iid := int(sm_steel.get("ledger_item_id", 0))
	var silver_iid := int(sm_silver.get("ledger_item_id", 0))
	var steel_item: ItemModel = ledger.get_item(0, steel_iid)
	var silver_item: ItemModel = ledger.get_item(0, silver_iid)
	var acct := sim.verify_accounting_balance()
	var mp_steel: Dictionary = sm_steel.get("matter_probe", {})

	_check(bool(sm_steel["ok"]) and bool(sm_silver["ok"]) \
			and int(mp_steel.get("peak_temp_dc", 0)) >= 11000 and int(mp_steel.get("bloom_temp_dc", 0)) >= 11000 \
			and steel_iid > RealmRng.MAX_JSON_SAFE_INT and silver_iid > RealmRng.MAX_JSON_SAFE_INT \
			and steel_item != null and steel_item.promoted and int(sm_steel["quality"]) >= 215 \
			and silver_item != null and silver_item.promoted and int(sm_silver["quality"]) >= 200 \
			and int(sm_steel["crown_royalty_cp"]) > 0 and int(sm_silver["crown_royalty_cp"]) > 0 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.3: Live C++ MatterSim Blast Furnace (>= 1100°C) mints promoted $i64 Crucible-Steel Billet (q>=215) & Silver Ingot (q>=200) with 0 cp royalty drift",
		"tuyere=%.1f°C steel_q=%d silver_q=%d crown_treasury=%d cp drift=%d cp" % [
			float(int(mp_steel.get("peak_temp_dc", 0))) / 10.0,
			int(sm_steel["quality"]), int(sm_silver["quality"]),
			int(acct["crown_treasury_cp"]), int(acct["drift_cp"])])

	# 4. Negative Control: Cold/unblown furnace (< 1100°C) cleanly rejected without consuming ore or minting bullion!
	var ore_pre_cold := int((sim.get_slot_state(0)["stamped_ore_stock"] as Dictionary).get("hematite_iron", 0))
	var nc_cold := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid_fe,
		"product_kind": "crucible_steel_billet",
		"ore_units": 4,
		"charcoal_units": 4,
		"limestone_flux": 2,
		"bellows_active": false,
	}, ledger)
	var ore_post_cold := int((sim.get_slot_state(0)["stamped_ore_stock"] as Dictionary).get("hematite_iron", 0))
	_check((not bool(nc_cold["ok"])) and String(nc_cold.get("error", "")) == "furnace_below_smelt_temp" \
			and int(nc_cold.get("peak_temp_dc", 99999)) < 11000 and ore_post_cold == ore_pre_cold,
		"G4.4 NegControl: Unblown cold furnace (< 1100°C) rejected with furnace_below_smelt_temp (0 ore consumed)",
		"temp=%.1f°C ore_unchanged=%d" % [float(int(nc_cold.get("peak_temp_dc", 0))) / 10.0, ore_post_cold])

	_digest_parts.append([
		"g4_mattersim_smelt",
		int(mp_blast["peak_temp_dc"]),
		int(mp_safe["peak_temp_dc"]),
		int(mp_steel["peak_temp_dc"]),
		int(sm_steel["quality"]),
		int(sm_silver["quality"]),
		int(acct["crown_treasury_cp"]),
	])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation (Slot 0 Foundry vs Slot 1 Reckless Blast/Collapse)

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation — Slot 0 Engineered Foundry vs Slot 1 Reckless Firedamp Blast & Cave-In")
	var ch := _make_live_chronicle(109)
	var sim := MiningFoundrySim.new(WORLD_SEED + 59, 7200, 117)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 117, 7200)
	ledger.join_player(0, 84001, "Master Bryn (Engineered)", "Oakhaven", "forgefolk", 4500)
	ledger.join_player(1, 84002, "Reckless Kael (Unshored)", "Oakhaven", "hearthfolk", 4500)
	sim.join_slot(0, 84001, "Master Bryn (Engineered)", 4500, "forgefolk")
	sim.join_slot(1, 84002, "Reckless Kael (Unshored)", 4500, "hearthfolk")

	# Slot 0 stakes deep silver_galena seam, shores with 14 oak props, pumps, safety lantern + vent adit, mines & smelts!
	var s0_stk := sim.submit_command(0, &"mining_prospect_and_stake", {
		"settlement_index": 0, "stratum_id": "deep_seam", "ore_type": "silver_galena", "claim_name": "Bryn's Engineered Crown Shaft",
	}, ledger)
	var c0 := int(s0_stk["claim_id"])
	sim.submit_command(0, &"mining_shore_and_equip", {
		"claim_id": c0, "oak_props": 14, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true,
	}, ledger)
	var s0_dig := sim.submit_command(0, &"mining_excavate_shift", {"claim_id": c0, "tons_requested": 10})
	sim.submit_command(0, &"mining_stamp_ore", {"claim_id": c0, "ore_type": "silver_galena", "raw_tons": 8})
	var s0_smelt := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": c0, "product_kind": "crown_silver_ingot", "ore_units": 4, "charcoal_units": 6, "limestone_flux": 3,
	}, ledger)
	var s0_before := sim.get_slot_state(0)
	var c0_before := sim.get_claim(c0)

	# Slot 1 recklessly stakes an unshored, unvented, open-torch deep coal_seam -> Firedamp Blast + Collapse!
	var s1_stk := sim.submit_command(1, &"mining_prospect_and_stake", {
		"settlement_index": 1, "stratum_id": "deep_seam", "ore_type": "coal_seam", "claim_name": "Kael's Reckless Deep Pit",
	}, ledger)
	var c1 := int(s1_stk["claim_id"])
	var s1_blast := sim.submit_command(1, &"mining_excavate_shift", {"claim_id": c1, "tons_requested": 8})

	var s0_after := sim.get_slot_state(0)
	var c0_after := sim.get_claim(c0)
	var s1_after := sim.get_slot_state(1)
	var c1_after := sim.get_claim(c1)

	_check(bool(s0_dig["ok"]) and bool(s0_smelt["ok"]) and bool(c0_after["silver_rush_active"]) \
			and (not bool(s1_blast["ok"])) and String(s1_blast.get("error", "")) == "firedamp_ignition" \
			and bool(c1_after["firedamp_ignited"]) and bool(c1_after["shaft_collapsed"]) and int(s1_after["crew_injuries"]) >= 2 \
			and (not bool(c0_after["firedamp_ignited"])) and (not bool(c0_after["shaft_collapsed"])) \
			and int(s0_after["crew_injuries"]) == 0 and int(s0_after["hazard_incidents"]) == 0 \
			and RealmRng.hash_variant(s0_before) == RealmRng.hash_variant(s0_after) \
			and RealmRng.hash_variant(c0_before) == RealmRng.hash_variant(c0_after),
		"G5.1: 2P Co-op Isolation — Slot 1 Firedamp Ignition + Cave-In causes ZERO structural, hazard, or purse bleed into Slot 0",
		"s0_inj=%d s0_collapsed=%s | s1_inj=%d s1_blast=%s s1_collapsed=%s" % [
			int(s0_after["crew_injuries"]), str(bool(c0_after["shaft_collapsed"])),
			int(s1_after["crew_injuries"]), str(bool(c1_after["firedamp_ignited"])), str(bool(c1_after["shaft_collapsed"]))])

	# Cross-slot ownership guard: Slot 1 CANNOT tamper with Slot 0's claim!
	var nc_x1 := sim.submit_command(1, &"mining_excavate_shift", {"claim_id": c0, "tons_requested": 4})
	var nc_x2 := sim.submit_command(1, &"mining_shore_and_equip", {"claim_id": c0, "oak_props": 2, "install_pump": false, "equip_safety_lantern": false, "dig_vent_adit": false})
	var nc_x3 := sim.submit_command(1, &"mining_smelt_bullion", {"claim_id": c0, "product_kind": "crown_silver_ingot", "ore_units": 3, "charcoal_units": 4, "limestone_flux": 2}, ledger)
	_check(String(nc_x1.get("error", "")) == "claim_not_owned" \
			and String(nc_x2.get("error", "")) == "claim_not_owned" \
			and String(nc_x3.get("error", "")) == "claim_not_owned",
		"G5.2 NegControl: Cross-slot operations on another player's mining claim strictly rejected (claim_not_owned)",
		"excavate=%s shore=%s smelt=%s" % [nc_x1["error"], nc_x2["error"], nc_x3["error"]])

	_digest_parts.append(["g5_2p_isolation", sim.state_hash().substr(0, 16), int(s1_after["crew_injuries"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (ECON + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(109)
	var sim := MiningFoundrySim.new(WORLD_SEED + 83, 8640, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 83, 118, 8640)
	ledger.join_player(0, 85001, "Guild Smelter Astrid", "Oakhaven", "forgefolk", 5000)
	ledger.join_player(1, 85002, "Prospector Orin", "Oakhaven", "clanfolk", 2500)
	sim.join_slot(0, 85001, "Guild Smelter Astrid", 5000, "forgefolk")
	sim.join_slot(1, 85002, "Prospector Orin", 2500, "clanfolk")

	var stk := sim.submit_command(0, &"mining_prospect_and_stake", {"settlement_index": 0, "stratum_id": "deep_seam", "ore_type": "silver_galena"}, ledger)
	var cid := int(stk["claim_id"])
	sim.submit_command(0, &"mining_shore_and_equip", {"claim_id": cid, "oak_props": 14, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true}, ledger)
	sim.submit_command(0, &"mining_excavate_shift", {"claim_id": cid, "tons_requested": 10})
	sim.submit_command(0, &"mining_stamp_ore", {"claim_id": cid, "ore_type": "silver_galena", "raw_tons": 8})
	var sm := sim.submit_command(0, &"mining_smelt_bullion", {
		"claim_id": cid, "product_kind": "crown_silver_ingot", "ore_units": 4, "charcoal_units": 6, "limestone_flux": 3,
	}, ledger)
	var bul_id := int(sm["bullion_id"])
	var ingot_iid := int(sm["ledger_item_id"])

	# 1. Direct export_state_dict() / import_state_dict() lossless $i64 JSON round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := MiningFoundrySim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 83 \
			and sim_json.claims.has(cid) and sim_json.bullion_ledger.has(bul_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "mining_foundry_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_mining_foundry_test.rlmsav")
	if tmp_path == "realmgdx_mining_foundry_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://mining_foundry_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 83, 118, 8640)
	var unp := MiningFoundrySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: MiningFoundrySim = unp.get("sim", null)
	var ingot_rt: ItemModel = restored_ledger.get_item(0, ingot_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := MiningFoundrySim.unpack_format3_envelope(bad_magic)
	var r_bc := MiningFoundrySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and ingot_rt != null and ingot_rt.item_id == ingot_iid and ingot_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/mining/**!
	var files := _list_gd_files("res://livelihoods/mining")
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
		RealmRng.to_hex64(bul_id),
		RealmRng.to_hex64(ingot_iid),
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
	var pad_depth := int(b.get("ground_pad_depth", 8))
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
		var rem := cur
		var cy := rem / stride_y
		rem -= cy * stride_y
		var cz := rem / stride_z
		var cx := rem - cz * stride_z

		if cx > 0:
			var ni := cur - 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cx + 1 < lx:
			var ni := cur + 1
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz > 0:
			var ni := cur - stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cz + 1 < lz:
			var ni := cur + stride_z
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy > 0:
			var ni := cur - stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1
		if cy + 1 < ly:
			var ni := cur + stride_y
			if is_s[ni] != 0 and visited[ni] == 0:
				visited[ni] = 1; q[q_tail] = ni; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	vol.bake_sky()
	var chunks := vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var surfs := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch["mesh"]
		if m != null:
			surfs += m.get_surface_count()
	return {"ok": surfs > 0, "surfaces": surfs, "chunks": chunks.size()}
