extends SceneTree
## Integrated Headless 30-Gate Suite for Medieval Siege-Mining Sappers, Acoustic Counter-Tunnels,
## Boiling-Oil Murder-Holes, Black-Powder Petards & Castle Fortification Engineering
## (`game/combat/fortifications/`).
##
## Run TWICE for 100% bit-identical SHA-256 FORTIFICATION_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://combat/fortifications/tests/test_siege_fortifications_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 8901890189018901  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 149) -> Object:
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
	print("=== REALMGDX SIEGE SAPPERS, ACOUSTIC COUNTER-TUNNELS, BOILING-OIL MURDER-HOLES & FORTIFICATIONS 30-GATE SUITE ===")

	SiegeFortificationSim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_cathedral_masonry_merc_moat_and_collapse()
	_gate_g3_mining_live_mattersim_dry_blast_vs_wet_misfire()
	_gate_g4_acoustic_counter_tunnel_and_smoke_bellows()
	_gate_g5_live_mattersim_murder_hole_boiling_oil_vs_cold_oil()
	_gate_g6_crown_saltpeter_monopoly_charter_and_hoarding_trial()
	_gate_g7_2p_gamesession_isolation_format3_i64_and_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("FORTIFICATION_DIGEST=%s" % digest)
	print("=== SIEGE FORTIFICATIONS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas (9 Gates)

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Siege Fortification Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in SiegeFortificationSim.FORTIFICATION_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_missing := CommandOps.check_args(&"fort_dig_or_fire_sapper_mine", {"fortress_id": 1, "action": "dig_gallery"})
	var bad_type := CommandOps.check_args(&"fort_heat_murder_hole_oil", {"fortress_id": "bad_int", "action": "pour_on_ram", "target_temp_dc": 2400})
	_check(cmds_ok and SiegeFortificationSim.FORTIFICATION_COMMANDS.size() == 5 and bad_missing != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Fortification CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [SiegeFortificationSim.FORTIFICATION_COMMANDS.size(), bad_missing, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true

	var arms_garrison := HeraldryGenerator.generate_arms(WORLD_SEED, 891, "imperial", {
		"division": "quarterly", "field_primary": "gules", "field_secondary": "or",
		"charge": "tower", "charge_tincture": "sable", "entity_name": "Ironmarch Border Garrison",
	})
	var arms_ordnance := HeraldryGenerator.generate_arms(WORLD_SEED, 892, "imperial", {
		"division": "chevron", "field_primary": "azure", "field_secondary": "argent",
		"charge": "crown", "charge_tincture": "gules", "entity_name": "Royal Master of Ordnance",
	})
	var arms_sapper := HeraldryGenerator.generate_arms(WORLD_SEED, 893, "forgefolk", {
		"division": "saltire", "field_primary": "sable", "field_secondary": "or",
		"charge": "anvil", "charge_tincture": "gules", "entity_name": "Sapper Counter-Mine Corps",
	})

	for i in FortificationVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = FortificationVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := FortificationVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 8901 + i * 37,
				"facing": fac,
				"arms": arms_garrison,
				"arms_ordnance": arms_ordnance,
				"arms_sapper": arms_sapper,
			})
			var pad := _make_padded_volume(plan["lot_size"], FortificationVoxelBuilder.GROUND_PAD_DEPTH)
			var res := FortificationVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		var p_a := FortificationVoxelBuilder.plan_for({
			"diorama_id": did, "seed": 8901 + i * 37,
			"arms": arms_garrison, "arms_ordnance": arms_ordnance, "arms_sapper": arms_sapper,
		})
		var pad_a := _make_padded_volume(p_a["lot_size"], FortificationVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := FortificationVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], FortificationVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := FortificationVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-40s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	var audit_pal := FortificationVoxelBuilder.audit_palette(FortificationVoxelBuilder.make_fortification_palette())
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and float(audit_pal["cloth_roughness"]) >= 0.85 and float(audit_pal["cloth_metallic"]) == 0.0,
		"G1.6: All 16 fortification builds verified — shared palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 rough=%.2f metal=%.1f cloth_ids=%d" % [
			total_builds, max_pal, float(audit_pal["cloth_roughness"]),
			float(audit_pal["cloth_metallic"]), int(audit_pal["cloth_ids"])])

	# Negative Controls: injected floater, lot overflow & swaying Royal Ordnance banner MUST be caught!
	var nc_p := FortificationVoxelBuilder.plan_for({"diorama_id": &"royal_saltpeter_and_petard_magazine", "seed": 8999, "arms": arms_garrison})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], FortificationVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := FortificationVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var stone_id: int = pal.groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 60, nc_o.y + 82, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 18, nc_o.z + 24, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"her_gules"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.40
	var bad_audit := FortificationVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying Royal Ordnance cloth banner violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle, Cathedral Masonry, Merc Sappers, Wet Moat & Cave-In (4 Gates)

