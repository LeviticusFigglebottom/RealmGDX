extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Medieval Waterworks, Windmills,
## Sawmills, Stone Aqueducts & River Water-Rights Engineering natively inside `game/livelihoods/mills/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/mills/tests/test_hydropower_mills_integrated.gd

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
	print("=== REALMGDX MEDIEVAL WATERWORKS, WINDMILLS, SAWMILLS & AQUEDUCTS GATE SUITE ===")

	HydropowerMillsSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_mills_bridges_ledger_and_multure()
	_gate_g3_weather_drought_aqueduct_and_winter_freeze()
	_gate_g4_mattersim_aqueduct_flow_and_windmill_fire()
	_gate_g5_water_rights_law_trialsim_and_2p_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== HYDROPOWER MILLS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 113) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Engineering Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Mills CommandOps & 4 Engineering Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in HydropowerMillsSim.MILLS_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"mills_operate_shift", {"facility_id": 1})
	_check(cmds_ok and HydropowerMillsSim.MILLS_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Mills CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [HydropowerMillsSim.MILLS_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in HydropowerMillsVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = HydropowerMillsVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := HydropowerMillsVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6200 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], HydropowerMillsVoxelBuilder.GROUND_PAD_DEPTH)
			var res := HydropowerMillsVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		# Repeatability check -> bit-identical hash
		var p_a := HydropowerMillsVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6200 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], HydropowerMillsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := HydropowerMillsVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], HydropowerMillsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := HydropowerMillsVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-30s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 hydraulic/windmill diorama builds verified — shared palette < 255 & matte non-swaying canvas sails (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying windmill sail canvas MUST be caught!
	var nc_p := HydropowerMillsVoxelBuilder.plan_for({"assembly_id": &"hilltop_post_windmill", "seed": 6299})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], HydropowerMillsVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := HydropowerMillsVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 14, nc_o.y + 82, nc_o.z + 92, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var sail_id := int((bad_pal.groups[&"sail_canvas"] as Array)[0])
	(bad_entries[sail_id] as Array)[1] = 0.65
	var cloth_neg := HydropowerMillsVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying sail_canvas violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Anchoring, 4 Mills, Live Bridges, $i64 ItemLedger & Multure Law

