extends SceneTree
## Integrated Headless 28-Gate Verification Suite for Medieval Wax Chandlers,
## Castile Soapboilers, Rose-Water Perfumers & Bleached Beeswax Church Tapers
## natively inside `game/crafting/chandlers/`.
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://crafting/chandlers/tests/test_chandlers_perfumery_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9696969696969696  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL WAX CHANDLERS, CASTILE SOAPBOILERS & ROSE-WATER PERFUMERS GATE SUITE ===")

	ChandlersPerfumerySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_bleaching_church_tapers_and_tallow_fraud()
	_gate_g3_mattersim_castile_soap_plague_sanitation_and_alembic_perfumery()
	_gate_g4_promoted_ledger_items_guild_hallmark_and_accounting()
	_gate_g5_2p_coop_isolation()
	_gate_g6_format3_save_roundtrip_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== CHANDLERS, SOAPBOILERS & PERFUMERS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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


# ===================================================================== Gate G1: 5 CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] 5 Slot-Scoped Chandlers CommandOps & 4 Chandlery/Soap/Perfumery Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in ChandlersPerfumerySim.CHANDLERS_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"chandlers_boil_castile_soap", {"workshop_id": 1})
	_check(cmds_ok and ChandlersPerfumerySim.CHANDLERS_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped Chandlers CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [ChandlersPerfumerySim.CHANDLERS_COMMANDS.size(), bad_args])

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

	for i in ChandlersPerfumeryVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = ChandlersPerfumeryVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := ChandlersPerfumeryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], ChandlersPerfumeryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := ChandlersPerfumeryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := ChandlersPerfumeryVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8300 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], ChandlersPerfumeryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := ChandlersPerfumeryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], ChandlersPerfumeryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := ChandlersPerfumeryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 chandlery/perfumery builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying velvet cloth violation MUST be caught!
	var nc_p := ChandlersPerfumeryVoxelBuilder.plan_for({"assembly_id": &"rosewater_perfumers_alembic_atelier", "seed": 8399})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], ChandlersPerfumeryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := ChandlersPerfumeryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var copper_id: int = pal.groups[&"copper_gleam"][0]
	var velvet_id: int = pal.groups[&"perfume_velvet"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 28, nc_o.y + 66, nc_o.z + 90, copper_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 32, copper_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[velvet_id] as Array)[1] = 0.35
	var cloth_neg := ChandlersPerfumeryVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying perfume_velvet cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, Sunlit Bleaching, Abbey/Cathedral Contracts & Tallow Fraud

