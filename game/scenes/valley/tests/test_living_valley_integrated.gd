extends SceneTree
## Step 2 First-Playable Integrated Proof — Living Valley ("The Village Remembers").
## Run headless TWICE and assert bit-identical DETERMINISTIC_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_living_valley_integrated.gd

const _DataRoot = preload("res://core/data_root.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")
const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _ValleyHUD = preload("res://scenes/valley/valley_hud.gd")
const _SkinLib = preload("res://ui/ui_skin.gd")

var _checks: Array[Dictionary] = []
var _digest_parts: PackedStringArray = []
var _passed := 0
var _failed := 0


func _check(gate: String, check_name: String, ok: bool, detail: String = "", digest_token: String = "") -> void:
	_checks.append({"gate": gate, "name": check_name, "ok": ok, "detail": detail})
	_digest_parts.append("%s|%s|%s|%s" % [gate, check_name, "1" if ok else "0", digest_token])
	if ok:
		_passed += 1
		print("[PASS] %s :: %s%s" % [gate, check_name, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s :: %s%s" % [gate, check_name, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "0")      # the realm-travel journey: with the country on, every hamlet is in one world
	_run.call_deferred()


func _run() -> void:
	await _gate_1_topology_streamer_dungeon()
	await _gate_2_premise_proof_4_surfaces()
	await _gate_3_playable_loop_swim_dungeon_moot()
	await _gate_4_single_file_rlmsav_isolation_neg_controls()
	await _gate_5_walkability_scene_ui_and_hygiene()

	var digest := "\n".join(_digest_parts).sha256_text()
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("LIVING_VALLEY_INTEGRATED %s passed=%d failed=%d total=%d" % [
		"ALL_PASS" if _failed == 0 else "FAIL", _passed, _failed, _passed + _failed
	])
	quit(0 if _failed == 0 else 1)


# ================================================================== GATE 1: Native GDExtensions, 2x2 km Topology, Streamer & Flooded Reliquary

func _gate_1_topology_streamer_dungeon() -> void:
	# 1. All 8 canonical native GDExtension classes + seed-free ChronicleView
	var ch: Object = ClassDB.instantiate(&"Chronicle") if ClassDB.class_exists(&"Chronicle") else null
	var view: Object = ch.call(&"view") if ch != null else null
	var vw := VoxelWorld.new() if ClassDB.class_exists(&"VoxelWorld") else null
	var ms := MatterSim.new() if ClassDB.class_exists(&"MatterSim") else null
	var ts := TerrainStreamer.new() if ClassDB.class_exists(&"TerrainStreamer") else null
	var nav := VoxelNav.new() if ClassDB.class_exists(&"VoxelNav") else null
	var vol := VoxelVolume.new() if ClassDB.class_exists(&"VoxelVolume") else null
	var liq := VoxelLiquid.new() if ClassDB.class_exists(&"VoxelLiquid") else null
	var view_seed_free := view != null and not view.has_method(&"get_seed") and not view.has_method(&"world_seed")
	_check("V1", "native_classes_loaded",
		ch != null and view != null and view_seed_free and vw != null and ms != null and ts != null and nav != null and vol != null and liq != null,
		"8 native classes ok, ChronicleView seed_free=%s" % str(view_seed_free),
		"seed_free=%s" % str(view_seed_free))

	# 2. Canonical DataRoot + missing-data negative control
	var ok_data := _DataRoot.missing_error() == ""
	_DataRoot.reset("C:/__nonexistent_valley_data_dir__")
	var neg_err := _DataRoot.missing_error()
	_DataRoot.reset("")
	_check("V1", "canonical_data_root_and_neg_control",
		ok_data and neg_err != "" and _DataRoot.missing_error() == "",
		"neg_caught=%s" % str(neg_err != ""),
		"ok=%s" % str(ok_data and neg_err != ""))

	# 3. 2x2 km ValleyMap: 4 hamlets, 6 biomes, 13/13 M4 structures, connected road graph
	var sess := ValleySession.new()
	var bres := sess.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0]})
	var vm := sess.valley_map
	var biomes := vm.represented_biomes()
	var stypes := vm.represented_structure_types()
	var conn := vm.verify_road_connectivity()
	_check("V1", "valley_2km_hamlets_biomes_structures_roads",
		bool(bres.get("ok", false)) and vm.hamlets.size() == 4 and biomes.size() >= 6 and stypes.size() == 13 and bool(conn["connected"]),
		"hamlets=%d biomes=%d structures=%d/13 roads=%d connected=%s" % [
			vm.hamlets.size(), biomes.size(), stypes.size(), int(conn["road_count"]), str(conn["connected"]),
		],
		"%s|%d|%d|%d" % [vm.map_state_hash(), vm.hamlets.size(), biomes.size(), stypes.size()])

	# 4. TerrainStreamer 2x2 km multi-biome map check via ValleyWorld's canonical DataRoot loader
	var vw_s := VoxelWorld.new()
	var bl_loader := ValleyWorld._StreamBiomeLoader.new(vw_s, _DataRoot.biomes_dir())
	var bl_arr := []
	for bid: String in ValleyWorld.SURFACE_STREAM_BIOMES:
		bl_arr.append(bl_loader.load_biome(bid))
	var ts_s := TerrainStreamer.new()
	ts_s.set_map(1, bl_arr, {height = 512, flora_mult = 0.8})
	var bcounts: PackedInt32Array = ts_s.biome_counts(Vector3i(-16000, 0, -16000), Vector3i(16000, 0, 16000), 1024)
	var nonzero_b := 0
	for cnt: int in bcounts:
		if cnt > 0:
			nonzero_b += 1
	var map_h := int(ts_s.map_hash())
	_check("V1", "terrain_streamer_2km_biomes",
		bl_arr.size() == 5 and nonzero_b >= 3 and map_h != 0,
		"surface_biomes=%d sampled_nonzero=%d hash=%d" % [bl_arr.size(), nonzero_b, map_h],
		"ts=%d|%s" % [map_h, str(bcounts)])
	ts_s.clear()

	# 5. Flooded Reliquary DungeonGrammar + DungeonWalkability + walled-off negative control
	var dz := vm.dungeon_zone()
	var d_seed := int(dz.get("dungeon_seed", 4001))
	var d_plan := DungeonGrammar.generate(d_seed, &"lakeland", &"reliquary", &"low")
	var d_built := DungeonGrammar.build(d_plan, null, Vector3i.ZERO)
	var d_lint := DungeonWalkability.lint(d_built)
	var d_hero_path: Array = d_lint.get("path_to_hero", [])
	_check("V1", "flooded_reliquary_dungeon_walkable",
		bool(d_lint.get("ok", false)) and not d_hero_path.is_empty() and int(d_lint.get("min_headroom", 0)) >= 32
		and not (d_built.get("water_pools", []) as Array).is_empty(),
		"seed=%d reached=%d min_head=%d path=%d pools=%d" % [
			d_seed, int(d_lint.get("reached_cells", 0)), int(d_lint.get("min_headroom", 0)),
			d_hero_path.size(), (d_built.get("water_pools", []) as Array).size(),
		],
		"%s|%d|%d" % [str(d_built.get("hash", "")), int(d_lint.get("reached_cells", 0)), d_hero_path.size()])

	# Negative control: wall off hero room center -> lint MUST fail!
	var d_neg := DungeonGrammar.build(d_plan, null, Vector3i.ZERO)
	var dvol: VoxelVolume = d_neg["volume"]
	var hp: Vector3i = d_neg["hero_room_pos"]
	var rock_id := int((d_neg["pal"] as VoxelPalette).groups[&"drock"][0])
	for dy in range(0, 36):
		for dz_i in range(-10, 11):
			for dx_i in range(-10, 11):
				dvol.set_voxel(hp.x + dx_i, hp.y + dy, hp.z + dz_i, rock_id)
	var neg_lint := DungeonWalkability.lint(d_neg)
	_check("V1", "neg_control_blocked_dungeon_hero_room",
		not bool(neg_lint.get("ok", true)) and not (neg_lint.get("violations", []) as Array).is_empty(),
		"blocked_ok=%s violations=%s" % [str(neg_lint.get("ok", true)), str(neg_lint.get("violations", []))],
		str(neg_lint.get("violations", [])))


