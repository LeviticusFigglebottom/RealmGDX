extends SceneTree
## Integrated Headless 31-Gate Verification Suite for Medieval Royal Apiaries,
## Stone Bee-Boles, Spiced Metheglin Meadery, Swarm-Tanging Common Law & Pollination Ecology
## natively inside `game/livelihoods/apiaries/`.
##
## Run TWICE for 100% bit-identical SHA-256 APIARY_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/apiaries/tests/test_royal_apiaries_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9797979797979797  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL ROYAL APIARIES, BEE-BOLES, METHEGLIN MEADERY & SWARM-TANGING GATE SUITE ===")

	RoyalApiarySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_herbalism_pollination_and_chandlers_wax()
	_gate_g3_mattersim_smoker_fire_winter_beeboles_and_metheglin_abbey()
	_gate_g4_swarm_tanging_common_law_and_fraud_poaching_trials()
	_gate_g5_promoted_i64_ledger_treasures_and_zero_drift()
	_gate_g6_2p_coop_gamesession_playerslots_isolation()
	_gate_g7_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("APIARY_DIGEST=%s" % digest)
	print("=== ROYAL APIARIES, MEADERY & SWARM-TANGING GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 137) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 3)
	return ch


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Apiary CommandOps & 4 Pastoral Apiary/Meadery Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalApiarySim.APIARY_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var missing_err := CommandOps.check_args(&"apiary_brew_metheglin", {"apiary_id": 1})
	var bad_type_err := CommandOps.check_args(&"apiary_tang_fleeing_swarm", {
		"apiary_id": 1, "basin_tanged": "yes_wrong_type", "continuous_sight": true, "neighbor_estate_name": "Oakford",
	})
	_check(cmds_ok and RoyalApiarySim.APIARY_COMMANDS.size() == 5 and missing_err != "" and bad_type_err != "",
		"G1.1: All 5 slot-scoped Apiary CommandOps registered & strict arg/type schemas enforced",
		"ops=%d missing_err=%s type_err=%s" % [RoyalApiarySim.APIARY_COMMANDS.size(), missing_err, bad_type_err])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var cloth_all_ok := true
	var arms_rot_ok := true

	for i in ApiaryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ApiaryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ApiaryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 43, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ApiaryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ApiaryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			var arm_val := HeraldryGenerator.validate_arms(res.get("arms", {}))
			if not bool(arm_val.get("rule_of_tincture_ok", false)):
				arms_rot_ok = false
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["g1_%s_%d_%d" % [aid, fac.x, fac.z], String(res["hash"])])

		# Repeatability check -> bit-identical hash
		var p_a := ApiaryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8400 + i * 43})
		var pad_a := _make_padded_volume(p_a["lot_size"], ApiaryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ApiaryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ApiaryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ApiaryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 apiary/meadery builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying skep_straw cloth violation MUST be caught!
	var nc_p := ApiaryVoxelBuilder.plan_for({"assembly_id": &"limestone_bee_bole_garden_wall", "seed": 8499})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ApiaryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ApiaryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var brass_id: int = pal.groups[&"gilded_brass"][0]
	var straw_id: int = pal.groups[&"skep_straw"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 66, nc_o.z + 90, brass_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 32, brass_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[straw_id] as Array)[1] = 0.25
	var cloth_neg := ApiaryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying skep_straw cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, HerbalismSim, ViticultureSim (+22% Pollination) & ChandlersPerfumerySim Wax

func _gate_g2_chronicle_herbalism_pollination_and_chandlers_wax() -> void:
	print("\n[Gate G2] Live Chronicle Flora Anchors, HerbalismSim Spices, 145°C Bee-Smoker, +22% ViticultureSim Pollination & ChandlersPerfumerySim Wax")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 118, 2880)
	ledger.join_player(0, 94001, "Royal Bee-Master Alaric", "Honeybrook", "imperial", 6000)

	var wsim := WeatherClimateSim.new(8411, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 240, 0, 500, 0)

	# Wire live HerbalismSim & forage aromatic rosemary/thyme/meadowsweet/clove ancestors!
	var hsim := HerbalismSim.new(WORLD_SEED, 2880, 118)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 230)
	hsim.join_slot(0, 94001, "Royal Bee-Master Alaric")
	var p_sun := hsim.spawn_patch("sunbloom", "temperate_meadow", 10, 12, 101)
	var p_fev := hsim.spawn_patch("feverfew", "temperate_meadow", 14, 16, 101)
	var p_yar := hsim.spawn_patch("evergreen_yarrow", "temperate_meadow", 18, 20, 101)
	var p_myr := hsim.spawn_patch("myrrh_resin", "desert_dunes", 22, 24, 102)
	hsim.forage_specimen(0, int(p_sun["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_fev["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_yar["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_myr["patch_id"]), "root_sparing", ledger)

	# Wire live ViticultureSim (to verify real +22% = +2200 bp pollination boost on appellation & vintage!)
	var vsim := ViticultureSim.new(WORLD_SEED, 2880, 118)
	vsim.attach_weather_sim(wsim)
	vsim.attach_notice_feed(nf)
	vsim.attach_item_ledger(ledger)
	vsim.bind_chronicle(ch)
	vsim.join_slot(0, 94001, "Royal Bee-Master Alaric", 5000, "imperial")
	var vapp_id := vsim.list_appellation_ids()[0]
	var vit_bouquet_before := int(vsim.get_appellation(vapp_id)["bouquet_bonus_bp"])
	var hv_before := vsim.harvest_vintage(0, vapp_id, "standard_harvest", 4, wsim, null, ledger, false)

	# Wire live ChandlersPerfumerySim (to verify virgin golden honeycomb wax feeds 0-soot Paschal church tapers!)
	var csim := ChandlersPerfumerySim.new(WORLD_SEED, 2880, 118)
	csim.attach_subsystems(nf, ledger, wsim)
	csim.bind_chronicle(ch)
	csim.join_slot(0, 94001, "Royal Bee-Master Alaric", 5000, "imperial")
	var cws_id := csim.list_workshop_ids()[0]

	var sim := RoyalApiarySim.new(WORLD_SEED, 2880, 118)
	sim.attach_subsystems(nf, ledger, wsim, hsim, vsim, csim, null, null, null)
	var bres := sim.bind_chronicle(ch)
	var aids := sim.list_apiary_ids()

	var seen_floras := {}
	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false
	for aid: int in aids:
		var ap := sim.get_apiary(aid)
		seen_floras[String(ap["flora_kind"])] = true
		if not bool(ap.get("rule_of_tincture_ok", false)):
			all_rot = false

	_check(bool(bres["ok"]) and aids.size() >= 4 and seen_floras.size() == 4 and all_rot,
		"G2.1: Live Chronicle bound across all 4 honey-flora terroirs (clover, linden, wild heather, lavender) with 100% RoT arms",
		"apiaries=%d floras=%d/4 realms=%d" % [aids.size(), seen_floras.size(), sim.chronicle_realms.size()])

	sim.join_slot(0, 94001, "Royal Bee-Master Alaric", 6000, "imperial")
	var imp := sim.import_spices_from_herbalism(0, hsim)
	_check(bool(imp["ok"]) and int(imp["imported_total"]) >= 4 \
			and int((imp["spice_stock"] as Dictionary).get("rosemary", 0)) >= 1 \
			and int((imp["spice_stock"] as Dictionary).get("thyme", 0)) >= 1 \
			and int((imp["spice_stock"] as Dictionary).get("meadowsweet", 0)) >= 1,
		"G2.2: Live HerbalismSim foraging feeds rosemary, thyme, meadowsweet & clove spices directly into RoyalApiarySim",
		"imported=%d stock=%s" % [int(imp["imported_total"]), str(imp["imported"])])

	# Execute live C++ MatterSim 145°C Gentle Herb Bee-Smoker extraction!
	var heather_id := int(sim.get_apiary_by_flora("wild_heather_amber")["apiary_id"])
	var calm := sim.submit_command(0, &"apiary_tend_or_smoke_skep", {
		"apiary_id": heather_id, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 10,
		"pollination_appellation_id": vapp_id, "chandlery_workshop_id": cws_id,
	})
	_check(bool(calm["ok"]) and bool(calm["hive_calmed_harvest"]) and (not bool(calm["skep_fire_lost"])) \
			and int(calm["colony_loss"]) == 0 and int(calm["smoke_cells"]) > 0 and int(calm["fire_cells"]) == 0 \
			and int(calm["peak_smoker_dc"]) >= 1200 and int(calm["peak_smoker_dc"]) <= 1775,
		"G2.3: Live C++ MatterSim 145°C Gentle Herb Bee-Smoker calms guard bees cleanly (smoke>0, fire=0, 0 colony loss)",
		"smoker=%d.%dC skep=%d.%dC smoke_cells=%d jars=%d wax=%dlb" % [
			int(calm["peak_smoker_dc"]) / 10, int(calm["peak_smoker_dc"]) % 10,
			int(calm["peak_skep_dc"]) / 10, int(calm["peak_skep_dc"]) % 10,
			int(calm["smoke_cells"]), int(calm["honey_jars"]), int(calm["virgin_wax_lbs"])])

	# Verify exact +22% (+2200 bp) pollination uplift directly on live ViticultureSim appellation & vintage harvest!
	var vit_bouquet_after := int(vsim.get_appellation(vapp_id)["bouquet_bonus_bp"])
	var hv_after := vsim.harvest_vintage(0, vapp_id, "standard_harvest", 4, wsim, null, ledger, false)
	_check(bool(calm["viticulture_bridge_verified"]) and int(calm["pollination_boost_bp"]) == 2200 \
			and (vit_bouquet_after - vit_bouquet_before) == 2200 \
			and (int(hv_after["bouquet_bp"]) - int(hv_before["bouquet_bp"])) == 2200,
		"G2.4: Active healthy hives boost adjacent live ViticultureSim / orchard pollination yield by exact +22% (+2200 bp)",
		"app_bouquet=%d->%d bp (+%d) vintage=%d->%d bp" % [
			vit_bouquet_before, vit_bouquet_after, vit_bouquet_after - vit_bouquet_before,
			int(hv_before["bouquet_bp"]), int(hv_after["bouquet_bp"])])

	# Verify virgin golden honeycomb beeswax feeds live ChandlersPerfumerySim -> dips 0-soot Paschal church tapers (0 cp drift)!
	var cwax_id := int(calm["chandlers_wax_batch_id"])
	var dip := csim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": cws_id, "wax_batch_id": cwax_id, "taper_count": 16,
		"tallow_pct_bp": 0, "patron_kind": "abbey", "patron_id": 0,
	})
	var cacct := csim.verify_accounting_balance()
	_check(bool(calm["chandlers_bridge_verified"]) and cwax_id != 0 and bool(dip["ok"]) \
			and int(dip["soot_bp"]) == 0 and bool(dip["item_promoted"]) and bool(cacct["ok"]) and int(cacct["drift_cp"]) == 0,
		"G2.5: Virgin golden honeycomb wax transfers live into ChandlersPerfumerySim & dips 0-soot Paschal church tapers (0 cp drift)",
		"wax=%dlb soot=%d bp chandler_net=+%d cp chandler_drift=%d cp" % [
			int(calm["virgin_wax_lbs"]), int(dip["soot_bp"]), int(dip["net_payout_cp"]), int(cacct["drift_cp"])])

	_digest_parts.append(["g2_ecology", sim.state_hash(), int(calm["peak_smoker_dc"]), vit_bouquet_after - vit_bouquet_before, int(dip["net_payout_cp"])])


# ===================================================================== Gate G3: Live MatterSim Skep Fire, -9°C Winter Bee-Boles & 76°C Spiced Metheglin + MonasticAbbeySim

func _gate_g3_mattersim_smoker_fire_winter_beeboles_and_metheglin_abbey() -> void:
	print("\n[Gate G3] Live C++ MatterSim Skep Fire (>=420°C), -9°C Winter Bee-Bole vs Freeze, & 76°C Metheglin Kettle (+MonasticAbbeySim)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 17, 118, 4320)
	ledger.join_player(0, 94101, "Abbey Bee-Master Benedict", "Honeybrook", "imperial", 6000)
	ledger.join_player(1, 94102, "Reckless Igniter Hugh", "Honeybrook", "hearthfolk", 6000)

	var wsim := WeatherClimateSim.new(8417, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 235, 0, 500, 0)

	var hsim := HerbalismSim.new(WORLD_SEED + 17, 4320, 118)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 235)
	hsim.join_slot(0, 94101, "Abbey Bee-Master Benedict")
	var p_yar := hsim.spawn_patch("evergreen_yarrow", "temperate_meadow", 10, 12, 101)
	hsim.forage_specimen(0, int(p_yar["patch_id"]), "root_sparing", ledger)

	var abbey := MonasticAbbeySim.new(WORLD_SEED + 17, 4320, 118)
	abbey.sync_from_chronicle(ch)
	var golden_abbey_id := abbey.abbey_id_for_order("golden_skep")
	var piety_before := int(abbey.get_abbey(golden_abbey_id)["piety_bp"])
	var vints_before := int(abbey.get_abbey(golden_abbey_id)["brewhouse_vintages_ready"])

	var sim := RoyalApiarySim.new(WORLD_SEED + 17, 4320, 118)
	sim.attach_subsystems(nf, ledger, wsim, hsim, null, null, abbey, null, null)
	sim.bind_chronicle(ch)
	var aid := sim.list_apiary_ids()[0]
	sim.join_slot(0, 94101, "Abbey Bee-Master Benedict", 6000, "imperial")
	sim.join_slot(1, 94102, "Reckless Igniter Hugh", 6000, "hearthfolk")

	# 1. Negative Control: Blasting hot coals (`460°C >= 420°C`) sets woven straw skep ablaze -> `skep_fire_lost` + cold smoker rejected!
	var fire_res := sim.submit_command(1, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 4600, "smoker_mode": "hot_coals", "comb_frames": 8,
	})
	var cold_sm := sim.submit_command(1, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 450, "smoker_mode": "unlit_cold", "comb_frames": 8,
	})
	_check((not bool(fire_res["ok"])) and String(fire_res["error"]) == "skep_fire_lost" \
			and bool(fire_res["skep_fire_lost"]) and int(fire_res["fire_cells"]) > 0 and int(fire_res["colony_loss"]) == 1 \
			and (not bool(cold_sm["ok"])) and String(cold_sm["error"]) == "smoker_too_cold_bees_agitated",
		"G3.1 NegControl: Live MatterSim hot coals (>=420°C) ignites dry straw skep (skep_fire_lost) & cold smoker rejected",
		"fire=%d.%dC fire_cells=%d cold_err=%s" % [
			int(fire_res["peak_smoker_dc"]) / 10, int(fire_res["peak_smoker_dc"]) % 10,
			int(fire_res["fire_cells"]), String(cold_sm["error"])])

	# 2 & 3. Switch live WeatherClimateSim to -9.0°C Winter Blizzard!
	wsim.set_weather_override("blizzard", "Winter", 3, 240, 15, -90, 9200, 35, 0)
	var exp_frz := sim.submit_command(1, &"apiary_overwinter_hives", {
		"apiary_id": aid, "shelter_mode": "exposed_meadow", "straw_packed": false,
	})
	var bole_ok := sim.submit_command(0, &"apiary_overwinter_hives", {
		"apiary_id": aid, "shelter_mode": "limestone_bee_bole", "straw_packed": true,
	})
	_check((not bool(exp_frz["ok"])) and String(exp_frz["error"]) == "winter_colony_frozen" \
			and bool(exp_frz["winter_colony_frozen"]) and int(exp_frz["ice_cells"]) > 0 and int(exp_frz["min_brood_dc"]) <= 0,
		"G3.2: Live WeatherClimateSim (-9°C Winter) + MatterSim freezes exposed outdoor meadow skep (winter_colony_frozen, ice>0)",
		"amb=%d.%dC brood=%d.%dC ice_cells=%d" % [
			int(exp_frz["ambient_temp_dc"]) / 10, absi(int(exp_frz["ambient_temp_dc"]) % 10),
			int(exp_frz["min_brood_dc"]) / 10, absi(int(exp_frz["min_brood_dc"]) % 10), int(exp_frz["ice_cells"])])

	_check(bool(bole_ok["ok"]) and bool(bole_ok["overwinter_survived"]) and (not bool(bole_ok["winter_colony_frozen"])) \
			and int(bole_ok["ice_cells"]) == 0 and int(bole_ok["min_brood_dc"]) >= 80,
		"G3.3: Recessed South-Facing Limestone Bee-Bole Alcove + dry rye-straw survives -9°C winter blizzard (0 ice, brood>=+8°C)",
		"amb=%d.%dC brood=+%d.%dC ice_cells=%d" % [
			int(bole_ok["ambient_temp_dc"]) / 10, absi(int(bole_ok["ambient_temp_dc"]) % 10),
			int(bole_ok["min_brood_dc"]) / 10, int(bole_ok["min_brood_dc"]) % 10, int(bole_ok["ice_cells"])])

	# 4. Gentle 76°C Copper Mead Must-Kettle + HerbalismSim Rosemary -> Aged Royal Spiced Metheglin (>=9500 bp) + MonasticAbbeySim Patronage!
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 235, 0, 500, 0)
	var h0 := sim.submit_command(0, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 10,
	})
	var mead_ok := sim.submit_command(0, &"apiary_brew_metheglin", {
		"apiary_id": aid, "honey_batch_id": int(h0["harvest_id"]), "spice_herb_id": "rosemary",
		"kettle_temp_dc": 760, "abbey_id": golden_abbey_id,
	})
	var piety_after := int(abbey.get_abbey(golden_abbey_id)["piety_bp"])
	var vints_after := int(abbey.get_abbey(golden_abbey_id)["brewhouse_vintages_ready"])
	_check(bool(mead_ok["ok"]) and int(mead_ok["peak_must_dc"]) >= 720 and int(mead_ok["peak_must_dc"]) <= 835 \
			and int(mead_ok["metheglin_grade_bp"]) >= 9500 and bool(mead_ok["from_herbalism_sim"]) \
			and bool(mead_ok["abbey_bridge_verified"]) and (piety_after - piety_before) == 400 \
			and vints_after == vints_before + 1 and bool(mead_ok["item_promoted"]),
		"G3.4: Live MatterSim 76°C Copper Must-Kettle + HerbalismSim brews Aged Royal Metheglin (>=9500 bp) & lifts MonasticAbbeySim piety +400 bp",
		"must=%d.%dC grade=%d bp abbey_piety=%d->%d" % [
			int(mead_ok["peak_must_dc"]) / 10, int(mead_ok["peak_must_dc"]) % 10,
			int(mead_ok["metheglin_grade_bp"]), piety_before, piety_after])

	# 5. Negative Control: Overheating copper kettle (`165°C >= 140°C`) -> `burnt_mead_ruined` + cold must `< 65°C` rejected!
	var h1 := sim.submit_command(1, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 8,
	})
	var burnt := sim.submit_command(1, &"apiary_brew_metheglin", {
		"apiary_id": aid, "honey_batch_id": int(h1["harvest_id"]), "spice_herb_id": "thyme",
		"kettle_temp_dc": 1650, "abbey_id": golden_abbey_id,
	})
	var cold_m := sim.submit_command(1, &"apiary_brew_metheglin", {
		"apiary_id": aid, "honey_batch_id": int(h1["harvest_id"]), "spice_herb_id": "thyme",
		"kettle_temp_dc": 500, "abbey_id": golden_abbey_id,
	})
	_check((not bool(burnt["ok"])) and String(burnt["error"]) == "burnt_mead_ruined" \
			and bool(burnt["burnt_mead_ruined"]) and int(burnt["peak_must_dc"]) >= 1400 and int(burnt["scorch_cells"]) > 0 \
			and (not bool(cold_m["ok"])) and String(cold_m["error"]) == "must_too_cold_unclarified",
		"G3.5 NegControl: Overheated Metheglin kettle (>=140°C) triggers burnt_mead_ruined (scorch>0) & cold must rejected",
		"burnt=%d.%dC scorch=%d cold_err=%s" % [
			int(burnt["peak_must_dc"]) / 10, int(burnt["peak_must_dc"]) % 10,
			int(burnt["scorch_cells"]), String(cold_m["error"])])

	_digest_parts.append([
		"g3_matter",
		int(fire_res["fire_cells"]),
		int(exp_frz["ice_cells"]),
		int(bole_ok["min_brood_dc"]),
		int(mead_ok["metheglin_grade_bp"]),
		int(burnt["scorch_cells"]),
		sim.state_hash(),
	])


