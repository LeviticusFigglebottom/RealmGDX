extends SceneTree
## Integrated Headless 31-Gate Suite for Medieval Coastal Sea-Dykes, 3-Stage Windmill
## Marsh-Drainage Polders (*Molengang*), Tidal Sluices & Dyke-Reeve *Spade-Right* Flood Law
## (`game/livelihoods/polders/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 POLDER_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/polders/tests/test_polder_dykes_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9101910191019101  # > 2^52, strictly exercises lossless $i64!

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
	print("=== REALMGDX MEDIEVAL COASTAL POLDERS, SEA-DYKES, WINDPUMPS & SPADE-RIGHT GATE SUITE ===")

	PolderDykeSim.ensure_commands_registered()

	_gate_g1_commands_and_16_polder_dioramas()
	_gate_g2_chronicle_molengang_reclamation_and_estate_uplift()
	_gate_g3_weather_hydropower_calm_stall_and_gale_brake_fire()
	_gate_g4_live_mattersim_storm_surge_breach_vs_armored_dyke_and_drain()
	_gate_g5_spade_right_flood_law_tulip_harvest_and_i64_charters()
	_gate_g6_2p_coop_isolation_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("POLDER_DIGEST=%s" % digest)
	print("=== POLDER GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 114) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
	}))
	if not ok:
		ok = bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {}))
	if ok:
		ch.call(&"run_years", 2)
	else:
		print("  [ERROR] Chronicle.create_with failed for seed=%d" % seed_val)
	return ch


# ===================================================================== Gate G1: 5 CommandOps & 4x4=16 Lowland Dioramas

