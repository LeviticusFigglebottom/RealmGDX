extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Royal Watchtower Signal Beacons,
## Homing-Pigeon Dovecotes, Coastal Shuttered Semaphores, Acoustic Brass Fog-Horns &
## Polyalphabetic Brass Alberti Cipher Intelligence Relays natively inside `game/travel/signals/`.
##
## Run TWICE for 100% bit-identical SHA-256 SIGNALS_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://travel/signals/tests/test_signal_relay_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8686868686868686  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX WATCHTOWER BEACONS, DOVECOTES, FOG-HORNS & ALBERTI CIPHERS 30-GATE SUITE ===")

	SignalRelaySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_mattersim_postroads_mercenary()
	_gate_g3_optics_weather_matrix_and_dovecote_pigeons()
	_gate_g4_papermill_alberti_cipher_and_ledger_items()
	_gate_g5_false_alarm_beacon_treason_and_accounting()
	_gate_g6_save_format3_2p_coop_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("SIGNALS_DIGEST=%s" % digest)
	print("=== SIGNALS, DOVECOTES & CIPHERS SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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
	return TrialSim.new(cdata, 8601)


# ==============================================================================
# Gate G1 (9 Gates): 5 CommandOps + 4x4=16 Voxel Dioramas + 3 Negative Controls
# ==============================================================================

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Signal CommandOps & 4 Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in SignalRelaySim.SIGNAL_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"signal_prepare_or_light_beacon", {"tower_id": 1})
	var bad_type_err := CommandOps.check_args(&"signal_encode_cipher_dispatch", {
		"origin_tower_id": "not_an_int", "dest_tower_id": 2, "security_mode": "alberti_cipher_sealed",
		"plaintext_order": "HOLD RIDGE", "alberti_key_idx": 7, "substrate_batch_id": 0,
	})
	_check(cmds_ok and SignalRelaySim.SIGNAL_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Signal CommandOps registered & strict arg/type schemas enforced",
		"ops=%d missing_err=%s type_err=%s" % [SignalRelaySim.SIGNAL_COMMANDS.size(), missing_err, bad_type_err])

	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var expected_dirs: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]

	for i in SignalRelayVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = SignalRelayVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := SignalRelayVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8600 + i * 41, "facing": fac_idx})
			var pad := _make_padded_volume(plan["lot_size"], SignalRelayVoxelBuilder.GROUND_PAD_DEPTH)
			var res := SignalRelayVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := SignalRelayVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8600 + i * 41, "facing": 0})
		var pad_a := _make_padded_volume(p_a["lot_size"], SignalRelayVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := SignalRelayVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], SignalRelayVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := SignalRelayVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok,
		"G1.6: All 16 signal/dovecote/cipher/semaphore diorama builds verified — palette < 255 & matte cloth (§3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s" % [total_builds, max_pal, str(cloth_all_ok)])

	# 3 Negative Controls: injected floater, lot overflow, and swaying cloth violation MUST be caught!
	var nc_p := SignalRelayVoxelBuilder.plan_for({"assembly_id": &"castle_octagonal_stone_dovecote", "seed": 8699, "facing": 0})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], SignalRelayVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := SignalRelayVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 114, nc_o.y + 84, nc_o.z + 114, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 30, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int((bad_pal.groups[&"her_gules"] as Array)[0])
	(bad_entries[cloth_id] as Array)[1] = 0.55
	var cloth_neg := SignalRelayVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying heraldic cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ==============================================================================
# Gate G2 (4 Gates): Chronicle + Live MatterSim Pyre + PostRoads 12x + Mercenary -55%
# ==============================================================================

