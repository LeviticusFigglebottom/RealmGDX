extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Thermal Mineral Bathhouses,
## Geothermal Sulfur Springs, Roman-Vaulted Hypocaust Spas & Plague-Closure Ordinances
## natively inside `game/world/baths/`.
##
## Run TWICE for 100% bit-identical SHA-256 BATHHOUSE_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://world/baths/tests/test_thermal_bathhouses_integrated.gd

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
	print("=== REALMGDX MEDIEVAL THERMAL MINERAL BATHHOUSES, HYPOCAUST SPAS & PLAGUE-CLOSURE GATE SUITE ===")

	ThermalBathhouseSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_and_mattersim_thermal_bands()
	_gate_g3_hygiene_and_plague_closure_ordinance()
	_gate_g4_spa_summit_bottling_trophies_and_accounting()
	_gate_g5_2p_coop_session_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("BATHHOUSE_DIGEST=%s" % digest)
	print("=== THERMAL BATHHOUSES GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 126) -> Object:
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


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Dioramas (9 Gates)

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Bathhouse CommandOps & 4 Steaming Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ThermalBathhouseSim.BATHHOUSE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"bath_host_spa_summit", {"site_id": 1})
	var bad_type := CommandOps.check_args(&"bath_stoke_boiler_pool", {
		"site_id": 1, "operation_mode": "thermal_pool_regulated", "boiler_fire_dc": "hot",
		"mixing_valve_open": true, "aqueduct_id": 0,
	})
	_check(cmds_ok and ThermalBathhouseSim.BATHHOUSE_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Bathhouse CommandOps registered & strict arg/type schemas enforced",
		"ops=%d missing_err=%s type_err=%s" % [ThermalBathhouseSim.BATHHOUSE_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var heraldry_ok := true

	for i in BathhouseVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = BathhouseVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := BathhouseVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9100 + i * 53, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], BathhouseVoxelBuilder.GROUND_PAD_DEPTH)
			var res := BathhouseVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if String(res.get("heraldry_blazon", "")).strip_edges() == "" or not bool(res.get("heraldry_rot_ok", false)):
				heraldry_ok = false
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
		var p_a := BathhouseVoxelBuilder.plan_for({"assembly_id": aid, "seed": 9100 + i * 53})
		var pad_a := _make_padded_volume(p_a["lot_size"], BathhouseVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := BathhouseVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], BathhouseVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := BathhouseVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-44s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and heraldry_ok,
		"G1.6: All 16 bathhouse voxel builds verified — shared palette < 255, 100%% RoT Heraldry & matte cloth §3.4",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(heraldry_ok)])

	# Negative Controls: injected floater, lot overflow & swaying linen bath-robe cloth MUST be caught!
	var nc_p := BathhouseVoxelBuilder.plan_for({"assembly_id": &"vaulted_roman_mineral_bath_hall", "seed": 9199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], BathhouseVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := BathhouseVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var water_id: int = pal.groups[&"bath_turquoise"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 72, nc_o.z + 94, water_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 30, water_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var robe_id := int((bad_pal.groups[&"robe_linen"] as Array)[0])
	(bad_entries[robe_id] as Array)[1] = 0.25
	var cloth_neg := BathhouseVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying linen bath-robe cloth caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Live C++ MatterSim Thermal Bands (6 Gates)

func _gate_g2_chronicle_and_mattersim_thermal_bands() -> void:
	print("\n[Gate G2] Live Chronicle Anchoring, HydropowerMills Aqueduct & Live C++ MatterSim Pool/Sauna/Scald/Cold Bands")
	var ch := _make_live_chronicle(126)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 3)
	tsim.notice_feed = nf

	var mills := HydropowerMillsSim.new(WORLD_SEED + 1, 1440 * 21, 126)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 91001, "Bath-Master Aurelius", 4000, "imperial")
	var aq_res := mills.construct_facility(0, 0, "stone_aqueduct", 10, "Imperial Spring Aqueduct")
	var aq_id := int(aq_res.get("facility_id", 0))

	var sim := ThermalBathhouseSim.new(WORLD_SEED, 1440 * 21, 126)
	sim.attach_notice_feed(nf)
	sim.attach_mills_sim(mills)
	sim.attach_trial_sim(tsim)
	var b_res := sim.bind_chronicle(ch)
	var sids := sim.list_site_ids()
	var archs_seen := {}
	var all_rot_ok := true
	for sid: int in sids:
		var sd := sim.get_site(sid)
		archs_seen[String(sd["archetype_id"])] = true
		if not bool(sd.get("guild_rot_ok", false)):
			all_rot_ok = false

	_check(bool(b_res["ok"]) and sids.size() >= 4 and all_rot_ok \
			and archs_seen.has("roman_hypocaust_thermae") and archs_seen.has("geothermal_sulfur_spa") \
			and archs_seen.has("nordic_birch_sauna_plunge") and archs_seen.has("civic_guild_bathhouse"),
		"G2.1: Live Chronicle bound across all 4 bathhouse archetypes with 100%% RoT Bath-Masters' Guild banners",
		"sites=%d archetypes=%d rot=%s" % [sids.size(), archs_seen.size(), str(all_rot_ok)])

	sim.join_slot(0, 91001, "Bath-Master Aurelius", 5200, "imperial")
	var roman_id := sids[0]
	var nordic_id := sids[2]
	var civic_id := sids[3]

	# 1. Regulated Copper Boiler + Open Cold-Spring Aqueduct Mixing Valve -> Live MatterSim 38.0–42.0°C Optimal!
	var w_mild := WeatherClimateSim.new(9111, "temperate_meadow", 1440 * 40, true)
	w_mild.set_weather_override("clear", "Spring", 12, 55, 180, 140, 0, 700, 0)
	var pool_opt := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": roman_id,
		"operation_mode": "thermal_pool_regulated",
		"boiler_fire_dc": 680,
		"mixing_valve_open": true,
		"aqueduct_id": aq_id,
	}, null, w_mild)
	var opt_dc := int(pool_opt["pool_temp_dc"])
	_check(bool(pool_opt["ok"]) and bool(pool_opt["bath_temp_optimal"]) \
			and (not bool(pool_opt["bath_scalding_hazard"])) and (not bool(pool_opt["bath_cold_stagnant"])) \
			and opt_dc >= ThermalBathhouseSim.POOL_OPTIMAL_MIN_DC and opt_dc <= ThermalBathhouseSim.POOL_OPTIMAL_MAX_DC \
			and int(pool_opt["peak_steam_cells"]) > 0 and bool(pool_opt["aqueduct_coupled"]),
		"G2.2: Live C++ MatterSim regulated boiler + cold-spring mixing holds 38.0–42.0°C with comfort steam & aqueduct inflow",
		"pool=%d.%d°C steam_cells=%d aqueduct_flow=%d L/s" % [
			opt_dc / 10, absi(opt_dc % 10), int(pool_opt["peak_steam_cells"]), int(pool_opt["aqueduct_flow_ls"])])

	# 2. Live C++ MatterSim Nordic River-Stone Sauna (80–90°C) + Snow-Fed Cold Plunge (1–5°C)!
	var w_winter := WeatherClimateSim.new(9112, "pine_upland", 1440 * 285, true)
	w_winter.set_weather_override("snow", "Winter", 15, 92, 290, -60, 4800, 160, 0)
	var sauna_res := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": nordic_id,
		"operation_mode": "nordic_sauna_plunge",
		"boiler_fire_dc": 850,
		"mixing_valve_open": true,
		"aqueduct_id": 0,
	}, null, w_winter)
	var s_dc := int(sauna_res["sauna_temp_dc"])
	var p_dc := int(sauna_res["plunge_temp_dc"])
	_check(bool(sauna_res["ok"]) and bool(sauna_res["bath_temp_optimal"]) \
			and s_dc >= ThermalBathhouseSim.SAUNA_OPTIMAL_MIN_DC and s_dc <= ThermalBathhouseSim.SAUNA_OPTIMAL_MAX_DC \
			and p_dc >= ThermalBathhouseSim.COLD_PLUNGE_MIN_DC and p_dc <= ThermalBathhouseSim.COLD_PLUNGE_MAX_DC \
			and int(sauna_res["sauna_steam_cells"]) > 0 and int(sauna_res["plunge_ice_cells"]) > 0,
		"G2.3: Live C++ MatterSim Nordic sauna holds 80–90°C with steam paired with icy 1–5°C snow-fed cold plunge",
		"sauna=%d.%d°C (steam=%d) plunge=%d.%d°C (ice=%d)" % [
			s_dc / 10, absi(s_dc % 10), int(sauna_res["sauna_steam_cells"]),
			p_dc / 10, absi(p_dc % 10), int(sauna_res["plunge_ice_cells"])])

	# 3. Negative Control 1: Overfired Boiler Without Mixing -> >= 78.0°C (`bath_scalding_hazard = true`, shut for negligence!)
	var scald_res := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": civic_id,
		"operation_mode": "overfired_boiler_unmixed",
		"boiler_fire_dc": 1520,
		"mixing_valve_open": false,
		"aqueduct_id": 0,
	}, null, w_mild)
	var sc_dc := int(scald_res["pool_temp_dc"])
	_check(bool(scald_res["ok"]) and bool(scald_res["bath_scalding_hazard"]) and (not bool(scald_res["bath_temp_optimal"])) \
			and sc_dc >= ThermalBathhouseSim.POOL_SCALDING_HAZARD_DC and int(scald_res["peak_steam_cells"]) > 0 \
			and bool(scald_res["shut_for_negligence"]),
		"G2.4 NegControl: Overfired unmixed copper boiler drives live MatterSim pool >= 78°C (bath_scalding_hazard + shut for negligence)",
		"pool=%d.%d°C steam_burst=%d fine=%d cp" % [
			sc_dc / 10, absi(sc_dc % 10), int(scald_res["peak_steam_cells"]), int(scald_res["negligence_fine_cp"])])

	# 4. Negative Control 2: Unheated/Clogged Winter Inflow -> < 18.0°C (`bath_cold_stagnant = true`, patrons depart!)
	var cold_res := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": civic_id,
		"operation_mode": "unheated_winter_clogged",
		"boiler_fire_dc": 90,
		"mixing_valve_open": false,
		"aqueduct_id": 0,
	}, null, w_winter)
	var cl_dc := int(cold_res["pool_temp_dc"])
	_check(bool(cold_res["ok"]) and bool(cold_res["bath_cold_stagnant"]) and (not bool(cold_res["bath_temp_optimal"])) \
			and cl_dc < ThermalBathhouseSim.POOL_COLD_STAGNANT_DC and bool(cold_res["patrons_departed"]),
		"G2.5 NegControl: Unheated/clogged winter inflow drops live MatterSim pool < 18°C (bath_cold_stagnant + patrons depart)",
		"pool=%d.%d°C patrons_departed=%s" % [cl_dc / 10, absi(cl_dc % 10), str(cold_res["patrons_departed"])])

	# 5. Negative Control 3: Stagnant unwashed bathwater inspected -> TrialSim `unwashed_water_filth_scandal`!
	var filth_res := sim.submit_command(0, &"bath_apply_plague_order", {
		"site_id": civic_id,
		"town_id": 0,
		"keeper_action": "inspect_unwashed_water",
		"patron_count": 10,
	})
	_check(bool(filth_res["ok"]) and (not bool(filth_res["clean_passed"])) \
			and String(filth_res["hazard"]) == "unwashed_water_filth_scandal" \
			and int(filth_res["fine_cp"]) == ThermalBathhouseSim.FILTH_SCANDAL_FINE_CP and bool(filth_res["trial_coupled"]),
		"G2.6 NegControl: Stagnant unsoaped stews prosecuted via live TrialSim (unwashed_water_filth_scandal)",
		"fine=%d cp verdict=%s" % [int(filth_res["fine_cp"]), String(filth_res["trial_verdict"])])

	_digest_parts.append(["g2_thermal", opt_dc, s_dc, p_dc, sc_dc, cl_dc, int(filth_res["fine_cp"])])