func _gate_g1_commands_and_16_polder_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps (GameSession/CommandBus) & 4 Lowland Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in PolderDykeSim.POLDER_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"polder_build_sea_dyke", {"polder_id": 123})
	var bad_type := CommandOps.check_args(&"polder_test_storm_surge", {"polder_id": "bad", "surge_cm": 380, "run_live_matter": true})

	# Verify live GameSession + PlayerSlots + CommandBus dispatch directly into PolderDykeSim!
	var session := GameSession.new(WORLD_SEED, "polder-bus-test", true)
	var s0_idx := session.slots.join(91001, 0, 0)
	var sim_bus := PolderDykeSim.new(WORLD_SEED, 1440 * 12, 114)
	sim_bus.join_slot(s0_idx, 91001, "Reeve_Bus", 4000)
	var bus_ok_cnt := [0]
	session.bus.sim_sink = func(c: GameCommand) -> void:
		var r := sim_bus.execute_command(c)
		if bool(r.get("ok", false)):
			bus_ok_cnt[0] = int(bus_ok_cnt[0]) + 1
	var pid := sim_bus.list_polder_ids()[0]
	var cmd := GameCommand.make(91001, &"polder_build_sea_dyke", {
		"polder_id": pid, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true
	}, s0_idx, 1)
	var sub_err := session.bus.submit(cmd)
	var flushed := session.bus.flush()

	_check(cmds_ok and PolderDykeSim.POLDER_COMMANDS.size() == 5 and bad_args != "" and bad_type != "" \
			and sub_err == "" and flushed == 1 and int(bus_ok_cnt[0]) == 1,
		"G1.1: All 5 slot-scoped CommandOps registered, schema/type enforced & routed live via GameSession/CommandBus",
		"ops=%d flushed=%d bad_arg='%s'" % [PolderDykeSim.POLDER_COMMANDS.size(), flushed, bad_args])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var heraldry_all_ok := true
	var north_hashes := {}

	for i in PolderVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = PolderVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := PolderVoxelBuilder.plan_for({"diorama_id": did, "seed": 9100 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], PolderVoxelBuilder.GROUND_PAD_DEPTH)
			var res := PolderVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
					or int(pa["surface_violations"]) != 0 or float(pa["cloth_roughness"]) < 0.85 \
					or absf(float(pa["cloth_metallic"])) > 0.0001:
				cloth_all_ok = false
			var h_val := HeraldryGenerator.validate_arms(res["arms"] as Dictionary)
			if not bool(h_val["rule_of_tincture_ok"]):
				heraldry_all_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			if fac == Vector3i(0, 0, 1):
				north_hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical SHA-256
		var p_a := PolderVoxelBuilder.plan_for({"diorama_id": did, "seed": 9100 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], PolderVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := PolderVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], PolderVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := PolderVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-40s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and north_hashes.size() == 4 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 lowland polder builds verified — 4/4 distinct dioramas, 0 floaters, 0 overflow, matte cloth §3.4 & Heraldry RoT",
		"builds=%d distinct=%d/4 max_pal=%d/255 cloth=%s rot=%s" % [
			total_builds, north_hashes.size(), max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# 3 Negative Controls: injected floater, lot overflow & swaying sail/banner MUST be caught!
	var nc_p := PolderVoxelBuilder.plan_for({"diorama_id": &"octagonal_polder_drainage_windmill", "seed": 9199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], PolderVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := PolderVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brick_id: int = pal.groups[&"flemish_brick"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 10, nc_o.y + 84, nc_o.z + 100, brick_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 24, brick_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var sail_id := int((bad_pal.groups[&"sail_canvas"] as Array)[0])
	(bad_entries[sail_id] as Array)[1] = 0.45
	var cloth_neg := PolderVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying windmill sailcloth caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + HydropowerMillsSim + ManorEstateSim 3-Stage Reclamation

func _gate_g2_chronicle_molengang_reclamation_and_estate_uplift() -> void:
	print("\n[Gate G2] Live Chronicle Delta Marshes (-2.5 m), 3-Stage *Molengang* Windmill Cascade & ManorEstateSim +320% Uplift")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 2, "temperate_meadow", 1440 * 12)
	wth.set_weather_override("clear", "Spring", 12, 135, 270, 140, 0, 800)

	# Boot live HydropowerMillsSim (coupled windmill aerodynamics!) + live ManorEstateSim (lowland estate freehold!)
	var mills := HydropowerMillsSim.new(WORLD_SEED + 2, 1440 * 12, 114)
	mills.attach_notice_feed(nf)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 92001, "Dyke-Reeve Hendrik", 4000)
	mills.construct_facility(0, 0, "post_windmill", 8, "Zuidhaven Drainage Smock-Mill")

	var estates := ManorEstateSim.new(WORLD_SEED + 2, 1440 * 12, 114)
	estates.attach_notice_feed(nf)
	estates.bind_chronicle(ch)
	estates.join_slot(0, 92001, "Dyke-Reeve Hendrik", 4000)
	var deed_r := estates.purchase_deed(0, "town_merchant_house", 0, "Zuidhaven Polder Stead")
	var est_id := int(deed_r["estate_id"])
	var pre_rent_bonus := int(estates.get_estate(est_id)["rent_bonus_bp"])

	var ledger := ItemLedger.new(null, WORLD_SEED + 2, 114, 1440 * 12)
	ledger.join_player(0, 92001, "Dyke-Reeve Hendrik", "Zuidhaven Delta", "hearthfolk", 4000)

	var sim := PolderDykeSim.new(WORLD_SEED + 2, 1440 * 12, 114)
	sim.attach_weather_sim(wth)
	sim.attach_mills_sim(mills)
	sim.attach_estate_sim(estates)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	var b_res := sim.bind_chronicle(ch)
	sim.join_slot(0, 92001, "Dyke-Reeve Hendrik", 4000)

	var pid := sim.get_polder_id_by_slug("zuider_fen_polder")
	sim.link_estate_to_polder(pid, est_id, 0)

	# G2.1: Chronicle binding + 100% RoT Water-Board arms + -250 cm elevation below mean high tide!
	var p_init := sim.get_polder(pid)
	var rot_ok := true
	for rid: int in sim.list_realm_ids():
		if not bool(HeraldryGenerator.validate_arms(sim.get_realm(rid)["arms"] as Dictionary).get("rule_of_tincture_ok", false)):
			rot_ok = false
	_check(bool(b_res["ok"]) and sim.chronicle_bound and sim.list_polder_ids().size() == 3 \
			and int(p_init["elevation_cm"]) == -250 and int(p_init["marsh_water_depth_cm"]) == 250 \
			and (not bool(p_init["polder_reclaimed_dry"])) and rot_ok,
		"G2.1: Live C++ Chronicle anchors 3 coastal delta marshes (-2.5 m below high tide) with 100% RoT Water-Board arms",
		"polders=%d elev=%d cm depth=%d cm rot=%s" % [sim.list_polder_ids().size(), int(p_init["elevation_cm"]), int(p_init["marsh_water_depth_cm"]), str(rot_ok)])

	# G2.2: Build Armored Clay-Fascine Sea-Dyke + Oak One-Way Tidal Flap-Sluice!
	var dyke_r := sim.submit_command(0, &"polder_build_sea_dyke", {
		"polder_id": pid, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true
	})
	_check(bool(dyke_r["ok"]) and bool(dyke_r["armored"]) and bool(dyke_r["tidal_sluice_installed"]) \
			and int(dyke_r["dyke_crest_cm"]) == 440,
		"G2.2: Armored Clay-Core & Wicker-Fascine Sea-Dyke (440 cm crest) + Tidal Flap-Sluice raised cleanly",
		"crest=%d cm cost=%d cp" % [int(dyke_r["dyke_crest_cm"]), int(dyke_r["cost_cp"])])

	# G2.3 NegControl: High tide locks one-way tidal flap-sluice!
	var hi_tide := sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid, "stages_active": 3, "sails_reefed": false, "tide_phase": "high_tide"
	})
	_check((not bool(hi_tide["ok"])) and String(hi_tide["error"]) == "tidal_flap_sluice_locked_high_tide",
		"G2.3 NegControl: High tide seals one-way Tidal Flap-Sluice against backflow (`tidal_flap_sluice_locked_high_tide`)",
		"error=%s" % String(hi_tide["error"]))

	# G2.4: Run 3-Stage *Molengang* Windmill Scoop-Wheel Chain at low tide -> drains -2.5 m marsh dry, +320% yield, ManorEstateSim uplift & $i64 Freehold Deed!
	var pump_r := sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid, "stages_active": 3, "sails_reefed": false, "tide_phase": "low_tide"
	})
	var est_after := estates.get_estate(est_id)
	var wcpl: Dictionary = pump_r.get("wind_coupling", {})
	var dprobe: Dictionary = pump_r.get("drain_probe", {})
	var deed_item := ledger.get_item(0, int(pump_r["freehold_deed_item_id"]))
	_check(bool(pump_r["ok"]) and bool(pump_r["polder_reclaimed_dry"]) and int(pump_r["depth_after_cm"]) == 0 \
			and int(pump_r["yield_uplift_bp"]) == 32000 and bool(wcpl.get("mills_coupled", false)) \
			and bool(pump_r["estate_coupled"]) and int(est_after["rent_bonus_bp"]) == pre_rent_bonus + 32000 \
			and int(pump_r["estate_valuation_after_cp"]) > int(pump_r["estate_valuation_before_cp"]) \
			and bool(dprobe.get("polder_drained_dry", false)) \
			and deed_item != null and deed_item.promoted and deed_item.display_name == "Reclaimed Polder Freehold Deed" \
			and int(pump_r["freehold_deed_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G2.4: 3-Stage Windmill Cascade drains -2.5 m marsh dry -> +320% yield, live ManorEstateSim valuation boost & $i64 Freehold Deed!",
		"lift=%d cm torque=%d Nm estate_val=%d->%d cp rent_bonus=+%d%%" % [
			int(pump_r["lift_head_cm"]), int(wcpl["torque_nm"]),
			int(pump_r["estate_valuation_before_cp"]), int(pump_r["estate_valuation_after_cp"]),
			int(pump_r["yield_uplift_bp"]) / 100])

	_check(sim.verify_accounting_balance()["ok"] and int(sim.verify_accounting_balance()["drift_cp"]) == 0,
		"G2.5: Reclamation & sea-dyke construction maintain exact 0 cp conservation drift",
		"drift=%d cp" % int(sim.verify_accounting_balance()["drift_cp"]))

	_digest_parts.append(["g2_reclamation", sim.state_hash(), int(est_after["rent_bonus_bp"]), int(dprobe["cells_drained"])])


# ===================================================================== Gate G3: Calm Wind Stall & Gale Brake-Wheel Fire Hazard

func _gate_g3_weather_hydropower_calm_stall_and_gale_brake_fire() -> void:
	print("\n[Gate G3] Live WeatherClimateSim + HydropowerMillsSim Wind Engineering: Calm Stagnation vs Storm-Gale Brake-Wheel Fire")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 3, "temperate_meadow", 1440 * 50)
	var mills := HydropowerMillsSim.new(WORLD_SEED + 3, 1440 * 50, 114)
	mills.bind_chronicle(ch)
	mills.join_slot(0, 93001, "Millmaster Pieter", 4000)
	mills.construct_facility(0, 0, "post_windmill", 5, "Scheldt Windpump")

	var sim := PolderDykeSim.new(WORLD_SEED + 3, 1440 * 50, 114)
	sim.attach_weather_sim(wth)
	sim.attach_mills_sim(mills)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 93001, "Millmaster Pieter", 4000)

	var pid := sim.get_polder_id_by_slug("zuider_fen_polder")
	sim.submit_command(0, &"polder_build_sea_dyke", {
		"polder_id": pid, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true
	})

	# G3.1 NegControl: Calm stagnation (`wind_speed_dkts = 15` < 45 dkts) halts scoop-wheels completely!
	wth.set_weather_override("fog", "Autumn", 7, 15, 260, 110, 200, 90)
	var calm_r := sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid, "stages_active": 3, "sails_reefed": false, "tide_phase": "low_tide"
	})
	_check((not bool(calm_r["ok"])) and String(calm_r["error"]) == "calm_wind_stagnation" \
			and bool(calm_r["windpump_stalled_calm"]) and int(calm_r["water_pumped_cm"]) == 0,
		"G3.1 NegControl: Zero/calm wind (1.5 kt < 4.5 kt) halts windmill scoop-wheels (`calm_wind_stagnation`, 0 cm pumped)",
		"wind=%d.%d kt pumped=%d cm" % [int(calm_r["wind_speed_dkts"]) / 10, int(calm_r["wind_speed_dkts"]) % 10, int(calm_r["water_pumped_cm"])])

	# G3.2 NegControl: Storm Gale (`wind_speed_dkts = 285` >= 240 dkts) with UNREEFED sails -> Live MatterSim `windmill_brake_fire` (>= 600°C)!
	wth.set_weather_override("storm", "Autumn", 18, 285, 310, 95, 9200, 120)
	var fire_r := sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid, "stages_active": 3, "sails_reefed": false, "tide_phase": "low_tide"
	})
	var fire_probe: Dictionary = fire_r.get("matter_probe", {})
	_check((not bool(fire_r["ok"])) and String(fire_r["error"]) == "windmill_brake_fire" \
			and bool(fire_r["windmill_brake_fire"]) and int(fire_r["peak_temp_dc"]) >= 6000 \
			and int(fire_r["fire_cells"]) > 0 and bool(fire_probe.get("ignited", false)) \
			and not nf.get_toasts(0).is_empty(),
		"G3.2 NegControl: Storm gale (28.5 kt) with unreefed sails ignites live MatterSim `windmill_brake_fire` (>= 600°C)!",
		"peak=%.1f°C fire_cells=%d integrity=%d%%" % [
			float(int(fire_r["peak_temp_dc"])) / 10.0, int(fire_r["fire_cells"]), int(fire_r["windmill_integrity_bp"]) / 100])

	# G3.3: Repair & REEF canvas sails in the SAME 28.5 kt storm gale -> cool brake (< 120°C, 0 fire) & safely drains marsh dry!
	var reef_r := sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid, "stages_active": 3, "sails_reefed": true, "tide_phase": "low_tide", "repair_brake_first": true
	})
	var reef_probe: Dictionary = reef_r.get("brake_probe", {})
	_check(bool(reef_r["ok"]) and bool(reef_r["polder_reclaimed_dry"]) \
			and (not bool(reef_probe.get("ignited", true))) and int(reef_probe.get("peak_temp_dc", 9999)) < 1200 \
			and int(reef_probe.get("fire_cells", 1)) == 0,
		"G3.3: Reefing canvas sails in 28.5 kt gale prevents brake fire (< 120°C, 0 fire) & safely drains polder dry!",
		"reef_peak=%.1f°C fire=%d dry=%s" % [
			float(int(reef_probe["peak_temp_dc"])) / 10.0, int(reef_probe["fire_cells"]), str(reef_r["polder_reclaimed_dry"])])

	_check(sim.verify_accounting_balance()["ok"],
		"G3.4: Mill brake repair & storm pumping keep exact 0 cp drift",
		"drift=%d cp" % int(sim.verify_accounting_balance()["drift_cp"]))

	_digest_parts.append(["g3_wind_hazards", sim.state_hash(), int(fire_r["peak_temp_dc"]), int(reef_probe["peak_temp_dc"])])


