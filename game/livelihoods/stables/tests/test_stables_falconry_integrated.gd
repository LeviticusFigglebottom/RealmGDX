extends SceneTree
## Integrated Headless Gate Suite for Warhorse Stud Farms, Falconry Mews,
## Hunting Hound Kennels & Companion Steed Bonding (`game/livelihoods/stables/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://livelihoods/stables/tests/test_stables_falconry_integrated.gd

const LOT_MARGIN := 8
const WORLD_SEED := 7272727272727272  # > 2^52, exercises lossless $i64 encoding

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


func _make_live_chronicle(seed_val: int = 107) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"run_years", 2)
	return ch


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX WARHORSE STABLES, FALCONRY MEWS, HOUND KENNELS & BONDING GATE SUITE ===")

	StablesFalconrySim.ensure_commands_registered()

	_gate_g1_commands_and_16_voxel_dioramas()
	_gate_g2_chronicle_bloodline_breeding_inbreeding_and_pedigree_deeds()
	_gate_g3_mounted_combat_and_fauna_ecology_couplings()
	_gate_g4_winter_blizzard_neglect_lameness_and_farrier_cure()
	_gate_g5_shire_derby_cross_slot_stud_fees_and_2p_isolation()
	_gate_g6_format3_save_roundtrip_i64_and_static_hygiene()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== STABLES & FALCONRY GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate G1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_g1_commands_and_16_voxel_dioramas() -> void:
	print("\n[Gate G1] Slot-Scoped CommandOps & 4 Husbandry Voxel Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in StablesFalconrySim.STABLES_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	var bad_args := CommandOps.check_args(&"stables_breed_companion", {"sire_id": 123})
	var bad_type := CommandOps.check_args(&"stables_manage_stud_listing", {"companion_id": 123, "stud_fee_cp": "expensive"})
	_check(cmds_ok and StablesFalconrySim.STABLES_COMMANDS.size() == 5 and bad_args != "" and bad_type != "",
		"G1.1: All 5 slot-scoped Stables/Falconry CommandOps registered & schema/types enforced",
		"ops=%d missing_err=%s type_err=%s" % [StablesFalconrySim.STABLES_COMMANDS.size(), bad_args, bad_type])

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var all_pal_audit_ok := true
	var shared_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 701, "imperial", {
		"division": "per_pale",
		"field_primary": "azure",
		"field_secondary": "gules",
		"charge": "lion",
		"charge_tincture": "or",
		"entity_name": "Royal Valenmere Stud",
	})

	for i in StablesFalconryVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = StablesFalconryVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := StablesFalconryVoxelBuilder.plan_for({
				"diorama_id": did,
				"seed": 7101 + i * 43,
				"facing": fac,
				"arms": shared_arms,
			})
			var pad := _make_padded_volume(plan["lot_size"], StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH)
			var res := StablesFalconryVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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

		# Repeatability with identical seed -> bit-identical hash
		var p_a := StablesFalconryVoxelBuilder.plan_for({"diorama_id": did, "seed": 7101 + i * 43, "arms": shared_arms})
		var pad_a := _make_padded_volume(p_a["lot_size"], StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := StablesFalconryVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := StablesFalconryVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "G1.%d 4-way %-28s" % [i + 2, did],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	# Verify combined Kennel + Farrier showcase vignette is also 0 floaters & 0 overflow + matte §3.4!
	var vpad := _make_padded_volume(Vector3i(226, 84, 108), StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH)
	var vres := StablesFalconryVoxelBuilder.build_kennel_and_farrier_vignette(vpad["vol"], vpad["origin"], shared_arms, 7301)
	var vflt := _check_floating(vres)
	var vovf := _check_lot_overflow(vres)
	var vpa: Dictionary = vres["palette_audit"]
	_check(total_builds == 16 and max_pal < 255 and all_pal_audit_ok \
		and int(vflt["floating"]) == 0 and int(vovf["outside"]) == 0 \
		and float(vpa["cloth_roughness"]) >= 0.85 and float(vpa["cloth_metallic"]) == 0.0,
		"G1.6: All 16 builds + Kennel/Farrier courtyard verified — palette < 255 & matte cloth §3.4",
		"builds=%d max_pal=%d/255 vig_flt=%d vig_ovf=%d rough=%.2f metal=%.1f" % [
			total_builds, max_pal, int(vflt["floating"]), int(vovf["outside"]),
			float(vpa["cloth_roughness"]), float(vpa["cloth_metallic"])])

	# Negative Controls: injected floater, lot overflow, and swaying cloth violation MUST be caught!
	var nc_p := StablesFalconryVoxelBuilder.plan_for({"diorama_id": &"royal_warhorse_stable_bay", "seed": 7199, "arms": shared_arms})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], StablesFalconryVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := StablesFalconryVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var pal: VoxelPalette = nc_res["palette"]
	var oak_id: int = pal.groups[&"oak"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 80, nc_o.z + 12, oak_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "G1.7 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 14, nc_o.z + 20, oak_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "G1.8 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	var bad_pal := pal.clone_with_same_ids()
	var bad_entries: Array = bad_pal.get("_entries")
	var cloth_id := int(bad_pal.groups[&"her_azure"][0])
	(bad_entries[cloth_id] as Array)[1] = 0.55
	var bad_audit := StablesFalconryVoxelBuilder.audit_palette(bad_pal)
	_check((not bool(bad_audit["ok"])) and int(bad_audit["sway_violations"]) == 1,
		"G1.9 NegControl: swaying heraldic caparison cloth violation caught",
		"sway_violations=%d" % int(bad_audit["sway_violations"]))


# ===================================================================== Gate G2: Chronicle Anchoring, Bloodline Genetics, Inbreeding & $i64 Pedigree Deeds

func _gate_g2_chronicle_bloodline_breeding_inbreeding_and_pedigree_deeds() -> void:
	print("\n[Gate G2] Live C++ Chronicle Stud Estates, Mendelian Bloodline Breeding, Inbreeding Depression & $i64 Pedigree Deeds")
	var ch := _make_live_chronicle(107)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 91001, "Sir Gawain of Harrow", "Harrow Ford", "imperial", 8000)
	ledger.join_player(1, 91002, "Huntsman Aldred", "Oakhaven", "hearthfolk", 8000)

	var sim := StablesFalconrySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger)
	var sync_r := sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Gawain of Harrow", "Royal Valenmere Stud", "imperial", 9000, 91001)
	sim.register_slot(1, "Huntsman Aldred", "Borderlands Talbot Kennels", "hearthfolk", 9000, 91002)

	var all_rot_ok := true
	for sid in sim.stud_estates.keys():
		var val := HeraldryGenerator.validate_arms((sim.stud_estates[sid] as Dictionary)["arms"] as Dictionary)
		if not bool(val["rule_of_tincture_ok"]):
			all_rot_ok = false
	for rv: Dictionary in sim.noble_rivals:
		var val := HeraldryGenerator.validate_arms(rv["arms"] as Dictionary)
		if not bool(val["rule_of_tincture_ok"]):
			all_rot_ok = false

	_check(bool(sync_r["ok"]) and bool(sync_r["chronicle_bound"]) and int(sync_r["estate_count"]) >= 4 \
		and int(sync_r["rival_count"]) >= 3 and all_rot_ok,
		"G2.1: Bound live C++ Chronicle stud estates, tournament circuit & 100% Rule-of-Tincture noble crests",
		"estates=%d realms=%d rivals=%d rot_ok=%s" % [
			int(sync_r["estate_count"]), int(sync_r["realm_count"]), int(sync_r["rival_count"]), str(all_rot_ok)])

	# Elite Champion Destrier Pair vs Scrub Pair -> Mendelian/Fixed-Point Inheritance Proof!
	var e_sire := sim.acquire_foundation_companion(0, "destrier", "male", "Ironclad Rex",
		{"speed_bp": 8400, "stamina_bp": 8900, "courage_bp": 9300, "temperament_bp": 8200},
		{"allele_a": "dapple_grey", "allele_b": "golden_chestnut", "bloodline_name": "Valenmere Crown"})
	var e_dam := sim.acquire_foundation_companion(0, "destrier", "female", "Lady Tempest",
		{"speed_bp": 8200, "stamina_bp": 8700, "courage_bp": 9000, "temperament_bp": 8500},
		{"allele_a": "ebony_black", "allele_b": "dapple_grey", "bloodline_name": "Ashcombe Ironhoof"})

	var s_sire := sim.acquire_foundation_companion(0, "destrier", "male", "Nag Plodder",
		{"speed_bp": 3400, "stamina_bp": 3800, "courage_bp": 3200, "temperament_bp": 3600},
		{"allele_a": "golden_chestnut", "allele_b": "ivory_cream", "bloodline_name": "Scrub A"})
	var s_dam := sim.acquire_foundation_companion(0, "destrier", "female", "Bessy Mule",
		{"speed_bp": 3300, "stamina_bp": 3600, "courage_bp": 3500, "temperament_bp": 3400},
		{"allele_a": "ivory_cream", "allele_b": "silver_dun", "bloodline_name": "Scrub B"})

	var elite_foal := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(e_sire["companion_id"]),
		"dam_id": int(e_dam["companion_id"]),
		"name": "Sovereign Thunder",
		"opts": {"force_sex": "female"},
	})
	var scrub_foal := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(s_sire["companion_id"]),
		"dam_id": int(s_dam["companion_id"]),
		"name": "Dusty Foal",
	})
	var elite_mean := int(elite_foal["mean_trait_bp"])
	var scrub_mean := int(scrub_foal["mean_trait_bp"])
	var ef_rec: Dictionary = elite_foal["companion"]

	_check(bool(elite_foal["ok"]) and bool(scrub_foal["ok"]) \
		and elite_mean >= 8300 and elite_mean > scrub_mean + 4000 \
		and int(ef_rec["generation"]) == 2 \
		and int(ef_rec["sire_id"]) == int(e_sire["companion_id"]) \
		and int(ef_rec["dam_id"]) == int(e_dam["companion_id"]) \
		and not bool(elite_foal["inbred"]),
		"G2.2: Bloodline inheritance — Elite pair (%d bp) strongly beats Scrub pair (%d bp) with full pedigree tree" % [elite_mean, scrub_mean],
		"gen=%d morph=%s alleles=%s" % [int(ef_rec["generation"]), String(ef_rec["coat_morph"]), str(ef_rec["coat_alleles"])])

	# Negative Control: Inbreeding depression (sire crossed with own daughter Sovereign Thunder!)
	var inbred_foal := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(e_sire["companion_id"]),
		"dam_id": int(elite_foal["companion_id"]),
		"name": "Inbred Weakling",
	})
	var inbred_mean := int(inbred_foal["mean_trait_bp"])
	_check(bool(inbred_foal["ok"]) and bool(inbred_foal["inbred"]) \
		and int(inbred_foal["inbred_penalty_bp"]) == StablesFalconrySim.INBRED_PENALTY_BP \
		and inbred_mean <= elite_mean - 1400 \
		and int(inbred_foal["pedigree_deed_item_id"]) == 0,
		"G2.3 NegControl: Inbreeding depression caught (-%d bp penalty, %d vs %d bp, Pedigree Deed refused)" % [
			int(inbred_foal["inbred_penalty_bp"]), inbred_mean, elite_mean],
		"inbred=%s deed_id=%d" % [str(inbred_foal["inbred"]), int(inbred_foal["pedigree_deed_item_id"])])

	# Promoted $i64 ItemLedger Pedigree Deed + Masterwork Caparison Barding + NoticeFeed!
	var deed_id := int(elite_foal["pedigree_deed_item_id"])
	var deed_item: ItemModel = ledger.get_item(0, deed_id)
	var cap_res := sim.submit_command(0, &"stables_train_and_bond", {
		"companion_id": int(elite_foal["companion_id"]),
		"activity": "craft_caparison",
	})
	var cap_id := int(cap_res.get("minted_item_id", 0))
	var cap_item: ItemModel = ledger.get_item(0, cap_id)
	_check(deed_id > (1 << 53) and deed_item != null and deed_item.promoted \
		and bool(cap_res["ok"]) and cap_id > (1 << 53) and cap_item != null and cap_item.promoted \
		and not nf.get_toasts(0).is_empty(),
		"G2.4: Minted promoted $i64 ItemLedger Pedigree Deed & Masterwork Caparison Barding (+ NoticeFeed)",
		"deed=0x%s caparison=0x%s toasts=%d" % [
			RealmRng.to_hex64(deed_id), RealmRng.to_hex64(cap_id), nf.get_toasts(0).size()])

	_digest_parts.append(["g2_genetics", sim.state_hash(), elite_mean, scrub_mean, inbred_mean,
		RealmRng.to_hex64(deed_id), RealmRng.to_hex64(cap_id)])