# ================================================================== GATE 2: Premise Proof Across All 4 Surfaces + NoticeFeed

func _run_paired_deed(jump_year: int, auto_target: String, deed_kind: String, days := 3) -> Dictionary:
	var s_ctl := ValleySession.new()
	s_ctl.boot({preset = "old_empire", seed = 1, jump_in_year = jump_year, auto_target = auto_target, player_slots = [0], advance_join_day = (deed_kind in ["burn_granary", "none"])})
	var s_plr := ValleySession.new()
	s_plr.boot({preset = "old_empire", seed = 1, jump_in_year = jump_year, auto_target = auto_target, player_slots = [0], advance_join_day = (deed_kind in ["burn_granary", "none"])})

	var w_ctl := ValleyWorld.new()
	root.add_child(w_ctl)
	w_ctl.build_valley(s_ctl, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = false, build_nav = false})
	var w_plr := ValleyWorld.new()
	root.add_child(w_plr)
	w_plr.build_valley(s_plr, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = false, build_nav = false})

	var res_ctl := s_ctl.perform_deed(0, "none", {advance_days = days})
	var res_plr := s_plr.perform_deed(0, deed_kind, {advance_days = days})

	var v_ctl_upd := w_ctl.apply_deed_voxel_update("none")
	var v_plr_upd := w_plr.apply_deed_voxel_update(deed_kind)

	var snap_ctl := s_ctl.capture_four_surfaces(0, s_ctl.active_settlement_id, w_ctl.hamlet_voxel_hash)
	var snap_plr := s_plr.capture_four_surfaces(0, s_plr.active_settlement_id, w_plr.hamlet_voxel_hash)
	var sched_ctl := w_ctl.villager_schedule_hash
	var sched_plr := w_plr.villager_schedule_hash

	w_ctl.queue_free()
	w_plr.queue_free()
	return {
		"deed": deed_kind,
		"res_ctl": res_ctl,
		"res_plr": res_plr,
		"ctl": snap_ctl,
		"plr": snap_plr,
		"v_ctl": v_ctl_upd,
		"v_plr": v_plr_upd,
		"sched_ctl": sched_ctl,
		"sched_plr": sched_plr,
	}


func _gate_2_premise_proof_4_surfaces() -> void:
	# 1. Burn Granary — ALL 4 surfaces + NoticeFeed MUST diverge!
	var burn := _run_paired_deed(2, "", "burn_granary", 3)
	var bc: Dictionary = burn["ctl"]
	var bp: Dictionary = burn["plr"]
	var g_ctl: float = float(bc["surface_1_prices"]["grain_price"])
	var g_plr: float = float(bp["surface_1_prices"]["grain_price"])
	var s1_ok := (g_plr > g_ctl * 2.0) and String(bc["surface_1_prices"]["hash"]) != String(bp["surface_1_prices"]["hash"])
	var s2_ok := String(bc["surface_2_dialogue_book"]["combined_hash"]) != String(bp["surface_2_dialogue_book"]["combined_hash"]) \
		and int(bp["surface_2_dialogue_book"]["worldline_event_count"]) >= 1 \
		and int(bp["surface_2_dialogue_book"]["max_why_depth"]) >= 3 \
		and (bp["surface_2_dialogue_book"]["dev_doc_leaks"] as Array).is_empty() \
		and (bp["surface_2_dialogue_book"]["token_leaks"] as Array).is_empty()
	var s3_ok := String(bc["surface_3_local_map"]["hash"]) != String(bp["surface_3_local_map"]["hash"]) \
		and not bool(bc["surface_3_local_map"]["famine"]) and bool(bp["surface_3_local_map"]["famine"]) \
		and bool(bp["surface_3_local_map"]["burned_granary"])
	var matter_temp := float((burn["v_plr"].get("matter_sim", {}) as Dictionary).get("center_temp", 0.0))
	var s4_ok := String(bc["surface_4_voxels"]["hash"]) != String(bp["surface_4_voxels"]["hash"]) \
		and String(burn["v_ctl"].get("granary_hash", "")) != String(burn["v_plr"].get("granary_hash", "")) \
		and String(burn["sched_ctl"]) != String(burn["sched_plr"]) \
		and matter_temp > 100.0
	var nf_ok := int(bp["notice_feed"]["toast_count"]) >= 1 and String(bc["notice_feed"]["hash"]) != String(bp["notice_feed"]["hash"])
	_check("V2", "premise_proof_burn_granary_4_surfaces_and_notice_feed",
		s1_ok and s2_ok and s3_ok and s4_ok and nf_ok,
		"grain %.2f->%.2f wl=%d why=%d matter=%.0fC toasts=%d" % [
			g_ctl, g_plr, int(bp["surface_2_dialogue_book"]["worldline_event_count"]),
			int(bp["surface_2_dialogue_book"]["max_why_depth"]), matter_temp, int(bp["notice_feed"]["toast_count"]),
		],
		"%s|%s|%s|%s|%s" % [
			String(bp["chronicle_state_hash"]), String(bp["surface_1_prices"]["hash"]),
			String(bp["surface_2_dialogue_book"]["combined_hash"]), String(bp["surface_3_local_map"]["hash"]),
			String(bp["surface_4_voxels"]["hash"]),
		])

	# 2. Deliver Grain (Year 8 organic shortage)
	var deliv := _run_paired_deed(8, "shortage", "deliver_grain", 3)
	var dc: Dictionary = deliv["ctl"]
	var dp: Dictionary = deliv["plr"]
	var dg_ctl := float(dc["surface_1_prices"]["grain_price"])
	var dg_plr := float(dp["surface_1_prices"]["grain_price"])
	var d_ok := (dg_plr < dg_ctl * 0.75) \
		and String(dc["surface_1_prices"]["hash"]) != String(dp["surface_1_prices"]["hash"]) \
		and String(dc["surface_2_dialogue_book"]["combined_hash"]) != String(dp["surface_2_dialogue_book"]["combined_hash"]) \
		and int(dp["surface_2_dialogue_book"]["worldline_event_count"]) >= 1 \
		and (dp["surface_2_dialogue_book"]["dev_doc_leaks"] as Array).is_empty() \
		and String(dc["surface_3_local_map"]["hash"]) != String(dp["surface_3_local_map"]["hash"]) \
		and String(dc["surface_4_voxels"]["hash"]) != String(dp["surface_4_voxels"]["hash"])
	_check("V2", "premise_proof_deliver_grain_4_surfaces",
		d_ok,
		"setl=%s grain %.2f->%.2f wl=%d" % [String(dp["settlement_name"]), dg_ctl, dg_plr, int(dp["surface_2_dialogue_book"]["worldline_event_count"])],
		"%s|%s" % [String(dp["chronicle_state_hash"]), String(dp["surface_4_voxels"]["hash"])])

	# 3. Kill Bandit Captain (Year 8 organic threat)
	var kill := _run_paired_deed(8, "threat", "kill_bandit_captain", 3)
	var kc: Dictionary = kill["ctl"]
	var kp: Dictionary = kill["plr"]
	var k_ok := String(kc["chronicle_state_hash"]) != String(kp["chronicle_state_hash"]) \
		and String(kc["surface_2_dialogue_book"]["combined_hash"]) != String(kp["surface_2_dialogue_book"]["combined_hash"]) \
		and int(kp["surface_2_dialogue_book"]["worldline_event_count"]) >= 1 \
		and int(kp["surface_2_dialogue_book"]["max_why_depth"]) >= 3 \
		and String(kc["surface_3_local_map"]["hash"]) != String(kp["surface_3_local_map"]["hash"]) \
		and String(kc["surface_4_voxels"]["hash"]) != String(kp["surface_4_voxels"]["hash"]) \
		and (kp["surface_2_dialogue_book"]["dev_doc_leaks"] as Array).is_empty()
	_check("V2", "premise_proof_kill_bandit_captain",
		k_ok,
		"setl=%s wl=%d why=%d" % [String(kp["settlement_name"]), int(kp["surface_2_dialogue_book"]["worldline_event_count"]), int(kp["surface_2_dialogue_book"]["max_why_depth"])],
		"%s|%s" % [String(kp["chronicle_state_hash"]), String(kp["surface_4_voxels"]["hash"])])

	# 4. Raid Caravan via canonical WorldlineView
	var wl_raid := _WorldlineView.run_scenario({
		preset = "old_empire", seed = 1, jump_in_year = 2, deed = "raid_caravan", forward_days = 5, player_slot = 0,
	})
	_check("V2", "premise_proof_raid_caravan_worldline",
		bool(wl_raid.get("ok", false)) and bool(wl_raid.get("diverged", false))
		and (wl_raid.get("worldline_events", []) as Array).size() >= 1
		and not (wl_raid.get("caravan_diffs", []) as Array).is_empty(),
		"wl_events=%d caravan_diffs=%d" % [(wl_raid.get("worldline_events", []) as Array).size(), (wl_raid.get("caravan_diffs", []) as Array).size()],
		str((wl_raid.get("worldline_events", []) as Array).size()))

	# 5. Negative Control: Control vs Control (deed=none) -> ZERO divergence across all 4 surfaces + NoticeFeed
	var neg := _run_paired_deed(2, "", "none", 3)
	var nc: Dictionary = neg["ctl"]
	var np: Dictionary = neg["plr"]
	var zero_diff := String(nc["chronicle_state_hash"]) == String(np["chronicle_state_hash"]) \
		and String(nc["surface_1_prices"]["hash"]) == String(np["surface_1_prices"]["hash"]) \
		and String(nc["surface_2_dialogue_book"]["combined_hash"]) == String(np["surface_2_dialogue_book"]["combined_hash"]) \
		and String(nc["surface_3_local_map"]["hash"]) == String(np["surface_3_local_map"]["hash"]) \
		and String(nc["surface_4_voxels"]["hash"]) == String(np["surface_4_voxels"]["hash"]) \
		and String(nc["notice_feed"]["hash"]) == String(np["notice_feed"]["hash"]) \
		and int(np["surface_2_dialogue_book"]["worldline_event_count"]) == 0
	_check("V2", "neg_control_none_zero_divergence_all_surfaces",
		zero_diff,
		"hash_eq=%s wl=%d" % [str(zero_diff), int(np["surface_2_dialogue_book"]["worldline_event_count"])],
		String(np["chronicle_state_hash"]))
	await process_frame


