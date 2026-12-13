extends SceneTree
## Integrated Headless 30-Gate Suite for High-Seas Shipwreck Salvage, Inverted Oak Diving Bells,
## Pearl-Diving, Sunken Treasure Galleons & Admiralty Wreckers' Law (`game/world/salvage/`).
##
## Run TWICE after `--import` for 100% bit-identical SHA-256 SALVAGE_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://world/salvage/tests/test_shipwreck_salvage_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9601960196019601  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX SHIPWRECK SALVAGE, DIVING BELLS, PEARL-DIVING & ADMIRALTY WRECKERS' LAW GATE SUITE ===")

	ShipwreckSalvageSim.ensure_commands_registered()

	_gate_g1_commands_and_16_salvage_dioramas()
	_gate_g2_chronicle_cartography_reef_charts_and_weather_gale()
	_gate_g3_live_mattersim_diving_bell_air_barrel_and_hypothermia()
	_gate_g4_pearl_diving_royal_mint_assay_and_admiralty_moiety()
	_gate_g5_admiralty_false_beacon_wreckers_law_trial_and_forfeiture()
	_gate_g6_strict_2p_coop_gamesession_isolation()
	_gate_g7_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("SALVAGE_DIGEST=%s" % digest)
	print("=== SALVAGE GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 109) -> Object:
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


# ===================================================================== Gate G1: 5 CommandOps & 4x4=16 Salvage Dioramas

func _gate_g1_commands_and_16_salvage_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped CommandOps (GameSession/CommandBus) & 4 Salvage Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ShipwreckSalvageSim.SALVAGE_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"salvage_lower_diving_bell", {"wreck_id": 123})

	# Verify live GameSession + PlayerSlots + CommandBus dispatch directly into ShipwreckSalvageSim!
	var session := GameSession.new(WORLD_SEED, "salvage-bus-test", true)
	var s0_idx := session.slots.join(81001, 0, 0)
	var sim_bus := ShipwreckSalvageSim.new(WORLD_SEED, 1440, 108)
	sim_bus.join_slot(s0_idx, 81001, "Captain_Bus", 2500)
	var bus_ok_cnt := [0]
	session.bus.sim_sink = func(c: GameCommand) -> void:
		var r := sim_bus.execute_command(c)
		if bool(r.get("ok", false)):
			bus_ok_cnt[0] = int(bus_ok_cnt[0]) + 1
	var w_cog := sim_bus.get_wreck_id_by_archetype("hanseatic_spice_cog")
	var w_rec := sim_bus.get_wreck(w_cog)
	var cmd := GameCommand.make(81001, &"salvage_chart_wreck", {
		"wreck_id": w_cog, "grid_x": int(w_rec["grid_x"]), "grid_z": int(w_rec["grid_z"])
	}, s0_idx, 1)
	var sub_err := session.bus.submit(cmd)
	var flushed := session.bus.flush()

	_check(cmds_ok and ShipwreckSalvageSim.SALVAGE_COMMANDS.size() == 5 and bad_args != "" \
			and sub_err == "" and flushed == 1 and int(bus_ok_cnt[0]) == 1,
		"G1.1: All 5 slot-scoped CommandOps registered, arg schema enforced & routed via GameSession/CommandBus",
		"ops=%d flushed=%d bad_arg='%s'" % [ShipwreckSalvageSim.SALVAGE_COMMANDS.size(), flushed, bad_args])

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

	for i in SalvageVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = SalvageVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := SalvageVoxelBuilder.plan_for({"diorama_id": did, "seed": 9600 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], SalvageVoxelBuilder.GROUND_PAD_DEPTH)
			var res := SalvageVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := SalvageVoxelBuilder.plan_for({"diorama_id": did, "seed": 9600 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], SalvageVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := SalvageVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], SalvageVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := SalvageVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and north_hashes.size() == 4 and max_pal < 255 and cloth_all_ok and heraldry_all_ok,
		"G1.6: All 16 salvage builds verified — 4/4 distinct dioramas, 0 floaters, 0 overflow, matte cloth §3.4 & Heraldry RoT",
		"builds=%d distinct=%d/4 max_pal=%d/255 cloth=%s rot=%s" % [
			total_builds, north_hashes.size(), max_pal, str(cloth_all_ok), str(heraldry_all_ok)])

	# 3 Negative Controls: injected floating voxel, lot overflow & swaying lagoon sun awning MUST be caught!
	var nc_p := SalvageVoxelBuilder.plan_for({"diorama_id": &"pearl_divers_lagoon_sorting_wharf", "seed": 9699})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], SalvageVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := SalvageVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"dstone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 60, nc_o.y + 62, nc_o.z + 90, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 10, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var awning_id := int((bad_pal.groups[&"sail_blue"] as Array)[0])
	(bad_entries[awning_id] as Array)[1] = 0.42
	var cloth_neg := SalvageVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying lagoon awning caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Maritime + Shipyard + Cartography + Weather Gale