# ===================================================================== Gate G3: Live MountedCombat & FaunaEcologySim Couplings

func _gate_g3_mounted_combat_and_fauna_ecology_couplings() -> void:
	print("\n[Gate G3] Live MountedCombat Charge Scaling + Live FaunaEcologySim Hawking (+40%) & Scent-Hound Tracking")
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 92001, "Sir Gawain", "Harrow Ford", "imperial", 9000)
	ledger.join_player(1, 92002, "Huntsman Aldred", "Oakhaven", "hearthfolk", 9000)

	var mc := MountedCombatSim.new(WORLD_SEED)
	var fauna := FaunaEcologySim.new(WORLD_SEED, 1440 * 14, true)
	fauna.attach_notice_feed(nf)
	fauna.spawn_biome_ecosystem("temperate_meadow", 1001, 0, 0)
	fauna.spawn_herd("marsh_heron", "lakeland", 12, 80, 60, "exposed", 1001, 240)
	fauna.spawn_herd("red_stag", "temperate_meadow", 14, 120, 90, "exposed", 1001, 260)
	fauna.spawn_herd("wild_boar", "temperate_meadow", 12, 140, 110, "exposed", 1001, 280)
	fauna.spawn_herd("timber_wolf", "pine_upland", 8, 180, 140, "exposed", 1001, 320)

	var sim := StablesFalconrySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, mc, fauna)
	sim.register_slot(0, "Sir Gawain", "Royal Valenmere Stud", "imperial", 9000, 92001)
	sim.register_slot(1, "Huntsman Aldred", "Borderlands Talbot Kennels", "hearthfolk", 9000, 92002)

	# 1. MountedCombatSim comparison: Bonded Steel-Caparisoned Royal Destrier vs Unbonded Unarmoured Scrub Horse!
	var champ_h := sim.acquire_foundation_companion(0, "destrier", "male", "Sovereign Warlord",
		{"speed_bp": 9100, "stamina_bp": 9000, "courage_bp": 9500, "temperament_bp": 8600}, {"bond_bp": 8200})
	var cid_champ := int(champ_h["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_champ, "activity": "farrier_shoe"})
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_champ, "activity": "craft_caparison"})

	var scrub_h := sim.acquire_foundation_companion(1, "palfrey", "male", "Timid Nag",
		{"speed_bp": 3200, "stamina_bp": 3500, "courage_bp": 2800, "temperament_bp": 4000}, {"bond_bp": 800})
	var cid_scrub := int(scrub_h["companion_id"])

	var ch_champ := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_champ, "mission": "mounted_charge"})
	var ch_scrub := sim.submit_command(1, &"stables_deploy_companion", {"companion_id": cid_scrub, "mission": "mounted_charge"})

	var mc_ok := bool(ch_champ["ok"]) and bool(ch_scrub["ok"]) \
		and bool(ch_champ["couched"]) \
		and int(ch_champ["lance_damage_x100"]) > int(ch_scrub["lance_damage_x100"]) \
		and float(ch_champ["seat_stability"]) > float(ch_scrub["seat_stability"]) + 30.0 \
		and float(ch_champ["barding_mitigated"]) > 15.0 \
		and (not bool(ch_champ["unhorsed"])) and bool(ch_scrub["unhorsed"])
	_check(mc_ok, "G3.1: Live MountedCombat charge — Barded Royal Destrier (%.1f dmg, stab %.1f, stayed seated!) crushes Scrub (%.1f dmg, UNHORSED!)" % [
		float(ch_champ["lance_final_damage"]), float(ch_champ["seat_stability"]), float(ch_scrub["lance_final_damage"])],
		"barding_mit=%.1f champ_unhorsed=%s scrub_unhorsed=%s" % [
			float(ch_champ["barding_mitigated"]), str(ch_champ["unhorsed"]), str(ch_scrub["unhorsed"])])

	# 2. FaunaEcologySim Upland Hawking with trained Royal Gyrfalcon (+40% game yield!)
	var gyr := sim.acquire_foundation_companion(0, "gyrfalcon", "female", "Frostwing Queen",
		{"speed_bp": 9400, "stamina_bp": 8800, "courage_bp": 9400, "temperament_bp": 8400}, {"bond_bp": 8600})
	var cid_gyr := int(gyr["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_gyr, "activity": "jesses_lure"})
	var hawk_r := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_gyr, "mission": "upland_hawking"})

	var hawk_ok := bool(hawk_r["ok"]) and int(hawk_r["hawking_yield_bonus_bp"]) >= 3800 \
		and int(hawk_r["hawking_bonus_fowl"]) >= 1 \
		and int(hawk_r["total_game_yield"]) > int(hawk_r["base_meat_qty"])
	_check(hawk_ok, "G3.2: Live FaunaEcologySim upland hawking — Gyrfalcon +%d bp yield (+%d bonus prime fowl into ItemLedger)" % [
		int(hawk_r["hawking_yield_bonus_bp"]), int(hawk_r["hawking_bonus_fowl"])],
		"base=%d total=%d" % [int(hawk_r["base_meat_qty"]), int(hawk_r["total_game_yield"])])

	# 3. FaunaEcologySim Scent-Hound Tracking (`red_stag`/`wild_boar`) + Timber Wolf Early Warning!
	var hnd := sim.acquire_foundation_companion(1, "scent_hound", "male", "Bracken Bay",
		{"speed_bp": 8000, "stamina_bp": 8900, "courage_bp": 8600, "temperament_bp": 8800}, {"bond_bp": 8200})
	var cid_hnd := int(hnd["companion_id"])
	sim.submit_command(1, &"stables_train_and_bond", {"companion_id": cid_hnd, "activity": "scent_drill"})
	var trk_r := sim.submit_command(1, &"stables_deploy_companion", {"companion_id": cid_hnd, "mission": "hound_track"})

	var f_slot1: Dictionary = fauna.get_slot_state(1)
	var f_tracked: Dictionary = (f_slot1["tracked_herds"] as Dictionary).get(str(int(trk_r["herd_id"])), {})
	var trk_ok := bool(trk_r["ok"]) \
		and int(trk_r["boosted_accuracy_bp"]) > int(trk_r["base_accuracy_bp"]) + 2500 \
		and int(f_tracked.get("accuracy_bonus_bps", 0)) == int(trk_r["boosted_accuracy_bp"]) \
		and bool(trk_r["wolf_warning_issued"]) \
		and not (trk_r["wolf_packs_detected"] as Array).is_empty()
	_check(trk_ok, "G3.3: Live FaunaEcologySim scent hound boosted %s tracking (%d -> %d bp) & warned of %d wolf pack(s)" % [
		String(trk_r["species_id"]), int(trk_r["base_accuracy_bp"]), int(trk_r["boosted_accuracy_bp"]),
		(trk_r["wolf_packs_detected"] as Array).size()],
		"fauna_synced_acc=%d" % int(f_tracked.get("accuracy_bonus_bps", 0)))

	_digest_parts.append(["g3_couplings", sim.state_hash(), int(ch_champ["lance_damage_x100"]),
		int(hawk_r["hawking_yield_bonus_bp"]), int(trk_r["boosted_accuracy_bp"])])