# ================================================================== GATE 3: Full Playable Loop, Canonical CommandOps, Cove Swim, Dungeon Walk & Pool, Organic MOOT

func _gate_3_playable_loop_swim_dungeon_moot() -> void:
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0, 1], starting_coin = 180})
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(sess, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = true})
	await physics_frame

	# 1. Canonical CommandOps gameplay loop: rent_room -> rest (Rule 8 consensus) -> buy -> sell -> day_labour -> issue_fine -> pay -> accept_quest!
	var h0 := sess.surfaces.world_hour
	sess.surfaces.set_hp(0, 60)
	var e1 := sess.surfaces.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 2})
	var e2 := sess.surfaces.submit(0, &"rest", {kind = &"sleep", hours = 8})
	sess.surfaces.flush()
	var held_hour := sess.surfaces.world_hour
	var e3 := sess.surfaces.submit(1, &"agree_compression", {agree = true})
	sess.surfaces.flush()
	var agreed_hour := sess.surfaces.world_hour

	var coin_before_work := int(sess.surfaces.player_state(0).coin)
	var e4 := sess.surfaces.submit(0, &"day_labour", {workplace = &"smithy"})
	var e5 := sess.surfaces.submit(0, &"issue_fine", {jurisdiction = &"draidor", amount = 15, reason = &"brawl"})
	sess.surfaces.flush()
	var fines_0: Array = sess.surfaces.player_state(0).fines
	var fid := int((fines_0[0] as Dictionary).id) if not fines_0.is_empty() else 1
	var e6 := sess.surfaces.submit(0, &"pay", {kind = &"fine", fine_id = fid})
	var e7 := sess.surfaces.submit(0, &"buy", {source = &"market", good = &"grain", qty = 3})
	var e8 := sess.surfaces.submit(0, &"sell", {source = &"market", good = &"grain", qty = 1})
	sess.surfaces.flush()
	var p0 := sess.surfaces.player_state(0)
	var ops_ok := (e1 + e2 + e3 + e4 + e5 + e6 + e7 + e8) == "" \
		and held_hour == h0 and agreed_hour == h0 + 8 and int(p0.hp) == 100 \
		and int(p0.shifts_worked) == 1 and int(p0.inventory[&"grain"]) == 2 \
		and int(p0.coin) != coin_before_work and not bool(p0.wanted)
	_check("V3", "canonical_ops_rent_rest_rule8_labour_pay_buy_sell",
		ops_ok,
		"rule8(%d->%d->%d) hp=%d shifts=%d grain=%d coin=%d" % [h0, held_hour, agreed_hour, int(p0.hp), int(p0.shifts_worked), int(p0.inventory[&"grain"]), int(p0.coin)],
		str(sess.surfaces.slot_hash(0)))

	# 2. Accept quest via canonical CommandBus (&"accept_quest") — slot 0 accepts, slot 1 stays untouched!
	var active_qs := sess.quest_director.get_quests_by_state("active")
	if active_qs.is_empty():
		sess.chronicle.call(&"advance_days", 10)
		sess.sync_all()
		active_qs = sess.quest_director.get_quests_by_state("active")
	var slot1_qhash_before := sess.quest_log.slot_hash(1)
	var aq_res := {"ok": false}
	var accepted_qid := ""
	if not active_qs.is_empty():
		accepted_qid = String(active_qs[0]["quest_id"])
		aq_res = sess.accept_quest_via_bus(0, accepted_qid)
	var slot1_qhash_after := sess.quest_log.slot_hash(1)
	_check("V3", "accept_quest_via_canonical_command_bus",
		bool(aq_res.get("ok", false)) and not sess.quest_log.get_entry(0, accepted_qid).is_empty()
		and sess.quest_log.get_entry(1, accepted_qid).is_empty() and slot1_qhash_before == slot1_qhash_after,
		"quest=%s slot0_accepted=%s slot1_isolated=%s" % [accepted_qid, str(bool(aq_res.get("ok", false))), str(slot1_qhash_before == slot1_qhash_after)],
		sess.quest_log.slot_hash(0))

	# 3. Live Flooded Reliquary Dungeon Walk (RigActor along DungeonWalkability path, 0 falls!) + Reliquary Pool Water/Wetness!
	var mat := StandardMaterial3D.new()
	var d_actor := RigWorld.spawn_actor(vw, vw.dungeon_entrance_world(), 0.0, mat, mat, RigParts.villager(), &"", 2101)
	d_actor.slot = 0
	vw.add_player_body(d_actor)
	var d_path_raw: Array = vw.dungeon_walk_report.get("path_to_hero", [])
	var d_waypoints: Array[Vector3] = []
	for pv_v in d_path_raw:
		var pv: Vector3i = pv_v
		d_waypoints.append(vw.dungeon_world_pos(Vector3(float(pv.x) + 0.5, float(pv.y) + 0.2, float(pv.z) + 0.5)))
	var d_falls := 0
	var d_wp := 0
	for _f in 2400:
		var pos := d_actor.global_position
		if vw.out_of_world(pos) != "" or pos.y < 0.0:
			d_falls += 1
		if d_wp < d_waypoints.size():
			var tgt := d_waypoints[d_wp]
			var to := Vector2(tgt.x - pos.x, tgt.z - pos.z)
			if to.length() < 0.55:
				d_wp += 1
			else:
				var dir := to.normalized()
				d_actor.command(&"move", {dir = Vector3(dir.x, 0.0, dir.y), speed = 4.2, sprint = false, yaw = atan2(dir.x, dir.y)})
		else:
			d_actor.command(&"move", {dir = Vector3.ZERO, speed = 0.0, sprint = false, yaw = d_actor.face_yaw})
			break
		await physics_frame
	# Always clear move intent before teleporting into the Flooded Reliquary VoxelLiquid pool!
	d_actor.command(&"move", {dir = Vector3.ZERO, speed = 0.0, sprint = false, yaw = d_actor.face_yaw})
	var d_pool_w := vw.dungeon_reliquary_water_world()
	vw.teleport_player(d_actor, d_pool_w)
	for _i in 20:
		await physics_frame
	var d_water_st := sess.swim.state_of(0)
	sess.needs.warm_and_dry(0)
	for _k in 8:
		sess.needs.tick_from_swim(0, 0.5, sess.swim, {ambient_temp_c = 7.0})
	var d_needs_st := sess.needs.state_of(0)
	_check("V3", "flooded_reliquary_rig_walk_0_falls_and_pool_wetness",
		d_falls == 0 and d_wp == d_waypoints.size() and bool(d_water_st.get("in_water", false))
		and float(d_water_st.get("submersion", 0.0)) > 0.05 and float(d_needs_st.get("wetness", 0.0)) > 20.0,
		"dungeon_wps=%d/%d falls=%d in_pool=%s sub=%.2f wet=%.0f%%" % [
			d_wp, d_waypoints.size(), d_falls, str(d_water_st.get("in_water", false)),
			float(d_water_st.get("submersion", 0.0)), float(d_needs_st.get("wetness", 0.0)),
		],
		"dwp=%d|falls=%d|inw=%s" % [d_wp, d_falls, str(d_water_st.get("in_water", false))])

	# 4. Valley Swimming Cove buoyancy, dive/breath drain, surface recovery + swim.enabled=false negative control
	var water_c := vw.cove_water_world() + Vector3(0.0, -2.0 * ValleyWorld.S, 0.0)
	vw.teleport_player(d_actor, water_c)
	for _i in 60:
		await physics_frame
	var st_float := sess.swim.state_of(0)
	var y_float := d_actor.global_position.y
	d_actor.command(&"swim", {vertical = -1.0})
	for _i in 90:
		await physics_frame
	var st_dive := sess.swim.state_of(0)
	d_actor.command(&"swim", {vertical = 1.0})
	for _i in 90:
		await physics_frame
	var st_surf := sess.swim.state_of(0)

	# Negative control: swim.enabled = false sinks to lakebed!
	var sinker := RigWorld.spawn_actor(vw, water_c + Vector3(1.5, 0.0, 0.0), 0.0, mat, mat, RigParts.villager(), &"", 2102)
	sinker.slot = 3
	sess.swim.ensure_slot(3)
	sess.swim.enabled = false
	sinker.swim_controller = sess.swim
	for _i in 75:
		await physics_frame
	var st_sink := sess.swim.state_of(3)
	sess.swim.enabled = true
	_check("V3", "cove_swimming_buoyancy_breath_and_neg_control",
		bool(st_float.swimming) and float(st_dive.breath) < 92.0 and float(st_surf.breath) > float(st_dive.breath)
		and not bool(st_sink.swimming) and sinker.global_position.y < y_float - 0.15,
		"float_y=%.2f dive_breath=%.1f surf_breath=%.1f neg_sink_y=%.2f" % [
			y_float, float(st_dive.breath), float(st_surf.breath), sinker.global_position.y,
		],
		"sw=%s|sink=%s" % [str(st_float.swimming), str(st_sink.swimming)])

	# 5. NeedsSim wet_cold chill + shiver bark + campfire warming + MODE_OFF negative control
	sess.needs.warm_and_dry(0)
	for _k in 20:
		sess.needs.tick_slot(0, 0.5, {in_water = true, submersion = 1.0, ambient_temp_c = 6.0})
	var n_chilled := sess.needs.state_of(0)
	for _k in 20:
		sess.needs.tick_slot(0, 0.5, {in_water = false, near_hearth = true, hearth_strength = 1.8, ambient_temp_c = 18.0})
	var n_warmed := sess.needs.state_of(0)
	var neg_needs := NeedsSim.new(NeedsSim.MODE_OFF)
	for _k in 15:
		neg_needs.tick_slot(0, 0.5, {in_water = true, submersion = 1.0, ambient_temp_c = 2.0})
	var n_off := neg_needs.state_of(0)
	_check("V3", "needs_wet_cold_hearth_and_off_neg_control",
		float(n_chilled.wetness) > 90.0 and float(n_chilled.cold) > 50.0 and float(n_chilled.stamina_regen_mult) < 0.80 and int(n_chilled.shiver_count) >= 1
		and float(n_warmed.wetness) < 1.0 and float(n_warmed.cold) < 1.0 and absf(float(n_warmed.stamina_regen_mult) - 1.0) < 0.01
		and float(n_off.wetness) == 0.0 and float(n_off.cold) == 0.0,
		"chill(wet=%.0f cold=%.0f barks=%d) -> warm(cold=%.0f) | off(cold=%.0f)" % [
			float(n_chilled.wetness), float(n_chilled.cold), int(n_chilled.shiver_count),
			float(n_warmed.cold), float(n_off.cold),
		],
		sess.needs.slot_digest(0))

	# 6. Physical Caravan Escort deed
	var escort_res := sess.perform_deed(0, "escort_caravan", {advance_days = 2})
	_check("V3", "physical_caravan_escort",
		bool(escort_res.get("ok", false)) and bool(escort_res.get("diverged", false)),
		"caravans=%d diverged=%s" % [sess.valley_map.active_road_caravans(8).size(), str(escort_res.get("diverged", false))],
		String(escort_res.get("state_hash_after", "")))

	# 7. Organic MOOT quest transition (Year 8 old_empire, zero deeds, slot 1 isolated)
	var s_moot := ValleySession.new()
	s_moot.boot({preset = "old_empire", seed = 1, jump_in_year = 8, player_slots = [0, 1], advance_join_day = false})
	var slot1_before := s_moot.quest_log.slot_hash(1)
	var accepted_n := 0
	for q: Dictionary in s_moot.quest_director.get_quests_by_state("active"):
		if s_moot.quest_log.accept_quest(0, q, int(s_moot.chronicle.call(&"get_tick"))):
			accepted_n += 1
	var moot_entries: Array[Dictionary] = []
	for _d in range(1, 36):
		s_moot.chronicle.call(&"advance_days", 1)
		s_moot.sync_all()
		for q: Dictionary in s_moot.quest_director.get_quests_by_state("active"):
			if s_moot.quest_log.accept_quest(0, q, int(s_moot.chronicle.call(&"get_tick"))):
				accepted_n += 1
		moot_entries = s_moot.quest_log.get_entries(0, "moot")
		if not moot_entries.is_empty():
			break
	var slot1_after := s_moot.quest_log.slot_hash(1)
	_check("V3", "organic_moot_transition_and_slot1_isolated",
		not moot_entries.is_empty() and slot1_before == slot1_after
		and String((moot_entries[0] as Dictionary).get("moot_cause", "")).length() > 5,
		"accepted=%d organic_moot=%d slot1_eq=%s" % [accepted_n, moot_entries.size(), str(slot1_before == slot1_after)],
		s_moot.quest_log.all_slots_hash())

	vw.queue_free()
	await process_frame


