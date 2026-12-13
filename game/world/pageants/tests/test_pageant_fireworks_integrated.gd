extends SceneTree
## Integrated Headless 30-Gate Verification Suite for Medieval Royal Midsummer Pageants,
## Clockwork Automata Floats, Black-Powder Fireworks & City Guild Carnivals
## (`game/world/pageants/`).
##
## Run TWICE for 100% bit-identical SHA-256 PAGEANT_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://world/pageants/tests/test_pageant_fireworks_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 9101910191019101  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 163) -> Object:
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
	print("=== REALMGDX ROYAL MIDSUMMER PAGEANTS, CLOCKWORK AUTOMATA & FIREWORKS 30-GATE SUITE ===")

	PageantFireworksSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_horology_guild_automaton_floats()
	_gate_g3_pyrotechnic_chemistry_and_live_mattersim_fire_safety()
	_gate_g4_citywide_morale_troupe_luthier_viticulture_and_trophies()
	_gate_g5_2p_gamesession_isolation_format3_i64_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("PAGEANT_DIGEST=%s" % digest)
	print("=== MIDSUMMER PAGEANTS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas (9 Gates)

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Midsummer Pageant Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in PageantFireworksSim.PAGEANT_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"pageant_build_automaton_float", {"city_id": 1, "carnival_kind": "midsummer_st_johns_eve"})
	var bad_type := CommandOps.check_args(&"pageant_launch_fireworks", {
		"city_id": "bad_int", "pyro_batch_id": 1, "launch_site": "over_river_barge", "wet_fire_buckets": true,
	})
	_check(cmds_ok and PageantFireworksSim.PAGEANT_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Pageant CommandOps registered & strict req/type schema enforced",
		"ops=%d missing_err=%s type_err=%s" % [PageantFireworksSim.PAGEANT_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	var arms_guild := HeraldryGenerator.generate_arms(WORLD_SEED, 911, "imperial", {
		"division": "quarterly", "field_primary": "gules", "field_secondary": "or",
		"charge": "crown", "charge_tincture": "sable", "entity_name": "Worshipful Company of Goldsmiths",
	})
	var arms_royal := HeraldryGenerator.generate_arms(WORLD_SEED, 912, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "or",
		"charge": "star", "charge_tincture": "gules", "entity_name": "Royal Master of Fireworks",
	})
	var arms_city := HeraldryGenerator.generate_arms(WORLD_SEED, 913, "hearthfolk", {
		"division": "saltire", "field_primary": "vert", "field_secondary": "argent",
		"charge": "lion", "charge_tincture": "gules", "entity_name": "Midsummer Guild of Revels",
	})

	for i in PageantVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = PageantVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := PageantVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 9101 + i * 41,
				"facing": fac,
				"arms": arms_guild,
				"arms_royal": arms_royal,
				"arms_city": arms_city,
			})
			var pad := _make_padded_volume(plan["lot_size"], PageantVoxelBuilder.GROUND_PAD_DEPTH)
			var res := PageantVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		var p_a := PageantVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 9101 + i * 41,
			"arms": arms_guild, "arms_royal": arms_royal, "arms_city": arms_city,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], PageantVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := PageantVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], PageantVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := PageantVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-40s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := PageantVoxelBuilder.audit_palette(PageantVoxelBuilder.make_pageant_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 pageant diorama builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow & swaying cloth ribbon/valance MUST be caught!
	var nc_p := PageantVoxelBuilder.plan_for({"diorama_id": &"midsummer_bonfire_square_and_maypole", "seed": 9199, "arms_city": arms_city})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], PageantVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := PageantVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 82, nc_o.z + 98, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 18, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"canopy_crimson"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.45
	var bad_audit := PageantVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying pageant valance/ribbon cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle + Horology + CraftGuild + Heraldry Floats (5 Gates)

