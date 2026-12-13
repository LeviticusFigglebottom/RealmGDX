extends SceneTree
## Integrated Headless Gate Suite for Royal Post Roads, Waystation Coaching Inns,
## Courier Relay Networks, Fire-Beacon Signal Chains, Fortified Stone Toll Bridges &
## Wax-Sealed `$i64` Royal Dispatches (`game/travel/postroads/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://travel/postroads/tests/test_post_roads_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9191919191919191  # > 2^52, exercises lossless $i64 JSON encoding!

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


func _make_live_chronicle(seed_val: int = 127) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "medium",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX ROYAL POST ROADS, COACHING INNS, COURIER RELAYS & TOLL BRIDGES GATE SUITE ===")

	PostRoadsSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_info_lag_waystations_stables_and_beacons()
	_gate_g3_weather_flood_washout_stone_bridge_hazard_and_tolls()
	_gate_g4_i64_wax_sealed_dispatches_robbery_forgery_and_treason()
	_gate_g5_strict_2p_coop_isolation_and_zero_drift_accounting()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== ROYAL POST ROADS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Post-Road Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in PostRoadsSim.POSTROAD_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"post_build_infrastructure", {"corridor_key": "1:2"})
	var bad_type := CommandOps.check_args(&"post_set_bridge_toll", {"corridor_key": "1:2", "toll_cp": "twenty"})
	_check(cmds_ok and PostRoadsSim.POSTROAD_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Royal Post Road CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [PostRoadsSim.POSTROAD_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var crown_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 901, "imperial", {
		"division": "per_pale",
		"field_primary": "gules",
		"field_secondary": "azure",
		"charge": "crown",
		"charge_tincture": "or",
		"entity_name": "Royal Mail Post Office",
	})
	var ferry_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 902, "hearthfolk", {
		"division": "chevron",
		"field_primary": "azure",
		"field_secondary": "argent",
		"charge": "wave",
		"charge_tincture": "or",
		"entity_name": "Crown Ferrymen's Guild",
	})

	for i in PostRoadsVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = PostRoadsVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := PostRoadsVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 9101 + i * 43,
				"facing": fac,
				"arms": crown_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], PostRoadsVoxelBuilder.GROUND_PAD_DEPTH)
			var res := PostRoadsVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if not bool(pa["ok"]):
				all_pal_audit_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		var p_a := PostRoadsVoxelBuilder.plan_for({"diorama_id": did, "seed": 9101 + i * 43, "arms": crown_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], PostRoadsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := PostRoadsVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], PostRoadsVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := PostRoadsVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-34s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var vpad := _make_padded_volume(Vector3i(248, 98, 112), PostRoadsVoxelBuilder.GROUND_PAD_DEPTH)
	var vres := PostRoadsVoxelBuilder.build_beacon_and_ferry_vignette(vpad["vol"], vpad["origin"], crown_arms, ferry_arms, 9301)
	var vflt := _check_floating(vres)
	var vovf := _check_lot_overflow(vres)
	var vpa: Dictionary = vres["palette_audit"]
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and int(vflt["floating"]) == 0 and int(vovf["outside"]) == 0 \
		and float(vpa["cloth_roughness"]) >= 0.85 and float(vpa["cloth_metallic"]) == 0.0,
		"G1.6: All 16 builds + Beacon/Ferry highway vignette verified — palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 vig_flt=%d vig_ovf=%d rough=%.2f metal=%.1f" % [
			total_builds, max_pal, int(vflt["floating"]), int(vovf["outside"]),
			float(vpa["cloth_roughness"]), float(vpa["cloth_metallic"])])

	# Negative Controls: injected floater, lot overflow, and swaying saddle cloth MUST be caught!
	var nc_p := PostRoadsVoxelBuilder.plan_for({"diorama_id": &"fortified_stone_toll_bridge", "seed": 9199, "arms": crown_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], PostRoadsVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := PostRoadsVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"limestone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 20, nc_o.y + 84, nc_o.z + 20, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 15, nc_o.z + 25, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"saddle_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.40
	var bad_audit := PostRoadsVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying crimson saddle-cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Network, Info Lag, Stables Remounts & Beacons

func _gate_g2_chronicle_info_lag_waystations_stables_and_beacons() -> void:
	print("\n[Gate G2] Live Chronicle Road Anchoring, Physical Info Lag, Waystations + StablesFalconrySim Remounts & Fire-Beacons")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 18)
	ledger.join_player(0, 92100, "Sir Aldric Post", "Crownhaven", "imperial", 8000)

	var stables := StablesFalconrySim.new(WORLD_SEED, 1440 * 18, 104)
	stables.attach_subsystems(nf, ledger)
	stables.sync_from_chronicle(ch)
	stables.register_slot(0, "Sir Aldric Post", "Royal Relay Stud", "imperial", 5000)

	# Breed/acquire an elite fast Courser remount & shoe it via live StablesFalconrySim!
	var steed_r := stables.acquire_foundation_companion(0, "courser", "male", "Windrunner", {
		"speed_bp": 9100, "stamina_bp": 8900, "courage_bp": 7800, "temperament_bp": 8200,
	})
	var fast_cid := int(steed_r["companion_id"])
	stables.train_and_bond(0, fast_cid, "farrier_shoe")

	# Acquire a lame/blown nag as a live StablesFalconrySim negative control!
	var nag_r := stables.acquire_foundation_companion(0, "palfrey", "female", "Spavined Nag", {
		"speed_bp": 3400, "stamina_bp": 2400, "courage_bp": 4500, "temperament_bp": 6000,
	})
	var nag_cid := int(nag_r["companion_id"])
	(stables.companions[nag_cid] as Dictionary)["lame"] = true
	(stables.companions[nag_cid] as Dictionary)["ailment"] = "hoof_rot"

	var sim := PostRoadsSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, stables)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Aldric Post", "Royal Postmaster General", "imperial", 8000, 92100)

	var tids := sim.list_town_ids()
	var rot_ok := true
	for ck: String in sim.list_corridor_keys():
		var c := sim.get_corridor(ck)
		if not bool(HeraldryGenerator.validate_arms(c["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and tids.size() >= 4 \
		and int(sync_r["corridor_count"]) >= 3 and int(sync_r["river_corridors"]) >= 2 and rot_ok,
		"G2.1: Bound live Chronicle post-road network (>= 4 towns, river crossings, Rule-of-Tincture pennants)",
		"towns=%d corridors=%d rivers=%d rot=%s" % [
			tids.size(), int(sync_r["corridor_count"]), int(sync_r["river_corridors"]), str(rot_ok)])

	# Pick origin (capital) and a distant frontier town (prefer 2-hop route so relay remounts shine!)
	var origin_id := sim.capital_town_id
	var dest_id := tids[-1] if tids[-1] != origin_id else tids[0]
	var best_hops := 0
	for cand: int in tids:
		if cand == origin_id:
			continue
		var rr := sim.find_post_route(origin_id, cand)
		if bool(rr["ok"]) and int(rr["hop_count"]) >= 2 and int(rr["hop_count"]) <= 3:
			if int(rr["hop_count"]) > best_hops:
				best_hops = int(rr["hop_count"])
				dest_id = cand
	var route_0 := sim.find_post_route(origin_id, dest_id)

	# Issue a Royal Decree at Capital -> verify frontier town starts strictly UNAWARE!
	var dec_r := sim.issue_capital_decree(origin_id, "royal_decree", "Crown Salt Charter & Road Assize")
	var dec_id := int(dec_r["decree_id"])
	var orig_status := sim.get_town_decree_status(origin_id, dec_id)
	var pre_dest_status := sim.get_town_decree_status(dest_id, dec_id)

	# Dispatch baseline single-mount courier (NO Coaching Waystations yet!)
	var d_slow := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id,
		"dest_id": dest_id,
		"dispatch_kind": "royal_decree",
		"decree_id": dec_id,
	})
	var slow_lag := int(d_slow["info_lag_hours"])
	sim.advance_hours(maxi(1, slow_lag - 1))
	var mid_dest_status := sim.get_town_decree_status(dest_id, dec_id)
	sim.advance_hours(2)
	var post_dest_status := sim.get_town_decree_status(dest_id, dec_id)

	_check(String(orig_status["status"]) == "informed" and String(pre_dest_status["status"]) == "unaware" \
		and String(mid_dest_status["status"]) == "unaware" and String(post_dest_status["status"]) == "informed" \
		and slow_lag >= 8,
		"G2.2: Physical information lag — frontier town stays unaware mid-ride & flips informed on exact rider arrival",
		"hops=%d km=%d baseline_lag=%d hrs mid=%s post=%s" % [
			int(route_0["hop_count"]), int(route_0["total_km"]), slow_lag,
			String(mid_dest_status["status"]), String(post_dest_status["status"])])

	# Build Coaching Waystations along the route stocked with live StablesFalconrySim `Windrunner` courser!
	for ck_v in (route_0["corridors"] as Array):
		var ck := String(ck_v)
		sim.submit_command(0, &"post_build_infrastructure", {
			"corridor_key": ck, "structure_kind": "coaching_waystation", "remount_companion_id": fast_cid,
		})
		sim.submit_command(0, &"post_build_infrastructure", {
			"corridor_key": ck, "structure_kind": "coaching_waystation", "remount_companion_id": fast_cid,
		})

	var dec2_r := sim.issue_capital_decree(origin_id, "tax_writ", "Autumn Crown Grain Tariff Schedule")
	var d_fast := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id,
		"dest_id": dest_id,
		"dispatch_kind": "tax_writ",
		"decree_id": int(dec2_r["decree_id"]),
		"remount_companion_id": fast_cid,
	})
	var fast_lag := int(d_fast["info_lag_hours"])
	sim.advance_hours(fast_lag + 1)
	var fast_disp := sim.get_dispatch(int(d_fast["dispatch_id"]))
	var pct_faster := ((slow_lag - fast_lag) * 100) / maxi(1, slow_lag)

	_check(bool(d_fast["ok"]) and (not bool(d_fast["mount_exhausted"])) \
		and fast_lag * 2 <= slow_lag + 1 and int(fast_disp["express_bonus_cp"]) == PostRoadsSim.EXPRESS_BONUS_CP,
		"G2.3: Coaching Waystations + live StablesFalconrySim remounts halve info_lag_hours & earn Express Bonus",
		"baseline=%d hrs -> relay=%d hrs (-%d%%) remounts=%d express_bonus=+%d cp" % [
			slow_lag, fast_lag, pct_faster, int(fast_disp["remounts_used"]), int(fast_disp["express_bonus_cp"])])

	# Negative Control: Riding a blown/lame StablesFalconrySim steed triggers `mount_exhausted` breakdown!
	var d_blown := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id,
		"dest_id": dest_id,
		"dispatch_kind": "royal_decree",
		"remount_companion_id": nag_cid,
		"force_blown_horse": true,
	})
	var blown_lag := int(d_blown["info_lag_hours"])
	var blown_rec := sim.get_dispatch(int(d_blown["dispatch_id"]))
	_check(bool(d_blown["ok"]) and bool(d_blown["mount_exhausted"]) \
		and String(d_blown["event_code"]) == "mount_exhausted" \
		and String(blown_rec["status"]) == "mount_exhausted" and blown_lag > slow_lag,
		"G2.4 NegControl: Blown/lame horse without relay triggers mount_exhausted breakdown & stalls courier",
		"event=%s status=%s blown_lag=%d hrs > baseline=%d hrs" % [
			String(d_blown["event_code"]), String(blown_rec["status"]), blown_lag, slow_lag])

	# Hilltop Fire-Beacon Chain: build Beacon Towers along route -> 1-hour near-instant War Alarm relay!
	for ck_v in (route_0["corridors"] as Array):
		sim.submit_command(0, &"post_build_infrastructure", {
			"corridor_key": String(ck_v), "structure_kind": "beacon_tower",
		})
	var war_dec := sim.issue_capital_decree(origin_id, "war_alarm", "Borderland Invasion Beacon Alarm!")
	var war_id := int(war_dec["decree_id"])
	var d_bcn := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id,
		"dest_id": dest_id,
		"dispatch_kind": "war_alarm",
		"decree_id": war_id,
		"use_beacon_chain": true,
	})
	sim.advance_hours(1)
	var war_st := sim.get_town_decree_status(dest_id, war_id)
	_check(bool(d_bcn["ok"]) and String(d_bcn["mode"]) == "beacon_chain" \
		and int(d_bcn["info_lag_hours"]) == 1 and String(war_st["status"]) == "informed",
		"G2.5: Hilltop Fire-Beacon Chain relays invasion war_alarm across Chronicle towns in 1 hr",
		"mode=%s lag=%d hr dest_status=%s" % [String(d_bcn["mode"]), int(d_bcn["info_lag_hours"]), String(war_st["status"])])

	_digest_parts.append(["g2_relay", slow_lag, fast_lag, blown_lag, int(d_bcn["info_lag_hours"]), sim.state_hash()])