# ===================================================================== Gate G4: Live MatterSim 380 cm Storm Surge Breach vs Armored Dyke + Emergency Windpump Drain

func _gate_g4_live_mattersim_storm_surge_breach_vs_armored_dyke_and_drain() -> void:
	print("\n[Gate G4] Live C++ MatterSim 380 cm Spring-Tide Storm Surge: Mud-Bank Breach vs Armored Sea-Dyke + Windpump Drain")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 4, "temperate_meadow", 1440 * 210)
	wth.set_weather_override("storm", "Autumn", 20, 260, 315, 90, 9400, 110)

	var salt := SaltworksFisherySim.new(WORLD_SEED + 4, 1440 * 210, 114)
	salt.bind_chronicle(ch)
	var ledger := ItemLedger.new(null, WORLD_SEED + 4, 114, 1440 * 210)
	ledger.join_player(0, 94001, "Reeve Cornelis", "Scheldtmeer Quay", "fjordfolk", 4500)

	var sim := PolderDykeSim.new(WORLD_SEED + 4, 1440 * 210, 114)
	sim.attach_weather_sim(wth)
	sim.attach_saltworks_sim(salt)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 94001, "Reeve Cornelis", 4500)

	var pid_mud := sim.get_polder_id_by_slug("scheldt_saltmarsh_polder")
	var pid_arm := sim.get_polder_id_by_slug("ostend_tulip_polder")

	# Build Unreinforced Mud-Bank Dyke (260 cm crest) on Scheldt polder, and Armored Clay-Fascine Dyke (440 cm crest) on Ostend polder!
	sim.submit_command(0, &"polder_build_sea_dyke", {
		"polder_id": pid_mud, "dyke_grade": "mud_bank", "install_tidal_sluice": true
	})
	sim.submit_command(0, &"polder_build_sea_dyke", {
		"polder_id": pid_arm, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true
	})
	# Reclaim Ostend polder dry BEFORE the storm surge so crops are standing & protected!
	sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid_arm, "stages_active": 3, "sails_reefed": true, "tide_phase": "low_tide"
	})

	# G4.1 NegControl: 380 cm Spring-Tide Storm Surge ruptures Unreinforced Mud-Bank Dyke in live MatterSim!
	var breach_r := sim.submit_command(0, &"polder_test_storm_surge", {
		"polder_id": pid_mud, "surge_cm": 380, "run_live_matter": true
	})
	var b_probe: Dictionary = breach_r["matter_probe"]
	_check(bool(breach_r["ok"]) and bool(breach_r["polder_storm_flooded"]) and (not bool(breach_r["dyke_held_storm_surge"])) \
			and int(breach_r["flooded_polder_cells"]) > 0 and int(breach_r["crop_integrity_bp"]) == 0 \
			and int(breach_r["soil_salinity_bp"]) == 350 and bool(breach_r["saltworks_coupled"]) \
			and int(breach_r["saltworks_site_salinity_bp"]) == 350 and not nf.get_toasts(0).is_empty(),
		"G4.1 NegControl: 380 cm storm surge ruptures Mud-Bank Dyke in live MatterSim -> floods polder, ruins crops & spikes SaltworksFisherySim salinity!",
		"flooded_cells=%d salinity=%d.%02d%% crops=%d%%" % [
			int(breach_r["flooded_polder_cells"]), int(breach_r["soil_salinity_bp"]) / 100,
			int(breach_r["soil_salinity_bp"]) % 100, int(breach_r["crop_integrity_bp"]) / 100])

	# G4.2: Armored Clay-Core & Wicker-Fascine Sea-Dyke holds full 380 cm live MatterSim surge (`0` flooded cells, 100% crops, $i64 Brass Tide-Gauge Standard!)
	var hold_r := sim.submit_command(0, &"polder_test_storm_surge", {
		"polder_id": pid_arm, "surge_cm": 380, "run_live_matter": true
	})
	var h_probe: Dictionary = hold_r["matter_probe"]
	var gauge_item := ledger.get_item(0, int(hold_r["brass_tide_gauge_item_id"]))
	_check(bool(hold_r["ok"]) and bool(hold_r["dyke_held_storm_surge"]) and (not bool(hold_r["polder_storm_flooded"])) \
			and int(hold_r["flooded_polder_cells"]) == 0 and int(hold_r["crop_integrity_bp"]) == 10000 \
			and gauge_item != null and gauge_item.promoted and gauge_item.display_name == "Brass Tide-Gauge Standard" \
			and int(hold_r["brass_tide_gauge_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G4.2: Armored Clay-Fascine Sea-Dyke holds full 380 cm live MatterSim surge (0 flooded cells, 100% crops, $i64 Brass Tide-Gauge Standard!)",
		"crest=%d cm flooded=%d crops=%d%% gauge=0x%s" % [
			int(hold_r["dyke_crest_cm"]), int(hold_r["flooded_polder_cells"]),
			int(hold_r["crop_integrity_bp"]) / 100, RealmRng.to_hex64(int(hold_r["brass_tide_gauge_item_id"])).left(10)])

	# G4.3: Emergency 3-stage windmill scoop-wheel chain drains the storm-flooded Scheldt polder cleanly back to dry soil in live MatterSim!
	var emerg_r := sim.submit_command(0, &"polder_run_windpump_chain", {
		"polder_id": pid_mud, "stages_active": 3, "sails_reefed": true, "tide_phase": "low_tide"
	})
	var ed_probe: Dictionary = emerg_r.get("drain_probe", {})
	_check(bool(emerg_r["ok"]) and bool(emerg_r["polder_reclaimed_dry"]) and (not bool(emerg_r["polder_storm_flooded"])) \
			and int(emerg_r["depth_after_cm"]) == 0 and int(emerg_r["soil_salinity_bp"]) == 20 \
			and bool(ed_probe.get("polder_drained_dry", false)) and int(ed_probe.get("final_bowl_water_cells", -1)) == 0,
		"G4.3: Emergency 3-stage windmill chain pumps storm-flooded polder bowl back dry in live MatterSim (144->0 cells, salt flushed!)",
		"bowl=%d->%d cells salinity=350->%d bp" % [
			int(ed_probe["initial_bowl_water_cells"]), int(ed_probe["final_bowl_water_cells"]), int(emerg_r["soil_salinity_bp"])])

	# G4.4: Bit-determinism of both live C++ MatterSim probes!
	var sp1 := PolderDykeSim.run_storm_surge_matter_probe("mud_bank", 380)
	var sp2 := PolderDykeSim.run_storm_surge_matter_probe("mud_bank", 380)
	var dp1 := PolderDykeSim.run_windpump_drain_matter_probe(3, true)
	var dp2 := PolderDykeSim.run_windpump_drain_matter_probe(3, true)
	_check(bool(sp1["ok"]) and RealmRng.canonical_json(sp1) == RealmRng.canonical_json(sp2) \
			and bool(dp1["ok"]) and RealmRng.canonical_json(dp1) == RealmRng.canonical_json(dp2),
		"G4.4: Live C++ MatterSim storm-surge & 3-stage windpump drainage probes are 100% bit-deterministic",
		"breach_max=%d drain_init=%d->%d" % [
			int(sp1["max_flooded_polder_cells"]), int(dp1["initial_bowl_water_cells"]), int(dp1["final_bowl_water_cells"])])

	_check(int(b_probe["max_flooded_polder_cells"]) > 0 and int(h_probe["max_flooded_polder_cells"]) == 0,
		"G4.5: Direct MatterSim head-to-head confirms mud-bank inundation vs armored sea-dyke zero leakage",
		"mud=%d cells vs armored=%d cells" % [int(b_probe["max_flooded_polder_cells"]), int(h_probe["max_flooded_polder_cells"])])

	_digest_parts.append(["g4_storm_surge", sim.state_hash(), int(b_probe["max_flooded_polder_cells"]), int(h_probe["max_flooded_polder_cells"]), int(ed_probe["cells_drained"])])


# ===================================================================== Gate G5: Ancient Spade-Right Law, +320% Tulip/Wheat Harvest & 3 Promoted $i64 Deeds

func _gate_g5_spade_right_flood_law_tulip_harvest_and_i64_charters() -> void:
	print("\n[Gate G5] Ancient *Spade-Right* (`Spaderecht`) Forfeiture Law (TrialSim + NoticeFeed), +320% Tulip Harvest & 3 $i64 Artifacts")
	var ch := _make_live_chronicle(114)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = nf
	var wth := WeatherClimateSim.new(WORLD_SEED + 5, "temperate_meadow", 1440 * 180)
	wth.set_weather_override("clear", "Spring", 11, 140, 265, 150, 0, 800)

	var estates := ManorEstateSim.new(WORLD_SEED + 5, 1440 * 180, 114)
	estates.bind_chronicle(ch)
	estates.join_slot(0, 95001, "Dyke-Reeve Willem", 4500)
	estates.join_slot(1, 95002, "Baron Slothdyke", 4500)
	var est1_r := estates.purchase_deed(1, "rustic_cottage", 1, "Slothdyke Marsh Croft")
	var est1_id := int(est1_r["estate_id"])

	var ledger := ItemLedger.new(null, WORLD_SEED + 5, 114, 1440 * 180)
	ledger.join_player(0, 95001, "Dyke-Reeve Willem", "Oostdam Lowlands", "hearthfolk", 4500)
	ledger.join_player(1, 95002, "Baron Slothdyke", "Scheldtmeer Quay", "hearthfolk", 4500)

	var sim := PolderDykeSim.new(WORLD_SEED + 5, 1440 * 180, 114)
	sim.attach_weather_sim(wth)
	sim.attach_estate_sim(estates)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(0, 95001, "Dyke-Reeve Willem", 4500)
	sim.join_slot(1, 95002, "Baron Slothdyke", 4500)

	var pid0 := sim.get_polder_id_by_slug("ostend_tulip_polder")
	var pid1 := sim.get_polder_id_by_slug("scheldt_saltmarsh_polder")
	sim.link_estate_to_polder(pid1, est1_id, 1)

	# G5.1: Dutiful Slot 0 builds armored dyke, reclaims dry, withstands 380 cm surge, & charters Water-Board -> earns ALL 3 promoted $i64 artifacts & is immune to Spade-Right!
	sim.submit_command(0, &"polder_build_sea_dyke", {"polder_id": pid0, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true})
	var p0_pump := sim.submit_command(0, &"polder_run_windpump_chain", {"polder_id": pid0, "stages_active": 3, "sails_reefed": false, "tide_phase": "low_tide"})
	var p0_surge := sim.submit_command(0, &"polder_test_storm_surge", {"polder_id": pid0, "surge_cm": 380, "run_live_matter": true})
	var p0_charter := sim.submit_command(0, &"polder_enforce_spade_right", {"polder_id": pid0, "target_slot": 0, "action": "charter_water_board"})
	var dutiful_immune := sim.submit_command(1, &"polder_enforce_spade_right", {"polder_id": pid0, "target_slot": 0, "action": "drive_spade_forfeit"})

	var it_charter := ledger.get_item(0, int(p0_charter["water_board_charter_item_id"]))
	var it_deed := ledger.get_item(0, int(p0_pump["freehold_deed_item_id"]))
	var it_gauge := ledger.get_item(0, int(p0_surge["brass_tide_gauge_item_id"]))
	_check(bool(p0_charter["ok"]) and (not bool(dutiful_immune["ok"])) and String(dutiful_immune["error"]) == "no_spade_right_violation" \
			and it_charter != null and it_charter.promoted and it_charter.display_name == "Dyke-Reeve Water-Board Charter" \
			and it_deed != null and it_deed.promoted and it_deed.display_name == "Reclaimed Polder Freehold Deed" \
			and it_gauge != null and it_gauge.promoted and it_gauge.display_name == "Brass Tide-Gauge Standard" \
			and int(p0_charter["water_board_charter_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(p0_pump["freehold_deed_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and int(p0_surge["brass_tide_gauge_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G5.1: Dutiful Dyke-Reeve earns ALL 3 promoted $i64 artifacts (Water-Board Charter, Freehold Deed, Brass Tide-Gauge) & is immune to Spade-Right!",
		"items=%d charter=0x%s" % [ledger.list_items(0).size(), RealmRng.to_hex64(int(p0_charter["water_board_charter_item_id"])).left(10)])

	# G5.2 Legal NegControl: Negligent Slot 1 shirks dyke maintenance -> ancient *Spade-Right* forfeiture (`spade_duty_neglect_forfeit`, 390 cp fine, estate transfer, Proclamation!)
	sim.submit_command(1, &"polder_enforce_spade_right", {"polder_id": pid1, "target_slot": 1, "action": "shirk_dyke_duty"})
	var spade_r := sim.submit_command(0, &"polder_enforce_spade_right", {"polder_id": pid1, "target_slot": 1, "action": "drive_spade_forfeit"})
	var tr1 := tsim.get_slot_status(1)
	var est1_after := estates.get_estate(est1_id)
	_check(bool(spade_r["ok"]) and String(spade_r["charge"]) == "spade_duty_neglect_forfeit" \
			and int(spade_r["fine_assessed_cp"]) == 390 and int(spade_r["fine_paid_cp"]) == 390 \
			and bool(spade_r["spade_planted"]) and bool(spade_r["estate_transferred"]) \
			and int(est1_after["owner_slot"]) == 0 and bool(tr1["wanted"]) and int(tr1["bounty_cp"]) == 390 \
			and String(spade_r["proclamation"]).contains("SPADE-RIGHT PROCLAMATION") \
			and not nf.get_toasts(1).is_empty(),
		"G5.2 Legal NegControl: Ancient *Spade-Right* drives ceremonial spade into shirked dyke (`spade_duty_neglect_forfeit`, 390 cp fine, estate liability transferred!)",
		"fine=%d cp trial_bounty=%d cp new_estate_owner=%d" % [int(spade_r["fine_paid_cp"]), int(tr1["bounty_cp"]), int(est1_after["owner_slot"])])

	# G5.3: Reclaimed Royal Tulips & Wheat Harvest -> exact +320% uplift vs raw marsh reeds (and unreclaimed bog rejects tulips!)
	var bog_rej := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid1, "crop_kind": "royal_tulips", "acres": 10})
	var reeds_r := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid1, "crop_kind": "marsh_reeds", "acres": 10})
	var wheat_r := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid0, "crop_kind": "polder_wheat", "acres": 10})
	var tulip_r := sim.submit_command(0, &"polder_harvest_reclaimed_tulips", {"polder_id": pid0, "crop_kind": "royal_tulips", "acres": 10})
	_check((not bool(bog_rej["ok"])) and String(bog_rej["error"]) == "polder_not_reclaimed_dry" \
			and bool(reeds_r["ok"]) and int(reeds_r["gross_cp"]) == 250 \
			and bool(wheat_r["ok"]) and int(wheat_r["gross_cp"]) == 1050 and int(wheat_r["yield_uplift_bp"]) == 32000 \
			and bool(tulip_r["ok"]) and int(tulip_r["gross_cp"]) == 1470 and int(tulip_r["yield_uplift_bp"]) == 32000,
		"G5.3: Reclaimed polder wheat (1050 vs 250 cp = +320%!) & Royal Tulips (1470 cp) thrive while drowned bog rejects crops!",
		"reeds=%d cp wheat=%d cp (+%d%%) tulips=%d cp" % [
			int(reeds_r["gross_cp"]), int(wheat_r["gross_cp"]), int(wheat_r["yield_uplift_bp"]) / 100, int(tulip_r["gross_cp"])])

	var bal := sim.verify_accounting_balance()
	_check(bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G5.4: Water-Board vault, assessments, 390 cp Spade-Right fine & harvest revenues hold exact 0 cp drift",
		"vault=%d cp assessments=%d cp fines=%d cp drift=%d cp" % [
			int(bal["water_board_vault_cp"]), int(bal["total_dyke_assessments_cp"]),
			int(bal["total_spade_fines_cp"]), int(bal["drift_cp"])])

	_digest_parts.append(["g5_spade_law", sim.state_hash(), int(tr1["bounty_cp"]), int(bal["water_board_vault_cp"]), int(tulip_r["gross_cp"])])