func _gate_g2_chronicle_cathedral_masonry_merc_moat_and_collapse() -> void:
	print("\n[Gate G2] Live Chronicle Castles, CathedralMegaprojectSim Masonry Tiers, MercenaryCompanySim Sappers, Wet Moat Flood & Unshored Collapse")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 119, 1440 * 18)
	ledger.join_player(0, 89100, "Master Engineer Godfrey", "Ironmarch", "imperial", 6000)
	ledger.join_player(1, 89101, "Reckless Sapper Dirk", "Cragspire", "forgefolk", 4000)

	var csim := CathedralMegaprojectSim.new(WORLD_SEED, 1440 * 18, 119)
	csim.sync_from_chronicle(ch)
	var msim := MercenaryCompanySim.new(WORLD_SEED, 1440 * 18)
	msim.sync_from_chronicle(ch)
	msim.join_slot(0, 89100, "Master Engineer Godfrey", 5000)
	var comp_r := msim.charter_company(0, {"company_name": "Iron Mole Sappers", "culture_id": "forgefolk", "pikemen": 4, "crossbowmen": 4, "heavy_lancers": 0, "sappers": 12})

	var sim := SiegeFortificationSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, csim, msim, null, null)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master Engineer Godfrey", "imperial", 6000, 89100)
	sim.register_slot(1, "Reckless Sapper Dirk", "forgefolk", 4000, 89101)

	var rot_ok := true
	for fid: int in sim.list_fortress_ids():
		var ft := sim.get_fortress(fid)
		if not bool(HeraldryGenerator.validate_arms(ft["arms"] as Dictionary)["rule_of_tincture_ok"]):
			rot_ok = false
	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["fortress_count"]) >= 4 and rot_ok,
		"G2.1: Bound live Chronicle border castles & frontier keeps with 100% RoT Royal Ordnance heraldry",
		"fortresses=%d rot=%s" % [int(sync_r["fortress_count"]), str(rot_ok)])

	# G2.2: Concentric Fortification Tiers coupled to live CathedralMegaprojectSim (palisade < rubble < dressed_ashlar < star_angle_barbican!)
	var fid0 := sim.list_fortress_ids()[0]
	var u1 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid0, "grade_id": "timber_palisade", "moat_kind": "dry_ditch"})
	var u2 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid0, "grade_id": "rubble_curtain", "moat_kind": "dry_ditch"})
	var u3 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid0, "grade_id": "dressed_ashlar_bastion", "moat_kind": "dry_ditch"})
	var u4 := sim.submit_command(0, &"fort_fortify_curtain", {"fortress_id": fid0, "grade_id": "star_angle_barbican", "moat_kind": "water_filled_moat"})
	var deed_iid := int(u4.get("star_bastion_deed_item_id", 0))
	var deed_it := ledger.get_item(0, deed_iid)
	_check(bool(u1["ok"]) and bool(u2["ok"]) and bool(u3["ok"]) and bool(u4["ok"]) \
		and bool(u4["used_live_cathedral_sim"]) \
		and int(u1["masonry_strength_bp"]) < int(u2["masonry_strength_bp"]) \
		and int(u2["masonry_strength_bp"]) < int(u3["masonry_strength_bp"]) \
		and int(u3["masonry_strength_bp"]) < int(u4["masonry_strength_bp"]) \
		and deed_iid > RealmRng.MAX_JSON_SAFE_INT and deed_it != null and deed_it.promoted,
		"G2.2: Live CathedralMegaprojectSim masonry tiers strictly scale & mint $i64 Star-Bastion Fortification Deed",
		"tiers=%d<%d<%d<%d deed=0x%s" % [
			int(u1["masonry_strength_bp"]), int(u2["masonry_strength_bp"]),
			int(u3["masonry_strength_bp"]), int(u4["masonry_strength_bp"]), RealmRng.to_hex64(deed_iid)])

	# G2.3: Live MercenaryCompanySim Sapper Company + Wet Moat Shallow-Mine Flooding (`moat_seepage_flooded`)!
	var wet_fid := sim.fortress_id_for_moat("water_filled_moat")
	var dry_fid := sim.fortress_id_for_moat("dry_ditch")
	var dig_merc := sim.submit_command(0, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": dry_fid, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 3,
		"merc_company_id": int(comp_r["company_id"]), "depth_m": 8,
	})
	var dig_flood := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": wet_fid, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 2, "depth_m": 8,
	})
	_check(bool(dig_merc["ok"]) and bool(dig_merc["used_live_merc_sim"]) and int(dig_merc["sapper_crew_count"]) == 12 \
		and (not bool(dig_flood["ok"])) and String(dig_flood["error"]) == "moat_seepage_flooded" \
		and int(sim.get_slot_state(1)["moat_floods_suffered"]) == 1,
		"G2.3: Live MercenaryCompanySim sappers dig dry gallery & wet moat floods shallow mine (moat_seepage_flooded)",
		"merc_sappers=%d flood_err=%s" % [int(dig_merc["sapper_crew_count"]), String(dig_flood["error"])])

	# G2.4 NegControl: Unshored sapper tunnel collapses (`tunnel_cave_in_collapse`)!
	var dig_collapse := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": dry_fid, "action": "dig_gallery", "shored_timber": false, "powder_kegs": 2, "depth_m": 9,
	})
	_check((not bool(dig_collapse["ok"])) and String(dig_collapse["error"]) == "tunnel_cave_in_collapse" \
		and int(sim.get_slot_state(1)["tunnel_collapses_suffered"]) == 1,
		"G2.4 NegControl: Unshored sapper tunnel triggers tunnel_cave_in_collapse abort",
		"error=%s collapses=%d" % [String(dig_collapse["error"]), int(sim.get_slot_state(1)["tunnel_collapses_suffered"])])

	_digest_parts.append(["g2_masonry_moat", sim.state_hash(), RealmRng.to_hex64(deed_iid)])