func _gate_g2_chronicle_horology_guild_automaton_floats() -> void:
	print("\n[Gate G2] Live Chronicle Cities, HorologyBellSim Brass Gear-Trains, CraftGuildSim & Automaton Jam Control")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 135)
	ledger.join_player(0, 91100, "Master of Revels Aldous", "Goldbridge", "imperial", 6000)
	ledger.join_player(1, 91101, "Rival Tinker Barnaby", "Lanternwick", "forgefolk", 4000)

	var hsim := HorologyBellSim.new(WORLD_SEED, 1440 * 135, 124)
	hsim.bind_chronicle(ch)
	hsim.join_slot(0, 91100, "Master of Revels Aldous", 4000)
	var clk_r := hsim.commission_clock(0, 0, "astronomical_epicycle_grand", 9600, null, ledger)

	var gsim := CraftGuildSim.new(WORLD_SEED, 1440 * 135, 124)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 91100, "Master of Revels Aldous", 4000)
	var g_gold := gsim.get_guild_id_by_slug("goldsmiths")
	gsim.enroll_apprentice(0, g_gold, ledger)

	var sim := PageantFireworksSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, hsim, null, null, null, null, null, gsim, null, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master of Revels Aldous", "imperial", 6000, 91100)
	sim.register_slot(1, "Rival Tinker Barnaby", "forgefolk", 4000, 91101)

	var rot_ok := true
	for cid: int in sim.list_city_ids():
		var ct := sim.get_city(cid)
		if not bool(HeraldryGenerator.validate_arms(ct["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["city_count"]) >= 4 and rot_ok,
		"G2.1: Bound live Chronicle cities with 100% Rule-of-Tincture pageant banners",
		"cities=%d rot=%s" % [int(sync_r["city_count"]), str(rot_ok)])

	var cid0 := sim.list_city_ids()[0]
	var fl_master := sim.submit_command(0, &"pageant_build_automaton_float", {
		"city_id": cid0,
		"carnival_kind": "midsummer_st_johns_eve",
		"float_kind": "gilded_clockwork_dragon",
		"guild_slug": "goldsmiths",
		"lubricated": true,
		"gear_mesh_bp": 9500,
		"horology_clock_id": int(clk_r["clock_id"]),
	})
	var pat_iid := int(fl_master.get("automaton_patent_item_id", 0))
	var pat_item := ledger.get_item(0, pat_iid)
	_check(bool(fl_master["ok"]) and bool(fl_master["used_live_horology_sim"]) and bool(fl_master["used_live_guild_sim"]) \
		and (not bool(fl_master["automaton_gear_jammed"])) and int(fl_master["spectacle_bp"]) >= 9400 \
		and bool(fl_master["arms_rot_ok"]) and pat_iid > RealmRng.MAX_JSON_SAFE_INT and pat_item != null and pat_item.promoted,
		"G2.2: Live HorologyBellSim + CraftGuildSim master Clockwork Dragon scores >= 9400 bp & mints $i64 Automaton Patent",
		"spectacle=%dbp train=%s patent=0x%s" % [
			int(fl_master["spectacle_bp"]), String(fl_master["horology_train_tier"]), RealmRng.to_hex64(pat_iid)])

	# G2.3 Negative Control: Unlubricated gears trigger `automaton_gear_jammed` mid-parade & cannot win parade!
	var fl_jam := sim.submit_command(1, &"pageant_build_automaton_float", {
		"city_id": cid0,
		"carnival_kind": "midsummer_st_johns_eve",
		"float_kind": "mechanical_angel_choir",
		"guild_slug": "smiths",
		"lubricated": false,
		"gear_mesh_bp": 4800,
	})
	var jam_judge := sim.submit_command(1, &"pageant_judge_guild_parade", {
		"city_id": cid0,
		"carnival_kind": "midsummer_st_johns_eve",
		"float_id": int(fl_jam["float_id"]),
	})
	_check(bool(fl_jam["ok"]) and bool(fl_jam["automaton_gear_jammed"]) and String(fl_jam["event_code"]) == "automaton_gear_jammed" \
		and int(fl_jam["spectacle_bp"]) <= 3600 and (not bool(jam_judge["ok"])) \
		and String(jam_judge["error"]) == "automaton_gear_jammed_cannot_win_parade",
		"G2.3 NegControl: Unlubricated/misaligned gears trigger automaton_gear_jammed & fail parade judging",
		"event=%s spectacle=%dbp judge_err=%s" % [String(fl_jam["event_code"]), int(fl_jam["spectacle_bp"]), String(jam_judge["error"])])

	# G2.4: All 3 seasonal carnivals & all 3 float archetypes build cleanly with 100% RoT heraldry!
	var fl_cor := sim.submit_command(0, &"pageant_build_automaton_float", {
		"city_id": cid0, "carnival_kind": "royal_coronation_entry", "float_kind": "mechanical_angel_choir",
		"guild_slug": "weavers", "lubricated": true, "gear_mesh_bp": 9100,
	})
	var fl_harv := sim.submit_command(0, &"pageant_build_automaton_float", {
		"city_id": cid0, "carnival_kind": "harvest_lord_of_misrule", "float_kind": "painted_neptune_ship",
		"guild_slug": "shipwrights", "lubricated": true, "gear_mesh_bp": 9000,
	})
	_check(bool(fl_cor["ok"]) and bool(fl_harv["ok"]) and bool(fl_cor["arms_rot_ok"]) and bool(fl_harv["arms_rot_ok"]) \
		and not bool(fl_cor["automaton_gear_jammed"]) and not bool(fl_harv["automaton_gear_jammed"]),
		"G2.4: All 3 seasonal city carnivals & all 3 automaton float archetypes built with 100% RoT banners",
		"coronation=%dbp harvest=%dbp" % [int(fl_cor["spectacle_bp"]), int(fl_harv["spectacle_bp"])])

	# G2.5: Invalid args / cross-slot float ownership cleanly rejected with 0 cp drift!
	var bad_carn := sim.submit_command(0, &"pageant_build_automaton_float", {
		"city_id": cid0, "carnival_kind": "unknown_carnival", "float_kind": "gilded_clockwork_dragon",
		"guild_slug": "goldsmiths", "lubricated": true, "gear_mesh_bp": 9000,
	})
	var bad_own := sim.submit_command(1, &"pageant_judge_guild_parade", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_id": int(fl_master["float_id"]),
	})
	var acct2 := sim.audit_copper_accounting()
	_check((not bool(bad_carn["ok"])) and (not bool(bad_own["ok"])) and String(bad_own["error"]) == "float_not_owned" and bool(acct2["ok"]),
		"G2.5: Invalid carnival & cross-slot float theft rejected with exact 0 cp drift",
		"err1=%s err2=%s drift=%dcp" % [String(bad_carn["error"]), String(bad_own["error"]), int(acct2["total_drift_cp"])])

	_digest_parts.append(["g2_floats", int(fl_master["spectacle_bp"]), int(fl_jam["spectacle_bp"]), RealmRng.to_hex64(pat_iid)])


# ===================================================================== Gate G3: Pyrotechnic Chemistry & Live MatterSim Roof-Thatch Fire Safety (5 Gates)

func _gate_g3_pyrotechnic_chemistry_and_live_mattersim_fire_safety() -> void:
	print("\n[Gate G3] Siege + Mining Pyrotechnics & Live C++ MatterSim Over-River Safe vs Dry-Street Thatch Fire vs Rain Fizzle")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 135)
	ledger.join_player(0, 91200, "Master Pyrotechnist Edmund", "Goldbridge", "imperial", 6000)
	ledger.join_player(1, 91201, "Reckless Squib-Maker Hal", "Bellford", "forgefolk", 5000)

	var ssim := SiegeFortificationSim.new(WORLD_SEED)
	ssim.sync_from_chronicle(ch)
	ssim.register_slot(0, "Master Pyrotechnist Edmund", "imperial", 5000, 91200)
	var fid0 := ssim.list_fortress_ids()[0]
	ssim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid0, "action": "grant_ordnance_charter", "storage_location": "stone_royal_magazine", "keg_count": 0,
	})
	ssim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid0, "action": "store_kegs", "storage_location": "stone_royal_magazine", "keg_count": 8,
	})

	var msim := MiningFoundrySim.new(WORLD_SEED, 1440 * 135, 124)
	msim.bind_chronicle(ch)
	msim.join_slot(0, 91200, "Master Pyrotechnist Edmund", 5000, "forgefolk")
	var cl_cu := msim.prospect_and_stake(0, 0, "shallow_drift", "malachite_copper")
	var cl_fe := msim.prospect_and_stake(0, 0, "mid_gallery", "hematite_iron")

	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 135, true)
	wsim.set_weather_override("clear", "Summer", 21, 180, 210, 265, 0, 800, 0)

	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = nf

	var sim := PageantFireworksSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, ssim, msim, null, null, null, null, wsim, tsim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Pyrotechnist Edmund", "imperial", 6000, 91200)
	sim.register_slot(1, "Reckless Squib-Maker Hal", "forgefolk", 5000, 91201)

	var cid0 := sim.list_city_ids()[0]
	var cid1 := sim.list_city_ids()[1]

	# G3.1: Compound all 4 medieval pyrotechnics from live SiegeFortificationSim + MiningFoundrySim!
	var p_em := sim.submit_command(0, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "copper_emerald_star", "batch_shells": 6, "licensed_powder": true,
		"mining_claim_id": int(cl_cu["claim_id"]),
	})
	var p_gd := sim.submit_command(0, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "iron_gold_shower", "batch_shells": 6, "licensed_powder": true,
		"mining_claim_id": int(cl_fe["claim_id"]),
	})
	var p_cr := sim.submit_command(0, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "crimson_dragon_lance", "batch_shells": 4, "licensed_powder": true,
	})
	var p_cw := sim.submit_command(0, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "catherine_wheel_spinner", "batch_shells": 4, "licensed_powder": true,
	})
	var p_s1 := sim.submit_command(1, &"pageant_mix_pyrotechnics", {
		"city_id": cid1, "composition_id": "crimson_dragon_lance", "batch_shells": 4, "licensed_powder": false,
	})
	var ch_iid := int(p_em.get("pyrotechnist_charter_item_id", 0))
	var ch_it := ledger.get_item(0, ch_iid)
	_check(bool(p_em["ok"]) and bool(p_gd["ok"]) and bool(p_cr["ok"]) and bool(p_cw["ok"]) \
		and bool(p_em["used_live_siege_sim"]) and bool(p_em["used_live_mining_sim"]) \
		and ch_iid > RealmRng.MAX_JSON_SAFE_INT and ch_it != null and ch_it.promoted,
		"G3.1: Live SiegeFortificationSim + MiningFoundrySim compounded all 4 pyrotechnics & minted $i64 Master Pyrotechnist Charter",
		"emerald_bril=%dbp charter=0x%s" % [int(p_em["brilliance_bp"]), RealmRng.to_hex64(ch_iid)])

	# G3.2: Safe Over-River Barge Launch + Wet-Canvas Fire-Watch (LIVE C++ MatterSim!)
	var safe_r := sim.submit_command(0, &"pageant_launch_fireworks", {
		"city_id": cid0,
		"pyro_batch_id": int(p_em["pyro_batch_id"]),
		"launch_site": "over_river_barge",
		"wet_fire_buckets": true,
		"run_live_matter": true,
	})
	_check(bool(safe_r["ok"]) and String(safe_r["event_code"]) == "over_river_fireworks_triumph" \
		and bool(safe_r["burst_ok"]) and int(safe_r["aerial_peak_temp_dc"]) >= 6800 \
		and int(safe_r["thatch_fire_cells"]) == 0 and (not bool(safe_r["pageant_thatch_fire_outbreak"])) \
		and int(safe_r["civic_joy_delta_bp"]) == 2400 and bool(safe_r["used_live_weather_sim"]),
		"G3.2: LIVE MatterSim Safe Over-River Barge Launch + Wet Fire-Watch -> 0 thatch fires & +2400 bp Civic Joy",
		"aerial=%.1fC thatch_fires=%d joy=+%dbp" % [
			float(int(safe_r["aerial_peak_temp_dc"])) / 10.0, int(safe_r["thatch_fire_cells"]), int(safe_r["civic_joy_delta_bp"])])

	# G3.3: Negative Control 1 — Narrow Timber Thatch-Roof Street in Dry Summer Wind WITHOUT Wet Fire-Buckets!
	var fire_r := sim.submit_command(1, &"pageant_launch_fireworks", {
		"city_id": cid1,
		"pyro_batch_id": int(p_s1["pyro_batch_id"]),
		"launch_site": "narrow_thatch_street",
		"wet_fire_buckets": false,
		"run_live_matter": true,
	})
	_check(bool(fire_r["ok"]) and String(fire_r["event_code"]) == "pageant_thatch_fire_outbreak" \
		and bool(fire_r["pageant_thatch_fire_outbreak"]) and int(fire_r["thatch_fire_cells"]) > 0 \
		and int(fire_r["fire_spread_cells"]) > 0 and int(fire_r["thatch_peak_temp_dc"]) >= 4800,
		"G3.3 NegControl (LIVE MatterSim): Dry narrow-street unbucketed launch ignites real rooftop thatch fire",
		"thatch=%.1fC fire_cells=%d spread=%d" % [
			float(int(fire_r["thatch_peak_temp_dc"])) / 10.0, int(fire_r["thatch_fire_cells"]), int(fire_r["fire_spread_cells"])])

	# G3.4: Live TrialSim Prosecution (`municipal_fire_ordinance_breach`, 340 cp fine + 160 cp restitution + NoticeFeed warning!)
	var nf_s1 := nf.to_dict(1)
	var s1_notices := (nf_s1.get("toasts", []) as Array).size() + (nf_s1.get("pending_toasts", []) as Array).size() + (nf_s1.get("journal", []) as Array).size()
	var t_hist := tsim.get_slot_status(1)
	_check(bool(fire_r["used_live_trial_sim"]) and int(fire_r["fine_cp"]) == 340 and int(fire_r["restitution_cp"]) == 160 \
		and int(t_hist["completed_trials"]) >= 1 and s1_notices > 0,
		"G3.4: Live TrialSim prosecuted municipal_fire_ordinance_breach (340 cp fine + 160 cp restitution + NoticeFeed warning)",
		"verdict=%s fine=%dcp rest=%dcp trials=%d notices=%d" % [
			String(fire_r["trial_verdict"]), int(fire_r["fine_cp"]), int(fire_r["restitution_cp"]),
			int(t_hist["completed_trials"]), s1_notices])

	# G3.5: Negative Control 2 — Pouring WeatherClimateSim Rain -> LIVE MatterSim `rain_damped_firework_fizzle` (< 90C, 0 burst)!
	wsim.set_weather_override("rain", "Summer", 21, 140, 180, 145, 8600, 160, 0)
	var rain_r := sim.submit_command(0, &"pageant_launch_fireworks", {
		"city_id": cid0,
		"pyro_batch_id": int(p_gd["pyro_batch_id"]),
		"launch_site": "over_river_barge",
		"wet_fire_buckets": true,
		"run_live_matter": true,
	})
	_check(bool(rain_r["ok"]) and String(rain_r["event_code"]) == "rain_damped_firework_fizzle" \
		and (not bool(rain_r["burst_ok"])) and int(rain_r["aerial_peak_temp_dc"]) < 900 \
		and int(rain_r["thatch_fire_cells"]) == 0,
		"G3.5 NegControl (LIVE MatterSim): Pouring rain triggers rain_damped_firework_fizzle (< 90°C, 0 burst)",
		"temp=%.1fC burst=%s event=%s" % [
			float(int(rain_r["aerial_peak_temp_dc"])) / 10.0, str(rain_r["burst_ok"]), String(rain_r["event_code"])])

	_digest_parts.append([
		"g3_matter",
		int(safe_r["aerial_peak_temp_dc"]),
		int(safe_r["thatch_fire_cells"]),
		int(fire_r["thatch_peak_temp_dc"]),
		int(fire_r["fire_spread_cells"]),
		int(rain_r["aerial_peak_temp_dc"]),
		int(fire_r["fine_cp"]),
	])


