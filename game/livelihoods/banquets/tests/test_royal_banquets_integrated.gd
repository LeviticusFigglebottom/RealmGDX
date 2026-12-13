extends SceneTree
## Integrated Headless 31-Gate Verification Suite for Medieval Royal Banquets,
## Great-Hall Sugar Subtleties, Exotic Spicery Guilds, Cupbearer Poison-Tasting &
## Diplomatic Peace Feasts natively inside `game/livelihoods/banquets/`.
##
## Run TWICE for 100% bit-identical SHA-256 BANQUET_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://livelihoods/banquets/tests/test_royal_banquets_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8808808808808808  # > 2^52, exercises lossless $i64 JSON encoding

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
	print("=== REALMGDX MEDIEVAL ROYAL BANQUETS, SPICERY GUILDS, CUPBEARERS & PEACE FEASTS GATE SUITE ===")

	RoyalBanquetSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_4pillar_provisioning_and_saffron_fraud()
	_gate_g3_mattersim_spit_roast_and_sugar_castle_subtlety()
	_gate_g4_cupbearer_bezoar_poison_interception_and_scandal()
	_gate_g5_peace_feast_dynasty_chivalry_trophies_and_commandbus()
	_gate_g6_2p_coop_isolation_format3_save_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("BANQUET_DIGEST=%s" % digest)
	print("=== ROYAL BANQUETS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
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
	print("\n[Gate G1] 5 Slot-Scoped RoyalBanquet CommandOps & 4 Feast Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in RoyalBanquetSim.BANQUET_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"banquet_host_peace_feast", {"hall_id": 1})
	_check(cmds_ok and RoyalBanquetSim.BANQUET_COMMANDS.size() == 5 and bad_args != "",
		"G1.1: All 5 slot-scoped RoyalBanquet CommandOps registered & argument schema enforced",
		"ops=%d missing_arg_err=%s" % [RoyalBanquetSim.BANQUET_COMMANDS.size(), bad_args])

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

	for i in BanquetVoxelBuilder.ALL_ASSEMBLIES.size():
		var aid: StringName = BanquetVoxelBuilder.ALL_ASSEMBLIES[i]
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
			var plan := BanquetVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8800 + i * 37, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], BanquetVoxelBuilder.GROUND_PAD_DEPTH)
			var res := BanquetVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
		var p_a := BanquetVoxelBuilder.plan_for({"assembly_id": aid, "seed": 8800 + i * 37})
		var pad_a := _make_padded_volume(p_a["lot_size"], BanquetVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := BanquetVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], BanquetVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := BanquetVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-38s" % [i + 2, aid],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255 and cloth_all_ok and arms_rot_ok,
		"G1.6: All 16 royal banquet builds verified — shared palette < 255, 100% RoT heraldry & matte non-swaying cloth (§3.4)",
		"builds=%d max_pal=%d/255 matte_cloth=%s rot_heraldry=%s" % [total_builds, max_pal, str(cloth_all_ok), str(arms_rot_ok)])

	# Negative Controls: injected floater, lot overflow & swaying crimson canopy violation MUST be caught!
	var nc_p := BanquetVoxelBuilder.plan_for({"assembly_id": &"great_hall_royal_high_table_dais", "seed": 8899})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], BanquetVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := BanquetVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var gold_id: int = pal.groups[&"royal_gold"][0]
	var canopy_id: int = pal.groups[&"canopy_crimson"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 64, nc_o.y + 72, nc_o.z + 90, gold_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 12, nc_o.z + 32, gold_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	(bad_entries[canopy_id] as Array)[1] = 0.25
	var cloth_neg := BanquetVoxelBuilder.audit_cloth_palette(bad_pal)
	_check((not bool(cloth_neg["ok"])) and int(cloth_neg["sway_violations"]) == 1,
		"G1.9 NegControl: injected swaying canopy_crimson cloth violation caught by STYLE_RULES §3.4 auditor",
		"sway_violations=%d" % int(cloth_neg["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + 4-Pillar Sourcing + Counterfeit Saffron

func _gate_g2_chronicle_4pillar_provisioning_and_saffron_fraud() -> void:
	print("\n[Gate G2] Live Chronicle Great Halls, 4-Pillar Course Sourcing (Maritime+Viticulture+Saltworks+Fauna) & Counterfeit Saffron Assay")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 128, 17280)
	ledger.join_player(0, 92001, "High Steward Alaric", "Aethelgard", "imperial", 9000)
	ledger.join_player(1, 92002, "Cheating Spicer Reynard", "Aethelgard", "hearthfolk", 9000)

	# 1. Live MaritimeShippingSim
	var msim := MaritimeShippingSim.new(WORLD_SEED, 17280)
	msim.sync_from_chronicle(ch)
	msim.join_slot(0, 92001, "High Steward Alaric", 2000)

	# 2. Live ViticultureSim (harvest + barrique + 10-yr Grand Cru + Spiced Hippocras!)
	var vsim := ViticultureSim.new(WORLD_SEED, 17280, 128)
	vsim.attach_item_ledger(ledger)
	vsim.bind_chronicle(ch)
	vsim.join_slot(0, 92001, "High Steward Alaric", 5000, "imperial")
	var app_id := vsim.list_appellation_ids()[0]
	var hv := vsim.submit_command(0, &"viticulture_harvest_vintage", {"appellation_id": app_id, "harvest_style": "standard_harvest", "vine_acres": 4}, ledger)
	var br := vsim.submit_command(0, &"viticulture_toast_barrique", {"appellation_id": app_id, "cask_count": 6, "toast_mode": "medium_toast", "run_live_matter": false}, ledger)
	var cl := vsim.submit_command(0, &"viticulture_age_cellar_vintage", {"harvest_id": int(hv["harvest_id"]), "barrique_id": int(br["barrique_id"]), "aging_years": 10, "storage_mode": "vaulted_cellar", "run_live_matter": false}, ledger)
	vsim.submit_command(0, &"viticulture_trade_or_bottle", {"cellar_lot_id": int(cl["cellar_lot_id"]), "trade_action": "bottle_hippocras", "cask_units": 2}, ledger)

	# 3. Live SaltworksFisherySim (solar salt + alder-smoked Hanseatic herring!)
	var swsim := SaltworksFisherySim.new(WORLD_SEED, 17280, 128)
	swsim.bind_chronicle(ch)
	swsim.join_slot(0, 92001, "High Steward Alaric", 3000, "fjordfolk")
	var sw_sid := swsim.list_site_ids()[0]
	swsim.submit_command(0, &"saltworks_harvest_salt", {"site_id": sw_sid, "method": "solar_pan", "brine_vats": 4, "run_live_matter": false})
	swsim.submit_command(0, &"saltworks_smoke_cure_fish", {"site_id": sw_sid, "fish_species": "herring", "fresh_fish_units": 12, "alder_stoking_mode": "cold_alder", "run_live_matter": false})

	# 4. Live FaunaEcologySim (wild_boar & red_stag!)
	var fsim := FaunaEcologySim.new(WORLD_SEED, 17280, true)
	fsim.join_slot(0, 92001, "High Steward Alaric", 400)
	fsim.spawn_herd("wild_boar", "mixed_forest", 10, 40, 40, "exposed", 101, 400)
	fsim.spawn_herd("red_stag", "temperate_meadow", 12, -50, 30, "exposed", 101, 450)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8819)
	tsim.notice_feed = nf

	var sim := RoyalBanquetSim.new(WORLD_SEED, 17280, 128)
	sim.attach_subsystems(nf, ledger, msim, vsim, swsim, fsim, null, null, null, tsim)
	var bres := sim.bind_chronicle(ch)
	var hids := sim.list_hall_ids()
	var hid := hids[0]

	var all_rot := not sim.chronicle_realms.is_empty()
	for rr: Dictionary in sim.chronicle_realms:
		if not bool(rr.get("rule_of_tincture_ok", false)):
			all_rot = false

	_check(bool(bres["ok"]) and hids.size() >= 3 and all_rot,
		"G2.1: Live Chronicle anchored into Great Halls & realms with 100% Rule-of-Tincture royal heraldry",
		"halls=%d realms=%d" % [hids.size(), sim.chronicle_realms.size()])

	sim.join_slot(0, 92001, "High Steward Alaric", 9000, "imperial")
	sim.join_slot(1, 92002, "Cheating Spicer Reynard", 9000, "hearthfolk")

	# Slot 0: Pure Levantine Spices + Grand Cru Wine + Smoked Herring + Wild Boar/Stag Venison!
	var src0 := sim.submit_command(0, &"banquet_source_spicery_and_wine", {
		"hall_id": hid, "spice_bundle": 4, "wine_casks": 3, "game_portions": 12, "herring_pies": 8,
		"saffron_adulterated_bp": 0, "cellar_lot_id": int(cl["cellar_lot_id"]),
	})
	var sman: Dictionary = src0.get("spice_manifest", {})
	var all_5_spices := true
	for sp_name: String in RoyalBanquetSim.LEVANTINE_SPICES:
		if int(sman.get(sp_name, 0)) <= 0:
			all_5_spices = false
	_check(bool(src0["ok"]) and all_5_spices and bool(src0["maritime_bridged"]) and bool(src0["viticulture_bridged"]) \
			and bool(src0["saltworks_bridged"]) and bool(src0["fauna_bridged"]),
		"G2.2: All 4 live provisioning pillars coupled (Maritime spices + Viticulture Grand Cru + Saltworks herring + Fauna boar/stag)",
		"cost=%d cp bouquet=%d bp wine=%s" % [int(src0["cost_cp"]), int(src0["wine_bouquet_bp"]), String(src0["wine_vintage_label"]).substr(0, 28)])

	# Spicery Guild Assay passes clean pure Levant saffron!
	var aud0 := sim.submit_command(0, &"banquet_audit_spicery_purity", {
		"hall_id": hid, "spicery_lot_id": int(src0["spicery_lot_id"]), "run_guild_assay": true,
	})
	_check(bool(aud0["ok"]) and bool(aud0["passed"]) and int(aud0["purity_bp"]) >= 9800,
		"G2.3: Pure Levant saffron passes Spicery Guild purity assay (SPICE_GUILD_CERTIFIED)",
		"purity=%d bp" % int(aud0["purity_bp"]))

	# Negative Control: Slot 1 buys counterfeit saffron dyed with safflower/chalk -> `spice_adulteration_caught`!
	var src1 := sim.submit_command(1, &"banquet_source_spicery_and_wine", {
		"hall_id": hid, "spice_bundle": 4, "wine_casks": 2, "game_portions": 8, "herring_pies": 6,
		"saffron_adulterated_bp": 3200,
	})
	var aud1 := sim.submit_command(1, &"banquet_audit_spicery_purity", {
		"hall_id": hid, "spicery_lot_id": int(src1["spicery_lot_id"]), "run_guild_assay": true,
	})
	var ts1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()
	_check((not bool(aud1["ok"])) and String(aud1["error"]) == "spice_adulteration_caught" \
			and bool(aud1["seized"]) and int(aud1["fine_paid_cp"]) >= 220 \
			and int(ts1["completed_trials"]) == 1 and nf.get_toasts(1).size() >= 1 \
			and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G2.4 NegControl: Counterfeit safflower/chalk saffron caught (spice_adulteration_caught -> seized, guild fine, TrialSim convicted, 0 cp drift)",
		"fine=%d cp trial=%s chalk=%d bp" % [int(aud1["fine_paid_cp"]), String(aud1["trial_verdict"]), int(aud1["chalk_sediment_bp"])])

	# Verify hosting with seized spice lot is cleanly blocked!
	var r1_ok := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "spit_roast_boar", "target_temp_dc": 1900, "hearth_mode": "spit_roast_golden", "run_live_matter": false,
	})
	var sub1_ok := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 1650, "hearth_mode": "copper_caramel_pan", "run_live_matter": false,
	})
	var asy1_ok := sim.submit_command(1, &"banquet_cupbearer_assay", {
		"hall_id": hid, "cupbearer_assay_active": true, "poison_plot_active": false, "toxin_species": "none",
	})
	var rej_seized := sim.submit_command(1, &"banquet_host_peace_feast", {
		"hall_id": hid, "guest_realm_id": 0, "guest_house_id": 0,
		"course_id": int(r1_ok["course_id"]), "subtlety_id": int(sub1_ok["subtlety_id"]),
		"assay_id": int(asy1_ok["assay_id"]), "spicery_lot_id": int(src1["spicery_lot_id"]),
	})
	_check((not bool(rej_seized["ok"])) and String(rej_seized["error"]) == "seized_adulterated_spices_rejected",
		"G2.5 NegControl: Feast using seized adulterated spices cleanly rejected",
		"err=%s" % String(rej_seized["error"]))

	_digest_parts.append(["g2_spicery", sim.state_hash(), int(aud1["fine_paid_cp"]), String(aud1["trial_verdict"])])