# ===================================================================== Gate G3: MiningFoundrySim + Live MatterSim Dry Blast (>= 680C) vs Wet Misfire (< 90C) (4 Gates)

func _gate_g3_mining_live_mattersim_dry_blast_vs_wet_misfire() -> void:
	print("\n[Gate G3] Live MiningFoundrySim + WeatherClimateSim + Live C++ MatterSim Dry Sapper Blast (>= 680C) vs Wet Powder Misfire (< 90C)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var mining := MiningFoundrySim.new(WORLD_SEED, 1440 * 18, 119)
	mining.bind_chronicle(ch)
	mining.join_slot(0, 89200, "Chief Sapper Godfrey", 5000, "forgefolk")
	var claim_r := mining.prospect_and_stake(0, 0, "mid_gallery", "coal_seam")

	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 18, true)
	wsim.set_weather_override("clear", "Summer", 13, 60, 180, 220, 0, 800, 0)

	var sim := SiegeFortificationSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, mining, null, null, wsim, null)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Chief Sapper Godfrey", "forgefolk", 5000, 89200)
	sim.register_slot(1, "Damp Sapper Wat", "hearthfolk", 4000, 89201)

	var fid_dry := sim.fortress_id_for_moat("dry_ditch")
	var fid_rain := sim.list_fortress_ids()[2]

	# G3.1: Dig timber-shored gallery coupled to live MiningFoundrySim mineral/pit-prop claim!
	var dig0 := sim.submit_command(0, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_dry, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 4,
		"mining_claim_id": int(claim_r["claim_id"]), "depth_m": 10,
	})
	_check(bool(dig0["ok"]) and bool(dig0["used_live_mining_sim"]) and bool(dig0["shored_timber"]),
		"G3.1: Timber-shored sapper undermine gallery coupled to live MiningFoundrySim claim",
		"mine=0x%s kegs=%d" % [RealmRng.to_hex64(int(dig0["mine_id"])).substr(0, 10), int(dig0["powder_kegs"])])

	# G3.2: Live C++ MatterSim Dry Prop-Firing & 75/15/10 Petard Blast (>= 680.0°C -> wall_breached = true!)
	var blast0 := sim.submit_command(0, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_dry, "action": "fire_mine", "shored_timber": true, "powder_kegs": 4,
		"mine_id": int(dig0["mine_id"]), "run_live_matter": true,
	})
	_check(bool(blast0["ok"]) and bool(blast0["ignited"]) \
		and int(blast0["peak_temp_dc"]) >= SiegeFortificationSim.MINE_BLAST_MIN_DC \
		and int(blast0["fire_cells"]) > 0 \
		and bool(blast0["wall_breached"]) \
		and int(blast0["wall_after_bp"]) < int(blast0["wall_before_bp"]) - 5000,
		"G3.2: Live C++ MatterSim dry prop-firing & 75/15/10 petard blast >= 680C breaches curtain bastion!",
		"peak=%.1fC fire=%d wall=%d->%dbp breached=%s" % [
			float(blast0["peak_temp_dc"]) / 10.0, int(blast0["fire_cells"]),
			int(blast0["wall_before_bp"]), int(blast0["wall_after_bp"]), str(blast0["wall_breached"])])

	# G3.3 NegControl: Live WeatherClimateSim heavy rainstorm saturates powder train -> wet_powder_misfire (< 90C, 0 damage!)
	wsim.set_weather_override("storm", "Autumn", 15, 220, 90, 85, 9400, 120, 0)
	var dig_rain := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_rain, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 4, "depth_m": 8,
	})
	var misfire_rain := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_rain, "action": "fire_mine", "shored_timber": true, "powder_kegs": 4,
		"mine_id": int(dig_rain["mine_id"]), "run_live_matter": true,
	})
	_check(bool(misfire_rain["ok"]) and bool(misfire_rain["used_live_weather_sim"]) \
		and String(misfire_rain["event_code"]) == "wet_powder_misfire" \
		and (not bool(misfire_rain["ignited"])) \
		and int(misfire_rain["peak_temp_dc"]) < SiegeFortificationSim.WET_MISFIRE_MAX_DC \
		and int(misfire_rain["fire_cells"]) == 0 \
		and int(misfire_rain["wall_damage_bp"]) == 0 \
		and (not bool(misfire_rain["wall_breached"])),
		"G3.3 NegControl: Live WeatherClimateSim storm triggers wet_powder_misfire (< 90C, 0 fire, 0 wall damage!)",
		"peak=%.1fC fire=%d dmg=%dbp weather=%s" % [
			float(misfire_rain["peak_temp_dc"]) / 10.0, int(misfire_rain["fire_cells"]),
			int(misfire_rain["wall_damage_bp"]), String(misfire_rain["weather_state"])])

	# G3.4 NegControl: Damp groundwater seepage under clear sky ALSO triggers wet_powder_misfire (< 90C, 0 damage!)
	wsim.set_weather_override("clear", "Summer", 13, 40, 180, 210, 0, 800, 0)
	var dig_seep := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_rain, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 3, "depth_m": 12,
	})
	var misfire_seep := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid_rain, "action": "fire_mine", "shored_timber": true, "powder_kegs": 3,
		"mine_id": int(dig_seep["mine_id"]), "force_damp_seepage": true, "run_live_matter": true,
	})
	_check(String(misfire_seep["event_code"]) == "wet_powder_misfire" \
		and int(misfire_seep["peak_temp_dc"]) < SiegeFortificationSim.WET_MISFIRE_MAX_DC \
		and int(misfire_seep["wall_damage_bp"]) == 0,
		"G3.4 NegControl: Subterranean groundwater seepage triggers wet_powder_misfire (< 90C, 0 damage)",
		"peak=%.1fC dmg=%dbp" % [float(misfire_seep["peak_temp_dc"]) / 10.0, int(misfire_seep["wall_damage_bp"])])

	_digest_parts.append(["g3_mattersim_blast", sim.state_hash(), int(blast0["peak_temp_dc"]), int(misfire_rain["peak_temp_dc"])])