# ===================================================================== Gate G6: Strict 2P Co-op Isolation, Format-3 .rlmsav & Static Hygiene

func _gate_g6_2p_coop_isolation_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession/PlayerSlots Isolation, Lossless $i64 Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(114)
	var session := GameSession.new(WORLD_SEED + 6, "polders-2p-coop", true)
	var sl0 := session.slots.join(96001, 0, 0)
	var sl1 := session.slots.join(96002, 0, 1)
	session.notice_feed.register_slot(sl0)
	session.notice_feed.register_slot(sl1)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 114)
	tsim.notice_feed = session.notice_feed
	var wth := WeatherClimateSim.new(WORLD_SEED + 6, "temperate_meadow", 1440 * 20)
	wth.set_weather_override("clear", "Spring", 12, 130, 260, 145, 0, 800)

	var ledger := ItemLedger.new(null, WORLD_SEED + 6, 114, 1440 * 20)
	ledger.join_player(sl0, 96001, "Dyke-Reeve Clara", "Zuidhaven Delta", "hearthfolk", 4500)
	ledger.join_player(sl1, 96002, "Shirker Dirck", "Scheldtmeer Quay", "hearthfolk", 4500)

	var sim := PolderDykeSim.new(WORLD_SEED + 6, 1440 * 20, 114)
	sim.attach_weather_sim(wth)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(session.notice_feed)
	sim.attach_item_ledger(ledger)
	sim.bind_chronicle(ch)
	sim.join_slot(sl0, 96001, "Dyke-Reeve Clara", 4500)
	sim.join_slot(sl1, 96002, "Shirker Dirck", 4500)

	var pid0 := sim.get_polder_id_by_slug("zuider_fen_polder")
	var pid1 := sim.get_polder_id_by_slug("scheldt_saltmarsh_polder")

	# Slot 0: Dutiful armoured dyke + 3-stage reclamation + 380 cm storm-surge hold + Water-Board charter!
	sim.submit_command(sl0, &"polder_build_sea_dyke", {"polder_id": pid0, "dyke_grade": "armored_clay_fascine", "install_tidal_sluice": true})
	var r0_deed := sim.submit_command(sl0, &"polder_run_windpump_chain", {"polder_id": pid0, "stages_active": 3, "sails_reefed": false, "tide_phase": "low_tide"})
	var r0_gauge := sim.submit_command(sl0, &"polder_test_storm_surge", {"polder_id": pid0, "surge_cm": 380, "run_live_matter": true})
	var r0_ch := sim.submit_command(sl0, &"polder_enforce_spade_right", {"polder_id": pid0, "target_slot": sl0, "action": "charter_water_board"})

	# Slot 1: Shirked mud-bank dyke -> 380 cm breach + Spade-Right forfeiture!
	sim.submit_command(sl1, &"polder_build_sea_dyke", {"polder_id": pid1, "dyke_grade": "mud_bank", "install_tidal_sluice": false})
	sim.submit_command(sl1, &"polder_test_storm_surge", {"polder_id": pid1, "surge_cm": 380, "run_live_matter": true})
	sim.submit_command(sl1, &"polder_enforce_spade_right", {"polder_id": pid1, "target_slot": sl1, "action": "shirk_dyke_duty"})
	sim.submit_command(sl0, &"polder_enforce_spade_right", {"polder_id": pid1, "target_slot": sl1, "action": "drive_spade_forfeit"})

	var st0 := sim.get_slot_state(sl0)
	var st1 := sim.get_slot_state(sl1)
	var tr0 := tsim.get_slot_status(sl0)
	var tr1 := tsim.get_slot_status(sl1)

	_check(int(st0["spade_forfeitures_suffered"]) == 0 and int(st0["storm_surges_held"]) == 1 \
			and (not bool(tr0["wanted"])) and int(tr0["bounty_cp"]) == 0 and ledger.list_items(sl0).size() == 3 \
			and int(st1["spade_forfeitures_suffered"]) == 1 and int(st1["storm_breaches_suffered"]) == 1 \
			and bool(tr1["wanted"]) and int(tr1["bounty_cp"]) == 390 and ledger.list_items(sl1).is_empty() \
			and sim.verify_accounting_balance()["ok"],
		"G6.1: Strict 2P Co-op isolation — Slot 0 Dyke-Reeve (0 bounty, 3 $i64 artifacts) vs Slot 1 Shirker (390 cp bounty, 0 items, 0 leakage!)",
		"s0_bounty=%d s0_items=%d | s1_bounty=%d s1_items=%d" % [
			int(tr0["bounty_cp"]), ledger.list_items(sl0).size(), int(tr1["bounty_cp"]), ledger.list_items(sl1).size()])

	# G6.2: Lossless $i64 export_state_dict / import_state_dict round-trip & checksum tamper rejection!
	var snap := sim.export_state_dict(true)
	var rt_dict := PolderDykeSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["water_board_vault_cp"] = 9999999
	var imp_bad := PolderDykeSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 6 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G6.2: export_state_dict / import_state_dict lossless $i64 round-trip & checksum tamper rejection",
		"hash=%s tamper='%s'" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# G6.3: SaveGame Format-3 `.rlmsav` binary envelope round-trip (`ECON` + `LDGR`) with literal "$i64" & corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://polders_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var ledger_rt := ItemLedger.new(null, WORLD_SEED + 6, 114, 1440 * 20)
	var unp := PolderDykeSim.unpack_format3_envelope(disk_bytes, ledger_rt)
	var sim_rt: PolderDykeSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := PolderDykeSim.unpack_format3_envelope(bad_magic)
	var r_bc := PolderDykeSim.unpack_format3_envelope(bad_crc)

	var id_deed := int(r0_deed["freehold_deed_item_id"])
	var id_gauge := int(r0_gauge["brass_tide_gauge_item_id"])
	var id_ch := int(r0_ch["water_board_charter_item_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and bool(unp["ledger_restored"]) and ledger_rt.get_item(0, id_deed) != null \
		and ledger_rt.get_item(0, id_gauge) != null and ledger_rt.get_item(0, id_ch) != null \
		and sim_rt.state_hash() == sim.state_hash() and sim_rt.world_seed == WORLD_SEED + 6 \
		and sim_rt.polders.has(pid0) and bool(sim_rt.verify_accounting_balance()["ok"]) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.3: SaveGame Format-3 .rlmsav lossless $i64 round-trip (ECON+LDGR) + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.4: Static Hygiene Scan across ALL scripts in game/livelihoods/polders/**
	var files := _list_gd_files("res://livelihoods/polders")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY" + "_[A-Z0-9_]+|MOUSE_BUTTON" + "_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_" + "player\\s*\\(")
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
		"G6.4 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 forbidden save names across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g6_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(pid0), RealmRng.to_hex64(id_ch)])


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
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
