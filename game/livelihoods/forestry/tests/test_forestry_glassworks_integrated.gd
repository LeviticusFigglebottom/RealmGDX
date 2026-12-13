extends SceneTree
## Integrated Headless 27-Gate Verification Suite for Royal Forestry, Woodland Coppicing,
## River Timber Rafting, Charcoal Kilns & Forest Glasshouses natively inside `game/livelihoods/forestry/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/forestry/tests/test_forestry_glassworks_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8282828282828282  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX ROYAL FORESTRY, COPPICING, CHARCOAL KILNS & FOREST GLASSHOUSES GATE SUITE ===")

	ForestryGlassworksSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_coppicing_fauna_and_forest_eyre()
	_gate_g3_mattersim_charcoal_pyrolysis_vs_wildfire()
	_gate_g4_mattersim_glasshouse_rose_panels_and_river_rafting()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== FORESTRY & GLASSHOUSES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


func _make_trial_sim(seed_val: int) -> TrialSim:
	var ccd := CcData.new()
	ccd.load_all()
	return TrialSim.new(ccd, seed_val)


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Forestry Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Forestry CommandOps & 4 Woodland/Glassworks Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ForestryGlassworksSim.FORESTRY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"forestry_blow_stained_glass", {"compartment_id": 1})
	_check(cmds_ok and ForestryGlassworksSim.FORESTRY_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Forestry/Glassworks CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [ForestryGlassworksSim.FORESTRY_COMMANDS.size(), bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in ForestryGlassVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ForestryGlassVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ForestryGlassVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ForestryGlassVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ForestryGlassVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := ForestryGlassVoxelBuilder.plan_for({"assembly_id": aid, "seed": 6100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], ForestryGlassVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ForestryGlassVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ForestryGlassVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ForestryGlassVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-32s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 woodland/glassworks builds verified — shared palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying cloth violation MUST be caught!
	var nc_p := ForestryGlassVoxelBuilder.plan_for({"assembly_id": &"forest_glasshouse_annealing_kiln", "seed": 6199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ForestryGlassVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ForestryGlassVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brick_id: int = pal.groups[&"kiln_brick"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 22, nc_o.y + 70, nc_o.z + 92, brick_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 30, brick_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"eyre_pennant"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var cloth_neg := ForestryGlassVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying eyre_pennant cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Woodland Anchoring, Coppicing vs Clear-Cutting, FaunaEcologySim & Royal Forest Eyre

func _gate_g2_chronicle_coppicing_fauna_and_forest_eyre() -> void:
	print("\n[Gate G2] Live Chronicle Woodland Anchoring, Rotational Coppicing vs Clear-Cut Fauna Collapse & Royal Forest Eyre Law")
	var ch := _make_live_chronicle(113)
	var fsim := FaunaEcologySim.new(WORLD_SEED + 3, 540, true)
	var tsim := _make_trial_sim(WORLD_SEED + 7)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf

	var sim := ForestryGlassworksSim.new(WORLD_SEED, 2880, 114)
	sim.attach_fauna_sim(fsim)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	var b_res := sim.bind_chronicle(ch, fsim)

	var cids := sim.list_compartment_ids()
	var biomes_seen := {}
	var reserves := 0
	for cid: int in cids:
		var comp := sim.get_compartment(cid)
		biomes_seen[String(comp["biome_id"])] = true
		if bool(comp["crown_reserve"]):
			reserves += 1

	_check(bool(b_res["ok"]) and cids.size() >= 3 and reserves >= 2 and biomes_seen.size() >= 3 and fsim.herd_ids().size() >= 6,
		"G2.1: Live Chronicle bound across woodland/taiga districts, Royal Reserves & live FaunaEcologySim herds",
		"compartments=%d reserves=%d biomes=%s herds=%d" % [cids.size(), reserves, str(biomes_seen.keys()), fsim.herd_ids().size()])

	sim.join_slot(0, 91001, "Master Woodreeve Aldous", 3000, "hearthfolk")
	sim.join_slot(1, 91002, "Poacher Rurik", 2000, "clanfolk")

	# 1. Chartered Rotational Coppicing + Replanting in Royal Reserve Compartment 0 -> Canopy >= 7500 bp, 0 Fauna Displacement!
	var comp0_id := cids[0]
	var ch_res := sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": comp0_id})
	var charter_id := int(ch_res.get("charter_id", 0))
	var cop_res := sim.submit_command(0, &"forestry_harvest_woodland", {
		"compartment_id": comp0_id,
		"harvest_mode": "coppice_replant",
		"tons_requested": 16,
	})
	var comp0_after := sim.get_compartment(comp0_id)
	var stag0_id := int((comp0_after["fauna_herd_ids"] as Array)[0])
	var stag0 := fsim.get_herd(stag0_id)

	_check(bool(ch_res["ok"]) and charter_id > RealmRng.MAX_JSON_SAFE_INT and bool(cop_res["ok"]) \
			and int(comp0_after["canopy_bp"]) >= ForestryGlassworksSim.SUSTAINABLE_CANOPY_FLOOR_BP \
			and bool(comp0_after["fauna_habitat_intact"]) and int(comp0_after["fauna_displaced_count"]) == 0 \
			and int(stag0["flight_count"]) == 0 and String(stag0["behavior_state"]) != "fleeing",
		"G2.2: Chartered rotational coppicing & replanting keeps canopy >= 7500 bp & preserves live FaunaEcologySim red_stag habitat (0 displaced)",
		"charter=0x%s canopy=%d bp stag_flights=%d oak=%dt" % [
			RealmRng.to_hex64(charter_id).substr(0, 10), int(comp0_after["canopy_bp"]),
			int(stag0["flight_count"]), int(cop_res["oak_yield_tons"])])

	# 2. Unchecked Clear-Cutting on open Taiga Tract (Compartment 2) -> Canopy < 3000 bp, Erosion Flood Risk >= 7500 bp & Fauna Displaced!
	var comp2_id := cids[2]
	var cc_res := sim.submit_command(0, &"forestry_harvest_woodland", {
		"compartment_id": comp2_id,
		"harvest_mode": "clear_cut",
		"tons_requested": 28,
	})
	var comp2_after := sim.get_compartment(comp2_id)
	var stag2_id := int((comp2_after["fauna_herd_ids"] as Array)[0])
	var stag2 := fsim.get_herd(stag2_id)
	var toasts_0 := nf.get_toasts(0)

	_check(bool(cc_res["ok"]) and int(comp2_after["canopy_bp"]) < ForestryGlassworksSim.CLEARCUT_COLLAPSE_CEILING_BP \
			and (not bool(comp2_after["fauna_habitat_intact"])) and int(comp2_after["fauna_displaced_count"]) >= 2 \
			and int(comp2_after["erosion_flood_risk_bp"]) >= ForestryGlassworksSim.EROSION_FLOOD_ALERT_BP \
			and String(stag2["behavior_state"]) == "fleeing" and int(stag2["flight_count"]) >= 1 \
			and int(stag2["pos_x_m"]) != int(stag2["home_x_m"]) and toasts_0.size() >= 1,
		"G2.3: Clear-cutting collapses canopy < 3000 bp, spikes hillside erosion flood risk & displaces live FaunaEcologySim herds",
		"canopy=%d bp erosion=%d bp displaced=%d stag_state=%s" % [
			int(comp2_after["canopy_bp"]), int(comp2_after["erosion_flood_risk_bp"]),
			int(comp2_after["fauna_displaced_count"]), String(stag2["behavior_state"])])

	# 3. Royal Forest Eyre Law: Slot 1 fells Crown oak inside unchartered Reserve Compartment 1 -> `forest_eyre_trespass`!
	var comp1_id := cids[1]
	var coin_s1_before := int(sim.get_slot_state(1)["coin_cp"])
	var eyre_res := sim.submit_command(1, &"forestry_harvest_woodland", {
		"compartment_id": comp1_id,
		"harvest_mode": "clear_cut",
		"tons_requested": 18,
	})
	var s1_after := sim.get_slot_state(1)
	var trial_st1 := tsim.get_slot_status(1)
	var toasts_1 := nf.get_toasts(1)
	var has_eyre_toast := false
	for t_v in toasts_1:
		if String((t_v as Dictionary).get("text", "")).contains("ROYAL FOREST EYRE WARRANT"):
			has_eyre_toast = true

	_check((not bool(eyre_res["ok"])) and String(eyre_res.get("error", "")) == "forest_eyre_trespass" \
			and bool(s1_after["axe_confiscated"]) and int(s1_after["confiscated_tons_total"]) > 0 \
			and int(s1_after["oak_timber_tons"]) == 0 \
			and int(s1_after["coin_cp"]) == coin_s1_before - ForestryGlassworksSim.EYRE_TRESPASS_FINE_CP \
			and int(trial_st1["active_crime_count"]) >= 1 and bool(trial_st1["wanted"]) \
			and has_eyre_toast,
		"G2.4: Unchartered Crown oak felling triggers forest_eyre_trespass (TrialSim crime, Crown fine, axe/log seizure & NoticeFeed Woodreeve warrant)",
		"fine=%d cp seized=%dt trial_crimes=%d wanted=%s" % [
			int(eyre_res["fine_cp"]), int(eyre_res["confiscated_tons"]),
			int(trial_st1["active_crime_count"]), str(trial_st1["wanted"])])

	_digest_parts.append(["g2_ecology_eyre", RealmRng.to_hex64(charter_id), int(comp0_after["canopy_bp"]), int(comp2_after["canopy_bp"]), int(eyre_res["fine_cp"])])


# ===================================================================== Gate G3: Live C++ MatterSim Charcoal Clamp Slow-Pyrolysis vs Dry-Gale Wildfire

func _gate_g3_mattersim_charcoal_pyrolysis_vs_wildfire() -> void:
	print("\n[Gate G3] Live C++ MatterSim Charcoal Clamp Slow-Pyrolysis (380..480°C) vs Dry Summer Gale Wildfire Breakout (>= 850°C)")
	var ch := _make_live_chronicle(113)
	var fsim := FaunaEcologySim.new(WORLD_SEED + 11, 540, true)
	var nf := NoticeFeed.new(true)
	var sim := ForestryGlassworksSim.new(WORLD_SEED + 13, 4320, 115)
	sim.attach_fauna_sim(fsim)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch, fsim)
	var cids := sim.list_compartment_ids()

	sim.join_slot(0, 92001, "Collier Master Cedric", 2500, "hearthfolk")
	sim.join_slot(1, 92002, "Careless Collier Ulf", 2000, "clanfolk")

	# Charter & harvest cordwood for Slot 0, and give Slot 1 open-tract cordwood
	sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cids[0]})
	sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cids[0], "harvest_mode": "coppice_replant", "tons_requested": 16})
	sim.submit_command(1, &"forestry_harvest_woodland", {"compartment_id": cids[2], "harvest_mode": "coppice_replant", "tons_requested": 16})

	# Dry Summer Gale in live WeatherClimateSim!
	var w_gale := WeatherClimateSim.new(9921, "pine_upland", 720, true)
	w_gale.set_weather_override("heatwave", "Summer", 15, 340, 235, 220, 0, 2600, 0)

	# 1. Slot 0: Managed Turf-Sealed Clamp + Windbreak under Dry Gale -> Controlled Slow-Pyrolysis (380..480°C, 0 Wildfire!)
	var canopy0_before := int(sim.get_compartment(cids[0])["canopy_bp"])
	var pyro_ok := sim.submit_command(0, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[0],
		"cordwood_tons": 6,
		"turf_sealed": true,
		"windbreak_built": true,
	}, null, w_gale)
	var p_probe: Dictionary = pyro_ok.get("matter_probe", {})
	var peak_ctrl := int(p_probe.get("peak_temp_dc", 0))
	var canopy0_after := int(sim.get_compartment(cids[0])["canopy_bp"])

	_check(bool(pyro_ok["ok"]) and (not bool(pyro_ok["wildfire_breakout"])) \
			and peak_ctrl >= ForestryGlassworksSim.PYROLYSIS_MIN_DC \
			and peak_ctrl <= ForestryGlassworksSim.PYROLYSIS_MAX_DC \
			and int(p_probe.get("fire_cells", -1)) == 0 \
			and int(pyro_ok["charcoal_produced"]) >= 18 and int(pyro_ok["potash_produced"]) >= 6 \
			and canopy0_after == canopy0_before,
		"G3.1: Live C++ MatterSim turf-sealed charcoal clamp holds slow pyrolysis (380..480°C, 0 fire) & yields smelter charcoal + potash",
		"peak=%d.%d°C fire_cells=%d charcoal=+%d potash=+%d" % [
			peak_ctrl / 10, absi(peak_ctrl % 10), int(p_probe.get("fire_cells", 0)),
			int(pyro_ok["charcoal_produced"]), int(pyro_ok["potash_produced"])])

	# 2. Slot 1: Unsealed Clamp without Windbreak in Dry Summer Gale -> Live MatterSim Runaway Wildfire Breakout (>= 850°C)!
	var canopy2_before := int(sim.get_compartment(cids[2])["canopy_bp"])
	var wf_res := sim.submit_command(1, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[2],
		"cordwood_tons": 6,
		"turf_sealed": false,
		"windbreak_built": false,
	}, null, w_gale)
	var wf_probe: Dictionary = wf_res.get("matter_probe", {})
	var peak_wf := int(wf_probe.get("peak_temp_dc", 0))
	var canopy2_after := int(sim.get_compartment(cids[2])["canopy_bp"])
	var toasts_1 := nf.get_toasts(1)
	var has_fire_alarm := false
	for tv in toasts_1:
		if String((tv as Dictionary).get("text", "")).contains("CHARCOAL WILDFIRE BREAKOUT"):
			has_fire_alarm = true

	_check((not bool(wf_res["ok"])) and String(wf_res.get("error", "")) == "charcoal_wildfire_breakout" \
			and bool(wf_res["wildfire_breakout"]) and peak_wf >= ForestryGlassworksSim.WILDFIRE_BREAKOUT_MIN_DC \
			and int(wf_probe.get("fire_cells", 0)) > 0 \
			and int(wf_probe.get("adjacent_coppice_dc", 0)) >= 4000 \
			and canopy2_after < canopy2_before - 2000 and int(wf_res["charcoal_produced"]) == 0 \
			and has_fire_alarm,
		"G3.2: Dry-gale unsealed clamp triggers live C++ MatterSim wildfire breakout (>= 850°C), burns canopy & emits NoticeFeed fire alarm",
		"peak=%d.%d°C coppice=%d.%d°C fire_cells=%d canopy=%d->%d bp" % [
			peak_wf / 10, absi(peak_wf % 10), int(wf_probe.get("adjacent_coppice_dc", 0)) / 10,
			absi(int(wf_probe.get("adjacent_coppice_dc", 0)) % 10), int(wf_probe.get("fire_cells", 0)),
			canopy2_before, canopy2_after])

	# 3. Windbreak-Protected Unsealed Clamp vs Dry Summer Gale + Smelter Charcoal Stock Readiness for MiningFoundrySim!
	var wb_res := sim.submit_command(0, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[0],
		"cordwood_tons": 4,
		"turf_sealed": false,
		"windbreak_built": true,
	}, null, w_gale)
	var wb_probe: Dictionary = wb_res.get("matter_probe", {})
	var wb_peak := int(wb_probe.get("peak_temp_dc", 0))
	var s0_char := int(sim.get_slot_state(0)["charcoal_stock"])
	_check(bool(wb_res["ok"]) and (not bool(wb_res["wildfire_breakout"])) \
			and wb_peak >= ForestryGlassworksSim.PYROLYSIS_MIN_DC \
			and wb_peak <= ForestryGlassworksSim.PYROLYSIS_MAX_DC \
			and s0_char >= 28,
		"G3.3: Timber windbreak prevents dry-gale flame breakout & builds high-grade smelter charcoal stock",
		"wb_peak=%d.%d°C total_charcoal=%d" % [wb_peak / 10, absi(wb_peak % 10), s0_char])

	_digest_parts.append(["g3_pyro_wf", peak_ctrl, peak_wf, wb_peak, int(pyro_ok["charcoal_produced"]), canopy2_after])