# ================================================================== GATE 4: Single-File Format-3 .rlmsav Save/Load, 2-Player Isolation & Corrupt-Save Neg Controls

func _session_fingerprint(s: ValleySession) -> String:
	if s.chronicle == null or not s.game_session.is_chronicle_ready():
		return "UNBOOTED"
	var st_keys := s.structure_states.keys()
	st_keys.sort()
	var st_parts: PackedStringArray = []
	for k in st_keys:
		st_parts.append("%d=%s" % [int(k), RealmRng.canonical_json(s.structure_states[k])])
	var nf0 := RealmRng.hash_variant(s.notice_feed.to_dict(0)) if s.notice_feed.has_slot(0) else ""
	return "%s|%s|%s|%s|%s|%s|%s|%s|%d|%d" % [
		String(s.chronicle.call(&"state_hash")),
		s.quest_log.all_slots_hash(),
		str(s.surfaces.state_hash()),
		s.swim.state_digest(),
		s.needs.state_digest(),
		nf0,
		",".join(st_parts),
		s.valley_map.map_state_hash(),
		s.active_settlement_id,
		s.deed_history.size(),
	]


## Rewrites a Format-3 .rlmsav file by mutating one chunk's decoded section JSON and rebuilding a valid CRC envelope!
func _repack_corrupt_section(sav_path: String, target_tag: String, section_key: int, sub_name: String, mut: Callable) -> bool:
	var raw := FileAccess.get_file_as_bytes(sav_path)
	var dec := SaveGame.read_envelope(raw)
	if not bool(dec.get("ok", false)):
		return false
	var env: Dictionary = dec["envelope"]
	var hdr: Dictionary = env["header"]
	var new_chunks: Array = []
	var mutated := false
	for ch_v in env["chunks"]:
		var ch: Dictionary = ch_v
		var tag := String(ch["tag"])
		if tag == "END_":
			continue
		if tag == target_tag:
			var dsecs: Dictionary = (ch.get("decoded_sections", {}) as Dictionary).duplicate(true)
			var sk := str(section_key)
			if not dsecs.has(sk):
				return false
			var sec_obj: Dictionary = (dsecs[sk] as Dictionary).duplicate(true)
			mut.call(sec_obj, sub_name)
			dsecs[sk] = sec_obj
			var rebuilt_secs: Array = []
			for k in dsecs.keys():
				rebuilt_secs.append(SaveGame.slot_section(String(k).to_int(), dsecs[k]))
			new_chunks.append(SaveGame.make_sectioned_chunk(tag, rebuilt_secs))
			mutated = true
		else:
			new_chunks.append(SaveGame.make_chunk(tag, ch["payload"], int(ch["version"]), int(ch["flags"])))
	if not mutated:
		return false
	var built := SaveGame.build_envelope(hdr, new_chunks)
	if not bool(built.get("ok", false)):
		return false
	var fa := FileAccess.open(sav_path, FileAccess.WRITE)
	if fa == null:
		return false
	fa.store_buffer(built["bytes"])
	fa.close()
	return true