# ===================================================================== Gate G4: WeatherClimateSim Winter Blizzard Surge, Hoof Rot / Frounce & Farrier Cure

func _gate_g4_winter_blizzard_neglect_lameness_and_farrier_cure() -> void:
	print("\n[Gate G4] Live WeatherClimateSim Winter Blizzard Upkeep, Neglect -> Hoof Rot/Frounce Blocking & Farrier Cure")
	var nf := NoticeFeed.new(true)
	var weather := WeatherClimateSim.new(WORLD_SEED, "alpine", 1440 * 14, true)
	var disease := FullNeedsDiseaseSim.new(FullNeedsDiseaseSim.MODE_FULL, WORLD_SEED, null, nf)
	var mc := MountedCombatSim.new(WORLD_SEED)
	var fauna := FaunaEcologySim.new(WORLD_SEED, 1440 * 14, true)
	fauna.spawn_herd("marsh_heron", "lakeland", 12, 80, 60, "exposed", 1001, 240)

	var sim := StablesFalconrySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, null, mc, fauna, weather, disease)
	sim.register_slot(0, "Sir Gawain", "Royal Valenmere Stud", "imperial", 5000, 93001)

	var steed := sim.acquire_foundation_companion(0, "destrier", "male", "Wintermane", {}, {"bond_bp": 6000})
	var hawk := sim.acquire_foundation_companion(0, "peregrine", "female", "Stormwing", {}, {"bond_bp": 6000})
	var cid_s := int(steed["companion_id"])
	var cid_h := int(hawk["companion_id"])

	# Clear Spring day burn vs Winter Blizzard burn (2x fodder surge!)
	weather.set_weather_override("clear", "Spring", 12, 60, 180, 150, 0, 800, 0)
	var clear_adv := sim.advance_days(1)
	weather.set_weather_override("blizzard", "Winter", 18, 340, 20, -140, 9600, 20, 0)
	var bliz_adv := sim.advance_days(1)
	_check(int(clear_adv["fodder_mult"]) == 1 and int(bliz_adv["fodder_mult"]) == 2 \
		and int(bliz_adv["total_fodder_burned"]) == int(clear_adv["total_fodder_burned"]) * 2,
		"G4.1: Live WeatherClimateSim Winter Blizzard doubles daily fodder upkeep (%d -> %d rations/day)" % [
			int(clear_adv["total_fodder_burned"]), int(bliz_adv["total_fodder_burned"])],
		"weather=%s season=%s" % [String(bliz_adv["weather_state"]), String(bliz_adv["season"])])

	# Neglect (drain fodder to 0 & ride hard during Winter Blizzard!) -> triggers hoof_rot & frounce + blocks charge/race/hawking!
	(sim.slots[0] as Dictionary)["fodder_stock"] = 0
	(sim.slots[0] as Dictionary)["sheltered_stable"] = false
	var cold_before := float(disease.state_of(0)["cold"])
	var crisis := sim.advance_days(2, {"forced_riding_in_storm": true})
	var cold_after := float(disease.state_of(0)["cold"])

	var st_sick := sim.get_companion(cid_s)
	var hk_sick := sim.get_companion(cid_h)
	var blk_charge := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_s, "mission": "mounted_charge"})
	var blk_derby := sim.submit_command(0, &"stables_enter_derby", {"companion_id": cid_s, "event_kind": "steeplechase"})
	var blk_hawk := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_h, "mission": "upland_hawking"})
	var blk_trial := sim.submit_command(0, &"stables_enter_derby", {"companion_id": cid_h, "event_kind": "hawking_trial"})

	var neg_ok := String(st_sick["ailment"]) == "hoof_rot" and bool(st_sick["lame"]) \
		and String(hk_sick["ailment"]) == "frounce" and bool(hk_sick["lame"]) \
		and (not bool(blk_charge["ok"])) and (not bool(blk_derby["ok"])) \
		and (not bool(blk_hawk["ok"])) and (not bool(blk_trial["ok"])) \
		and int(sim.get_slot_state(0)["welfare_warnings"]) >= 2 \
		and cold_after > cold_before \
		and not nf.get_toasts(0).is_empty()
	_check(neg_ok, "G4.2 NegControl: Winter neglect triggers hoof_rot & frounce, blocks charge/Derby/hawking & emits NoticeFeed",
		"steed=%s hawk=%s charge_err=%s derby_err=%s cold=%.1f->%.1f" % [
			String(st_sick["ailment"]), String(hk_sick["ailment"]),
			String(blk_charge["error"]), String(blk_derby["error"]), cold_before, cold_after])

	# Farrier & Falconer Cure restores full readiness!
	(sim.slots[0] as Dictionary)["sheltered_stable"] = true
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_s, "activity": "feed_rations"})
	var cure_s := sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_s, "activity": "treat_ailment"})
	var cure_h := sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_h, "activity": "treat_ailment"})
	var charge_after := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_s, "mission": "mounted_charge"})
	var hawk_after := sim.submit_command(0, &"stables_deploy_companion", {"companion_id": cid_h, "mission": "upland_hawking"})

	_check(bool(cure_s["ok"]) and (not bool(cure_s["lame"])) and bool(cure_h["ok"]) and (not bool(cure_h["lame"])) \
		and bool(charge_after["ok"]) and bool(hawk_after["ok"]) \
		and int(sim.get_slot_state(0)["farrier_cures"]) == 2,
		"G4.3: Farrier & Falconer treatment cures hoof_rot & frounce and restores full mounted charge & hawking readiness",
		"cures=%d charge_ok=%s hawk_ok=%s" % [int(sim.get_slot_state(0)["farrier_cures"]), str(charge_after["ok"]), str(hawk_after["ok"])])

	var _unused_crisis := crisis
	_digest_parts.append(["g4_winter", sim.state_hash(), int(bliz_adv["total_fodder_burned"]), int(sim.get_slot_state(0)["farrier_cures"])])