# ===================================================================== Gate G4: Live C++ MatterSim Forest Glasshouse (>= 1100°C), Stained-Glass Panels & River Rafting

func _gate_g4_mattersim_glasshouse_rose_panels_and_river_rafting() -> void:
	print("\n[Gate G4] Live C++ MatterSim Forest Glasshouse (>= 1100°C), $i64 Stained-Glass Panels, Oak Knees & Spring Freshet vs Drought Rafting")
	var ch := _make_live_chronicle(113)
	var sim := ForestryGlassworksSim.new(WORLD_SEED + 29, 5760, 116)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	var cids := sim.list_compartment_ids()

	var ledger := ItemLedger.new(null, WORLD_SEED + 29, 116, 5760)
	ledger.join_player(0, 93001, "Master Glassmaker Hildegard", "Greenbough", "hearthfolk", 4000)
	sim.attach_item_ledger(ledger)
	sim.join_slot(0, 93001, "Master Glassmaker Hildegard", 4000, "hearthfolk")

	sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cids[0]})
	sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cids[0], "harvest_mode": "coppice_replant", "tons_requested": 24})
	sim.submit_command(0, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[0], "cordwood_tons": 8, "turf_sealed": true, "windbreak_built": true,
	})

	# 1. Negative Control: Unstoked / cold glasshouse furnace (< 1100°C) cleanly rejected!
	var cold_gl := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "ruby", "charcoal_units": 4, "potash_units": 2, "quartz_sand_units": 2,
		"bellows_stoked": false,
	})
	_check((not bool(cold_gl["ok"])) and String(cold_gl.get("error", "")) == "furnace_below_glass_melt_temp" \
			and int(cold_gl.get("peak_temp_dc", 99999)) < ForestryGlassworksSim.GLASSHOUSE_MELT_MIN_DC,
		"G4.1 NegControl: Unstoked cold glasshouse furnace (< 1100°C) rejected with furnace_below_glass_melt_temp",
		"cold_temp=%d.%d°C err=%s" % [int(cold_gl.get("peak_temp_dc", 0)) / 10, absi(int(cold_gl.get("peak_temp_dc", 0)) % 10), String(cold_gl.get("error", ""))])

	# 2. Live C++ MatterSim Forest Glasshouse (>= 1100°C) blows promoted $i64 Ruby & Cobalt Stained-Glass Rose Panels!
	var gl_ruby := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "ruby", "charcoal_units": 6, "potash_units": 3, "quartz_sand_units": 3,
	})
	var gl_cobalt := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "cobalt", "charcoal_units": 6, "potash_units": 3, "quartz_sand_units": 3,
	})
	var ruby_iid := int(gl_ruby.get("ledger_item_id", 0))
	var cobalt_iid := int(gl_cobalt.get("ledger_item_id", 0))
	var ruby_item: ItemModel = ledger.get_item(0, ruby_iid)
	var cobalt_item: ItemModel = ledger.get_item(0, cobalt_iid)
	var r_probe: Dictionary = gl_ruby.get("matter_probe", {})

	_check(bool(gl_ruby["ok"]) and bool(gl_cobalt["ok"]) \
			and int(r_probe.get("peak_temp_dc", 0)) >= ForestryGlassworksSim.GLASSHOUSE_MELT_MIN_DC \
			and int(r_probe.get("pot_temp_dc", 0)) >= ForestryGlassworksSim.GLASSHOUSE_MELT_MIN_DC \
			and ruby_iid > RealmRng.MAX_JSON_SAFE_INT and cobalt_iid > RealmRng.MAX_JSON_SAFE_INT \
			and ruby_item != null and ruby_item.promoted and cobalt_item != null and cobalt_item.promoted,
		"G4.2: Live C++ MatterSim Forest Glasshouse (>= 1100°C) mints promoted $i64 ItemLedger Ruby & Cobalt Stained-Glass Rose Panels",
		"temp=%d.%d°C ruby_q=%d cobalt_q=%d ruby_id=0x%s" % [
			int(r_probe.get("peak_temp_dc", 0)) / 10, absi(int(r_probe.get("peak_temp_dc", 0)) % 10),
			int(gl_ruby["quality"]), int(gl_cobalt["quality"]), RealmRng.to_hex64(ruby_iid).substr(0, 12)])

	# 3. Negative Control: Summer Drought Low-Water River Stage rejects heavy raft (`river_too_shallow`)!
	var w_drought := WeatherClimateSim.new(9931, "mixed_forest", 720, true)
	w_drought.set_weather_override("heatwave", "Summer", 15, 360, 110, 180, 0, 2400, 0)
	var oak_before_drought := int(sim.get_slot_state(0)["oak_timber_tons"])
	var raft_dry := sim.submit_command(0, &"forestry_float_timber_raft", {
		"compartment_id": cids[0], "timber_tons": 10, "season_oak_knees": true,
	}, ledger, w_drought)
	var oak_after_drought := int(sim.get_slot_state(0)["oak_timber_tons"])

	_check((not bool(raft_dry["ok"])) and String(raft_dry.get("error", "")) == "river_too_shallow" \
			and int(raft_dry.get("river_depth_mm", 9999)) < ForestryGlassworksSim.RAFT_MIN_RIVER_DEPTH_MM \
			and oak_after_drought == oak_before_drought,
		"G4.3 NegControl: Summer drought low-water rejects heavy timber raft cleanly with river_too_shallow (0 timber lost)",
		"depth=%d mm err=%s" % [int(raft_dry.get("river_depth_mm", 0)), String(raft_dry.get("error", ""))])

	# 4. Spring Freshet River Timber Rafting -> faster & cheaper than ox-wagons + mints promoted $i64 Seasoned Shipwright Oak Knees!
	var w_spring := WeatherClimateSim.new(9932, "mixed_forest", 720, true)
	w_spring.set_weather_override("rain", "Spring", 15, 115, 120, 210, 6200, 8200, 0)
	var raft_ok := sim.submit_command(0, &"forestry_float_timber_raft", {
		"compartment_id": cids[0], "timber_tons": 12, "season_oak_knees": true,
	}, ledger, w_spring)
	var knee_iid := int(raft_ok.get("knee_ledger_item_id", 0))
	var knee_item: ItemModel = ledger.get_item(0, knee_iid)

	# Verify exact ShipyardArmadaSim compatibility using seasoned_oak grade!
	var ship_spec: Dictionary = ShipyardArmadaSim.TIMBER_GRADES["seasoned_oak"]
	var acct := sim.verify_accounting_balance()

	_check(bool(raft_ok["ok"]) and String(raft_ok["river_stage"]) == "spring_freshet" \
			and int(raft_ok["savings_vs_wagon_cp"]) > 0 and int(raft_ok["travel_hours"]) <= 24 \
			and knee_iid > RealmRng.MAX_JSON_SAFE_INT and knee_item != null and knee_item.promoted \
			and int(ship_spec["integrity_mod_bp"]) == 1500 and (not bool(ship_spec["dry_rot_flaw"])) \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4: Spring freshet floats timber raft (cheaper/faster than wagons), mints promoted $i64 Seasoned Shipwright Oak Knees (0 cp drift)",
		"depth=%d mm saved=%d cp knees=%d knee_id=0x%s drift=%d cp" % [
			int(raft_ok["river_depth_mm"]), int(raft_ok["savings_vs_wagon_cp"]),
			int(raft_ok["knee_count"]), RealmRng.to_hex64(knee_iid).substr(0, 12), int(acct["drift_cp"])])

	# 5. Blow remaining jewel colors (emerald & amber) to prove all 4 Cathedral Crown Stained-Glass colors + 0 cp drift!
	var gl_em := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "emerald", "charcoal_units": 5, "potash_units": 2, "quartz_sand_units": 2,
	})
	var gl_am := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "amber", "charcoal_units": 5, "potash_units": 2, "quartz_sand_units": 2,
	})
	var acct4 := sim.verify_accounting_balance()
	_check(bool(gl_em["ok"]) and bool(gl_am["ok"]) \
			and int((sim.get_slot_state(0)["glass_panel_ids"] as Array).size()) == 4 \
			and bool(acct4["ok"]) and int(acct4["drift_cp"]) == 0,
		"G4.5: All 4 Cathedral Crown Stained-Glass colors (ruby, cobalt, emerald, amber) blown with 0 cp drift",
		"panels=4 treasury=%d cp drift=%d cp" % [int(acct4["crown_treasury_cp"]), int(acct4["drift_cp"])])

	_digest_parts.append(["g4_glass_raft", RealmRng.to_hex64(ruby_iid), RealmRng.to_hex64(knee_iid), int(raft_ok["savings_vs_wagon_cp"]), int(acct4["crown_treasury_cp"])])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation — Slot 0 Chartered Master Forester vs Slot 1 Illegal Poacher & Wildfire (ZERO Bleed!)")
	var ch := _make_live_chronicle(113)
	var fsim := FaunaEcologySim.new(WORLD_SEED + 41, 540, true)
	var tsim := _make_trial_sim(WORLD_SEED + 43)
	var nf := NoticeFeed.new(true)
	tsim.notice_feed = nf
	var ledger := ItemLedger.new(null, WORLD_SEED + 47, 117, 7200)
	ledger.join_player(0, 94001, "Master Forester Rowan", "Greenbough", "hearthfolk", 4500)
	ledger.join_player(1, 94002, "Poacher Fenris", "Greenbough", "clanfolk", 2400)

	var sim := ForestryGlassworksSim.new(WORLD_SEED + 47, 7200, 117)
	sim.attach_fauna_sim(fsim)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch, fsim)
	var cids := sim.list_compartment_ids()

	sim.join_slot(0, 94001, "Master Forester Rowan", 4500, "hearthfolk")
	sim.join_slot(1, 94002, "Poacher Fenris", 2400, "clanfolk")

	var w_spring := WeatherClimateSim.new(9951, "mixed_forest", 720, true)
	w_spring.set_weather_override("rain", "Spring", 15, 115, 110, 200, 5800, 8000, 0)
	var w_gale := WeatherClimateSim.new(9952, "pine_upland", 720, true)
	w_gale.set_weather_override("heatwave", "Summer", 15, 355, 240, 220, 0, 2300, 0)

	# Slot 0: Chartered Reserve -> Coppice/Replant -> Controlled Charcoal -> Stained Glass -> Spring Freshet Oak Knees Raft!
	sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cids[0]})
	sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cids[0], "harvest_mode": "coppice_replant", "tons_requested": 24})
	sim.submit_command(0, &"forestry_burn_charcoal_clamp", {"compartment_id": cids[0], "cordwood_tons": 6, "turf_sealed": true, "windbreak_built": true}, null, w_gale)
	var s0_glass := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "emerald", "charcoal_units": 6, "potash_units": 3, "quartz_sand_units": 3,
	})
	var s0_raft := sim.submit_command(0, &"forestry_float_timber_raft", {
		"compartment_id": cids[0], "timber_tons": 12, "season_oak_knees": true,
	}, ledger, w_spring)

	# Snapshot Slot 0 BEFORE Slot 1 commits illegal poaching & wildfire chaos!
	var s0_before := sim.get_slot_state(0)
	var comp0_before := sim.get_compartment(cids[0])
	var toasts_0_before := nf.get_toasts(0).size()

	# Slot 1: Illegal Poacher clear-cuts unchartered Crown Reserve Compartment 1 -> forest_eyre_trespass + Fauna Displacement!
	# Plus harvests cordwood on Compartment 2 and leaves unsealed clamp in Dry Gale -> Wildfire Breakout!
	var s1_poach := sim.submit_command(1, &"forestry_harvest_woodland", {
		"compartment_id": cids[1], "harvest_mode": "clear_cut", "tons_requested": 20,
	})
	sim.submit_command(1, &"forestry_harvest_woodland", {
		"compartment_id": cids[2], "harvest_mode": "coppice_replant", "tons_requested": 12,
	})
	var s1_wf := sim.submit_command(1, &"forestry_burn_charcoal_clamp", {
		"compartment_id": cids[2], "cordwood_tons": 6, "turf_sealed": false, "windbreak_built": false,
	}, null, w_gale)

	var s0_after := sim.get_slot_state(0)
	var s1_after := sim.get_slot_state(1)
	var comp0_after := sim.get_compartment(cids[0])
	var comp1_after := sim.get_compartment(cids[1])
	var toasts_0_after := nf.get_toasts(0).size()
	var trial_0 := tsim.get_slot_status(0)
	var trial_1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()

	var zero_bleed := (
		RealmRng.hash_variant(s0_before) == RealmRng.hash_variant(s0_after)
		and int(s0_after["eyre_trespass_count"]) == 0
		and int(s0_after["eyre_fines_paid_cp"]) == 0
		and int(s0_after["wildfire_incidents"]) == 0
		and (not bool(s0_after["axe_confiscated"]))
		and int(comp0_after["canopy_bp"]) == int(comp0_before["canopy_bp"])
		and bool(comp0_after["fauna_habitat_intact"])
		and toasts_0_after == toasts_0_before
		and int(trial_0["active_crime_count"]) == 0 and (not bool(trial_0["wanted"]))
	)
	var s1_penalized := (
		String(s1_poach.get("error", "")) == "forest_eyre_trespass"
		and String(s1_wf.get("error", "")) == "charcoal_wildfire_breakout"
		and int(s1_after["eyre_trespass_count"]) == 1
		and int(s1_after["wildfire_incidents"]) == 1
		and bool(s1_after["axe_confiscated"])
		and int(comp1_after["canopy_bp"]) < ForestryGlassworksSim.CLEARCUT_COLLAPSE_CEILING_BP
		and int(comp1_after["fauna_displaced_count"]) >= 2
		and int(trial_1["active_crime_count"]) >= 1 and bool(trial_1["wanted"])
	)
	_check(bool(s0_glass["ok"]) and bool(s0_raft["ok"]) and zero_bleed and s1_penalized and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.1: Slot 1 Eyre trespass, wildfire breakout & fauna collapse cause ZERO coin/fine/fire/notice bleed into Slot 0 (0 cp drift)",
		"s0_coin=%d s0_fines=%d s1_fines=%d s1_wf=%d drift=%d cp" % [
			int(s0_after["coin_cp"]), int(s0_after["eyre_fines_paid_cp"]),
			int(s1_after["eyre_fines_paid_cp"]), int(s1_after["wildfire_incidents"]), int(acct["drift_cp"])])

	# Verify Slot 0 promoted items never leak into Slot 1's ItemLedger!
	var s0_glass_iid := int(s0_glass["ledger_item_id"])
	var s0_knee_iid := int(s0_raft["knee_ledger_item_id"])
	_check(ledger.get_item(0, s0_glass_iid) != null and ledger.get_item(0, s0_knee_iid) != null \
			and ledger.get_item(1, s0_glass_iid) == null and ledger.get_item(1, s0_knee_iid) == null,
		"G5.2: Slot 0 promoted $i64 Stained-Glass Rose Panel & Seasoned Oak Knees strictly isolated from Slot 1 ItemLedger",
		"s0_items=%d s1_items=%d" % [ledger.list_items(0).size(), ledger.list_items(1).size()])

	_digest_parts.append(["g5_2p_iso", sim.state_hash(), int(s0_after["coin_cp"]), int(s1_after["coin_cp"])])


