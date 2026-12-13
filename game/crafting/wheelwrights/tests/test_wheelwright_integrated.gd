extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Wheelwrights,
## Heated Iron-Tire Shrink-Fitting, Sprung Royal Coaches, Heavy Caravan Wains &
## Siege Gun-Carriages natively inside `game/crafting/wheelwrights/`.
##
## Run TWICE for 100% bit-identical SHA-256 WHEELWRIGHT_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://crafting/wheelwrights/tests/test_wheelwright_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7401740174017401  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL WHEELWRIGHTS, IRON-TIRE SHRINK-FITTING, COACHES & SIEGE CARRIAGES GATE SUITE ===")

	WheelwrightCarriageSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_and_forestry_seasoned_timber()
	_gate_g3_mattersim_iron_tire_shrink_fitting()
	_gate_g4_four_carriage_classes_and_live_couplings()
	_gate_g5_crown_broad_wheel_turnpike_ordinance()
	_gate_g6_2p_coop_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("WHEELWRIGHT_DIGEST=%s" % digest)
	print("=== WHEELWRIGHT GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 131) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


func _build_set_of_wheels(
	sim: WheelwrightCarriageSim,
	slot: int,
	workshop_idx: int,
	wheel_class: String,
	count: int,
	rim_width_in_d: int,
	ctx: Dictionary,
	run_live_matter: bool = false
) -> Array[int]:
	var ids: Array[int] = []
	for _i in range(count):
		var a := sim.submit_command(slot, &"wheelwright_assemble_wheel", {
			"workshop_index": workshop_idx,
			"wheel_class": wheel_class,
			"elm_seasoning_months": 42,
			"rim_width_in_d": rim_width_in_d,
		}, ctx)
		if not bool(a.get("ok", false)):
			return []
		var wid := int(a["wheel_id"])
		var s := sim.submit_command(slot, &"wheelwright_shrink_fit_tire", {
			"wheel_id": wid,
			"hoop_temp_dc": 7600,
			"quench_delay_sec": 3,
			"run_live_matter": run_live_matter,
		}, ctx)
		if not bool(s.get("ok", false)):
			return []
		ids.append(wid)
	return ids


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Wheelwright CommandOps & 4 Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in WheelwrightCarriageSim.WHEELWRIGHT_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"wheelwright_shrink_fit_tire", {"wheel_id": 1})
	var bad_type_err := CommandOps.check_args(&"wheelwright_shrink_fit_tire", {"wheel_id": "not_int", "hoop_temp_dc": 7600, "quench_delay_sec": 3})
	_check(cmds_ok and WheelwrightCarriageSim.WHEELWRIGHT_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Wheelwright CommandOps registered & strict arg/type schema enforced",
		"ops=%d missing_err=%s type_err=%s" % [WheelwrightCarriageSim.WHEELWRIGHT_COMMANDS.size(), missing_err, bad_type_err])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true

	for i in WheelwrightVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = WheelwrightVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := WheelwrightVoxelBuilder.plan_for({"diorama_id": did, "seed": 7400 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], WheelwrightVoxelBuilder.GROUND_PAD_DEPTH)
			var res := WheelwrightVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Deterministic repeatability check -> bit-identical hash
		var p_a := WheelwrightVoxelBuilder.plan_for({"diorama_id": did, "seed": 7400 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], WheelwrightVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := WheelwrightVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], WheelwrightVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := WheelwrightVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 wheelwright dioramas verified — shared palette < 255 & matte non-swaying cloth + live Heraldry (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# Negative Controls: injected floater, lot overflow & swaying matte cloth MUST be caught!
	var nc_p := WheelwrightVoxelBuilder.plan_for({"diorama_id": &"heavy_caravan_wain_and_spoke_yard", "seed": 7499})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], WheelwrightVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := WheelwrightVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var oak_id: int = pal.groups[&"oak"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 10, nc_o.y + 72, nc_o.z + 102, oak_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 25, oak_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"canvas"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.35
	var cloth_neg := WheelwrightVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying canvas hoop-tilt violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Live Chronicle + ForestryGlassworksSim Seasoned Elm/Ash/Oak vs hub_check_split

func _gate_g2_chronicle_and_forestry_seasoned_timber() -> void:
	print("\n[Gate G2] Live Chronicle Workshops + ForestryGlassworksSim Seasoned Elm/Ash/Oak Wheelbuilding vs hub_check_split")
	var ch := _make_live_chronicle(131)
	var sim := WheelwrightCarriageSim.new(WORLD_SEED, 2880, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_subsystems(nf)
	var bind_r := sim.bind_chronicle(ch)

	var rot_all_ok := not sim.workshops.is_empty()
	for ws: Dictionary in sim.workshops:
		var hv := HeraldryGenerator.validate_arms(ws["patron_arms"])
		if not (bool(hv.get("valid", false)) and bool(hv.get("rule_of_tincture_ok", false))):
			rot_all_ok = false
	_check(bool(bind_r["ok"]) and sim.workshops.size() >= 3 and String(bind_r["chronicle_state_hash"]) != "" and rot_all_ok,
		"G2.1: Live C++ Chronicle bound into Wheelwright & Coachworks yards with 100%% Rule-of-Tincture Heraldry",
		"workshops=%d first=%s" % [sim.workshops.size(), String(sim.workshops[0]["workshop_name"])])

	# Live ForestryGlassworksSim: charter compartment, coppice oak, and float spring freshet seasoned oak knees!
	var fsim := ForestryGlassworksSim.new(WORLD_SEED + 17, 2880, 118)
	fsim.bind_chronicle(ch)
	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 2880)
	ledger.join_player(0, 74001, "Master Wheelwright Gareth", "Crownhaven", "hearthfolk", 5000)
	fsim.join_slot(0, 74001, "Master Wheelwright Gareth", 2500, "hearthfolk")
	sim.join_slot(0, 74001, "Master Wheelwright Gareth", 5000, "hearthfolk")

	var comp_id := fsim.list_compartment_ids()[0]
	fsim.submit_command(0, &"forestry_charter_compartment", {"compartment_id": comp_id}, ledger)
	fsim.submit_command(0, &"forestry_harvest_woodland", {"compartment_id": comp_id, "harvest_mode": "coppice_replant", "tons_requested": 16}, ledger)
	var w_spring := WeatherClimateSim.new(7411, "temperate_meadow", 720, true)
	w_spring.set_weather_override("rain", "Spring", 10, 90, 220, 110, 6200, 240, 0)
	var raft_r := fsim.submit_command(0, &"forestry_float_timber_raft", {"compartment_id": comp_id, "timber_tons": 8, "season_oak_knees": true}, ledger, w_spring)
	var knees_before := int(fsim.get_slot_state(0)["seasoned_oak_knees"])

	var ctx := {"forestry_sim": fsim, "ledger": ledger}
	var w_good := sim.submit_command(0, &"wheelwright_assemble_wheel", {
		"workshop_index": 0,
		"wheel_class": "broad_wain_wheel",
		"elm_seasoning_months": 42,
		"rim_width_in_d": 60,
		"dish_camber_deg": 5,
	}, ctx)
	var knees_after := int(fsim.get_slot_state(0)["seasoned_oak_knees"])

	_check(bool(raft_r["ok"]) and bool(w_good["ok"]) and (not bool(w_good["hub_check_split"])) \
			and String(w_good["timber_source"]) == "forestry_seasoned_stock" \
			and knees_after == knees_before - 1 \
			and int(w_good["dish_camber_deg"]) == 5 and int(w_good["lateral_thrust_bp"]) >= 9500,
		"G2.2: Live ForestryGlassworksSim 3-yr seasoned Elm Nave + 5° dished Ash Spokes + Bent Oak Felloes assembled",
		"source=%s knees=%d->%d camber=%d° thrust=%d bp" % [
			String(w_good["timber_source"]), knees_before, knees_after, int(w_good["dish_camber_deg"]), int(w_good["lateral_thrust_bp"])])

	# Negative Control: Unseasoned Green Elm Nave (< 36 months) triggers hub_check_split & condemns wheel!
	var w_green := sim.submit_command(0, &"wheelwright_assemble_wheel", {
		"workshop_index": 0,
		"wheel_class": "broad_wain_wheel",
		"elm_seasoning_months": 12,
		"rim_width_in_d": 60,
	}, ctx)
	var try_tire_split := sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
		"wheel_id": int(w_green["wheel_id"]),
		"hoop_temp_dc": 7600,
		"quench_delay_sec": 3,
	}, ctx)
	_check((not bool(w_green["ok"])) and String(w_green["error"]) == "hub_check_split" \
			and bool(w_green["hub_check_split"]) \
			and String(sim.get_wheel(int(w_green["wheel_id"]))["status"]) == "condemned_hub_split" \
			and (not bool(try_tire_split["ok"])) and String(try_tire_split["error"]) == "cannot_tire_condemned_split_wheel",
		"G2.3 NegControl: Unseasoned green elm hub (12 mo < 36 mo) triggers hub_check_split & blocks tyring",
		"err=%s status=%s block_tire=%s" % [
			String(w_green["error"]), String(sim.get_wheel(int(w_green["wheel_id"]))["status"]), String(try_tire_split["error"])])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.4: Exact integer copper conservation after seasoned & green wheelbuilding (0 cp drift)",
		"drift=%d cp vendor_sink=%d cp" % [int(acct["drift_cp"]), int(acct["vendor_sink_cp"])])

	_digest_parts.append([
		"g2_forestry",
		RealmRng.to_hex64(int(w_good["wheel_id"])),
		int(w_good["lateral_thrust_bp"]),
		int(w_green["hub_check_split"]),
		int(acct["vendor_sink_cp"]),
	])