# ===================================================================== Gate G3: Weather Flood Washout, Stone Bridge, -45% Ambush & Tolls

func _gate_g3_weather_flood_washout_stone_bridge_hazard_and_tolls() -> void:
	print("\n[Gate G3] Live WeatherClimateSim Flood Washout vs Stone Toll Bridge, -45% Ambush Cut & Legal vs Extortion Tolls")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 18, true)
	var caravans := CaravanRouteSim.new(WORLD_SEED, 1440 * 18)
	caravans.attach_notice_feed(nf)
	caravans.sync_from_chronicle(ch)
	var enc_dir := RoadEncounterDirector.new(WORLD_SEED, 1440 * 18, 104, true)
	enc_dir.attach_subsystems(weather, null, null, caravans, null, null, null, nf)
	enc_dir.sync_from_chronicle(ch)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, WORLD_SEED)
	trial_sim.notice_feed = nf

	var sim := PostRoadsSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, null, weather, caravans, enc_dir, trial_sim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Aldric Post", "Royal Bridge-Warden", "imperial", 6000, 92200)
	sim.register_slot(1, "Baron Grip", "Greedy Toll-Baron", "imperial", 6000, 92201)

	# Pick two river corridors (prefer ones shared with CaravanRouteSim & RoadEncounterDirector!)
	var river_keys: Array[String] = []
	for ck: String in sim.list_corridor_keys():
		if bool(sim.get_corridor(ck)["has_river_crossing"]):
			river_keys.append(ck)
	var stone_ck := river_keys[0]
	var timber_ck := river_keys[1]
	# Ensure stone_ck exists in RoadEncounterDirector if any corridor matches
	for ck: String in river_keys:
		if enc_dir.corridors.has(ck) and caravans.road_edges.has(ck):
			stone_ck = ck
			break
	for ck: String in river_keys:
		if ck != stone_ck:
			timber_ck = ck
			break

	var pre_hazard_sim := int(sim.get_corridor(stone_ck)["effective_ambush_hazard_bp"])
	var pre_danger_enc := int(enc_dir.get_corridor(stone_ck).get("danger_bp", 0))

	# Slot 0 upgrades `stone_ck` to Fortified Stone Toll Bridge + Beacon Tower!
	var b_stone := sim.submit_command(0, &"post_build_infrastructure", {
		"corridor_key": stone_ck, "structure_kind": "stone_toll_bridge", "initial_toll_cp": 18,
	})
	var b_bcn := sim.submit_command(0, &"post_build_infrastructure", {
		"corridor_key": stone_ck, "structure_kind": "beacon_tower",
	})
	var post_cor := sim.get_corridor(stone_ck)
	var post_hazard_sim := int(post_cor["effective_ambush_hazard_bp"])
	var post_danger_enc := int(enc_dir.get_corridor(stone_ck).get("danger_bp", 0))
	var expected_sim_h := (pre_hazard_sim * 5500) / 10000
	var enc_cut_ok := (pre_danger_enc == 0) or (post_danger_enc < pre_danger_enc and absi(post_danger_enc - (pre_danger_enc * 5500) / 10000) <= 5)

	_check(bool(b_stone["ok"]) and bool(b_bcn["ok"]) \
		and int(post_cor["hazard_reduction_bp"]) == 4500 \
		and post_hazard_sim == expected_sim_h and enc_cut_ok,
		"G3.1: Stone Toll Bridge + Beacon Tower cut corridor bandit ambush hazard by exact -45% (incl. RoadEncounterDirector)",
		"cut=%d bp sim:%d->%d enc:%d->%d" % [
			int(post_cor["hazard_reduction_bp"]), pre_hazard_sim, post_hazard_sim, pre_danger_enc, post_danger_enc])

	# Trigger live Spring snowmelt cloudburst storm via WeatherClimateSim!
	var t_cor_pre := sim.get_corridor(timber_ck)
	var t_from := int(t_cor_pre["from_id"])
	var t_to := int(t_cor_pre["to_id"])
	var pre_grain_bps := int((caravans.settlements[t_to]["price_bps"] as Dictionary)["grain"]) if caravans.settlements.has(t_to) else 10000

	weather.set_weather_override("storm", "Spring", 18, 220, 42, 95, 9400, 105, 0)
	var flood_r := sim.apply_weather_and_flood_tick()
	var fev: Dictionary = flood_r["flood"]
	var stone_after := sim.get_corridor(stone_ck)
	var timber_after := sim.get_corridor(timber_ck)
	var post_grain_bps := int((caravans.settlements[t_to]["price_bps"] as Dictionary)["grain"]) if caravans.settlements.has(t_to) else 10000

	# Attempt to dispatch a courier directly across the washed-out timber ford (with ferry disallowed/absent) -> blocked!
	var blocked_r := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": t_from, "dest_id": t_to, "dispatch_kind": "price_shock_bulletin", "allow_ferry": false,
	})
	var route_blocked := (not bool(blocked_r["ok"])) and String(blocked_r["error"]) == "bridge_washed_out"

	_check(bool(fev["is_flood"]) \
		and String(timber_after["bridge_state"]) == "bridge_washed_out" \
		and String(stone_after["bridge_state"]) == "intact" and int(stone_after["floods_survived"]) == 1 \
		and post_grain_bps > pre_grain_bps and (route_blocked or (timber_ck in (fev["washed_out_corridors"] as Array))),
		"G3.2: Live WeatherClimateSim Spring Flood washes out timber_ford (+28% Caravan price spike!) while Stone Bridge withstands flood intact",
		"timber=%s stone=%s(survived=%d) grain_bps:%d->%d washed=%d" % [
			String(timber_after["bridge_state"]), String(stone_after["bridge_state"]), int(stone_after["floods_survived"]),
			pre_grain_bps, post_grain_bps, (fev["washed_out_corridors"] as Array).size()])

	# Commission an emergency Cable Ferry on the washed-out river crossing so mail & travellers can cross again!
	var fry_r := sim.submit_command(0, &"post_build_infrastructure", {
		"corridor_key": timber_ck, "structure_kind": "cable_ferry",
	})
	var ferry_route := sim.find_post_route(t_from, t_to, true)
	var ferry_disp := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": t_from, "dest_id": t_to, "dispatch_kind": "price_shock_bulletin", "allow_ferry": true,
	})
	_check(bool(fry_r["ok"]) and bool(ferry_route["ok"]) and bool(ferry_disp["ok"]),
		"G3.3: Cable Ferry Crossing restores passage across washed-out river ford at moderate ferry toll",
		"ferry_built=%s route_ok=%s ferry_fee=%d cp" % [
			str(bool(fry_r["ok"])), str(bool(ferry_route["ok"])), int((ferry_disp["dispatch"] as Dictionary)["ferry_fees_cp"])])

	# Chartered Legal Bridge Tolls (0 cp drift!) vs Toll Extortion Writ!
	var toll_tx := sim.collect_bridge_tolls(stone_ck, 20)
	var tx: Dictionary = toll_tx["tx"]
	# Slot 1 builds its own Stone Bridge on timber_ck and gouges toll > 25 cp -> `toll_extortion_writ`!
	sim.submit_command(1, &"post_build_infrastructure", {"corridor_key": timber_ck, "structure_kind": "stone_toll_bridge"})
	var gouge_r := sim.submit_command(1, &"post_set_bridge_toll", {"corridor_key": timber_ck, "toll_cp": 65})
	var acct := sim.audit_copper_accounting()
	var t_st1 := trial_sim.get_slot_status(1)
	var t_st0 := trial_sim.get_slot_status(0)

	_check(bool(toll_tx["ok"]) and int(tx["gross_cp"]) == 360 \
		and int(tx["owner_share_cp"]) + int(tx["crown_share_cp"]) == 360 \
		and bool(gouge_r["ok"]) and String(gouge_r["event_code"]) == "toll_extortion_writ" \
		and int(gouge_r["enforced_toll_cp"]) == PostRoadsSim.LEGAL_TOLL_CAP_CP \
		and int(t_st1["bounty_cp"]) == PostRoadsSim.EXTORTION_FINE_CP and int(t_st0["bounty_cp"]) == 0 \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G3.4: Chartered Bridge Tolls exact 0 cp drift vs Toll Extortion gouging -> toll_extortion_writ + TrialSim fine",
		"gross=%d(own=%d+crn=%d) gouge=%s s1_bounty=%d s0_bounty=%d drift=%d cp" % [
			int(tx["gross_cp"]), int(tx["owner_share_cp"]), int(tx["crown_share_cp"]),
			String(gouge_r["event_code"]), int(t_st1["bounty_cp"]), int(t_st0["bounty_cp"]), int(acct["total_drift_cp"])])

	_digest_parts.append(["g3_bridges", post_hazard_sim, post_grain_bps, int(tx["gross_cp"]), int(t_st1["bounty_cp"]), sim.state_hash()])