func _gate_g2_chronicle_cartography_reef_charts_and_weather_gale() -> void:
	print("\n[Gate G2] Live Chronicle + Maritime + Shipyard + CartographySim Reef Discovery Gate & WeatherClimateSim Gale")
	var ch := _make_live_chronicle(109)
	var nf := NoticeFeed.new(true)
	var msim := MaritimeShippingSim.new(WORLD_SEED + 2, 1440)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)

	var carto := CartographySim.new(WORLD_SEED + 2, 1440, 108)
	carto.attach_notice_feed(nf)
	carto.sync_from_chronicle(ch)
	carto.join_slot(0, 82001, "Captain Brine")

	var wth := WeatherClimateSim.new(WORLD_SEED + 2, "wetland_coastal", 1440)
	var syard := ShipyardArmadaSim.new(WORLD_SEED + 2, 14 * 1440, 108)
	syard.sync_from_chronicle(ch)
	var srids := syard.list_realm_ids()
	syard.join_slot(0, 82001, "Captain Brine", srids[0], 4500)
	var s_dy := syard.list_dockyard_ids()[0]
	var sl_r := syard.submit_command(0, &"shipyard_lay_keel", {
		"dockyard_id": s_dy, "vessel_class": "hanseatic_cog", "timber_grade": "seasoned_oak", "ship_name": "HMS Belltender"
	})
	var sloop_vid := int(sl_r["vessel_id"])
	syard.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": sloop_vid, "action": "advance_stage"})
	syard.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": sloop_vid, "action": "advance_stage"})
	syard.submit_command(0, &"shipyard_advance_or_launch", {"vessel_id": sloop_vid, "action": "launch"})

	var sim := ShipwreckSalvageSim.new(WORLD_SEED + 2, 1440, 108)
	sim.attach_maritime_sim(msim)
	sim.attach_shipyard_sim(syard)
	sim.attach_cartography_sim(carto)
	sim.attach_weather_sim(wth)
	sim.attach_notice_feed(nf)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.join_slot(0, 82001, "Captain Brine", 3000)
	var link_r := sim.link_shipyard_salvage_sloop(0, sloop_vid)

	_check(bool(sync_r["ok"]) and sim.chronicle_bound and sim.list_wreck_ids().size() == 4 \
			and sim.list_headland_port_ids().size() >= 2 and bool(link_r["ok"]),
		"G2.1: Live Chronicle + MaritimeShippingSim + ShipyardArmadaSim anchor 4 wrecks, coastal headlands & salvage sloop",
		"wrecks=%d ports=%d sloop='%s'" % [sim.list_wreck_ids().size(), sim.list_headland_port_ids().size(), String(link_r.get("barge_name", ""))])

	# G2.2: Reef Chart Discovery Gate (`wreck_uncharted` rejected -> CartographySim charts cell & places treasure pin!)
	var w_cog := sim.get_wreck_id_by_archetype("hanseatic_spice_cog")
	var cog_d := sim.get_wreck(w_cog)
	var unch_r := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_cog, "air_barrel_hose_active": false, "deck_warming_brazier_on": false
	})
	var bad_coord := sim.submit_command(0, &"salvage_chart_wreck", {
		"wreck_id": w_cog, "grid_x": 0, "grid_z": 0
	})
	var chart_r := sim.submit_command(0, &"salvage_chart_wreck", {
		"wreck_id": w_cog, "grid_x": int(cog_d["grid_x"]), "grid_z": int(cog_d["grid_z"])
	})
	var pins0 := carto.list_pins(0, "treasure")

	_check((not bool(unch_r["ok"])) and String(unch_r["error"]) == "wreck_uncharted" \
			and (not bool(bad_coord["ok"])) and String(bad_coord["error"]) == "reef_coordinates_off_bearing" \
			and bool(chart_r["ok"]) and bool(chart_r["cartography_verified"]) \
			and int(chart_r["cartography_fog_after"]) == CartographySim.FOG_CHARTED \
			and int(chart_r["cartography_pin_id"]) > RealmRng.MAX_JSON_SAFE_INT and pins0.size() == 1,
		"G2.2: Uncharted dive rejected (`wreck_uncharted`); CartographySim reef survey unlocks cell & pins treasure coord",
		"fog=%d->%d pins=%d" % [int(chart_r["cartography_fog_before"]), int(chart_r["cartography_fog_after"]), pins0.size()])

	# G2.3: WeatherClimateSim Gale Sea-State Gate -> `capstan_hawser_snapped` abort vs Calm clean dive!
	wth.set_weather_override("storm", "Autumn", 14, 290, 210, 95, 9200, 95)
	var gale_r := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_cog, "air_barrel_hose_active": false, "deck_warming_brazier_on": false
	})
	# Now calm summer seas -> 12m cog succeeds cleanly WITHOUT air-barrel hose!
	wth.set_weather_override("clear", "Summer", 11, 65, 180, 195, 0, 800)
	var calm_r := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_cog, "air_barrel_hose_active": false, "deck_warming_brazier_on": false
	})

	_check((not bool(gale_r["ok"])) and String(gale_r["error"]) == "capstan_hawser_snapped" \
			and int(gale_r["treasure_recovered"]) == 0 and String(gale_r["sea_state"]) == "gale" \
			and bool(calm_r["ok"]) and String(calm_r["outcome"]) == "recovered_clean" \
			and int(calm_r["depth_m"]) == 12 and int(calm_r["recovery_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G2.3: WeatherClimateSim gale triggers `capstan_hawser_snapped` (0 recovered); calm sea 12m cog succeeds cleanly",
		"gale_wind=%d dkts -> calm_o2=%d bp" % [int(gale_r["wind_speed_dkts"]), int(calm_r["bell_o2_bp"])])

	# G2.4: Hull decay timer advances cleanly & zeroes elapsed hulls!
	var w_car := sim.get_wreck_id_by_archetype("sunken_bullion_carrack")
	var dec_pre := int(sim.get_wreck(w_car)["hull_decay_days_remaining"])
	sim.advance_hull_decay_days(15)
	var dec_post := int(sim.get_wreck(w_car)["hull_decay_days_remaining"])
	_check(dec_post == dec_pre - 15 and sim.verify_accounting_balance()["ok"],
		"G2.4: Hull decay timer ticks deterministically & accounting balance stays 0 cp drift",
		"decay=%d->%d days drift=%d cp" % [dec_pre, dec_post, int(sim.verify_accounting_balance()["drift_cp"])])

	_digest_parts.append(["g2_carto_weather", sim.state_hash(), int(calm_r["bell_o2_bp"])])


# ===================================================================== Gate G3: Live C++ MatterSim Diving-Bell Physics

func _gate_g3_live_mattersim_diving_bell_air_barrel_and_hypothermia() -> void:
	print("\n[Gate G3] Live C++ MatterSim Diving-Bell Physics — Air-Barrel Replenishment (>14m) & Winter Abyssal Hypothermia (<6°C)")
	var ch := _make_live_chronicle(109)
	var nf := NoticeFeed.new(true)
	var wth := WeatherClimateSim.new(WORLD_SEED + 3, "wetland_coastal", 1440)
	var sim := ShipwreckSalvageSim.new(WORLD_SEED + 3, 1440, 108)
	sim.attach_weather_sim(wth)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 83001, "Master Diver Thorne", 4000)

	var w_car := sim.get_wreck_id_by_archetype("sunken_bullion_carrack")      # 24m
	var w_can := sim.get_wreck_id_by_archetype("armada_bronze_cannon_wreck")  # 20m
	var car_d := sim.get_wreck(w_car)
	var can_d := sim.get_wreck(w_can)
	sim.submit_command(0, &"salvage_chart_wreck", {"wreck_id": w_car, "grid_x": int(car_d["grid_x"]), "grid_z": int(car_d["grid_z"])})
	sim.submit_command(0, &"salvage_chart_wreck", {"wreck_id": w_can, "grid_x": int(can_d["grid_x"]), "grid_z": int(can_d["grid_z"])})

	# G3.1: Descending to 24m WITHOUT air-supply barrel hose -> `diving_bell_air_exhausted` emergency abort (0 treasure!)
	wth.set_weather_override("clear", "Summer", 12, 70, 180, 185, 0, 800)
	var no_air := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_car, "air_barrel_hose_active": false, "deck_warming_brazier_on": false
	})
	_check((not bool(no_air["ok"])) and String(no_air["error"]) == "diving_bell_air_exhausted" \
			and int(no_air["treasure_recovered"]) == 0 and int(no_air["bell_o2_bp"]) < ShipwreckSalvageSim.MIN_SAFE_O2_BP \
			and not bool(sim.get_wreck(w_car)["salvaged"]),
		"G3.1 NegControl: 24m dive WITHOUT air-barrel hose triggers `diving_bell_air_exhausted` (0 treasure recovered!)",
		"depth=24m o2=%d bp (<%d bp)" % [int(no_air["bell_o2_bp"]), ShipwreckSalvageSim.MIN_SAFE_O2_BP])

	# G3.2: Deep Winter Ocean (4.5°C / 45 dc) WITH air-barrel hose BUT WITHOUT deck warming brazier -> live MatterSim `abyssal_hypothermia_abort` (< 6.0°C)!
	wth.set_weather_override("clear", "Winter", 10, 85, 190, 10, 0, 750)
	var cold_abort := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": false, "sea_temp_dc": 45
	})
	var cold_probe: Dictionary = cold_abort.get("matter_probe", {})
	_check((not bool(cold_abort["ok"])) and String(cold_abort["error"]) == "abyssal_hypothermia_abort" \
			and int(cold_abort["treasure_recovered"]) == 0 and int(cold_abort["diver_temp_dc"]) < ShipwreckSalvageSim.HYPOTHERMIA_THRESHOLD_DC \
			and bool(cold_probe.get("hypothermia_abort", false)) and (cold_probe.get("temp_curve_dc", []) as Array).size() == 10,
		"G3.2 NegControl: Freezing 4.5°C winter sea without deck brazier chills live MatterSim diver < 6.0°C (`abyssal_hypothermia_abort`!)",
		"sea=4.5°C diver_core=%.1f°C (<6.0°C)" % [float(int(cold_abort["diver_temp_dc"])) / 10.0])

	# G3.3: SAME Freezing 4.5°C Winter Ocean WITH air-barrel hose AND oilskin woollens + deck warming brazier -> SAFE 24m Bullion Recovery!
	var warm_ok := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": true, "sea_temp_dc": 45
	})
	var warm_probe: Dictionary = warm_ok.get("matter_probe", {})
	_check(bool(warm_ok["ok"]) and String(warm_ok["outcome"]) == "recovered_clean" \
			and int(warm_ok["bell_o2_bp"]) >= 7200 and int(warm_ok["diver_temp_dc"]) >= ShipwreckSalvageSim.SAFE_WARM_RECOVERY_DC \
			and int(warm_ok["recovery_id"]) > RealmRng.MAX_JSON_SAFE_INT and bool(warm_probe.get("safe_dive", false)),
		"G3.3: Air-barrel hose + deck warming charcoal brazier sustain live MatterSim diver warmth & O2 for 24m bullion carrack recovery!",
		"depth=24m o2=%d bp diver_core=%.1f°C (vs %.1f°C cold)" % [
			int(warm_ok["bell_o2_bp"]), float(int(warm_ok["diver_temp_dc"])) / 10.0, float(int(cold_abort["diver_temp_dc"])) / 10.0])

	# G3.4: 20m Armada Bronze Cannon Wreck also rejects unreplenished dive & recovers cast-bronze culverin WITH air-barrel hose!
	wth.set_weather_override("clear", "Summer", 13, 60, 175, 190, 0, 800)
	var can_no_air := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_can, "air_barrel_hose_active": false, "deck_warming_brazier_on": false
	})
	var can_ok := sim.submit_command(0, &"salvage_lower_diving_bell", {
		"wreck_id": w_can, "air_barrel_hose_active": true, "deck_warming_brazier_on": false
	})
	_check((not bool(can_no_air["ok"])) and String(can_no_air["error"]) == "diving_bell_air_exhausted" \
			and bool(can_ok["ok"]) and String(can_ok["trophy_name"]) == "Recovered Bronze Ship-Culverin",
		"G3.4: 20m Armada wreck requires air-barrel hose & recovers cast-bronze ship-culverin cleanly",
		"20m_no_air_o2=%d bp -> with_hose_o2=%d bp" % [int(can_no_air["bell_o2_bp"]), int(can_ok["bell_o2_bp"])])

	# G3.5: Direct MatterSim thermal probe repeatability check (identical curve across two runs!)
	var p1 := ShipwreckSalvageSim.run_diving_bell_matter_probe(24, 45, true, true)
	var p2 := ShipwreckSalvageSim.run_diving_bell_matter_probe(24, 45, true, true)
	_check(bool(p1["ok"]) and RealmRng.canonical_json(p1) == RealmRng.canonical_json(p2),
		"G3.5: Live C++ MatterSim diving-bell thermal probe is 100% bit-deterministic across repeated runs",
		"core=%.1f°C curve_pts=%d" % [float(int(p1["diver_temp_dc"])) / 10.0, (p1["temp_curve_dc"] as Array).size()])

	_digest_parts.append(["g3_mattersim_bell", sim.state_hash(), int(cold_abort["diver_temp_dc"]), int(warm_ok["diver_temp_dc"])])