# ===================================================================== Gate G4: Acoustic Counter-Tunnel & Live MatterSim Smoke-Bellows (3 Gates)

func _gate_g4_acoustic_counter_tunnel_and_smoke_bellows() -> void:
	print("\n[Gate G4] Acoustic Water-Bowl & Parchment Pea-Drum Detection + Live MatterSim Smoke-Bellows Interception")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var sim := SiegeFortificationSim.new(WORLD_SEED)
	sim.attach_subsystems(nf)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Castle Castellan", "imperial", 4500, 89300)
	sim.register_slot(1, "Enemy Sapper Captain", "forgefolk", 4500, 89301)

	var fid := sim.fortress_id_for_moat("dry_ditch")

	# G4.1: Install Dual Bronze Water-Bowl & Parchment Pea-Drum vault; quiet sweep detects NO ripples!
	var inst := sim.submit_command(0, &"fort_deploy_counter_tunnel", {
		"fortress_id": fid, "action": "install_listening_vault", "listening_device": "dual_bowl_and_drum",
	})
	var quiet := sim.submit_command(0, &"fort_deploy_counter_tunnel", {
		"fortress_id": fid, "action": "listen_acoustic", "listening_device": "dual_bowl_and_drum",
	})
	_check(bool(inst["ok"]) and bool(quiet["ok"]) and (not bool(quiet["acoustic_ripple_detected"])) and int(quiet["vibration_bp"]) == 0,
		"G4.1: Quiet listening vault registers 0 acoustic ripples when no enemy sappers are digging",
		"vib=%dbp detected=%s" % [int(quiet["vibration_bp"]), str(quiet["acoustic_ripple_detected"])])

	# G4.2: Enemy Slot 1 digs timber-shored sapper tunnel -> Bronze Water-Bowl & Parchment Pea-Drum detect ripples!
	var enemy_dig := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 4, "depth_m": 8,
	})
	var detect := sim.submit_command(0, &"fort_deploy_counter_tunnel", {
		"fortress_id": fid, "action": "listen_acoustic", "listening_device": "dual_bowl_and_drum",
	})
	_check(bool(enemy_dig["ok"]) and bool(detect["ok"]) and bool(detect["acoustic_ripple_detected"]) \
		and int(detect["detected_mine_id"]) == int(enemy_dig["mine_id"]) \
		and int(detect["vibration_bp"]) >= SiegeFortificationSim.ACOUSTIC_DETECT_THRESHOLD_BP,
		"G4.2: Bronze Water-Bowl & Parchment Pea-Drum detect sapper pick-strokes (acoustic_ripple_detected = true)",
		"vib=%dbp mine=0x%s" % [int(detect["vibration_bp"]), RealmRng.to_hex64(int(detect["detected_mine_id"])).substr(0, 10)])

	# G4.3: Defenders pump live C++ MatterSim Sulfur-Brimstone Smoke-Bellows -> sappers_intercepted_smoked = true, wall saved intact!
	var smoke := sim.submit_command(0, &"fort_deploy_counter_tunnel", {
		"fortress_id": fid, "action": "intercept_smoke_bellows", "listening_device": "dual_bowl_and_drum",
		"run_live_matter": true,
	})
	var retry_fire := sim.submit_command(1, &"fort_dig_or_fire_sapper_mine", {
		"fortress_id": fid, "action": "fire_mine", "shored_timber": true, "powder_kegs": 4,
		"mine_id": int(enemy_dig["mine_id"]),
	})
	_check(bool(smoke["ok"]) and bool(smoke["sappers_intercepted_smoked"]) and int(smoke["smoke_cells"]) >= 8 \
		and (not bool(smoke["wall_breached"])) and int(smoke["wall_integrity_bp"]) == SiegeFortificationSim.BPS_SCALE \
		and (not bool(retry_fire["ok"])),
		"G4.3: Live C++ MatterSim Sulfur Smoke-Bellows intercepts sappers & saves castle curtain wall intact!",
		"smoke_cells=%d wall=%dbp breached=%s" % [int(smoke["smoke_cells"]), int(smoke["wall_integrity_bp"]), str(smoke["wall_breached"])])

	_digest_parts.append(["g4_counter_smoke", sim.state_hash(), int(smoke["smoke_cells"])])