func _gate_g2_chronicle_bleaching_church_tapers_and_tallow_fraud() -> void:
	print("\n[Gate G2] Live Chronicle Hubs, WeatherClimateSim Sun-Bleaching, Abbey/Cathedral Pure Tapers vs Tallow Fraud (TrialSim + NoticeFeed)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 116, 2880)
	ledger.join_player(0, 91001, "Master Chandler Clarisse", "Lucca", "imperial", 5000)
	ledger.join_player(1, 91002, "Tallow-Cutter Gervase", "Lucca", "hearthfolk", 4000)

	var wsim := WeatherClimateSim.new(8311, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 60, 180, 275, 0, 500, 0)

	var abbey := MonasticAbbeySim.new(WORLD_SEED, 2880, 116)
	abbey.sync_from_chronicle(ch)
	var abbey_id := abbey.list_abbey_ids()[0]
	var abbey_piety_before := int(abbey.get_abbey(abbey_id)["piety_bp"])

	var cath := CathedralMegaprojectSim.new(WORLD_SEED, 2880, 116)
	cath.sync_from_chronicle(ch)
	var cath_id := cath.list_cathedral_ids()[0]
	var cath_prestige_before := int(cath.get_cathedral(cath_id)["craftwork_prestige_bp"])

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8319)
	tsim.notice_feed = nf

	var sim := ChandlersPerfumerySim.new(WORLD_SEED, 2880, 116)
	sim.attach_subsystems(nf, ledger, wsim, abbey, cath, null, null, tsim, null)
	var bres := sim.bind_chronicle(ch)
	var wids := sim.list_workshop_ids()
	var wid := wids[0]

	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false

	_check(bool(bres["ok"]) and wids.size() >= 3 and int(bres["cathedral_monopoly_count"]) >= 1 \
			and int(bres["olive_apothecary_hub_count"]) >= 1 and all_rot,
		"G2.1: Live Chronicle bound across guild towns, cathedral taper monopolies & coastal olive-oil hubs with 100% RoT arms",
		"workshops=%d monopolies=%d olive_hubs=%d realms=%d" % [
			wids.size(), int(bres["cathedral_monopoly_count"]), int(bres["olive_apothecary_hub_count"]), sim.chronicle_realms.size()])

	sim.join_slot(0, 91001, "Master Chandler Clarisse", 5000, "imperial")
	sim.join_slot(1, 91002, "Tallow-Cutter Gervase", 4000, "hearthfolk")

	# WeatherClimateSim sunlit bleaching (clear Summer sun = +65% boost!) vs rainy overcast slowdown!
	var b_sun := sim.submit_command(0, &"chandlers_bleach_beeswax", {
		"workshop_id": wid, "raw_wax_lbs": 30, "bleach_days": 3,
	})
	wsim.set_weather_override("rain", "Autumn", 13, 180, 200, 110, 6800, 120, 0)
	var b_rain := sim.submit_command(1, &"chandlers_bleach_beeswax", {
		"workshop_id": wid, "raw_wax_lbs": 20, "bleach_days": 3,
	})
	var rej_unbleached := sim.submit_command(1, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(b_rain["wax_batch_id"]), "taper_count": 20,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": cath_id,
	})
	_check(bool(b_sun["ok"]) and int(b_sun["sun_bleach_mult_bp"]) >= 15500 and bool(b_sun["altar_grade"]) \
			and bool(b_rain["ok"]) and int(b_rain["sun_bleach_mult_bp"]) < 10000 and (not bool(b_rain["altar_grade"])) \
			and int(b_sun["whiteness_bp"]) > int(b_rain["whiteness_bp"]) \
			and (not bool(rej_unbleached["ok"])) and String(rej_unbleached["error"]) == "beeswax_not_sun_bleached",
		"G2.2: WeatherClimateSim clear sun speeds beeswax bleaching to altar-grade (>=8500 bp) vs rain slowdown rejecting unbleached wax",
		"sun=%d bp (%d mult) vs rain=%d bp (%d mult)" % [
			int(b_sun["whiteness_bp"]), int(b_sun["sun_bleach_mult_bp"]),
			int(b_rain["whiteness_bp"]), int(b_rain["sun_bleach_mult_bp"])])

	# Restore sunny weather & fulfill live MonasticAbbeySim pure beeswax contract (0 soot, 0 cp drift!)
	wsim.set_weather_override("clear", "Summer", 13, 60, 180, 275, 0, 500, 0)
	var c_abbey := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(b_sun["wax_batch_id"]), "taper_count": 32,
		"tallow_pct_bp": 0, "patron_kind": "abbey", "patron_id": abbey_id,
	})
	var abbey_piety_after := int(abbey.get_abbey(abbey_id)["piety_bp"])
	_check(bool(c_abbey["ok"]) and int(c_abbey["soot_bp"]) == 0 and bool(c_abbey["patron_bridge_verified"]) \
			and abbey_piety_after == abbey_piety_before + 350 and bool(c_abbey["item_promoted"]),
		"G2.3: Pure Sun-Bleached Beeswax Altar Tapers fulfill live MonasticAbbeySim contract (0 soot, +350 abbey piety, promoted $i64)",
		"net=+%d cp piety=%d->%d" % [int(c_abbey["net_payout_cp"]), abbey_piety_before, abbey_piety_after])

	# Fulfill live CathedralMegaprojectSim pure beeswax contract (0 soot, 0 cp drift!)
	var c_cath := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(b_sun["wax_batch_id"]), "taper_count": 40,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": cath_id,
	})
	var cath_prestige_after := int(cath.get_cathedral(cath_id)["craftwork_prestige_bp"])
	_check(bool(c_cath["ok"]) and int(c_cath["soot_bp"]) == 0 and bool(c_cath["patron_bridge_verified"]) \
			and cath_prestige_after == cath_prestige_before + 450 and int(c_cath["net_payout_cp"]) > 0,
		"G2.4: Pure Sun-Bleached Beeswax Altar Tapers fulfill live CathedralMegaprojectSim contract (0 soot, +450 craftwork prestige)",
		"net=+%d cp craftwork=%d->%d" % [int(c_cath["net_payout_cp"]), cath_prestige_before, cath_prestige_after])

	# Negative Control: Cutting altar wax with cheap mutton tallow (`tallow_pct_bp = 2500`) -> `tallow_adulteration_caught` + TrialSim + NoticeFeed!
	var b_s1_sun := sim.submit_command(1, &"chandlers_bleach_beeswax", {
		"workshop_id": wid, "raw_wax_lbs": 20, "bleach_days": 3,
	})
	var fraud := sim.submit_command(1, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(b_s1_sun["wax_batch_id"]), "taper_count": 30,
		"tallow_pct_bp": 2500, "patron_kind": "cathedral", "patron_id": cath_id,
	})
	var t_stat := tsim.get_slot_status(1)
	var nf_s1 := nf.get_toasts(1).size()
	var acct := sim.verify_accounting_balance()
	_check((not bool(fraud["ok"])) and String(fraud["error"]) == "tallow_adulteration_caught" \
			and int(fraud["soot_bp"]) > 0 and bool(fraud["fresco_blackened"]) \
			and int(fraud["tapers_confiscated"]) == 30 and int(fraud["fine_paid_cp"]) >= 240 \
			and int(t_stat["completed_trials"]) == 1 and int(t_stat["reputation"]) < 10 \
			and nf_s1 >= 1 and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.5 NegControl: Mutton-tallow altar taper fraud caught (tallow_adulteration_caught -> seized, TrialSim convicted, NoticeFeed scandal, 0 cp drift)",
		"soot=%d bp fine=%d cp trial=%s rep=%d toasts=%d" % [
			int(fraud["soot_bp"]), int(fraud["fine_paid_cp"]), String(fraud["trial_verdict"]), int(t_stat["reputation"]), nf_s1])

	_digest_parts.append(["g2_tapers", sim.state_hash(), int(fraud["soot_bp"]), String(fraud["trial_verdict"])])