func _gate_g2_chronicle_mattersim_postroads_mercenary() -> void:
	print("\n[Gate G2] Chronicle 4-Tower Chain, Live C++ MatterSim Pyre (>=560°C vs Rain <95°C), PostRoads 12x & Mercenary -55%")
	var ch := _make_live_chronicle(127)
	var start_tick := 1440 * 16 + 21 * 60
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 119, start_tick)
	ledger.join_player(0, 86001, "Warden Aldous", "Ironcrag", "imperial", 4500)

	var post_sim := PostRoadsSim.new(WORLD_SEED, start_tick, 119)
	post_sim.sync_from_chronicle(ch)
	post_sim.register_slot(0, "Warden Aldous", "Royal Signal Warden", "imperial", 4500, 86001)

	var merc_sim := MercenaryCompanySim.new(WORLD_SEED, start_tick)
	merc_sim.sync_from_chronicle(ch)
	merc_sim.join_slot(0, 86001, "Warden Aldous", 4500)
	var mc_r := merc_sim.charter_company(0, {
		"company_name": "Ironcrag Border Watch",
		"culture_id": "imperial",
		"pikemen": 16, "crossbowmen": 12, "heavy_lancers": 6, "sappers": 6,
	})
	var comp_id := int(mc_r["company_id"])

	var w_clear := WeatherClimateSim.new(8611, "highland_moor", start_tick, true)
	w_clear.set_weather_override("clear", "Autumn", 21, 75, 210, 110, 0, 800, 0)
	var w_rain := WeatherClimateSim.new(8612, "highland_moor", start_tick, true)
	w_rain.set_weather_override("rain", "Autumn", 21, 140, 210, 90, 8200, 200, 0)

	var sim := SignalRelaySim.new(WORLD_SEED, start_tick, 119)
	sim.attach_subsystems(nf, ledger, w_clear, null, post_sim, merc_sim)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.join_slot(0, 86001, "Warden Aldous", 4500, "imperial", "Ironcrag")
	var t0 := sim.list_tower_ids()[0]
	var rot_all := true
	for tid: int in sim.list_tower_ids():
		var tv := HeraldryGenerator.validate_arms(sim.get_tower(tid)["arms"] as Dictionary)
		if not bool(tv["rule_of_tincture_ok"]):
			rot_all = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["tower_count"]) == 4 \
			and bool(sync_r["rule_of_tincture_ok"]) and rot_all,
		"G2.1: Live Chronicle 4-tower borderland ridge chain anchored with 100% Rule-of-Tincture Signal Warden banners",
		"towers=%d km=%d blazon=%s" % [int(sync_r["tower_count"]), int(sync_r["ridge_km"]), String(sync_r["warden_blazon"])])

	# G2.2 POSITIVE CONTROL: Covered resin-tarred oak pyre ignites cleanly >= 560°C in live C++ MatterSim!
	var prep_r := sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": t0, "action": "prepare_pyre", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
	})
	var light_ok := sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": t0, "action": "light_chain", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
		"garrison_company_id": comp_id,
	}, {"weather": w_clear, "post_roads": post_sim, "mercenary": merc_sim, "run_live_matter": true})

	_check(bool(prep_r["ok"]) and bool(light_ok["ok"]) \
			and int(light_ok["peak_temp_dc"]) >= SignalRelaySim.BEACON_IGNITION_MIN_DC \
			and int(light_ok["fire_cells"]) > 0 and int(light_ok["towers_lit"]) == 4 \
			and String(light_ok["status"]) == "chain_relayed_clear",
		"G2.2: Live C++ MatterSim covered resin-tarred oak pyre ignites >=560°C & chains across 4 ridge towers (28 km)",
		"peak=%.1f°C fire=%d towers=%d/4" % [
			float(int(light_ok["peak_temp_dc"])) / 10.0, int(light_ok["fire_cells"]), int(light_ok["towers_lit"])])

	# G2.3 Live PostRoadsSim 12x speed gain + Live MercenaryCompanySim -55% garrison ambush casualty reduction!
	var unwarned := int(light_ok["unwarned_casualties"])
	var warned := int(light_ok["warned_casualties"])
	var expected_warned := (unwarned * (SignalRelaySim.BPS_MAX - SignalRelaySim.GARRISON_AMBUSH_CASUALTY_CUT_BP)) / SignalRelaySim.BPS_MAX
	_check(bool(light_ok["post_roads_coupled"]) and bool(light_ok["mercenary_coupled"]) \
			and int(light_ok["speed_multiplier"]) == 12 \
			and int(light_ok["beacon_relay_minutes"]) == 20 and int(light_ok["courier_benchmark_minutes"]) == 240 \
			and warned == expected_warned and warned < unwarned and int(light_ok["casualty_cut_bp"]) == 5500,
		"G2.3: Live PostRoadsSim (12x faster: 20m vs 240m) & MercenaryCompanySim (-55% surprise-raid casualties) verified",
		"speed=%dx (%dm vs %dm) garrison_losses=%d->%d (-55%%)" % [
			int(light_ok["speed_multiplier"]), int(light_ok["beacon_relay_minutes"]),
			int(light_ok["courier_benchmark_minutes"]), unwarned, warned])

	# G2.4 NEGATIVE CONTROL: Rain-drenched uncovered oak logs stay < 95°C in live C++ MatterSim -> `beacon_damped_failed`!
	var light_rain := sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": t0, "action": "light_chain", "cover_hood": false, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
	}, {"weather": w_rain, "run_live_matter": true})
	_check((not bool(light_rain["ok"])) and String(light_rain["error"]) == "beacon_damped_failed" \
			and int(light_rain["peak_temp_dc"]) < SignalRelaySim.BEACON_DAMPED_MAX_DC \
			and int(light_rain["fire_cells"]) == 0 and int(light_rain["rain_water_cells"]) > 0,
		"G2.4 NegControl: Uncovered beacon in live WeatherClimateSim rain stays <95°C (0 fire) -> beacon_damped_failed",
		"peak=%.1f°C fire=%d rain_water=%d err=%s" % [
			float(int(light_rain["peak_temp_dc"])) / 10.0, int(light_rain["fire_cells"]),
			int(light_rain["rain_water_cells"]), String(light_rain["error"])])

	_digest_parts.append([
		"g2_matter_post_merc",
		int(light_ok["peak_temp_dc"]),
		int(light_ok["fire_cells"]),
		int(light_ok["speed_multiplier"]),
		warned,
		int(light_rain["peak_temp_dc"]),
	])