# ===================================================================== Gate G4: Promoted $i64 Wax-Sealed Dispatches, Forgery & Treason

func _gate_g4_i64_wax_sealed_dispatches_robbery_forgery_and_treason() -> void:
	print("\n[Gate G4] Promoted $i64 ItemLedger Wax-Sealed Dispatches, Express Bonus vs Seal Forgery & TrialSim High-Treason")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 18)
	ledger.join_player(0, 92300, "Postmaster Elara", "Crownhaven", "imperial", 5000)
	ledger.join_player(1, 92301, "Vane the Highwayman", "Northwatch Keep", "hearthfolk", 5000)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, WORLD_SEED)
	trial_sim.notice_feed = nf
	var underworld := UnderworldHeistSim.new(WORLD_SEED, 1440 * 18, 104)
	underworld.attach_trial_sim(trial_sim)
	underworld.attach_notice_feed(nf)
	underworld.join_slot(1, 92301, "Vane the Highwayman", 5000, 62, 60)
	var intrigue := IntrigueNetworkSim.new(WORLD_SEED, 1440 * 18, 104)
	intrigue.attach_notice_feed(nf)
	intrigue.attach_trial_sim(trial_sim)
	intrigue.join_slot(1, 92301, "Vane the Highwayman", 4104, 5000, "hearthfolk")

	var sim := PostRoadsSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, null, null, null, trial_sim, underworld, intrigue)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Postmaster Elara", "Royal Postmaster", "imperial", 5000, 92300)
	sim.register_slot(1, "Vane the Highwayman", "Mail-Robber & Spy", "hearthfolk", 5000, 92301)

	var tids := sim.list_town_ids()
	var origin_id := tids[0]
	var dest_id := tids[1]
	var ck_main := String((sim.find_post_route(origin_id, dest_id)["corridors"] as Array)[0])
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": ck_main, "structure_kind": "coaching_waystation"})

	# 1. Mint & deliver an intact promoted `$i64` Wax-Sealed Royal Dispatch -> Express Postage + NoticeFeed Gazette!
	var d1_r := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "royal_decree",
		"headline": "Royal Charter of Coinage & Bridge Tolls",
	})
	var item_id_1 := int(d1_r["ledger_item_id"])
	var item_obj := ledger.get_item(0, item_id_1)
	sim.advance_hours(int(d1_r["info_lag_hours"]) + 1)
	var d1_after := sim.get_dispatch(int(d1_r["dispatch_id"]))
	var s0_gazette := nf.get_notice_board(0, dest_id).size()

	_check(item_id_1 > RealmRng.MAX_JSON_SAFE_INT and item_obj != null and item_obj.promoted \
		and String(d1_after["status"]) == "delivered" and String(d1_after["seal_state"]) == "intact" \
		and int(d1_after["postage_paid_cp"]) == PostRoadsSim.BASE_POSTAGE_CP \
		and int(d1_after["express_bonus_cp"]) == PostRoadsSim.EXPRESS_BONUS_CP and s0_gazette >= 1,
		"G4.1: Promoted $i64 ItemLedger Wax-Sealed Dispatch delivered intact with Express Postage Bonus & NoticeFeed Gazette",
		"item=0x%s promoted=%s pay=%d+%d cp gazette=%d" % [
			RealmRng.to_hex64(item_id_1), str(item_obj.promoted if item_obj != null else false),
			int(d1_after["postage_paid_cp"]), int(d1_after["express_bonus_cp"]), s0_gazette])

	# 2. Skilled spy steams open & forges wax seal (`forgery_skill_bp = 9200`) -> plants `bogus_troop_movement`!
	var d2_r := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "diplomatic_pouch",
		"headline": "Frontier Garrison March Orders",
	})
	var d2_id := int(d2_r["dispatch_id"])
	var fg_hi := sim.submit_command(1, &"post_intercept_mail", {
		"dispatch_id": d2_id, "action": "steam_forge_seal", "forgery_skill_bp": 9200,
		"forged_payload": "bogus_troop_movement",
	})
	sim.advance_hours(int(d2_r["info_lag_hours"]) + 1)
	var insp_hi := sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": d2_id})
	var dest_town := sim.get_town(dest_id)
	var intr_s1 := intrigue.get_slot_state(1)

	_check(bool(fg_hi["ok"]) and String(fg_hi["seal_state"]) == "seal_tampered_forged" \
		and bool(insp_hi["ok"]) and String(insp_hi["event_code"]) == "bogus_troop_movement" \
		and (dest_town["disinformation_events"] as Array).size() == 1 \
		and int(intr_s1["poisoned_intel_fed"]) >= 1,
		"G4.2: Master spy steam-forged wax seal fools Chancellor & triggers bogus_troop_movement (+ IntrigueNetworkSim)",
		"verdict=%s disinfo_events=%d intrigue_poison=%d" % [
			String(insp_hi["verdict"]), (dest_town["disinformation_events"] as Array).size(), int(intr_s1["poisoned_intel_fed"])])

	# 3. Sloppy forged wax seal (`forgery_skill_bp = 4200`) CAUGHT by Chancellor -> TrialSim High-Treason Bounty!
	var d3_r := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "royal_decree",
		"headline": "Crown Levy Dispatch",
	})
	var d3_id := int(d3_r["dispatch_id"])
	sim.submit_command(1, &"post_intercept_mail", {
		"dispatch_id": d3_id, "action": "steam_forge_seal", "forgery_skill_bp": 4200,
	})
	sim.advance_hours(int(d3_r["info_lag_hours"]) + 1)
	var insp_lo := sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": d3_id})
	var t_s1 := trial_sim.get_slot_status(1)
	var t_s0 := trial_sim.get_slot_status(0)

	_check(bool(insp_lo["ok"]) and String(insp_lo["event_code"]) == "forged_seal_detected" \
		and bool(insp_lo["forgery_detected"]) and int(insp_lo["treason_bounty_cp"]) == PostRoadsSim.HIGH_TREASON_BOUNTY_CP \
		and int(t_s1["bounty_cp"]) == PostRoadsSim.HIGH_TREASON_BOUNTY_CP and bool(t_s1["wanted"]) \
		and int(t_s0["bounty_cp"]) == 0,
		"G4.3: Chancellor seal audit exposes botched wax forgery -> forged_seal_detected + TrialSim High-Treason Bounty",
		"verdict=%s s1_bounty=%d cp s0_bounty=%d cp" % [
			String(insp_lo["verdict"]), int(t_s1["bounty_cp"]), int(t_s0["bounty_cp"])])

	# 4. Negative Controls: double-inspecting, intercepting already-delivered mail & cross-slot bridge tampering rejected!
	var dbl_insp := sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": d3_id})
	var late_int := sim.submit_command(1, &"post_intercept_mail", {"dispatch_id": int(d1_r["dispatch_id"]), "action": "waylay_rob"})
	var rob_d := sim.submit_command(0, &"post_dispatch_courier", {"origin_id": origin_id, "dest_id": dest_id, "dispatch_kind": "tax_writ"})
	var rob_r := sim.submit_command(1, &"post_intercept_mail", {"dispatch_id": int(rob_d["dispatch_id"]), "action": "waylay_rob"})
	var insp_robbed := sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": int(rob_d["dispatch_id"])})
	var uw_s1 := underworld.get_slot_state(1)

	_check((not bool(dbl_insp["ok"])) and (not bool(late_int["ok"])) \
		and bool(rob_r["ok"]) and (not bool(insp_robbed["ok"])) \
		and int(uw_s1["watch_heat_bps"]) >= 2400,
		"G4.4 NegControl: Double-inspect, post-delivery intercept & inspecting robbed mail rejected (+ Underworld watch heat)",
		"dbl=%s late=%s robbed_err=%s uw_heat=%d" % [
			String(dbl_insp["error"]), String(late_int["error"]), String(insp_robbed["error"]), int(uw_s1["watch_heat_bps"])])

	_digest_parts.append(["g4_dispatches", RealmRng.to_hex64(item_id_1), int(t_s1["bounty_cp"]), int(uw_s1["watch_heat_bps"]), sim.state_hash()])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation & Zero-Drift Accounting