# ===================================================================== Gate G3: Live MatterSim Castile Soap (+1200 bp Plague Hygiene) & Copper Alembic Rose-Water

func _gate_g3_mattersim_castile_soap_plague_sanitation_and_alembic_perfumery() -> void:
	print("\n[Gate G3] Live C++ MatterSim Castile Soapboiling (96°C -> +1200 bp PlagueMedicineSim Hygiene) & Copper Alembic Rose-Water (88°C, HerbalismSim)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 13, 116, 4320)
	ledger.join_player(0, 91101, "Master Perfumer Clarisse", "Lucca", "imperial", 6000)
	ledger.join_player(1, 91102, "Scorched-Vat Gervase", "Lucca", "hearthfolk", 5000)

	# Wire live PlagueMedicineSim + active crimson_plague outbreak to prove real +1200 bp sanitation uplift lowers R0!
	var psim := PlagueMedicineSim.new(WORLD_SEED + 13, 4320, 116)
	psim.attach_notice_feed(nf)
	var car := CaravanRouteSim.new(WORLD_SEED + 13, 4320)
	car.sync_from_chronicle(ch)
	psim.bind_trade_network(ch, car, null)
	psim.join_slot(0, 91101, "Master Perfumer Clarisse", 3000)
	var tid := psim.list_town_ids()[0]
	psim.assign_town_slot(tid, 0)
	psim.seed_outbreak(tid, "crimson_plague", 24)
	var san_before := int(psim.get_town(tid)["sanitation_bp"])
	var r0_before := int(psim.compute_town_epidemic_rates(tid)["r0_bp"])

	# Wire live HerbalismSim (`game/world/botany/herbalism_sim.gd`) and forage fresh meadow & bog aromatic flora!
	var hsim := HerbalismSim.new(WORLD_SEED + 13, 4320, 116)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 240)
	hsim.join_slot(0, 91101, "Master Perfumer Clarisse")
	var p_rose := hsim.spawn_patch("sunbloom", "temperate_meadow", 10, 12, 101)
	var p_lav := hsim.spawn_patch("marsh_nightshade", "fen", 18, 22, 102)
	hsim.forage_specimen(0, int(p_rose["patch_id"]), "root_sparing", ledger)
	hsim.forage_specimen(0, int(p_lav["patch_id"]), "root_sparing", ledger)

	var sim := ChandlersPerfumerySim.new(WORLD_SEED + 13, 4320, 116)
	sim.attach_subsystems(nf, ledger, null, null, null, psim, hsim, null, null)
	sim.bind_chronicle(ch)
	var wid := sim.list_workshop_ids()[0]
	sim.join_slot(0, 91101, "Master Perfumer Clarisse", 6000, "imperial")
	sim.join_slot(1, 91102, "Scorched-Vat Gervase", 5000, "hearthfolk")

	# 1. Live C++ MatterSim Castile Soapboiling (`96°C` safe) -> +1200 bp civic sanitation uplift & lower R0 in PlagueMedicineSim!
	var soap_ok := sim.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 8, "wood_ash_doses": 8,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": tid,
	})
	var san_after := int(psim.get_town(tid)["sanitation_bp"])
	var r0_after := int(psim.compute_town_epidemic_rates(tid)["r0_bp"])
	_check(bool(soap_ok["ok"]) and int(soap_ok["peak_temp_dc"]) >= 920 and int(soap_ok["peak_temp_dc"]) <= 1015 \
			and bool(soap_ok["plague_bridge_verified"]) and (san_after - san_before) == 1200 \
			and r0_after < r0_before and bool(soap_ok["item_promoted"]),
		"G3.1: Live MatterSim Castile Soapboiling (96°C) lifts PlagueMedicineSim sanitation +1200 bp & cuts epidemic R0",
		"peak=%d.%dC san=%d->%d bp (+%d) R0=%d->%d bp loaves=%d" % [
			int(soap_ok["peak_temp_dc"]) / 10, int(soap_ok["peak_temp_dc"]) % 10,
			san_before, san_after, san_after - san_before, r0_before, r0_after, int(soap_ok["loaves_cured"])])

	# 2. Negative Control: Cold lye (`48°C` < 60°C) -> `saponification_too_cold`!
	var soap_cold := sim.submit_command(1, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 6, "wood_ash_doses": 6,
		"target_temp_dc": 480, "cauldron_mode": "cold_steep", "town_id": tid,
	})
	_check((not bool(soap_cold["ok"])) and String(soap_cold["error"]) == "saponification_too_cold" \
			and int(soap_cold["peak_temp_dc"]) < 600 and int(psim.get_town(tid)["sanitation_bp"]) == san_after,
		"G3.2 NegControl: Cold lye (< 60°C) rejected as saponification_too_cold (0 sanitation uplift)",
		"peak=%d.%dC err=%s" % [int(soap_cold["peak_temp_dc"]) / 10, int(soap_cold["peak_temp_dc"]) % 10, String(soap_cold["error"])])

	# 3. Negative Control: Overheated dry soap cauldron (`265°C` >= 240°C, `dry_unattended`) -> `kettle_boilover_scorched`!
	var soap_scorch := sim.submit_command(1, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 6, "wood_ash_doses": 6,
		"target_temp_dc": 2650, "cauldron_mode": "dry_unattended", "town_id": tid,
	})
	_check((not bool(soap_scorch["ok"])) and String(soap_scorch["error"]) == "kettle_boilover_scorched" \
			and int(soap_scorch["peak_temp_dc"]) >= 2400 and int(soap_scorch["scorch_cells"]) > 0,
		"G3.3 NegControl: Dry scorched cauldron (>= 240°C) triggers live MatterSim kettle_boilover_scorched",
		"peak=%d.%dC scorch_cells=%d err=%s" % [
			int(soap_scorch["peak_temp_dc"]) / 10, int(soap_scorch["peak_temp_dc"]) % 10,
			int(soap_scorch["scorch_cells"]), String(soap_scorch["error"])])

	# 4. Live HerbalismSim import + Live C++ MatterSim Copper Alembic Rose-Water (`88°C`) & Lavender (`91°C`) Distillation!
	var imp_bot := sim.import_botanicals_from_herbalism(0, hsim)
	var dist_rose := sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})
	var dist_lav := sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "provence_lavender", "target_temp_dc": 910, "condenser_cool": true,
	})
	_check(bool(imp_bot["ok"]) and int(imp_bot["imported_total"]) >= 2 \
			and bool(dist_rose["ok"]) and bool(dist_rose["from_herbalism_sim"]) \
			and int(dist_rose["peak_temp_dc"]) >= 820 and int(dist_rose["peak_temp_dc"]) <= 980 \
			and int(dist_rose["vapor_cells"]) > 0 and int(dist_rose["condensate_cells"]) > 0 \
			and bool(dist_rose["item_promoted"]) and bool(dist_lav["ok"]) and bool(dist_lav["from_herbalism_sim"]),
		"G3.4: Live HerbalismSim + MatterSim Copper Alembic Rose-Water (88°C) & Lavender (91°C) steam condensation mints $i64 Crystal Flacons",
		"imported=%d rose=%d.%dC(vap=%d,cond=%d) lav=%d.%dC" % [
			int(imp_bot["imported_total"]),
			int(dist_rose["peak_temp_dc"]) / 10, int(dist_rose["peak_temp_dc"]) % 10,
			int(dist_rose["vapor_cells"]), int(dist_rose["condensate_cells"]),
			int(dist_lav["peak_temp_dc"]) / 10, int(dist_lav["peak_temp_dc"]) % 10])

	# 5. Negative Control: Overheated dry copper alembic (`260°C`) -> `kettle_boilover_scorched` + uncooled condenser rejected!
	var dist_scorch := sim.submit_command(1, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 2600, "condenser_cool": true,
	})
	var dist_hot_cond := sim.submit_command(1, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": false,
	})
	_check((not bool(dist_scorch["ok"])) and String(dist_scorch["error"]) == "kettle_boilover_scorched" \
			and (not bool(dist_hot_cond["ok"])) and String(dist_hot_cond["error"]) == "condenser_not_cooled",
		"G3.5 NegControl: Overheated alembic (>= 240°C) triggers kettle_boilover_scorched & uncooled condenser rejected",
		"scorch_err=%s uncooled_err=%s" % [String(dist_scorch["error"]), String(dist_hot_cond["error"])])

	_digest_parts.append([
		"g3_matter",
		int(soap_ok["peak_temp_dc"]),
		san_after - san_before,
		r0_before - r0_after,
		int(dist_rose["peak_temp_dc"]),
		int(dist_rose["condensate_cells"]),
		sim.state_hash(),
	])