# ===================================================================== Gate G3: Live C++ MatterSim Spit-Roast & Sugar-Castle Subtlety

func _gate_g3_mattersim_spit_roast_and_sugar_castle_subtlety() -> void:
	print("\n[Gate G3] Live C++ MatterSim Great-Hall Spit-Roast (180-200°C vs <65°C) & Confectioner's Sugar-Castle Subtlety (155-170°C vs >=235°C)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var sim := RoyalBanquetSim.new(WORLD_SEED + 11, 18720, 128)
	sim.attach_notice_feed(nf)
	sim.bind_chronicle(ch)
	var hid := sim.list_hall_ids()[0]
	sim.join_slot(0, 92101, "Master Confectioner Jehan", 6000, "imperial")
	sim.join_slot(1, 92102, "Negligent Scullion Hob", 6000, "hearthfolk")

	# 1. Golden Spit-Roast Boar (`190°C` live MatterSim!)
	var roast_ok := sim.submit_command(0, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "spit_roast_boar", "target_temp_dc": 1900, "hearth_mode": "spit_roast_golden",
	})
	_check(bool(roast_ok["ok"]) and bool(roast_ok["roast_done"]) and int(roast_ok["foodborne_illness"]) == 0 \
			and int(roast_ok["peak_temp_dc"]) >= 1800 and int(roast_ok["peak_temp_dc"]) <= 2025 \
			and int(roast_ok["roast_grade_bp"]) >= 9200,
		"G3.1: Live C++ MatterSim Great-Hall spit-roast boar (180-200°C) produces golden done roast (0 foodborne illness)",
		"peak=%d.%dC grade=%d bp" % [int(roast_ok["peak_temp_dc"]) / 10, int(roast_ok["peak_temp_dc"]) % 10, int(roast_ok["roast_grade_bp"])])

	# 2. Negative Control: Underheated Hearth (`48°C` < `65°C`) -> `undercooked_boar_taint`!
	var roast_raw := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "spit_roast_boar", "target_temp_dc": 480, "hearth_mode": "underheated_hearth",
	})
	_check((not bool(roast_raw["ok"])) and String(roast_raw["error"]) == "undercooked_boar_taint" \
			and (not bool(roast_raw["roast_done"])) and bool(roast_raw["undercooked_boar_taint"]) \
			and int(roast_raw["foodborne_illness"]) == 1 and int(roast_raw["peak_temp_dc"]) < 650,
		"G3.2 NegControl: Underheated spit-roast (<65°C) triggers undercooked_boar_taint foodborne sickness",
		"peak=%d.%dC err=%s" % [int(roast_raw["peak_temp_dc"]) / 10, int(roast_raw["peak_temp_dc"]) % 10, String(roast_raw["error"])])

	# 3. Golden Sugar-Castle Subtlety (`165°C` live MatterSim copper caramel pan!)
	var sub_ok := sim.submit_command(0, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 1650, "hearth_mode": "copper_caramel_pan",
	})
	_check(bool(sub_ok["ok"]) and (not bool(sub_ok["subtlety_burnt_ruin"])) \
			and int(sub_ok["peak_temp_dc"]) >= 1550 and int(sub_ok["peak_temp_dc"]) <= 1725 \
			and int(sub_ok["subtlety_grade_bp"]) >= 9500 and int(sub_ok["spectacle_bonus_bp"]) == 900,
		"G3.3: Live C++ MatterSim copper sugar-pan (165°C) sculpts gilded Heraldic Sugar-Castle Subtlety (>=9500 bp, +900 bp spectacle)",
		"peak=%d.%dC grade=%d bp spectacle=+%d bp" % [
			int(sub_ok["peak_temp_dc"]) / 10, int(sub_ok["peak_temp_dc"]) % 10,
			int(sub_ok["subtlety_grade_bp"]), int(sub_ok["spectacle_bonus_bp"])])

	# 4. Negative Control: Overheated Sugar Pan (`260°C` >= `235°C`) -> `subtlety_burnt_ruin` char/smoke/fire!
	var sub_burn := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 2600, "hearth_mode": "overheated_scorch",
	})
	var matter_burn_activity := int(sub_burn["fire_cells"]) + int(sub_burn["smoke_cells"]) + int(sub_burn["char_cells"])
	_check((not bool(sub_burn["ok"])) and String(sub_burn["error"]) == "subtlety_burnt_ruin" \
			and bool(sub_burn["subtlety_burnt_ruin"]) and int(sub_burn["peak_temp_dc"]) >= 2350 \
			and int(sub_burn["spectacle_bonus_bp"]) == 0 and matter_burn_activity > 0,
		"G3.4 NegControl: Overheated sugar pan (>=235°C) burns into black charcoal with live MatterSim fire/smoke (subtlety_burnt_ruin, 0 spectacle)",
		"peak=%d.%dC fire=%d smoke=%d char=%d" % [
			int(sub_burn["peak_temp_dc"]) / 10, int(sub_burn["peak_temp_dc"]) % 10,
			int(sub_burn["fire_cells"]), int(sub_burn["smoke_cells"]), int(sub_burn["char_cells"])])

	_digest_parts.append([
		"g3_matter",
		int(roast_ok["peak_temp_dc"]),
		int(roast_raw["peak_temp_dc"]),
		int(sub_ok["peak_temp_dc"]),
		int(sub_burn["peak_temp_dc"]),
		matter_burn_activity,
		sim.state_hash(),
	])