func _gate_g2_chronicle_mills_bridges_ledger_and_multure() -> void:
	print("\n[Gate G2] Chronicle River/Hill Anchoring, All 4 Mills + Aqueduct/Weir, Bridges, $i64 ItemLedger & Multure Law")
	var ch := _make_live_chronicle(113)
	var sim := HydropowerMillsSim.new(WORLD_SEED, 2880, 114)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch)

	var terrains := {}
	for sv in (b_res.get("settlements", []) as Array):
		terrains[String((sv as Dictionary)["hydro_terrain"])] = true
	_check(bool(b_res["ok"]) and sim.settlements.size() >= 3 and terrains.size() == 3,
		"G2.1: Live Chronicle bound across river_valley, highland_wind & agricultural settlements",
		"settlements=%d terrains=%s" % [sim.settlements.size(), str(terrains.keys())])

	var ledger := ItemLedger.new(null, WORLD_SEED, 114, 2880)
	ledger.join_player(0, 91001, "Master Millwright Owen", "Millford", "hearthfolk", 5000)
	sim.join_slot(0, 91001, "Master Millwright Owen", 5000, "hearthfolk")

	# Build Stone Aqueduct + Mill-Pond Weir + all 4 industrial mills!
	var aq := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "stone_aqueduct", "river_mile": 12}, ledger)
	var wr := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "mill_pond_weir", "river_mile": 14}, ledger)
	var aq_id := int(aq["facility_id"])
	var wr_id := int(wr["facility_id"])

	var gm := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 15, "connect_infra_id": aq_id}, ledger)
	var wm := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 20}, ledger)
	var sm := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "trip_sawmill", "river_mile": 18}, ledger)
	var fm := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 2, "facility_kind": "fulling_mill", "river_mile": 16}, ledger)
	var gm_id := int(gm["facility_id"])
	var wm_id := int(wm["facility_id"])
	var sm_id := int(sm["facility_id"])
	var fm_id := int(fm["facility_id"])

	var tel_gm := sim.compute_facility_telemetry(gm_id)
	var tel_sm := sim.compute_facility_telemetry(sm_id)
	_check(bool(gm["ok"]) and bool(wm["ok"]) and bool(sm["ok"]) and bool(fm["ok"]) \
			and gm_id > RealmRng.MAX_JSON_SAFE_INT and aq_id > RealmRng.MAX_JSON_SAFE_INT and wr_id > RealmRng.MAX_JSON_SAFE_INT \
			and int(tel_gm["head_cm"]) == 540 and int(tel_gm["torque_nm_bp"]) > int(tel_sm["torque_nm_bp"]),
		"G2.2: All 4 mill types + Stone Aqueduct & Mill-Pond Weir built ($i64 IDs); aqueduct boosts head & shaft torque",
		"grist_head=%dcm grist_torque=%dNm vs sawmill_torque=%dNm" % [
			int(tel_gm["head_cm"]), int(tel_gm["torque_nm"]), int(tel_sm["torque_nm"])])

	# Live FarmingFishingSim -> HydropowerMillsSim -> CulinaryBrewingSim + ManorEstateSim + Promoted $i64 ItemLedger Goods!
	var farm := FarmingFishingSim.new(WORLD_SEED)
	farm.register_slot(0)
	farm.ensure_slot(0)["harvest_pantry"]["wheat"] = 12
	var imp_g := sim.import_grain_from_farming(0, farm)

	var op_flour := sim.submit_command(0, &"mills_operate_shift", {"facility_id": gm_id, "batch_kind": "fine_bolted_flour", "input_units": 8}, ledger)
	var op_plank := sim.submit_command(0, &"mills_operate_shift", {"facility_id": sm_id, "batch_kind": "seasoned_oak_planks", "input_units": 6}, ledger)
	var op_cloth := sim.submit_command(0, &"mills_operate_shift", {"facility_id": fm_id, "batch_kind": "fulled_broadcloth", "input_units": 6}, ledger)
	var op_wind := sim.submit_command(0, &"mills_operate_shift", {"facility_id": wm_id, "batch_kind": "ground_spice", "input_units": 4}, ledger)

	var cul := CulinaryBrewingSim.new(WORLD_SEED, 2880, 114)
	cul.join_slot(0, 91001, "Master Millwright Owen", 1000, "hearthfolk")
	var exp_cul := sim.export_flour_to_culinary(0, cul, 5)

	var est_sim := ManorEstateSim.new(WORLD_SEED, 2880, 114)
	est_sim.bind_chronicle(ch)
	est_sim.join_slot(0, 91001, "Master Millwright Owen", 2000, "hearthfolk")
	var est_deed := est_sim.submit_command(0, &"estate_purchase_deed", {"tier_id": "rustic_cottage", "settlement_index": 0})
	var eid := int(est_deed["estate_id"])
	est_sim.estates[eid]["roof_integrity_bp"] = 7500
	var exp_est := sim.export_planks_to_estate(0, est_sim, eid, 4)

	var flour_iid := int(op_flour.get("ledger_item_id", 0))
	var cloth_iid := int(op_cloth.get("ledger_item_id", 0))
	var plank_iid := int(op_plank.get("ledger_item_id", 0))
	var flour_item: ItemModel = ledger.get_item(0, flour_iid)
	var cloth_item: ItemModel = ledger.get_item(0, cloth_iid)
	var plank_item: ItemModel = ledger.get_item(0, plank_iid)
	var acct := sim.verify_accounting_balance()

	_check(int(imp_g.get("grain_imported", 0)) == 12 \
			and bool(op_flour["ok"]) and bool(op_plank["ok"]) and bool(op_cloth["ok"]) and bool(op_wind["ok"]) \
			and flour_iid > RealmRng.MAX_JSON_SAFE_INT and cloth_iid > RealmRng.MAX_JSON_SAFE_INT and plank_iid > RealmRng.MAX_JSON_SAFE_INT \
			and flour_item != null and flour_item.promoted \
			and cloth_item != null and cloth_item.promoted \
			and plank_item != null and plank_item.promoted \
			and bool(exp_cul["ok"]) and bool(exp_est["ok"]) and int(exp_est["estate_roof_integrity_bp"]) == 8500 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.3: Live Farm->Mill->Culinary & Estate bridges + promoted $i64 Fine Flour, Scarlet Broadcloth & Oak Planks (0 cp drift)",
		"flour=%s cloth=%s planks=%s estate_roof=%d bp drift=%d cp" % [
			RealmRng.to_hex64(flour_iid).substr(0, 10), RealmRng.to_hex64(cloth_iid).substr(0, 10),
			RealmRng.to_hex64(plank_iid).substr(0, 10), int(exp_est["estate_roof_integrity_bp"]), int(acct["drift_cp"])])

	# Fair traditional 625 bp (1/16th) custom multure toll!
	var fair_m := sim.submit_command(0, &"mills_operate_shift", {"facility_id": gm_id, "batch_kind": "custom_multure", "input_units": 32}, ledger)
	_check(bool(fair_m["ok"]) and int(fair_m["multure_cp"]) > 0 and int(fair_m["units_produced"]) == 2 \
			and bool(sim.verify_accounting_balance()["ok"]),
		"G2.4: Traditional 625 bp (1/16th) multure collects legal toll flour & coin (0 cp drift)",
		"multure_cp=%d flour_toll=%d" % [int(fair_m["multure_cp"]), int(fair_m["units_produced"])])

	# Negative Control: Gouging multure (> 1200 bp) triggers peasant_mill_boycott & blocks custom milling!
	var gouge_r := sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": gm_id, "sails_reefed": false, "weir_sluice_bp": 0, "multure_bp": 1800, "deice_wheel": false, "repair_mill": false,
	})
	var blocked_m := sim.submit_command(0, &"mills_operate_shift", {"facility_id": gm_id, "batch_kind": "custom_multure", "input_units": 32}, ledger)
	# Restore fair multure -> lifts boycott cleanly!
	sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": gm_id, "sails_reefed": false, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": false, "repair_mill": false,
	})
	var restored_m := sim.submit_command(0, &"mills_operate_shift", {"facility_id": gm_id, "batch_kind": "custom_multure", "input_units": 32}, ledger)

	_check(bool(gouge_r["boycott_triggered"]) and (not bool(blocked_m["ok"])) \
			and String(blocked_m.get("error", "")) == "peasant_mill_boycott" and bool(restored_m["ok"]),
		"G2.5 NegControl: Extortionate 1800 bp multure triggers peasant_mill_boycott & blocks custom grind until lowered <= 1200 bp",
		"blocked_err=%s restored_ok=%s" % [String(blocked_m.get("error", "")), str(bool(restored_m["ok"]))])

	_digest_parts.append(["g2_mills_ledger", RealmRng.to_hex64(gm_id), RealmRng.to_hex64(cloth_iid), int(acct["crown_treasury_cp"])])