# ===================================================================== Gate G4: Promoted $i64 ItemLedger Masterworks & CraftGuildSim Hallmarks

func _gate_g4_promoted_ledger_items_guild_hallmark_and_accounting() -> void:
	print("\n[Gate G4] Promoted $i64 ItemLedger Paschal Taper, Castile Soap & Crystal Rose-Water Flacon + CraftGuildSim Masterwork Hallmark (0 cp drift)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 29, 116, 4320)
	ledger.join_player(0, 91201, "Master Chandler Clarisse", "Lucca", "imperial", 6000)

	var wsim := WeatherClimateSim.new(8329, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 55, 180, 270, 0, 500, 0)

	var gsim := CraftGuildSim.new(WORLD_SEED + 29, 4320, 116)
	gsim.attach_notice_feed(nf)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 91201, "Master Chandler Clarisse", 2000, "imperial")
	var apoth_gid := gsim.get_guild_id_by_slug("apothecaries")
	gsim.submit_command(0, &"guild_enroll_apprentice", {"guild_id": apoth_gid}, ledger)
	for ti in range(3):
		gsim.submit_command(0, &"guild_complete_task", {
			"guild_id": apoth_gid, "task_id": String((gsim.get_guild(apoth_gid)["tasks"] as Array)[ti]),
		}, ledger)

	var sim := ChandlersPerfumerySim.new(WORLD_SEED + 29, 4320, 116)
	sim.attach_subsystems(nf, ledger, wsim, null, null, null, null, null, gsim)
	sim.bind_chronicle(ch)
	var wid := sim.list_workshop_ids()[0]
	sim.join_slot(0, 91201, "Master Chandler Clarisse", 6000, "imperial")

	var wb := sim.submit_command(0, &"chandlers_bleach_beeswax", {"workshop_id": wid, "raw_wax_lbs": 24, "bleach_days": 3})
	var r_taper := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(wb["wax_batch_id"]), "taper_count": 30,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": 0,
	})
	var r_soap := sim.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 6, "wood_ash_doses": 6,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": 0,
	})
	var r_rose := sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	var taper_iid := int(r_taper["ledger_item_id"])
	var soap_iid := int(r_soap["ledger_item_id"])
	var rose_iid := int(r_rose["ledger_item_id"])

	var m_taper: ItemModel = ledger.get_item(0, taper_iid)
	var m_soap: ItemModel = ledger.get_item(0, soap_iid)
	var m_rose: ItemModel = ledger.get_item(0, rose_iid)
	var items_ok := m_taper != null and m_taper.promoted and m_soap != null and m_soap.promoted \
		and m_rose != null and m_rose.promoted \
		and taper_iid > 9007199254740992 and soap_iid > 9007199254740992 and rose_iid > 9007199254740992
	_check(items_ok,
		"G4.1: All 3 promoted $i64 ItemLedger masterworks minted (Paschal Taper, Castile Soap Loaf, Gilded Crystal Rose-Water Flacon)",
		"taper=%s soap=%s flacon=%s" % [
			RealmRng.to_hex64(taper_iid).substr(0, 12),
			RealmRng.to_hex64(soap_iid).substr(0, 12),
			RealmRng.to_hex64(rose_iid).substr(0, 12)])

	var hm_rose := sim.submit_command(0, &"chandlers_submit_guild_hallmark", {
		"workshop_id": wid, "item_id": rose_iid, "guild_id": apoth_gid,
	})
	var hm_taper := sim.submit_command(0, &"chandlers_submit_guild_hallmark", {
		"workshop_id": wid, "item_id": taper_iid, "guild_id": apoth_gid,
	})
	_check(bool(hm_rose["ok"]) and String(hm_rose["hallmark_stamp"]).begins_with("HM-") \
			and bool(hm_taper["ok"]) and String(hm_taper["hallmark_stamp"]).begins_with("HM-") \
			and int(hm_rose["trial_score_bp"]) >= 9000,
		"G4.2: CraftGuildSim (Apothecaries Guild) awards official Masterwork Hallmarks to Rose-Water Flacon & Paschal Taper",
		"flacon=%s (%d.%02d%%) taper=%s" % [
			String(hm_rose["hallmark_stamp"]), int(hm_rose["trial_score_bp"]) / 100, int(hm_rose["trial_score_bp"]) % 100,
			String(hm_taper["hallmark_stamp"])])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["guild_treasury_cp"]) > 0,
		"G4.3: Exact fixed-point copper-pence conservation across bleaching, dipping, soapboiling, perfumery & guild hallmarks (0 cp drift)",
		"treasury=%d cp vendor=%d cp gross=%d cp drift=%d cp" % [
			int(acct["guild_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])])

	_digest_parts.append(["g4_hallmark", String(hm_rose["hallmark_stamp"]), String(hm_taper["hallmark_stamp"]), sim.state_hash()])


# ===================================================================== Gate G5: Strict 2P Co-op Isolation

func _gate_g5_2p_coop_isolation() -> void:
	print("\n[Gate G5] Strict 2P Co-op Isolation (Slot 0 Master Chandler & Perfumer vs Slot 1 Tallow-Cutting Adulterer — ZERO Bleed)")
	var ch := _make_live_chronicle(131)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 47, 117, 5760)
	ledger.join_player(0, 91301, "Master Chandler Clarisse", "Lucca", "imperial", 6000)
	ledger.join_player(1, 91302, "Tallow-Cutter Gervase", "Lucca", "hearthfolk", 6000)

	var wsim := WeatherClimateSim.new(8347, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 50, 180, 275, 0, 500, 0)

	var cath := CathedralMegaprojectSim.new(WORLD_SEED + 47, 5760, 117)
	cath.sync_from_chronicle(ch)
	var cid := cath.list_cathedral_ids()[0]

	var psim := PlagueMedicineSim.new(WORLD_SEED + 47, 5760, 117)
	var car := CaravanRouteSim.new(WORLD_SEED + 47, 5760)
	car.sync_from_chronicle(ch)
	psim.bind_trade_network(ch, car, null)
	psim.join_slot(0, 91301, "Master Chandler Clarisse", 3000)
	var tid := psim.list_town_ids()[0]
	psim.assign_town_slot(tid, 0)
	psim.seed_outbreak(tid, "crimson_plague", 20)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8347)
	tsim.notice_feed = nf
	tsim.ensure_slot(0, 6000, 10)
	tsim.ensure_slot(1, 6000, 10)

	var sim := ChandlersPerfumerySim.new(WORLD_SEED + 47, 5760, 117)
	sim.attach_subsystems(nf, ledger, wsim, null, cath, psim, null, tsim, null)
	sim.bind_chronicle(ch)
	var wid := sim.list_workshop_ids()[0]
	sim.join_slot(0, 91301, "Master Chandler Clarisse", 6000, "imperial")
	sim.join_slot(1, 91302, "Tallow-Cutter Gervase", 6000, "hearthfolk")

	# Slot 0: Clean masterwork workflow (sun-bleached Cathedral tapers, 96°C Castile soap, 88°C Rose-Water Flacon!)
	var w0 := sim.submit_command(0, &"chandlers_bleach_beeswax", {"workshop_id": wid, "raw_wax_lbs": 24, "bleach_days": 3})
	var c0 := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(w0["wax_batch_id"]), "taper_count": 32,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": cid,
	})
	var s0 := sim.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 8, "wood_ash_doses": 8,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": tid,
	})
	var p0 := sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	# Slot 1: Dry kettle scorch + mutton-tallow altar taper fraud!
	var w1 := sim.submit_command(1, &"chandlers_bleach_beeswax", {"workshop_id": wid, "raw_wax_lbs": 20, "bleach_days": 3})
	var sc1 := sim.submit_command(1, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 5, "wood_ash_doses": 5,
		"target_temp_dc": 2700, "cauldron_mode": "dry_unattended", "town_id": tid,
	})
	var fr1 := sim.submit_command(1, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(w1["wax_batch_id"]), "taper_count": 28,
		"tallow_pct_bp": 3000, "patron_kind": "cathedral", "patron_id": cid,
	})

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var iso_ok := bool(c0["ok"]) and bool(s0["ok"]) and bool(p0["ok"]) \
		and (not bool(sc1["ok"])) and String(sc1["error"]) == "kettle_boilover_scorched" \
		and (not bool(fr1["ok"])) and String(fr1["error"]) == "tallow_adulteration_caught" \
		and int(st0["tallow_frauds_caught"]) == 0 and int(st0["fines_paid_cp"]) == 0 \
		and int(st0["kettle_scorches"]) == 0 and int(st0["tapers_confiscated"]) == 0 \
		and int(st0["pure_contracts_fulfilled"]) == 1 and int(st0["soap_batches_cured"]) == 1 \
		and int(st0["perfumes_distilled"]) == 1 and int(st0["promoted_ledger_ids"].size()) == 3 \
		and int(st1["tallow_frauds_caught"]) == 1 and int(st1["fines_paid_cp"]) > 0 \
		and int(st1["kettle_scorches"]) == 1 and int(st1["tapers_confiscated"]) == 28 \
		and int(st1["promoted_ledger_ids"].size()) == 0
	_check(iso_ok,
		"G5.1: 2P Co-op isolation verified — Slot 0 earns 3 $i64 masterworks with 0 fines/scorches/soot while Slot 1 suffers scorch + fraud seizure",
		"S0(contracts=%d fines=%d scorches=%d items=%d) vs S1(frauds=%d fines=%d cp scorches=%d items=%d)" % [
			int(st0["pure_contracts_fulfilled"]), int(st0["fines_paid_cp"]), int(st0["kettle_scorches"]), (st0["promoted_ledger_ids"] as Array).size(),
			int(st1["tallow_frauds_caught"]), int(st1["fines_paid_cp"]), int(st1["kettle_scorches"]), (st1["promoted_ledger_ids"] as Array).size()])

	# Cross-slot wax ownership theft rejected + TrialSim spotless on Slot 0!
	var steal := sim.submit_command(1, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(w0["wax_batch_id"]), "taper_count": 8,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": cid,
	})
	var ts0 := tsim.get_slot_status(0)
	var ts1 := tsim.get_slot_status(1)
	_check((not bool(steal["ok"])) and String(steal["error"]) == "wax_batch_not_owned_by_slot" \
			and int(ts0["completed_trials"]) == 0 and int(ts0["reputation"]) == 10 \
			and int(ts1["completed_trials"]) == 1 and int(ts1["reputation"]) < 10,
		"G5.2: Cross-slot wax theft blocked & TrialSim judicial convictions strictly isolated to Slot 1",
		"steal_err=%s S0_trials=%d S1_trials=%d" % [String(steal["error"]), int(ts0["completed_trials"]), int(ts1["completed_trials"])])

	var acct2 := sim.verify_accounting_balance()
	_check(bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G5.3: 2P copper-pence conservation holds across both slots, Guild Treasury & fines (0 cp drift)",
		"treasury=%d cp drift=%d cp" % [int(acct2["guild_treasury_cp"]), int(acct2["drift_cp"])])

	_digest_parts.append(["g5_2p", sim.state_hash(), int(st0["coin_cp"]), int(st1["coin_cp"])])