# ===================================================================== Gate G4: Cupbearer Bezoar & Narwhal-Horn Poison-Tasting

func _gate_g4_cupbearer_bezoar_poison_interception_and_scandal() -> void:
	print("\n[Gate G4] Royal Cupbearer Bezoar & Narwhal-Horn Poison-Tasting (HerbalismSim + TrialSim + NoticeFeed + NobleDynastySim)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 23, 128, 20160)
	ledger.join_player(0, 92201, "Royal Cupbearer Tristram", "Aethelgard", "imperial", 7000)
	ledger.join_player(1, 92202, "Rival Poisoner Malcor", "Aethelgard", "hearthfolk", 7000)

	# Wire live HerbalismSim and forage real `marsh_nightshade` (Solanum Palustris) from fen biome!
	var hsim := HerbalismSim.new(WORLD_SEED + 23, 20160, 128)
	hsim.load_all_biomes()
	hsim.set_climate_state("Summer", "clear", 0, 220)
	hsim.join_slot(1, 92202, "Rival Poisoner Malcor")
	var p_ns := hsim.spawn_patch("marsh_nightshade", "fen", 14, 18, 101)
	hsim.forage_specimen(1, int(p_ns["patch_id"]), "root_sparing", ledger)

	# Wire live NobleDynastySim & TrialSim!
	var dsim := NobleDynastySim.new(WORLD_SEED + 23, 20160, 128)
	dsim.attach_notice_feed(nf)
	dsim.sync_from_chronicle(ch)
	var rkeys := dsim.realms.keys()
	rkeys.sort()
	var rid_scandal := int(rkeys[0])
	var hid_scandal := int((dsim.realms[rid_scandal] as Dictionary)["ruling_house_id"])

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8823)
	tsim.notice_feed = nf
	tsim.ensure_slot(0, 7000, 10)
	tsim.ensure_slot(1, 7000, 10)

	var sim := RoyalBanquetSim.new(WORLD_SEED + 23, 20160, 128)
	sim.attach_subsystems(nf, ledger, null, null, null, null, hsim, dsim, null, tsim)
	sim.bind_chronicle(ch)
	var hall_id := sim.list_hall_ids()[0]
	sim.join_slot(0, 92201, "Royal Cupbearer Tristram", 7000, "imperial")
	sim.join_slot(1, 92202, "Rival Poisoner Malcor", 7000, "hearthfolk")

	# 1. Clean ewer tasting passes with 0 toxins & 0 casualties
	var clean_asy := sim.submit_command(0, &"banquet_cupbearer_assay", {
		"hall_id": hall_id, "cupbearer_assay_active": true, "poison_plot_active": false, "toxin_species": "none",
	})
	_check(bool(clean_asy["ok"]) and bool(clean_asy["assay_clean"]) and int(clean_asy["royal_casualties"]) == 0,
		"G4.1: Clean Hippocras ewer passes Royal Cupbearer assay (0 toxins, 0 royal casualties)",
		"status=%s" % String(clean_asy["status"]))

	# 2. Assassination Plot Intercepted via Cupbearer Bezoar & Narwhal-Horn -> TrialSim `banquet_poison_treason` + 500 cp forfeiture!
	var int_asy := sim.submit_command(0, &"banquet_cupbearer_assay", {
		"hall_id": hall_id, "cupbearer_assay_active": true, "poison_plot_active": true,
		"toxin_species": "marsh_nightshade", "suspect_slot": 1,
	})
	var ts_s0 := tsim.get_slot_status(0)
	var ts_s1 := tsim.get_slot_status(1)
	var acct := sim.verify_accounting_balance()
	_check(bool(int_asy["ok"]) and bool(int_asy["assassin_poison_intercepted"]) and bool(int_asy["assay_clean"]) \
			and int(int_asy["royal_casualties"]) == 0 and bool(int_asy["herbalism_bridged"]) \
			and String(int_asy["trial_subtype"]) == "banquet_poison_treason" \
			and int(int_asy["forfeiture_paid_cp"]) == 500 \
			and int(ts_s0["completed_trials"]) == 0 and int(ts_s1["completed_trials"]) == 1 \
			and nf.get_toasts(0).size() >= 1 and bool(acct["ok"]) and int(acct["drift_cp"]) == 0,
		"G4.2: Cupbearer intercepts live HerbalismSim nightshade poison (0 casualties, TrialSim banquet_poison_treason, 500 cp forfeiture, NoticeFeed Scandal)",
		"latin=%s alkaloid=%d bp forfeit=%d cp trial=%s" % [
			String(int_asy["toxin_latin"]), int(int_asy["alkaloid_bp"]), int(int_asy["forfeiture_paid_cp"]), String(int_asy["trial_verdict"])])

	# 3. Negative Control: Skipped Cupbearer Tasting -> `high_table_poisoned_scandal` (-2800 bp dynasty disaster!)
	var hom_before := int((dsim.realms[rid_scandal] as Dictionary)["homage_bp"])
	var pr_before := int((dsim.houses[hid_scandal] as Dictionary)["prestige_bp"])
	var fail_asy := sim.submit_command(1, &"banquet_cupbearer_assay", {
		"hall_id": hall_id, "cupbearer_assay_active": false, "poison_plot_active": true,
		"toxin_species": "hemlock", "guest_realm_id": rid_scandal, "guest_house_id": hid_scandal,
	})
	var hom_after := int((dsim.realms[rid_scandal] as Dictionary)["homage_bp"])
	var pr_after := int((dsim.houses[hid_scandal] as Dictionary)["prestige_bp"])
	_check((not bool(fail_asy["ok"])) and String(fail_asy["error"]) == "high_table_poisoned_scandal" \
			and bool(fail_asy["high_table_poisoned_scandal"]) and bool(fail_asy["feast_collapsed"]) \
			and (hom_after - hom_before) == -2800 and (pr_after - pr_before) == -2800,
		"G4.3 NegControl: Skipped Cupbearer tasting causes high_table_poisoned_scandal (-2800 bp live NobleDynastySim disaster & feast collapsed)",
		"homage=%d->%d bp prestige=%d->%d bp casualties=%d" % [hom_before, hom_after, pr_before, pr_after, int(fail_asy["royal_casualties"])])

	# 4. Attempting to host Peace Banquet with un-assayed poisoned goblet is blocked!
	var r1 := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hall_id, "task_kind": "spit_roast_venison", "target_temp_dc": 1900, "hearth_mode": "spit_roast_golden", "run_live_matter": false,
	})
	var s1 := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hall_id, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 1650, "hearth_mode": "copper_caramel_pan", "run_live_matter": false,
	})
	var rej_poison := sim.submit_command(1, &"banquet_host_peace_feast", {
		"hall_id": hall_id, "guest_realm_id": rid_scandal, "guest_house_id": hid_scandal,
		"course_id": int(r1["course_id"]), "subtlety_id": int(s1["subtlety_id"]), "assay_id": int(fail_asy["assay_id"]),
	})
	_check((not bool(rej_poison["ok"])) and String(rej_poison["error"]) == "high_table_poisoned_scandal",
		"G4.4 NegControl: Hosting Peace Banquet with poisoned goblet rejected cleanly",
		"err=%s" % String(rej_poison["error"]))

	_digest_parts.append(["g4_cupbearer", sim.state_hash(), hom_after - hom_before, int(int_asy["forfeiture_paid_cp"])])