func _gate_4_single_file_rlmsav_isolation_neg_controls() -> void:
	var s_orig := ValleySession.new()
	s_orig.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0, 1], starting_coin = 200})

	var s1_surf_before := s_orig.surfaces.slot_hash(1)
	var s1_qlog_before := s_orig.quest_log.slot_hash(1)
	var s1_swim_before := s_orig.swim.slot_digest(1)
	var s1_needs_before := s_orig.needs.slot_digest(1)
	var s1_nf_before := RealmRng.hash_variant(s_orig.notice_feed.to_dict(1))

	# Full playable loop on Slot 0: rent + rest (single-slot wait -> slot 1 doesn't vote so stays pending or test solo-safe actions),
	# buy grain, day labour, accept quest via CommandBus, swim/wet_cold, burn granary deed, rebuild voxels!
	s_orig.surfaces.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	s_orig.surfaces.submit(0, &"day_labour", {workplace = &"sawmill"})
	s_orig.surfaces.submit(0, &"buy", {source = &"market", good = &"grain", qty = 2})
	s_orig.surfaces.submit(0, &"discover_tile", {tile = Vector2i(2, -1), kind = &"granary_ruin"})
	s_orig.surfaces.flush()
	s_orig.needs.tick_slot(0, 2.0, {in_water = true, submersion = 0.85, ambient_temp_c = 8.0})
	s_orig.swim.ensure_slot(0, 5.0)
	s_orig.perform_deed(0, "burn_granary", {advance_days = 3})
	for q: Dictionary in s_orig.quest_director.get_quests_by_state("active").slice(0, 2):
		s_orig.accept_quest_via_bus(0, String(q["quest_id"]))

	var w_orig := ValleyWorld.new()
	root.add_child(w_orig)
	w_orig.build_valley(s_orig, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = false, build_nav = false})
	var snap_orig := s_orig.capture_four_surfaces(0, s_orig.active_settlement_id, w_orig.hamlet_voxel_hash)

	# 1. Verify Slot 1 is 100% isolated across ALL 5 per-slot subsystems!
	var s1_isolated := s_orig.surfaces.slot_hash(1) == s1_surf_before \
		and s_orig.quest_log.slot_hash(1) == s1_qlog_before \
		and s_orig.swim.slot_digest(1) == s1_swim_before \
		and s_orig.needs.slot_digest(1) == s1_needs_before \
		and RealmRng.hash_variant(s_orig.notice_feed.to_dict(1)) == s1_nf_before \
		and s_orig.surfaces.slot_hash(0) != s1_surf_before
	_check("V4", "two_player_slot1_full_isolation",
		s1_isolated,
		"surf=%s qlog=%s swim=%s needs=%s notice=%s" % [
			str(s_orig.surfaces.slot_hash(1) == s1_surf_before),
			str(s_orig.quest_log.slot_hash(1) == s1_qlog_before),
			str(s_orig.swim.slot_digest(1) == s1_swim_before),
			str(s_orig.needs.slot_digest(1) == s1_needs_before),
			str(RealmRng.hash_variant(s_orig.notice_feed.to_dict(1)) == s1_nf_before),
		],
		"%s|%s" % [str(s_orig.surfaces.slot_hash(0)), str(s1_surf_before)])

	# 2. Save to SINGLE Format-3 .rlmsav file (ZERO .meta.json sidecar!)
	var tmp_sav := OS.get_temp_dir().path_join("realm_step2c_v4_%d.rlmsav" % OS.get_process_id())
	var tmp_meta := tmp_sav.trim_suffix(".rlmsav") + ".meta.json"
	if FileAccess.file_exists(tmp_sav):
		DirAccess.remove_absolute(tmp_sav)
	if FileAccess.file_exists(tmp_sav + ".bak"):
		DirAccess.remove_absolute(tmp_sav + ".bak")
	var sv := s_orig.save_valley(tmp_sav, s_orig.last_voxel_state_summary, {keep_backup = false})
	var val_sv := SaveGame.validate_file(tmp_sav)
	var raw_sv_bytes := FileAccess.get_file_as_bytes(tmp_sav)
	var has_end_trailer := raw_sv_bytes.size() >= 32 and raw_sv_bytes.slice(raw_sv_bytes.size() - 32, raw_sv_bytes.size() - 28) == PackedByteArray([0x45, 0x4E, 0x44, 0x5F])
	var chunks: Array = sv.get("chunks", [])
	var single_file_ok := bool(sv.get("ok", false)) and bool(val_sv.get("ok", false)) \
		and int(sv.get("format_version", 0)) == SaveGame.FORMAT_VERSION \
		and FileAccess.file_exists(tmp_sav) and not FileAccess.file_exists(tmp_meta) \
		and has_end_trailer \
		and chunks.has("KNOB") and chunks.has("PERS") and chunks.has("SETL") and chunks.has("SITU") and chunks.has("PSLT") \
		and chunks.has("PLYR") and chunks.has("QDIR") and chunks.has("TRVL") and chunks.has("ECON")
	_check("V4", "single_file_format3_rlmsav_envelope",
		single_file_ok,
		"fmt=v%d chunks=%d no_sidecar=%s" % [int(sv.get("format_version", 0)), chunks.size(), str(not FileAccess.file_exists(tmp_meta))],
		"%d|%s" % [int(sv.get("format_version", 0)), ",".join(PackedStringArray(chunks))])

	# 3. Reload into brand-new ValleySession & rebuild ValleyWorld -> assert ALL consequences persist bit-identically!
	var s_re := ValleySession.new()
	var ld := s_re.load_valley(tmp_sav)
	var w_re := ValleyWorld.new()
	root.add_child(w_re)
	w_re.build_valley(s_re, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = false, build_nav = false})
	var snap_re := s_re.capture_four_surfaces(0, s_re.active_settlement_id, w_re.hamlet_voxel_hash)

	var roundtrip_ok := bool(ld.get("ok", false)) \
		and String(s_re.chronicle.call(&"state_hash")) == String(s_orig.chronicle.call(&"state_hash")) \
		and String(snap_re["surface_1_prices"]["hash"]) == String(snap_orig["surface_1_prices"]["hash"]) \
		and String(snap_re["surface_2_dialogue_book"]["combined_hash"]) == String(snap_orig["surface_2_dialogue_book"]["combined_hash"]) \
		and String(snap_re["surface_3_local_map"]["hash"]) == String(snap_orig["surface_3_local_map"]["hash"]) \
		and String(snap_re["surface_4_voxels"]["hash"]) == String(snap_orig["surface_4_voxels"]["hash"]) \
		and w_re.granary_voxel_hash == w_orig.granary_voxel_hash \
		and s_re.surfaces.state_hash() == s_orig.surfaces.state_hash() \
		and s_re.surfaces.slot_hash(0) == s_orig.surfaces.slot_hash(0) \
		and s_re.surfaces.slot_hash(1) == s_orig.surfaces.slot_hash(1) \
		and s_re.quest_log.all_slots_hash() == s_orig.quest_log.all_slots_hash() \
		and s_re.swim.state_digest() == s_orig.swim.state_digest() \
		and s_re.needs.state_digest() == s_orig.needs.state_digest() \
		and RealmRng.hash_variant(s_re.notice_feed.to_dict(0)) == RealmRng.hash_variant(s_orig.notice_feed.to_dict(0)) \
		and RealmRng.hash_variant(s_re.notice_feed.to_dict(1)) == RealmRng.hash_variant(s_orig.notice_feed.to_dict(1)) \
		and bool(s_re.get_structure_state().get("granary_burned", false)) \
		and int(snap_re["notice_feed"]["toast_count"]) >= 1
	_check("V4", "reload_bit_identical_prices_dialogue_book_map_voxels_notices_both_slots",
		roundtrip_ok,
		"chron=%s prices=%s book=%s map=%s vox=%s surf=%s qlog=%s swim=%s needs=%s nf=%s" % [
			str(String(s_re.chronicle.call(&"state_hash")) == String(s_orig.chronicle.call(&"state_hash"))),
			str(String(snap_re["surface_1_prices"]["hash"]) == String(snap_orig["surface_1_prices"]["hash"])),
			str(String(snap_re["surface_2_dialogue_book"]["combined_hash"]) == String(snap_orig["surface_2_dialogue_book"]["combined_hash"])),
			str(String(snap_re["surface_3_local_map"]["hash"]) == String(snap_orig["surface_3_local_map"]["hash"])),
			str(w_re.granary_voxel_hash == w_orig.granary_voxel_hash),
			str(s_re.surfaces.state_hash() == s_orig.surfaces.state_hash()),
			str(s_re.quest_log.all_slots_hash() == s_orig.quest_log.all_slots_hash()),
			str(s_re.swim.state_digest() == s_orig.swim.state_digest()),
			str(s_re.needs.state_digest() == s_orig.needs.state_digest()),
			str(RealmRng.hash_variant(s_re.notice_feed.to_dict(0)) == RealmRng.hash_variant(s_orig.notice_feed.to_dict(0))),
		],
		_session_fingerprint(s_re))
	w_orig.queue_free()
	w_re.queue_free()

	# 4. Negative Control A: Corrupt CRC & Truncated .rlmsav rejected with ZERO live session mutation!
	var live_target := ValleySession.new()
	live_target.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0]})
	live_target.chronicle.call(&"advance_days", 2)
	live_target.sync_all()
	var fp_before := _session_fingerprint(live_target)

	var corrupt_p := OS.get_temp_dir().path_join("realm_step2c_corrupt_%d.rlmsav" % OS.get_process_id())
	var raw_good := FileAccess.get_file_as_bytes(tmp_sav)
	var bad_crc := raw_good.duplicate()
	bad_crc[bad_crc.size() - 24] = bad_crc[bad_crc.size() - 24] ^ 0x5A
	var fc := FileAccess.open(corrupt_p, FileAccess.WRITE)
	fc.store_buffer(bad_crc)
	fc.close()
	var r_crc := live_target.load_valley(corrupt_p)
	var fp_after_crc := _session_fingerprint(live_target)

	var trunc_bytes := raw_good.slice(0, raw_good.size() / 2)
	var ft := FileAccess.open(corrupt_p, FileAccess.WRITE)
	ft.store_buffer(trunc_bytes)
	ft.close()
	var r_trunc := live_target.load_valley(corrupt_p)
	var fp_after_trunc := _session_fingerprint(live_target)
	DirAccess.remove_absolute(corrupt_p)
	_check("V4", "neg_control_corrupt_crc_and_truncated_rlmsav_no_mutation",
		not bool(r_crc.get("ok", true)) and not bool(r_trunc.get("ok", true))
		and fp_after_crc == fp_before and fp_after_trunc == fp_before,
		"crc_rej=%s trunc_rej=%s live_unchanged=%s" % [
			str(not bool(r_crc.get("ok", true))), str(not bool(r_trunc.get("ok", true))),
			str(fp_after_crc == fp_before and fp_after_trunc == fp_before),
		],
		fp_before)

	# 5. Negative Control B: Re-checksummed valid-CRC Format-3 .rlmsav with malformed TRVL / ECON / QDIR / PLYR rejected atomically!
	var sid_s := str(s_orig.active_settlement_id)
	var bad_cases: Array[Dictionary] = [
		{name = "trvl_struct_not_dict", tag = "TRVL", sec = SaveGame.SHARED_SECTION, sub = "valley_state",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["structure_states"][sid_s] = 5},
		{name = "trvl_map_bad_hamlets", tag = "TRVL", sec = SaveGame.SHARED_SECTION, sub = "valley_state",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["valley_map"] = {"hamlets": [7]}},
		{name = "trvl_slot_bad_sid", tag = "TRVL", sec = 0, sub = "valley_state",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["settlement_id"] = "nope"},
		{name = "econ_bad_needs_mode", tag = "ECON", sec = SaveGame.SHARED_SECTION, sub = "valley_surfaces",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["needs_mode"] = "bogus"},
		{name = "econ_slot_bad_coin", tag = "ECON", sec = 0, sub = "valley_surfaces",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["coin"] = "nan_coins"},
		{name = "qdir_bad_format", tag = "QDIR", sec = SaveGame.SHARED_SECTION, sub = "quest_director",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["format"] = "nope"},
		{name = "plyr_bad_needs_ver", tag = "PLYR", sec = 0, sub = "needs",
			fn = func(obj: Dictionary, sn: String) -> void: obj[sn]["schema_version"] = 999},
	]
	var mut_p := OS.get_temp_dir().path_join("realm_step2c_mut_%d.rlmsav" % OS.get_process_id())
	var rejected_n := 0
	var unchanged_n := 0
	for bc: Dictionary in bad_cases:
		var fm := FileAccess.open(mut_p, FileAccess.WRITE)
		fm.store_buffer(raw_good)
		fm.close()
		if _repack_corrupt_section(mut_p, String(bc["tag"]), int(bc["sec"]), String(bc["sub"]), bc["fn"]):
			var r_bad := live_target.load_valley(mut_p)
			if not bool(r_bad.get("ok", true)):
				rejected_n += 1
			if _session_fingerprint(live_target) == fp_before:
				unchanged_n += 1
	if FileAccess.file_exists(mut_p):
		DirAccess.remove_absolute(mut_p)
	_check("V4", "neg_control_rechecksummed_malformed_chunks_atomic_rollback",
		rejected_n == bad_cases.size() and unchanged_n == bad_cases.size(),
		"cases=%d rejected=%d live_unchanged=%d" % [bad_cases.size(), rejected_n, unchanged_n],
		"%d/%d" % [rejected_n, unchanged_n])

	# 6. Unicode non-ASCII save path roundtrip + missing file into unbooted session + rejected deed atomicity
	var uni_dir := OS.get_temp_dir().path_join("realm_step2c_\u00fc\u2014_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(uni_dir)
	var uni_sav := uni_dir.path_join("quick.rlmsav")
	var sv_u := s_orig.save_valley(uni_sav, {}, {keep_backup = false})
	var s_u := ValleySession.new()
	var ld_u := s_u.load_valley(uni_sav)
	var uni_ok := bool(sv_u.get("ok", false)) and bool(ld_u.get("ok", false)) \
		and String(s_u.chronicle.call(&"state_hash")) == String(s_orig.chronicle.call(&"state_hash"))
	DirAccess.remove_absolute(uni_sav)
	DirAccess.remove_absolute(uni_dir)

	var unbooted := ValleySession.new()
	var r_miss := unbooted.load_valley(OS.get_temp_dir().path_join("nonexistent_step2c_%d.rlmsav" % OS.get_process_id()))

	var d_at := ValleySession.new()
	d_at.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0]})
	var h_at := String(d_at.chronicle.call(&"state_hash"))
	var fr1 := d_at.perform_deed(0, "bogus_deed", {})
	var fr2 := d_at.perform_deed(0, "raid_caravan", {caravan_id = 999999})
	var deed_atomic := not bool(fr1.get("ok", true)) and not bool(fr2.get("ok", true)) \
		and d_at.structure_states.is_empty() and d_at.deed_history.is_empty() and String(d_at.chronicle.call(&"state_hash")) == h_at
	_check("V4", "unicode_path_missing_file_and_deed_atomicity",
		uni_ok and not bool(r_miss.get("ok", true)) and not unbooted.game_session.is_chronicle_ready() and deed_atomic,
		"unicode_ok=%s missing_rej=%s deed_atomic=%s" % [str(uni_ok), str(not bool(r_miss.get("ok", true))), str(deed_atomic)],
		"uni=%s|at=%s" % [str(uni_ok), str(deed_atomic)])

	DirAccess.remove_absolute(tmp_sav)
	await process_frame


