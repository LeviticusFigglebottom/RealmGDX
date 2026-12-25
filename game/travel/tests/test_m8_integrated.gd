extends SceneTree
## Step 6 M8 Scale, Travel, Economy/Siege & Warband — Integrated Verification Suite
##
## Run headless from `game/`:
##   Godot_v4.8-beta5_win64_console.exe --headless --path . --script res://travel/tests/test_m8_integrated.gd
##
## Run TWICE and assert identical `M8_INTEGRATED_DIGEST=<sha256>` with 0 warnings/errors/leaks.

const TEST_SEED := 0x4D382026

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _digest_records: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		var msg := "FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""]
		_failures.append(msg)
		print("  [X] " + msg)


func _record(key: String, val: Variant) -> void:
	_digest_records[key] = val


static func _cmd(slot: int, op: StringName, args: Dictionary, seq: int) -> GameCommand:
	return GameCommand.make(10001 + slot, op, args, slot, seq)


func _initialize() -> void:
	print("=== Step 6 M8 Scale & Travel Integrated Test Suite ===")
	var tmp_dir := OS.get_user_data_dir().path_join("m8_integrated_test_%d" % OS.get_process_id())
	if not DirAccess.dir_exists_absolute(tmp_dir):
		DirAccess.make_dir_recursive_absolute(tmp_dir)

	var save_path := tmp_dir.path_join("m8_roundtrip.rlmsav")

	# ------------------------------------------------------------------
	# 1. Boot live GameSession + Chronicle ("old_empire") & M8Session
	# ------------------------------------------------------------------
	var gs := GameSession.new(TEST_SEED, "m8-integ-world")
	var cw := gs.create_world(TEST_SEED, "old_empire")
	_check(bool(cw.get("ok", false)), "GameSession.create_world(old_empire)", String(cw.get("error", "")))
	if not bool(cw.get("ok", false)):
		_finish(tmp_dir)
		return

	var m8 := M8Session.new(TEST_SEED)
	m8.register_on_game_session(gs)
	var seeded := m8.seed_from_chronicle(gs.chronicle, 32)
	_check(bool(seeded.get("ok", false)), "M8Session.seed_from_chronicle", String(seeded.get("error", "")))
	_check(float(seeded.get("world_size_m", 0.0)) == 4000.0, "world_size_m == 4000.0")
	_check(int(seeded.get("settlement_count", 0)) == 40, "40 settlements loaded from live Chronicle", "got %d" % int(seeded.get("settlement_count", 0)))
	_check(int(seeded.get("distinct_biomes", 0)) >= 12, ">= 12 distinct verified biomes from data/biomes", "got %d" % int(seeded.get("distinct_biomes", 0)))
	_check(int(seeded.get("regional_actors", 0)) == 1280, "1280 regional actors seeded (40 x 32)")
	_check(int(seeded.get("ferry_count", 0)) >= 2, "at least 2 ferry crossings generated")
	_check(String(seeded.get("live_chronicle_hash", "")) != "", "live Chronicle digest non-empty")

	# Derived-only invariant: WorldSilhouettes MUST NOT expose persistence methods
	_check(not m8.world.has_method(&"to_save_dict"), "WorldSilhouettes has no to_save_dict (derived-only)")
	_check(not m8.world.has_method(&"to_dict"), "WorldSilhouettes has no to_dict (derived-only)")
	_check(not m8.world.has_method(&"from_save_dict"), "WorldSilhouettes has no from_save_dict (derived-only)")

	# Distinct silhouettes across settlement archetypes + City->Castle > 1 km pair
	var arch_hashes: Dictionary = {}
	for sid: int in WorldSilhouettes.sorted_int_keys(m8.world.settlements):
		var s: Dictionary = m8.world.settlements[sid]
		var sil: Dictionary = m8.world.silhouettes[sid]
		arch_hashes[String(s["archetype"])] = String(sil["silhouette_hash"])
	_check(arch_hashes.size() >= 4, "at least 4 distinct settlement archetypes with silhouettes", "got %d" % arch_hashes.size())

	var pair: Dictionary = m8.world.find_city_to_castle_pair()
	_check(bool(pair.get("ok", false)), "City -> Castle > 1 km pair found", String(pair.get("error", "")))
	var city_id := int(pair.get("city_id", 1))
	var castle_id := int(pair.get("castle_id", 2))
	_check(float(pair.get("distance_m", 0.0)) > 1000.0, "City -> Castle straight distance > 1000 m", "%.1f m" % float(pair.get("distance_m", 0.0)))

	# 1-draw-call MultiMesh build + clean free (zero leaks)
	var all_sids := WorldSilhouettes.sorted_int_keys(m8.world.settlements)
	var mmi: MultiMeshInstance3D = m8.world.build_batched_silhouette_multimesh(all_sids, Vector3.ZERO)
	_check(mmi != null and mmi.multimesh != null and mmi.multimesh.instance_count > 40,
		"1-draw-call silhouette MultiMesh populated",
		"instances=%d" % (mmi.multimesh.instance_count if mmi != null and mmi.multimesh != null else 0))
	if mmi != null:
		mmi.free()

	# Seed-sensitivity control + negative controls on WorldSilhouettes
	var gs_alt := GameSession.new(TEST_SEED ^ 0x5A5A, "m8-alt-world")
	var cw_alt := gs_alt.create_world(TEST_SEED ^ 0x5A5A, "old_empire")
	_check(bool(cw_alt.get("ok", false)), "alternate seed Chronicle booted")
	var w_alt := WorldSilhouettes.new(TEST_SEED ^ 0x5A5A)
	var wr_alt := w_alt.seed_from_chronicle(gs_alt.chronicle)
	_check(bool(wr_alt.get("ok", false)), "alternate WorldSilhouettes seeded")
	_check(w_alt.state_hash() != m8.world.state_hash(), "WorldSilhouettes seed sensitivity control (distinct hash)")
	var bad_w := WorldSilhouettes.new(1).seed_from_chronicle(null)
	_check(not bool(bad_w.get("ok", true)), "WorldSilhouettes rejects null Chronicle")
	_check(not m8.world.is_valid_settlement(-999), "WorldSilhouettes rejects invalid settlement_id")

	_record("world_hash", m8.world.state_hash())
	_record("city_castle_pair", {"city": city_id, "castle": castle_id, "dist": snappedf(float(pair.get("distance_m", 0.0)), 0.1)})

	# ------------------------------------------------------------------
	# 2. Join 2 Players (slot 0 & slot 1) on live GameSession + M8Session
	# ------------------------------------------------------------------
	var s0_gs := gs.join_slot(10001, city_id, 0)
	var s1_gs := gs.join_slot(10002, castle_id, 1)
	_check(s0_gs == 0 and s1_gs == 1, "GameSession joined slot 0 and slot 1")
	m8.travel.slots[0]["settlement_id"] = city_id
	m8.travel.slots[0]["coin"] = 1200
	m8.travel.slots[0]["display_name"] = "Alden"
	m8.travel.slots[1]["settlement_id"] = castle_id
	m8.travel.slots[1]["coin"] = 1200
	m8.travel.slots[1]["display_name"] = "Bryn"
	_check(gs.notice_feed.has_slot(0) and gs.notice_feed.has_slot(1), "NoticeFeed registered slots 0 and 1")

	# ------------------------------------------------------------------
	# 3. RegionSchedules (1,280 actors) + Minimal `RSCH` Contract
	# ------------------------------------------------------------------
	var storm_map := {castle_id: true}
	var sc_res := m8.step_regional_schedules(m8.travel.sim_tick + 720, storm_map)
	_check(bool(sc_res.get("ok", false)), "RegionSchedules step_tick ok")
	var step_ms := float(sc_res.get("elapsed_ms", 999.0))
	_check(step_ms < 5.0, "RegionSchedules 1280 actors < 5.0 ms", "elapsed=%.3f ms" % step_ms)
	_check(int(sc_res.get("actor_count", 0)) == 1280, "1280 actors stepped")

	# Verify RSCH stores ONLY schema_version, last_tick, actor_override (NO actor_role/actor_phase!)
	var rsch_dict := m8.schedules.to_save_dict()
	var rsch_keys := rsch_dict.keys()
	rsch_keys.sort()
	_check(rsch_keys == ["actor_override", "last_tick", "schema_version"], "RSCH persists ONLY schema_version, last_tick, actor_override", "got %s" % str(rsch_keys))
	_check(not rsch_dict.has("actor_role") and not rsch_dict.has("actor_phase"), "RSCH omits derived actor_role and actor_phase")

	# Reconstruct into fresh RegionSchedules and verify bit-identical actor_phase & state_hash
	var sched_rebuilt := RegionSchedules.new(m8.world_seed)
	var pre_load_rsch := sched_rebuilt.from_save_dict(rsch_dict)
	_check(bool(pre_load_rsch.get("ok", false)), "RegionSchedules stages RSCH cleanly before seed_for_world")
	_check(sched_rebuilt.has_pending_rsch(), "RegionSchedules flagged pending RSCH before seeding")
	var sc_seed2 := sched_rebuilt.seed_for_world(m8.world, 32)
	_check(bool(sc_seed2.get("ok", false)), "RegionSchedules re-seeded & auto-applied staged RSCH")
	_check(not sched_rebuilt.has_pending_rsch(), "pending RSCH cleared after seeding")
	_check(sched_rebuilt.state_hash() == m8.schedules.state_hash(), "RSCH closed-form reconstruction matches bit-identically")
	_record("rsch_hash_initial", m8.schedules.state_hash())

	# ------------------------------------------------------------------
	# 4. CommandOps Verification (Built-ins + Dynamically Registered M8 Ops)
	# ------------------------------------------------------------------
	_check(CommandOps.has(&"travel_to") and CommandOps.has(&"request_compression"), "Built-in travel_to & request_compression known")
	for op_name: StringName in [&"mount_acquire", &"mount_up", &"dismount", &"mount_gait", &"board_ferry", &"warband_order", &"warband_resolve", &"bank_deposit", &"bank_loan", &"bank_repay", &"siege_start", &"siege_bombard", &"wall_repair", &"embargo_set"]:
		_check(CommandOps.has(op_name), "Dynamic M8 CommandOp registered: %s" % String(op_name))

	var bad_cmd := m8.execute_command(_cmd(0, &"travel_to", {}, 1))
	_check(not bool(bad_cmd.get("ok", true)), "CommandOps rejects travel_to missing required 'place' arg")

	# ------------------------------------------------------------------
	# 5. Mounts, Ferries, Fast Travel (`travel_to`) & NoticeFeed Arrival Digest
	# ------------------------------------------------------------------
	var s1_hash_before_s0 := m8.slot_hash(1)
	var s1_feed_before_s0 := gs.notice_feed.to_dict(1)

	# Acquire mount + mount up + gait via CommandOps for slot 0
	var acq := m8.execute_command(_cmd(0, &"mount_acquire", {"breed": "road_courser", "name": "Ashwind"}, 2))
	_check(bool(acq.get("ok", false)), "slot 0 mount_acquire(road_courser) via CommandOps", String(acq.get("error", "")))
	var mount_id := int(acq.get("mount_id", 0))
	var mup := m8.execute_command(_cmd(0, &"mount_up", {"mount_id": mount_id}, 3))
	_check(bool(mup.get("ok", false)), "slot 0 mount_up via CommandOps", String(mup.get("error", "")))
	var gait_res := m8.execute_command(_cmd(0, &"mount_gait", {"gait": "gallop"}, 4))
	_check(bool(gait_res.get("ok", false)), "slot 0 mount_gait(gallop) via CommandOps", String(gait_res.get("error", "")))
	_check(m8.travel.current_speed_mps(0) > 8.0, "mounted gallop faster than foot")

	# Saddlebag load & overload negative control
	var bag_ok: Dictionary = m8.travel.load_saddlebag(0, mount_id, "iron_ingot", 25.0)
	_check(bool(bag_ok.get("ok", false)), "saddlebag accepts load within capacity")
	var bag_over: Dictionary = m8.travel.load_saddlebag(0, mount_id, "anvil_slab", 500.0)
	_check(not bool(bag_over.get("ok", true)), "saddlebag rejects overload")

	# Ferry operating hours & storm closure tests
	var fid := WorldSilhouettes.sorted_int_keys(m8.travel.ferries)[0]
	var ferry_rec: Dictionary = m8.travel.ferries[fid]
	var f_from := int(ferry_rec["from_id"])
	var f_to := int(ferry_rec["to_id"])
	var saved_s0_loc := int(m8.travel.slots[0]["settlement_id"])
	m8.travel.slots[0]["settlement_id"] = f_from
	var night_ferry := m8.travel.board_ferry(0, fid, 1440 + 2 * 60) # 02:00 night
	_check(not bool(night_ferry.get("ok", true)), "ferry closed at 02:00 night")
	m8.travel.set_ferry_weather(fid, "storm")
	var storm_ferry := m8.travel.board_ferry(0, fid, 1440 + 10 * 60) # 10:00 storm
	_check(not bool(storm_ferry.get("ok", true)), "ferry closed during storm")
	m8.travel.set_ferry_weather(fid, "clear")
	var day_ferry := m8.execute_command(_cmd(0, &"board_ferry", {"ferry_id": fid, "at_tick": 1440 + 10 * 60}, 5))
	_check(bool(day_ferry.get("ok", false)), "ferry crossing succeeds in clear daylight", String(day_ferry.get("error", "")))
	_check(int(m8.travel.slots[0]["settlement_id"]) == f_to, "ferry moved slot 0 to opposite bank")
	m8.travel.slots[0]["settlement_id"] = saved_s0_loc

	# Pre-queue a destination world event into slot 0's NoticeFeed arrival queue so arrival pops it!
	var q_ev := gs.notice_feed.push_event(0, "Famine", {"settlement_id": castle_id, "tick": m8.travel.sim_tick, "text": "Grain stores ran low in the castle ward."})
	_check(bool(q_ev.get("ok", false)), "queued destination event on slot 0 NoticeFeed")

	# Fast travel slot 0 from city -> castle (>1 km) via built-in CommandOp `travel_to`
	var pre_tick := int(gs.chronicle.call(&"get_tick"))
	var ft := m8.execute_command(_cmd(0, &"travel_to", {"place": castle_id, "escort_strength": 12, "force_encounter_kind": "bandit_ambush"}, 6))
	_check(bool(ft.get("ok", false)), "CommandOp travel_to(city -> castle) ok", String(ft.get("error", "")))
	var post_tick := int(gs.chronicle.call(&"get_tick"))
	_check(post_tick > pre_tick, "travel_to advanced live Chronicle tick", "%d -> %d" % [pre_tick, post_tick])
	_check(bool(ft.get("chronicle_advanced", false)), "chronicle_advanced == true")
	_check(int(m8.travel.slots[0]["settlement_id"]) == castle_id, "slot 0 arrived at castle")
	_check(int(m8.travel.slots[1]["settlement_id"]) == castle_id, "slot 1 location unaffected by slot 0 travel")
	var enc_escort: Dictionary = ft.get("encounter", {})
	_check(String(enc_escort.get("outcome", "")) == "escort_routed_bandits", "escort routed bandit ambush (+18g)")
	var digest_arr: Array = ft.get("notice_feed_digest", [])
	_check(digest_arr.size() >= 1, "fast_travel triggered NoticeFeed arrival digest for slot 0", "digest_len=%d" % digest_arr.size())
	_check(gs.notice_feed.get_journal(0).size() >= 1, "slot 0 NoticeFeed journal recorded arrival digest")
	_record("fast_travel_ticks", post_tick - pre_tick)

	# Encounter deterrence comparison on an isolated TravelSim: escort > mounted > foot
	var enc_sim := TravelSim.new(m8.world, TEST_SEED)
	enc_sim.join_slot(0, "Escort", city_id, 500)
	enc_sim.join_slot(1, "Mounted", city_id, 500)
	enc_sim.join_slot(2, "OnFoot", city_id, 500)
	var m_fast := enc_sim.acquire_mount(1, "road_courser", "Swift", true)
	enc_sim.mount_up(1, int(m_fast.get("mount_id", 0)))
	var r_esc := enc_sim.fast_travel(0, castle_id, null, null, 12, "bandit_ambush")
	var r_mnt := enc_sim.fast_travel(1, castle_id, null, null, 0, "bandit_ambush")
	var r_ft := enc_sim.fast_travel(2, castle_id, null, null, 0, "bandit_ambush")
	var d_esc := int((r_esc["encounter"] as Dictionary)["coin_delta"])
	var d_mnt := int((r_mnt["encounter"] as Dictionary)["coin_delta"])
	var d_ft := int((r_ft["encounter"] as Dictionary)["coin_delta"])
	_check(String((r_esc["encounter"] as Dictionary)["outcome"]) == "escort_routed_bandits"
		and String((r_mnt["encounter"] as Dictionary)["outcome"]) == "outran_on_mount"
		and String((r_ft["encounter"] as Dictionary)["outcome"]) == "paid_bandit_toll"
		and d_esc > d_mnt and d_mnt > d_ft,
		"encounter outcomes: escort (%+dg) > mounted (%+dg) > foot (%+dg)" % [d_esc, d_mnt, d_ft])

	# Time compression via built-in CommandOp `request_compression`
	var pre_comp := int(gs.chronicle.call(&"get_tick"))
	var comp := m8.execute_command(_cmd(0, &"request_compression", {"factor": 60.0, "days": 2}, 7))
	_check(bool(comp.get("ok", false)), "CommandOp request_compression ok")
	_check(int(gs.chronicle.call(&"get_tick")) == pre_comp + 2880, "request_compression advanced Chronicle by 2 days")

	# ------------------------------------------------------------------
	# 6. WarbandBattle (orders, 24-seed sweep, matchup control, NoticeFeed)
	# ------------------------------------------------------------------
	var b_cr := m8.battle.create_battle(0, castle_id, 18, 18, "braced_spears")
	_check(bool(b_cr.get("ok", false)), "WarbandBattle.create_battle ok")
	var bid := int(b_cr["battle_id"])

	# Negative controls: wrong slot & invalid order
	var bad_slot_ord := m8.execute_command(_cmd(1, &"warband_order", {"battle_id": bid, "order": "HOLD"}, 8))
	_check(not bool(bad_slot_ord.get("ok", true)), "WarbandBattle rejects order from non-owner slot 1")
	var bad_ord := m8.execute_command(_cmd(0, &"warband_order", {"battle_id": bid, "order": "TELEPORT"}, 9))
	_check(not bool(bad_ord.get("ok", true)), "WarbandBattle rejects unknown order")

	# Resolve battle via CommandOp and confirm NoticeFeed battle outcome for slot 0 ONLY
	var s0_journal_pre_battle := gs.notice_feed.get_journal(0).size()
	var s0_toasts_pre_battle := gs.notice_feed.get_toasts(0).size()
	var s0_pending_pre_battle := gs.notice_feed.get_pending_toasts(0).size()
	var s0_arr_pre_battle := gs.notice_feed.pending_arrival_count(0, castle_id)
	var b_res := m8.execute_command(_cmd(0, &"warband_resolve", {"battle_id": bid, "order": "FLANK", "max_rounds": 8}, 10))
	_check(bool(b_res.get("ok", false)), "CommandOp warband_resolve(FLANK) ok", String(b_res.get("error", "")))
	var b_out := String(b_res.get("outcome", ""))
	_check(b_out != "" and b_out != "ongoing", "valid battle outcome reached", b_out)
	var s0_battle_surfaced := (gs.notice_feed.get_journal(0).size() > s0_journal_pre_battle) \
		or (gs.notice_feed.get_toasts(0).size() > s0_toasts_pre_battle) \
		or (gs.notice_feed.get_pending_toasts(0).size() > s0_pending_pre_battle) \
		or (gs.notice_feed.pending_arrival_count(0, castle_id) > s0_arr_pre_battle)
	_check(s0_battle_surfaced, "WarbandBattle surfaced outcome into slot 0 NoticeFeed")
	_record("battle_outcome", b_out)

	# 24-seed tactical sweep & matchup control:
	# - vs braced_spears: FLANK & HOLD clearly outperform frontal CHARGE
	# - vs skirmish_raiders: CHARGE wins decisively (matchup control!)
	var sweep := WarbandBattle.new(TEST_SEED + 77)
	var flank_vs_spear_wins := 0
	var charge_vs_spear_wins := 0
	var charge_vs_raider_wins := 0
	for s_i in 24:
		var seed_i := TEST_SEED + 1000 + s_i * 31
		var bf := sweep.create_battle(0, city_id, 18, 18, "braced_spears", seed_i)
		var rf := sweep.resolve_with_order(0, int(bf["battle_id"]), "FLANK", 8, 2000 + s_i * 60)
		if String(rf.get("outcome", "")).begins_with("victory"):
			flank_vs_spear_wins += 1
		var bc := sweep.create_battle(0, city_id, 18, 18, "braced_spears", seed_i)
		var rc := sweep.resolve_with_order(0, int(bc["battle_id"]), "CHARGE", 8, 4000 + s_i * 60)
		if String(rc.get("outcome", "")).begins_with("victory"):
			charge_vs_spear_wins += 1
		var br := sweep.create_battle(0, city_id, 18, 18, "skirmish_raiders", seed_i)
		var rr := sweep.resolve_with_order(0, int(br["battle_id"]), "CHARGE", 8, 6000 + s_i * 60)
		if String(rr.get("outcome", "")).begins_with("victory"):
			charge_vs_raider_wins += 1
	_check(flank_vs_spear_wins > charge_vs_spear_wins,
		"tactical order effect vs braced_spears: FLANK (%d/24) > CHARGE (%d/24)" % [flank_vs_spear_wins, charge_vs_spear_wins])
	_check(charge_vs_raider_wins > charge_vs_spear_wins,
		"matchup control: CHARGE vs raiders (%d/24) > CHARGE vs braced_spears (%d/24)" % [charge_vs_raider_wins, charge_vs_spear_wins])
	_record("tactical_sweep", {"flank_spears": flank_vs_spear_wins, "charge_spears": charge_vs_spear_wins, "charge_raiders": charge_vs_raider_wins})

	# ------------------------------------------------------------------
	# 7. Economy, Banking, Siege & Wall Breach + NoticeFeed Events
	# ------------------------------------------------------------------
	var branches: Array[int] = []
	for sid: int in WorldSilhouettes.sorted_int_keys(m8.world.settlements):
		if bool((m8.world.settlements[sid] as Dictionary).get("has_counting_house", false)):
			branches.append(sid)
	_check(branches.size() >= 2, "at least 2 counting house branches seeded")
	var b0 := branches[0]
	var b1 := branches[1]

	# Deposit + LOC + cross-branch redeem via CommandOps for slot 0
	var dep := m8.execute_command(_cmd(0, &"bank_deposit", {"branch_id": b0, "amount": 400}, 11))
	_check(bool(dep.get("ok", false)), "slot 0 bank_deposit ok")
	var loc := m8.execute_command(_cmd(0, &"bank_issue_loc", {"branch_id": b0, "face_value": 150, "from_deposit": true}, 12))
	_check(bool(loc.get("ok", false)), "slot 0 bank_issue_loc ok")
	var loc_id := int(loc["loc_id"])
	var red := m8.execute_command(_cmd(0, &"bank_redeem_loc", {"branch_id": b1, "loc_id": loc_id}, 13))
	_check(bool(red.get("ok", false)), "slot 0 cross-branch bank_redeem_loc ok")
	var red2 := m8.execute_command(_cmd(0, &"bank_redeem_loc", {"branch_id": b1, "loc_id": loc_id}, 14))
	_check(not bool(red2.get("ok", true)), "LOC double-redemption rejected")

	# Slot 0 loan default -> bounty + NoticeFeed debt crisis strictly for slot 0!
	var loan := m8.execute_command(_cmd(0, &"bank_loan", {"branch_id": b0, "principal": 200, "term_days": 5}, 15))
	_check(bool(loan.get("ok", false)), "slot 0 bank_loan ok")
	var adv_def := m8.civic.advance_bank_days(8)
	_check(bool(adv_def.get("ok", false)) and int(adv_def.get("defaults_triggered", 0)) >= 1, "overdue loan triggers default + bounty")

	# Check slot 1 isolation after ALL slot 0 mutations above!
	_check(m8.slot_hash(1) == s1_hash_before_s0, "2-player isolation: slot 1 M8 state untouched by slot 0 travel/battle/banking")
	_check(RealmRng.hash_variant(gs.notice_feed.to_dict(1)) == RealmRng.hash_variant(s1_feed_before_s0), "2-player isolation: slot 1 NoticeFeed untouched by slot 0 events")

	# Now mutate slot 1 independently and confirm slot 0 stays bit-identical!
	var s0_hash_before_s1 := m8.slot_hash(0)
	var s0_feed_before_s1 := gs.notice_feed.to_dict(0)
	var s1_dep := m8.execute_command(_cmd(1, &"bank_deposit", {"branch_id": b1, "amount": 250}, 16))
	_check(bool(s1_dep.get("ok", false)), "slot 1 independent bank_deposit ok")
	var s1_acq := m8.execute_command(_cmd(1, &"mount_acquire", {"breed": "pack_mule", "name": "Bramble"}, 17))
	_check(bool(s1_acq.get("ok", false)), "slot 1 independent mount_acquire ok")
	_check(m8.slot_hash(1) != s1_hash_before_s0, "sensitivity control: slot 1 hash changed after slot 1 mutation")
	_check(m8.slot_hash(0) == s0_hash_before_s1, "bidirectional isolation: slot 0 M8 state untouched by slot 1 mutations")
	_check(RealmRng.hash_variant(gs.notice_feed.to_dict(0)) == RealmRng.hash_variant(s0_feed_before_s1), "bidirectional isolation: slot 0 NoticeFeed untouched by slot 1")

	# World-level Siege, Wall Breach, Embargo & Famine/Boom Price Shifts + NoticeFeed
	var siege_sid := castle_id
	var s_start := m8.execute_command(_cmd(0, &"siege_start", {"settlement_id": siege_sid, "engine": "trebuchet"}, 18))
	_check(bool(s_start.get("ok", false)), "siege_start ok")
	var mkt_siege := m8.civic.compute_market_snapshot(siege_sid)
	_check(bool(mkt_siege.get("suspended_by_siege", false)) and not bool(mkt_siege.get("is_market_day", true)), "market day suspended under siege")

	var breached := false
	for _v in 12:
		var bomb := m8.execute_command(_cmd(0, &"siege_bombard", {"settlement_id": siege_sid, "section_id": "north_wall", "engine": "trebuchet", "volleys": 2}, 19))
		if bool(bomb.get("wall_breached", false)):
			breached = true
			break
	_check(breached, "trebuchet bombardment breached north_wall")
	_check(bool((m8.world.silhouettes[siege_sid] as Dictionary).get("wall_breached", false)), "WorldSilhouettes updated with breached wall silhouette")

	# Step regional schedules during siege + breach to populate RSCH overrides (`OVR_SIEGE_SHELTER`, `OVR_WALL_REPAIR`)
	var sc_siege := m8.step_regional_schedules(m8.travel.sim_tick + 30)
	_check(bool(sc_siege.get("ok", false)), "RegionSchedules stepped under active siege + breach")
	_check((m8.schedules.to_save_dict()["actor_override"] as Dictionary).size() > 0, "RSCH recorded sparse overrides under siege/breach")

	# Embargo & Famine/Boom price shifts into NoticeFeed
	var emb := m8.execute_command(_cmd(0, &"embargo_set", {"settlement_id": city_id, "active": true, "reason": "customs_dispute"}, 20))
	_check(bool(emb.get("ok", false)), "embargo_set ok")
	var fam := m8.civic.record_price_shift(city_id, "grain", 2.35, true)
	_check(bool(fam.get("ok", false)) and bool(fam.get("famine", false)), "record_price_shift(famine) emitted into NoticeFeed")
	var boom := m8.civic.record_price_shift(city_id, "luxury", 0.62, false)
	_check(bool(boom.get("ok", false)) and not bool(boom.get("famine", true)), "record_price_shift(boom) emitted into NoticeFeed")

	# ------------------------------------------------------------------
	# 8. Real SaveGame Format-3 `.rlmsav` Round-Trip (`TRVL`/`ECON`/`WARB`/`RSCH`)
	# ------------------------------------------------------------------
	var pre_save_state_hash := m8.state_hash()
	var pre_save_pers_hash := m8.persistent_state_hash()
	var pre_save_world_hash := m8.world.state_hash()
	var pre_save_rsch_hash := m8.schedules.state_hash()
	var pre_save_trvl_hash := m8.travel.state_hash()
	var pre_save_warb_hash := m8.battle.state_hash()
	var pre_save_econ_hash := m8.civic.state_hash()
	var pre_save_tick := int(gs.chronicle.call(&"get_tick"))

	var saved := m8.save_to_rlmsav(save_path, gs, {"label": "step6_m8_roundtrip"})
	_check(bool(saved.get("ok", false)), "M8Session.save_to_rlmsav (Format-3 .rlmsav) ok", String(saved.get("error", "")))

	var val_file := SaveGame.validate_file(save_path)
	_check(bool(val_file.get("ok", false)), "SaveGame.validate_file passed CRC & TLV validation", String(val_file.get("error", "")))

	var rec_env := SaveGame.load_file_with_recovery(save_path)
	_check(bool(rec_env.get("ok", false)), "SaveGame.load_file_with_recovery ok")
	var env: Dictionary = rec_env.get("envelope", {})
	var ctags: Dictionary = env.get("chunks_by_tag", {})
	_check(not bool(env.get("legacy", true)), "Format-3 TLV envelope written (legacy == false)")
	_check(ctags.has("TRVL") and ctags.has("ECON") and ctags.has("WARB") and ctags.has("RSCH"), "All 4 M8 chunks present: TRVL, ECON, WARB, RSCH")
	_check(not ctags.has("WSIL") and not ctags.has("SILH"), "WorldSilhouettes NOT saved as a chunk")

	# Verify TRVL & ECON mixed sections (255 + slot 0 + slot 1)
	var trvl_secs: Dictionary = (ctags["TRVL"] as Dictionary).get("decoded_sections", {})
	var econ_secs: Dictionary = (ctags["ECON"] as Dictionary).get("decoded_sections", {})
	_check(trvl_secs.has("255") and trvl_secs.has("0") and trvl_secs.has("1"), "TRVL has mixed sections 255, 0, 1", "keys=%s" % str(trvl_secs.keys()))
	_check(econ_secs.has("255") and econ_secs.has("0") and econ_secs.has("1"), "ECON has mixed sections 255, 0, 1", "keys=%s" % str(econ_secs.keys()))

	# Verify RSCH chunk JSON on disk contains ONLY schema_version, last_tick, actor_override!
	var rsch_on_disk: Dictionary = (ctags["RSCH"] as Dictionary).get("json", {})
	var rsch_inner: Dictionary = rsch_on_disk.get("m8_rsch", {})
	var rsch_disk_keys := rsch_inner.keys()
	rsch_disk_keys.sort()
	_check(rsch_disk_keys == ["actor_override", "last_tick", "schema_version"], "On-disk RSCH chunk stores ONLY schema_version, last_tick, actor_override", "got %s" % str(rsch_disk_keys))

	# Load into a completely fresh GameSession + M8Session
	var gs2 := GameSession.new(0, "fresh-load")
	var m8_2 := M8Session.new(0)
	var lres := m8_2.load_from_rlmsav(save_path, gs2)
	_check(bool(lres.get("ok", false)), "M8Session.load_from_rlmsav into fresh session ok", String(lres.get("error", "")))
	_check(gs2.is_chronicle_ready(), "loaded GameSession has live Chronicle")
	_check(int(gs2.chronicle.call(&"get_tick")) == pre_save_tick, "loaded Chronicle tick matches exactly")
	var w_diff := ""
	if m8_2.world.state_hash() != pre_save_world_hash:
		if m8_2.world.live_chronicle_hash != m8.world.live_chronicle_hash:
			w_diff += "live_chronicle_hash "
		if RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8_2.world.realms)) != RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8.world.realms)):
			w_diff += "realms "
		if RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8_2.world.provinces)) != RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8.world.provinces)):
			w_diff += "provinces "
		if RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8_2.world.settlements)) != RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8.world.settlements)):
			w_diff += "settlements "
			for sid_d: int in WorldSilhouettes.sorted_int_keys(m8.world.settlements):
				var sa: Dictionary = m8.world.settlements[sid_d]
				var sb: Dictionary = m8_2.world.settlements.get(sid_d, {})
				for fk in sa.keys():
					if sa[fk] != sb.get(fk, null):
						w_diff += "[s%d.%s: %s vs %s] " % [sid_d, String(fk), str(sa[fk]), str(sb.get(fk, null))]
						break
				if w_diff.length() > 220:
					break
		if RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8_2.world.silhouettes)) != RealmRng.hash_variant(WorldSilhouettes._hex_keyed_map(m8.world.silhouettes)):
			w_diff += "silhouettes "
		if RealmRng.hash_variant(m8_2.world.road_edges) != RealmRng.hash_variant(m8.world.road_edges):
			w_diff += "road_edges "
	_check(m8_2.world.state_hash() == pre_save_world_hash, "regenerated WorldSilhouettes (+ breached walls) matches bit-identically", w_diff)
	_check(m8_2.schedules.state_hash() == pre_save_rsch_hash, "RSCH restored state_hash matches bit-identically")
	_check(m8_2.travel.state_hash() == pre_save_trvl_hash, "TRVL restored state_hash matches bit-identically")
	_check(m8_2.battle.state_hash() == pre_save_warb_hash, "WARB restored state_hash matches bit-identically")
	_check(m8_2.civic.state_hash() == pre_save_econ_hash, "ECON restored state_hash matches bit-identically")
	_check(m8_2.persistent_state_hash() == pre_save_pers_hash, "persistent_state_hash matches bit-identically")
	_check(m8_2.state_hash() == pre_save_state_hash, "full M8Session.state_hash matches bit-identically")

	# Forward continuation equivalence after `.rlmsav` load!
	var step_a1 := m8.execute_command(_cmd(0, &"request_compression", {"factor": 60.0, "days": 1}, 21))
	var step_a2 := m8_2.execute_command(_cmd(0, &"request_compression", {"factor": 60.0, "days": 1}, 21))
	_check(bool(step_a1.get("ok", false)) and bool(step_a2.get("ok", false)), "post-load forward compression ok on both")
	_check(m8.state_hash() == m8_2.state_hash(), "post-load forward continuation bit-identical across both sessions")

	# Huge int64 slot (> 2^53) lossless `$i64` JSON round-trip + adversarial rejection
	var huge_slot: int = 9007199254741237
	var m8_big := M8Session.new(TEST_SEED)
	m8_big.seed_from_chronicle(gs.chronicle, 8)
	var j_big := m8_big.join_slot(huge_slot, "GiantSlot", city_id, 777)
	_check(bool(j_big.get("ok", false)), "huge int64 slot joined cleanly")
	var pre_big_hash := m8_big.persistent_state_hash()
	var json_str := m8_big.save_json()
	_check(json_str != "" and json_str.find("$i64") >= 0, "save_json($i64) emitted lossless int64 tag")
	var m8_big2 := M8Session.new(TEST_SEED)
	m8_big2.seed_from_chronicle(gs.chronicle, 8)
	var lj := m8_big2.load_json(json_str)
	_check(bool(lj.get("ok", false)), "load_json($i64) ok", String(lj.get("error", "")))
	_check(m8_big2.travel.slots.has(huge_slot), "huge int64 slot key preserved losslessly > 2^53")
	_check(m8_big2.persistent_state_hash() == pre_big_hash, "huge int64 JSON round-trip bit-identical")

	# Adversarial rejection leaves live session untouched
	var bad_load := m8_big2.from_save_dict({"format": "wrong", "schema_version": 999})
	_check(not bool(bad_load.get("ok", true)), "adversarial dict rejected")
	var bad_json := m8_big2.load_json("{\"format\":\"realm-m8-scale-travel\",\"checksum_sha256\":\"deadbeef\"}")
	_check(not bool(bad_json.get("ok", true)), "tampered JSON checksum rejected")
	_check(m8_big2.persistent_state_hash() == pre_big_hash, "live state untouched after rejected loads")

	_record("post_roundtrip_state_hash", m8_2.state_hash())
	_record("huge_slot_hash", m8_big2.persistent_state_hash())

	# ------------------------------------------------------------------
	# 9. Static Architecture & Multiplayer Lint on game/travel/*.gd
	# ------------------------------------------------------------------
	_lint_travel_sources()

	_finish(tmp_dir)