# ===================================================================== Gate G5: Live MatterSim Boiling-Oil Murder-Hole (>= 220C) vs Cold Oil (< 45C) (3 Gates)

func _gate_g5_live_mattersim_murder_hole_boiling_oil_vs_cold_oil() -> void:
	print("\n[Gate G5] Live C++ MatterSim Gatehouse Murder-Hole Boiling Oil (>= 220C -> -80% Ram) vs Cold Oil (< 45C -> 0%)")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var sim := SiegeFortificationSim.new(WORLD_SEED)
	sim.attach_subsystems(nf)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Barbican Commander", "imperial", 4500, 89400)

	var fid_hot := sim.list_fortress_ids()[0]
	var fid_cold := sim.list_fortress_ids()[1]

	# G5.1: Heat iron machicolation cauldron over brick brazier to 245.0°C (2450 dc >= 2200 dc)!
	var heat := sim.submit_command(0, &"fort_heat_murder_hole_oil", {
		"fortress_id": fid_hot, "action": "heat_cauldron", "target_temp_dc": 2450,
	})
	_check(bool(heat["ok"]) and bool(heat["cauldron_boiling_ready"]) and int(heat["cauldron_temp_dc"]) == 2450,
		"G5.1: Iron machicolation cauldron heated to 245.0C (>= 220C boiling pitch threshold)",
		"temp=%.1fC ready=%s" % [float(heat["cauldron_temp_dc"]) / 10.0, str(heat["cauldron_boiling_ready"])])

	# G5.2: Pour >= 220°C molten pitch through stone murder-hole via live MatterSim -> exact -80% (-8000 bp) ram deterrence!
	var pour_hot := sim.submit_command(0, &"fort_heat_murder_hole_oil", {
		"fortress_id": fid_hot, "action": "pour_on_ram", "target_temp_dc": 2450,
		"ram_force_bp": 4000, "run_live_matter": true,
	})
	_check(bool(pour_hot["ok"]) and bool(pour_hot["scalding_cascade"]) \
		and int(pour_hot["peak_ram_temp_dc"]) >= SiegeFortificationSim.BOILING_OIL_MIN_DC \
		and int(pour_hot["ram_deterrence_bp"]) == 8000 \
		and int(pour_hot["ram_damage_applied_bp"]) == 800,
		"G5.2: Live C++ MatterSim boiling-oil murder-hole (>= 220C) cuts armored battering-ram breach by exact -80%!",
		"ram_temp=%.1fC deterrence=-%dbp dmg=%d/4000bp" % [
			float(pour_hot["peak_ram_temp_dc"]) / 10.0, int(pour_hot["ram_deterrence_bp"]), int(pour_hot["ram_damage_applied_bp"])])

	# G5.3 NegControl: Unheated cold oil (< 45.0°C) poured down murder-hole fails (0% deterrence, full 4000 bp ram impact)!
	var pour_cold := sim.submit_command(0, &"fort_heat_murder_hole_oil", {
		"fortress_id": fid_cold, "action": "pour_on_ram", "target_temp_dc": 320,
		"ram_force_bp": 4000, "run_live_matter": true,
	})
	_check(bool(pour_cold["ok"]) and (not bool(pour_cold["scalding_cascade"])) \
		and String(pour_cold["event_code"]) == "cold_oil_ineffective" \
		and int(pour_cold["peak_ram_temp_dc"]) < SiegeFortificationSim.COLD_OIL_MAX_DC \
		and int(pour_cold["ram_deterrence_bp"]) == 0 \
		and int(pour_cold["ram_damage_applied_bp"]) == 4000 \
		and int(pour_cold["ram_damage_applied_bp"]) > int(pour_hot["ram_damage_applied_bp"]),
		"G5.3 NegControl: Cold unheated oil (< 45C) fails to deter armored battering ram (0% deterrence, 4000 bp impact)",
		"cold_temp=%.1fC deterrence=%dbp dmg=%dbp" % [
			float(pour_cold["peak_ram_temp_dc"]) / 10.0, int(pour_cold["ram_deterrence_bp"]), int(pour_cold["ram_damage_applied_bp"])])

	_digest_parts.append(["g5_boiling_oil", sim.state_hash(), int(pour_hot["peak_ram_temp_dc"]), int(pour_cold["peak_ram_temp_dc"])])