# ===================================================================== Gate G5: Diplomatic Peace Banquet (+2600 bp Dynasty, +900 bp Chivalry, 3 $i64 Trophies, CommandBus)

func _gate_g5_peace_feast_dynasty_chivalry_trophies_and_commandbus() -> void:
	print("\n[Gate G5] 3-Remove Diplomatic Peace Banquet (+2600 bp NobleDynastySim, +900 bp ChivalricOrderSim, 3 $i64 Trophies & CommandBus)")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 37, 128, 21600)
	ledger.join_player(0, 92301, "High Steward Alaric", "Aethelgard", "imperial", 9000)

	var dsim := NobleDynastySim.new(WORLD_SEED + 37, 21600, 128)
	dsim.attach_notice_feed(nf)
	dsim.sync_from_chronicle(ch)
	var rkeys := dsim.realms.keys()
	rkeys.sort()
	var guest_rid := int(rkeys[0])
	var guest_hid := int((dsim.realms[guest_rid] as Dictionary)["ruling_house_id"])
	var hom_before := int((dsim.realms[guest_rid] as Dictionary)["homage_bp"])
	var pr_before := int((dsim.houses[guest_hid] as Dictionary)["prestige_bp"])

	var csim := ChivalricOrderSim.new(WORLD_SEED + 37, 21600, 128)
	csim.attach_subsystems(nf, ledger)
	csim.register_slot(0, "High Steward Alaric", "imperial", 2000, 92301)
	var honor_before := int(csim.get_slot_state(0)["honor_bp"])

	var sim := RoyalBanquetSim.new(WORLD_SEED + 37, 21600, 128)
	sim.attach_subsystems(nf, ledger, null, null, null, null, null, dsim, csim, null)
	sim.bind_chronicle(ch)
	var hid := sim.list_hall_ids()[0]
	sim.join_slot(0, 92301, "High Steward Alaric", 9000, "imperial")

	# Prepare complete 3-Remove Royal Banquet via GameSession + CommandBus!
	var sess := GameSession.new(WORLD_SEED + 37, "banquet-peace-session", false)
	var slot_assigned := sess.join_slot(92301, 101, 0)
	var bus_results: Array[Dictionary] = []
	sess.bus.sim_sink = func(cmd: GameCommand) -> void:
		bus_results.append(sim.execute_command(cmd))

	var seq := 1
	var e1 := sess.bus.submit(GameCommand.make(92301, &"banquet_source_spicery_and_wine", {
		"hall_id": hid, "spice_bundle": 5, "wine_casks": 4, "game_portions": 14, "herring_pies": 10,
	}, 0, seq)); seq += 1
	var e2 := sess.bus.submit(GameCommand.make(92301, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "spit_roast_boar", "target_temp_dc": 1900, "hearth_mode": "spit_roast_golden", "run_live_matter": false,
	}, 0, seq)); seq += 1
	var e3 := sess.bus.submit(GameCommand.make(92301, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hid, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 1650, "hearth_mode": "copper_caramel_pan", "run_live_matter": false,
	}, 0, seq)); seq += 1
	var e4 := sess.bus.submit(GameCommand.make(92301, &"banquet_cupbearer_assay", {
		"hall_id": hid, "cupbearer_assay_active": true, "poison_plot_active": false, "toxin_species": "none",
	}, 0, seq)); seq += 1
	var dispatched := sess.bus.flush()

	var r_src: Dictionary = bus_results[0]
	var r_roast: Dictionary = bus_results[1]
	var r_sub: Dictionary = bus_results[2]
	var r_asy: Dictionary = bus_results[3]

	var e5 := sess.bus.submit(GameCommand.make(92301, &"banquet_host_peace_feast", {
		"hall_id": hid, "guest_realm_id": guest_rid, "guest_house_id": guest_hid,
		"course_id": int(r_roast["course_id"]), "subtlety_id": int(r_sub["subtlety_id"]),
		"assay_id": int(r_asy["assay_id"]), "spicery_lot_id": int(r_src["spicery_lot_id"]),
	}, 0, seq))
	var dispatched2 := sess.bus.flush()
	var feast: Dictionary = bus_results[4]

	var hom_after := int((dsim.realms[guest_rid] as Dictionary)["homage_bp"])
	var pr_after := int((dsim.houses[guest_hid] as Dictionary)["prestige_bp"])
	var honor_after := int(csim.get_slot_state(0)["honor_bp"])

	_check(bool(feast["ok"]) and int(feast["removes_served"]) == 3 \
			and bool(feast["dynasty_bridged"]) and (hom_after - hom_before) == 2600 and (pr_after - pr_before) == 2600 \
			and bool(feast["chivalry_bridged"]) and (honor_after - honor_before) == 900,
		"G5.1: 3-Remove Peace Banquet lifts live NobleDynastySim +2600 bp & ChivalricOrderSim +900 bp renown",
		"homage=%d->%d (+%d) prestige=%d->%d (+%d) chivalry=%d->%d (+%d)" % [
			hom_before, hom_after, hom_after - hom_before,
			pr_before, pr_after, pr_after - pr_before,
			honor_before, honor_after, honor_after - honor_before])

	var nef_iid := int(feast["nef_item_id"])
	var ch_iid := int(feast["charter_item_id"])
	var mn_iid := int(feast["menu_scroll_item_id"])
	var m_nef: ItemModel = ledger.get_item(0, nef_iid)
	var m_ch: ItemModel = ledger.get_item(0, ch_iid)
	var m_mn: ItemModel = ledger.get_item(0, mn_iid)
	var items_ok := m_nef != null and m_nef.promoted and nef_iid > 9007199254740992 \
		and m_ch != null and m_ch.promoted and ch_iid > 9007199254740992 \
		and m_mn != null and m_mn.promoted and mn_iid > 9007199254740992
	_check(items_ok,
		"G5.2: All 3 promoted $i64 ItemLedger trophies minted (Gilded Silver Nef, Royal Spicery Charter, Illuminated Menu Scroll)",
		"nef=0x%s charter=0x%s menu=0x%s" % [
			RealmRng.to_hex64(nef_iid).substr(0, 10),
			RealmRng.to_hex64(ch_iid).substr(0, 10),
			RealmRng.to_hex64(mn_iid).substr(0, 10)])

	var acct := sim.verify_accounting_balance()
	_check(bool(acct["ok"]) and int(acct["drift_cp"]) == 0 and int(acct["guild_treasury_cp"]) > 0,
		"G5.3: Exact fixed-point copper-pence conservation across banquet sourcing, hearth, assay & patronage (0 cp drift)",
		"treasury=%d cp vendor=%d cp gross=%d cp drift=%d cp" % [
			int(acct["guild_treasury_cp"]), int(acct["vendor_sink_cp"]), int(acct["total_gross_revenue_cp"]), int(acct["drift_cp"])])

	_check(slot_assigned == 0 and e1 == "" and e2 == "" and e3 == "" and e4 == "" and e5 == "" \
			and dispatched == 4 and dispatched2 == 1 and sess.bus.journal.size() == 5,
		"G5.4: Live GameSession + CommandBus validated, journaled & dispatched all 5 RoyalBanquet GameCommands",
		"journal=%d entries" % sess.bus.journal.size())

	_digest_parts.append([
		"g5_peace",
		sim.state_hash(),
		hom_after - hom_before,
		honor_after - honor_before,
		RealmRng.to_hex64(nef_iid),
		RealmRng.to_hex64(ch_iid),
		RealmRng.to_hex64(mn_iid),
	])


