extends SceneTree
## Integrated Headless Gate Suite for Named Chronicle Lair Bosses, Multi-Phase Tactical
## Co-op Encounters, Live MatterSim Arena Hazards & Procedural Historical Relics
## (`game/monsters/bosses/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://monsters/bosses/tests/test_boss_encounters_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 10
const WORLD_SEED := 5959595959595959  # > 2^52, exercises lossless $i64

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
	print("=== REALMGDX NAMED CHRONICLE BOSSES & PROCEDURAL RELICS INTEGRATED GATE SUITE ===")

	BossEncounterSim.ensure_commands_registered()

	_gate_b1_commands_and_4way_boss_dioramas()
	_gate_b2_chronicle_named_boss_generation_and_materials()
	_gate_b3_coop_raid_phases_mattersim_and_relic_provenance()
	_gate_b4_negative_controls_telegraph_dupe_and_dead_slot()
	_gate_b5_format3_save_roundtrip_i64_and_tamper()
	_gate_b6_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== BOSS ENCOUNTERS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


# ===================================================================== Gate B1: CommandOps + 4x4=16 Voxel Dioramas

func _gate_b1_commands_and_4way_boss_dioramas() -> void:
	print("\n[Gate B1] Slot-Scoped CommandOps & 4 Boss/Reliquary Dioramas x 4 Cardinal Facings (16 Builds)")
	var cmds_ok := true
	for row: Array in BossEncounterSim.BOSS_COMMANDS:
		if not CommandOps.has(row[0] as StringName):
			cmds_ok = false
	_check(cmds_ok and BossEncounterSim.BOSS_COMMANDS.size() == 5,
		"B1.1: All 5 slot-scoped Boss CommandOps registered cleanly",
		"ops=%d" % BossEncounterSim.BOSS_COMMANDS.size())

	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0

	for i in BossVoxelBuilder.ALL_DIORAMAS.size():
		var did: StringName = BossVoxelBuilder.ALL_DIORAMAS[i]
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
			var plan := BossVoxelBuilder.plan_for({"diorama_id": did, "seed": 7100 + i * 41, "facing": fac})
			var pad := _make_padded_volume(plan["lot_size"], BossVoxelBuilder.GROUND_PAD_DEPTH)
			var res := BossVoxelBuilder.build(plan, pad["vol"], pad["origin"])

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
			if Vector3i(res["door_facing"]) != fac:
				fac_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			_digest_parts.append(["b1_%s_%d_%d" % [did, fac.x, fac.z], String(res["hash"])])

		# Repeatability check with identical seed -> bit-identical hash
		var p_a := BossVoxelBuilder.plan_for({"diorama_id": did, "seed": 7100 + i * 41})
		var pad_a := _make_padded_volume(p_a["lot_size"], BossVoxelBuilder.GROUND_PAD_DEPTH)
		var r_a := BossVoxelBuilder.build(p_a, pad_a["vol"], pad_a["origin"])
		var pad_b := _make_padded_volume(p_a["lot_size"], BossVoxelBuilder.GROUND_PAD_DEPTH)
		var r_b := BossVoxelBuilder.build(p_a, pad_b["vol"], pad_b["origin"])
		var det_ok := String(r_a["hash"]) == String(r_b["hash"])

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and fac_ok and hashes.size() == 4 and counts.size() == 1 and det_ok
		_check(ok, "B1 4-way %-26s" % did, "flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s det=%s" % [
			flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok), str(det_ok)])

	_check(total_builds == 16 and max_pal < 255,
		"B1 Total 4x4=16 boss/reliquary builds verified",
		"builds=%d max_pal=%d/255" % [total_builds, max_pal])

	# Negative Controls: injected floating voxel & lot overflow voxel MUST be caught!
	var nc_p := BossVoxelBuilder.plan_for({"diorama_id": &"elder_barrow_wight", "seed": 7199})
	var nc_pad := _make_padded_volume(nc_p["lot_size"], BossVoxelBuilder.GROUND_PAD_DEPTH)
	var nc_res := BossVoxelBuilder.build(nc_p, nc_pad["vol"], nc_pad["origin"])
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"stone"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 12, nc_o.y + 72, nc_o.z + 96, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "B1 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 4, nc_o.y + 6, nc_o.z + 20, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "B1 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))