# ==============================================================================
# Gate G3 (4 Gates): OpticsLensSim Spyglass (+65%), Fog (-85%), Weather Matrix & Dovecote Pigeons
# ==============================================================================

func _gate_g3_optics_weather_matrix_and_dovecote_pigeons() -> void:
	print("\n[Gate G3] Weather Attenuation (-85% Fog), OpticsLensSim Spyglass (+65%), Modality Matrix & Homing-Pigeon Colombier")
	var start_tick := 1440 * 18 + 900
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 11, 119, start_tick)
	ledger.join_player(0, 86011, "Coastal Warden Isolde", "Stormhead", "imperial", 5000)

	# Craft a real promoted 3-draw Mariner's Spyglass via live OpticsLensSim!
	var opt_sim := OpticsLensSim.new(WORLD_SEED + 11, start_tick, 119)
	opt_sim.attach_subsystems(nf, ledger)
	opt_sim.join_slot(0, 86011, "Coastal Warden Isolde", 5000, "imperial", "Stormhead")
	opt_sim.submit_command(0, &"optics_audit_guild_or_beacon", {"audit_kind": "grant_monopoly_charter", "target_id": 0, "accused_slot": 0})
	var blank_r := opt_sim.submit_command(0, &"optics_commission_blank", {
		"glass_kind": "venetian_cristallo", "annealing_mode": "slow_lehr_anneal", "supplier_compartment_id": 0,
	}, {"run_live_matter": false})
	var spy_r := opt_sim.submit_command(0, &"optics_grind_instrument", {
		"blank_id": int(blank_r["blank_id"]), "instrument_kind": "mariners_spyglass_galilean",
		"abrasive_tier": "venetian_rouge", "mount_material": "brass_mahogany",
	})
	var spy_id := int(spy_r["instrument_id"])

	var w_clear := WeatherClimateSim.new(8621, "coastal_cliffs", start_tick, true)
	w_clear.set_weather_override("clear", "Summer", 14, 80, 180, 190, 0, 800, 0)
	var w_haze := WeatherClimateSim.new(8622, "coastal_cliffs", start_tick, true)
	w_haze.set_weather_override("overcast", "Autumn", 14, 110, 200, 130, 0, 420, 0)
	var w_fog := WeatherClimateSim.new(8623, "coastal_cliffs", start_tick, true)
	w_fog.set_weather_override("fog", "Autumn", 8, 55, 190, 105, 350, 68, 0)
	var w_gale := WeatherClimateSim.new(8624, "coastal_cliffs", start_tick, true)
	w_gale.set_weather_override("storm", "Winter", 19, 265, 240, 55, 9200, 95, 0)

	var sim := SignalRelaySim.new(WORLD_SEED + 11, start_tick, 119)
	sim.attach_subsystems(nf, ledger, w_clear, opt_sim)
	sim.join_slot(0, 86011, "Coastal Warden Isolde", 5000, "imperial", "Stormhead")
	var tids := sim.list_tower_ids()
	var loft_tid := tids[2]
	var coast_tid := tids[3]

	# G3.1: Dense Fog slashes naked-eye range by exact -85% (12,000 m -> 1,800 m)!
	var fog_naked := sim.evaluate_weather_and_optics(0, 0, w_fog, null)
	_check(bool(fog_naked["is_dense_fog"]) and int(fog_naked["fog_visual_loss_bp"]) == 8500 \
			and int(fog_naked["clear_visual_range_m"]) == 12000 and int(fog_naked["naked_visual_range_m"]) == 1800,
		"G3.1: Dense fog slashes naked-eye beacon visual range by exact -85% (12,000 m -> 1,800 m)",
		"clear=%dm fog_naked=%dm loss=%d bp" % [
			int(fog_naked["clear_visual_range_m"]), int(fog_naked["naked_visual_range_m"]), int(fog_naked["fog_visual_loss_bp"])])

	# G3.2: Live OpticsLensSim 3-draw brass spyglass boosts haze/semaphore sighting by exact +65% (4,500 m -> 7,425 m)!
	var sem_naked := sim.submit_command(0, &"signal_operate_semaphore_horn", {
		"tower_id": coast_tid, "modality": "shuttered_semaphore", "signal_code": "ARMADA-EAST", "spyglass_instrument_id": 0,
	}, {"weather": w_haze, "optics": null})
	var sem_spy := sim.submit_command(0, &"signal_operate_semaphore_horn", {
		"tower_id": coast_tid, "modality": "shuttered_semaphore", "signal_code": "ARMADA-EAST", "spyglass_instrument_id": spy_id,
	}, {"weather": w_haze, "optics": opt_sim})
	var ev_spy: Dictionary = sem_spy["weather_eval"]
	_check(bool(sem_spy["ok"]) and bool(ev_spy["optics_coupled"]) and bool(ev_spy["has_spyglass"]) \
			and int(ev_spy["spyglass_haze_boost_bp"]) == 6500 \
			and int(sem_naked["effective_reach_m"]) == 4500 and (not bool(sem_naked["signal_received"])) \
			and int(sem_spy["effective_reach_m"]) == 7425 and bool(sem_spy["signal_received"]),
		"G3.2: Live OpticsLensSim 3-draw brass spyglass boosts coastal haze semaphore sighting exact +65% (4,500->7,425 m)",
		"naked=%dm (ok=%s) -> spyglass=%dm (ok=%s)" % [
			int(sem_naked["effective_reach_m"]), str(sem_naked["signal_received"]),
			int(sem_spy["effective_reach_m"]), str(sem_spy["signal_received"])])

	# G3.3: Weather Modality Fallback Matrix (Clear -> Fire Beacon; Fog -> Homing Pigeon; Gale -> Acoustic Fog-Horn!)
	var m_clear := sim.evaluate_weather_and_optics(0, spy_id, w_clear, opt_sim)
	var m_fog := sim.evaluate_weather_and_optics(0, spy_id, w_fog, opt_sim)
	var m_gale := sim.evaluate_weather_and_optics(0, spy_id, w_gale, opt_sim)
	var horn_gale := sim.submit_command(0, &"signal_operate_semaphore_horn", {
		"tower_id": coast_tid, "modality": "auto_weather_dispatch", "signal_code": "GALE-ALERT", "spyglass_instrument_id": spy_id,
	}, {"weather": w_gale, "optics": opt_sim})
	_check(String(m_clear["recommended_modality"]) == "fire_beacon" \
			and String(m_fog["recommended_modality"]) == "homing_pigeon" \
			and String(m_gale["recommended_modality"]) == "acoustic_fog_horn" \
			and String(horn_gale["executed_modality"]) == "acoustic_fog_horn" \
			and bool(horn_gale["signal_received"]) and int(horn_gale["effective_reach_m"]) == SignalRelaySim.FOG_HORN_RANGE_M,
		"G3.3: Weather modality fallback matrix verified (Clear->Beacon, Fog->Pigeon, Gale->Acoustic Brass Fog-Horn 9,200 m)",
		"clear=%s fog=%s gale=%s horn_reach=%dm" % [
			String(m_clear["recommended_modality"]), String(m_fog["recommended_modality"]),
			String(m_gale["recommended_modality"]), int(horn_gale["effective_reach_m"])])

	# G3.4: Colombier *droit de colombier* privilege + Pigeon fog delivery vs Gale Grounding negative control!
	var no_priv := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": loft_tid, "dest_tower_id": coast_tid, "action": "breed_train_pigeon", "cipher_dispatch_id": 0,
	})
	var priv_r := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": loft_tid, "dest_tower_id": coast_tid, "action": "grant_colombier_privilege", "cipher_dispatch_id": 0,
	})
	var breed_r := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": loft_tid, "dest_tower_id": coast_tid, "action": "breed_train_pigeon", "cipher_dispatch_id": 0,
		"pigeon_name": "Valenmere Silverwing",
	})
	var fly_fog := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": loft_tid, "dest_tower_id": coast_tid, "action": "release_capsule", "cipher_dispatch_id": 0,
	}, {"weather": w_fog})
	var fly_gale := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": loft_tid, "dest_tower_id": coast_tid, "action": "release_capsule", "cipher_dispatch_id": 0,
	}, {"weather": w_gale})
	_check((not bool(no_priv["ok"])) and String(no_priv["error"]) == "droit_de_colombier_required" \
			and bool(priv_r["ok"]) and bool(breed_r["ok"]) \
			and int(breed_r["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT \
			and bool(fly_fog["ok"]) and bool(fly_fog["flew_through_fog"]) and bool(fly_fog["capsule_delivered"]) \
			and (not bool(fly_gale["ok"])) and String(fly_gale["error"]) == "pigeon_grounded_gale",
		"G3.4: Colombier privilege enforced; pigeon flies cleanly through fog & strictly grounded in gale (pigeon_grounded_gale)",
		"fog_min=%d gale_err=%s pedigree=0x%s" % [
			int(fly_fog["flight_minutes"]), String(fly_gale["error"]),
			RealmRng.to_hex64(int(breed_r["ledger_item_id"])).substr(0, 10)])

	_digest_parts.append([
		"g3_optics_pigeon",
		int(fog_naked["naked_visual_range_m"]),
		int(sem_spy["effective_reach_m"]),
		int(horn_gale["effective_reach_m"]),
		int(fly_fog["flight_minutes"]),
	])


# ==============================================================================
# Gate G4 (4 Gates): PapermillVellumSim + Brass Alberti Cipher + Tampered/Plaintext NegControls + $i64 Items
# ==============================================================================

func _gate_g4_papermill_alberti_cipher_and_ledger_items() -> void:
	print("\n[Gate G4] Live PapermillVellumSim + Brass Alberti Cipher-Disk vs Plaintext Ambush & Tampered Wax Seal + $i64 Items")
	var ch := _make_live_chronicle(127)
	var start_tick := 1440 * 20 + 600
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 119, start_tick)
	ledger.join_player(0, 86023, "Spymaster Corvus", "Valenmere", "imperial", 6000)

	# Stretch authentic Calfskin Royal Vellum via live PapermillVellumSim!
	var paper_sim := PapermillVellumSim.new(WORLD_SEED + 23, start_tick, 119)
	paper_sim.attach_notice_feed(nf)
	paper_sim.attach_item_ledger(ledger)
	paper_sim.bind_chronicle(ch)
	paper_sim.join_slot(0, 86023, "Spymaster Corvus", 6000, "imperial")
	var mid0 := paper_sim.list_mill_ids()[0]
	var vellum_r := paper_sim.submit_command(0, &"papermill_stretch_vellum", {
		"mill_id": mid0, "calfskins": 2, "lime_soak_hours": 30, "pumice_polish": true,
	})
	var vellum_bid := int(vellum_r["batch_id"])

	var sim := SignalRelaySim.new(WORLD_SEED + 23, start_tick, 119)
	sim.attach_subsystems(nf, ledger, null, null, null, null, paper_sim)
	sim.sync_from_chronicle(ch)
	sim.join_slot(0, 86023, "Spymaster Corvus", 6000, "imperial", "Valenmere")
	var tids := sim.list_tower_ids()

	# G4.1: Polyalphabetic Brass Alberti Cipher + PapermillVellumSim Privy Wax Seal -> `cipher_verified_intact`!
	var secret_order := "REINFORCE IRONCRAG PASS AT DAWN WITH TWO HUNDRED PIKEMEN"
	var ciph_r := sim.submit_command(0, &"signal_encode_cipher_dispatch", {
		"origin_tower_id": tids[0], "dest_tower_id": tids[3], "security_mode": "alberti_cipher_sealed",
		"plaintext_order": secret_order, "alberti_key_idx": 11, "substrate_batch_id": vellum_bid,
	})
	_check(bool(ciph_r["ok"]) and String(ciph_r["status"]) == "cipher_verified_intact" \
			and bool(ciph_r["vellum_coupled"]) and bool(ciph_r["seal_intact"]) \
			and (not bool(ciph_r["intercepted_readable"])) \
			and String(ciph_r["transmitted_body"]) != secret_order \
			and String(ciph_r["deciphered_order"]) == secret_order \
			and int(ciph_r["ledger_item_id"]) > RealmRng.MAX_JSON_SAFE_INT,
		"G4.1: Brass Alberti polyalphabetic cipher + live PapermillVellumSim Privy Wax Seal defeats interception & deciphers losslessly",
		"ciphertext=%s... vellum=%s seal_item=0x%s" % [
			String(ciph_r["transmitted_body"]).substr(0, 16), str(ciph_r["vellum_coupled"]),
			RealmRng.to_hex64(int(ciph_r["ledger_item_id"])).substr(0, 10)])

	# G4.2 NEGATIVE CONTROL: Plaintext troop orders suffer scout interception -> `plaintext_intercepted_ambush`!
	var plain_r := sim.submit_command(0, &"signal_encode_cipher_dispatch", {
		"origin_tower_id": tids[0], "dest_tower_id": tids[3], "security_mode": "plaintext",
		"plaintext_order": "SUPPLY WAGON CROSSING FORD AT MIDNIGHT", "alberti_key_idx": 0, "substrate_batch_id": 0,
	})
	_check((not bool(plain_r["ok"])) and String(plain_r["status"]) == "plaintext_intercepted_ambush" \
			and bool(plain_r["intercepted_readable"]) and int(plain_r["supply_loss_cp"]) == SignalRelaySim.PLAINTEXT_RAID_SUPPLY_LOSS_CP,
		"G4.2 NegControl: Plaintext troop order suffers enemy scout interception -> plaintext_intercepted_ambush",
		"status=%s supply_loss=%d cp" % [String(plain_r["status"]), int(plain_r["supply_loss_cp"])])

	# G4.3 NEGATIVE CONTROL: Tampered Privy Wax Seal rejected -> `wax_seal_tampered_rejected`!
	var tamp_r := sim.submit_command(0, &"signal_encode_cipher_dispatch", {
		"origin_tower_id": tids[0], "dest_tower_id": tids[3], "security_mode": "alberti_tampered_seal",
		"plaintext_order": secret_order, "alberti_key_idx": 11, "substrate_batch_id": vellum_bid,
	})
	_check((not bool(tamp_r["ok"])) and String(tamp_r["status"]) == "wax_seal_tampered_rejected" \
			and (not bool(tamp_r["seal_intact"])),
		"G4.3 NegControl: Tampered Privy Wax Seal caught & rejected (wax_seal_tampered_rejected)",
		"status=%s seal_intact=%s" % [String(tamp_r["status"]), str(tamp_r["seal_intact"])])

	# G4.4: All 3 promoted `$i64` ItemLedger rewards minted (Royal Cipher Seal, Champion Pigeon Pedigree, Beacon Warden Charter) + 0 cp drift!
	sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "grant_colombier_privilege", "cipher_dispatch_id": 0,
	})
	var pig_r := sim.submit_command(0, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "breed_train_pigeon", "cipher_dispatch_id": 0,
		"pigeon_name": "Ironcrag Swift",
	})
	var char_r := sim.submit_command(0, &"signal_audit_beacon_or_seal", {
		"audit_kind": "issue_warden_charter", "target_id": 0, "accused_slot": 0,
	})
	var it_seal: ItemModel = ledger.get_item(0, int(ciph_r["ledger_item_id"]))
	var it_pig: ItemModel = ledger.get_item(0, int(pig_r["ledger_item_id"]))
	var it_char: ItemModel = ledger.get_item(0, int(char_r["ledger_item_id"]))
	var acct := sim.verify_accounting_balance()
	_check(it_seal != null and it_seal.promoted and it_pig != null and it_pig.promoted and it_char != null and it_char.promoted \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.4: All 3 promoted $i64 ItemLedger rewards (Royal Cipher Seal, Pigeon Pedigree, Warden Charter) & 0 cp drift verified",
		"promoted=3/3 drift=%d cp crown=%d cp dovecote=%d cp" % [
			int(acct["drift_cp"]), int(acct["crown_treasury_cp"]), int(acct["dovecote_treasury_cp"])])

	_digest_parts.append([
		"g4_cipher_ledger",
		String(ciph_r["transmitted_body"]),
		int(plain_r["supply_loss_cp"]),
		int(acct["crown_treasury_cp"]),
		int(acct["drift_cp"]),
	])