# ===================================================================== Gate G3: Hygiene (-40% Filth / +35% Recovery) vs Plague-Closure Ordinance (5 Gates)

func _gate_g3_hygiene_and_plague_closure_ordinance() -> void:
	print("\n[Gate G3] Healthy Castile-Soap/Aqueduct Hygiene (-40% Filth, +35% Recovery) vs Active Plague-Closure Ordinance & 410 cp Defiance")
	var ch := _make_live_chronicle(126)
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim(WORLD_SEED + 10)
	tsim.notice_feed = nf
	var fns := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, 126, null, nf)
	fns.register_slot(0)
	fns.register_slot(1)
	var nst0 := fns.ensure_slot(0)
	nst0["cleanliness"] = 35.0
	nst0["fatigue"] = 60.0
	fns.expose_slot(0, "wound_rot", 1.0, 1440 * 21, 101)

	var mills := HydropowerMillsSim.new(WORLD_SEED + 11, 1440 * 21, 126)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 92001, "Bath-Master Lucia", 4000, "imperial")
	var aq_res := mills.construct_facility(0, 0, "stone_aqueduct", 12, "Thermae Spring Aqueduct")
	var aq_id := int(aq_res.get("facility_id", 0))

	var chand := ChandlersPerfumerySim.new(WORLD_SEED + 12, 1440 * 21, 126)
	chand.bind_chronicle(ch)
	chand.join_slot(0, 92001, "Bath-Master Lucia", 4000, "imperial")
	(chand.slots[0] as Dictionary)["botanical_stock"]["damask_rose"] = 4
	chand.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": chand.workshop_order[0], "olive_oil_doses": 2, "wood_ash_doses": 2,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": 0,
	})
	chand.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": chand.workshop_order[0], "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	var plague := PlagueMedicineSim.new(WORLD_SEED + 13, 1440 * 21, 126)
	plague.bind_trade_network(ch)
	var town_id := plague.list_town_ids()[0]
	(plague.towns[town_id] as Dictionary)["ward_contamination_bp"] = 5000
	(plague.towns[town_id] as Dictionary)["sanitation_bp"] = 2000

	var sim := ThermalBathhouseSim.new(WORLD_SEED, 1440 * 21, 126)
	sim.attach_notice_feed(nf)
	sim.attach_mills_sim(mills)
	sim.attach_chandlers_sim(chand)
	sim.attach_plague_sim(plague)
	sim.attach_needs_sim(fns)
	sim.attach_trial_sim(tsim)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 92001, "Bath-Master Lucia", 5000, "imperial")
	sim.join_slot(1, 92002, "Defiant Keeper Corvus", 3600, "clanfolk")

	var sids := sim.list_site_ids()
	var bath_id := sids[0]

	# 1. Healthy non-plague season: Castile soap + rose-water steam + aqueduct turnover!
	var inf_res := sim.submit_command(0, &"bath_infuse_soap_steam", {
		"site_id": bath_id,
		"soap_loaves": 3,
		"rose_water_doses": 2,
		"town_id": town_id,
		"aqueduct_id": aq_id,
	})
	_check(bool(inf_res["ok"]) and bool(inf_res["aqueduct_coupled"]) \
			and bool(inf_res["chandlers_soap_coupled"]) and bool(inf_res["chandlers_rose_coupled"]),
		"G3.1: Live HydropowerMills stone aqueduct + Chandlers Castile soap loaves & Damask rose-water steam coupled",
		"aqueduct=%d L/s soap=%s rose=%s" % [
			int(inf_res["aqueduct_flow_ls"]), str(inf_res["chandlers_soap_coupled"]), str(inf_res["chandlers_rose_coupled"])])

	# Verify exact -40% filth reduction (5000 -> 3000 bp), R0 lowered, and +35% fatigue/wound recovery in FullNeedsDiseaseSim!
	var fat_before := int(inf_res["fatigue_before_x10"])
	var fat_after := int(inf_res["fatigue_after_x10"])
	_check(int(inf_res["filth_reduction_bp"]) == 4000 and int(inf_res["contam_before_bp"]) == 5000 \
			and int(inf_res["contam_after_bp"]) == 3000 and int(inf_res["r0_after_bp"]) < int(inf_res["r0_before_bp"]) \
			and int(inf_res["recovery_boost_bp"]) == 3500 and bool(inf_res["needs_coupled"]) \
			and int(inf_res["cleanliness_after"]) == 100 and fat_after == 390 and bool(inf_res["wound_rot_cleared"]),
		"G3.2: Clean Castile-soaped bathhouse cuts live PlagueMedicine filth -40%% (lowers R0) & boosts FullNeeds recovery +35%%",
		"contam=5000->%d bp R0=%d->%d bp fatigue=%d->%d wound_rot_cleared=%s" % [
			int(inf_res["contam_after_bp"]), int(inf_res["r0_before_bp"]), int(inf_res["r0_after_bp"]),
			fat_before, fat_after, str(inf_res["wound_rot_cleared"])])

	# 2. Seed ACTIVE Crimson Plague Outbreak in PlagueMedicineSim!
	plague.seed_outbreak(town_id, "crimson_plague", 24)

	# 2a. Slot 0 voluntarily obeys Bathhouse Plague-Closure Ordinance -> 0 fines, contagion contained!
	var bath_c_sid := int(sim.get_site(bath_id)["chronicle_settlement_id"])
	var obey_res := sim.submit_command(0, &"bath_apply_plague_order", {
		"site_id": bath_id,
		"town_id": town_id,
		"keeper_action": "obey_plague_closure",
		"patron_count": 0,
	})
	var has_proc := false
	var all_n0: Array = []
	all_n0.append_array(nf.get_toasts(0))
	all_n0.append_array(nf.get_pending_toasts(0))
	all_n0.append_array(nf.get_journal(0))
	all_n0.append_array(nf.get_notice_board(0, bath_c_sid))
	for tv in all_n0:
		if String((tv as Dictionary).get("text", "")).contains("PLAGUE-CLOSURE ORDINANCE"):
			has_proc = true
	_check(bool(obey_res["ok"]) and bool(obey_res["compliant"]) and bool(obey_res["closed_for_plague"]) \
			and (not bool(obey_res["bathhouse_plague_super_spreader"])) and int(obey_res["fine_cp"]) == 0 \
			and int(obey_res["new_contagion_cases"]) == 0 and bool(obey_res["sir_conserved"]) and has_proc,
		"G3.3: Obeying active-plague Bathhouse Closure Ordinance incurs 0 fines, contains contagion & posts Alderman Proclamation",
		"fine=0 cp new_cases=%d sir_ok=%s" % [int(obey_res["new_contagion_cases"]), str(obey_res["sir_conserved"])])

	# 2b. Negative Control: Slot 1 secretly operates crowded bathhouse in defiance -> super-spreader + 410 cp TrialSim + Padlock + Warrant!
	var defy_res := sim.submit_command(1, &"bath_apply_plague_order", {
		"site_id": bath_id,
		"town_id": town_id,
		"keeper_action": "defy_secret_opening",
		"patron_count": 36,
	})
	var has_warrant := false
	var all_n1: Array = []
	all_n1.append_array(nf.get_toasts(1))
	all_n1.append_array(nf.get_pending_toasts(1))
	all_n1.append_array(nf.get_journal(1))
	all_n1.append_array(nf.get_notice_board(1, bath_c_sid))
	for tv in all_n1:
		if String((tv as Dictionary).get("text", "")).contains("QUARANTINE WARRANT"):
			has_warrant = true
	var t_stat1 := tsim.get_slot_status(1)
	_check(bool(defy_res["ok"]) and (not bool(defy_res["compliant"])) and bool(defy_res["bathhouse_plague_super_spreader"]) \
			and String(defy_res["hazard"]) == "plague_closure_defiance" and int(defy_res["fine_cp"]) == 410 \
			and bool(defy_res["padlocked"]) and int(defy_res["new_contagion_cases"]) >= 12 \
			and int(defy_res["infected_after"]) > int(defy_res["infected_before"]) and bool(defy_res["sir_conserved"]) \
			and bool(defy_res["needs_pox_contracted"]) and bool(defy_res["trial_coupled"]) \
			and int(t_stat1["completed_trials"]) >= 1 and has_warrant,
		"G3.4 NegControl: Defying Plague Closure spikes PlagueMedicine contagion (super-spreader), 410 cp TrialSim fine, padlock & Warrant",
		"cases=%d->%d (+%d) fine=%d cp verdict=%s padlocked=%s" % [
			int(defy_res["infected_before"]), int(defy_res["infected_after"]), int(defy_res["new_contagion_cases"]),
			int(defy_res["fine_cp"]), String(defy_res["trial_verdict"]), str(defy_res["padlocked"])])

	# 2c. Negative Control: Padlocked & plague-closed bathhouses strictly reject reopening/stoking!
	var rej_closed := sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": bath_id, "operation_mode": "thermal_pool_regulated", "boiler_fire_dc": 680,
		"mixing_valve_open": true, "aqueduct_id": aq_id,
	})
	var rej_padlock := sim.submit_command(1, &"bath_host_spa_summit", {
		"site_id": bath_id, "dynasty_house_id": 0, "rival_house_id": 0, "guest_lords": 4,
	})
	_check((not bool(rej_closed["ok"])) and String(rej_closed.get("error", "")) == "bathhouse_closed_under_plague_ordinance" \
			and (not bool(rej_padlock["ok"])) and String(rej_padlock.get("error", "")) == "bathhouse_padlocked_by_magistrate",
		"G3.5 NegControl: Plague-closed & padlocked bathhouses strictly block boiler stoking & royal summits",
		"closed_err=%s padlock_err=%s" % [String(rej_closed.get("error", "")), String(rej_padlock.get("error", ""))])

	_digest_parts.append([
		"g3_hygiene_plague",
		int(inf_res["contam_after_bp"]),
		int(inf_res["r0_after_bp"]),
		fat_after,
		int(defy_res["new_contagion_cases"]),
		int(defy_res["fine_cp"]),
	])