# ===================================================================== Gate G4: Pearl-Diving, RoyalMintSim Assay & 2/3 : 1/3 Moiety

func _gate_g4_pearl_diving_royal_mint_assay_and_admiralty_moiety() -> void:
	print("\n[Gate G4] Lagoon Pearl-Diving, Live RoyalMintSim Bullion Assay, 2/3 : 1/3 $i64 Moiety (0 cp Drift) & Contraband Seizure")
	var ch := _make_live_chronicle(109)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 109)
	tsim.notice_feed = nf
	var mint := RoyalMintSim.new(WORLD_SEED + 4, 1440, 108)
	mint.bind_chronicle(ch)
	var ledger := ItemLedger.new(null, WORLD_SEED + 4, 108, 1440)
	ledger.join_player(0, 84001, "Salvor Sterling", "Port Aurelia", "imperial", 4000)
	ledger.join_player(1, 84002, "Pilferer Vane", "Port Aurelia", "fjordfolk", 4000)

	var sim := ShipwreckSalvageSim.new(WORLD_SEED + 4, 1440, 108)
	sim.attach_royal_mint_sim(mint)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 84001, "Salvor Sterling", 4000)
	sim.join_slot(1, 84002, "Pilferer Vane", 4000)

	var w_car := sim.get_wreck_id_by_archetype("sunken_bullion_carrack")
	var w_can := sim.get_wreck_id_by_archetype("armada_bronze_cannon_wreck")
	var w_prl := sim.get_wreck_id_by_archetype("warm_lagoon_pearl_bed")
	var w_cog := sim.get_wreck_id_by_archetype("hanseatic_spice_cog")

	for wid: int in [w_car, w_can, w_prl]:
		var wd := sim.get_wreck(wid)
		sim.submit_command(0, &"salvage_chart_wreck", {"wreck_id": wid, "grid_x": int(wd["grid_x"]), "grid_z": int(wd["grid_z"])})
	var cog_d := sim.get_wreck(w_cog)
	sim.submit_command(1, &"salvage_chart_wreck", {"wreck_id": w_cog, "grid_x": int(cog_d["grid_x"]), "grid_z": int(cog_d["grid_z"])})

	# Slot 0 recovers Gold Bullion Carrack (1800 cp), Bronze Cannon Wreck (1355 cp -> non-multiple of 3!), and Pearl Reef!
	var d_car := sim.submit_command(0, &"salvage_lower_diving_bell", {"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": true})
	var d_can := sim.submit_command(0, &"salvage_lower_diving_bell", {"wreck_id": w_can, "air_barrel_hose_active": true, "deck_warming_brazier_on": false})
	var h_prl := sim.submit_command(0, &"salvage_harvest_pearl_reef", {"wreck_id": w_prl, "basket_dives": 3})

	_check(bool(h_prl["ok"]) and int(h_prl["oysters_opened"]) >= 42 and int(h_prl["orient_pearls"]) >= 9 \
			and int(h_prl["gross_value_cp"]) > 0,
		"G4.1: Warm Lagoon Pearl-Diving harvests oyster baskets & Orient Pearls deterministically",
		"baskets=3 oysters=%d orient_pearls=%d gross=%d cp" % [
			int(h_prl["oysters_opened"]), int(h_prl["orient_pearls"]), int(h_prl["gross_value_cp"])])

	# Settle all 3 recoveries with Royal Admiralty Receiver-of-Wreck (`declare_to_receiver = true`)!
	var m_car := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(d_car["recovery_id"]), "declare_to_receiver": true})
	var m_can := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(d_can["recovery_id"]), "declare_to_receiver": true})
	var m_prl := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(h_prl["recovery_id"]), "declare_to_receiver": true})

	var it_gold := ledger.get_item(0, int(m_car["minted_item_id"]))
	var it_can := ledger.get_item(0, int(m_can["minted_item_id"]))
	var it_prl := ledger.get_item(0, int(m_prl["minted_item_id"]))

	_check(bool(m_car["ok"]) and bool(m_car["mint_coupled"]) and int(m_car["assayed_fineness_bp"]) == RoyalMintSim.FLORIN_FINENESS_BP \
			and int(m_car["salvor_share_cp"]) == 1200 and int(m_car["crown_moiety_cp"]) == 600 and int(m_car["split_drift_cp"]) == 0 \
			and bool(m_can["ok"]) and (int(m_can["salvor_share_cp"]) + int(m_can["crown_moiety_cp"])) == int(m_can["gross_cp"]) \
			and int(m_can["split_drift_cp"]) == 0,
		"G4.2: Live RoyalMintSim bullion assay & exact 2/3 : 1/3 Admiralty Receiver-of-Wreck moiety split (0 cp drift on even & odd totals!)",
		"gold=%d+%d=%d cp | cannon=%d+%d=%d cp (mint=%s)" % [
			int(m_car["salvor_share_cp"]), int(m_car["crown_moiety_cp"]), int(m_car["gross_cp"]),
			int(m_can["salvor_share_cp"]), int(m_can["crown_moiety_cp"]), int(m_can["gross_cp"]),
			String(m_car["mint_standard"])])

	_check(it_gold != null and it_gold.promoted and it_gold.display_name == "Salvaged Spanish-Style Gold Bullion Bar" \
			and int(m_car["minted_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and it_can != null and it_can.promoted and it_can.display_name == "Recovered Bronze Ship-Culverin" \
			and it_prl != null and it_prl.promoted and it_prl.display_name == "Royal Orient Pearl Strand",
		"G4.3: All 3 promoted $i64 ItemLedger trophies minted (Gold Bullion Bar, Bronze Ship-Culverin, Royal Orient Pearl Strand)",
		"items=%d gold_id=0x%s" % [ledger.list_items(0).size(), RealmRng.to_hex64(int(m_car["minted_item_id"])).left(10)])

	# G4.4 NegControl: Slot 1 steals cog cargo & fails to declare (`declare_to_receiver = false`) -> `concealed_wreck_contraband` seizure!
	var d_cog1 := sim.submit_command(1, &"salvage_lower_diving_bell", {"wreck_id": w_cog, "air_barrel_hose_active": false, "deck_warming_brazier_on": false})
	var hide1 := sim.submit_command(1, &"salvage_settle_admiralty_moiety", {"recovery_id": int(d_cog1["recovery_id"]), "declare_to_receiver": false})
	var bal := sim.verify_accounting_balance()

	_check((not bool(hide1["ok"])) and String(hide1["error"]) == "concealed_wreck_contraband" \
			and int(hide1["salvor_share_cp"]) == 0 and int(hide1["crown_seized_cp"]) > 0 \
			and int(hide1["minted_item_id"]) == 0 and int(hide1["fine_paid_cp"]) == ShipwreckSalvageSim.CONCEALMENT_FINE_CP \
			and bool(tsim.get_slot_status(1)["wanted"]) and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G4.4 NegControl: Unlicensed concealment triggers `concealed_wreck_contraband` full seizure + fine + TrialSim charge (0 cp drift!)",
		"seized=%d cp fine=%d cp drift=%d cp" % [int(hide1["crown_seized_cp"]), int(hide1["fine_paid_cp"]), int(bal["drift_cp"])])

	_digest_parts.append(["g4_moiety_mint", sim.state_hash(), int(m_car["salvor_share_cp"]), int(m_can["crown_moiety_cp"])])


# ===================================================================== Gate G5: Admiralty False-Beacon Wreckers' Law

func _gate_g5_admiralty_false_beacon_wreckers_law_trial_and_forfeiture() -> void:
	print("\n[Gate G5] Admiralty False-Beacon Wreckers' Law — TrialSim Prosecution, 600 cp Fine, Barge Forfeiture & Proclamation")
	var ch := _make_live_chronicle(109)
	var nf := NoticeFeed.new(true)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 109)
	tsim.notice_feed = nf
	var msim := MaritimeShippingSim.new(WORLD_SEED + 5, 1440)
	msim.attach_notice_feed(nf)
	msim.sync_from_chronicle(ch)
	var wth := WeatherClimateSim.new(WORLD_SEED + 5, "wetland_coastal", 1440)

	var sim := ShipwreckSalvageSim.new(WORLD_SEED + 5, 1440, 108)
	sim.attach_maritime_sim(msim)
	sim.attach_weather_sim(wth)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 85001, "Warden Lighthouse", 2500)
	sim.join_slot(1, 85002, "Wrecker Blacklantern", 2500)

	var hport := sim.list_headland_port_ids()[0]
	# G5.1: Legitimate coastal beacon maintenance earns Trinity Beacon Stipend & lights MaritimeShippingSim lighthouse!
	var true_r := sim.submit_command(0, &"salvage_audit_coast_beacon", {"headland_port_id": hport, "action": "maintain_true_beacon"})
	_check(bool(true_r["ok"]) and bool(true_r["true_beacon_lit"]) and int(true_r["stipend_cp"]) == ShipwreckSalvageSim.TRUE_BEACON_STIPEND_CP \
			and bool((msim.ports[hport] as Dictionary)["lighthouse_lit"]),
		"G5.1: Legitimate coastal headland lighthouse maintenance earns Admiralty stipend & lights MaritimeShippingSim beacon",
		"stipend=+%d cp standing=%d" % [int(true_r["stipend_cp"]), int(true_r["admiralty_standing"])])

	# G5.2: Slot 1 lights deceptive false beacon during fog -> cog grounded on reef + TrialSim `wreckers_false_beacon_felony` + 600 cp fine + barge confiscation + NoticeFeed Proclamation!
	wth.set_weather_override("fog", "Autumn", 23, 55, 160, 105, 350, 48)
	var pre_m_wrecks := int((msim.ports[hport] as Dictionary).get("shipwrecks_nearby", 0))
	var false_r := sim.submit_command(1, &"salvage_audit_coast_beacon", {"headland_port_id": hport, "action": "light_false_beacon"})
	var post_m_wrecks := int((msim.ports[hport] as Dictionary).get("shipwrecks_nearby", 0))
	var ts1 := tsim.get_slot_status(1)
	var s1_toasts := nf.get_toasts(1)
	var s1_state := sim.get_slot_state(1)

	_check(bool(false_r["ok"]) and String(false_r["charge"]) == "wreckers_false_beacon_felony" \
			and int(false_r["fine_assessed_cp"]) == 600 and int(false_r["fine_paid_cp"]) == 600 \
			and bool(false_r["barge_confiscated"]) and bool(false_r["maritime_wreck_logged"]) \
			and post_m_wrecks == pre_m_wrecks + 1 and bool(ts1["wanted"]) and int(ts1["bounty_cp"]) == 600 \
			and bool(s1_state["wrecker_felon"]) and not bool(s1_state["barge_active"]) \
			and not s1_toasts.is_empty(),
		"G5.2: False fog lantern triggers `wreckers_false_beacon_felony` -> Maritime cog wreck, TrialSim 600 cp bounty, barge forfeiture & Proclamation",
		"fine=%d cp trial_bounty=%d cp msim_wrecks=%d->%d toasts=%d" % [
			int(false_r["fine_paid_cp"]), int(ts1["bounty_cp"]), pre_m_wrecks, post_m_wrecks, s1_toasts.size()])

	# G5.3 NegControl: Confiscated wrecker barge is strictly barred from charting or launching diving bells!
	var w_cog := sim.get_wreck_id_by_archetype("hanseatic_spice_cog")
	var cog_d := sim.get_wreck(w_cog)
	var bar_ch := sim.submit_command(1, &"salvage_chart_wreck", {"wreck_id": w_cog, "grid_x": int(cog_d["grid_x"]), "grid_z": int(cog_d["grid_z"])})
	var bar_dv := sim.submit_command(1, &"salvage_lower_diving_bell", {"wreck_id": w_cog, "air_barrel_hose_active": false, "deck_warming_brazier_on": false})
	var bal := sim.verify_accounting_balance()
	_check((not bool(bar_ch["ok"])) and String(bar_ch["error"]) == "barge_confiscated_wrecker_banned" \
			and (not bool(bar_dv["ok"])) and String(bar_dv["error"]) == "barge_confiscated_wrecker_banned" \
			and bool(bal["ok"]) and int(bal["drift_cp"]) == 0,
		"G5.3 NegControl: Confiscated wrecker strictly barred from salvage operations; exact 0 cp conservation maintained",
		"err='%s' drift=%d cp" % [String(bar_dv["error"]), int(bal["drift_cp"])])

	_digest_parts.append(["g5_wreckers_law", sim.state_hash(), int(ts1["bounty_cp"])])