# ===================================================================== Gate G5: Shire Derby, Cross-Slot Stud Fees & Strict 2P Co-op Isolation

func _gate_g5_shire_derby_cross_slot_stud_fees_and_2p_isolation() -> void:
	print("\n[Gate G5] Shire Steeplechase & Hawking Trial + Cross-Slot Stud Fees & Strict 2P Co-op Isolation")
	var ch := _make_live_chronicle(107)
	var nf := NoticeFeed.new(true)
	var ledger := ItemLedger.new(null, WORLD_SEED, 104, 1440 * 14)
	ledger.join_player(0, 94001, "Sir Gawain", "Harrow Ford", "imperial", 6000)
	ledger.join_player(1, 94002, "Huntsman Aldred", "Oakhaven", "hearthfolk", 6000)
	var weather := WeatherClimateSim.new(WORLD_SEED, "alpine", 1440 * 14, true)
	weather.set_weather_override("blizzard", "Winter", 18, 320, 45, -130, 9500, 22, 0)

	var sim := StablesFalconrySim.new(WORLD_SEED)
	sim.attach_subsystems(nf, ledger, null, null, weather)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Gawain", "Royal Valenmere Stud", "imperial", 6000, 94001)
	sim.register_slot(1, "Huntsman Aldred", "Borderlands Talbot Kennels", "hearthfolk", 6000, 94002)

	# Slot 0 breeds & trains champion Royal Destrier + Royal Gyrfalcon -> wins Shire Steeplechase & Royal Hawking Trial!
	var s0_stallion := sim.acquire_foundation_companion(0, "destrier", "male", "Crown Sovereign",
		{"speed_bp": 9000, "stamina_bp": 9100, "courage_bp": 9400, "temperament_bp": 8800}, {"bond_bp": 8400})
	var s0_mare := sim.acquire_foundation_companion(0, "destrier", "female", "Golden Dawn",
		{"speed_bp": 8800, "stamina_bp": 8900, "courage_bp": 9000, "temperament_bp": 8700}, {"bond_bp": 8000, "bloodline_name": "Suncrest"})
	var champ_foal := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(s0_stallion["companion_id"]), "dam_id": int(s0_mare["companion_id"]),
		"name": "Valenmere Comet", "opts": {"force_sex": "male"},
	})
	var cid_comet := int(champ_foal["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_comet, "activity": "farrier_shoe"})
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_comet, "activity": "groom_bond"})
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_comet, "activity": "craft_caparison"})

	var s0_gyr := sim.acquire_foundation_companion(0, "gyrfalcon", "female", "White Empress",
		{"speed_bp": 9300, "stamina_bp": 9000, "courage_bp": 9500, "temperament_bp": 8900}, {"bond_bp": 8600})
	var cid_emp := int(s0_gyr["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": cid_emp, "activity": "jesses_lure"})

	var d_race := sim.submit_command(0, &"stables_enter_derby", {"companion_id": cid_comet, "event_kind": "steeplechase"})
	var d_hawk := sim.submit_command(0, &"stables_enter_derby", {"companion_id": cid_emp, "event_kind": "hawking_trial"})

	_check(bool(d_race["ok"]) and bool(d_race["won"]) and int(d_race["payout_cp"]) > 0 \
		and bool(d_hawk["ok"]) and bool(d_hawk["won"]) and int(d_hawk["payout_cp"]) > 0 \
		and int(sim.get_slot_state(0)["derby_wins"]) == 2,
		"G5.1: Slot 0 sweeps Shire Steeplechase & Royal Hawking Trial vs live Chronicle noble rivals!",
		"venue=%s race_score=%d (+%d cp) hawk_score=%d (+%d cp)" % [
			String(d_race["venue_name"]), int(d_race["player_score_bp"]), int(d_race["payout_cp"]),
			int(d_hawk["player_score_bp"]), int(d_hawk["payout_cp"])])

	# Cross-slot Stud Service: Slot 0 lists Valenmere Comet at stud (250 cp); Slot 1 pays fee to breed Slot 1's mare!
	var unlisted_err := sim.submit_command(1, &"stables_breed_companion", {
		"sire_id": cid_comet, "dam_id": int(s0_mare["companion_id"]), "name": "Stolen Foal",
	})
	var s1_mare := sim.acquire_foundation_companion(1, "courser", "female", "Heather Swift",
		{"speed_bp": 8300, "stamina_bp": 7900, "courage_bp": 7600, "temperament_bp": 8100}, {"bloodline_name": "Borderlands"})
	var s1_unlisted := sim.submit_command(1, &"stables_breed_companion", {
		"sire_id": cid_comet, "dam_id": int(s1_mare["companion_id"]), "name": "Unlisted Try",
	})
	var list_r := sim.submit_command(0, &"stables_manage_stud_listing", {"companion_id": cid_comet, "stud_fee_cp": 250})
	var s0_coin_before := int(sim.get_slot_state(0)["coin_cp"])
	var s1_coin_before := int(sim.get_slot_state(1)["coin_cp"])
	var cross_foal := sim.submit_command(1, &"stables_breed_companion", {
		"sire_id": cid_comet, "dam_id": int(s1_mare["companion_id"]), "name": "Borderland Prince",
	})
	var s0_coin_after := int(sim.get_slot_state(0)["coin_cp"])
	var s1_coin_after := int(sim.get_slot_state(1)["coin_cp"])

	_check((not bool(unlisted_err["ok"])) and (not bool(s1_unlisted["ok"])) and bool(list_r["ok"]) and bool(cross_foal["ok"]) \
		and s0_coin_after - s0_coin_before == 250 \
		and s1_coin_before - s1_coin_after == 250 + StablesFalconrySim.BREED_STABLE_FEE_CP \
		and int(sim.get_slot_state(0)["stud_revenue_cp"]) == 250 \
		and int(sim.get_slot_state(1)["stud_fees_paid_cp"]) == 250 \
		and int((cross_foal["companion"] as Dictionary)["owner_slot"]) == 1,
		"G5.2: Cross-slot stud fee accounting exact (+250 cp to Slot 0, -340 cp from Slot 1, foal owned strictly by Slot 1)",
		"unlisted_err=%s stud_covers=%d" % [String(s1_unlisted["error"]), int(sim.get_companion(cid_comet)["stud_covers"])])

	# Strict 2P Co-op Isolation: Slot 1's kennel runs out of fodder in blizzard -> ONLY Slot 1 contracts hoof_rot!
	var s1_hound := sim.acquire_foundation_companion(1, "scent_hound", "male", "Cinderfang", {}, {"bond_bp": 5000})
	(sim.slots[0] as Dictionary)["fodder_stock"] = 80
	(sim.slots[0] as Dictionary)["sheltered_stable"] = true
	(sim.slots[1] as Dictionary)["fodder_stock"] = 0
	(sim.slots[1] as Dictionary)["sheltered_stable"] = false
	sim.advance_days(2)

	var s0_lame_cnt := 0
	for c0: Dictionary in sim.list_companions_for_slot(0):
		if bool(c0["lame"]):
			s0_lame_cnt += 1
	var s1_h_after := sim.get_companion(int(s1_hound["companion_id"]))
	_check(s0_lame_cnt == 0 and int(sim.get_slot_state(0)["welfare_warnings"]) == 0 \
		and bool(s1_h_after["lame"]) and String(s1_h_after["ailment"]) == "hoof_rot" \
		and int(sim.get_slot_state(1)["welfare_warnings"]) >= 1,
		"G5.3: Strict 2P isolation — Slot 1 blizzard neglect causes hoof_rot ONLY in Slot 1; Slot 0 stays 100% sound!",
		"s0_lame=%d s0_warns=%d s1_hound=%s s1_warns=%d" % [
			s0_lame_cnt, int(sim.get_slot_state(0)["welfare_warnings"]),
			String(s1_h_after["ailment"]), int(sim.get_slot_state(1)["welfare_warnings"])])

	_digest_parts.append(["g5_derby_2p", sim.state_hash(), int(d_race["player_score_bp"]), int(d_hawk["player_score_bp"]),
		int(sim.get_slot_state(0)["stud_revenue_cp"]), int(sim.get_slot_state(1)["welfare_warnings"])])