# ===================================================================== Gate G6: 2P Co-op Isolation, Format-3 .rlmsav & Static Hygiene

func _gate_g6_2p_coop_isolation_format3_save_and_static_hygiene() -> void:
	print("\n[Gate G6] Strict 2P Co-op Isolation, Lossless $i64 export/import, Format-3 .rlmsav Round-Trip & Static Hygiene Scan")
	var ch := _make_live_chronicle(137)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED + 59, 129, 23040)
	ledger.join_player(0, 92401, "High Steward Alaric", "Aethelgard", "imperial", 9000)
	ledger.join_player(1, 92402, "Rival Spicer Reynard", "Aethelgard", "hearthfolk", 9000)

	var dsim := NobleDynastySim.new(WORLD_SEED + 59, 23040, 129)
	dsim.sync_from_chronicle(ch)
	var rkeys := dsim.realms.keys()
	rkeys.sort()
	var rid0 := int(rkeys[0])
	var hid0 := int((dsim.realms[rid0] as Dictionary)["ruling_house_id"])

	var csim := ChivalricOrderSim.new(WORLD_SEED + 59, 23040, 129)
	csim.register_slot(0, "High Steward Alaric", "imperial", 2000, 92401)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, 8859)
	tsim.notice_feed = nf
	tsim.ensure_slot(0, 9000, 10)
	tsim.ensure_slot(1, 9000, 10)

	var sim := RoyalBanquetSim.new(WORLD_SEED + 59, 23040, 129)
	sim.attach_subsystems(nf, ledger, null, null, null, null, null, dsim, csim, tsim)
	sim.bind_chronicle(ch)
	var hall_id := sim.list_hall_ids()[0]
	sim.join_slot(0, 92401, "High Steward Alaric", 9000, "imperial")
	sim.join_slot(1, 92402, "Rival Spicer Reynard", 9000, "hearthfolk")

	# Slot 0: Triumphant Diplomatic Peace Banquet (pure spices, golden boar, 165°C Sugar-Castle, poison intercepted -> 3 $i64 trophies!)
	var src0 := sim.submit_command(0, &"banquet_source_spicery_and_wine", {
		"hall_id": hall_id, "spice_bundle": 4, "wine_casks": 3, "game_portions": 12, "herring_pies": 8,
	})
	sim.submit_command(0, &"banquet_audit_spicery_purity", {
		"hall_id": hall_id, "spicery_lot_id": int(src0["spicery_lot_id"]), "run_guild_assay": true,
	})
	var r0 := sim.submit_command(0, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hall_id, "task_kind": "spit_roast_boar", "target_temp_dc": 1900, "hearth_mode": "spit_roast_golden", "run_live_matter": false,
	})
	var sub0 := sim.submit_command(0, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hall_id, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 1650, "hearth_mode": "copper_caramel_pan", "run_live_matter": false,
	})
	var asy0 := sim.submit_command(0, &"banquet_cupbearer_assay", {
		"hall_id": hall_id, "cupbearer_assay_active": true, "poison_plot_active": true, "toxin_species": "marsh_nightshade", "suspect_slot": 1,
	})
	var f0 := sim.submit_command(0, &"banquet_host_peace_feast", {
		"hall_id": hall_id, "guest_realm_id": rid0, "guest_house_id": hid0,
		"course_id": int(r0["course_id"]), "subtlety_id": int(sub0["subtlety_id"]),
		"assay_id": int(asy0["assay_id"]), "spicery_lot_id": int(src0["spicery_lot_id"]),
	})

	# Slot 1: Counterfeit saffron fraud, burnt sugar subtlety & skipped-tasting scandal!
	var src1 := sim.submit_command(1, &"banquet_source_spicery_and_wine", {
		"hall_id": hall_id, "spice_bundle": 3, "wine_casks": 2, "game_portions": 8, "herring_pies": 6, "saffron_adulterated_bp": 4000,
	})
	var aud1 := sim.submit_command(1, &"banquet_audit_spicery_purity", {
		"hall_id": hall_id, "spicery_lot_id": int(src1["spicery_lot_id"]), "run_guild_assay": true,
	})
	var burn1 := sim.submit_command(1, &"banquet_roast_or_sculpt_subtlety", {
		"hall_id": hall_id, "task_kind": "sugar_castle_subtlety", "target_temp_dc": 2550, "hearth_mode": "overheated_scorch", "run_live_matter": false,
	})
	var scand1 := sim.submit_command(1, &"banquet_cupbearer_assay", {
		"hall_id": hall_id, "cupbearer_assay_active": false, "poison_plot_active": true, "toxin_species": "hemlock",
	})

	var st0 := sim.get_slot_state(0)
	var st1 := sim.get_slot_state(1)
	var iso_ok := bool(f0["ok"]) and (not bool(aud1["ok"])) and (not bool(burn1["ok"])) and (not bool(scand1["ok"])) \
		and int(st0["banquets_completed"]) == 1 and (st0["promoted_ledger_ids"] as Array).size() == 3 \
		and int(st0["spice_frauds_caught"]) == 0 and int(st0["subtleties_burnt"]) == 0 \
		and int(st0["high_table_poisonings"]) == 0 and int(st0["spice_fines_paid_cp"]) == 0 \
		and int(st1["banquets_completed"]) == 0 and (st1["promoted_ledger_ids"] as Array).size() == 0 \
		and int(st1["spice_frauds_caught"]) == 1 and int(st1["subtleties_burnt"]) == 1 \
		and int(st1["high_table_poisonings"]) == 1 and int(st1["treason_forfeitures_paid_cp"]) == 500
	_check(iso_ok,
		"G6.1: Strict 2P Co-op isolation — Slot 0 completes triumph (3 $i64 trophies, 0 penalties) while Slot 1 suffers fraud, char & scandal (0 bleed)",
		"S0(feasts=%d items=%d fines=%d) vs S1(frauds=%d burnt=%d poisons=%d forfeit=%d cp)" % [
			int(st0["banquets_completed"]), (st0["promoted_ledger_ids"] as Array).size(), int(st0["spice_fines_paid_cp"]),
			int(st1["spice_frauds_caught"]), int(st1["subtleties_burnt"]), int(st1["high_table_poisonings"]), int(st1["treason_forfeitures_paid_cp"])])

	# Cross-slot ownership theft rejected + TrialSim spotless on Slot 0 + 0 cp drift!
	var steal := sim.submit_command(1, &"banquet_host_peace_feast", {
		"hall_id": hall_id, "guest_realm_id": rid0, "guest_house_id": hid0,
		"course_id": int(r0["course_id"]), "subtlety_id": int(sub0["subtlety_id"]), "assay_id": int(asy0["assay_id"]),
	})
	var ts0 := tsim.get_slot_status(0)
	var ts1 := tsim.get_slot_status(1)
	var acct2 := sim.verify_accounting_balance()
	_check((not bool(steal["ok"])) and String(steal["error"]) == "course_not_owned_by_slot" \
			and int(ts0["completed_trials"]) == 0 and int(ts1["completed_trials"]) >= 2 \
			and bool(acct2["ok"]) and int(acct2["drift_cp"]) == 0,
		"G6.2: Cross-slot banquet theft blocked, TrialSim convictions isolated to Slot 1 & 2P accounting drift = 0 cp",
		"steal_err=%s S0_trials=%d S1_trials=%d drift=%d cp" % [
			String(steal["error"]), int(ts0["completed_trials"]), int(ts1["completed_trials"]), int(acct2["drift_cp"])])

	# Lossless `$i64` export_state_dict() / import_state_dict() JSON round-trip
	var orig_hash := sim.state_hash()
	var feast_id := int(f0["feast_id"])
	var nef_iid := int(f0["nef_item_id"])
	var ch_iid := int(f0["charter_item_id"])
	var mn_iid := int(f0["menu_scroll_item_id"])

	var exported := sim.export_state_dict()
	var json_str := RealmRng.canonical_json(exported)
	var parsed := RealmRng.parse_json_safe(json_str)
	var sim_json := RoyalBanquetSim.new()
	var imp := sim_json.import_state_dict(parsed.get("value", {}))
	var acct_rt := sim_json.verify_accounting_balance()
	_check(bool(parsed["ok"]) and bool(imp["ok"]) and json_str.contains("\"$i64\"") \
			and sim_json.state_hash() == orig_hash and sim_json.world_seed == WORLD_SEED + 59 \
			and sim_json.banquets.has(feast_id) and bool(acct_rt["ok"]) and int(acct_rt["drift_cp"]) == 0,
		"G6.3: export_state_dict()/import_state_dict() lossless $i64 JSON round-trip bit-identical (0 cp drift)",
		"hash=%s $i64=%s" % [sim_json.state_hash().substr(0, 16), str(json_str.contains("\"$i64\""))])

	# SaveGame Format-3 `.rlmsav` binary round-trip + corrupt magic & CRC-32 rejection!
	var env_res := sim.pack_format3_envelope(ledger, "royal_banquets_gate_test")
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var tmp_path := OS.get_environment("TEMP").path_join("realmgdx_royal_banquets_test.rlmsav")
	if tmp_path == "realmgdx_royal_banquets_test.rlmsav":
		tmp_path = ProjectSettings.globalize_path("user://royal_banquets_test.rlmsav")
	var fa := FileAccess.open(tmp_path, FileAccess.WRITE)
	fa.store_buffer(env_bytes)
	fa.close()
	var disk_bytes := FileAccess.get_file_as_bytes(tmp_path)
	DirAccess.remove_absolute(tmp_path)

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 59, 129, 23040)
	var unp := RoyalBanquetSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: RoyalBanquetSim = unp.get("sim", null)
	var rt_nef: ItemModel = restored_ledger.get_item(0, nef_iid)
	var rt_ch: ItemModel = restored_ledger.get_item(0, ch_iid)
	var rt_mn: ItemModel = restored_ledger.get_item(0, mn_iid)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x5A
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := RoyalBanquetSim.unpack_format3_envelope(bad_magic)
	var r_bc := RoyalBanquetSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and sim_rt.state_hash() == orig_hash \
		and bool(unp.get("ledger_restored", false)) and found_i64_bin \
		and rt_nef != null and rt_nef.item_id == nef_iid and rt_nef.promoted \
		and rt_ch != null and rt_ch.item_id == ch_iid and rt_ch.promoted \
		and rt_mn != null and rt_mn.item_id == mn_iid and rt_mn.promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok, "G6.4: SaveGame Format-3 .rlmsav lossless $i64 ECON + LDGR round-trip + bad-magic/CRC rejection",
		"bytes=%d $i64=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_bin), String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# Static Hygiene Scan across ALL scripts under game/livelihoods/banquets/**!
	var files := _list_gd_files("res://livelihoods/banquets")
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
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"G6.5 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict/save_state across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append([
		"g6_format3",
		orig_hash,
		env_bytes.size(),
		RealmRng.to_hex64(nef_iid),
		RealmRng.to_hex64(ch_iid),
		RealmRng.to_hex64(mn_iid),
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