func _lint_travel_sources() -> void:
	var travel_files := [
		"res://travel/world_silhouettes.gd",
		"res://travel/region_schedules.gd",
		"res://travel/travel_sim.gd",
		"res://travel/warband_battle.gd",
		"res://travel/m8_economy_siege.gd",
		"res://travel/m8_session.gd",
	]
	var forbidden := [
		"randf(", "randi(", "randfn(", "randf_range(", "randi_range(", "RandomNumberGenerator",
		"var_to_bytes", "store_var", "M8Rng", "M8DataRoot", "m8_rng.gd",
		"the_player", "get_player(", "local_player", "/root/Player",
	]
	var hits: Array[String] = []
	for path: String in travel_files:
		var abs_p := ProjectSettings.globalize_path(path)
		var txt := FileAccess.get_file_as_string(abs_p)
		_check(txt != "", "lint readable: %s" % path)
		for line_raw in txt.split("\n"):
			var trimmed := line_raw.strip_edges()
			if trimmed.begins_with("#"):
				continue
			var code_part := trimmed.split("#")[0]
			for pat: String in forbidden:
				if code_part.find(pat) >= 0:
					hits.append("%s contains '%s'" % [path, pat])
	_check(hits.is_empty(), "game/travel/** static lint (0 raw RNG / 0 var_to_bytes / 0 forked helpers / 0 player singletons)", "; ".join(hits))


func _cleanup_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for fn: String in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(fn))
	DirAccess.remove_absolute(dir_path)


func _finish(tmp_dir: String) -> void:
	_cleanup_dir(tmp_dir)
	var digest := RealmRng.hash_variant(_digest_records)
	print("M8_INTEGRATED_DIGEST=%s" % digest)
	print("Summary: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			print("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