# ===================================================================== Gate G3: Live C++ MatterSim Heated Iron-Tire Shrink-Fitting

func _gate_g3_mattersim_iron_tire_shrink_fitting() -> void:
	print("\n[Gate G3] Live C++ MatterSim Heated Iron-Tire Shrink-Fitting (760°C Quench vs >=980°C Char & <200°C Cold Slip)")
	var ch := _make_live_chronicle(131)
	var sim := WheelwrightCarriageSim.new(WORLD_SEED + 31, 4320, 118)
	var nf := NoticeFeed.new(true)
	sim.attach_subsystems(nf)
	sim.bind_chronicle(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 118, 4320)
	ledger.join_player(0, 74011, "Master Tyresmith Owen", "Bridgeford", "forgefolk", 5000)
	sim.join_slot(0, 74011, "Master Tyresmith Owen", 5000, "forgefolk")

	# Live MiningFoundrySim hematite iron intake for forged wrought-iron tire hoop!
	var msim := MiningFoundrySim.new(WORLD_SEED + 37, 4320, 118)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 74011, "Master Tyresmith Owen", 3000, "forgefolk")
	var stk := msim.submit_command(0, &"mining_prospect_and_stake", {"settlement_index": 0, "stratum_id": "mid_gallery", "ore_type": "hematite_iron"}, ledger)
	var claim_id := int(stk["claim_id"])
	msim.submit_command(0, &"mining_shore_and_equip", {"claim_id": claim_id, "oak_props": 6, "install_pump": true, "equip_safety_lantern": true, "dig_vent_adit": true}, ledger)
	msim.submit_command(0, &"mining_excavate_shift", {"claim_id": claim_id, "tons_requested": 6}, ledger)

	var ctx := {"ledger": ledger, "mining_sim": msim}

	# Assemble 4 seasoned wheels for live MatterSim thermal shrink-fitting tests
	var w_sweet := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 60}, ctx)["wheel_id"])
	var w_hot   := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 60}, ctx)["wheel_id"])
	var w_delay := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 60}, ctx)["wheel_id"])
	var w_cold  := int(sim.submit_command(0, &"wheelwright_assemble_wheel", {"workshop_index": 1, "wheel_class": "broad_wain_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 60}, ctx)["wheel_id"])

	# 1. Textbook Cherry-Red 760°C + Immediate 3s Water-Trough Quench!
	var r_sweet := sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
		"wheel_id": w_sweet, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": true,
	}, ctx)
	var mp_s: Dictionary = r_sweet.get("matter_probe", {})
	_check(bool(r_sweet["ok"]) and bool(r_sweet["in_sweet_spot"]) \
			and int(r_sweet["tire_compression_bp"]) >= 9500 \
			and int(mp_s.get("steam_cells", 0)) > 0 \
			and int(mp_s.get("fire_cells", -1)) == 0 and int(mp_s.get("char_cells", -1)) == 0 \
			and String(r_sweet["iron_source"]) == "mining_foundry_hematite",
		"G3.1: Live MatterSim 760°C cherry-red hoop + 3s water quench locks compression >= 9500 bp with 0 wood ignition!",
		"comp=%d bp steam=%d fire=%d char=%d iron=%s" % [
			int(r_sweet["tire_compression_bp"]), int(mp_s.get("steam_cells", 0)),
			int(mp_s.get("fire_cells", -1)), int(mp_s.get("char_cells", -1)), String(r_sweet["iron_source"])])

	# 2. Negative Control 1a: Overheating hoop (>= 980°C -> 1020°C) ignites real MatterSim oak felloe fire/charring!
	var r_hot := sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
		"wheel_id": w_hot, "hoop_temp_dc": 10200, "quench_delay_sec": 4, "run_live_matter": true,
	}, ctx)
	var mp_h: Dictionary = r_hot.get("matter_probe", {})
	_check((not bool(r_hot["ok"])) and String(r_hot["error"]) == "felloe_charred_ruin" \
			and bool(r_hot["felloe_charred_ruin"]) \
			and (int(mp_h.get("fire_cells", 0)) > 0 or int(mp_h.get("char_cells", 0)) > 0) \
			and String(sim.get_wheel(w_hot)["status"]) == "condemned_charred" \
			and nf.get_toasts(0).size() >= 1,
		"G3.2 NegControl: Overheated 1020°C iron hoop ignites live MatterSim oak felloe -> felloe_charred_ruin & FireStarted toast",
		"fire=%d char=%d oak_peak=%d.%d°C status=%s" % [
			int(mp_h.get("fire_cells", 0)), int(mp_h.get("char_cells", 0)),
			int(mp_h.get("oak_peak_temp_dc", 0)) / 10, int(mp_h.get("oak_peak_temp_dc", 0)) % 10,
			String(sim.get_wheel(w_hot)["status"])])

	# 3. Negative Control 1b: Delayed water quench (24s at 780°C) also scorches oak felloe -> felloe_charred_ruin!
	var r_delay := sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
		"wheel_id": w_delay, "hoop_temp_dc": 7800, "quench_delay_sec": 24, "run_live_matter": true,
	}, ctx)
	_check((not bool(r_delay["ok"])) and String(r_delay["error"]) == "felloe_charred_ruin" and bool(r_delay["felloe_charred_ruin"]),
		"G3.3 NegControl: Delayed water-bucket quench (24s at 780°C) triggers live MatterSim felloe_charred_ruin",
		"oak_peak=%d.%d°C" % [int(r_delay["matter_probe"]["oak_peak_temp_dc"]) / 10, int(r_delay["matter_probe"]["oak_peak_temp_dc"]) % 10])

	# 4. Negative Control 2: Cold-fitting (< 200°C -> 120°C) leaves hoop loose -> cold_tire_slip_fail!
	var r_cold := sim.submit_command(0, &"wheelwright_shrink_fit_tire", {
		"wheel_id": w_cold, "hoop_temp_dc": 1200, "quench_delay_sec": 0, "run_live_matter": true,
	}, ctx)
	var mp_c: Dictionary = r_cold.get("matter_probe", {})
	_check((not bool(r_cold["ok"])) and String(r_cold["error"]) == "cold_tire_slip_fail" \
			and bool(r_cold["cold_tire_slip_fail"]) \
			and int(r_cold["tire_compression_bp"]) <= 1800 and int(mp_c.get("steam_cells", -1)) == 0 \
			and String(sim.get_wheel(w_cold)["status"]) == "failed_cold_slip",
		"G3.4 NegControl: Cold-fitted 120°C hoop (< 200°C) fails thermal compression -> cold_tire_slip_fail",
		"comp=%d bp steam=%d status=%s" % [int(r_cold["tire_compression_bp"]), int(mp_c.get("steam_cells", -1)), String(sim.get_wheel(w_cold)["status"])])

	# 5. Fixed-Point Shrink-Fit Thermal Curve Sampler check
	var curve := WheelwrightCarriageSim.sample_shrink_fit_thermal_curve()
	var sweet_peak := 0
	var cold_min := 10000
	var hot_char_max := 0
	for row: Dictionary in curve:
		var tc := int(row["temp_c"])
		if tc >= 720 and tc <= 820:
			sweet_peak = maxi(sweet_peak, int(row["compression_bp"]))
		if tc < 200:
			cold_min = mini(cold_min, int(row["compression_bp"]))
		if tc >= 980:
			hot_char_max = maxi(hot_char_max, int(row["char_risk_bp"]))
	_check(curve.size() == 21 and sweet_peak >= 9800 and cold_min <= 1400 and hot_char_max >= 9200,
		"G3.5: Fixed-point Shrink-Fit Thermal Curve verifies sweet spot (720-820°C) vs cold slip & >980°C char risk",
		"pts=%d sweet=%d bp cold=%d bp char_risk=%d bp" % [curve.size(), sweet_peak, cold_min, hot_char_max])

	_digest_parts.append([
		"g3_mattersim",
		int(r_sweet["tire_compression_bp"]),
		int(mp_s.get("steam_cells", 0)),
		int(r_hot["felloe_charred_ruin"]),
		int(r_delay["felloe_charred_ruin"]),
		int(r_cold["cold_tire_slip_fail"]),
	])