# ===================================================================== Gate G6: Crown Saltpeter Monopoly, Promoted $i64 & Hoarding TrialSim (3 Gates)

func _gate_g6_crown_saltpeter_monopoly_charter_and_hoarding_trial() -> void:
	print("\n[Gate G6] Crown Saltpeter Monopoly, Promoted $i64 Ordnance Artifacts & Unlicensed Powder Hoarding TrialSim Prosecution")
	var ch := _make_live_chronicle(149)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 119, 1440 * 18)
	ledger.join_player(0, 89500, "Master of Ordnance Godfrey", "Ironmarch", "imperial", 5000)
	ledger.join_player(1, 89501, "Smuggler Hoarder Wat", "Valenford", "hearthfolk", 4000)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = nf

	var sim := SiegeFortificationSim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, null, null, null, tsim)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Master of Ordnance Godfrey", "imperial", 5000, 89500)
	sim.register_slot(1, "Smuggler Hoarder Wat", "hearthfolk", 4000, 89501)

	var fid := sim.list_fortress_ids()[0]

	# G6.1: Slot 0 receives Crown Royal Master-of-Ordnance Charter + stores licensed 75/15/10 kegs in vaulted Stone Royal Magazine!
	var ch_r := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid, "action": "grant_ordnance_charter", "storage_location": "stone_royal_magazine", "keg_count": 0,
	})
	var st_r := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid, "action": "store_kegs", "storage_location": "stone_royal_magazine", "keg_count": 6,
	})
	var charter_iid := int(ch_r.get("ordnance_charter_item_id", 0))
	var petard_iid := int(st_r.get("petard_keg_item_id", 0))
	var charter_it := ledger.get_item(0, charter_iid)
	var petard_it := ledger.get_item(0, petard_iid)
	_check(bool(ch_r["ok"]) and bool(st_r["ok"]) and bool(st_r["compliant"]) \
		and charter_iid > RealmRng.MAX_JSON_SAFE_INT and charter_it != null and charter_it.promoted \
		and petard_iid > RealmRng.MAX_JSON_SAFE_INT and petard_it != null and petard_it.promoted,
		"G6.1: Licensed Royal Master-of-Ordnance mints promoted $i64 Charter & Bronze-Banded Petard Keg",
		"charter=0x%s petard=0x%s" % [RealmRng.to_hex64(charter_iid), RealmRng.to_hex64(petard_iid)])

	# G6.2: Crown inspection of Slot 0 vaulted stone Royal Magazine passes cleanly (0 fine, 0 confiscation)!
	var insp0 := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid, "action": "crown_inspect", "storage_location": "stone_royal_magazine", "keg_count": 6,
		"accused_slot": 0,
	})
	_check(bool(insp0["ok"]) and bool(insp0["compliant"]) and int(insp0["fine_cp"]) == 0 and int(insp0["kegs_confiscated"]) == 0,
		"G6.2: Vaulted stone Royal Magazine passes Crown Inspection with 0 fine & 0 confiscation",
		"event=%s fine=%dcp" % [String(insp0["event_code"]), int(insp0["fine_cp"])])

	# G6.3 NegControl: Slot 1 stores unlicensed kegs in `timber_town_cellar` -> live TrialSim `seditious_powder_hoarding` (380 cp + confiscation + NoticeFeed!)
	sim.submit_command(1, &"fort_audit_powder_magazine", {
		"fortress_id": fid, "action": "store_kegs", "storage_location": "timber_town_cellar", "keg_count": 5,
	})
	var pros1 := sim.submit_command(0, &"fort_audit_powder_magazine", {
		"fortress_id": fid, "action": "crown_inspect", "storage_location": "timber_town_cellar", "keg_count": 5,
		"accused_slot": 1,
	})
	var nf1_cnt := nf.get_toasts(1).size() + nf.get_notice_board(1, int(sim.get_fortress(fid)["settlement_id"])).size()
	var t_stat1 := tsim.get_slot_status(1)
	_check(bool(pros1["ok"]) and (not bool(pros1["compliant"])) \
		and String(pros1["event_code"]) == "seditious_powder_hoarding" \
		and int(pros1["fine_cp"]) == SiegeFortificationSim.POWDER_HOARDING_FINE_CP \
		and int(pros1["kegs_confiscated"]) == 5 \
		and int(sim.get_slot_state(1)["illegal_cellar_kegs"]) == 0 \
		and bool(pros1["used_live_trial_sim"]) and int(pros1["trial_crime_id"]) > 0 \
		and int(t_stat1["completed_trials"]) >= 1 \
		and nf1_cnt >= 1,
		"G6.3 NegControl: Unlicensed timber town-cellar hoarding triggers live TrialSim seditious_powder_hoarding (380 cp + seizure + NoticeFeed!)",
		"fine=%dcp seized=%d verdict=%s crime_id=%d notices=%d" % [
			int(pros1["fine_cp"]), int(pros1["kegs_confiscated"]), String(pros1["trial_verdict"]),
			int(pros1["trial_crime_id"]), nf1_cnt])

	_digest_parts.append(["g6_monopoly", sim.state_hash(), RealmRng.to_hex64(charter_iid), RealmRng.to_hex64(petard_iid)])