# ================================================================== GATE 5: Live Walkability, Scene Smoke, UiSkin/NoticeToastBar & Static Hygiene

func _run_walk_tour(legacy_no_col: bool) -> Dictionary:
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0]})
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(sess, 0, {
		region = false, build_visuals = false, enable_streamer = false,
		legacy_no_collision = legacy_no_col, build_dungeon = false,
	})
	var sp: Vector3i = vw.anchors.spawn_road
	var mat := StandardMaterial3D.new()
	var actor := RigWorld.spawn_actor(vw, vw.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y) + 0.35, float(sp.z) + 0.5)), PI, mat, mat, RigParts.villager(), &"", 3001)
	actor.slot = 0
	vw.add_player_body(actor)

	var waypoints: Array[Vector3] = [
		vw.world_pos(Vector3(vw.anchors.green_centre)),
		vw.world_pos(Vector3(vw.anchors.market_board)),
		vw.world_pos(Vector3(vw.anchors.tavern_door)),
		vw.world_pos(Vector3(vw.anchors.granary_yard)),
		vw.world_pos(Vector3(484.0, float(ValleyWorld.GROUND_Y + 1), 384.0)),
		vw.world_pos(Vector3(484.0, float(ValleyWorld.GROUND_Y + 1), 664.0)),
		vw.world_pos(Vector3(vw.anchors.dungeon_portal)),
	]
	# The walker goes in straight lines. The market fountain now stands on the
	# straight line from the green to the notice board, so the walk steps round
	# its east side by two via-points. Via-points are not waypoints and do not
	# count toward visited or total.
	var green_w: Vector3 = waypoints[0]
	var board_w: Vector3 = waypoints[1]
	var route: Array[Dictionary] = []
	for i in waypoints.size():
		if i == 1:
			route.append({p = Vector3(board_w.x + 3.0, green_w.y, green_w.z), reach = 1.35, counts = false})
			route.append({p = Vector3(board_w.x + 3.0, board_w.y, board_w.z), reach = 1.35, counts = false})
		# The portal's stone frame is solid, so its anchor can only be walked to
		# about 1.5 m. 2.0 m is still well inside the 6 m portal use range.
		route.append({p = waypoints[i], reach = 2.0 if i == waypoints.size() - 1 else 1.35, counts = true})
	var space := vw.get_world_3d().direct_space_state
	var falls := 0
	var missing_rays := 0
	var wp_i := 0
	var route_i := 0
	var max_frames := 300 if legacy_no_col else 3000   # 2400 before the fountain detour added about 6 m of walking

	for _f in max_frames:
		var pos := actor.global_position
		if vw.out_of_world(pos) != "" or pos.y < vw.kill_y:
			falls += 1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(pos.x, pos.y + 1.5, pos.z), Vector3(pos.x, vw.kill_y - 4.0, pos.z), 1))
		if hit.is_empty():
			missing_rays += 1
		if route_i < route.size():
			var tgt: Vector3 = route[route_i].p
			var to := Vector2(tgt.x - pos.x, tgt.z - pos.z)
			if to.length() < float(route[route_i].reach):
				if bool(route[route_i].counts):
					wp_i += 1
				route_i += 1
			else:
				var d := to.normalized()
				actor.command(&"move", {dir = Vector3(d.x, 0.0, d.y), speed = 5.4, sprint = true, yaw = atan2(d.x, d.y)})
		else:
			break
		await physics_frame

	var resp := vw.respawns
	vw.queue_free()
	await process_frame
	return {"visited": wp_i, "total": waypoints.size(), "falls": falls, "respawns": resp, "missing_rays": missing_rays}