# ===================================================================== Gate G3: Live WeatherClimateSim Drought Stall vs Aqueduct Buffer & Winter Deep-Freeze

func _gate_g3_weather_drought_aqueduct_and_winter_freeze() -> void:
	print("\n[Gate G3] Live WeatherClimateSim Summer Drought (-65% Flow) vs Aqueduct/Weir & Winter Freeze (wheel_iced_seized)")
	var ch := _make_live_chronicle(113)
	var sim := HydropowerMillsSim.new(WORLD_SEED + 17, 4320, 115)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 92001, "Hydro Engineer Mara", 4500, "hearthfolk")

	var aq := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "stone_aqueduct", "river_mile": 10})
	var wr := sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "mill_pond_weir", "river_mile": 11})
	var aq_id := int(aq["facility_id"])
	var wr_id := int(wr["facility_id"])

	# Mill A: Unbuffered Gristmill | Mill B: Aqueduct+Weir Buffered Gristmill | Mill C: Undershot Trip Sawmill
	var m_unbuf := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 15})["facility_id"])
	var m_buf := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 16, "connect_infra_id": aq_id})["facility_id"])
	sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": m_buf, "sails_reefed": false, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": false, "repair_mill": false, "connect_infra_id": wr_id,
	})
	var m_saw := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "trip_sawmill", "river_mile": 18})["facility_id"])

	# 1. Summer Drought via live WeatherClimateSim (heatwave -> -65% natural river discharge!)
	var wsim := WeatherClimateSim.new(6111, "temperate_meadow", 720, true)
	wsim.set_weather_override("heatwave", "Summer", 14, 55, 190, 365, 0, 580, 0)

	var stall_res := sim.submit_command(0, &"mills_operate_shift", {"facility_id": m_unbuf, "batch_kind": "fine_bolted_flour", "input_units": 4}, null, wsim)
	var base_flow := int(sim.get_facility(m_unbuf)["base_river_flow_ls"])
	var dry_flow := int((stall_res.get("telemetry", {}) as Dictionary).get("flow_ls", 9999))
	_check((not bool(stall_res["ok"])) and String(stall_res.get("error", "")) == "insufficient_head_flow" \
			and dry_flow <= (base_flow * 36) / 100,
		"G3.1: Summer Drought drops river discharge by -65%% & stalls unbuffered watermill (insufficient_head_flow)",
		"base=%d L/s -> drought=%d L/s err=%s" % [base_flow, dry_flow, String(stall_res.get("error", ""))])

	# 2. Same Summer Drought on Aqueduct + Mill-Pond Weir buffered Gristmill -> keeps grinding at high torque!
	var buf_res := sim.submit_command(0, &"mills_operate_shift", {"facility_id": m_buf, "batch_kind": "fine_bolted_flour", "input_units": 6}, null, wsim)
	var buf_flow := int((buf_res.get("telemetry", {}) as Dictionary).get("flow_ls", 0))
	_check(bool(buf_res["ok"]) and buf_flow >= 1200 and int(buf_res["units_produced"]) >= 8,
		"G3.2: Stone Aqueduct + Impounded Mill-Pond Weir sustains >= 1200 L/s through Summer Drought & keeps grinding",
		"buffered_flow=%d L/s flour_out=%d" % [buf_flow, int(buf_res["units_produced"])])

	# 3. Winter Deep-Freeze via live WeatherClimateSim (-8.5°C blizzard) locks unheated undershot sawmill!
	wsim.set_weather_override("blizzard", "Winter", 8, 220, 10, -85, 9600, 24, 0)
	var ice_res := sim.submit_command(0, &"mills_operate_shift", {"facility_id": m_saw, "batch_kind": "seasoned_oak_planks", "input_units": 4}, null, wsim)
	var ice_blk := sim.submit_command(0, &"mills_operate_shift", {"facility_id": m_saw, "batch_kind": "seasoned_oak_planks", "input_units": 4}, null, wsim)
	_check((not bool(ice_res["ok"])) and String(ice_res.get("error", "")) == "wheel_iced_seized" \
			and bool(sim.get_facility(m_saw)["wheel_iced_seized"]) \
			and (not bool(ice_blk["ok"])) and String(ice_blk.get("error", "")) == "wheel_iced_seized",
		"G3.3: Winter deep-freeze (-8.5°C) locks unheated undershot sawmill with wheel_iced_seized & blocks sawing",
		"err=%s frozen=%s" % [String(ice_res.get("error", "")), str(bool(sim.get_facility(m_saw)["wheel_iced_seized"]))])

	# 4. De-ice & thaw waterwheel -> clears seizure & saws seasoned oak planks cleanly in Winter freeze!
	var thaw_r := sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": m_saw, "sails_reefed": false, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": true, "repair_mill": false,
	})
	var saw_ok := sim.submit_command(0, &"mills_operate_shift", {"facility_id": m_saw, "batch_kind": "seasoned_oak_planks", "input_units": 4}, null, wsim)
	_check(bool(thaw_r["ok"]) and bool(thaw_r["cleared_ice"]) and bool(saw_ok["ok"]) \
			and (not bool(sim.get_facility(m_saw)["wheel_iced_seized"])) and int(saw_ok["units_produced"]) >= 6,
		"G3.4: De-icing clears wheel_iced_seized & enables safe winter timber sawing",
		"planks_sawn=%d" % int(saw_ok["units_produced"]))

	_digest_parts.append(["g3_weather", dry_flow, buf_flow, int(saw_ok["units_produced"])])