# ===================================================================== Gate G4: Royal Spa Summits (+1800 bp), Sulfur Bottling, 3 Trophies & 0 cp Drift (4 Gates)

func _gate_g4_spa_summit_bottling_trophies_and_accounting() -> void:
	print("\n[Gate G4] Royal Spa-Town Diplomatic Summit (+1800 bp NobleDynastySim), Sulfur Bottling, 3 $i64 Trophies & 0 cp Conservation")
	var ch := _make_live_chronicle(126)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 126, 1440 * 21)
	ledger.join_player(0, 93001, "Imperial Bath-Master Valeria", "Aquae Solis", "imperial", 5500)

	var dyn := NobleDynastySim.new(WORLD_SEED + 21, 1440 * 21, 126)
	dyn.join_slot(0, 93001, "Imperial Bath-Master Valeria", 4000, "imperial")
	var h1_res := dyn.register_house({"name": "House Valerius of Aquae", "culture_id": "imperial", "owner_slot": 0, "prestige_bp": 6000})
	var h2_res := dyn.register_house({"name": "House Nordheim of the March", "culture_id": "hearthfolk", "owner_slot": -1, "prestige_bp": 5800})
	var h1_id := int(h1_res["house_id"])
	var h2_id := int(h2_res["house_id"])

	var sim := ThermalBathhouseSim.new(WORLD_SEED, 1440 * 21, 126)
	sim.attach_notice_feed(nf)
	sim.attach_dynasty_sim(dyn)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 93001, "Imperial Bath-Master Valeria", 5500, "imperial")

	var sids := sim.list_site_ids()
	var roman_id := sids[0]
	var sulfur_id := sids[1]

	# 1. Host Royal Spa-Town Diplomatic Summit -> +1800 bp NobleDynastySim treaty standing & prestige!
	var sum_res := sim.submit_command(0, &"bath_host_spa_summit", {
		"site_id": roman_id,
		"dynasty_house_id": h1_id,
		"rival_house_id": h2_id,
		"guest_lords": 6,
	}, ledger)
	var h1_after := int(dyn.get_house(h1_id)["prestige_bp"])
	var h2_after := int(dyn.get_house(h2_id)["prestige_bp"])
	_check(bool(sum_res["ok"]) and bool(sum_res["dynasty_coupled"]) \
			and int(sum_res["standing_delta_bp"]) == 1800 and h1_after == 7800 and h2_after == 7600,
		"G4.1: Royal Spa-Town Diplomatic Summit lifts live NobleDynastySim treaty standing +1800 bp across rival houses",
		"host=6000->%d bp rival=5800->%d bp honorarium=+%d cp" % [h1_after, h2_after, int(sum_res["honorarium_cp"])])

	# 2. Bottle Geothermal Sulfur Mineral Salts -> exact copper revenue & Mineral Spring Bottling Patent!
	var bot_res := sim.submit_command(0, &"bath_bottle_sulfur_salts", {
		"site_id": sulfur_id,
		"bottle_count": 10,
		"mineral_grade": "royal_sulfur_crystal",
	}, ledger)
	_check(bool(bot_res["ok"]) and int(bot_res["bottle_count"]) == 10 and int(bot_res["revenue_cp"]) == 360 \
			and int(bot_res["bottling_patent_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G4.2: Geothermal sulfur-salt bottling earns exact copper revenue & seals Mineral Spring Bottling Patent",
		"flasks=%d rev=+%d cp patent=$i64:%s" % [
			int(bot_res["bottle_count"]), int(bot_res["revenue_cp"]), RealmRng.to_hex64(int(bot_res["bottling_patent_item_id"]))])

	# 3. Verify ALL 3 promoted $i64 ItemLedger trophies!
	var st0 := sim.get_slot_state(0)
	var ch_iid := int(st0["guild_charter_item_id"])
	var pt_iid := int(st0["bottling_patent_item_id"])
	var dd_iid := int(st0["lion_spout_deed_item_id"])
	var ch_item := ledger.get_item(0, ch_iid)
	var pt_item := ledger.get_item(0, pt_iid)
	var dd_item := ledger.get_item(0, dd_iid)
	_check(ch_iid > RealmRng.MAX_JSON_SAFE_INT and pt_iid > RealmRng.MAX_JSON_SAFE_INT and dd_iid > RealmRng.MAX_JSON_SAFE_INT \
			and ch_item != null and ch_item.promoted and pt_item != null and pt_item.promoted and dd_item != null and dd_item.promoted,
		"G4.3: All 3 promoted $i64 ItemLedger trophies minted (Guild Charter, Mineral Bottling Patent, Bronze Lion-Spout Deed)",
		"charter=%s patent=%s deed=%s" % [RealmRng.to_hex64(ch_iid), RealmRng.to_hex64(pt_iid), RealmRng.to_hex64(dd_iid)])

	# 4. Exact $i64 copper accounting conservation (`0 cp` drift!)
	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4: Exact $i64 copper accounting conservation verified (0 cp drift across summit, bottling & Crown charters)",
		"drift=%d cp rev=%d cp charters=%d cp vendor=%d cp" % [
			int(acct["drift_cp"]), int(acct["total_gross_revenue_cp"]),
			int(acct["crown_charter_treasury_cp"]), int(acct["vendor_sink_cp"])])

	_digest_parts.append([
		"g4_summit_trophies",
		h1_after, h2_after,
		int(bot_res["revenue_cp"]),
		RealmRng.to_hex64(ch_iid), RealmRng.to_hex64(pt_iid), RealmRng.to_hex64(dd_iid),
		int(acct["drift_cp"]),
	])


# ===================================================================== Gate G5: Strict 2-Player Co-op GameSession / PlayerSlots / CommandBus Isolation (3 Gates)

func _gate_g5_2p_coop_session_isolation() -> void:
	print("\n[Gate G5] Strict 2-Player Co-op GameSession / PlayerSlots / CommandBus Isolation (0 Leakage)")
	var ch := _make_live_chronicle(126)
	var session := GameSession.new(WORLD_SEED, "world-bathhouses-2p", true)
	var sim := ThermalBathhouseSim.new(WORLD_SEED, 1440 * 21, 126)
	var ledger := ItemLedger.new(null, WORLD_SEED, 126, 1440 * 21)
	var tsim := _make_trial_sim(WORLD_SEED + 33)
	tsim.notice_feed = session.notice_feed

	sim.attach_notice_feed(session.notice_feed)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.bind_chronicle(ch)
	session.register_subsystem("item_ledger", ledger)
	session.register_subsystem("thermal_bathhouses", sim)

	var s0 := session.join_slot(95001, 1001, 0)
	var s1 := session.join_slot(95002, 1001, 1)
	var sids := sim.list_site_ids()
	var roman_id := sids[0]

	var dispatched: Array = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatched.append(sim.execute_command(cmd, ledger))

	# Slot 0 regulates optimal 40°C pool via canonical CommandBus!
	var c0 := GameCommand.make(95001, &"bath_stoke_boiler_pool", {
		"site_id": roman_id, "operation_mode": "thermal_pool_regulated", "boiler_fire_dc": 680,
		"mixing_valve_open": true, "aqueduct_id": 0,
	}, s0, 1)
	var err0 := session.bus.submit(c0)

	# Cross-slot actor spoofing attempt (Slot 1 submitting with Slot 0's actor ID) MUST be blocked by CommandBus!
	var spoof_cmd := GameCommand.make(95001, &"bath_bottle_sulfur_salts", {
		"site_id": roman_id, "bottle_count": 4, "mineral_grade": "royal_sulfur_crystal",
	}, s1, 1)
	var spoof_err := session.bus.submit(spoof_cmd)
	session.bus.flush()

	_check(s0 == 0 and s1 == 1 and err0 == "" and spoof_err != "" and dispatched.size() == 1 and bool((dispatched[0] as Dictionary)["bath_temp_optimal"]),
		"G5.1: GameSession/PlayerSlots/CommandBus routes slot-scoped bath ops & blocks cross-slot actor spoofing",
		"spoof_err=%s dispatched=%d" % [spoof_err, dispatched.size()])

	# Freeze Slot 0 hash BEFORE Slot 1 suffers every negative control on the SAME bathhouse site_id!
	var slot0_hash_before := sim.slot_hash(s0)
	var slot0_site_before := RealmRng.hash_variant(sim.get_slot_site_state(s0, roman_id))

	# Slot 1 overfires boiler (scalding negligence), hits cold stagnant, AND defies plague closure (410 cp + padlock)!
	sim.submit_command(s1, &"bath_stoke_boiler_pool", {
		"site_id": roman_id, "operation_mode": "overfired_boiler_unmixed", "boiler_fire_dc": 1520,
		"mixing_valve_open": false, "aqueduct_id": 0,
	}, ledger)
	sim.submit_command(s1, &"bath_apply_plague_order", {
		"site_id": roman_id, "town_id": 0, "keeper_action": "defy_secret_opening", "patron_count": 30,
	}, ledger)

	var slot0_hash_after := sim.slot_hash(s0)
	var slot0_site_after := RealmRng.hash_variant(sim.get_slot_site_state(s0, roman_id))
	_check(slot0_hash_before == slot0_hash_after and slot0_site_before == slot0_site_after \
			and int(sim.get_slot_state(s0)["plague_defiance_convictions"]) == 0 \
			and int(sim.get_slot_state(s1)["plague_defiance_convictions"]) == 1 \
			and bool(sim.get_slot_site_state(s1, roman_id)["padlocked"]) \
			and not bool(sim.get_slot_site_state(s0, roman_id)["padlocked"]),
		"G5.2: Strict 2P Co-op isolation — Slot 1 scalding & 410 cp plague-closure padlock cause ZERO leakage to Slot 0",
		"slot0_unchanged=%s slot1_padlocked=%s" % [
			str(slot0_hash_before == slot0_hash_after), str(sim.get_slot_site_state(s1, roman_id)["padlocked"])])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.3: 2-Player Co-op accounting conservation strictly 0 cp drift across both slots",
		"drift=%d cp slot0_coin=%d slot1_coin=%d" % [
			int(acct["drift_cp"]), int(sim.get_slot_state(s0)["coin_cp"]), int(sim.get_slot_state(s1)["coin_cp"])])

	_digest_parts.append(["g5_2p", slot0_hash_after, sim.slot_hash(s1), int(acct["drift_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Export/Import + Format-3 .rlmsav + Static Hygiene (3 Gates)

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict/import_state_dict, SaveGame Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(126)
	var ledger := ItemLedger.new(null, WORLD_SEED + 77, 126, 1440 * 21)
	ledger.join_player(0, 96001, "Arch-Bathmaster Cassia", "Aquae Aurelia", "imperial", 5800)
	var sim := ThermalBathhouseSim.new(WORLD_SEED + 77, 1440 * 21, 126)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 96001, "Arch-Bathmaster Cassia", 5800, "imperial")

	var sids := sim.list_site_ids()
	sim.submit_command(0, &"bath_stoke_boiler_pool", {
		"site_id": sids[0], "operation_mode": "thermal_pool_regulated", "boiler_fire_dc": 680,
		"mixing_valve_open": true, "aqueduct_id": 0,
	}, ledger)
	sim.submit_command(0, &"bath_infuse_soap_steam", {
		"site_id": sids[0], "soap_loaves": 2, "rose_water_doses": 2, "town_id": 0,
	}, ledger)
	var su := sim.submit_command(0, &"bath_host_spa_summit", {
		"site_id": sids[0], "dynasty_house_id": 0, "rival_house_id": 0, "guest_lords": 5,
	}, ledger)
	var bt := sim.submit_command(0, &"bath_bottle_sulfur_salts", {
		"site_id": sids[1], "bottle_count": 8, "mineral_grade": "royal_sulfur_crystal",
	}, ledger)

	var charter_iid := int(su["guild_charter_item_id"])
	var deed_iid := int(su["lion_spout_deed_item_id"])
	var patent_iid := int(bt["bottling_patent_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Direct export_state_dict() / import_state_dict() round-trip + corrupt schema rejection
	var exp_d := sim.export_state_dict()
	var sim_copy := ThermalBathhouseSim.new()
	var imp_ok := sim_copy.import_state_dict(exp_d)
	var imp_bad := sim_copy.import_state_dict({"format": "wrong-format/99", "schema_version": 99})
	_check(bool(imp_ok["ok"]) and sim_copy.state_hash() == orig_hash and (not bool(imp_bad["ok"])),
		"G6.1: Lossless $i64 export_state_dict()/import_state_dict() bit-identical SHA-256 + corrupt schema rejected",
		"hash=%s... bad_err=%s" % [orig_hash.substr(0, 16), String(imp_bad.get("error", ""))])

	# 2. SaveGame Format-3 .rlmsav disk write/read round-trip + bad-magic & bad-CRC32 rejection!
	var env_res := sim.pack_format3_envelope(ledger, "thermal_bathhouses_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_thermal_bathhouses_test.rlmsav")
	if tmp_path == "realmgdx_thermal_bathhouses_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://thermal_bathhouses_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 77, 126, 1440 * 21)
	var unp := ThermalBathhouseSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: ThermalBathhouseSim = unp.get("sim", null)
	var ch_rt: ItemModel = restored_ledger.get_item(0, charter_iid)
	var dd_rt: ItemModel = restored_ledger.get_item(0, deed_iid)
	var pt_rt: ItemModel = restored_ledger.get_item(0, patent_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ThermalBathhouseSim.unpack_format3_envelope(bad_magic)
	var r_bc := ThermalBathhouseSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and ch_rt != null and ch_rt.item_id == charter_iid and ch_rt.promoted \
		and dd_rt != null and dd_rt.item_id == deed_iid and dd_rt.promoted \
		and pt_rt != null and pt_rt.item_id == patent_iid and pt_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/world/baths/**!
	var files := _list_gd_files("res://world/baths")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save_" + "state|load_" + "state)\\s*\\(")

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
				hits.append("forbidden_save_fn:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(charter_iid),
		RealmRng.to_hex64(deed_iid),
		RealmRng.to_hex64(patent_iid),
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
		@warning_ignore("integer_division")
		var cy := rem / stride_y
		rem -= cy * stride_y
		@warning_ignore("integer_division")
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