# ===================================================================== Gate G4: Swarm-Tanging Common Law & Fraud / Bee-Tree Poaching Prosecution

func _gate_g4_swarm_tanging_common_law_and_fraud_poaching_trials() -> void:
	print("\n[Gate G4] Medieval Swarm-Tanging Common Law & Honey-Adulteration / Royal Forest Bee-Tree Poaching Prosecution (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 31, 118, 5760)
	ledger.join_player(0, 94201, "Royal Bee-Master Alaric", "Honeybrook", "imperial", 6000)
	ledger.join_player(1, 94202, "Turnip-Cutter Wat", "Honeybrook", "hearthfolk", 6000)
	ledger.join_player(2, 94203, "Forest Poacher Hob", "Honeybrook", "hearthfolk", 6000)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8431)
	tsim.notice_feed = nf

	var sim := RoyalApiarySim.new(WORLD_SEED + 31, 5760, 118)
	sim.attach_subsystems(nf, ledger, null, null, null, null, null, tsim, null)
	sim.bind_chronicle(ch)
	var aid := sim.list_apiary_ids()[0]
	sim.join_slot(0, 94201, "Royal Bee-Master Alaric", 6000, "imperial")
	sim.join_slot(1, 94202, "Turnip-Cutter Wat", 6000, "hearthfolk")
	sim.join_slot(2, 94203, "Forest Poacher Hob", 6000, "hearthfolk")

	# 1. Lawful Swarm-Tanging Pursuit (brass basin rung + continuous visual sight -> reclaimed with 0 trespass fine!)
	var hives_before := int(sim.get_slot_state(0)["hives_active"])
	var tang_ok := sim.submit_command(0, &"apiary_tang_fleeing_swarm", {
		"apiary_id": aid, "basin_tanged": true, "continuous_sight": true, "neighbor_estate_name": "Baron Osric's Orchard",
	})
	_check(bool(tang_ok["ok"]) and bool(tang_ok["swarm_reclaimed_by_tanging"]) and (not bool(tang_ok["swarm_ferae_naturae_lost"])) \
			and int(tang_ok["trespass_fine_cp"]) == 0 and int(tang_ok["hives_active"]) == hives_before + 1,
		"G4.1: Medieval Swarm-Tanging Common Law reclaims fleeing May swarm across neighbor's estate (0 cp trespass fine!)",
		"estate=%s hives=%d->%d trespass=%d cp" % [
			String(tang_ok["neighbor_estate_name"]), hives_before, int(tang_ok["hives_active"]), int(tang_ok["trespass_fine_cp"])])

	# 2. Negative Control: Losing sight of fleeing swarm -> surrenders ownership to landowner (`swarm_ferae_naturae_lost`)!
	var tang_lost := sim.submit_command(1, &"apiary_tang_fleeing_swarm", {
		"apiary_id": aid, "basin_tanged": true, "continuous_sight": false, "neighbor_estate_name": "Baron Osric's Orchard",
	})
	_check((not bool(tang_lost["ok"])) and String(tang_lost["error"]) == "swarm_ferae_naturae_lost" \
			and bool(tang_lost["swarm_ferae_naturae_lost"]) and (not bool(tang_lost["swarm_reclaimed_by_tanging"])),
		"G4.2 NegControl: Losing visual sight surrenders fleeing swarm to landowner (swarm_ferae_naturae_lost)",
		"status=%s reclaimed=%s" % [String(tang_lost["status"]), str(tang_lost["swarm_reclaimed_by_tanging"])])

	# 3. Negative Control: Cutting honey with boiled turnip-syrup -> `adulterated_honey_or_poaching`, 280 cp fine + TrialSim + NoticeFeed!
	var h1 := sim.submit_command(1, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 6,
	})
	var fraud := sim.submit_command(1, &"apiary_assay_honey_purity", {
		"apiary_id": aid, "honey_batch_id": int(h1["harvest_id"]), "adulterant_kind": "turnip_syrup", "royal_forest_poached": false,
	})
	var ts1 := tsim.get_slot_status(1)
	var nf1 := nf.get_toasts(1).size()
	_check((not bool(fraud["ok"])) and String(fraud["error"]) == "adulterated_honey_or_poaching" \
			and int(fraud["fine_paid_cp"]) == 280 and int(fraud["confiscated_jars"]) == 12 \
			and int(ts1["completed_trials"]) == 1 and nf1 >= 1,
		"G4.3 NegControl: Turnip-syrup honey adulteration triggers TrialSim conviction, 280 cp fine, confiscation & Ale-Conner Proclamation",
		"fine=%d cp confiscated=%d trial=%s toasts=%d" % [
			int(fraud["fine_paid_cp"]), int(fraud["confiscated_jars"]), String(fraud["trial_verdict"]), nf1])

	# 4. Negative Control: Raiding a Royal Forest Crown-marked bee-tree -> `adulterated_honey_or_poaching`, 280 cp fine + TrialSim + NoticeFeed!
	var h2 := sim.submit_command(2, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 6,
	})
	var poach := sim.submit_command(2, &"apiary_assay_honey_purity", {
		"apiary_id": aid, "honey_batch_id": int(h2["harvest_id"]), "adulterant_kind": "none", "royal_forest_poached": true,
	})
	var ts2 := tsim.get_slot_status(2)
	var nf2 := nf.get_toasts(2).size()
	_check((not bool(poach["ok"])) and String(poach["error"]) == "adulterated_honey_or_poaching" \
			and bool(poach["royal_forest_poached"]) and int(poach["fine_paid_cp"]) == 280 \
			and int(poach["confiscated_jars"]) == 12 and int(ts2["completed_trials"]) == 1 and nf2 >= 1,
		"G4.4 NegControl: Royal Forest marked bee-tree poaching triggers TrialSim conviction, 280 cp fine, confiscation & NoticeFeed alert",
		"fine=%d cp confiscated=%d trial=%s toasts=%d" % [
			int(poach["fine_paid_cp"]), int(poach["confiscated_jars"]), String(poach["trial_verdict"]), nf2])

	_digest_parts.append(["g4_law", String(fraud["trial_verdict"]), String(poach["trial_verdict"]), sim.state_hash()])