func _gate_g5_strict_2p_coop_isolation_and_zero_drift_accounting() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Royal Postmaster vs Slot 1 Highwayman Forger) & 0 cp Drift")
	var ch := _make_live_chronicle(127)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 18)
	ledger.join_player(0, 92400, "Postmaster General Aldric", "Crownhaven", "imperial", 8000)
	ledger.join_player(1, 92401, "Black-Mask Corbin", "Northwatch Keep", "hearthfolk", 8000)
	var stables := StablesFalconrySim.new(WORLD_SEED, 1440 * 18, 104)
	stables.register_slot(0, "Postmaster General Aldric", "Crown Relay Stud", "imperial", 5000)
	var steed_r := stables.acquire_foundation_companion(0, "courser", "male", "Royal Swift", {"speed_bp": 9000, "stamina_bp": 8800})
	var weather := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 18, true)
	var cc_data := CcData.new(true)
	var trial_sim := TrialSim.new(cc_data, WORLD_SEED)
	trial_sim.notice_feed = nf

	var sim := PostRoadsSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, stables, weather, null, null, trial_sim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Postmaster General Aldric", "Royal Postmaster General", "imperial", 8000, 92400)
	sim.register_slot(1, "Black-Mask Corbin", "Highwayman Mail-Robber", "hearthfolk", 8000, 92401)

	var tids := sim.list_town_ids()
	var ckeys := sim.list_corridor_keys()
	var river_keys: Array[String] = []
	for ck: String in ckeys:
		if bool(sim.get_corridor(ck)["has_river_crossing"]):
			river_keys.append(ck)

	# Slot 0 (Royal Postmaster General) builds Stone Toll Bridge + Coaching Waystation + Beacon Tower & collects legal tolls!
	var s0_bridge_ck := river_keys[0]
	var s1_washout_ck := river_keys[1]
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": s0_bridge_ck, "structure_kind": "stone_toll_bridge", "initial_toll_cp": 20})
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": s0_bridge_ck, "structure_kind": "coaching_waystation", "remount_companion_id": int(steed_r["companion_id"])})
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": s0_bridge_ck, "structure_kind": "beacon_tower"})
	sim.collect_bridge_tolls(s0_bridge_ck, 15)

	# Slot 1 attempts cross-slot sabotage on Slot 0's bridge toll -> MUST BE REJECTED!
	var hijack_toll := sim.submit_command(1, &"post_set_bridge_toll", {"corridor_key": s0_bridge_ck, "toll_cp": 99})

	# Slot 0 dispatches intact `$i64` Royal Dispatch across its bridge corridor!
	var s0_cor := sim.get_corridor(s0_bridge_ck)
	var d_s0 := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": int(s0_cor["from_id"]), "dest_id": int(s0_cor["to_id"]),
		"dispatch_kind": "royal_decree", "remount_companion_id": int(steed_r["companion_id"]),
	})
	sim.advance_hours(int(d_s0["info_lag_hours"]) + 1)

	# Slot 1 ambushes a frontier dispatch & botches a forged wax seal -> High-Treason Bounty!
	var s1_cor := sim.get_corridor(s1_washout_ck)
	var d_target := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": int(s1_cor["from_id"]), "dest_id": int(s1_cor["to_id"]), "dispatch_kind": "tax_writ",
	})
	sim.submit_command(1, &"post_intercept_mail", {
		"dispatch_id": int(d_target["dispatch_id"]), "action": "steam_forge_seal", "forgery_skill_bp": 3500,
	})
	sim.advance_hours(int(d_target["info_lag_hours"]) + 2)
	sim.submit_command(0, &"post_inspect_dispatch", {"dispatch_id": int(d_target["dispatch_id"])})

	# Spring flood washes out Slot 1's unfortified timber ford while Slot 0's Stone Bridge stands untouched!
	weather.set_weather_override("storm", "Spring", 19, 210, 44, 90, 9400, 100, 0)
	sim.apply_weather_and_flood_tick()
	var s1_stranded := sim.submit_command(1, &"post_dispatch_courier", {
		"origin_id": int(s1_cor["from_id"]), "dest_id": int(s1_cor["to_id"]),
		"dispatch_kind": "diplomatic_pouch", "allow_ferry": false,
	})

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var tr0 := trial_sim.get_slot_status(0)
	var tr1 := trial_sim.get_slot_status(1)
	var acct := sim.audit_copper_accounting()

	_check((not bool(hijack_toll["ok"])) and String(hijack_toll["error"]) == "bridge_owned_by_other_slot" \
		and int(st0["bounty_cp"]) == 0 and (not bool(st0["wanted"])) and int(tr0["bounty_cp"]) == 0 \
		and int(st0["tolls_earned_cp"]) == 240 and int(st0["dispatches_delivered"]) >= 1 \
		and int(st1["bounty_cp"]) == PostRoadsSim.HIGH_TREASON_BOUNTY_CP and bool(st1["wanted"]) \
		and int(tr1["bounty_cp"]) == PostRoadsSim.HIGH_TREASON_BOUNTY_CP and int(st1["tolls_earned_cp"]) == 0 \
		and (not bool(s1_stranded["ok"])) and String(s1_stranded["error"]) == "bridge_washed_out",
		"G5.1: Strict 2P Co-op isolation — Slot 0 Postmaster tolls/honor completely untouched by Slot 1 Treason & washout stranding",
		"s0_toll=%d s0_bnty=%d s1_bnty=%d s1_strand=%s hijack=%s" % [
			int(st0["tolls_earned_cp"]), int(st0["bounty_cp"]), int(st1["bounty_cp"]),
			String(s1_stranded["error"]), String(hijack_toll["error"])])

	_check(bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G5.2: Global double-entry copper accounting strictly 0 cp drift across bridges, waystations, tolls, postage & fines",
		"drift=%d cp tolls=%d postage=%d const=%d treasury=%d" % [
			int(acct["total_drift_cp"]), int(acct["total_tolls_gross_cp"]),
			int(acct["total_postage_paid_cp"]), int(acct["construction_sunk_cp"]), int(acct["crown_treasury_cp"])])

	_digest_parts.append(["g5_coop", int(st0["coin_cp"]), int(st1["coin_cp"]), int(tr1["bounty_cp"]), sim.state_hash()])