# ===================================================================== Gate G6: Format-3 .rlmsav $i64 Round-Trip & Static Hygiene Scan

func _gate_g6_format3_save_roundtrip_i64_and_static_hygiene() -> void:
	print("\n[Gate G6] Lossless $i64 State Export/Import, SaveGame Format-3 .rlmsav Round-Trip & Static Hygiene")
	var ch := _make_live_chronicle(107)
	var sim := StablesFalconrySim.new(WORLD_SEED)
	sim.sync_from_chronicle(ch)
	sim.register_slot(0, "Sir Gawain", "Royal Valenmere Stud", "imperial", 7500, 95001)
	sim.register_slot(1, "Huntsman Aldred", "Borderlands Talbot Kennels", "hearthfolk", 7500, 95002)

	var st0 := sim.acquire_foundation_companion(0, "destrier", "male", "Aurelius",
		{"speed_bp": 8800, "stamina_bp": 9000, "courage_bp": 9200, "temperament_bp": 8500}, {"bond_bp": 7800})
	var ma0 := sim.acquire_foundation_companion(0, "destrier", "female", "Silvermist",
		{"speed_bp": 8600, "stamina_bp": 8800, "courage_bp": 8900, "temperament_bp": 8600}, {"bond_bp": 7500, "bloodline_name": "Northwind"})
	var foal0 := sim.submit_command(0, &"stables_breed_companion", {
		"sire_id": int(st0["companion_id"]), "dam_id": int(ma0["companion_id"]), "name": "Starlight",
	})
	var fid := int(foal0["companion_id"])
	sim.submit_command(0, &"stables_train_and_bond", {"companion_id": fid, "activity": "craft_caparison"})
	var d_res := sim.submit_command(0, &"stables_enter_derby", {"companion_id": fid, "event_kind": "steeplechase"})
	var derby_id := int(d_res["derby_id"])

	var orig_hash := sim.state_hash()
	var exported := sim.export_state_dict(true)
	var sim_dict := StablesFalconrySim.new(1)
	var imp_ok := sim_dict.import_state_dict(exported, true)
	var bad_snap := exported.duplicate(true)
	bad_snap["current_day"] = 999999
	var imp_tamper := StablesFalconrySim.new(1).import_state_dict(bad_snap, true)

	_check(bool(imp_ok["ok"]) and sim_dict.state_hash() == orig_hash and (not bool(imp_tamper["ok"])),
		"G6.1: Lossless export_state_dict()/import_state_dict() round-trip + tampered checksum rejected",
		"hash=%s tamper_err=%s" % [orig_hash.substr(0, 16), String(imp_tamper["error"])])

	# SaveGame Format-3 .rlmsav binary envelope + $i64 marker check + corrupt magic & CRC rejection!
	var env_res := sim.pack_format3_envelope([0, 1])
	var env_bytes: PackedByteArray = env_res["bytes"]
	var i64_needle := "\"$i64\":".to_utf8_buffer()
	var found_i64 := false
	for bi in range(0, env_bytes.size() - i64_needle.size()):
		if env_bytes[bi] == i64_needle[0] and env_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64 = true
			break

	var unp := StablesFalconrySim.unpack_format3_envelope(env_bytes)
	var sim_rt: StablesFalconrySim = unp.get("sim", null)
	var i64_exact := sim_rt != null \
		and sim_rt.world_seed == WORLD_SEED \
		and sim_rt.companions.has(fid) and fid > (1 << 53) \
		and not sim_rt.derby_log.is_empty() and int((sim_rt.derby_log[0] as Dictionary)["derby_id"]) == derby_id \
		and sim_rt.state_hash() == orig_hash

	var bad_magic := env_bytes.duplicate()
	bad_magic[0] = 0x58
	var r_bm := StablesFalconrySim.unpack_format3_envelope(bad_magic)
	var bad_crc := env_bytes.duplicate()
	bad_crc[bad_crc.size() / 2] = bad_crc[bad_crc.size() / 2] ^ 0xFF
	var r_bc := StablesFalconrySim.unpack_format3_envelope(bad_crc)

	_check(bool(env_res["ok"]) and found_i64 and bool(unp["ok"]) and i64_exact \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"])),
		"G6.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + corrupt magic/CRC rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64), orig_hash.substr(0, 16),
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	# Static Hygiene Scan across ALL scripts under game/livelihoods/stables/**
	var files := _list_gd_files("res://livelihoods/stables")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player|Engine\\.get_singleton\\(&?\"" + "Player")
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

	_digest_parts.append(["g6_format3", orig_hash, env_bytes.size(), RealmRng.to_hex64(fid), RealmRng.to_hex64(derby_id)])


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