# ==============================================================================
# Gate G5 (3 Gates): False-Alarm Beacon Hoax Treason (`TrialSim` + `NoticeFeed` + 350 cp + Patent Revoked)
# ==============================================================================

func _gate_g5_false_alarm_beacon_treason_and_accounting() -> void:
	print("\n[Gate G5] Malicious False-Alarm Beacon Hoax (TrialSim Treason, 350 cp Fine, Patent Revoked & Royal Proclamation)")
	var start_tick := 1440 * 22 + 1320
	var nf := NoticeFeed.new(true)
	var tsim := _make_trial_sim()
	tsim.notice_feed = nf
	var sim := SignalRelaySim.new(WORLD_SEED + 37, start_tick, 119)
	sim.attach_subsystems(nf, null, null, null, null, null, null, tsim)
	sim.join_slot(0, 86030, "Lord Constable Roland", 4000, "imperial", "Crownhaven")
	sim.join_slot(1, 86031, "Rogue Warden Malcor", 4000, "hearthfolk", "Ironcrag")
	var t0 := sim.list_tower_ids()[0]

	# Give Slot 1 an active Warden Charter first, then commit a Malicious False-Alarm Beacon Hoax!
	sim.submit_command(1, &"signal_audit_beacon_or_seal", {"audit_kind": "issue_warden_charter", "target_id": 0, "accused_slot": 1})
	var hoax_r := sim.submit_command(1, &"signal_prepare_or_light_beacon", {
		"tower_id": t0, "action": "light_chain", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": false,
	}, {"run_live_matter": false})
	var pros_r := sim.submit_command(0, &"signal_audit_beacon_or_seal", {
		"audit_kind": "prosecute_false_alarm", "target_id": int(hoax_r["chain_id"]), "accused_slot": 1,
	})
	var tr: Dictionary = pros_r["trial_result"]
	var s1_after := sim.get_slot_state(1)
	var nf_toasts := nf.get_toasts(0)
	var has_proclamation := false
	for toast_v in nf_toasts:
		if String((toast_v as Dictionary).get("text", "")).find("false_alarm_beacon_treason") >= 0:
			has_proclamation = true
			break
	if not has_proclamation:
		for jv in nf.get_journal(0):
			if String((jv as Dictionary).get("text", "")).find("false_alarm_beacon_treason") >= 0:
				has_proclamation = true
				break

	_check(bool(hoax_r["ok"]) and bool(hoax_r["false_alarm_hoax"]) \
			and bool(pros_r["ok"]) and String(pros_r["crime_code"]) == "false_alarm_beacon_treason" \
			and int(pros_r["fine_collected_cp"]) == SignalRelaySim.FALSE_ALARM_TREASON_FINE_CP \
			and bool(pros_r["patent_revoked"]) and bool(s1_after["warden_patent_revoked"]) \
			and (not bool(s1_after["warden_patent_active"])) \
			and bool(tr.get("ok", false)) and bool(tr.get("trial_started", false)) and has_proclamation,
		"G5.1: False-Alarm Beacon Hoax prosecuted via TrialSim (false_alarm_beacon_treason, 350 cp fine, patent revoked, NoticeFeed Proclamation)",
		"fine=%d cp verdict=%s patent_revoked=%s proclamation=%s" % [
			int(pros_r["fine_collected_cp"]), String(tr.get("verdict", "")), str(s1_after["warden_patent_revoked"]), str(has_proclamation)])

	# G5.2: Revoked warden blocked from verified beacon operations; Verified Slot 0 alarm passes audit with 0 fine!
	var blocked_rev := sim.submit_command(1, &"signal_prepare_or_light_beacon", {
		"tower_id": t0, "action": "light_chain", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
	}, {"run_live_matter": false})
	var legit_r := sim.submit_command(0, &"signal_prepare_or_light_beacon", {
		"tower_id": t0, "action": "light_chain", "cover_hood": true, "fuel_kind": "resin_tarred_oak", "verified_threat": true,
	}, {"run_live_matter": false})
	var legit_audit := sim.submit_command(0, &"signal_audit_beacon_or_seal", {
		"audit_kind": "prosecute_false_alarm", "target_id": int(legit_r["chain_id"]), "accused_slot": 0,
	})
	_check((not bool(blocked_rev["ok"])) and String(blocked_rev["error"]) == "warden_patent_revoked" \
			and bool(legit_audit["ok"]) and (not bool(legit_audit["false_alarm_confirmed"])) \
			and int(legit_audit["fine_collected_cp"]) == 0,
		"G5.2: Revoked warden locked out; legitimate verified incursion beacon passes audit cleanly (0 fine)",
		"revoked_err=%s legit_verdict=%s" % [String(blocked_rev["error"]), String(legit_audit["verdict"])])

	# G5.3: Exact 0 cp integer copper accounting conservation across charters, stipends & treason fines!
	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["crown_treasury_cp"]) == 530 \
			and int(acct["total_stipends_paid_cp"]) == SignalRelaySim.VERIFIED_RELAY_STIPEND_CP,
		"G5.3: Exact 0 cp copper conservation verified across charters, stipends & 350 cp treason fine",
		"crown=%d cp stipends=%d cp drift=%d cp" % [
			int(acct["crown_treasury_cp"]), int(acct["total_stipends_paid_cp"]), int(acct["drift_cp"])])

	_digest_parts.append([
		"g5_treason",
		int(pros_r["fine_collected_cp"]),
		String(tr.get("verdict", "")),
		int(acct["crown_treasury_cp"]),
		int(acct["drift_cp"]),
	])