func _gate_5_walkability_scene_ui_and_hygiene() -> void:
	# 1. Live 0-fall settlement tour + no-collision negative control
	var live := await _run_walk_tour(false)
	_check("V5", "live_valley_walkability_zero_fall_tour",
		int(live["visited"]) == int(live["total"]) and int(live["falls"]) == 0 and int(live["respawns"]) == 0 and int(live["missing_rays"]) == 0,
		"visited=%d/%d falls=%d respawns=%d missing_rays=%d" % [int(live["visited"]), int(live["total"]), int(live["falls"]), int(live["respawns"]), int(live["missing_rays"])],
		"%d/%d|0" % [int(live["visited"]), int(live["total"])])

	var neg := await _run_walk_tour(true)
	_check("V5", "neg_control_no_collision_fails",
		int(neg["falls"]) > 0 and int(neg["missing_rays"]) > 0,
		"neg_falls=%d neg_missing_rays=%d" % [int(neg["falls"]), int(neg["missing_rays"])],
		"neg_ok=%s" % str(int(neg["falls"]) > 0))

	# 2. UiSkin + NoticeToastBar live wiring on ValleyHUD (neutral HUD + Hearthfolk board + dark dungeon override + toast display)
	var hud_sess := ValleySession.new()
	hud_sess.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0]})
	var hud := _ValleyHUD.new()
	hud.active_slot = 0
	root.add_child(hud)
	await process_frame
	hud.bind_notice_feed(hud_sess.notice_feed, 0)
	hud.refresh(hud_sess, null, "3rd Person", false)
	var skin_surface_hud := hud._hud_skin_id
	var skin_surface_mkt := hud._market_skin_id
	hud_sess.perform_deed(0, "burn_granary", {advance_days = 3})
	hud.poll_notices(int(hud_sess.chronicle.call(&"get_tick")) * 1000)
	var toast_cnt := hud.toast_bar.visible_toast_count()
	hud.refresh(hud_sess, null, "1st Person", true)
	var skin_dungeon_hud := hud._hud_skin_id
	var skin_dungeon_mkt := hud._market_skin_id
	_check("V5", "uiskin_and_notice_toast_bar_live_wiring",
		skin_surface_hud == "neutral" and skin_surface_mkt == "hearthfolk"
		and skin_dungeon_hud == "dark" and skin_dungeon_mkt == "dark" and toast_cnt >= 1,
		"surface(%s/%s) dungeon(%s/%s) toasts=%d" % [skin_surface_hud, skin_surface_mkt, skin_dungeon_hud, skin_dungeon_mkt, toast_cnt],
		"%s|%s|%s|%s|%d" % [skin_surface_hud, skin_surface_mkt, skin_dungeon_hud, skin_dungeon_mkt, toast_cnt])
	hud.queue_free()
	await process_frame

	# 3. Playable LivingValley scene smoke: F1 burn -> F6 single-file .rlmsav -> F5 travel -> F9 load + corrupt rejection
	var ps: PackedScene = load("res://scenes/valley/living_valley.tscn")
	var sc: Node = ps.instantiate()
	var qpath := OS.get_temp_dir().path_join("realm_step2c_scene_q_%d.rlmsav" % OS.get_process_id())
	if FileAccess.file_exists(qpath):
		DirAccess.remove_absolute(qpath)
	if FileAccess.file_exists(qpath + ".bak"):
		DirAccess.remove_absolute(qpath + ".bak")
	sc.set("quick_save_base", qpath)
	root.add_child(sc)
	for _i in 4:
		await process_frame
	var ok_boot: bool = sc.get("_ready_done") == true and sc.get("world") != null
	var saved_sid := 0
	var saved_gh := ""
	var qs: Dictionary = {}
	var travelled_sid := 0
	var players_after_travel := -1
	var ql: Dictionary = {}
	var ql_bad: Dictionary = {}
	var world_kept_on_bad := false
	if ok_boot:
		sc.action_perform_deed("burn_granary")
		saved_sid = sc.session.active_settlement_id
		saved_gh = sc.world.granary_voxel_hash
		qs = sc.action_quick_save()
		sc.action_cycle_hamlet()
		for _i in 3:
			await process_frame
		travelled_sid = sc.world.settlement_id
		players_after_travel = sc.world.players.size()
		ql = sc.action_quick_load()
		for _i in 3:
			await process_frame
		# Corrupt quick save (remove any .bak first so recovery cannot mask rejection)
		if FileAccess.file_exists(qpath + ".bak"):
			DirAccess.remove_absolute(qpath + ".bak")
		var raw_q := FileAccess.get_file_as_bytes(qpath)
		raw_q[raw_q.size() - 20] = raw_q[raw_q.size() - 20] ^ 0xFF
		var fq := FileAccess.open(qpath, FileAccess.WRITE)
		fq.store_buffer(raw_q)
		fq.close()
		var w_sid_before: int = sc.world.settlement_id
		var gh_before: String = sc.world.granary_voxel_hash
		ql_bad = sc.action_quick_load(true)
		world_kept_on_bad = sc.world.settlement_id == w_sid_before and sc.world.granary_voxel_hash == gh_before
	var no_sidecar := not FileAccess.file_exists(qpath.trim_suffix(".rlmsav") + ".meta.json")
	var scene_ok: bool = ok_boot and bool(qs.get("ok", false)) and bool(ql.get("ok", false)) and no_sidecar \
		and travelled_sid != saved_sid and sc.world.settlement_id == saved_sid \
		and sc.session.active_settlement_id == saved_sid and sc.world.granary_voxel_hash == saved_gh \
		and players_after_travel == 1 and sc.world.players.size() == 1 \
		and not bool(ql_bad.get("ok", true)) and world_kept_on_bad
	_check("V5", "scene_f1_f6_f5_f9_single_file_rlmsav_smoke",
		scene_ok,
		"boot=%s save=%s load=%s no_sidecar=%s restored=%s bad_rej=%s kept=%s" % [
			str(ok_boot), str(bool(qs.get("ok", false))), str(bool(ql.get("ok", false))),
			str(no_sidecar), str(ok_boot and sc.world.granary_voxel_hash == saved_gh),
			str(not bool(ql_bad.get("ok", true))), str(world_kept_on_bad),
		],
		saved_gh)
	if FileAccess.file_exists(qpath):
		DirAccess.remove_absolute(qpath)
	if FileAccess.file_exists(qpath + ".bak"):
		DirAccess.remove_absolute(qpath + ".bak")
	sc.queue_free()
	for _i in 3:
		await process_frame

	# 4. Static hygiene lint over game/scenes/valley/** (0 singletons, 0 raw RNG, 0 var_to_bytes/store_var, 0 forked core refs)
	var lint := _static_lint_valley()
	_check("V5", "static_hygiene_lint_valley_tree",
		int(lint["singleton_hits"].size()) == 0 and int(lint["rng_hits"].size()) == 0
		and int(lint["serialize_hits"].size()) == 0 and int(lint["fork_hits"].size()) == 0,
		"files=%d sing=%d rng=%d ser=%d fork=%d" % [
			int(lint["files"]), int(lint["singleton_hits"].size()), int(lint["rng_hits"].size()),
			int(lint["serialize_hits"].size()), int(lint["fork_hits"].size()),
		],
		"files=%d|clean=%s" % [int(lint["files"]), str(int(lint["singleton_hits"].size()) + int(lint["rng_hits"].size()) + int(lint["serialize_hits"].size()) + int(lint["fork_hits"].size()) == 0)])