# ===================================================================== Gate G7: Strict 2P GameSession Isolation, Format-3 .rlmsav & Static Hygiene (4 Gates)

func _gate_g7_2p_gamesession_isolation_format3_i64_and_hygiene() -> void:
	print("\n[Gate G7] Strict 2P Co-op GameSession/PlayerSlots Isolation, 0 cp Conservation, Format-3 .rlmsav & Static Hygiene")
	var ch := _make_live_chronicle(149)
	var session := GameSession.new(WORLD_SEED, "fort-2p-test", true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 119, 1440 * 18)
	ledger.join_player(0, 89600, "Master Engineer Godfrey", "Ironmarch", "imperial", 5000)
	ledger.join_player(1, 89601, "Smuggler Sapper Dirk", "Valenford", "hearthfolk", 4000)
	var wsim := WeatherClimateSim.new(WORLD_SEED, "temperate_meadow", 1440 * 18, true)
	wsim.set_weather_override("storm", "Autumn", 15, 220, 90, 85, 9400, 120, 0)
	var cc := CcData.new(true)
	var tsim := TrialSim.new(cc, WORLD_SEED)
	tsim.notice_feed = session.notice_feed

	var sim := SiegeFortificationSim.new(WORLD_SEED)
	sim.attach_subsystems(session.notice_feed, ledger, null, null, null, wsim, tsim)
	sim.sync_from_chronicle(ch)
	session.register_subsystem("fortifications", sim)
	var sl0 := session.join_slot(89600, 6101, 0)
	var sl1 := session.join_slot(89601, 6102, 1)

	var fid0 := sim.fortress_id_for_moat("dry_ditch")
	var fid_wet := sim.fortress_id_for_moat("water_filled_moat")

	# Slot 0: Clean Royal Master-of-Ordnance upgrades Star Bastion, gets Charter & stores licensed petard kegs!
	sim.submit_command(sl0, &"fort_fortify_curtain", {"fortress_id": fid0, "grade_id": "star_angle_barbican", "moat_kind": "dry_ditch"})
	sim.submit_command(sl0, &"fort_audit_powder_magazine", {"fortress_id": fid0, "action": "grant_ordnance_charter", "storage_location": "stone_royal_magazine", "keg_count": 0})
	sim.submit_command(sl0, &"fort_audit_powder_magazine", {"fortress_id": fid0, "action": "store_kegs", "storage_location": "stone_royal_magazine", "keg_count": 4})

	var s0_hash_before := sim.slot_hash(sl0)
	var s0_before := sim.get_slot_state(sl0)

	# Slot 1: Suffers wet-moat flood, unshored cave-in, rainstorm wet misfire & seditious_powder_hoarding TrialSim conviction!
	sim.submit_command(sl1, &"fort_dig_or_fire_sapper_mine", {"fortress_id": fid_wet, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 2, "depth_m": 6})
	sim.submit_command(sl1, &"fort_dig_or_fire_sapper_mine", {"fortress_id": fid0, "action": "dig_gallery", "shored_timber": false, "powder_kegs": 2, "depth_m": 8})
	var d1 := sim.submit_command(sl1, &"fort_dig_or_fire_sapper_mine", {"fortress_id": fid0, "action": "dig_gallery", "shored_timber": true, "powder_kegs": 3, "depth_m": 8})
	sim.submit_command(sl1, &"fort_dig_or_fire_sapper_mine", {"fortress_id": fid0, "action": "fire_mine", "shored_timber": true, "powder_kegs": 3, "mine_id": int(d1["mine_id"]), "run_live_matter": false})
	sim.submit_command(sl1, &"fort_audit_powder_magazine", {"fortress_id": fid0, "action": "store_kegs", "storage_location": "timber_town_cellar", "keg_count": 4})
	sim.submit_command(sl1, &"fort_audit_powder_magazine", {"fortress_id": fid0, "action": "crown_inspect", "storage_location": "timber_town_cellar", "keg_count": 4, "accused_slot": sl1})

	var s0_hash_after := sim.slot_hash(sl0)
	var s0_after := sim.get_slot_state(sl0)
	var s1_after := sim.get_slot_state(sl1)
	var acct := sim.audit_copper_accounting()

	_check(sl0 == 0 and sl1 == 1 and s0_hash_before == s0_hash_after \
		and int(s0_before["coin_cp"]) == int(s0_after["coin_cp"]) \
		and int(s0_after["fines_paid_cp"]) == 0 and int(s0_after["hoarding_prosecutions"]) == 0 \
		and int(s1_after["fines_paid_cp"]) == SiegeFortificationSim.POWDER_HOARDING_FINE_CP \
		and int(s1_after["tunnel_collapses_suffered"]) == 1 and int(s1_after["moat_floods_suffered"]) == 1 \
		and int(s1_after["wet_misfires_suffered"]) == 1 \
		and int(tsim.get_slot_status(sl0)["completed_trials"]) == 0 and int(tsim.get_slot_status(sl1)["completed_trials"]) >= 1 \
		and bool(acct["ok"]) and int(acct["total_drift_cp"]) == 0,
		"G7.1: Strict 2P Co-op GameSession/PlayerSlots isolation (0 bleed) & exact 0 cp copper conservation",
		"s0_isolated=%s drift=%dcp init=%dcp cur=%dcp" % [
			str(s0_hash_before == s0_hash_after), int(acct["total_drift_cp"]),
			int(acct["initial_total_cp"]), int(acct["current_total_cp"])])

	# G7.2: Lossless $i64 export_state_dict / import_state_dict + tampered checksum rejected!
	var orig_hash := sim.state_hash()
	var charter_iid := int(s0_after["ordnance_charter_item_id"])
	var deed_iid := int(s0_after["star_bastion_deed_item_id"])
	var snap := sim.export_state_dict(true)
	var enc_json := RealmRng.canonical_json(snap)
	var parsed_r := RealmRng.parse_json_safe(enc_json)
	var sim2 := SiegeFortificationSim.new(1)
	var imp_r := sim2.import_state_dict(parsed_r.get("value", {}), true)

	var bad_snap := snap.duplicate(true)
	bad_snap["crown_treasury_cp"] = int(bad_snap["crown_treasury_cp"]) + 999
	var bad_imp := SiegeFortificationSim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_r["ok"]) and sim2.state_hash() == orig_hash \
		and fid0 > RealmRng.MAX_JSON_SAFE_INT and charter_iid > RealmRng.MAX_JSON_SAFE_INT and deed_iid > RealmRng.MAX_JSON_SAFE_INT \
		and sim2.fortresses.has(fid0) \
		and int(sim2.get_slot_state(0)["ordnance_charter_item_id"]) == charter_iid \
		and int(sim2.get_slot_state(0)["star_bastion_deed_item_id"]) == deed_iid \
		and (not bool(bad_imp["ok"])) and String(bad_imp["error"]) == "checksum_mismatch",
		"G7.2: Lossless $i64 export_state_dict/import_state_dict bit-identical & tampered checksum rejected",
		"hash=%s fort=0x%s bad_err=%s" % [orig_hash.substr(0, 16), RealmRng.to_hex64(fid0), String(bad_imp["error"])])

	# G7.3: SaveGame Format-3 .rlmsav binary envelope round-trip + corrupt magic & corrupt CRC rejected!
	var pack_r := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = pack_r["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break
	var unp_r := SiegeFortificationSim.unpack_format3_envelope(env_bytes)
	var restored: SiegeFortificationSim = unp_r.get("sim", null)

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := SiegeFortificationSim.unpack_format3_envelope(bad_magic)

	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := SiegeFortificationSim.unpack_format3_envelope(bad_crc)

	_check(bool(pack_r["ok"]) and bool(unp_r["ok"]) and restored != null \
		and restored.state_hash() == orig_hash and found_i64 \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G7.3: SaveGame Format-3 .rlmsav binary round-trip lossless ($i64 verified) & corrupt magic/CRC rejected",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# G7.4: Static Hygiene Scan across ALL scripts under game/combat/fortifications/**
	var files := _list_gd_files("res://combat/fortifications")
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
		"G7.4 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))

	_digest_parts.append(["g7_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(charter_iid), RealmRng.to_hex64(deed_iid)])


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