# ===================================================================== Gate G6: Lossless $i64 Persistence, Format-3 .rlmsav & Static Hygiene

func _gate_g6_format3_save_roundtrip_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 export_state_dict()/import_state_dict(), Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(131)
	var ledger := ItemLedger.new(null, WORLD_SEED + 61, 118, 8640)
	ledger.join_player(0, 91401, "Master Chandler Clarisse", "Lucca", "imperial", 6000)

	var wsim := WeatherClimateSim.new(8361, "temperate_meadow", 720, true)
	wsim.set_weather_override("clear", "Summer", 13, 50, 180, 275, 0, 500, 0)

	var sim := ChandlersPerfumerySim.new(WORLD_SEED + 61, 8640, 118)
	sim.attach_subsystems(null, ledger, wsim)
	sim.bind_chronicle(ch)
	var wid := sim.list_workshop_ids()[0]
	sim.join_slot(0, 91401, "Master Chandler Clarisse", 6000, "imperial")

	var wb := sim.submit_command(0, &"chandlers_bleach_beeswax", {"workshop_id": wid, "raw_wax_lbs": 24, "bleach_days": 3})
	var rt := sim.submit_command(0, &"chandlers_dip_and_deliver_tapers", {
		"workshop_id": wid, "wax_batch_id": int(wb["wax_batch_id"]), "taper_count": 28,
		"tallow_pct_bp": 0, "patron_kind": "cathedral", "patron_id": 0,
	})
	var rs := sim.submit_command(0, &"chandlers_boil_castile_soap", {
		"workshop_id": wid, "olive_oil_doses": 6, "wood_ash_doses": 6,
		"target_temp_dc": 960, "cauldron_mode": "simmer_stirred", "town_id": 0,
	})
	var rp := sim.submit_command(0, &"chandlers_distill_perfume", {
		"workshop_id": wid, "botanical_id": "damask_rose", "target_temp_dc": 880, "condenser_cool": true,
	})

	var taper_iid := int(rt["ledger_item_id"])
	var soap_iid := int(rs["ledger_item_id"])
	var rose_iid := int(rp["ledger_item_id"])
	var contract_id := int(rt["contract_id"])
	var orig_hash := sim.state_hash()

	# 1. Lossless $i64 JSON round-trip via export_state_dict() / import_state_dict()
	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := ChandlersPerfumerySim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 61 \
			and sim_json.taper_contracts.has(contract_id) and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.1: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# 2. SaveGame Format-3 .rlmsav binary envelope (ECON + LDGR) + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope(ledger, "chandlers_perfumery_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_chandlers_perfumery_test.rlmsav")
	if tmp_path == "realmgdx_chandlers_perfumery_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://chandlers_perfumery_test.rlmsav")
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

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 61, 118, 8640)
	var unp := ChandlersPerfumerySim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: ChandlersPerfumerySim = unp.get("sim", null)
	var t_rt: ItemModel = restored_ledger.get_item(0, taper_iid)
	var s_rt: ItemModel = restored_ledger.get_item(0, soap_iid)
	var p_rt: ItemModel = restored_ledger.get_item(0, rose_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := ChandlersPerfumerySim.unpack_format3_envelope(bad_magic)
	var r_bc := ChandlersPerfumerySim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and t_rt != null and t_rt.item_id == taper_iid and t_rt.promoted \
		and s_rt != null and s_rt.item_id == soap_iid and s_rt.promoted \
		and p_rt != null and p_rt.item_id == rose_iid and p_rt.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.2: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# 3. Static Hygiene Scan across ALL scripts under game/crafting/chandlers/**!
	var files := _list_gd_files("res://crafting/chandlers")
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
		RealmRng.to_hex64(taper_iid),
		RealmRng.to_hex64(soap_iid),
		RealmRng.to_hex64(rose_iid),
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