# ===================================================================== Gate B2: Chronicle-Anchored Boss Generation & Material Tags

func _make_live_chronicle() -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("old_empire"), 11, DataRoot.schema_path(), {"world.size": "small"}))
	if ok:
		ch.call(&"advance_days", 20)
	return ch


func _gate_b2_chronicle_named_boss_generation_and_materials() -> void:
	print("\n[Gate B2] Live C++ Chronicle-Anchored Named Boss Generation Across All 3 Archetypes")
	var ch := _make_live_chronicle()
	var sim := BossEncounterSim.new(WORLD_SEED, 2880, 100)
	var sync_res := sim.sync_from_chronicle(ch)
	_check(bool(sync_res["ok"]) and bool(sync_res["chronicle_bound"]) and int(sync_res["settlement_count"]) >= 3,
		"B2.1: Live C++ Chronicle settlements, provinces, realms & notables synced",
		"setls=%d provs=%d realms=%d notables=%d wars=%d yr=%d" % [
			int(sync_res["settlement_count"]), int(sync_res["province_count"]),
			int(sync_res["realm_count"]), int(sync_res["notable_count"]),
			int(sync_res["war_event_count"]), int(sync_res["chronicle_year"])])

	var gen := sim.generate_chronicle_bosses(ch)
	var b_wight := sim.get_boss_by_archetype("barrow_wight")
	var b_troll := sim.get_boss_by_archetype("troll_matriarch")
	var b_wyrm := sim.get_boss_by_archetype("ashwing_wyrm")

	var ids_i64_ok := int(b_wight["boss_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and int(b_troll["boss_id"]) > RealmRng.MAX_JSON_SAFE_INT \
		and int(b_wyrm["boss_id"]) > RealmRng.MAX_JSON_SAFE_INT
	var names_ok := String(b_wight["name"]) != "" and String(b_troll["name"]) != "" and String(b_wyrm["name"]) != "" \
		and String(b_wight["anchor_settlement_name"]) != "" and String(b_wyrm["relic_maker_name"]) != ""

	var w_wight: Dictionary = b_wight["weakness_bps"]
	var w_troll: Dictionary = b_troll["weakness_bps"]
	var w_wyrm: Dictionary = b_wyrm["weakness_bps"]
	var mats_distinct := int(w_wight["sanctity"]) > 15000 and int(w_wight["silver"]) > 15000 and int(w_wight["cold"]) < 6000 \
		and int(w_troll["heat"]) > 15000 and int(w_troll["cold_iron"]) > 15000 and int(w_troll["stone"]) < 7500 \
		and int(w_wyrm["cold"]) > 15000 and int(w_wyrm["silver"]) > 14000 and int(w_wyrm["heat"]) < 5000

	_check(bool(gen["ok"]) and ids_i64_ok and names_ok and mats_distinct,
		"B2.2: All 3 Chronicle-anchored bosses forged with $i64 IDs & distinct M9ArmourMaterials vulnerabilities",
		"wight='%s' | troll='%s' | wyrm='%s'" % [
			String(b_wight["name"]), String(b_troll["name"]), String(b_wyrm["name"])])

	_digest_parts.append([
		"b2_bosses",
		RealmRng.to_hex64(int(b_wight["boss_id"])), String(b_wight["name"]),
		RealmRng.to_hex64(int(b_troll["boss_id"])), String(b_troll["name"]),
		RealmRng.to_hex64(int(b_wyrm["boss_id"])), String(b_wyrm["name"]),
	])


# ===================================================================== Gate B3: Full 2P Co-op Raid + Live MatterSim + ItemLedger Relic

func _gate_b3_coop_raid_phases_mattersim_and_relic_provenance() -> void:
	print("\n[Gate B3] 2-Player Co-op Raid Lifecycle (P1->P2->P3->DEFEATED), Live MatterSim & ItemLedger Relic")
	var ch := _make_live_chronicle()
	var sim := BossEncounterSim.new(WORLD_SEED + 1, 3600, 100)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.generate_chronicle_bosses(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 1, sim.chronicle_year, 3600)
	ledger.join_player(0, 81001, "Sir_Bram_Tank", "Harrow Ford", "hearthfolk", 200)
	ledger.join_player(1, 81002, "Lyra_Flanker", "Redmere", "hearthfolk", 200)
	sim.join_slot(0, 81001, "Sir_Bram_Tank", 280, "tank", "silver")
	sim.join_slot(1, 81002, "Lyra_Flanker", 220, "flanker", "cold_iron")

	# --- RAID 1: Ashwing Wyrm Broodmother (Live MatterSim Fire Ignition + Full 3-Phase Co-op Clear) ---
	var wyrm_arena := BossEncounterSim.create_boss_matter_arena("ashwing_wyrm")
	sim.attach_matter_arena(wyrm_arena)
	var wyrm := sim.get_boss_by_archetype("ashwing_wyrm")
	var wid := int(wyrm["boss_id"])

	# 1. Both slots engage via canonical GameCommand / CommandOps
	var ch0 := sim.execute_command(GameCommand.make(81001, &"boss_challenge", {"boss_id": wid, "role": "tank", "weapon_material": "silver"}, 0, 1), ledger, ch, wyrm_arena)
	var ch1 := sim.execute_command(GameCommand.make(81002, &"boss_challenge", {"boss_id": wid, "role": "flanker", "weapon_material": "cold_iron"}, 1, 1), ledger, ch, wyrm_arena)
	_check(bool(ch0["ok"]) and bool(ch1["ok"]) and String(sim.get_boss(wid)["phase"]) == BossEncounterSim.PHASE_1_STALK and int(sim.get_boss(wid)["aggro_target_slot"]) == 0,
		"B3.1: 2-player co-op raid engaged Ashwing Wyrm (Slot 0 tank holds opening aggro in PHASE_1_STALK)",
		"aggro=%d phase=%s" % [int(sim.get_boss(wid)["aggro_target_slot"]), String(sim.get_boss(wid)["phase"])])

	# 2. Step 1 tick to arm directional telegraph -> Slot 0 parries matching guard_dir -> Poise Break -> STAGGERED!
	sim.step_ticks(1, wyrm_arena)
	var w_tel := sim.get_boss(wid)
	var t_dir := String(w_tel["telegraph_dir"])
	var parry0 := sim.submit_command(0, &"boss_parry_telegraph", {"boss_id": wid, "guard_dir": t_dir}, ledger, ch, wyrm_arena)
	_check(bool(parry0["ok"]) and bool(parry0["parried"]) and bool(parry0["poise_broken"]) and int(parry0["damage_taken"]) == 0 and int(parry0["stagger_ticks_left"]) >= 3,
		"B3.2: Slot 0 matched directional telegraph parry (%s) -> 0 dmg taken & boss poise broken (STAGGERED)" % t_dir,
		"stagger_ticks=%d poise=%d" % [int(parry0["stagger_ticks_left"]), int(parry0["boss_poise"])])

	# 3. Slot 1 (flanker) exploits STAGGER window with Cold elemental counter (`M9SpellComposer`) -> pushes Wyrm into PHASE_2 + live MatterSim Ignition!
	var cast1 := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wid, "substance": "cold", "form": "cone", "base_damage": 105}, ledger, ch, wyrm_arena)
	var w_p2 := sim.get_boss(wid)
	var mh_p2: Dictionary = w_p2["matter_hazards"]
	_check(bool(cast1["ok"]) and bool(cast1["weakness_hit"]) and bool(cast1["matter_cast_ok"]) \
			and String(w_p2["phase"]) == BossEncounterSim.PHASE_2_ENRAGED_TELEGRAPH \
			and bool(mh_p2["matter_sim_verified"]) and int(mh_p2["hottest_c_tenths"]) >= 2800 and int(mh_p2["fire_cells"]) > 0,
		"B3.3: Slot 1 Frost counter breaks into PHASE_2 & Wyrm Cinder Breath ignites REAL MatterSim cells",
		"dmg=%d hp=%d/%d hottest=%.1fC fire_cells=%d" % [
			int(cast1["damage"]), int(w_p2["hp"]), int(w_p2["max_hp"]),
			float(int(mh_p2["hottest_c_tenths"])) / 10.0, int(mh_p2["fire_cells"])])

	# 4. Verify Threat & Aggro Swap: Slot 1 pulls aggro with frost burst -> Slot 0 taunts back cleanly!
	var cast1_pull := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wid, "substance": "cold", "form": "bolt", "base_damage": 65}, ledger, ch, wyrm_arena)
	var aggro_after_flanker := int(sim.get_boss(wid)["aggro_target_slot"])
	var taunt0 := sim.submit_command(0, &"boss_strike", {"boss_id": wid, "attack_dir": "OVERHEAD", "heavy": true, "taunt": true, "base_damage": 50}, ledger, ch, wyrm_arena)
	var aggro_after_taunt := int(sim.get_boss(wid)["aggro_target_slot"])
	_check(bool(cast1_pull["ok"]) and bool(taunt0["ok"]) and aggro_after_flanker == 1 and aggro_after_taunt == 0 and int(sim.get_boss(wid)["aggro_swaps"]) >= 2,
		"B3.4: 2P co-op threat table swaps aggro to Slot 1 flanker & snaps back to Slot 0 tank on heavy taunt",
		"aggro_seq=0->%d->%d swaps=%d" % [aggro_after_flanker, aggro_after_taunt, int(sim.get_boss(wid)["aggro_swaps"])])

	# 5. Drive Wyrm cleanly into PHASE_3_DESPERATION_ARENA -> then DEFEATED!
	var s1_p3 := sim.submit_command(1, &"boss_strike", {"boss_id": wid, "attack_dir": "THRUST", "heavy": false, "base_damage": 40}, ledger, ch, wyrm_arena)
	var w_p3 := sim.get_boss(wid)
	var reached_p3 := String(w_p3["phase"]) == BossEncounterSim.PHASE_3_DESPERATION_ARENA
	# Parry P3 telegraph if armed, then deliver finishing elemental counter!
	if bool(w_p3["telegraph_active"]):
		sim.submit_command(0, &"boss_parry_telegraph", {"boss_id": wid, "guard_dir": String(w_p3["telegraph_dir"])}, ledger, ch, wyrm_arena)
	var kill_res := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wid, "substance": "cold", "form": "wave", "base_damage": 180}, ledger, ch, wyrm_arena)
	var w_dead := sim.get_boss(wid)
	var expected_phases := [
		BossEncounterSim.PHASE_IDLE,
		BossEncounterSim.PHASE_1_STALK,
		BossEncounterSim.PHASE_2_ENRAGED_TELEGRAPH,
		BossEncounterSim.PHASE_3_DESPERATION_ARENA,
		BossEncounterSim.PHASE_DEFEATED,
	]
	_check(bool(s1_p3["ok"]) and reached_p3 and bool(kill_res["ok"]) and bool(w_dead["defeated"]) and (w_dead["phase_history"] as Array) == expected_phases,
		"B3.5: Wyrm transitions cleanly IDLE -> P1 -> P2 -> P3 -> DEFEATED with live MatterSim P3 escalation",
		"phases=%s hazards=%d slayer_slot=%d" % [
			"->".join(w_dead["phase_history"] as Array),
			int((w_dead["matter_hazards"] as Dictionary)["hazards_triggered"]),
			int(w_dead["slayer_slot"])])

	# 6. Claim Unique Named Historical Relic -> minted into ItemLedger with full provenance + co-op spoil shares + NoticeFeed triumph!
	var claim0 := sim.submit_command(0, &"boss_claim_relic", {"boss_id": wid}, ledger, ch, wyrm_arena)
	var rid := int(claim0.get("relic_item_id", 0))
	var relic_item: ItemModel = ledger.get_item(0, rid)
	var prov: Dictionary = relic_item.craft_profile.get("relic_provenance", {}) if relic_item != null else {}
	var s0_st := sim.get_slot_state(0)
	var s1_st := sim.get_slot_state(1)
	var nf_s0_toasts := nf.get_toasts(0)
	var nf_s1_toasts := nf.get_toasts(1)
	var nf_s0_digest := nf.pop_arrival_digest(0, int(w_dead["anchor_settlement_id"]), 8)

	var relic_ok := bool(claim0["ok"]) and bool(claim0.get("ledger_minted", false)) \
		and rid > RealmRng.MAX_JSON_SAFE_INT \
		and relic_item != null and relic_item.promoted \
		and ledger.get_item(1, rid) == null \
		and String(prov.get("original_maker", "")) != "" \
		and String(prov.get("original_era", "")) != "" \
		and String(prov.get("slain_boss_name", "")) == String(w_dead["name"]) \
		and String(prov.get("slain_boss_epitaph", "")) != "" \
		and int(prov.get("slaying_hero_slot", -1)) == 1 \
		and int(prov.get("claimed_by_slot", -1)) == 0 \
		and (prov.get("coop_assist_slots", []) as Array).has(1) \
		and String(prov.get("affix_name", "")) != "" \
		and int(s0_st["coin_cp"]) > 0 and int(s1_st["coin_cp"]) > 0 \
		and int(s0_st["trophy_shards"]) == 1 and int(s1_st["trophy_shards"]) == 1 \
		and (not nf_s0_toasts.is_empty()) and (not nf_s1_toasts.is_empty()) and (not nf_s0_digest.is_empty())

	_check(relic_ok,
		"B3.6: Unique promoted $i64 Relic minted in ItemLedger with full Chronicle provenance + fair co-op shares + NoticeFeed triumph",
		"relic='%s' affix='%s' s0_cp=%d s1_cp=%d toasts(s0/s1)=%d/%d" % [
			relic_item.display_name if relic_item != null else "?",
			String(prov.get("affix_name", "")),
			int(s0_st["coin_cp"]), int(s1_st["coin_cp"]),
			nf_s0_toasts.size(), nf_s1_toasts.size()])

	# --- RAID 2: Elder Barrow Wight (Verify Live C++ MatterSim Frost Nova Chill < 0 C!) ---
	var wight_arena := BossEncounterSim.create_boss_matter_arena("barrow_wight")
	var wight := sim.get_boss_by_archetype("barrow_wight")
	var wight_id := int(wight["boss_id"])
	sim.submit_command(0, &"boss_challenge", {"boss_id": wight_id, "role": "tank", "weapon_material": "silver"}, ledger, ch, wight_arena)
	sim.submit_command(1, &"boss_challenge", {"boss_id": wight_id, "role": "flanker", "weapon_material": "silver"}, ledger, ch, wight_arena)
	# Push Wight into Phase 2 via Sanctity counter -> triggers Grave Frost Nova onto live MatterSim!
	var sanc_res := sim.submit_command(1, &"boss_cast_counter", {"boss_id": wight_id, "substance": "sanctity", "form": "cone", "base_damage": 160}, ledger, ch, wight_arena)
	var wight_p2 := sim.get_boss(wight_id)
	var mh_w: Dictionary = wight_p2["matter_hazards"]
	_check(bool(sanc_res["ok"]) and bool(sanc_res["weakness_hit"]) \
			and String(wight_p2["phase"]) == BossEncounterSim.PHASE_2_ENRAGED_TELEGRAPH \
			and bool(mh_w["matter_sim_verified"]) and int(mh_w["coldest_c_tenths"]) < 0 and int(mh_w["frost_cells"]) > 0,
		"B3.7: Elder Barrow Wight Grave Frost Nova chills REAL MatterSim arena below 0 C with rime/frost cells",
		"coldest=%.1fC frost_cells=%d" % [float(int(mh_w["coldest_c_tenths"])) / 10.0, int(mh_w["frost_cells"])])

	_digest_parts.append([
		"b3_raid",
		RealmRng.to_hex64(wid),
		RealmRng.to_hex64(rid),
		int(mh_p2["hottest_c_tenths"]),
		int(mh_p2["fire_cells"]),
		int(mh_w["coldest_c_tenths"]),
		int(mh_w["frost_cells"]),
		int(s0_st["coin_cp"]),
		int(s1_st["coin_cp"]),
	])