# ===================================================================== Gate G6: Strict 2P Co-op GameSession/PlayerSlots Isolation

func _gate_g6_strict_2p_coop_gamesession_isolation() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession/PlayerSlots Isolation (Slot 0 Licensed Royal Salvor vs Slot 1 False-Beacon Wrecker)")
	var ch := _make_live_chronicle(109)
	var session := GameSession.new(WORLD_SEED + 6, "salvage-2p-coop", true)
	var sl0 := session.slots.join(86001, 0, 0)
	var sl1 := session.slots.join(86002, 0, 1)
	session.notice_feed.register_slot(sl0)
	session.notice_feed.register_slot(sl1)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 109)
	tsim.notice_feed = session.notice_feed
	var ledger := ItemLedger.new(null, WORLD_SEED + 6, 108, 1440)
	ledger.join_player(sl0, 86001, "Admiral Salvor", "Port Aurelia", "imperial", 3000)
	ledger.join_player(sl1, 86002, "Wrecker Rook", "Port Aurelia", "fjordfolk", 3000)

	var sim := ShipwreckSalvageSim.new(WORLD_SEED + 6, 1440, 108)
	sim.attach_item_ledger(ledger)
	sim.attach_trial_sim(tsim)
	sim.attach_notice_feed(session.notice_feed)
	sim.sync_from_chronicle(ch)
	sim.join_slot(sl0, 86001, "Admiral Salvor", 3500)
	sim.join_slot(sl1, 86002, "Wrecker Rook", 3500)

	# Slot 0 legally charts, dives 24m bullion carrack, and settles 2/3 : 1/3 Receiver-of-Wreck moiety!
	var w_car := sim.get_wreck_id_by_archetype("sunken_bullion_carrack")
	var car_d := sim.get_wreck(w_car)
	sim.submit_command(sl0, &"salvage_chart_wreck", {"wreck_id": w_car, "grid_x": int(car_d["grid_x"]), "grid_z": int(car_d["grid_z"])})
	var dv0 := sim.submit_command(sl0, &"salvage_lower_diving_bell", {"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": true})

	# Cross-slot hijacking attempt: Slot 1 tries to settle/steal Slot 0's pending recovery -> MUST FAIL!
	var hijack := sim.submit_command(sl1, &"salvage_settle_admiralty_moiety", {"recovery_id": int(dv0["recovery_id"]), "declare_to_receiver": true})
	var set0 := sim.submit_command(sl0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(dv0["recovery_id"]), "declare_to_receiver": true})

	# Slot 1 commits False-Beacon Wrecking felony!
	var hport := sim.list_headland_port_ids()[0]
	sim.submit_command(sl1, &"salvage_audit_coast_beacon", {"headland_port_id": hport, "action": "light_false_beacon"})

	var st0 := sim.get_slot_state(sl0)
	var st1 := sim.get_slot_state(sl1)
	var tr0 := tsim.get_slot_status(sl0)
	var tr1 := tsim.get_slot_status(sl1)

	_check((not bool(st0["wrecker_felon"])) and (not bool(st0["barge_confiscated"])) and bool(st0["barge_active"]) \
			and int(st0["declared_settlements"]) == 1 and int(st0["salvor_moiety_earned_cp"]) == 1200 \
			and (not bool(tr0["wanted"])) and int(tr0["bounty_cp"]) == 0 and ledger.list_items(sl0).size() == 1 \
			and bool(st1["wrecker_felon"]) and bool(st1["barge_confiscated"]) and (not bool(st1["barge_active"])) \
			and bool(tr1["wanted"]) and int(tr1["bounty_cp"]) == 600 and ledger.list_items(sl1).is_empty(),
		"G6.1: 2P Co-op isolation — Slot 0 Licensed Salvor (0 bounty, +1200 cp, gold bar) vs Slot 1 Felon Wrecker (600 cp bounty, barge seized, 0 leakage!)",
		"s0_bounty=%d s0_items=%d | s1_bounty=%d s1_confisc=%s" % [
			int(tr0["bounty_cp"]), ledger.list_items(sl0).size(), int(tr1["bounty_cp"]), str(st1["barge_confiscated"])])

	_check((not bool(hijack["ok"])) and String(hijack["error"]) == "recovery_not_owned_by_slot" \
			and bool(set0["ok"]) and sim.verify_accounting_balance()["ok"],
		"G6.2: Cross-slot recovery settlement hijacking strictly rejected & 2P ledger stays 0 cp drift",
		"hijack_err='%s' drift=%d cp" % [String(hijack["error"]), int(sim.verify_accounting_balance()["drift_cp"])])

	_digest_parts.append(["g6_2p_isolation", sim.state_hash()])