# ===================================================================== Gate G4: Citywide Morale, Troupe +40%, Luthier, Viticulture & Trophies (4 Gates)

func _gate_g4_citywide_morale_troupe_luthier_viticulture_and_trophies() -> void:
	print("\n[Gate G4] Grand Pageant Parade -> Live Troupe +40% Box-Office, Luthier Fanfare, Viticulture Demand, -1800 bp Unrest & $i64 Trophies")
	var ch := _make_live_chronicle(163)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 135)
	ledger.join_player(0, 91300, "Guildmaster Clarissa", "Goldbridge", "imperial", 8000)

	var hsim := HorologyBellSim.new(WORLD_SEED, 1440 * 135, 124)
	hsim.bind_chronicle(ch)
	hsim.join_slot(0, 91300, "Guildmaster Clarissa", 5000)
	var clk_r := hsim.commission_clock(0, 0, "astronomical_epicycle_grand", 9600, null, ledger)

	var gsim := CraftGuildSim.new(WORLD_SEED, 1440 * 135, 124)
	gsim.anchor_guilds_to_chronicle(ch)
	gsim.join_slot(0, 91300, "Guildmaster Clarissa", 5000)
	gsim.enroll_apprentice(0, gsim.get_guild_id_by_slug("goldsmiths"), ledger)

	# Live TravellingTroupeSim baseline show vs post-pageant +40% carnival box-office surge!
	var trp_sim := TravellingTroupeSim.new(WORLD_SEED, 1440 * 135)
	trp_sim.sync_from_chronicle(ch)
	trp_sim.join_slot(0, 91300, "Guildmaster Clarissa", 4000, "imperial")
	var trp_sid := trp_sim.list_settlement_ids()[0]
	var trp_ch := trp_sim.submit_command(0, &"troupe_charter_company", {"troupe_name": "Sun-Dragon Revelers", "home_settlement_id": trp_sid})
	var tid := int(trp_ch["troupe_id"])
	var sc_r := trp_sim.submit_command(0, &"troupe_compose_script", {"troupe_id": tid, "genre": "miracle_morality"})
	var sc_id := int(sc_r["script_id"])
	var perf_before := trp_sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": trp_sid, "venue_kind": "open_air_wagon",
	})
	var box_before := int(perf_before["gross_box_office_cp"])

	# Live LuthierOrganSim concert lute fanfare!
	var lsim := LuthierOrganSim.new(WORLD_SEED, 1440 * 135, 124)
	lsim.attach_item_ledger(ledger)
	lsim.bind_chronicle(ch)
	lsim.join_slot(0, 91300, "Guildmaster Clarissa", 5000)
	var aid_l := lsim.list_atelier_ids()[0]
	var tw_r := lsim.harvest_and_season_tonewood(0, aid_l, 0, "alpine_spruce", 4, 10)
	lsim.build_string_instrument(0, aid_l, int(tw_r["tonewood_lot_id"]), "pearwood_lute", 5)

	# Live ViticultureSim spiced-wine appellation!
	var vsim := ViticultureSim.new(WORLD_SEED, 1440 * 135, 124)
	vsim.bind_chronicle(ch)
	var app_id := vsim.list_appellation_ids()[0]
	var wine_idx_before := int(vsim.get_appellation(app_id)["wine_index_bp"])

	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 135, true)
	wsim.set_weather_override("clear", "Summer", 21, 90, 210, 235, 0, 800, 0)

	var sim := PageantFireworksSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, hsim, null, null, trp_sim, lsim, vsim, gsim, wsim, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Guildmaster Clarissa", "imperial", 8000, 91300)

	var cid0 := sim.list_city_ids()[0]
	var unrest_before := int(sim.get_city(cid0)["unrest_bp"])

	# Build master dragon float + mix licensed copper emerald fireworks + safe over-river launch + judge parade!
	var fl_r := sim.submit_command(0, &"pageant_build_automaton_float", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_kind": "gilded_clockwork_dragon",
		"guild_slug": "goldsmiths", "lubricated": true, "gear_mesh_bp": 9500, "horology_clock_id": int(clk_r["clock_id"]),
	})
	var py_r := sim.submit_command(0, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "copper_emerald_star", "batch_shells": 4, "licensed_powder": true,
	})
	sim.submit_command(0, &"pageant_launch_fireworks", {
		"city_id": cid0, "pyro_batch_id": int(py_r["pyro_batch_id"]), "launch_site": "over_river_barge",
		"wet_fire_buckets": true, "run_live_matter": true,
	})
	var judge_r := sim.submit_command(0, &"pageant_judge_guild_parade", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_id": int(fl_r["float_id"]),
		"troupe_id": tid, "appellation_id": app_id,
	})

	var crown_iid := int(judge_r.get("golden_crown_trophy_item_id", 0))
	var crown_it := ledger.get_item(0, crown_iid)
	_check(bool(judge_r["ok"]) and bool(judge_r["used_live_luthier_sim"]) \
		and int(judge_r["spectacle_bp"]) >= 9400 \
		and crown_iid > RealmRng.MAX_JSON_SAFE_INT and crown_it != null and crown_it.promoted,
		"G4.1: Grand Pageant integrates live LuthierOrganSim fanfare & crowns $i64 Golden Pageant Crown Trophy",
		"spectacle=%dbp crown=0x%s prize=%dcp" % [int(judge_r["spectacle_bp"]), RealmRng.to_hex64(crown_iid), int(judge_r["prize_cp"])])

	# G4.2: Verify live TravellingTroupeSim +40% box-office surge by staging the SAME show post-pageant!
	var perf_after := trp_sim.submit_command(0, &"troupe_stage_performance", {
		"troupe_id": tid, "script_id": sc_id, "settlement_id": trp_sid, "venue_kind": "open_air_wagon",
	})
	var box_after := int(perf_after["gross_box_office_cp"])
	var trp_after := trp_sim.get_troupe(tid)
	_check(bool(judge_r["used_live_troupe_sim"]) and int(judge_r["troupe_box_office_boost_bp"]) == 4000 \
		and int(trp_after["masterwork_box_bonus_bp"]) >= 4000 and box_after > box_before \
		and (box_after * 100) >= (box_before * 130),
		"G4.2: Live TravellingTroupeSim carnival box-office surged +40% (+4000 bp) end-to-end",
		"box_before=%dcp box_after=%dcp bonus_bp=+%d" % [box_before, box_after, int(trp_after["masterwork_box_bonus_bp"])])

	# G4.3: Verify live ViticultureSim spiced-wine festival demand boost + Fire-Watch barge audit!
	var wine_idx_after := int(vsim.get_appellation(app_id)["wine_index_bp"])
	var audit_r := sim.submit_command(0, &"pageant_audit_fire_watch", {
		"city_id": cid0, "action": "inspect_barge_readiness", "accused_slot": 0,
	})
	_check(bool(judge_r["used_live_viticulture_sim"]) and wine_idx_after > wine_idx_before \
		and int(judge_r["viticulture_demand_boost_bp"]) == 3500 \
		and bool(audit_r["ok"]) and bool(audit_r["compliant"]),
		"G4.3: Live ViticultureSim spiced-wine index lifted & Fire-Watch barge readiness certified",
		"wine_idx=%d->%d demand=+%dbp audit=%s" % [wine_idx_before, wine_idx_after, int(judge_r["viticulture_demand_boost_bp"]), String(audit_r["event_code"])])

	# G4.4: Verify exact -1800 bp unrest drop + all 3 promoted $i64 ItemLedger trophies + exact 0 cp drift!
	var s0 := sim.get_slot_state(0)
	var pat_iid := int(s0["automaton_patent_item_id"])
	var pyc_iid := int(s0["pyrotechnist_charter_item_id"])
	var acct := sim.audit_copper_accounting()
	_check(int(judge_r["unrest_delta_bp"]) == -1800 and int(sim.get_city(cid0)["unrest_bp"]) == unrest_before - 1800 \
		and ledger.get_item(0, crown_iid) != null and ledger.get_item(0, pyc_iid) != null and ledger.get_item(0, pat_iid) != null \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G4.4: Exact -1800 bp unrest drop, all 3 promoted $i64 trophies verified & exact 0 cp accounting drift",
		"unrest=%d->%d trophies=3/3 drift=%dcp" % [unrest_before, int(sim.get_city(cid0)["unrest_bp"]), int(acct["total_drift_cp"])])

	_digest_parts.append([
		"g4_parade",
		int(judge_r["spectacle_bp"]),
		box_before,
		box_after,
		wine_idx_after - wine_idx_before,
		int(judge_r["unrest_delta_bp"]),
		RealmRng.to_hex64(crown_iid),
	])