# ===================================================================== Gate G4: Live C++ MatterSim Aqueduct Water Flow & Windmill Brake-Wheel Friction Fire

func _gate_g4_mattersim_aqueduct_flow_and_windmill_fire() -> void:
	print("\n[Gate G4] Live C++ MatterSim Stone Aqueduct Water Propagation & Windmill Brake-Wheel Friction Fire (>= 600°C)")

	# 1. Live C++ MatterSim Stone Aqueduct Sluice Open vs Closed!
	var aq_open := HydropowerMillsSim.run_aqueduct_sluice_matter_probe(8000)
	var aq_shut := HydropowerMillsSim.run_aqueduct_sluice_matter_probe(0)
	_check(bool(aq_open["ok"]) and bool(aq_open["channel_propagated"]) \
			and int(aq_open["water_cells_downstream"]) > 0 and int(aq_open["furthest_x"]) >= 10 \
			and bool(aq_shut["ok"]) and (not bool(aq_shut["channel_propagated"])) and int(aq_shut["water_cells_downstream"]) == 0,
		"G4.1: Live C++ MatterSim Stone Aqueduct propagates water cells along elevated stone channel when open vs 0 cells when shut",
		"open_cells=%d (furthest_x=%d) vs shut_cells=%d" % [
			int(aq_open["water_cells_downstream"]), int(aq_open["furthest_x"]), int(aq_shut["water_cells_downstream"])])

	# 2. Live C++ MatterSim Windmill Brake-Wheel Friction Fire (Gale Unreefed >= 600°C vs Reefed Cool < 120°C)!
	var wf_fire := HydropowerMillsSim.run_windmill_brake_fire_matter_probe(280, false)
	var wf_safe := HydropowerMillsSim.run_windmill_brake_fire_matter_probe(280, true)
	_check(bool(wf_fire["ok"]) and bool(wf_fire["ignited"]) and int(wf_fire["peak_temp_dc"]) >= 6000 and int(wf_fire["fire_cells"]) > 0 \
			and bool(wf_safe["ok"]) and (not bool(wf_safe["ignited"])) and int(wf_safe["fire_cells"]) == 0 and int(wf_safe["peak_temp_dc"]) < 1200,
		"G4.2: Live C++ MatterSim gale (28.0 kt) unreefed windmill ignites brake-wheel fire (>= 600°C) vs reefed safe cool (< 120°C, 0 fire)",
		"unreefed=%.1f°C (fire=%d) vs reefed=%.1f°C (fire=%d)" % [
			float(int(wf_fire["peak_temp_dc"])) / 10.0, int(wf_fire["fire_cells"]),
			float(int(wf_safe["peak_temp_dc"])) / 10.0, int(wf_safe["fire_cells"])])

	# 3. End-to-End Live WeatherClimateSim Storm Gale Windmill Shift (Reefed Safe Peak vs Unreefed Blaze + Repair)!
	var ch := _make_live_chronicle(113)
	var sim := HydropowerMillsSim.new(WORLD_SEED + 31, 5760, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 93001, "Windwright Cedric", 3500, "hearthfolk")
	var wm_safe := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 22})["facility_id"])
	var wm_wild := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 24})["facility_id"])
	sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": wm_safe, "sails_reefed": true, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": false, "repair_mill": false,
	})

	var wstorm := WeatherClimateSim.new(6122, "pine_upland", 720, true)
	wstorm.set_weather_override("storm", "Autumn", 16, 280, 250, 90, 9400, 105, 0)

	var res_reef := sim.submit_command(0, &"mills_operate_shift", {"facility_id": wm_safe, "batch_kind": "fine_bolted_flour", "input_units": 6}, null, wstorm)
	var res_burn := sim.submit_command(0, &"mills_operate_shift", {"facility_id": wm_wild, "batch_kind": "fine_bolted_flour", "input_units": 6}, null, wstorm)
	var res_blocked := sim.submit_command(0, &"mills_operate_shift", {"facility_id": wm_wild, "batch_kind": "fine_bolted_flour", "input_units": 4}, null, wstorm)
	var toasts := nf.get_toasts(0)

	_check(bool(res_reef["ok"]) and int(res_reef["units_produced"]) >= 9 \
			and (not bool(res_burn["ok"])) and String(res_burn.get("error", "")) == "sail_overspeed_fire" \
			and bool(sim.get_facility(wm_wild)["fire_damaged"]) and int(sim.get_facility(wm_wild)["integrity_bp"]) < 5000 \
			and (not bool(res_blocked["ok"])) and String(res_blocked.get("error", "")) == "mill_fire_damaged" \
			and toasts.size() >= 1,
		"G4.3: Storm gale (28kt): Reefed windmill runs safe peak throughput vs Unreefed triggers sail_overspeed_fire, damages mill & alerts NoticeFeed",
		"reefed_flour=%d | burned_integ=%d bp blocked_err=%s toasts=%d" % [
			int(res_reef["units_produced"]), int(sim.get_facility(wm_wild)["integrity_bp"]),
			String(res_blocked.get("error", "")), toasts.size()])

	_digest_parts.append([
		"g4_mattersim",
		int(aq_open["water_cells_downstream"]),
		int(aq_open["furthest_x"]),
		int(wf_fire["peak_temp_dc"]),
		int(wf_safe["peak_temp_dc"]),
		int(res_reef["units_produced"]),
	])