# ===================================================================== Gate G5: Promoted $i64 ItemLedger Treasures & Exact 0 cp Conservation

func _gate_g5_promoted_i64_ledger_treasures_and_zero_drift() -> void:
	print("\n[Gate G5] Promoted $i64 ItemLedger Aged Royal Metheglin Cask, Bee-Master Skep Patent & Virgin Heather Comb Tribute (0 cp drift)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 43, 118, 7200)
	ledger.join_player(0, 94301, "Royal Bee-Master Alaric", "Honeybrook", "imperial", 6000)

	var sim := RoyalApiarySim.new(WORLD_SEED + 43, 7200, 118)
	sim.attach_subsystems(nf, ledger)
	sim.bind_chronicle(ch)
	var heather_id := int(sim.get_apiary_by_flora("wild_heather_amber")["apiary_id"])
	sim.join_slot(0, 94301, "Royal Bee-Master Alaric", 6000, "imperial")

	var r_harv := sim.submit_command(0, &"apiary_tend_or_smoke_skep", {
		"apiary_id": heather_id, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 10,
	})
	var r_mead := sim.submit_command(0, &"apiary_brew_metheglin", {
		"apiary_id": heather_id, "honey_batch_id": int(r_harv["harvest_id"]), "spice_herb_id": "meadowsweet",
		"kettle_temp_dc": 760, "abbey_id": 0,
	})
	var r_assay := sim.submit_command(0, &"apiary_assay_honey_purity", {
		"apiary_id": heather_id, "honey_batch_id": int(r_harv["harvest_id"]), "adulterant_kind": "none", "royal_forest_poached": false,
	})

	var patent_iid := int(r_harv["patent_ledger_item_id"])
	var mead_iid := int(r_mead["ledger_item_id"])
	var comb_iid := int(r_assay["ledger_item_id"])

	var m_pat: ItemModel = ledger.get_item(0, patent_iid)
	var m_mead: ItemModel = ledger.get_item(0, mead_iid)
	var m_comb: ItemModel = ledger.get_item(0, comb_iid)

	var all_ok := m_pat != null and m_pat.promoted and m_mead != null and m_mead.promoted \
		and m_comb != null and m_comb.promoted \
		and patent_iid > 9007199254740992 and mead_iid > 9007199254740992 and comb_iid > 9007199254740992
	_check(all_ok,
		"G5.1: All 3 promoted $i64 ItemLedger apiary treasures minted (Bee-Master Patent, Aged Royal Metheglin Cask, Virgin Heather Comb Tribute)",
		"patent=%s mead=%s comb=%s" % [
			RealmRng.to_hex64(patent_iid).substr(0, 12),
			RealmRng.to_hex64(mead_iid).substr(0, 12),
			RealmRng.to_hex64(comb_iid).substr(0, 12)])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["royal_treasury_cp"]) > 0,
		"G5.2: Exact fixed-point copper-pence conservation across extraction, metheglin brewing & purity assay (0 cp drift)",
		"treasury=%d cp vendor=%d cp gross=%d cp drift=%d cp" % [
			int(acct["royal_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g5_treasures", RealmRng.to_hex64(patent_iid), RealmRng.to_hex64(mead_iid), RealmRng.to_hex64(comb_iid), sim.state_hash()])


# ===================================================================== Gate G6: Strict 2P Co-op GameSession / PlayerSlots / CommandBus Isolation

func _gate_g6_2p_coop_gamesession_playerslots_isolation() -> void:
	print("\n[Gate G6] Strict 2P Co-op GameSession / PlayerSlots / CommandBus Isolation (Slot 0 Royal Apiarist vs Slot 1 Adulterer — 0 Leakage)")
	var session := GameSession.new(WORLD_SEED + 59, "world-royal-apiaries-2p", true)
	var cw := session.create_world(137, "old_empire", {"world.size": "small", "sim.dynamism": "high"})
	if bool(cw["ok"]):
		session.chronicle.call(&"run_years", 3)

	var p0_id := 94401
	var p1_id := 94402
	session.slots.join(p0_id, 0, 0)
	session.slots.join(p1_id, 0, 1)
	session.notice_feed.register_slot(0)
	session.notice_feed.register_slot(1)

	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 119, 8640)
	ledger.join_player(0, p0_id, "Royal Bee-Master Alaric", "Honeybrook", "imperial", 6000)
	ledger.join_player(1, p1_id, "Poacher & Scorcher Hugh", "Honeybrook", "hearthfolk", 6000)

	var wsim := WeatherClimateSim.new(8459, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 50, 180, 235, 0, 500, 0)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8459)
	tsim.notice_feed = session.notice_feed
	tsim.ensure_slot(0, 6000, 10)
	tsim.ensure_slot(1, 6000, 10)

	var sim := RoyalApiarySim.new(WORLD_SEED + 59, 8640, 119)
	sim.attach_subsystems(session.notice_feed, ledger, wsim, null, null, null, null, tsim, session.slots)
	sim.bind_chronicle(session.chronicle)
	var aid := sim.list_apiary_ids()[0]
	sim.join_slot(0, p0_id, "Royal Bee-Master Alaric", 6000, "imperial")
	sim.join_slot(1, p1_id, "Poacher & Scorcher Hugh", 6000, "hearthfolk")
	session.bus.sim_sink = Callable(sim, "execute_command")

	# Dispatch via live GameSession.bus (CommandBus) with strict per-slot client_seq!
	var s0_seq := 0
	var s1_seq := 0
	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 10,
	}, 0, s0_seq))
	s1_seq += 1
	session.bus.submit(GameCommand.make(p1_id, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 4650, "smoker_mode": "hot_coals", "comb_frames": 6,
	}, 1, s1_seq))
	var flushed_a := session.bus.flush()
	var h0_id := int((sim.last_command_results_by_slot[0] as Dictionary).get("harvest_id", 0))

	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"apiary_brew_metheglin", {
		"apiary_id": aid, "honey_batch_id": h0_id, "spice_herb_id": "rosemary", "kettle_temp_dc": 760, "abbey_id": 0,
	}, 0, s0_seq))
	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"apiary_tang_fleeing_swarm", {
		"apiary_id": aid, "basin_tanged": true, "continuous_sight": true, "neighbor_estate_name": "Abbey Croft",
	}, 0, s0_seq))
	s1_seq += 1
	session.bus.submit(GameCommand.make(p1_id, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 6,
	}, 1, s1_seq))
	var flushed_b := session.bus.flush()
	var h1_id := int((sim.last_command_results_by_slot[1] as Dictionary).get("harvest_id", 0))

	s0_seq += 1
	session.bus.submit(GameCommand.make(p0_id, &"apiary_assay_honey_purity", {
		"apiary_id": aid, "honey_batch_id": h0_id, "adulterant_kind": "none", "royal_forest_poached": false,
	}, 0, s0_seq))
	s1_seq += 1
	session.bus.submit(GameCommand.make(p1_id, &"apiary_assay_honey_purity", {
		"apiary_id": aid, "honey_batch_id": h1_id, "adulterant_kind": "wheat_flour", "royal_forest_poached": false,
	}, 1, s1_seq))
	var flushed_c := session.bus.flush()

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var iso_ok := (flushed_a + flushed_b + flushed_c) == 7 \
		and int(st0["calmed_harvests"]) == 1 and int(st0["skep_fires_lost"]) == 0 \
		and int(st0["metheglin_casks_brewed"]) == 1 and int(st0["swarms_reclaimed_tanging"]) == 1 \
		and int(st0["pure_assays_certified"]) == 1 and int(st0["fraud_or_poaching_convictions"]) == 0 \
		and int(st0["fines_paid_cp"]) == 0 and (st0["promoted_ledger_ids"] as Array).size() == 3 \
		and int(st1["skep_fires_lost"]) == 1 and int(st1["fraud_or_poaching_convictions"]) == 1 \
		and int(st1["fines_paid_cp"]) == 280 and int(st1["metheglin_casks_brewed"]) == 0
	_check(iso_ok,
		"G6.1: Live GameSession/PlayerSlots/CommandBus 2P isolation verified (0 cross-slot leakage!)",
		"flushed=%d S0(items=%d fines=%d fires=%d) vs S1(fires=%d conv=%d fines=%d cp)" % [
			flushed_a + flushed_b + flushed_c,
			(st0["promoted_ledger_ids"] as Array).size(), int(st0["fines_paid_cp"]), int(st0["skep_fires_lost"]),
			int(st1["skep_fires_lost"]), int(st1["fraud_or_poaching_convictions"]), int(st1["fines_paid_cp"])])

	# Cross-slot honey theft rejected & TrialSim strictly isolated to Slot 1!
	var steal := sim.submit_command(1, &"apiary_brew_metheglin", {
		"apiary_id": aid, "honey_batch_id": h0_id, "spice_herb_id": "rosemary", "kettle_temp_dc": 760, "abbey_id": 0,
	})
	var ts0 := tsim.get_slot_status(0)
	var ts1 := tsim.get_slot_status(1)
	_check((not bool(steal["ok"])) and String(steal["error"]) == "honey_batch_not_owned_by_slot" \
			and int(ts0["completed_trials"]) == 0 and int(ts0["reputation"]) == 10 \
			and int(ts1["completed_trials"]) == 1 and int(ts1["reputation"]) < 10,
		"G6.2: Cross-slot honey theft blocked & TrialSim convictions strictly isolated to Slot 1",
		"steal_err=%s S0_trials=%d S1_trials=%d" % [String(steal["error"]), int(ts0["completed_trials"]), int(ts1["completed_trials"])])

	var acct2 := sim.verify_accounting_balance()
	_check(bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G6.3: 2P copper-pence conservation holds across both slots, Royal Treasury & 280 cp fines (0 cp drift)",
		"treasury=%d cp drift=%d cp" % [int(acct2["royal_treasury_cp"]), int(acct2["drift_cp"])])

	_digest_parts.append(["g6_2p", sim.state_hash(), int(st0["coin_cp"]), int(st1["coin_cp"])])


