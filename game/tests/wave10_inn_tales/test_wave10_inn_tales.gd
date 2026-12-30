extends SceneTree
## Wave 10B — Sunken Flagon Inn Travelling Peddler, Hearth Skald & Guest-Book Chest
## Comprehensive Headless Gate Suite (38 Gates).
##
## Run twice consecutively and assert bit-identical WAVE10_INN_TALES_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/wave10_inn_tales/test_wave10_inn_tales.gd
## Exit code = number of failed gates (0 = PASS).

const SCENE_PATH := "res://scenes/inn/inn_evening.tscn"
const InnT := preload("res://scenes/inn/inn_evening.gd")
const TalesGearT := preload("res://scenes/inn/inn_patron_tales_and_gear.gd")
const ActivitiesT := preload("res://scenes/inn/inn_hearth_activities.gd")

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
	print("== WAVE 10B SUNKEN FLAGON INN PEDDLER, SKALD & GUEST-BOOK SUITE (38 GATES)")

	await render_frames(3)
	var orphans_initial := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var sc: Node = load(SCENE_PATH).instantiate()
	sc.local_preset = "sellsword"
	sc.auto_save_timer_enabled = false
	root.add_child(sc)
	await frames(16)
	while not sc.mview.stream.complete():
		await frames(5)
	await render_frames(3)

	var tg: InnPatronTalesAndGear = sc.patron_tales_gear as InnPatronTalesAndGear
	var act: InnHearthActivities = sc.hearth_activities as InnHearthActivities
	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor

	# ==========================================================================
	# Part 1: Live Boot, Grounded Placement, Clearances & Source Hygiene (G01..G07)
	# ==========================================================================
	print("-- Part 1: Live InnEvening Boot, Grounded Landmarks & Clearances (G01-G07)")

	var positions: Dictionary = sc.get_inn_tales_gear_positions()
	var w8_positions: Dictionary = sc.get_inn_activity_positions()
	var boot_mood: StringName = sc.world_hud.current_music_mood() if sc.world_hud != null else &""
	var has_all_3 := tg != null and tg.station_count() == 3 \
		and positions.has("inn_peddler_pack") and positions.has("inn_hearth_skald") and positions.has("inn_guestbook_chest")
	gate("G01", has_all_3 and boot_mood == &"tavern_hearth",
		"Live InnEvening mounts all 3 Wave 10B landmarks & preserves tavern_hearth boot music mood",
		"stations=%s boot_mood=%s" % [positions.keys(), String(boot_mood)])

	var floor_y: float = (sc.vpos(Vector3(200.0, float(DungeonBuilder.FY), 450.0)) as Vector3).y
	var lo_w: Vector3 = sc.vpos(Vector3(DungeonInn.LO))
	var hi_w: Vector3 = sc.vpos(Vector3(DungeonInn.HI))
	var all_grounded := true
	var all_inside := true
	var pos_summary := {}
	for sid: String in TalesGearT.STATION_ORDER:
		var wp: Vector3 = positions.get(sid, Vector3.INF) as Vector3
		var gy_ok := wp.is_finite() and absf(wp.y - floor_y) < 0.01
		var in_ok := wp.x > lo_w.x + 0.3 and wp.x < hi_w.x - 0.3 and wp.z > lo_w.z + 0.25 and wp.z < hi_w.z - 0.3
		all_grounded = all_grounded and gy_ok
		all_inside = all_inside and in_ok
		pos_summary[sid] = [snappedf(wp.x, 0.01), snappedf(wp.y, 0.01), snappedf(wp.z, 0.01)]
	gate("G02", all_grounded and all_inside, "All 3 Wave 10B landmarks sit flush on taproom floor strictly inside Sunken Flagon",
		"floor_y=%.2f pos=%s" % [floor_y, pos_summary])

	var spawn_w: Vector3 = sc.vpos(InnT.SPAWN_V)
	var door_in_w: Vector3 = sc.vpos(InnT.DOOR_IN_V)
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	var min_spawn_d := INF
	var min_door_d := INF
	var min_marta_d := INF
	var min_npc_d := INF
	for sid: String in TalesGearT.STATION_ORDER:
		var wp: Vector3 = positions[sid] as Vector3
		min_spawn_d = minf(min_spawn_d, Vector2(wp.x - spawn_w.x, wp.z - spawn_w.z).length())
		min_door_d = minf(min_door_d, Vector2(wp.x - door_in_w.x, wp.z - door_in_w.z).length())
		min_marta_d = minf(min_marta_d, Vector2(wp.x - marta.global_position.x, wp.z - marta.global_position.z).length())
		for nid: int in b.npcs:
			var npc_a: RigActor = b.npcs[nid]
			if absf(npc_a.global_position.y - floor_y) > 1.0:
				continue
			min_npc_d = minf(min_npc_d, Vector2(wp.x - npc_a.global_position.x, wp.z - npc_a.global_position.z).length())
	gate("G03", min_spawn_d >= 4.0 and min_door_d >= 2.2 and min_marta_d >= 3.2 and min_npc_d >= 1.5,
		"All landmarks strictly clear of player spawn, entrance, Marta behind bar & all seated regulars",
		"spawn=%.2fm door=%.2fm marta=%.2fm min_npc=%.2fm" % [min_spawn_d, min_door_d, min_marta_d, min_npc_d])

	var butt_w: Vector3 = sc.vpos(Vector3(InnT.BUTT) + Vector3(5.5, 0.0, 5.5))
	var well_w: Vector3 = sc.vpos(Vector3(InnT.WELL_LO) + Vector3(5.5, 0.0, 5.5))
	var stair_w: Vector3 = sc.vpos(InnT.STAIR_FOOT_V)
	var min_prop_d := INF
	var min_w8_d := INF
	var min_pair_d := INF
	for i in TalesGearT.STATION_ORDER.size():
		var wp_i: Vector3 = positions[TalesGearT.STATION_ORDER[i]] as Vector3
		for pw: Vector3 in [butt_w, well_w, stair_w]:
			min_prop_d = minf(min_prop_d, Vector2(wp_i.x - pw.x, wp_i.z - pw.z).length())
		for w8_id: String in ActivitiesT.STATION_ORDER:
			var w8_p: Vector3 = w8_positions[w8_id] as Vector3
			min_w8_d = minf(min_w8_d, Vector2(wp_i.x - w8_p.x, wp_i.z - w8_p.z).length())
		for j in range(i + 1, TalesGearT.STATION_ORDER.size()):
			var wp_j: Vector3 = positions[TalesGearT.STATION_ORDER[j]] as Vector3
			min_pair_d = minf(min_pair_d, Vector2(wp_i.x - wp_j.x, wp_i.z - wp_j.z).length())
	gate("G04", min_prop_d >= 1.4 and min_w8_d >= 2.0 and min_pair_d >= 2.2,
		"All landmarks clear of water butt, NW well, stair foot, ALL 3 Wave 8C stations & pairwise separated",
		"min_prop=%.2fm min_w8=%.2fm min_pair=%.2fm" % [min_prop_d, min_w8_d, min_pair_d])

	# G05: Proximity targeting & canonical `interact` opens Peddler's Pack
	var ped_pos: Vector3 = positions["inn_peddler_pack"] as Vector3
	_place_and_look(sc, a, ped_pos + Vector3(-1.35, 0.08, -1.15), ped_pos + Vector3(0.0, 0.85, 0.0))
	await frames(4)
	await render_frames(2)
	var inter: Dictionary = sc.interaction()
	var inter_ev := InputEventAction.new()
	inter_ev.action = &"interact"
	inter_ev.pressed = true
	sc._unhandled_input(inter_ev)
	await render_frames(2)
	var opened_via_interact: bool = sc.is_inn_tales_gear_open() and tg.active_station_id() == "inn_peddler_pack"
	sc.action_close_inn_tales_gear()
	await render_frames(2)
	gate("G05", String(inter.get("kind", "")) == "inn_tales_gear"
		and String(inter.get("station_id", "")) == "inn_peddler_pack"
		and opened_via_interact,
		"Proximity interaction() targets Wave 10B landmark & canonical `interact` opens its overlay",
		"inter=%s opened=%s" % [inter.get("station_id", ""), str(opened_via_interact)])

	# G06: Source hygiene audit on inn_patron_tales_and_gear.gd
	var src_text := FileAccess.get_file_as_string("res://scenes/inn/inn_patron_tales_and_gear.gd")
	var src_clean := true
	var bad_hits: Array[String] = []
	var forbidden_tokens: Array[String] = [
		"randf(", "randi(", "RandomNumberGenerator",
		"var_to_bytes", "store_var",
		"KEY" + "_", "MOUSE_" + "BUTTON_",
	]
	for line_raw: String in src_text.split("\n"):
		var s := line_raw.strip_edges()
		if s.begins_with("#"):
			continue
		for tok: String in forbidden_tokens:
			if s.contains(tok):
				src_clean = false
				bad_hits.append(tok)
	gate("G06", src_clean, "Source hygiene: 0 raw RNG, 0 var_to_bytes/store_var, 0 raw key/mouse tokens",
		"hits=%s" % [bad_hits])

	# G07: Live CaravanRouteSim + FestivalTourneySim primed with >2^53 caravan_id
	var car_id := tg._peddler_caravan_id
	gate("G07", tg.caravan_sim != null and tg.festival_sim != null
		and car_id > RealmRng.MAX_JSON_SAFE_INT
		and int(sc.item_ledger.slot_state(0).get("coin", -1)) == 45,
		"Live CaravanRouteSim (>2^53 caravan_id) & FestivalTourneySim primed without altering boot purse",
		"caravan_id=0x%s boot_silver=%d" % [RealmRng.to_hex64(car_id), int(sc.item_ledger.slot_state(0).get("coin", -1))])

	# ==========================================================================
	# Part 2: Station 1 — Travelling Peddler's Pack & Curio Trunk (G08..G13)
	# ==========================================================================
	print("-- Part 2: Travelling Peddler's Pack & Curio Trunk (G08-G13)")

	tg.register_slot(1, {"display_name": "Co-op Companion", "starting_silver": 45, "starting_curios": 3})
	var s0_start := tg.get_slot_silver(0)
	var s1_start := tg.get_slot_silver(1)

	var flint_res := tg.perform_action("inn_peddler_pack", "buy_flint_tinder", 0)
	var s0_after_flint := tg.get_slot_silver(0)
	var comms0_f: Dictionary = sc.item_ledger.slot_state(0).get("commodities", {}) as Dictionary
	gate("G08", bool(flint_res.get("ok", false))
		and s0_after_flint == s0_start - TalesGearT.PRICE_FLINT_TINDER
		and int(sc.item_ledger.slot_state(0).get("coin", -1)) == s0_after_flint
		and comms0_f.has("peddler_flint_tinder_kit|dry|fine")
		and bool(flint_res.get("caravan_trade_ok", false))
		and "ui_coin_clink" in (flint_res.get("cues", []) as Array)
		and "page_turn" in (flint_res.get("cues", []) as Array),
		"Buy Flint-and-Tinder Kit (-4s) syncs purse & ItemLedger, logs CaravanRouteSim trade & SFX",
		"silver=%d->%d caravan_ok=%s" % [s0_start, s0_after_flint, str(flint_res.get("caravan_trade_ok", false))])

	var cloak_res := tg.perform_action("inn_peddler_pack", "buy_cloak_patch", 0)
	var s0_after_cloak := tg.get_slot_silver(0)
	var comms0_c: Dictionary = sc.item_ledger.slot_state(0).get("commodities", {}) as Dictionary
	gate("G09", bool(cloak_res.get("ok", false))
		and s0_after_cloak == s0_after_flint - TalesGearT.PRICE_CLOAK_PATCH
		and int(sc.item_ledger.slot_state(0).get("coin", -1)) == s0_after_cloak
		and comms0_c.has("peddler_waxed_cloak_patch|dry|fine")
		and int(cloak_res.get("warmth_pct", 0)) > 78
		and bool(cloak_res.get("caravan_trade_ok", false)),
		"Buy Waxed Travel Cloak Patch (-7s) syncs ItemLedger, warmth boost & CaravanRouteSim",
		"silver=%d->%d warmth=%d%%" % [s0_after_flint, s0_after_cloak, int(cloak_res.get("warmth_pct", 0))])

	var oil_res := tg.perform_action("inn_peddler_pack", "buy_torch_oil", 0)
	var s0_after_oil := tg.get_slot_silver(0)
	var comms0_o: Dictionary = sc.item_ledger.slot_state(0).get("commodities", {}) as Dictionary
	gate("G10", bool(oil_res.get("ok", false))
		and s0_after_oil == s0_after_cloak - TalesGearT.PRICE_TORCH_OIL
		and int(sc.item_ledger.slot_state(0).get("coin", -1)) == s0_after_oil
		and comms0_o.has("peddler_vault_torch_oil|dry|fine")
		and bool(oil_res.get("caravan_trade_ok", false)),
		"Buy Vault Torch-Oil Vial (-6s) syncs ItemLedger & CaravanRouteSim",
		"silver=%d->%d" % [s0_after_cloak, s0_after_oil])

	var sell1 := tg.perform_action("inn_peddler_pack", "sell_road_curio", 0)
	var s0_after_sell := tg.get_slot_silver(0)
	# Exhaust remaining curios on dedicated slot 3 to verify clean refusal at 0 curios
	tg.register_slot(3, {"display_name": "Curio Tester", "starting_silver": 10, "starting_curios": 1})
	var sell3_ok := tg.perform_action("inn_peddler_pack", "sell_road_curio", 3)
	var sell3_empty := tg.perform_action("inn_peddler_pack", "sell_road_curio", 3)
	gate("G11", bool(sell1.get("ok", false))
		and s0_after_sell == s0_after_oil + TalesGearT.SELL_CURIO_SILVER
		and int(sc.item_ledger.slot_state(0).get("coin", -1)) == s0_after_sell
		and int(sell1.get("curios_remaining", -1)) == 2
		and bool(sell3_ok.get("ok", false))
		and not bool(sell3_empty.get("ok", true))
		and String(sell3_empty.get("error", "")) == "no_road_curios",
		"Sell Found Road Curio (+9s) credits purse & ItemLedger and refuses cleanly when out of curios",
		"silver=%d->%d curios_left=%d empty_err=%s" % [s0_after_oil, s0_after_sell, int(sell1.get("curios_remaining", -1)), String(sell3_empty.get("error", ""))])

	# G12: Insufficient silver refusal on broke Slot 2
	tg.register_slot(2, {"display_name": "Penniless Wayfarer", "starting_silver": 3, "starting_curios": 0})
	var broke_res := tg.perform_action("inn_peddler_pack", "buy_flint_tinder", 2)
	gate("G12", not bool(broke_res.get("ok", true))
		and String(broke_res.get("error", "")) == "insufficient_silver"
		and tg.get_slot_silver(2) == 3,
		"Insufficient silver cleanly refuses Peddler purchase without negative purse",
		"err=%s silver=%d" % [broke_res.get("error", ""), tg.get_slot_silver(2)])

	# G13: Slot 0 vs Slot 1 Peddler isolation
	var st1_ped := tg.get_slot_state(1)
	var kit1: Dictionary = st1_ped["kit"] as Dictionary
	var comms1: Dictionary = sc.item_ledger.slot_state(1).get("commodities", {}) as Dictionary
	gate("G13", tg.get_slot_silver(1) == s1_start
		and int(st1_ped.get("peddler_purchases", -1)) == 0
		and int(st1_ped.get("curios_sold", -1)) == 0
		and int(st1_ped.get("road_curios", -1)) == 3
		and int(kit1.get("flint_tinder", -1)) == 0
		and comms1.is_empty(),
		"Peddler strict Slot 0 vs Slot 1 isolation (0 bleed across purse, kit, curios & ItemLedger)",
		"slot1_silver=%d slot1_curios=%d" % [tg.get_slot_silver(1), int(st1_ped.get("road_curios", -1))])

	# ==========================================================================
	# Part 3: Station 2 — The Hearthside Skald's Stool & Harp (G14..G18)
	# ==========================================================================
	print("-- Part 3: The Hearthside Skald's Stool & Harp (G14-G18)")

	var rum_pre_skald: int = sc.quest_log.get_rumors(0).size()
	var vault_res := tg.perform_action("inn_hearth_skald", "request_sunken_vault_ballad", 0)
	var vault_bid := int(vault_res.get("ballad_id", 0))
	var vault_mr: Dictionary = vault_res.get("music_receipt", {}) as Dictionary
	gate("G14", bool(vault_res.get("ok", false))
		and vault_bid > RealmRng.MAX_JSON_SAFE_INT
		and String(vault_res.get("lore_hint", "")).length() > 20
		and int(vault_res.get("morale_bonus", 0)) == 14
		and bool(vault_mr.get("applied_to_director", false))
		and String(vault_mr.get("director_state", "")) == "tavern_hearth"
		and sc.quest_log.get_rumors(0).size() == rum_pre_skald + 1,
		"Request Ballad of the Sunken Vault mints >2^53 FestivalSim ballad, adds lore & tavern_hearth swell",
		"ballad_id=0x%s mood=%s" % [RealmRng.to_hex64(vault_bid), String(vault_mr.get("director_state", ""))])

	var harv_res := tg.perform_action("inn_hearth_skald", "request_belorgard_harvest_air", 0)
	var harv_mr: Dictionary = harv_res.get("music_receipt", {}) as Dictionary
	gate("G15", bool(harv_res.get("ok", false))
		and int(harv_res.get("regulars_mood_bonus", 0)) == 15
		and int(harv_res.get("morale_bonus", 0)) == 26
		and String(harv_res.get("verse", "")).length() > 20
		and bool(harv_mr.get("applied_to_director", false)),
		"Request Belorgard Harvest Air lifts regulars' mood (+15), morale & hearth swell",
		"mood_bonus=%d morale=%d" % [int(harv_res.get("regulars_mood_bonus", 0)), int(harv_res.get("morale_bonus", 0))])

	var toasts_pre_chorus: int = sc.notice_feed.get_toasts(0).size() + sc.notice_feed.get_pending_toasts(0).size()
	var board_pre_chorus: int = sc.notice_feed.get_notice_board(0, int(b.store.settlement_id)).size()
	var chorus_res := tg.perform_action("inn_hearth_skald", "lead_dusk_drinking_chorus", 0)
	var chorus_mr: Dictionary = chorus_res.get("music_receipt", {}) as Dictionary
	var toasts_post_chorus: int = sc.notice_feed.get_toasts(0).size() + sc.notice_feed.get_pending_toasts(0).size()
	var board_post_chorus: int = sc.notice_feed.get_notice_board(0, int(b.store.settlement_id)).size()
	var director_mood_after: StringName = sc.world_hud.current_music_mood()
	gate("G16", bool(chorus_res.get("ok", false))
		and bool(chorus_mr.get("applied_to_director", false))
		and director_mood_after == &"victory_flourish"
		and toasts_post_chorus > toasts_pre_chorus
		and board_post_chorus > board_pre_chorus
		and String(chorus_res.get("chorus_verse", "")) != "" and not String(chorus_res.get("chorus_verse", "")).contains("#"),
		"Lead Dusk Drinking Chorus triggers live victory_flourish on AdaptiveMusicDirector & posts Chronicle verse",
		"director_mood=%s board=%d->%d" % [String(director_mood_after), board_pre_chorus, board_post_chorus])

	# G17: Skald strict Slot 0 vs Slot 1 isolation
	var sk1: Dictionary = tg.get_slot_state(1)["skald"] as Dictionary
	var toasts_s1: int = sc.notice_feed.get_toasts(1).size() + sc.notice_feed.get_pending_toasts(1).size()
	gate("G17", int(sk1.get("ballads_heard", -1)) == 0
		and int(sk1.get("harvest_airs_heard", -1)) == 0
		and int(sk1.get("choruses_led", -1)) == 0
		and int(sk1.get("morale_bonus", -1)) == 0
		and int(sk1.get("regulars_mood_bonus", -1)) == 0
		and toasts_s1 == 0
		and sc.quest_log.get_rumors(1).is_empty(),
		"Hearth Skald strict Slot 0 vs Slot 1 isolation (0 bleed across verses, mood, rumours & NoticeFeed)",
		"slot1_ballads=%d slot1_toasts=%d" % [int(sk1.get("ballads_heard", -1)), toasts_s1])

	# G18: Deterministic standalone Skald & Peddler replay parity
	var rep_a: InnPatronTalesAndGear = TalesGearT.new(0x5EED)
	var rep_b: InnPatronTalesAndGear = TalesGearT.new(0x5EED)
	rep_a.build_stations(null, false)
	rep_b.build_stations(null, false)
	rep_a.register_slot(0, {"starting_silver": 60})
	rep_b.register_slot(0, {"starting_silver": 60})
	var ra1 := rep_a.perform_action("inn_hearth_skald", "request_sunken_vault_ballad", 0)
	var ra2 := rep_a.perform_action("inn_hearth_skald", "lead_dusk_drinking_chorus", 0)
	var rb1 := rep_b.perform_action("inn_hearth_skald", "request_sunken_vault_ballad", 0)
	var rb2 := rep_b.perform_action("inn_hearth_skald", "lead_dusk_drinking_chorus", 0)
	var replay_digest := rep_a.state_digest()
	gate("G18", int(ra1.get("ballad_id", 0)) == int(rb1.get("ballad_id", -1))
		and String(ra2.get("chorus_verse", "")) == String(rb2.get("chorus_verse", "x"))
		and replay_digest == rep_b.state_digest(),
		"Standalone Skald replay with identical seed is 100% bit-deterministic",
		"digest=%s" % replay_digest.left(16))
	rep_a.prepare_for_teardown()
	rep_b.prepare_for_teardown()
	rep_a.free()
	rep_b.free()

	# ==========================================================================
	# Part 4: Station 3 — The Flagon Guest-Book & Wayfarer Chest (G19..G23)
	# ==========================================================================
	print("-- Part 4: The Flagon Guest-Book & Wayfarer Chest (G19-G23)")

	var sign0_a := tg.perform_action("inn_guestbook_chest", "sign_guestbook", 0)
	var sign0_b := tg.perform_action("inn_guestbook_chest", "sign_guestbook", 0, {"inscription": "Dry boots by the stairs; lantern oil packed for the vault."})
	var eid0_a := int(sign0_a.get("entry_id", 0))
	var eid0_b := int(sign0_b.get("entry_id", 0))
	gate("G19", bool(sign0_a.get("ok", false)) and bool(sign0_b.get("ok", false))
		and eid0_a > RealmRng.MAX_JSON_SAFE_INT
		and eid0_b > RealmRng.MAX_JSON_SAFE_INT
		and eid0_a != eid0_b
		and int((tg.get_slot_state(0)["guestbook"] as Dictionary)["entry_seq"]) == 2,
		"Sign Guest-Book mints strictly >2^53 lossless $i64 registry entry IDs per signing",
		"id1=0x%s id2=0x%s" % [RealmRng.to_hex64(eid0_a), RealmRng.to_hex64(eid0_b)])

	var sign1_a := tg.perform_action("inn_guestbook_chest", "sign_guestbook", 1)
	var eid1_a := int(sign1_a.get("entry_id", 0))
	var gb0_entries: Array = (tg.get_slot_state(0)["guestbook"] as Dictionary)["entries"] as Array
	var gb1_entries: Array = (tg.get_slot_state(1)["guestbook"] as Dictionary)["entries"] as Array
	gate("G20", bool(sign1_a.get("ok", false))
		and eid1_a > RealmRng.MAX_JSON_SAFE_INT
		and eid1_a != eid0_a and eid1_a != eid0_b
		and gb0_entries.size() == 2 and gb1_entries.size() == 1,
		"Guest-Book signing is collision-free & strictly isolated across Slot 0 vs Slot 1",
		"slot0_n=%d slot1_n=%d slot1_id=0x%s" % [gb0_entries.size(), gb1_entries.size(), RealmRng.to_hex64(eid1_a)])

	var stash_res := tg.perform_action("inn_guestbook_chest", "inspect_wayfarer_stash", 0)
	var stash_kit: Dictionary = stash_res.get("kit", {}) as Dictionary
	gate("G21", bool(stash_res.get("ok", false))
		and int(stash_res.get("inspections", 0)) == 1
		and int(stash_kit.get("flint_tinder", 0)) == 1
		and int(stash_kit.get("cloak_patch", 0)) == 1
		and int(stash_kit.get("torch_oil", 0)) == 1
		and float(stash_res.get("encumbrance_kg", 0.0)) > 0.5
		and int(stash_res.get("guestbook_count", 0)) == 2,
		"Inspect Wayfarer Stash & Kit reports accurate live gear, curios, encumbrance & guestbook count",
		"kg=%.2f stacks=%d" % [float(stash_res.get("encumbrance_kg", 0.0)), int(stash_res.get("commodity_stacks", 0))])

	# Drain live actor stamina slightly before Hearth Rest to prove live vitals restoration!
	a.vitals.stamina = 42.0
	var toasts_pre_rest: int = sc.notice_feed.get_toasts(0).size() + sc.notice_feed.get_pending_toasts(0).size()
	var rest_res := tg.perform_action("inn_guestbook_chest", "rest_until_first_light", 0)
	var toasts_post_rest: int = sc.notice_feed.get_toasts(0).size() + sc.notice_feed.get_pending_toasts(0).size()
	gate("G22", bool(rest_res.get("ok", false))
		and int(rest_res.get("warmth_pct", 0)) == 100
		and int(rest_res.get("stamina_pct", 0)) == 100
		and bool(rest_res.get("actor_vitals_restored", false))
		and is_equal_approx(a.vitals.stamina, a.vitals.max_stamina)
		and toasts_post_rest > toasts_pre_rest,
		"Rest by Hearth Until First Light restores 100% warmth/stamina, live RigActor vitals & morning toast",
		"stamina=%.1f/%.1f toasts=%d->%d" % [a.vitals.stamina, a.vitals.max_stamina, toasts_pre_rest, toasts_post_rest])

	var gb1_st: Dictionary = tg.get_slot_state(1)["guestbook"] as Dictionary
	gate("G23", int(gb1_st.get("hearth_rests", -1)) == 0
		and int(gb1_st.get("stash_inspections", -1)) == 0
		and int(gb1_st.get("warmth_pct", -1)) == 78,
		"Guest-Book & Hearth Rest strict Slot 0 vs Slot 1 isolation",
		"slot1_rests=%d slot1_warmth=%d%%" % [int(gb1_st.get("hearth_rests", -1)), int(gb1_st.get("warmth_pct", -1))])

	# ==========================================================================
	# Part 5: Modal Cleanliness, Mutual Exclusion & Upright Hearthfolk UiSkin (G24..G32)
	# ==========================================================================
	print("-- Part 5: Modal Hygiene, Mutual Exclusion & Hearthfolk UiSkin Layout (G24-G32)")

	var open_res: Dictionary = sc.action_open_inn_tales_gear("inn_peddler_pack", 0)
	await render_frames(3)
	var prompt_lbl: Label = sc.hud.get("_prompt")
	var cross_ctrl: Control = sc.hud.get("_cross")
	var horizon_panel: PanelContainer = sc.hud.get("_horizon_panel")
	gate("G24", bool(open_res.get("ok", false)) and sc.is_inn_tales_gear_open()
		and not pc.input_enabled
		and not prompt_lbl.visible and prompt_lbl.text == ""
		and not cross_ctrl.visible and not horizon_panel.visible
		and BarkLabel._all_hidden,
		"Opening Tales & Gear hides HUD prompt/crosshair/horizon, blocks movement & suppresses BarkLabel",
		"open=%s input=%s barks_hidden=%s" % [str(sc.is_inn_tales_gear_open()), str(pc.input_enabled), str(BarkLabel._all_hidden)])

	sc.action_open_inn_tales_gear("inn_hearth_skald", 0)
	await render_frames(2)
	var title_sk := String(tg._modal_title.text)
	sc.action_open_inn_tales_gear("inn_guestbook_chest", 0)
	await render_frames(2)
	var title_gb := String(tg._modal_title.text)
	gate("G25", title_sk.contains("Skald") and title_gb.contains("Guest-Book"),
		"Switching across all 3 landmarks updates overlay title, telemetry & actions cleanly",
		"skald='%s' guestbook='%s'" % [title_sk, title_gb])

	var insp_pre_btn := int((tg.get_slot_state(0)["guestbook"] as Dictionary)["stash_inspections"])
	var btn1 := tg.get_action_button(1)
	if btn1 != null:
		btn1.pressed.emit()
	await render_frames(2)
	var insp_post_btn := int((tg.get_slot_state(0)["guestbook"] as Dictionary)["stash_inspections"])
	gate("G26", btn1 != null and insp_post_btn == insp_pre_btn + 1,
		"Pressing live overlay action button executes landmark action & refreshes ledger",
		"inspections=%d->%d" % [insp_pre_btn, insp_post_btn])

	# G27: Canonical `pause` / Esc closes Tales & Gear WITHOUT opening PauseMenu & restores play
	var esc_ev := InputEventAction.new()
	esc_ev.action = &"pause"
	esc_ev.pressed = true
	sc._unhandled_input(esc_ev)
	await render_frames(3)
	gate("G27", not sc.is_inn_tales_gear_open() and not sc.menu.visible and pc.input_enabled and (not BarkLabel._all_hidden) and cross_ctrl.visible,
		"Canonical `pause`/Esc closes Tales & Gear cleanly without opening PauseMenu & restores HUD/barks",
		"open=%s menu=%s input=%s barks_hidden=%s" % [str(sc.is_inn_tales_gear_open()), str(sc.menu.visible), str(pc.input_enabled), str(BarkLabel._all_hidden)])

	# G28: Bidirectional mutual exclusion with Wave 8C InnHearthActivities!
	sc.action_open_inn_tales_gear("inn_peddler_pack", 0)
	await render_frames(2)
	var tg_open_1: bool = sc.is_inn_tales_gear_open()
	sc.action_open_inn_activity("taproom_hearth", 0)
	await render_frames(2)
	var w8_took_over: bool = sc.is_inn_activity_open() and not sc.is_inn_tales_gear_open()
	sc.action_open_inn_tales_gear("inn_hearth_skald", 0)
	await render_frames(2)
	var tg_took_over: bool = sc.is_inn_tales_gear_open() and not sc.is_inn_activity_open()
	sc.action_close_inn_tales_gear()
	await render_frames(2)
	gate("G28", tg_open_1 and w8_took_over and tg_took_over and not sc.is_inn_tales_gear_open() and not sc.is_inn_activity_open(),
		"Bidirectional mutual exclusion with Wave 8C InnHearthActivities")

	# G29: Mutual exclusion with DialoguePanel
	sc.action_open_inn_tales_gear("inn_peddler_pack", 0)
	await render_frames(2)
	var was_open_before_dlg: bool = sc.is_inn_tales_gear_open()
	sc.panel.show_response({
		"npc": marta.actor_id, "player": int(b.players[0].person),
		"speaker": "Marta Quillfeather", "speaker_culture": "hearthfolk",
		"lines": [{"who": marta.actor_id, "text": "Mind the peddler's straps by the kegs.", "kind": "greet"}],
		"menu": [{"id": "farewell", "label": "Farewell"}],
	})
	await render_frames(2)
	var closed_by_dlg: bool = not sc.is_inn_tales_gear_open() and sc.panel.visible
	sc.panel.close()
	await render_frames(2)
	gate("G29", was_open_before_dlg and closed_by_dlg,
		"Mutual exclusion: opening DialoguePanel auto-closes open Tales & Gear overlay")

	# G30: Mutual exclusion with PauseMenu & WorldHudOrchestrator screens
	sc.action_open_inn_tales_gear("inn_hearth_skald", 0)
	await render_frames(2)
	var was_open_before_pause: bool = sc.is_inn_tales_gear_open()
	sc.menu.open()
	await render_frames(2)
	var closed_by_pause: bool = not sc.is_inn_tales_gear_open() and sc.menu.visible
	sc.menu.close()
	await render_frames(2)
	sc.action_open_inn_tales_gear("inn_guestbook_chest", 0)
	await render_frames(2)
	sc.world_hud.toggle_screen(&"journal")
	await render_frames(2)
	var closed_by_whud: bool = not sc.is_inn_tales_gear_open() and sc.world_hud.is_screens_open()
	sc.world_hud.close_screens()
	await render_frames(2)
	gate("G30", was_open_before_pause and closed_by_pause and closed_by_whud,
		"Mutual exclusion: opening PauseMenu or WorldHudOrchestrator screen auto-closes Tales & Gear")

	# G31 & G32: Upright Hearthfolk UiSkin layout bounds at 1280x720 and 1920x1080
	sc.action_open_inn_tales_gear("inn_peddler_pack", 0)
	await render_frames(2)
	var lay_720 := tg.check_modal_layout_bounds(Vector2(1280.0, 720.0))
	await render_frames(2)
	lay_720 = tg.check_modal_layout_bounds(Vector2(1280.0, 720.0))
	gate("G31", tg.get_modal_skin_id() == "hearthfolk" and bool(lay_720.get("ok", false)),
		"Upright Hearthfolk UiSkin overlay fits cleanly inside 1280x720 (0 clipping, 0 rotation)",
		"rect=%s upright=%s btns=%s" % [lay_720.get("rect"), lay_720.get("upright"), lay_720.get("buttons_inside")])

	var lay_1080 := tg.check_modal_layout_bounds(Vector2(1920.0, 1080.0))
	await render_frames(2)
	lay_1080 = tg.check_modal_layout_bounds(Vector2(1920.0, 1080.0))
	gate("G32", tg.get_modal_skin_id() == "hearthfolk" and bool(lay_1080.get("ok", false)),
		"Upright Hearthfolk UiSkin overlay fits cleanly inside 1920x1080 (0 clipping, 0 rotation)",
		"rect=%s upright=%s btns=%s" % [lay_1080.get("rect"), lay_1080.get("upright"), lay_1080.get("buttons_inside")])
	sc.action_close_inn_tales_gear()
	await render_frames(2)

	# ==========================================================================
	# Part 6: Lossless $i64 Persistence, _InnSaveAdapter, 0-Orphan Teardown & Digest (G33..G38)
	# ==========================================================================
	print("-- Part 6: Lossless $i64 Persistence, _InnSaveAdapter, Teardown & Digest (G33-G38)")

	var snap_raw := tg.export_state_dict()
	var digest_before := tg.state_digest()
	var json_str := RealmRng.canonical_json(snap_raw, true)
	var parsed := RealmRng.parse_json_safe(json_str)
	var clone_tg: InnPatronTalesAndGear = TalesGearT.new(0x5EED)
	clone_tg.build_stations(null, false)
	var imp_ok := bool(parsed.get("ok", false)) and clone_tg.import_state_dict(parsed["value"] as Dictionary)
	var digest_after := clone_tg.state_digest()
	var clone_gb0: Array = (clone_tg.get_slot_state(0)["guestbook"] as Dictionary)["entries"] as Array
	var clone_eid0_a := int((clone_gb0[0] as Dictionary).get("entry_id", 0)) if clone_gb0.size() > 0 else 0
	var clone_eid0_b := int((clone_gb0[1] as Dictionary).get("entry_id", 0)) if clone_gb0.size() > 1 else 0
	gate("G33", imp_ok and digest_before == digest_after
		and clone_eid0_a == eid0_a and clone_eid0_b == eid0_b
		and clone_tg.get_slot_silver(0) == tg.get_slot_silver(0)
		and clone_tg.get_slot_silver(1) == tg.get_slot_silver(1),
		"Lossless $i64 JSON round-trip preserves exact >2^53 entry_ids, multi-slot state & digest",
		"imp=%s match=%s eid0=0x%s" % [str(imp_ok), str(digest_before == digest_after), RealmRng.to_hex64(clone_eid0_a)])

	# G34: Full InnEvening _InnSaveAdapter save/load round-trip
	var inn_snap: Dictionary = sc._serialize_inn_state()
	var saved_silver_0 := tg.get_slot_silver(0)
	var saved_gb_cnt := ((tg.get_slot_state(0)["guestbook"] as Dictionary)["entries"] as Array).size()
	# Mutate live state, then restore via _InnSaveAdapter!
	tg.perform_action("inn_peddler_pack", "buy_flint_tinder", 0)
	tg.perform_action("inn_guestbook_chest", "sign_guestbook", 0)
	var mutated_silver := tg.get_slot_silver(0)
	var restore_res: Dictionary = sc._restore_inn_state(inn_snap)
	var restored_gb_cnt := ((tg.get_slot_state(0)["guestbook"] as Dictionary)["entries"] as Array).size()
	gate("G34", bool(restore_res.get("ok", false))
		and mutated_silver == saved_silver_0 - TalesGearT.PRICE_FLINT_TINDER
		and tg.get_slot_silver(0) == saved_silver_0
		and restored_gb_cnt == saved_gb_cnt
		and tg.state_digest() == digest_before,
		"InnEvening _InnSaveAdapter save/load restores exact InnPatronTalesAndGear state & digest",
		"mutated=%d restored=%d gb=%d match=%s" % [mutated_silver, tg.get_slot_silver(0), restored_gb_cnt, str(tg.state_digest() == digest_before)])

	# G35: Invalid snapshot safely rejected without mutating state
	var bad_imp := clone_tg.import_state_dict({"format": "wrong_format/99", "schema_version": 99})
	gate("G35", not bad_imp and clone_tg.state_digest() == digest_after,
		"Invalid import_state_dict() safely returns false without corrupting state")
	clone_tg.prepare_for_teardown()
	clone_tg.free()

	digest_payload = {
		"positions": pos_summary,
		"slot0_final": tg.get_slot_state(0),
		"slot1_final": tg.get_slot_state(1),
		"tales_gear_digest": digest_before,
		"replay_digest": replay_digest,
		"eid0_a_hex": RealmRng.to_hex64(eid0_a),
		"eid0_b_hex": RealmRng.to_hex64(eid0_b),
		"eid1_a_hex": RealmRng.to_hex64(eid1_a),
		"vault_ballad_hex": RealmRng.to_hex64(vault_bid),
		"skin_id": tg.get_modal_skin_id(),
	}

	# G36: Zero leaked orphan nodes after full InnEvening teardown
	await _teardown_scene(sc)
	await render_frames(4)
	var orphans_after_inn := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var inn_orphan_delta := orphans_after_inn - orphans_initial
	gate("G36", inn_orphan_delta <= 0, "Zero leaked orphan nodes after full InnEvening teardown",
		"before=%d after=%d delta=%d" % [orphans_initial, orphans_after_inn, inn_orphan_delta])

	# G37: Standalone InnPatronTalesAndGear lifecycle leaves exact 0 orphan node delta
	var orphans_st_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var st_node: InnPatronTalesAndGear = TalesGearT.new(0x5EED)
	root.add_child(st_node)
	st_node.build_stations(null, true)
	st_node.register_slot(0)
	st_node.open_station("inn_peddler_pack", 0)
	st_node.perform_action("inn_peddler_pack", "buy_flint_tinder", 0)
	st_node.perform_action("inn_hearth_skald", "request_sunken_vault_ballad", 0)
	st_node.perform_action("inn_guestbook_chest", "sign_guestbook", 0)
	await render_frames(2)
	st_node.prepare_for_teardown()
	root.remove_child(st_node)
	st_node.free()
	await render_frames(3)
	var orphans_st_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var st_orphan_delta := orphans_st_after - orphans_st_before
	gate("G37", st_orphan_delta == 0, "Standalone InnPatronTalesAndGear mount/open/teardown leaves exact 0 orphan nodes",
		"before=%d after=%d delta=%d" % [orphans_st_before, orphans_st_after, st_orphan_delta])

	# G38: Deterministic SHA-256 WAVE10_INN_TALES_DIGEST
	var digest := RealmRng.hash_variant(digest_payload)
	gate("G38", digest.length() == 64 and failed == 0, "Deterministic SHA-256 WAVE10_INN_TALES_DIGEST computed",
		digest.left(16) + "...")
	print("WAVE10_INN_TALES_DIGEST=%s" % digest)
	print("WAVE10 INN TALES SUITE: %s (%d/%d gates passed, %d failed)" % ["PASS" if failed == 0 else "FAIL", passed, passed + failed, failed])
	quit(failed)