# ===================================================================== Gate B4: Negative Controls

func _gate_b4_negative_controls_telegraph_dupe_and_dead_slot() -> void:
	print("\n[Gate B4] Negative Controls: Unparried Telegraph, Wrong Parry, Double-Claim, Ninja & Dead/Unengaged Slot")
	var ch := _make_live_chronicle()
	var sim := BossEncounterSim.new(WORLD_SEED + 2, 4320, 100)
	sim.sync_from_chronicle(ch)
	sim.generate_chronicle_bosses(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 2, sim.chronicle_year, 4320)
	ledger.join_player(0, 91001, "Tank_0")
	ledger.join_player(1, 91002, "Flanker_1")
	ledger.join_player(2, 91003, "Ninja_2")
	sim.join_slot(0, 91001, "Tank_0", 240, "tank", "iron")
	sim.join_slot(1, 91002, "Flanker_1", 200, "flanker", "heat")
	sim.join_slot(2, 91003, "Ninja_2", 200, "flanker", "silver")

	var troll := sim.get_boss_by_archetype("troll_matriarch")
	var tid := int(troll["boss_id"])
	sim.submit_command(0, &"boss_challenge", {"boss_id": tid, "role": "tank"})

	# 1. Negative Control: Unengaged Slot 2 CANNOT strike!
	var uneng := sim.submit_command(2, &"boss_strike", {"boss_id": tid})
	_check((not bool(uneng["ok"])) and String(uneng["error"]) == "slot_not_engaged",
		"B4.1 NegControl: unengaged slot cannot strike active boss",
		"err=%s" % String(uneng["error"]))

	# 2. Negative Control: Ignoring a telegraphed heavy strike inflicts heavy damage & fails poise break!
	sim.step_ticks(1)
	var hp_before := int(sim.get_slot_state(0)["hp"])
	var t_armed := bool(sim.get_boss(tid)["telegraph_active"])
	var staggers_before := int(sim.get_boss(tid)["staggers_suffered"])
	var step_res := sim.step_ticks(4)
	var hp_after := int(sim.get_slot_state(0)["hp"])
	var staggers_after := int(sim.get_boss(tid)["staggers_suffered"])
	_check(t_armed and int(step_res["unparried_hits"]) >= 1 and hp_after < hp_before - 50 and staggers_after == staggers_before,
		"B4.2 NegControl: ignoring telegraphed heavy strike inflicts heavy damage & fails poise break",
		"hp=%d->%d staggers=%d" % [hp_before, hp_after, staggers_after])

	# 3. Negative Control: Wrong directional parry takes heavy damage & fails poise break!
	sim.step_ticks(2)
	var t_dir := String(sim.get_boss(tid)["telegraph_dir"])
	var wrong_dir := "LEFT" if t_dir != "LEFT" else "RIGHT"
	var hp_pre_bad_parry := int(sim.get_slot_state(0)["hp"])
	var bad_parry := sim.submit_command(0, &"boss_parry_telegraph", {"boss_id": tid, "guard_dir": wrong_dir})
	_check(bool(bad_parry["ok"]) and (not bool(bad_parry["parried"])) and (not bool(bad_parry["poise_broken"])) and int(bad_parry["damage_taken"]) >= 60 and int(sim.get_slot_state(0)["hp"]) < hp_pre_bad_parry,
		"B4.3 NegControl: wrong guard direction (%s vs %s) takes heavy damage & fails poise break" % [wrong_dir, t_dir],
		"dmg=%d hp=%d->%d" % [int(bad_parry["damage_taken"]), hp_pre_bad_parry, int(sim.get_slot_state(0)["hp"])])

	# 4. Negative Control: Dead slot CANNOT strike or cast!
	sim.submit_command(1, &"boss_challenge", {"boss_id": tid, "role": "flanker"})
	sim.set_slot_hp(0, 0)
	var dead_strike := sim.submit_command(0, &"boss_strike", {"boss_id": tid})
	var dead_cast := sim.submit_command(0, &"boss_cast_counter", {"boss_id": tid, "substance": "heat"})
	_check((not bool(dead_strike["ok"])) and String(dead_strike["error"]) == "slot_dead" \
			and (not bool(dead_cast["ok"])) and String(dead_cast["error"]) == "slot_dead",
		"B4.4 NegControl: dead slot cleanly rejected from striking or casting counters",
		"strike_err=%s cast_err=%s" % [String(dead_strike["error"]), String(dead_cast["error"])])

	# 5. Defeat Troll with Slot 1 -> Ninja Slot 2 rejected (`not_raid_participant`), Slot 1 claims Relic, Double-Claim rejected (`relic_already_claimed`)!
	for _k in 8:
		if bool(sim.get_boss(tid)["defeated"]):
			break
		sim.submit_command(1, &"boss_cast_counter", {"boss_id": tid, "substance": "heat", "form": "wave", "base_damage": 140}, ledger, ch)
	var ninja_claim := sim.submit_command(2, &"boss_claim_relic", {"boss_id": tid}, ledger, ch)
	var legit_claim := sim.submit_command(1, &"boss_claim_relic", {"boss_id": tid}, ledger, ch)
	var dupe_claim1 := sim.submit_command(1, &"boss_claim_relic", {"boss_id": tid}, ledger, ch)
	var dupe_claim0 := sim.submit_command(0, &"boss_claim_relic", {"boss_id": tid}, ledger, ch)

	_check(bool(sim.get_boss(tid)["defeated"]) \
			and (not bool(ninja_claim["ok"])) and String(ninja_claim["error"]) == "not_raid_participant" \
			and bool(legit_claim["ok"]) \
			and (not bool(dupe_claim1["ok"])) and String(dupe_claim1["error"]) == "relic_already_claimed" \
			and (not bool(dupe_claim0["ok"])) and String(dupe_claim0["error"]) == "relic_already_claimed",
		"B4.5 NegControl: anti-ninja rejects Slot 2 & anti-dupe rejects double-claim (`relic_already_claimed`)",
		"ninja=%s dupe1=%s dupe0=%s" % [String(ninja_claim["error"]), String(dupe_claim1["error"]), String(dupe_claim0["error"])])

	_digest_parts.append(["b4_neg", hp_after, int(bad_parry["damage_taken"]), RealmRng.to_hex64(int(legit_claim.get("relic_item_id", 0)))])