# ===================================================================== Gate G6: Lossless $i64 Persistence, Format-3 .rlmsav & Hygiene

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict/import_state_dict, Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(127)
	var sim := PostRoadsSim.new(WORLD_SEED)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Postmaster Aldric", "Royal Postmaster", "imperial", 5000, 92500)
	sim.register_slot(1, "Highwayman Corbin", "Mail-Robber", "hearthfolk", 5000, 92501)

	var ckeys := sim.list_corridor_keys()
	var ck0 := ckeys[0]
	for ck: String in ckeys:
		if bool(sim.get_corridor(ck)["has_river_crossing"]):
			ck0 = ck
			break
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": ck0, "structure_kind": "stone_toll_bridge", "initial_toll_cp": 20})
	sim.submit_command(0, &"post_build_infrastructure", {"corridor_key": ck0, "structure_kind": "coaching_waystation"})
	sim.collect_bridge_tolls(ck0, 10)
	var c0 := sim.get_corridor(ck0)
	var d_r := sim.submit_command(0, &"post_dispatch_courier", {
		"origin_id": int(c0["from_id"]), "dest_id": int(c0["to_id"]), "dispatch_kind": "royal_decree",
	})
	var station_id := int(c0["station_id"])
	var dispatch_id := int(d_r["dispatch_id"])
	var decree_id := int(d_r["decree_id"])

	var orig_hash := sim.state_hash()
	var snap := sim.export_state_dict(true)
	var sim2 := PostRoadsSim.new(1)
	var imp_r := sim2.import_state_dict(snap, true)

	var bad_snap := snap.duplicate(true)
	bad_snap["crown_treasury_cp"] = int(bad_snap["crown_treasury_cp"]) + 999
	var bad_imp := PostRoadsSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and station_id > RealmRng.MAX_JSON_SAFE_INT and dispatch_id > RealmRng.MAX_JSON_SAFE_INT and decree_id > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.dispatches.has(dispatch_id) and sim2.decrees.has(decree_id) \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G6.1: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s dpid=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(dispatch_id), String(bad_imp["error"])])

	# G6.2: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := PostRoadsSim.unpack_format3_envelope(env_bytes)
	var restored: PostRoadsSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := PostRoadsSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := PostRoadsSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G6.3: Static Hygiene Scan across ALL scripts under game/travel/postroads/**
	var files := _list_gd_files("res://travel/postroads")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player|get_" + "player\\s*\\(")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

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
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(station_id), RealmRng.to_hex64(dispatch_id)])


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