# ==============================================================================
# Gate G6 (6 Gates): $i64 State Round-Trip, Format-3 .rlmsav + Corrupt Rejection, 2P Co-op & Static Hygiene
# ==============================================================================

func _gate_g6_save_format3_2p_coop_and_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 Export/Import, SaveGame Format-3 .rlmsav, 2P Co-op GameSession Isolation & Static Hygiene")
	var start_tick := 1440 * 24 + 1260
	var session := GameSession.new(WORLD_SEED + 59, "signals-coop-test", true)
	var s0 := session.join_slot(95001, 1001, 0)
	var s1 := session.join_slot(95002, 1002, 1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 119, start_tick)
	ledger.join_player(0, 95001, "Warden Lyra", "Ironcrag", "imperial", 4500)
	ledger.join_player(1, 95002, "Warden Bram", "Stormhead", "hearthfolk", 4500)

	var sim := SignalRelaySim.new(WORLD_SEED + 59, start_tick, 119)
	sim.attach_subsystems(session.notice_feed, ledger)
	sim.join_slot(0, 95001, "Warden Lyra", 4500, "imperial", "Ironcrag")
	sim.join_slot(1, 95002, "Warden Bram", 4500, "hearthfolk", "Stormhead")
	var tids := sim.list_tower_ids()

	var dispatched: Array[Dictionary] = []
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		dispatched.append(sim.execute_command(cmd, {"run_live_matter": false}))

	# Slot 0 issues charter, grants Colombier privilege, breeds pigeon & seals Alberti cipher via CommandBus!
	var c0a := GameCommand.make(95001, &"signal_audit_beacon_or_seal", {
		"audit_kind": "issue_warden_charter", "target_id": 0, "accused_slot": 0,
	}, s0, 1)
	var c0b := GameCommand.make(95001, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "grant_colombier_privilege", "cipher_dispatch_id": 0,
	}, s0, 2)
	var c0c := GameCommand.make(95001, &"signal_encode_cipher_dispatch", {
		"origin_tower_id": tids[0], "dest_tower_id": tids[3], "security_mode": "alberti_cipher_sealed",
		"plaintext_order": "BEACON WATCH READY", "alberti_key_idx": 5, "substrate_batch_id": 0,
	}, s0, 3)
	var rej0a := session.bus.submit(c0a)
	var rej0b := session.bus.submit(c0b)
	var rej0c := session.bus.submit(c0c)
	var fl0 := session.bus.flush()
	var s0_disp_id := int(dispatched[2]["dispatch_id"])
	var s0_seal_iid := int(dispatched[2]["ledger_item_id"])

	# Snapshot Slot 0 hash BEFORE Slot 1 acts & attempts cross-slot spoofing/tampering!
	var s0_hash_before := sim.slot_hash(0)
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])

	# Slot 1 tries spoofing Slot 0 actor (CommandBus MUST reject!) + tries hijacking Slot 0 cipher dispatch via pigeon!
	var spoof_cmd := GameCommand.make(95001, &"signal_audit_beacon_or_seal", {
		"audit_kind": "issue_warden_charter", "target_id": 0, "accused_slot": 1,
	}, s1, 1)
	var spoof_err := session.bus.submit(spoof_cmd)

	var c1a := GameCommand.make(95002, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "grant_colombier_privilege", "cipher_dispatch_id": 0,
	}, s1, 1)
	var c1b := GameCommand.make(95002, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "breed_train_pigeon", "cipher_dispatch_id": 0,
	}, s1, 2)
	var c1_tamper := GameCommand.make(95002, &"signal_dispatch_homing_pigeon", {
		"loft_tower_id": tids[2], "dest_tower_id": tids[3], "action": "release_capsule", "cipher_dispatch_id": s0_disp_id,
	}, s1, 3)
	session.bus.submit(c1a)
	session.bus.submit(c1b)
	session.bus.submit(c1_tamper)
	session.bus.flush()
	var s1_ped_iid := int(dispatched[4]["ledger_item_id"])
	var tamper_res: Dictionary = dispatched[5]

	var s0_hash_after := sim.slot_hash(0)
	var s0_coin_after := int(sim.get_slot_state(0)["coin_cp"])

	# G6.1: Lossless export_state_dict() / import_state_dict() SHA-256 bit-identical round-trip!
	var orig_hash := sim.state_hash()
	var exported := sim.export_state_dict()
	var sim_rt := SignalRelaySim.new()
	var imp_r := sim_rt.import_state_dict(exported)
	_check(bool(imp_r["ok"]) and sim_rt.state_hash() == orig_hash,
		"G6.1: Lossless $i64 export_state_dict() / import_state_dict() bit-identical SHA-256 round-trip",
		"hash=%s" % orig_hash.substr(0, 14))

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip with live `$i64` tokens & ItemLedger!
	var env_res := sim.pack_format3_envelope(ledger, "signals_test_save")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, maxi(0, env_bytes.size() - i64_needle.size())):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 59, 119, start_tick)
	var unp := SignalRelaySim.unpack_format3_envelope(env_bytes, restored_ledger)
	var sim_f3: SignalRelaySim = unp.get("sim", null)
	var it0_f3: ItemModel = restored_ledger.get_item(0, s0_seal_iid)
	var it1_f3: ItemModel = restored_ledger.get_item(1, s1_ped_iid)
	_check(bool(env_res["ok"]) and bool(unp["ok"]) and sim_f3 != null \
			and sim_f3.state_hash() == orig_hash and found_i64 \
			and it0_f3 != null and it0_f3.item_id == s0_seal_iid \
			and it1_f3 != null and it1_f3.item_id == s1_ped_iid,
		"G6.2: SaveGame Format-3 .rlmsav envelope bit-identical with real $i64 tags & restored 2P ItemLedger",
		"bytes=%d $i64=%s hash_eq=%s" % [env_bytes.size(), str(found_i64), str(sim_f3 != null and sim_f3.state_hash() == orig_hash)])

	# G6.3: Corrupt magic header & corrupt CRC-32 rejection!
	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := SignalRelaySim.unpack_format3_envelope(bad_magic)
	var r_bc := SignalRelaySim.unpack_format3_envelope(bad_crc)
	_check((not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.3 NegControl: SaveGame Format-3 rejects corrupt magic bytes & corrupt CRC-32 checksum",
		"bad_magic=%s bad_crc=%s" % [String(r_bm["code"]), String(r_bc["code"])])

	# G6.4: Strict 2P Co-op GameSession/CommandBus/PlayerSlots isolation (0 leakage!)
	_check(s0 == 0 and s1 == 1 and rej0a == "" and rej0b == "" and rej0c == "" and fl0 == 3 \
			and spoof_err != "" and (not bool(tamper_res["ok"])) and String(tamper_res["error"]) == "dispatch_not_owned" \
			and s0_hash_before == s0_hash_after and s0_coin_before == s0_coin_after \
			and ledger.get_item(0, s1_ped_iid) == null and ledger.get_item(1, s0_seal_iid) == null,
		"G6.4: Strict 2P Co-op GameSession/CommandBus/PlayerSlots isolation (0 bleed, spoof & tamper blocked)",
		"spoof=%s tamper=%s s0_invariant=%s" % [spoof_err, String(tamper_res["error"]), str(s0_hash_before == s0_hash_after)])

	# G6.5: 0 cp Accounting Conservation after 2P Co-op commands & Format-3 reload!
	var acct := sim_f3.verify_accounting_balance() if sim_f3 != null else {"ok": false, "drift_cp": -1}
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G6.5: Restored 2P Co-op Format-3 simulation preserves exact 0 cp copper conservation",
		"drift=%d cp slots_coin=%d cp" % [int(acct["drift_cp"]), int(acct["slots_coin_cp"])])

	# G6.6: Static Hygiene Scan across ALL scripts under game/travel/signals/**!
	var files := _list_gd_files("res://travel/signals")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|get_player\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save|load|encode|decode|snapshot)\\s*\\(")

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
		"G6.6 Static Hygiene: 0 raw RNG, 0 raw keys, 0 var_to_bytes, 0 singletons, 0 forbidden save/encode names across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_save_coop",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(s0_seal_iid),
		RealmRng.to_hex64(s1_ped_iid),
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