# ===================================================================== Gate B5: Format-3 .rlmsav $i64 Round-Trip & Tamper Rejection

func _gate_b5_format3_save_roundtrip_i64_and_tamper() -> void:
	print("\n[Gate B5] Lossless $i64 Serialization (export_state_dict/import_state_dict) & Format-3 .rlmsav")
	var ch := _make_live_chronicle()
	var sim := BossEncounterSim.new(WORLD_SEED + 3, 5760, 100)
	var nf := NoticeFeed.new(true)
	sim.attach_notice_feed(nf)
	sim.sync_from_chronicle(ch)
	sim.generate_chronicle_bosses(ch)

	var ledger := ItemLedger.new(null, WORLD_SEED + 3, sim.chronicle_year, 5760)
	ledger.join_player(0, 95001, "Paladin_0")
	ledger.join_player(1, 95002, "Arcanist_1")
	sim.join_slot(0, 95001, "Paladin_0", 260, "tank", "silver")
	sim.join_slot(1, 95002, "Arcanist_1", 210, "flanker", "silver")

	var wight := sim.get_boss_by_archetype("barrow_wight")
	var bid := int(wight["boss_id"])
	sim.submit_command(0, &"boss_challenge", {"boss_id": bid, "role": "tank"})
	sim.submit_command(1, &"boss_challenge", {"boss_id": bid, "role": "flanker"})
	sim.submit_command(0, &"boss_strike", {"boss_id": bid, "attack_dir": "OVERHEAD", "taunt": true, "base_damage": 60}, ledger, ch)
	for _k in 6:
		if bool(sim.get_boss(bid)["defeated"]):
			break
		sim.submit_command(1, &"boss_cast_counter", {"boss_id": bid, "substance": "sanctity", "form": "wave", "base_damage": 150}, ledger, ch)
	var cl := sim.submit_command(0, &"boss_claim_relic", {"boss_id": bid}, ledger, ch)
	var rid := int(cl.get("relic_item_id", 0))

	# 1. Direct export_state_dict / import_state_dict round-trip + tamper rejection
	var snap := sim.export_state_dict(true)
	var sim_rt_dict := BossEncounterSim.new(1, 0, 1)
	var imp_ok := sim_rt_dict.import_state_dict(snap, true)
	var tampered := snap.duplicate(true)
	tampered["current_tick"] = 9999999
	var imp_bad := BossEncounterSim.new(1, 0, 1).import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and sim_rt_dict.state_hash() == sim.state_hash() and sim_rt_dict.world_seed == WORLD_SEED + 3 \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"B5.1: export_state_dict / import_state_dict exact round-trip + checksum tamper rejection",
		"hash=%s tamper=%s" % [sim_rt_dict.state_hash().substr(0, 16), String(imp_bad["error"])])

	# 2. Full SaveGame Format-3 `.rlmsav` binary envelope round-trip (KNOB + PSLT + LDGR + LAIR + END_) with literal $i64 tags!
	var env_res := sim.pack_format3_envelope([0, 1], ledger)
	var env_bytes: PackedByteArray = env_res.get("bytes", PackedByteArray())
	var save_path := "user://boss_encounters_format3_test.rlmsav"
	var fw := FileAccess.open(save_path, FileAccess.WRITE)
	fw.store_buffer(env_bytes)
	fw.close()
	var disk_bytes := FileAccess.get_file_as_bytes(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

	var i64_needle := "\"$i64\"".to_utf8_buffer()
	var found_i64_in_bin := false
	for bi in range(0, disk_bytes.size() - i64_needle.size()):
		if disk_bytes[bi] == i64_needle[0] and disk_bytes.slice(bi, bi + i64_needle.size()) == i64_needle:
			found_i64_in_bin = true
			break

	var restored_ledger := ItemLedger.new(null, WORLD_SEED + 3, sim.chronicle_year, 5760)
	var unp := BossEncounterSim.unpack_format3_envelope(disk_bytes, restored_ledger)
	var sim_rt: BossEncounterSim = unp.get("sim", null)

	var bad_magic := disk_bytes.duplicate()
	bad_magic[0] = 0x58
	var bad_crc := disk_bytes.duplicate()
	bad_crc[bad_crc.size() - 6] = bad_crc[bad_crc.size() - 6] ^ 0xFF
	var r_bm := BossEncounterSim.unpack_format3_envelope(bad_magic)
	var r_bc := BossEncounterSim.unpack_format3_envelope(bad_crc)

	var f3_ok := bool(env_res["ok"]) and bool(unp["ok"]) and sim_rt != null \
		and bool(unp.get("ledger_restored", false)) and found_i64_in_bin \
		and sim_rt.state_hash() == sim.state_hash() \
		and sim_rt.world_seed == WORLD_SEED + 3 \
		and sim_rt.bosses.has(bid) and sim_rt.minted_relics.has(rid) \
		and restored_ledger.get_item(0, rid) != null and restored_ledger.get_item(0, rid).promoted \
		and (not bool(r_bm["ok"])) and (not bool(r_bc["ok"]))
	_check(f3_ok,
		"B5.2: SaveGame Format-3 .rlmsav lossless $i64 round-trip + bad-magic/bad-CRC tamper rejection",
		"bytes=%d $i64=%s hash=%s bad_magic=%s bad_crc=%s" % [
			env_bytes.size(), str(found_i64_in_bin),
			sim_rt.state_hash().substr(0, 16) if sim_rt != null else "?",
			String(r_bm.get("code", "")), String(r_bc.get("code", ""))])

	_digest_parts.append(["b5_format3", sim.state_hash(), env_bytes.size(), RealmRng.to_hex64(bid), RealmRng.to_hex64(rid)])


# ===================================================================== Gate B6: Static Hygiene Lint

func _gate_b6_static_hygiene_scan() -> void:
	print("\n[Gate B6] Static Hygiene Scan Across game/monsters/bosses/**")
	var files := _list_gd_files("res://monsters/bosses")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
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
		"B6 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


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
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1}