# ===================================================================== Gate G4: 4 Carriage Classes & Live PostRoads / Caravan / Mercenary / Weather Couplings

func _gate_g4_four_carriage_classes_and_live_couplings() -> void:
	print("\n[Gate G4] 4 Master Carriage Classes + Promoted $i64 ItemLedger Deeds + Live PostRoads/Caravan/Mercenary/Weather")
	var ch := _make_live_chronicle(131)
	var sim := WheelwrightCarriageSim.new(WORLD_SEED + 43, 5760, 118)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 118, 5760)
	var post_sim := PostRoadsSim.new(WORLD_SEED + 44, 5760, 118)
	var car_sim := CaravanRouteSim.new(WORLD_SEED + 45, 5760)
	var merc_sim := MercenaryCompanySim.new(WORLD_SEED + 46, 5760)
	var w_dry := WeatherClimateSim.new(7451, "temperate_meadow", 720, true)
	w_dry.set_weather_override("clear", "Summer", 14, 60, 200, 230, 0, 800, 0)
	var w_autumn_rain := WeatherClimateSim.new(7452, "temperate_meadow", 720, true)
	w_autumn_rain.set_weather_override("rain", "Autumn", 15, 140, 260, 90, 6800, 200, 0)
	var w_storm := WeatherClimateSim.new(7453, "temperate_meadow", 720, true)
	w_storm.set_weather_override("storm", "Autumn", 16, 220, 270, 65, 9500, 95, 0)

	sim.bind_chronicle(ch)
	post_sim.sync_from_chronicle(ch)
	car_sim.sync_from_chronicle(ch)
	merc_sim.sync_from_chronicle(ch)
	sim.attach_subsystems(nf, ledger, null, null, null, post_sim, car_sim, merc_sim, w_dry, null)

	ledger.join_player(0, 74021, "Royal Coachmaster Cedric", "Crownhaven", "imperial", 15000)
	sim.join_slot(0, 74021, "Royal Coachmaster Cedric", 15000, "imperial")
	post_sim.register_slot(0, "Royal Coachmaster Cedric", "Royal Postmaster", "imperial", 4000, 74021)
	car_sim.join_slot(0, 74021, "Royal Coachmaster Cedric", 2000)
	merc_sim.join_slot(0, 74021, "Royal Coachmaster Cedric", 6000)

	var ck := post_sim.list_corridor_keys()[0]
	var ctx := {"ledger": ledger, "post_roads_sim": post_sim, "caravan_sim": car_sim, "mercenary_sim": merc_sim, "weather_sim": w_dry}

	# 1. Leather-Thoroughbrace Sprung Royal Travelling Coach -> Live PostRoadsSim (+30% pace, -60% fatigue, Heraldry!)
	var w_coach := _build_set_of_wheels(sim, 0, 0, "coach_dished_wheel", 4, 40, ctx, false)
	var b_coach := sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 0, "carriage_class": "sprung_royal_coach", "wheel_ids": w_coach,
	}, ctx)
	var coach_id := int(b_coach["carriage_id"])
	var d_coach := sim.submit_command(0, &"wheelwright_dispatch_road_train", {
		"carriage_id": coach_id, "corridor_key": ck, "cargo_kg": 420,
	}, ctx)
	var coach_item: ItemModel = ledger.get_item(0, int(b_coach["ledger_item_id"]))
	_check(bool(b_coach["ok"]) and bool(b_coach["promoted"]) and bool(b_coach["rule_of_tincture_ok"]) \
			and String(b_coach["heraldry_blazon"]) != "" \
			and coach_item != null and coach_item.promoted and coach_item.item_id > RealmRng.MAX_JSON_SAFE_INT \
			and bool(d_coach["ok"]) and bool(d_coach["post_corridor_bound"]) \
			and int(d_coach["speed_bonus_bp"]) == 3000 and int(d_coach["effective_travel_hours"]) < int(d_coach["base_travel_hours"]) \
			and int(d_coach["fatigue_reduction_bp"]) == 6000 and int(d_coach["effective_jolt_fatigue_bp"]) == 2400,
		"G4.1: Sprung Royal Coach coupled live with PostRoadsSim (+30%% pace, -60%% cobble fatigue, RoT Heraldry & $i64 deed)",
		"hrs=%d->%d fatigue=%d->%d bp arms=%s" % [
			int(d_coach["base_travel_hours"]), int(d_coach["effective_travel_hours"]),
			int(d_coach["base_jolt_fatigue_bp"]), int(d_coach["effective_jolt_fatigue_bp"]),
			String(b_coach["heraldry_blazon"])])

	# 2. Broad-Wheeled Iron-Shod Freight Wain (6-Inch Rims) -> Live CaravanRouteSim (+45% load, -55% axle-snap, -25% toll rebate!)
	var w_wain := _build_set_of_wheels(sim, 0, 1, "broad_wain_wheel", 4, 60, ctx, false)
	var b_wain := sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 1, "carriage_class": "broad_freight_wain", "wheel_ids": w_wain,
	}, ctx)
	var wain_id := int(b_wain["carriage_id"])
	var d_wain := sim.submit_command(0, &"wheelwright_dispatch_road_train", {
		"carriage_id": wain_id, "corridor_key": ck, "cargo_kg": 2800,
	}, {"ledger": ledger, "post_roads_sim": post_sim, "caravan_sim": car_sim, "weather_sim": w_autumn_rain})
	var linked_cid := int(d_wain["linked_caravan_id"])
	var linked_party := car_sim.get_caravan(linked_cid)
	_check(bool(b_wain["ok"]) and bool(b_wain["broad_wheel_compliant"]) and bool(b_wain["promoted"]) \
			and bool(d_wain["ok"]) and int(d_wain["load_capacity_bonus_bp"]) == 4500 \
			and int(d_wain["axle_snap_reduction_bp"]) == 5500 \
			and int(d_wain["effective_axle_risk_bp"]) < int(d_wain["base_axle_risk_bp"]) \
			and int(d_wain["toll_rebate_bp"]) == 2500 and int(d_wain["net_toll_cp"]) == 30 \
			and linked_cid > 0 and int(linked_party.get("broad_wheel_wain_id", 0)) == wain_id,
		"G4.2: 6-Inch Broad Freight Wain coupled live with CaravanRouteSim (+45%% load, -55%% mud axle-snap, -25%% toll rebate)",
		"axle_risk=%d->%d bp toll=%d->%d cp caravan=0x%s" % [
			int(d_wain["base_axle_risk_bp"]), int(d_wain["effective_axle_risk_bp"]),
			int(d_wain["base_toll_cp"]), int(d_wain["net_toll_cp"]), RealmRng.to_hex64(linked_cid).substr(0, 10)])

	# 3. Reinforced Oak Siege Gun-Carriage & Limber Train -> Live MercenaryCompanySim + WeatherClimateSim Draft-Ox Mud Scaling!
	var mc_r := merc_sim.submit_command(0, &"merc_charter_company", {
		"company_name": "Ironmarch Bombardiers", "culture_id": "forgefolk",
		"pikemen": 10, "crossbowmen": 6, "heavy_lancers": 2, "sappers": 6,
	})
	var comp_id := int(mc_r["company_id"])
	var w_siege := _build_set_of_wheels(sim, 0, 2, "siege_artillery_wheel", 4, 65, ctx, false)
	var b_siege := sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 2, "carriage_class": "siege_gun_carriage", "wheel_ids": w_siege,
	}, ctx)
	var siege_id := int(b_siege["carriage_id"])

	var d_siege_dry := sim.submit_command(0, &"wheelwright_dispatch_road_train", {
		"carriage_id": siege_id, "corridor_key": ck, "cargo_kg": 2200, "company_id": comp_id,
	}, {"ledger": ledger, "post_roads_sim": post_sim, "mercenary_sim": merc_sim, "weather_sim": w_dry})
	var d_siege_mud := sim.submit_command(0, &"wheelwright_dispatch_road_train", {
		"carriage_id": siege_id, "corridor_key": ck, "cargo_kg": 2200, "company_id": comp_id,
	}, {"ledger": ledger, "post_roads_sim": post_sim, "mercenary_sim": merc_sim, "weather_sim": w_autumn_rain})
	var d_siege_storm := sim.submit_command(0, &"wheelwright_dispatch_road_train", {
		"carriage_id": siege_id, "corridor_key": ck, "cargo_kg": 2200, "company_id": comp_id,
	}, {"ledger": ledger, "post_roads_sim": post_sim, "mercenary_sim": merc_sim, "weather_sim": w_storm})

	var ox_dry := int(d_siege_dry["draft_oxen_required"])
	var ox_mud := int(d_siege_mud["draft_oxen_required"])
	var ox_storm := int(d_siege_storm["draft_oxen_required"])
	_check(bool(mc_r["ok"]) and bool(b_siege["ok"]) and bool(b_siege["promoted"]) \
			and int(d_siege_mud["linked_company_id"]) == comp_id \
			and ox_dry >= 6 and ox_mud > ox_dry and ox_storm >= ox_mud \
			and int(d_siege_mud["mud_viscosity_bp"]) > int(d_siege_dry["mud_viscosity_bp"]),
		"G4.3: Siege Gun-Carriage coupled live with MercenaryCompanySim + WeatherClimateSim draft-ox mud calculation",
		"dry=%d oxen (%d bp mud) | autumn_rain=%d oxen (%d bp mud) | storm=%d oxen (%d bp mud)" % [
			ox_dry, int(d_siege_dry["mud_viscosity_bp"]),
			ox_mud, int(d_siege_mud["mud_viscosity_bp"]),
			ox_storm, int(d_siege_storm["mud_viscosity_bp"])])

	# 4. Light Two-Wheeled Tumbrel & Harvest Cart baseline!
	var w_cart := _build_set_of_wheels(sim, 0, 0, "tumbrel_cart_wheel", 2, 35, ctx, false)
	var b_cart := sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 0, "carriage_class": "peasant_tumbrel_cart", "wheel_ids": w_cart,
	}, ctx)
	_check(bool(b_cart["ok"]) and bool(b_cart["promoted"]) and int(b_cart["speed_bonus_bp"]) == 0 and int(b_cart["load_capacity_bonus_bp"]) == 0,
		"G4.4: Peasant 2-Wheeled Tumbrel & Harvest Cart baseline built & promoted in $i64 ItemLedger",
		"cost=%d cp deed=0x%s" % [int(b_cart["cost_cp"]), RealmRng.to_hex64(int(b_cart["ledger_item_id"])).substr(0, 10)])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["total_rebates_credited_cp"]) > 0,
		"G4.5: Exact $i64 copper conservation across all 4 carriage classes & dispatches (0 cp drift)",
		"drift=%d cp gross=%d cp treasury=%d cp rebates=%d cp" % [
			int(acct["drift_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["crown_treasury_cp"]), int(acct["total_rebates_credited_cp"])])

	_digest_parts.append([
		"g4_carriages",
		int(d_coach["effective_travel_hours"]),
		int(d_coach["effective_jolt_fatigue_bp"]),
		int(d_wain["effective_axle_risk_bp"]),
		ox_dry, ox_mud, ox_storm,
		int(acct["crown_treasury_cp"]),
	])


# ===================================================================== Gate G5: Crown Broad-Wheel Turnpike Ordinance (PostRoadsSim + TrialSim + NoticeFeed)

func _gate_g5_crown_broad_wheel_turnpike_ordinance() -> void:
	print("\n[Gate G5] Live Crown Broad-Wheel Turnpike Ordinance (PostRoadsSim + TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(131)
	var sim := WheelwrightCarriageSim.new(WORLD_SEED + 59, 7200, 118)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 118, 7200)
	var post_sim := PostRoadsSim.new(WORLD_SEED + 60, 7200, 118)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, 74059)
	trial_sim.notice_feed = nf
	var w_rain := WeatherClimateSim.new(7461, "temperate_meadow", 720, true)
	w_rain.set_weather_override("rain", "Autumn", 14, 130, 240, 100, 6400, 210, 0)

	sim.bind_chronicle(ch)
	post_sim.sync_from_chronicle(ch)
	sim.attach_subsystems(nf, ledger, null, null, null, post_sim, null, null, w_rain, trial_sim)

	ledger.join_player(0, 74031, "Broad-Wheel Factor Hal", "Bridgeford", "hearthfolk", 6000)
	ledger.join_player(1, 74032, "Rut-Cutter Hauler Grigg", "Bridgeford", "hearthfolk", 6000)
	sim.join_slot(0, 74031, "Broad-Wheel Factor Hal", 6000, "hearthfolk")
	sim.join_slot(1, 74032, "Rut-Cutter Hauler Grigg", 6000, "hearthfolk")

	var ck := post_sim.list_corridor_keys()[0]
	var ctx := {"ledger": ledger, "post_roads_sim": post_sim, "trial_sim": trial_sim, "weather_sim": w_rain}

	# Slot 0: Compliant 6-Inch Broad-Wheeled Wain (2800 kg) -> -25% Toll Rebate, minimal ruts, 0 fines!
	var w_broad := _build_set_of_wheels(sim, 0, 1, "broad_wain_wheel", 4, 60, ctx, false)
	var c_broad := int(sim.submit_command(0, &"wheelwright_build_carriage", {
		"workshop_index": 1, "carriage_class": "broad_freight_wain", "wheel_ids": w_broad,
	}, ctx)["carriage_id"])
	var insp_broad := sim.submit_command(0, &"wheelwright_inspect_turnpike_rim", {
		"carriage_id": c_broad, "corridor_key": ck, "cargo_kg": 2800,
	}, ctx)
	_check(bool(insp_broad["ok"]) and bool(insp_broad["compliant"]) \
			and int(insp_broad["fine_cp"]) == 0 and int(insp_broad["toll_rebate_bp"]) == 2500 \
			and int(insp_broad["road_rut_damage_bp"]) <= 250 \
			and int(trial_sim.get_slot_status(0)["completed_trials"]) == 0,
		"G5.1: Compliant 6-inch broad-rimmed freight wain earns -25%% Crown Turnpike Rebate, low rutting & 0 fines",
		"rut=%d bp rebate=%d%% toll_paid=%d cp fines=%d cp" % [
			int(insp_broad["road_rut_damage_bp"]), int(insp_broad["toll_rebate_bp"]) / 100,
			int(insp_broad["toll_paid_cp"]), int(insp_broad["fine_cp"])])

	# Slot 1 Negative Control: Narrow 2.5-inch (< 3") iron-cleated heavily laden wagon (2800 kg) -> Rutting spike + NoticeFeed warrant + TrialSim prosecution!
	var w_narrow := _build_set_of_wheels(sim, 1, 1, "narrow_cleated_wheel", 4, 25, ctx, false)
	var c_narrow := int(sim.submit_command(1, &"wheelwright_build_carriage", {
		"workshop_index": 1, "carriage_class": "broad_freight_wain", "wheel_ids": w_narrow,
	}, ctx)["carriage_id"])
	var insp_narrow := sim.submit_command(1, &"wheelwright_inspect_turnpike_rim", {
		"carriage_id": c_narrow, "corridor_key": ck, "cargo_kg": 2800, "prosecute_immediately": true,
	}, ctx)
	var t1_stat := trial_sim.get_slot_status(1)
	var toasts_s1 := nf.get_toasts(1)
	var acct := sim.verify_accounting_balance()
	_check(bool(insp_narrow["ok"]) and (not bool(insp_narrow["compliant"])) \
			and String(insp_narrow["violation_code"]) == "narrow_tire_road_toll_fine" \
			and int(insp_narrow["road_rut_damage_bp"]) >= 2400 \
			and int(insp_narrow["fine_cp"]) == WheelwrightCarriageSim.NARROW_TIRE_FINE_CP \
			and int(insp_narrow["restitution_cp"]) >= WheelwrightCarriageSim.ROAD_RESTITUTION_BASE_CP \
			and int(insp_narrow["trial_crime_id"]) > 0 and String(insp_narrow["trial_verdict"]) != "" \
			and int(t1_stat["completed_trials"]) == 1 and toasts_s1.size() >= 1 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G5.2 NegControl: Narrow 2.5-inch iron-cleated wagon gouges road ruts -> NoticeFeed warrant + live TrialSim narrow_tire_road_toll_fine",
		"rut=%d bp fine=%d cp rest=%d cp verdict=%s toasts=%d drift=%d cp" % [
			int(insp_narrow["road_rut_damage_bp"]), int(insp_narrow["fine_cp"]), int(insp_narrow["restitution_cp"]),
			String(insp_narrow["trial_verdict"]), toasts_s1.size(), int(acct["drift_cp"])])

	var post_rut := int(post_sim.get_corridor(ck).get("road_rut_damage_bp", 0))
	_check(post_rut == int(insp_narrow["corridor_total_rut_bp"]) and post_rut > int(insp_broad["road_rut_damage_bp"]) * 10,
		"G5.3: Live PostRoadsSim corridor reflects accumulated narrow-tire road_rut_damage_bp",
		"corridor=%s post_rut=%d bp vs broad_rut=%d bp" % [ck, post_rut, int(insp_broad["road_rut_damage_bp"])])

	_digest_parts.append([
		"g5_ordinance",
		int(insp_broad["road_rut_damage_bp"]),
		int(insp_narrow["road_rut_damage_bp"]),
		int(insp_narrow["total_penalty_paid_cp"]),
		String(insp_narrow["trial_verdict"]),
	])


# ===================================================================== Gate G6: Strict 2P Co-op Isolation, Format-3 .rlmsav Round-Trip & Static Hygiene

func _gate_g6_2p_coop_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession/PlayerSlots Isolation, Lossless $i64 Format-3 .rlmsav & Static Hygiene")
	var session := GameSession.new(WORLD_SEED + 71, "wheelwright-coop", true)
	var sim := WheelwrightCarriageSim.new(WORLD_SEED + 71, 8640, 119)
	var ledger := ItemLedger.new(null, WORLD_SEED + 71, 119, 8640)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, 74071)
	trial_sim.notice_feed = session.notice_feed
	sim.attach_subsystems(session.notice_feed, ledger, null, null, null, null, null, null, null, trial_sim)
	session.register_subsystem("wheelwright", sim)
	session.register_subsystem("ledger", ledger)

	var s0 := session.join_slot(91001, 6401, 0)
	var s1 := session.join_slot(91002, 6401, 1)
	var bus_ctx := {"ledger": ledger, "trial_sim": trial_sim}
	var last_results: Array[Dictionary] = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		last_results.append(sim.execute_command(cmd, bus_ctx))

	# Slot 0 builds a clean seasoned wheel via CommandBus!
	var c0 := GameCommand.new()
	c0.op = &"wheelwright_assemble_wheel"
	c0.slot = s0
	c0.actor_id = 91001
	c0.client_seq = 1
	c0.args = {"workshop_index": 0, "wheel_class": "coach_dished_wheel", "elm_seasoning_months": 48, "rim_width_in_d": 40}
	var sub0 := session.bus.submit(c0)
	session.bus.flush()
	var s0_wid := int(last_results[0]["wheel_id"])

	# Slot 1 tries to hijack Slot 0's wheel -> MUST be rejected! And suffers green split + narrow-rim fine on its own slot!
	var hijack := sim.submit_command(s1, &"wheelwright_shrink_fit_tire", {"wheel_id": s0_wid, "hoop_temp_dc": 7600, "quench_delay_sec": 3}, bus_ctx)
	var s1_split := sim.submit_command(s1, &"wheelwright_assemble_wheel", {"workshop_index": 0, "wheel_class": "narrow_cleated_wheel", "elm_seasoning_months": 10, "rim_width_in_d": 25}, bus_ctx)
	var s1_w := _build_set_of_wheels(sim, s1, 1, "narrow_cleated_wheel", 4, 25, bus_ctx, false)
	var s1_c := int(sim.submit_command(s1, &"wheelwright_build_carriage", {"workshop_index": 1, "carriage_class": "broad_freight_wain", "wheel_ids": s1_w}, bus_ctx)["carriage_id"])
	sim.submit_command(s1, &"wheelwright_inspect_turnpike_rim", {"carriage_id": s1_c, "corridor_key": "4101:4102", "cargo_kg": 2600}, bus_ctx)

	# Slot 0 completes its own Royal Travelling Coach cleanly!
	sim.submit_command(s0, &"wheelwright_shrink_fit_tire", {"wheel_id": s0_wid, "hoop_temp_dc": 7600, "quench_delay_sec": 3, "run_live_matter": false}, bus_ctx)
	var s0_more := _build_set_of_wheels(sim, s0, 0, "coach_dished_wheel", 3, 40, bus_ctx, false)
	var s0_all: Array[int] = [s0_wid]
	s0_all.append_array(s0_more)
	var s0_coach_r := sim.submit_command(s0, &"wheelwright_build_carriage", {"workshop_index": 0, "carriage_class": "sprung_royal_coach", "wheel_ids": s0_all}, bus_ctx)
	var s0_deed_id := int(s0_coach_r["ledger_item_id"])

	var st0 := sim.get_slot_state(s0)
	var st1 := sim.get_slot_state(s1)
	_check(sub0 == "" and (not bool(hijack["ok"])) and String(hijack["error"]) == "wheel_owned_by_other_slot" \
			and (not bool(s1_split["ok"])) \
			and int(st0["hub_splits_suffered"]) == 0 and int(st0["turnpike_fines_count"]) == 0 \
			and int(st1["hub_splits_suffered"]) == 1 and int(st1["turnpike_fines_count"]) == 1 \
			and (st0["carriage_ids"] as Array).size() == 1 and (st1["carriage_ids"] as Array).size() == 1,
		"G6.1: Strict 2P Co-op GameSession/PlayerSlots/CommandBus isolation (cross-slot hijack rejected, 0 bleed!)",
		"s0_fines=%d s1_fines=%d s0_splits=%d s1_splits=%d" % [
			int(st0["turnpike_fines_count"]), int(st1["turnpike_fines_count"]),
			int(st0["hub_splits_suffered"]), int(st1["hub_splits_suffered"])])

	# 2. Lossless $i64 export_state_dict -> canonical JSON -> parse_json_safe -> import_state_dict round-trip
	var orig_hash := sim.state_hash()
	var exported := sim.export_state_dict()
	var cjson := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(cjson)
	var sim_json := WheelwrightCarriageSim.new()
	var imp_r := sim_json.import_state_dict(parsed.get("value", null)) if bool(parsed["ok"]) else {"ok": false}
	_check(bool(parsed["ok"]) and bool(imp_r["ok"]) and sim_json.state_hash() == orig_hash,
		"G6.2: Lossless $i64 export_state_dict / import_state_dict canonical JSON round-trip bit-identical",
		"hash=%s" % orig_hash.substr(0, 16))

	# 3. SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic/CRC rejection
	var env_res := sim.pack_format3_envelope(ledger, "wheelwright_test_f3")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_user_data_dir().path_join("wheelwright_f3_roundtrip_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 71, 119, 8640)
	var unp := WheelwrightCarriageSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: WheelwrightCarriageSim = unp.get("sim", null)
	var deed_rt: ItemModel = restored_ledger.get_item(s0, s0_deed_id)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := WheelwrightCarriageSim.unpack_format3_envelope(bad_magic)
	var r_bc := WheelwrightCarriageSim.unpack_format3_envelope(bad_crc)

	_check(bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
			and sim_rt.state_hash() == orig_hash and found_i64 \
			and bool(unp.get("ledger_restored", false)) \
			and deed_rt != null and deed_rt.item_id == s0_deed_id and deed_rt.promoted \
			and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.3: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 4. Static Hygiene Scan across ALL scripts under game/crafting/wheelwrights/**!
	var files := _list_gd_files("res://crafting/wheelwrights")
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
		"G6.4 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 forbidden save fns across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(s0_deed_id),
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

	return {"floating": total_solid - qt, "total_solid": total_solid, "grounded": qt}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var chunks: Array = vol.build_chunks(64, 1.0 / 16.0, Vector3.ZERO, false)
	var non_empty := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null and m.get_surface_count() > 0:
			non_empty += 1
	return {"ok": non_empty > 0, "chunks": chunks.size(), "non_empty": non_empty}