# ===================================================================== Gate G7: Lossless $i64 Persistence, Format-3 .rlmsav & Static Hygiene

func _gate_g7_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G7] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(137)
	var ledger := ItemLedger.new(null, WORLD_SEED + 73, 120, 10080)
	ledger.join_player(0, 94501, "Royal Bee-Master Alaric", "Honeybrook", "imperial", 6000)

	var wsim := WeatherClimateSim.new(8473, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 50, 180, 235, 0, 500, 0)

	var sim := RoyalApiarySim.new(WORLD_SEED + 73, 10080, 120)
	sim.attach_subsystems(null, ledger, wsim)
	sim.bind_chronicle(ch)
	var aid := sim.list_apiary_ids()[0]
	sim.join_slot(0, 94501, "Royal Bee-Master Alaric", 6000, "imperial")

	var rh := sim.submit_command(0, &"apiary_tend_or_smoke_skep", {
		"apiary_id": aid, "smoker_temp_dc": 1450, "smoker_mode": "gentle_herb", "comb_frames": 10,
	})
	var rm := sim.submit_command(0, &"apiary_brew_metheglin", {
		"apiary_id": aid, "honey_batch_id": int(rh["harvest_id"]), "spice_herb_id": "clove_spice",
		"kettle_temp_dc": 760, "abbey_id": 0,
	})
	var ra := sim.submit_command(0, &"apiary_assay_honey_purity", {
		"apiary_id": aid, "honey_batch_id": int(rh["harvest_id"]), "adulterant_kind": "none", "royal_forest_poached": false,
	})
	sim.submit_command(0, &"apiary_tang_fleeing_swarm", {
		"apiary_id": aid, "basin_tanged": true, "continuous_sight": true, "neighbor_estate_name": "Clover Manor",
	})

	var patent_iid := int(rh["patent_ledger_item_id"])
	var mead_iid := int(rm["ledger_item_id"])
	var comb_iid := int(ra["ledger_item_id"])
	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON round-trip via export_state_dict() / import_state_dict()
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := RoyalApiarySim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 73 \
			and sim_json.mead_batches.has(int(rm["mead_batch_id"])) and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G7.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "royal_apiaries_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_royal_apiaries_test.rlmsav")
	if tmp_path == "realmgdx_royal_apiaries_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://royal_apiaries_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 73, 120, 10080)
	var unp := RoyalApiarySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: RoyalApiarySim = unp.get("sim", null)
	var p_rt: ItemModel = restored_ledger.get_item(0, patent_iid)
	var m_rt: ItemModel = restored_ledger.get_item(0, mead_iid)
	var c_rt: ItemModel = restored_ledger.get_item(0, comb_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := RoyalApiarySim.unpack_format3_envelope(bad_magic)
	var r_bc := RoyalApiarySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and p_rt != null and p_rt.item_id == patent_iid and p_rt.promoted \
		and m_rt != null and m_rt.item_id == mead_iid and m_rt.promoted \
		and c_rt != null and c_rt.item_id == comb_iid and c_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G7.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/livelihoods/apiaries/**!
	var files := _list_gd_files("res://livelihoods/apiaries")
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
		"G7.3 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g7_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(patent_iid),
		RealmRng.to_hex64(mead_iid),
		RealmRng.to_hex64(comb_iid),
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