# ===================================================================== Gate G5: Upstream Damming, Magistrate Water-Rights Writ (TrialSim + NoticeFeed) & Strict 2P Isolation

func _gate_g5_water_rights_law_trialsim_and_2p_isolation() -> void:
	print("\n[Gate G5] Upstream Weir Hoarding, Magistrate Water-Rights Writ (TrialSim + NoticeFeed) & Strict 2P Co-op Isolation")
	var ch := _make_live_chronicle(113)
	var sim := HydropowerMillsSim.new(WORLD_SEED + 53, 7200, 117)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var cc_data := CcData.new()
	var trial_sim := TrialSim.new(cc_data, WORLD_SEED + 53)
	trial_sim.notice_feed = nf

	var ledger := ItemLedger.new(null, WORLD_SEED + 53, 117, 7200)
	ledger.join_player(0, 94001, "Master Millwright Alda", "Millford", "hearthfolk", 5000)
	ledger.join_player(1, 94002, "Reckless Speculator Vane", "Millford", "forgefolk", 5000)
	sim.join_slot(0, 94001, "Master Millwright Alda", 5000, "hearthfolk")
	sim.join_slot(1, 94002, "Reckless Speculator Vane", 5000, "forgefolk")

	# Slot 0 (Master Millwright) builds Stone Aqueduct + Overshot Gristmill + Reefed Post Windmill + Downstream Sawmill (Mile 25)
	var s0_aq := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "stone_aqueduct", "river_mile": 12}, ledger)["facility_id"])
	var s0_gm := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "gristmill", "river_mile": 14, "connect_infra_id": s0_aq}, ledger)["facility_id"])
	var s0_wm := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 18}, ledger)["facility_id"])
	var s0_fm := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 2, "facility_kind": "fulling_mill", "river_mile": 20}, ledger)["facility_id"])
	var s0_ds := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "trip_sawmill", "river_mile": 25}, ledger)["facility_id"])
	sim.submit_command(0, &"mills_regulate_and_maintain", {
		"facility_id": s0_wm, "sails_reefed": true, "weir_sluice_bp": 0, "multure_bp": 625, "deice_wheel": false, "repair_mill": false,
	})

	# Slot 0 mints promoted $i64 Fine Bolted Flour & Guild-Fulled Scarlet Broadcloth cleanly!
	var s0_flour := sim.submit_command(0, &"mills_operate_shift", {"facility_id": s0_gm, "batch_kind": "fine_bolted_flour", "input_units": 8}, ledger)
	var s0_cloth := sim.submit_command(0, &"mills_operate_shift", {"facility_id": s0_fm, "batch_kind": "fulled_broadcloth", "input_units": 6}, ledger)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1 (Reckless Speculator) builds Upstream Weir at River Mile 8 (same Basin 0!) + Unreefed Post Windmill!
	var s1_weir := int(sim.submit_command(1, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "mill_pond_weir", "river_mile": 8}, ledger)["facility_id"])
	var s1_wm := int(sim.submit_command(1, &"mills_construct_facility", {"settlement_index": 1, "facility_kind": "post_windmill", "river_mile": 22}, ledger)["facility_id"])

	# 1. Slot 1 raises Upstream Weir Sluice to 9200 bp (> 6500 bp legal Crown water-mark!) -> starves Slot 0's downstream Sawmill!
	sim.submit_command(1, &"mills_regulate_and_maintain", {
		"facility_id": s1_weir, "sails_reefed": false, "weir_sluice_bp": 9200, "multure_bp": 625, "deice_wheel": false, "repair_mill": false,
	})
	var starved_res := sim.submit_command(0, &"mills_operate_shift", {"facility_id": s0_ds, "batch_kind": "seasoned_oak_planks", "input_units": 4}, ledger)
	var s1_coin_pre_writ := int(sim.get_slot_state(1)["coin_cp"])

	# Slot 0 petitions the River Magistrate -> Water-Rights Writ fines ONLY Slot 1, records TrialSim crime, forces sluice open & posts NoticeFeed!
	var writ_res := sim.submit_command(0, &"mills_file_water_writ", {
		"downstream_facility_id": s0_ds,
		"upstream_facility_id": s1_weir,
	}, ledger, null, trial_sim)
	var ds_restored := sim.submit_command(0, &"mills_operate_shift", {"facility_id": s0_ds, "batch_kind": "seasoned_oak_planks", "input_units": 4}, ledger)

	var t_stat_1 := trial_sim.get_slot_status(1)
	var t_stat_0 := trial_sim.get_slot_status(0)
	var s1_toasts := nf.get_toasts(1)
	_check((not bool(starved_res["ok"])) and String(starved_res.get("error", "")) == "downstream_flow_starved" \
			and bool(writ_res["ok"]) and String(writ_res["violation_code"]) == "water_rights_violation" \
			and int(writ_res["offender_slot"]) == 1 and int(writ_res["fine_cp"]) == HydropowerMillsSim.WATER_RIGHTS_FINE_CP \
			and int(sim.get_facility(s1_weir)["weir_sluice_bp"]) == 5000 \
			and int(sim.get_slot_state(1)["coin_cp"]) == s1_coin_pre_writ - HydropowerMillsSim.WATER_RIGHTS_FINE_CP \
			and bool(writ_res["trial_recorded"]) and int(t_stat_1["bounty_cp"]) == HydropowerMillsSim.WATER_RIGHTS_FINE_CP \
			and int(t_stat_0["bounty_cp"]) == 0 and s1_toasts.size() >= 1 \
			and bool(ds_restored["ok"]),
		"G5.1: Upstream weir hoarding (92%%) starves downstream mill -> Magistrate Water-Rights Writ fines Slot 1, logs TrialSim crime, forces sluice open & restores flow",
		"fine=%d cp trial_bounty_s1=%d cp s0_bounty=%d cp sluice->%d bp" % [
			int(writ_res["fine_cp"]), int(t_stat_1["bounty_cp"]), int(t_stat_0["bounty_cp"]), int(sim.get_facility(s1_weir)["weir_sluice_bp"])])

	# 2. Strict 2P Co-op Isolation: Storm gale burns Slot 1's unreefed windmill while Slot 0's reefed windmill & treasury stay 100% unscathed!
	var s0_post_ds_coin := int(sim.get_slot_state(0)["coin_cp"])
	var wstorm := WeatherClimateSim.new(6144, "pine_upland", 720, true)
	wstorm.set_weather_override("storm", "Autumn", 15, 290, 260, 80, 9400, 100, 0)
	var s1_fire := sim.submit_command(1, &"mills_operate_shift", {"facility_id": s1_wm, "batch_kind": "fine_bolted_flour", "input_units": 4}, ledger, wstorm)
	var s0_gale_safe := sim.submit_command(0, &"mills_operate_shift", {"facility_id": s0_wm, "batch_kind": "fine_bolted_flour", "input_units": 4}, ledger, wstorm)

	var s0_st := sim.get_slot_state(0)
	var s1_st := sim.get_slot_state(1)
	var acct := sim.verify_accounting_balance()
	_check(bool(s0_flour["ok"]) and bool(s0_cloth["ok"]) and bool(s0_gale_safe["ok"]) \
			and (not bool(s1_fire["ok"])) and String(s1_fire.get("error", "")) == "sail_overspeed_fire" \
			and int(s1_st["fire_incidents"]) == 1 and int(s1_st["water_rights_violations"]) == 1 \
			and int(s0_st["fire_incidents"]) == 0 and int(s0_st["water_rights_violations"]) == 0 \
			and int(s0_st["fines_paid_cp"]) == 0 and (not bool(sim.get_facility(s0_wm)["fire_damaged"])) \
			and int(s0_st["coin_cp"]) > s0_post_ds_coin and int(s0_st["coin_cp"]) > s0_coin_before \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2: Strict 2P Co-op Isolation — Slot 1 brake-wheel fire + Water-Rights fine cause ZERO damage/fine bleed into Slot 0 (0 cp drift)",
		"s0_fires=%d s0_fines=%d | s1_fires=%d s1_fines=%d drift=%d cp" % [
			int(s0_st["fire_incidents"]), int(s0_st["fines_paid_cp"]),
			int(s1_st["fire_incidents"]), int(s1_st["fines_paid_cp"]), int(acct["drift_cp"])])

	# 3. Negative Controls: Cross-slot tampering & frivolous writ on lawful weir strictly rejected!
	var nc_x1 := sim.submit_command(1, &"mills_operate_shift", {"facility_id": s0_gm, "batch_kind": "fine_bolted_flour", "input_units": 4})
	var nc_x2 := sim.submit_command(1, &"mills_regulate_and_maintain", {
		"facility_id": s0_gm, "sails_reefed": false, "weir_sluice_bp": 0, "multure_bp": 2000, "deice_wheel": false, "repair_mill": false,
	})
	var nc_writ := sim.submit_command(0, &"mills_file_water_writ", {"downstream_facility_id": s0_ds, "upstream_facility_id": s1_weir})
	_check(String(nc_x1.get("error", "")) == "facility_not_owned" \
			and String(nc_x2.get("error", "")) == "facility_not_owned" \
			and String(nc_writ.get("error", "")) == "no_water_rights_violation",
		"G5.3 NegControl: Cross-slot mill tampering (facility_not_owned) & frivolous writ on lawful weir (no_water_rights_violation) strictly rejected",
		"op=%s reg=%s writ=%s" % [nc_x1["error"], nc_x2["error"], nc_writ["error"]])

	_digest_parts.append(["g5_water_rights_2p", sim.state_hash().substr(0, 16), int(t_stat_1["bounty_cp"]), int(acct["crown_treasury_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav (ECON + LDGR) Tamper Rejection & Static Hygiene")
	var ch := _make_live_chronicle(113)
	var sim := HydropowerMillsSim.new(WORLD_SEED + 79, 8640, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 79, 118, 8640)
	ledger.join_player(0, 95001, "Guild Master Ingrid", "Millford", "hearthfolk", 5000)
	ledger.join_player(1, 95002, "Miller Rolf", "Millford", "forgefolk", 3000)
	sim.join_slot(0, 95001, "Guild Master Ingrid", 5000, "hearthfolk")
	sim.join_slot(1, 95002, "Miller Rolf", 3000, "forgefolk")

	var aq := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 0, "facility_kind": "stone_aqueduct", "river_mile": 10}, ledger)["facility_id"])
	var fm := int(sim.submit_command(0, &"mills_construct_facility", {"settlement_index": 2, "facility_kind": "fulling_mill", "river_mile": 16, "connect_infra_id": aq}, ledger)["facility_id"])
	var op := sim.submit_command(0, &"mills_operate_shift", {"facility_id": fm, "batch_kind": "fulled_broadcloth", "input_units": 6}, ledger)
	var pid := int(op["product_id"])
	var cloth_iid := int(op["ledger_item_id"])

	# 1. Direct export_state_dict() / import_state_dict() lossless $i64 JSON round-trip!
	var orig_hash := sim.state_hash()
	var json_str := RealmRng.canonical_json(sim.export_state_dict(), false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := HydropowerMillsSim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 79 \
			and sim_json.facilities.has(fm) and sim_json.product_ledger.has(pid) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "hydropower_mills_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_hydropower_mills_test.rlmsav")
	if tmp_path == "realmgdx_hydropower_mills_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://hydropower_mills_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 79, 118, 8640)
	var unp := HydropowerMillsSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: HydropowerMillsSim = unp.get("sim", null)
	var cloth_rt: ItemModel = restored_ledger.get_item(0, cloth_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := HydropowerMillsSim.unpack_format3_envelope(bad_magic)
	var r_bc := HydropowerMillsSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and cloth_rt != null and cloth_rt.item_id == cloth_iid and cloth_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/mills/**!
	var files := _list_gd_files("res://livelihoods/mills")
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
		RealmRng.to_hex64(pid),
		RealmRng.to_hex64(cloth_iid),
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