func _static_lint_valley() -> Dictionary:
	var valley_abs := ProjectSettings.globalize_path("res://scenes/valley").simplify_path()
	var files: Array[String] = []
	_collect_gd_files(valley_abs, files)
	var re_rng := RegEx.new()
	re_rng.compile("(?<!\\.)\\b(randf|randi|randf_range|randi_range|randomize|randfn|RandomNumberGenerator)\\b")
	var re_sing := RegEx.new()
	re_sing.compile("(get_first_node_in_group\\s*\\(\\s*[\"']player[\"']|/root/Player\\b|\\bPlayer\\.instance\\b)")
	var re_ser := RegEx.new()
	re_ser.compile("\\b(var_to_bytes|bytes_to_var|store_var|get_var)\\s*\\(")
	var re_fork := RegEx.new()
	re_fork.compile("\\b(ValleyDataRoot|HamletDataRoot|ValleySave)\\b")
	var rng_hits: Array[String] = []
	var sing_hits: Array[String] = []
	var ser_hits: Array[String] = []
	var fork_hits: Array[String] = []
	for p: String in files:
		if p.ends_with("test_living_valley_integrated.gd"):
			continue
		var lines := FileAccess.get_file_as_string(p).split("\n")
		for idx in lines.size():
			var code := lines[idx].split("#")[0]
			if re_rng.search(code) != null:
				rng_hits.append("%s:%d" % [p.get_file(), idx + 1])
			if re_sing.search(code) != null:
				sing_hits.append("%s:%d" % [p.get_file(), idx + 1])
			if re_ser.search(code) != null:
				ser_hits.append("%s:%d" % [p.get_file(), idx + 1])
			if re_fork.search(code) != null:
				fork_hits.append("%s:%d" % [p.get_file(), idx + 1])
	return {
		"files": files.size(),
		"rng_hits": rng_hits,
		"singleton_hits": sing_hits,
		"serialize_hits": ser_hits,
		"fork_hits": fork_hits,
	}


func _collect_gd_files(dir_path: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not fn.begins_with("."):
			var full := dir_path.path_join(fn)
			if d.current_is_dir():
				_collect_gd_files(full, out)
			elif fn.ends_with(".gd"):
				out.append(full)
		fn = d.get_next()
	d.list_dir_end()