# ===================================================================== Gate G7: Lossless $i64 Format-3 .rlmsav Round-Trip & Static Hygiene

func _gate_g7_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G7] Lossless $i64 export_state_dict/import_state_dict, Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(109)
	var ledger := ItemLedger.new(null, WORLD_SEED + 7, 108, 1440)
	ledger.join_player(0, 87001, "Salvor Save", "Port Aurelia", "imperial", 3500)
	ledger.join_player(1, 87002, "Wrecker Save", "Port Aurelia", "fjordfolk", 3500)

	var sim := ShipwreckSalvageSim.new(WORLD_SEED + 7, 1440, 108)
	sim.attach_item_ledger(ledger)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 87001, "Salvor Save", 3500)
	sim.join_slot(1, 87002, "Wrecker Save", 3500)

	var w_car := sim.get_wreck_id_by_archetype("sunken_bullion_carrack")
	var car_d := sim.get_wreck(w_car)
	sim.submit_command(0, &"salvage_chart_wreck", {"wreck_id": w_car, "grid_x": int(car_d["grid_x"]), "grid_z": int(car_d["grid_z"])})
	var dv0 := sim.submit_command(0, &"salvage_lower_diving_bell", {"wreck_id": w_car, "air_barrel_hose_active": true, "deck_warming_brazier_on": true})
	var set0 := sim.submit_command(0, &"salvage_settle_admiralty_moiety", {"recovery_id": int(dv0["recovery_id"]), "declare_to_receiver": true})
	var hport := sim.list_headland_port_ids()[0]
	sim.submit_command(1, &"salvage_audit_coast_beacon", {"headland_port_id": hport, "action": "light_false_beacon"})

	# G7.1: export_state_dict / import_state_dict round-trip + checksum tamper rejection
	var snap := sim.export_state_dict(true)
	var rt_dict := ShipwreckSalvageSim.new(1, 0, 1)
	var imp_ok := rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["crown_admiralty_vault_cp"] = 9999999
	var imp_bad := ShipwreckSalvageSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and rt_dict.state_hash() == sim.state_hash() and rt_dict.world_seed == WORLD_SEED + 7 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"G7.1: export_state_dict / import_state_dict lossless $i64 round-trip & checksum tamper rejection",
		"hash=%s tamper='%s'" % [rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# G7.2: SaveGame Format-3 `.rlmsav` binary envelope round-trip (`TRVL` + `LDGR`) with literal "$i64" & corrupt magic/CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://salvage_format3_test.rlmsav"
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

	var ledger_rt := ItemLedger.new(null, WORLD_SEED + 7, 108, 1440)
	var unp := ShipwreckSalvageSim.unpack_format3_envelope(disk_bytes, ledger_rt)
	var sim_rt: ShipwreckSalvageSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ShipwreckSalvageSim.unpack_format3_envelope(bad_magic)
	var r_bc := ShipwreckSalvageSim.unpack_format3_envelope(bad_crc)

	var gold_item_id := int(set0["minted_item_id"])
	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null and found_i64 \
		and bool(unp["ledger_restored"]) and ledger_rt.get_item(0, gold_item_id) != null \
		and sim_rt.state_hash() == sim.state_hash() and sim_rt.world_seed == WORLD_SEED + 7 \
		and sim_rt.wrecks.has(w_car) and sim_rt.recoveries.has(int(dv0["recovery_id"])) \
		and bool(sim_rt.verify_accounting_balance()["ok"]) \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip (TRVL+LDGR) + bad-magic/bad-CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G7.3: Static Hygiene Scan across ALL scripts in game/world/salvage/**
	var files := _list_gd_files("res://world/salvage")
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
		"G7.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 forbidden save names across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g7_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(w_car), RealmRng.to_hex64(gold_item_id)])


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