# ===================================================================== Gate G5: 2P GameSession Isolation, Format-3 .rlmsav & Hygiene (7 Gates)

func _gate_g5_2p_gamesession_isolation_format3_i64_and_hygiene() -> void:
	print("\n[Gate G5] 2P Co-op GameSession/CommandBus Isolation, Lossless $i64 Format-3 .rlmsav & Static Hygiene")
	var session := GameSession.new(WORLD_SEED, "pageants-coop-test", true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 124, 1440 * 135)
	var sim := PageantFireworksSim.new(WORLD_SEED)
	sim.attach_subsystems(session.notice_feed, ledger)
	session.register_subsystem("pageant_fireworks", sim)
	session.register_subsystem("item_ledger", ledger)

	var s0_idx := session.join_slot(91500, 7101, 0)
	var s1_idx := session.join_slot(91501, 7102, 1)

	var dispatched_box := [0]
	session.bus.sim_sink = func(cmd: GameCommand) -> void:
		var r := sim.execute_command(cmd)
		if bool(r.get("ok", false)):
			dispatched_box[0] = int(dispatched_box[0]) + 1

	var cid0 := sim.list_city_ids()[0]
	var cid1 := sim.list_city_ids()[1]

	# Slot 0 executes via canonical GameCommand / CommandBus
	var c0 := GameCommand.make(91500, &"pageant_build_automaton_float", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_kind": "gilded_clockwork_dragon",
		"guild_slug": "goldsmiths", "lubricated": true, "gear_mesh_bp": 9600,
	}, s0_idx, 1)
	var c1 := GameCommand.make(91500, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "copper_emerald_star", "batch_shells": 4, "licensed_powder": true,
	}, s0_idx, 2)
	var err_c0 := session.bus.submit(c0)
	var err_c1 := session.bus.submit(c1)
	session.bus.flush()

	# Cross-slot spoofing check: Slot 1 tries to submit as Slot 0's actor_id -> CommandBus MUST reject!
	var spoof_cmd := GameCommand.make(91500, &"pageant_mix_pyrotechnics", {
		"city_id": cid0, "composition_id": "iron_gold_shower", "batch_shells": 2, "licensed_powder": true,
	}, s1_idx, 1)
	var spoof_err := session.bus.submit(spoof_cmd)

	# Snapshot Slot 0 hash, then mutate Slot 1 heavily -> Slot 0 MUST stay bit-identical (`0` leakage!)
	var s0_hash_before := sim.slot_hash(s0_idx)
	var c2 := GameCommand.make(91501, &"pageant_build_automaton_float", {
		"city_id": cid1, "carnival_kind": "harvest_lord_of_misrule", "float_kind": "painted_neptune_ship",
		"guild_slug": "shipwrights", "lubricated": false, "gear_mesh_bp": 4200,
	}, s1_idx, 1)
	var c3 := GameCommand.make(91501, &"pageant_mix_pyrotechnics", {
		"city_id": cid1, "composition_id": "catherine_wheel_spinner", "batch_shells": 3, "licensed_powder": true,
	}, s1_idx, 2)
	session.bus.submit(c2)
	session.bus.submit(c3)
	session.bus.flush()

	var s0_hash_after := sim.slot_hash(s0_idx)
	_check(s0_idx == 0 and s1_idx == 1 and err_c0 == "" and err_c1 == "" and spoof_err != "" \
		and int(dispatched_box[0]) == 4 and s0_hash_before == s0_hash_after \
		and sim.slot_hash(s0_idx) != sim.slot_hash(s1_idx),
		"G5.1: 2P Co-op GameSession/CommandBus strict slot isolation (0 leakage & spoof rejected)",
		"dispatched=%d s0_unchanged=%s spoof_err=%s" % [int(dispatched_box[0]), str(s0_hash_before == s0_hash_after), spoof_err])

	# Judge Slot 0's parade so Slot 0 holds all 3 high-bit $i64 trophies before save round-trip!
	var s0_st := sim.get_slot_state(0)
	var s0_fid := int((s0_st["owned_float_ids"] as Array)[0])
	sim.submit_command(0, &"pageant_judge_guild_parade", {
		"city_id": cid0, "carnival_kind": "midsummer_st_johns_eve", "float_id": s0_fid,
	})

	# G5.2: Exact $i64 copper conservation audit across full 2P session (`0 cp` drift!)
	var acct := sim.audit_copper_accounting()
	_check(bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G5.2: Exact $i64 copper conservation across 2P session (0 cp drift)",
		"init=%dcp cur=%dcp drift=%dcp" % [int(acct["initial_total_cp"]), int(acct["current_total_cp"]), int(acct["total_drift_cp"])])

	# G5.3: Lossless $i64 export_state_dict() / import_state_dict() bit-identical SHA-256!
	var orig_hash := sim.state_hash()
	var s0_full := sim.get_slot_state(0)
	var crown_iid := int(s0_full["golden_crown_trophy_item_id"])
	var charter_iid := int(s0_full["pyrotechnist_charter_item_id"])
	var patent_iid := int(s0_full["automaton_patent_item_id"])
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var sim2 := PageantFireworksSim.new(1)
	var imp_r := sim2.import_state_dict(parsed_r.get("value", {}), true)
	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and cid0 > RealmRng.MAX_JSON_SAFE_INT and s0_fid > RealmRng.MAX_JSON_SAFE_INT \
		and crown_iid > RealmRng.MAX_JSON_SAFE_INT and charter_iid > RealmRng.MAX_JSON_SAFE_INT \
		and int(sim2.get_slot_state(0)["golden_crown_trophy_item_id"]) == crown_iid \
		and int(sim2.get_slot_state(0)["pyrotechnist_charter_item_id"]) == charter_iid \
		and int(sim2.get_slot_state(0)["automaton_patent_item_id"]) == patent_iid,
		"G5.3: Lossless $i64 export_state_dict/import_state_dict bit-identical & high-bit IDs preserved",
		"hash=%s city=0x%s crown=0x%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(cid0), RealmRng.to_hex64(crown_iid)])

	# G5.4: Tampered snapshot checksum cleanly rejected!
	var bad_snap := snap.duplicate(true)
	bad_snap["municipal_treasury_cp"] = int(bad_snap["municipal_treasury_cp"]) + 777
	var bad_imp := PageantFireworksSim.new(1).import_state_dict(bad_snap, true)
	_check((not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G5.4: Tampered export_state_dict checksum cleanly rejected",
		"err=%s" % String(bad_imp["error"]))

	# G5.5: SaveGame Format-3 .rlmsav binary envelope round-trip (`$i64` wire tags verified)!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := PageantFireworksSim.unpack_format3_envelope(env_bytes)
	var restored: PageantFireworksSim = unp_r.get("sim", null)
	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64,
		"G5.5: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified, bit-identical SHA-256)",
		"bytes=%d $i64=%s hash=%s" % [env_bytes.size(), str(found_i64), orig_hash.substr(0, 16)])

	# G5.6: Corrupt magic header & corrupt payload CRC cleanly rejected!
	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := PageantFireworksSim.unpack_format3_envelope(bad_magic)
	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := PageantFireworksSim.unpack_format3_envelope(bad_crc)
	_check((not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G5.6: Corrupt Format-3 .rlmsav magic header & corrupt CRC cleanly rejected",
		"bad_magic=%s bad_crc=%s" % [String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G5.7: Static Hygiene Scan across ALL scripts under game/world/pageants/**
	var files := _list_gd_files("res://world/pageants")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict|save_" + "state|load_" + "state)\\s*\\(")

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
		"G5.7 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g5_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(crown_iid), RealmRng.to_hex64(charter_iid)])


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
	var surf_count := 0
	for ch: Dictionary in chunks:
		var m: ArrayMesh = ch.get("mesh", null)
		if m != null:
			surf_count += m.get_surface_count()
	return {"ok": surf_count > 0, "surfaces": surf_count}