# ===================================================================== Gate G6: Lossless $i64 SaveGame Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(113)
	var sim := ForestryGlassworksSim.new(WORLD_SEED + 71, 8640, 118)
	var ledger := ItemLedger.new(null, WORLD_SEED + 71, 118, 8640)
	ledger.join_player(0, 95001, "Guildmaster Astrid", "Greenbough", "hearthfolk", 5000)
	ledger.join_player(1, 95002, "Poacher Jorn", "Greenbough", "clanfolk", 1800)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	var cids := sim.list_compartment_ids()

	sim.join_slot(0, 95001, "Guildmaster Astrid", 5000, "hearthfolk")
	sim.join_slot(1, 95002, "Poacher Jorn", 1800, "clanfolk")

	var w_spring := WeatherClimateSim.new(9971, "mixed_forest", 720, true)
	w_spring.set_weather_override("rain", "Spring", 15, 115, 110, 200, 5800, 8000, 0)

	sim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": cids[0]})
	sim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": cids[0], "harvest_mode": "coppice_replant", "tons_requested": 20})
	sim.submit_command(0, &"forestry_burn_charcoal_clamp", {"compartment_id": cids[0], "cordwood_tons": 6, "turf_sealed": true, "windbreak_built": true})
	var gl_res := sim.submit_command(0, &"forestry_blow_stained_glass", {
		"compartment_id": cids[0], "glass_color": "amber", "charcoal_units": 6, "potash_units": 3, "quartz_sand_units": 3,
	})
	var rf_res := sim.submit_command(0, &"forestry_float_timber_raft", {
		"compartment_id": cids[0], "timber_tons": 10, "season_oak_knees": true,
	}, ledger, w_spring)
	sim.submit_command(1, &"forestry_harvest_woodland", {"compartment_id": cids[1], "harvest_mode": "clear_cut", "tons_requested": 14})

	var orig_hash := sim.state_hash()
	var glass_id := int(gl_res["glass_id"])
	var glass_iid := int(gl_res["ledger_item_id"])
	var knee_iid := int(rf_res["knee_ledger_item_id"])

	# 1. Lossless $i64 JSON export_state_dict() / import_state_dict() round-trip!
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported, false)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := ForestryGlassworksSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()

	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash \
			and sim_json.world_seed == WORLD_SEED + 71 \
			and sim_json.glass_ledger.has(glass_id) \
			and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "forestry_glassworks_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_forestry_glassworks_test.rlmsav")
	if tmp_path == "realmgdx_forestry_glassworks_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://forestry_glassworks_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 71, 118, 8640)
	var unp := ForestryGlassworksSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: ForestryGlassworksSim = unp.get("sim", null)
	var glass_rt: ItemModel = restored_ledger.get_item(0, glass_iid)
	var knee_rt: ItemModel = restored_ledger.get_item(0, knee_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ForestryGlassworksSim.unpack_format3_envelope(bad_magic)
	var r_bc := ForestryGlassworksSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and glass_rt != null and glass_rt.item_id == glass_iid and glass_rt.promoted \
		and knee_rt != null and knee_rt.item_id == knee_iid and knee_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/forestry/**!
	var files := _list_gd_files("res://livelihoods/forestry")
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
		RealmRng.to_hex64(glass_iid),
		RealmRng.to_hex64(knee_iid),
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
