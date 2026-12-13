extends SceneTree
## Wave 8C — Sunken Flagon Inn Hearthside Tavern Activities Comprehensive Headless Gate Suite (36 Gates).
##
## Run twice consecutively and assert bit-identical WAVE8_INN_ACTIVITIES_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/wave8_inn_activities/test_wave8_inn_activities.gd
## Exit code = number of failed gates (0 = PASS).

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"
const InnT := preload("res://scenes/inn/inn_evening.gd")
const ActivitiesT := preload("res://scenes/inn/inn_hearth_activities.gd")
const DeterministicRng := preload("res://core/rng.gd")

var passed := 0
var failed := 0
var digest_payload: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func gate(id: String, cond: bool, title: String, detail: Variant = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	var ds := str(detail)
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, title, (" — " + ds) if ds != "" else ""])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame


func render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _teardown_scene(sc: Node) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	if sc.has_method(&"prepare_for_teardown"):
		sc.prepare_for_teardown()
	sc.queue_free()
	await render_frames(4)
	await frames(2)


func _place_and_look(sc: Node, a: RigActor, pos: Vector3, look_target: Vector3) -> void:
	a.global_position = pos
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	sc.bubble.teleported(a)
	var eye := a.global_position + Vector3(0.0, 1.55, 0.0)
	var to := look_target - eye
	sc.pc.cam_yaw = atan2(-to.x, -to.z)
	sc.pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("== WAVE 8C SUNKEN FLAGON INN HEARTHSIDE ACTIVITIES SUITE (36 GATES)")

	# Baseline orphan check before spawning any live scene
	await render_frames(3)
	var orphans_initial := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var sc: Node = load(SCENE_PATH).instantiate()
	sc.local_preset = "sellsword"
	root.add_child(sc)
	await frames(16)
	while not sc.mview.stream.complete():
		await frames(5)
	await render_frames(3)

	var act: InnHearthActivities = sc.hearth_activities as InnHearthActivities
	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor

	# ==========================================================================
	# Part 1: Live Boot, Grounded Stations, Floor Clearances & Source Audit (G01..G06)
	# ==========================================================================
	print("-- Part 1: Live InnEvening Boot, Grounded Stations & Clearance (G01-G06)")

	var positions: Dictionary = sc.get_inn_activity_positions()
	var has_all_3 := act != null and act.station_count() == 3 \
		and positions.has("taproom_hearth") and positions.has("knucklebones_table") and positions.has("inn_bounty_post")
	gate("G01", has_all_3, "Live InnEvening boots with all 3 grounded taproom stations mounted",
		"stations=%s" % [positions.keys()])

	var floor_y: float = (sc.vpos(Vector3(200.0, float(DungeonBuilder.FY), 450.0)) as Vector3).y
	var lo_w: Vector3 = sc.vpos(Vector3(DungeonInn.LO))
	var hi_w: Vector3 = sc.vpos(Vector3(DungeonInn.HI))
	var all_grounded := true
	var all_inside := true
	var pos_summary := {}
	for sid: String in ActivitiesT.STATION_ORDER:
		var wp: Vector3 = positions.get(sid, Vector3.INF) as Vector3
		var gy_ok := wp.is_finite() and absf(wp.y - floor_y) < 0.01
		var in_ok := wp.x > lo_w.x + 0.3 and wp.x < hi_w.x - 0.3 and wp.z > lo_w.z + 0.25 and wp.z < hi_w.z - 0.3
		all_grounded = all_grounded and gy_ok
		all_inside = all_inside and in_ok
		pos_summary[sid] = [snappedf(wp.x, 0.01), snappedf(wp.y, 0.01), snappedf(wp.z, 0.01)]
	gate("G02", all_grounded and all_inside, "All 3 stations sit flush on taproom floor strictly inside Sunken Flagon",
		"floor_y=%.2f pos=%s" % [floor_y, pos_summary])

	var spawn_w: Vector3 = sc.vpos(InnT.SPAWN_V)
	var door_in_w: Vector3 = sc.vpos(InnT.DOOR_IN_V)
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	var min_spawn_d := INF
	var min_door_d := INF
	var min_marta_d := INF
	var min_npc_d := INF
	for sid: String in ActivitiesT.STATION_ORDER:
		var wp: Vector3 = positions[sid] as Vector3
		min_spawn_d = minf(min_spawn_d, Vector2(wp.x - spawn_w.x, wp.z - spawn_w.z).length())
		min_door_d = minf(min_door_d, Vector2(wp.x - door_in_w.x, wp.z - door_in_w.z).length())
		min_marta_d = minf(min_marta_d, Vector2(wp.x - marta.global_position.x, wp.z - marta.global_position.z).length())
		for nid: int in b.npcs:
			var npc_a: RigActor = b.npcs[nid]
			if absf(npc_a.global_position.y - floor_y) > 1.0:
				continue
			min_npc_d = minf(min_npc_d, Vector2(wp.x - npc_a.global_position.x, wp.z - npc_a.global_position.z).length())
	gate("G03", min_spawn_d >= 4.0 and min_door_d >= 2.2 and min_marta_d >= 3.2 and min_npc_d >= 1.25,
		"All stations strictly clear of player spawn, entrance, Marta behind bar & all seated regulars",
		"spawn=%.2fm door=%.2fm marta=%.2fm min_npc=%.2fm" % [min_spawn_d, min_door_d, min_marta_d, min_npc_d])

	var butt_w: Vector3 = sc.vpos(Vector3(InnT.BUTT) + Vector3(5.5, 0.0, 5.5))
	var well_w: Vector3 = sc.vpos(Vector3(InnT.WELL_LO) + Vector3(5.5, 0.0, 5.5))
	var stair_w: Vector3 = sc.vpos(InnT.STAIR_FOOT_V)
	var min_prop_d := INF
	var min_pair_d := INF
	for i in ActivitiesT.STATION_ORDER.size():
		var wp_i: Vector3 = positions[ActivitiesT.STATION_ORDER[i]] as Vector3
		for pw: Vector3 in [butt_w, well_w, stair_w]:
			min_prop_d = minf(min_prop_d, Vector2(wp_i.x - pw.x, wp_i.z - pw.z).length())
		for j in range(i + 1, ActivitiesT.STATION_ORDER.size()):
			var wp_j: Vector3 = positions[ActivitiesT.STATION_ORDER[j]] as Vector3
			min_pair_d = minf(min_pair_d, Vector2(wp_i.x - wp_j.x, wp_i.z - wp_j.z).length())
	gate("G04", min_prop_d >= 1.4 and min_pair_d >= 2.2,
		"All stations clear of water butt, NW well, stair foot & cleanly separated pairwise",
		"min_prop=%.2fm min_pair=%.2fm" % [min_prop_d, min_pair_d])

	# Proximity & facing interaction check on Knucklebones Table
	var kb_pos: Vector3 = positions["knucklebones_table"] as Vector3
	_place_and_look(sc, a, kb_pos + Vector3(0.0, 0.08, -1.65), kb_pos + Vector3(0.0, 0.85, 0.0))
	await frames(4)
	await render_frames(2)
	var inter: Dictionary = sc.interaction()
	var inter_ev := InputEventAction.new()
	inter_ev.action = &"interact"
	inter_ev.pressed = true
	sc._unhandled_input(inter_ev)
	await render_frames(2)
	var opened_via_interact: bool = sc.is_inn_activity_open() and act.active_station_id() == "knucklebones_table"
	sc.action_close_inn_activity()
	await render_frames(2)
	gate("G05", String(inter.get("kind", "")) == "inn_activity" and String(inter.get("station_id", "")) == "knucklebones_table" and opened_via_interact,
		"Proximity interaction() targets station & canonical `interact` opens its overlay",
		"inter=%s opened=%s" % [inter.get("station_id", ""), str(opened_via_interact)])

	# Source hygiene audit on inn_hearth_activities.gd
	var src_text := FileAccess.get_file_as_string("res://scenes/inn/inn_hearth_activities.gd")
	var src_clean := true
	var bad_hits: Array[String] = []
	for line_raw: String in src_text.split("\n"):
		var s := line_raw.strip_edges()
		if s.begins_with("#"):
			continue
		for forbidden: String in ["randf(", "randi(", "RandomNumberGenerator", "var_to_bytes", "store_var", "KEY_", "MOUSE_BUTTON_"]:
			if s.contains(forbidden):
				src_clean = false
				bad_hits.append(forbidden)
	gate("G06", src_clean, "Source hygiene: 0 raw RNG, 0 var_to_bytes/store_var, 0 raw key/mouse tokens",
		"hits=%s" % [bad_hits])

	# ==========================================================================
	# Part 2: Station 1 — Taproom Kettle & Mead Cask (G07..G11)
	# ==========================================================================
	print("-- Part 2: Taproom Kettle & Mead Cask + Multi-Slot Isolation (G07-G11)")

	# Register slot 1 independently before mutating slot 0!
	act.register_slot(1, {"display_name": "Co-op Companion", "starting_silver": 45})
	var s0_start := act.get_slot_silver(0)
	var s1_start := act.get_slot_silver(1)
	var ledger_start := int(sc.item_ledger.slot_state(0).get("coin", -1))

	var ale_res := act.perform_action("taproom_hearth", "order_spiced_ale", 0)
	var s0_after_ale := act.get_slot_silver(0)
	var ledger_after_ale := int(sc.item_ledger.slot_state(0).get("coin", -1))
	var camp0_ale := act.campcraft_sim.get_slot_state(0)
	gate("G07", bool(ale_res.get("ok", false))
		and s0_after_ale == s0_start - ActivitiesT.PRICE_SPICED_ALE
		and ledger_after_ale == s0_after_ale
		and int((camp0_ale.get("stats", {}) as Dictionary).get("meals_eaten", 0)) >= 1
		and "ui_coin_clink" in (ale_res.get("cues", []) as Array),
		"Order Spiced Hearth Ale deducts 3 silver (synced to ItemLedger), feeds CampcraftHearthSim & plays ui_coin_clink",
		"silver=%d->%d quality=%s" % [s0_start, s0_after_ale, ale_res.get("quality", "")])

	var stew_res := act.perform_action("taproom_hearth", "eat_mutton_stew", 0)
	var s0_after_stew := act.get_slot_silver(0)
	var camp0_stew := act.campcraft_sim.get_slot_state(0)
	gate("G08", bool(stew_res.get("ok", false))
		and s0_after_stew == s0_after_ale - ActivitiesT.PRICE_MUTTON_STEW
		and int((camp0_stew.get("stats", {}) as Dictionary).get("meals_eaten", 0)) >= 2
		and int((camp0_stew.get("buffs", {}) as Dictionary).get("warmth_milli_c", 0)) > 0,
		"Eat Roasted Mutton Stew deducts 6 silver & applies live CampcraftHearthSim stew buffs",
		"silver=%d->%d meals=%d" % [s0_after_ale, s0_after_stew, int((camp0_stew.get("stats", {}) as Dictionary).get("meals_eaten", 0))])

	var toasts_before_round: int = sc.notice_feed.get_toasts(0).size() + sc.notice_feed.get_pending_toasts(0).size()
	var rumours_before_round: int = sc.quest_log.get_rumors(0).size()
	var round_res := act.perform_action("taproom_hearth", "buy_round_regulars", 0)
	var s0_after_round := act.get_slot_silver(0)
	var toasts_after_round: int = sc.notice_feed.get_toasts(0).size() + sc.notice_feed.get_pending_toasts(0).size()
	var rumours_after_round: int = sc.quest_log.get_rumors(0).size()
	var st0_round := act.get_slot_state(0)
	gate("G09", bool(round_res.get("ok", false))
		and s0_after_round == s0_after_stew - ActivitiesT.PRICE_BUY_ROUND
		and int(st0_round.get("regulars_goodwill", 0)) == 15
		and rumours_after_round == rumours_before_round + 1
		and toasts_after_round > toasts_before_round
		and "ui_notice_chime" in (round_res.get("cues", []) as Array),
		"Buy Round for Flagon Regulars deducts 12 silver, +15 goodwill, live NoticeFeed toast & Chronicle rumour ripple",
		"silver=%d->%d goodwill=%d toasts=%d->%d rumours=%d->%d" % [
			s0_after_stew, s0_after_round, int(st0_round.get("regulars_goodwill", 0)),
			toasts_before_round, toasts_after_round, rumours_before_round, rumours_after_round])

	# G10: Insufficient silver refusal check (register broke slot 2 with 2 silver)
	act.register_slot(2, {"display_name": "Penniless Wanderer", "starting_silver": 2})
	var broke_res := act.perform_action("taproom_hearth", "order_spiced_ale", 2)
	gate("G10", not bool(broke_res.get("ok", true)) and String(broke_res.get("error", "")) == "insufficient_silver" and act.get_slot_silver(2) == 2,
		"Insufficient silver cleanly refuses order without negative purse",
		"err=%s silver=%d" % [broke_res.get("error", ""), act.get_slot_silver(2)])

	# G11: Slot 0 vs Slot 1 isolation on Taproom Kettle
	var st1_check := act.get_slot_state(1)
	var camp1_check := act.campcraft_sim.get_slot_state(1)
	gate("G11", act.get_slot_silver(1) == s1_start
		and int(st1_check.get("regulars_goodwill", -1)) == 0
		and int(st1_check.get("ales_ordered", -1)) == 0
		and int((camp1_check.get("stats", {}) as Dictionary).get("meals_eaten", -1)) == 0
		and sc.quest_log.get_rumors(1).is_empty(),
		"Taproom Kettle strict Slot 0 vs Slot 1 isolation (0 bleed across purse, goodwill, meals & rumours)",
		"slot1_silver=%d slot1_goodwill=%d" % [act.get_slot_silver(1), int(st1_check.get("regulars_goodwill", -1))])

	# ==========================================================================
	# Part 3: Station 2 — Tavern Knucklebones & Hazard Dice Table (G12..G17)
	# ==========================================================================
	print("-- Part 3: Tavern Knucklebones & Hazard Dice Table (G12-G17)")

	var cyc1 := act.perform_action("knucklebones_table", "cycle_stake", 0) # 5 -> 10
	var cyc2 := act.perform_action("knucklebones_table", "cycle_stake", 0) # 10 -> 20
	var bad_stake := act.set_knucklebones_stake(0, 7)
	var set_5 := act.set_knucklebones_stake(0, 5)
	gate("G12", int(cyc1.get("stake", 0)) == 10 and int(cyc2.get("stake", 0)) == 20
		and not bool(bad_stake.get("ok", true)) and bool(set_5.get("ok", false)) and int(set_5.get("stake", 0)) == 5,
		"Knucklebones stake cycles [5, 10, 20] silver cleanly and rejects invalid stakes",
		"cycle=%d->%d->%d" % [int(cyc1.get("stake", 0)), int(cyc2.get("stake", 0)), int(set_5.get("stake", 0))])

	var silver_pre_roll := act.get_slot_silver(0)
	var roll1 := act.perform_action("knucklebones_table", "roll_bones", 0)
	var pd1: Array = roll1.get("player_dice", [0, 0]) as Array
	var mid_stake_block := act.perform_action("knucklebones_table", "cycle_stake", 0)
	gate("G13", bool(roll1.get("ok", false))
		and act.get_slot_silver(0) == silver_pre_roll - 5
		and int(pd1[0]) >= 1 and int(pd1[0]) <= 6 and int(pd1[1]) >= 1 and int(pd1[1]) <= 6
		and int(roll1.get("player_total", 0)) == int(pd1[0]) + int(pd1[1])
		and not bool(mid_stake_block.get("ok", true)),
		"Roll 2d6 Bones escrows stake, casts deterministic 2d6 & locks stake mid-hand",
		"dice=%s total=%d pot=%d" % [pd1, int(roll1.get("player_total", 0)), int(roll1.get("current_pot", 0))])

	var silver_pre_press := act.get_slot_silver(0)
	var press1 := act.perform_action("knucklebones_table", "press_double", 0)
	var press_ok := bool(press1.get("ok", false)) \
		and act.get_slot_silver(0) == silver_pre_press - 5 \
		and String(press1.get("outcome", "")) in ["PRESSED", "BUST"]
	gate("G14", press_ok, "Press / Double Stakes escrows matching pot & resolves deterministic press/bust",
		"outcome=%s total=%d pot=%d" % [press1.get("outcome", ""), int(press1.get("player_total", 0)), int(press1.get("current_pot", 0))])

	var stand1: Dictionary = {}
	if bool((act.get_slot_state(0)["dice"] as Dictionary)["round_active"]):
		stand1 = act.perform_action("knucklebones_table", "stand_settle", 0)
	else:
		# If hand 1 busted on press, play a fresh clean Roll + Stand hand to verify Stand & Settle!
		act.perform_action("knucklebones_table", "roll_bones", 0)
		stand1 = act.perform_action("knucklebones_table", "stand_settle", 0)
	var hd1: Array = stand1.get("house_dice", [0, 0]) as Array
	var d0_st: Dictionary = act.get_slot_state(0)["dice"] as Dictionary
	gate("G15", bool(stand1.get("ok", false))
		and int(hd1[0]) >= 1 and int(hd1[0]) <= 6 and int(hd1[1]) >= 1 and int(hd1[1]) <= 6
		and not bool(d0_st["round_active"])
		and int(d0_st["net_silver"]) == int(d0_st["silver_won"]) - int(d0_st["silver_lost"]),
		"Stand & Settle casts House 2d6 & reconciles wins/losses/pushes/net_silver accurately",
		"outcome=%s house=%s net=%+ds streak=%d" % [stand1.get("outcome", ""), hd1, int(d0_st["net_silver"]), int(d0_st["hot_streak"])])

	# G16: Run 5 deterministic Knucklebones rounds on a dedicated replay comparison pair (seed parity!)
	var sim_a: InnHearthActivities = ActivitiesT.new(0x5EED)
	var sim_b: InnHearthActivities = ActivitiesT.new(0x5EED)
	sim_a.build_stations(null, false)
	sim_b.build_stations(null, false)
	sim_a.register_slot(0, {"starting_silver": 100})
	sim_b.register_slot(0, {"starting_silver": 100})
	var outcomes_a: Array[String] = []
	var outcomes_b: Array[String] = []
	for _r in 6:
		sim_a.perform_action("knucklebones_table", "roll_bones", 0)
		var ra := sim_a.perform_action("knucklebones_table", "stand_settle", 0)
		outcomes_a.append("%d:%d:%s" % [int(ra.get("player_total", 0)), int(ra.get("house_total", 0)), String(ra.get("outcome", ""))])
		sim_b.perform_action("knucklebones_table", "roll_bones", 0)
		var rb := sim_b.perform_action("knucklebones_table", "stand_settle", 0)
		outcomes_b.append("%d:%d:%s" % [int(rb.get("player_total", 0)), int(rb.get("house_total", 0)), String(rb.get("outcome", ""))])
	var da: Dictionary = sim_a.get_slot_state(0)["dice"] as Dictionary
	var acct_ok := sim_a.get_slot_silver(0) == 100 + int(da["net_silver"]) \
		and int(da["wins"]) + int(da["losses"]) + int(da["pushes"]) == 6
	gate("G16", outcomes_a == outcomes_b and sim_a.state_digest() == sim_b.state_digest() and acct_ok,
		"6-hand Knucklebones sequence is 100% bit-deterministic & silver-exact",
		"hands=%s net=%+ds" % [outcomes_a, int(da["net_silver"])])
	sim_a.prepare_for_teardown()
	sim_b.prepare_for_teardown()
	sim_a.free()
	sim_b.free()

	# G17: Slot 0 vs Slot 1 Knucklebones isolation
	var s0_dice_snap := (act.get_slot_state(0)["dice"] as Dictionary).duplicate(true)
	act.set_knucklebones_stake(1, 10)
	act.perform_action("knucklebones_table", "roll_bones", 1)
	var s0_dice_after := act.get_slot_state(0)["dice"] as Dictionary
	var s1_dice_after := act.get_slot_state(1)["dice"] as Dictionary
	gate("G17", DeterministicRng.canonical_json(s0_dice_snap) == DeterministicRng.canonical_json(s0_dice_after)
		and bool(s1_dice_after["round_active"]) and int(s1_dice_after["current_pot"]) == 10 and int(s0_dice_after["stake"]) == 5,
		"Knucklebones strict Slot 0 vs Slot 1 isolation (independent hands, stakes & pots)",
		"slot0_pot=%d slot1_pot=%d" % [int(s0_dice_after["current_pot"]), int(s1_dice_after["current_pot"])])
	act.perform_action("knucklebones_table", "stand_settle", 1)

	# ==========================================================================
	# Part 4: Station 3 — Flagon Hearthside Bounty & Rumour Post (G18..G22)
	# ==========================================================================
	print("-- Part 4: Flagon Hearthside Bounty & Rumour Post (G18-G22)")

	var insp_res := act.perform_action("inn_bounty_post", "inspect_valley_contracts", 0)
	gate("G18", bool(insp_res.get("ok", false)) and (insp_res.get("contracts", []) as Array).size() == 3 and int(insp_res.get("inspections", 0)) == 1,
		"Inspect Belongard Valley Contracts lists all 3 posted valley notices",
		"count=%d" % (insp_res.get("contracts", []) as Array).size())

	var acc_res := act.perform_action("inn_bounty_post", "accept_road_salt_contract", 0)
	var q_entry0: Dictionary = sc.quest_log.get_entry(0, ActivitiesT.ROAD_SALT_QUEST_ID)
	var board0: Array = sc.notice_feed.get_notice_board(0, int(b.store.settlement_id))
	gate("G19", bool(acc_res.get("ok", false)) and bool(acc_res.get("quest_log_accepted", false))
		and not q_entry0.is_empty() and String(q_entry0.get("status", "")) == "active"
		and not board0.is_empty(),
		"Accept Road-Salt Escort Notice writes live quest into inn_evening.quest_log & NoticeFeed board",
		"title='%s' board_items=%d" % [q_entry0.get("title", ""), board0.size()])

	var acc_dup := act.perform_action("inn_bounty_post", "accept_road_salt_contract", 0)
	var q_entry1_before: Dictionary = sc.quest_log.get_entry(1, ActivitiesT.ROAD_SALT_QUEST_ID)
	var acc_s1 := act.perform_action("inn_bounty_post", "accept_road_salt_contract", 1)
	var q_entry1_after: Dictionary = sc.quest_log.get_entry(1, ActivitiesT.ROAD_SALT_QUEST_ID)
	gate("G20", bool(acc_dup.get("already_accepted", false)) and q_entry1_before.is_empty()
		and bool(acc_s1.get("quest_log_accepted", false)) and not q_entry1_after.is_empty(),
		"Road-Salt contract is idempotent per slot and strictly isolated between Slot 0 & Slot 1",
		"slot0_dup=%s slot1_added=%s" % [str(acc_dup.get("already_accepted", false)), str(not q_entry1_after.is_empty())])

	var r_before: int = sc.quest_log.get_rumors(0).size()
	var pin_res := act.perform_action("inn_bounty_post", "pin_local_rumour", 0)
	var r_after: int = sc.quest_log.get_rumors(0).size()
	gate("G21", bool(pin_res.get("ok", false)) and r_after == r_before + 1 and String(pin_res.get("rumour_text", "")).length() > 12,
		"Pin Local Rumour Note records deterministic rumour into QuestLog & NoticeFeed",
		"rumours=%d->%d" % [r_before, r_after])

	var s0_pre_prov := act.get_slot_silver(0)
	var prov0 := act.perform_action("inn_bounty_post", "collect_warmth_provision", 0)
	var prov0_dup := act.perform_action("inn_bounty_post", "collect_warmth_provision", 0)
	var s1_pre_prov := act.get_slot_silver(1)
	var prov1 := act.perform_action("inn_bounty_post", "collect_warmth_provision", 1)
	gate("G22", bool(prov0.get("ok", false)) and not bool(prov0.get("already_claimed", true))
		and act.get_slot_silver(0) == s0_pre_prov + ActivitiesT.PROVISION_SILVER_STIPEND
		and int(sc.item_ledger.slot_state(0).get("coin", -1)) == act.get_slot_silver(0)
		and bool(prov0_dup.get("already_claimed", false))
		and not bool(prov1.get("already_claimed", true))
		and act.get_slot_silver(1) == s1_pre_prov + ActivitiesT.PROVISION_SILVER_STIPEND,
		"Collect Warmth Provision grants +10 silver stipend (once per slot, isolated across Slot 0 & Slot 1)",
		"slot0=%d->%d slot1=%d->%d" % [s0_pre_prov, act.get_slot_silver(0), s1_pre_prov, act.get_slot_silver(1)])

	# ==========================================================================
	# Part 5: Modal Hygiene, Mutual Suppression & Upright Hearthfolk UiSkin (G23..G30)
	# ==========================================================================
	print("-- Part 5: Modal Hygiene, Mutual Suppression & Hearthfolk UiSkin Layout (G23-G30)")

	var open_res: Dictionary = sc.action_open_inn_activity("taproom_hearth", 0)
	await render_frames(3)
	var prompt_lbl: Label = sc.hud.get("_prompt")
	var cross_ctrl: Control = sc.hud.get("_cross")
	var horizon_panel: PanelContainer = sc.hud.get("_horizon_panel")
	gate("G23", bool(open_res.get("ok", false)) and sc.is_inn_activity_open()
		and not pc.input_enabled
		and not prompt_lbl.visible and prompt_lbl.text == ""
		and not cross_ctrl.visible and not horizon_panel.visible
		and BarkLabel._all_hidden,
		"Opening Inn Hearth Activity hides HUD prompt/crosshair/horizon, blocks movement & suppresses BarkLabel",
		"open=%s input=%s barks_hidden=%s" % [str(sc.is_inn_activity_open()), str(pc.input_enabled), str(BarkLabel._all_hidden)])

	sc.action_open_inn_activity("knucklebones_table", 0)
	await render_frames(2)
	var title_kb := String(act._modal_title.text)
	sc.action_open_inn_activity("inn_bounty_post", 0)
	await render_frames(2)
	var title_bp := String(act._modal_title.text)
	gate("G24", title_kb.contains("Knucklebones") and title_bp.contains("Bounty"),
		"Switching between all 3 stations updates overlay title, telemetry & actions cleanly",
		"kb='%s' bp='%s'" % [title_kb, title_bp])

	var insp_before_btn := int((act.get_slot_state(0)["bounty"] as Dictionary)["inspections"])
	var btn0 := act.get_action_button(0)
	if btn0 != null:
		btn0.pressed.emit()
	await render_frames(2)
	var insp_after_btn := int((act.get_slot_state(0)["bounty"] as Dictionary)["inspections"])
	gate("G25", btn0 != null and insp_after_btn == insp_before_btn + 1,
		"Pressing live overlay action button executes station action & refreshes ledger",
		"inspections=%d->%d" % [insp_before_btn, insp_after_btn])

	# G26: Closing via canonical `pause` / Esc action closes activity WITHOUT opening PauseMenu & restores normal play
	var esc_ev := InputEventAction.new()
	esc_ev.action = &"pause"
	esc_ev.pressed = true
	sc._unhandled_input(esc_ev)
	await render_frames(3)
	gate("G26", not sc.is_inn_activity_open() and not sc.menu.visible and pc.input_enabled and (not BarkLabel._all_hidden) and cross_ctrl.visible,
		"Canonical `pause`/Esc closes activity cleanly without opening PauseMenu & restores movement/HUD/barks",
		"open=%s menu=%s input=%s barks_hidden=%s" % [str(sc.is_inn_activity_open()), str(sc.menu.visible), str(pc.input_enabled), str(BarkLabel._all_hidden)])

	# G27: Opening DialoguePanel auto-closes open Inn Hearth Activity
	sc.action_open_inn_activity("taproom_hearth", 0)
	await render_frames(2)
	var was_open_before_dlg: bool = sc.is_inn_activity_open()
	sc.panel.show_response({
		"npc": marta.actor_id, "player": int(b.players[0].person),
		"speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk",
		"lines": [{"who": marta.actor_id, "text": "Pull up a stool, stranger.", "kind": "greet"}],
		"menu": [{"id": "farewell", "label": "Farewell"}],
	})
	await render_frames(2)
	var closed_by_dlg: bool = not sc.is_inn_activity_open() and sc.panel.visible
	sc.panel.close()
	await render_frames(2)
	gate("G27", was_open_before_dlg and closed_by_dlg,
		"Mutual suppression: opening DialoguePanel auto-closes open Inn Hearth Activity")

	# G28: Opening PauseMenu auto-closes open Inn Hearth Activity
	sc.action_open_inn_activity("knucklebones_table", 0)
	await render_frames(2)
	var was_open_before_pause: bool = sc.is_inn_activity_open()
	sc.menu.open()
	await render_frames(2)
	var closed_by_pause: bool = not sc.is_inn_activity_open() and sc.menu.visible
	sc.menu.close()
	await render_frames(2)
	gate("G28", was_open_before_pause and closed_by_pause,
		"Mutual suppression: opening PauseMenu auto-closes open Inn Hearth Activity")

	# G29 & G30: Upright Hearthfolk UiSkin layout bounds at 1280x720 and 1920x1080
	sc.action_open_inn_activity("knucklebones_table", 0)
	await render_frames(2)
	var lay_720 := act.check_modal_layout_bounds(Vector2(1280.0, 720.0))
	await render_frames(2)
	lay_720 = act.check_modal_layout_bounds(Vector2(1280.0, 720.0))
	gate("G29", act.get_modal_skin_id() == "hearthfolk" and bool(lay_720.get("ok", false)),
		"Upright Hearthfolk UiSkin overlay fits cleanly inside 1280x720 (0 clipping, 0 rotation)",
		"rect=%s upright=%s btns=%s" % [lay_720.get("rect"), lay_720.get("upright"), lay_720.get("buttons_inside")])

	var lay_1080 := act.check_modal_layout_bounds(Vector2(1920.0, 1080.0))
	await render_frames(2)
	lay_1080 = act.check_modal_layout_bounds(Vector2(1920.0, 1080.0))
	gate("G30", act.get_modal_skin_id() == "hearthfolk" and bool(lay_1080.get("ok", false)),
		"Upright Hearthfolk UiSkin overlay fits cleanly inside 1920x1080 (0 clipping, 0 rotation)",
		"rect=%s upright=%s btns=%s" % [lay_1080.get("rect"), lay_1080.get("upright"), lay_1080.get("buttons_inside")])
	sc.action_close_inn_activity()
	await render_frames(2)

	# ==========================================================================
	# Part 6: Save/Load Round-Trip, 0-Orphan Teardown & Bit-Identical Digest (G31..G36)
	# ==========================================================================
	print("-- Part 6: Save/Load Round-Trip, 0-Orphan Teardown & Digest (G31-G36)")

	var snap_raw := act.export_state_dict()
	var digest_before := act.state_digest()
	var json_str := DeterministicRng.canonical_json(snap_raw, true)
	var parsed := DeterministicRng.parse_json_safe(json_str)
	var clone_act: InnHearthActivities = ActivitiesT.new(0x5EED)
	clone_act.build_stations(null, false)
	var imp_ok := bool(parsed.get("ok", false)) and clone_act.import_state_dict(parsed["value"] as Dictionary)
	var digest_after := clone_act.state_digest()
	gate("G31", imp_ok and digest_before == digest_after
		and clone_act.get_slot_silver(0) == act.get_slot_silver(0)
		and clone_act.get_slot_silver(1) == act.get_slot_silver(1),
		"JSON-safe export_state_dict()/import_state_dict() round-trip matches exact digest & multi-slot state",
		"imp=%s match=%s digest=%s" % [str(imp_ok), str(digest_before == digest_after), digest_after.left(16)])

	# G32: Full InnEvening._serialize_inn_state / _restore_inn_state round-trip via _InnSaveAdapter
	var inn_snap: Dictionary = sc._serialize_inn_state()
	var saved_silver_0 := act.get_slot_silver(0)
	var saved_gw_0 := int(act.get_slot_state(0)["regulars_goodwill"])
	# Mutate live state, then restore snapshot!
	act.perform_action("taproom_hearth", "order_spiced_ale", 0)
	var mutated_silver := act.get_slot_silver(0)
	var restore_res: Dictionary = sc._restore_inn_state(inn_snap)
	gate("G32", bool(restore_res.get("ok", false))
		and mutated_silver == saved_silver_0 - ActivitiesT.PRICE_SPICED_ALE
		and act.get_slot_silver(0) == saved_silver_0
		and int(act.get_slot_state(0)["regulars_goodwill"]) == saved_gw_0
		and act.state_digest() == digest_before,
		"InnEvening _InnSaveAdapter save/load restores exact InnHearthActivities state & digest",
		"mutated=%d restored=%d match=%s" % [mutated_silver, act.get_slot_silver(0), str(act.state_digest() == digest_before)])

	# G33: Invalid snapshot safely rejected (returns false without mutating live state)
	var bad_imp := clone_act.import_state_dict({"format": "wrong_format/99", "schema_version": 99})
	gate("G33", not bad_imp and clone_act.state_digest() == digest_after,
		"Invalid import_state_dict() safely returns false without corrupting state")
	clone_act.prepare_for_teardown()
	clone_act.free()

	digest_payload = {
		"positions": pos_summary,
		"slot0_final": act.get_slot_state(0),
		"slot1_final": act.get_slot_state(1),
		"activities_digest": digest_before,
		"knucklebones_6_hands": outcomes_a,
		"quest_accepted_s0": String(q_entry0.get("quest_id", "")),
		"quest_accepted_s1": String(q_entry1_after.get("quest_id", "")),
		"skin_id": act.get_modal_skin_id(),
	}

	# G34: Zero orphan nodes after full InnEvening teardown
	await _teardown_scene(sc)
	await render_frames(4)
	var orphans_after_inn := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var inn_orphan_delta := orphans_after_inn - orphans_initial
	gate("G34", inn_orphan_delta <= 0, "Zero leaked orphan nodes after full InnEvening teardown",
		"before=%d after=%d delta=%d" % [orphans_initial, orphans_after_inn, inn_orphan_delta])

	# G35: Standalone InnHearthActivities lifecycle leaves exact 0 orphan node delta
	var orphans_st_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var st_node: InnHearthActivities = ActivitiesT.new(0x5EED)
	root.add_child(st_node)
	st_node.build_stations(null, true)
	st_node.register_slot(0)
	st_node.open_activity("taproom_hearth", 0)
	st_node.perform_action("taproom_hearth", "order_spiced_ale", 0)
	await render_frames(2)
	st_node.prepare_for_teardown()
	root.remove_child(st_node)
	st_node.free()
	await render_frames(3)
	var orphans_st_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var st_orphan_delta := orphans_st_after - orphans_st_before
	gate("G35", st_orphan_delta == 0, "Standalone InnHearthActivities mount/open/teardown leaves exact 0 orphan nodes",
		"before=%d after=%d delta=%d" % [orphans_st_before, orphans_st_after, st_orphan_delta])

	# G36: Deterministic SHA-256 WAVE8_INN_ACTIVITIES_DIGEST
	var digest := DeterministicRng.hash_variant(digest_payload)
	gate("G36", digest.length() == 64 and failed == 0, "Deterministic SHA-256 WAVE8_INN_ACTIVITIES_DIGEST computed",
		digest.left(16) + "...")
	print("WAVE8_INN_ACTIVITIES_DIGEST=%s" % digest)
	print("WAVE8 INN ACTIVITIES SUITE: %s (%d/%d gates passed, %d failed)" % ["PASS" if failed == 0 else "FAIL", passed, passed + failed, failed])
	quit(failed)
