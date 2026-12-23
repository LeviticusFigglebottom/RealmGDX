extends SceneTree
## Wave 8A Living Valley Road Encounters Verification Suite (36 Gates).
##
## Verifies end-to-end inside live LivingValley (booted via RealmLauncher):
##   1. Grounded mounting of all 3 Belorgard valley roadside encounters (`salt_caravan`,
##      `road_patrol`, `wandering_minstrel`), terrain clearance <= 0.15 m, non-overlap
##      against Wave 7 Activity Stations, Wave 5 Waystones, buildings & legacy anchors.
##   2. Deterministic patrol locomotion (`tick_encounters`) smoothly moves and turns
##      Hearthguard watchmen on grounded terrain with zero floating.
##   3. End-to-end live actions on all 3 encounters (Salt-Caravan trade/pelts/rumour/manifest,
##      Hearthguard Patrol threat report/bounty stipend/sighting/rally, Wandering Minstrel
##      ballad/Chronicle verse/road tale) with real SoundBank MP3s, NoticeFeed & AdaptiveMusicDirector.
##   4. Strict 2-player multi-slot isolation (Slot 0 vs Slot 1 zero cross-slot bleed).
##   5. Upright UiSkin overlay layout at 1280x720 and 1920x1080 (zero clipping, zero rotation),
##      canonical close/movement restoration, and full modal mutual exclusion.
##   6. Save/load state round-trip exact equality (standalone JSON $i64 AND live .rlmsav quick-save).
##   7. 0-orphan teardown delta, static hygiene check, and bit-identical SHA-256
##      `WAVE8_VALLEY_ENCOUNTERS_DIGEST` across runs.

const LauncherScript := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		var msg := "%s%s" % [label, (" — " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr("  [FAIL] " + msg)


func _render_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _remove_dir_recursive(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _dispatch_action(valley: LivingValley, action_name: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	valley._unhandled_input(ev)


## One fight won on the road, as WildEncounters._trace writes it when the last of them falls.
func _win_road_fight(s: ValleySession, id: int) -> void:
	WildEncounterLog.of(s).record(0, {"id": id, "kind": "highwaymen", "tick": 0, "road": "", "choice": "fight", "trace": "fought",
		"money_delta": 0, "text": "", "species": "", "count": 2, "where": "road"}, {})


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== WAVE 8A LIVING VALLEY ROAD ENCOUNTERS SUITE (36 GATES) ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("wave8_valley_encounters_test")
	_remove_dir_recursive(tmp_root)
	var prefs_dir := tmp_root.path_join("prefs")
	var saves_dir := tmp_root.path_join("saves")
	DirAccess.make_dir_recursive_absolute(prefs_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)

	var launcher: RealmLauncher = LauncherScript.new()
	launcher.name = "RealmLauncher"
	launcher.prefs_dir = prefs_dir
	launcher.saves_root = saves_dir
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	root.add_child(launcher)
	await _render_frames(4)

	# --------------------------------------------------------------------------
	# Section 1: Boot, Terrain Grounding & Spatial Non-Overlap
	# --------------------------------------------------------------------------
	print("\n== 1. LivingValley Boot, Terrain Grounding & Spatial Non-Overlap")
	var launch_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_VALLEY,
		"seed": 4242,
		"jump_in_year": 50,
		"enable_autosave": false,
		"show_legacy_kiosk_props": true,
		"slot": 0,
	})
	await _render_frames(4)
	await _physics_frames(2)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var phub: ValleyPillarHub = valley.pillar_hub if valley != null else null
	var ast: ValleyActivityStations = valley.activity_stations if valley != null else null
	var enc: ValleyRoadEncounters = valley.road_encounters if valley != null else null
	var nf: NoticeFeed = valley.session.notice_feed if (valley != null and valley.session != null) else null

	_ok(
		bool(launch_res.get("ok", false)) and valley != null and orch != null
		and phub != null and ast != null and enc != null and valley.sound_bank != null
		and nf != null and enc.encounter_count() == 3 and ast.station_count() == 6 and phub.waystone_count() == 5,
		"W8-01 LivingValley boots with 3 ValleyRoadEncounters alongside 6 Stations & 5 Waystones",
		"encounters=%d stations=%d waystones=%d settlement=%s" % [
			enc.encounter_count() if enc != null else 0,
			ast.station_count() if ast != null else 0,
			phub.waystone_count() if phub != null else 0,
			valley.session.settlement_name() if valley != null and valley.session != null else "none",
		]
	)

	var enc_list := enc.list_encounters()
	var enc_positions := valley.get_road_encounter_positions()
	var seen_ids: Array[String] = []
	var pos_ok := enc_list.size() == 3 and enc_positions.size() == 3
	for e: Dictionary in enc_list:
		var eid := String(e.get("id", ""))
		seen_ids.append(eid)
		var wp: Variant = e.get("world_pos")
		if not (wp is Vector3) or not (wp as Vector3).is_finite() or not enc_positions.has(eid):
			pos_ok = false
	_ok(
		pos_ok and seen_ids == ValleyRoadEncounters.ENCOUNTER_ORDER,
		"W8-02 All 3 roadside encounters expose finite positions & canonical IDs",
		"ids=%s" % str(seen_ids)
	)

	# Terrain height clearance check (abs(y - terrain_h) <= 0.15 m)
	var max_ground_err := 0.0
	for eid: String in ValleyRoadEncounters.ENCOUNTER_ORDER:
		var wp: Vector3 = enc_positions[eid] as Vector3
		var th := ValleyRoadEncounters.sample_terrain_y(valley.world, wp.x, wp.z)
		max_ground_err = maxf(max_ground_err, absf(wp.y - th))
	_ok(
		max_ground_err <= 0.15,
		"W8-03 All 3 road encounters grounded cleanly on live valley terrain (abs(y - h) <= 0.15m)",
		"max_err=%.4fm" % max_ground_err
	)

	# Non-overlap clearance vs Wave 7 stations, Wave 5 Waystones, sibling encounters & legacy anchors
	var min_st_dist := 999.0
	var min_ws_dist := 999.0
	var min_sib_dist := 999.0
	var min_anchor_dist := 999.0
	var st_list := ast.list_stations()
	var ws_list := phub.list_waystones()
	var legacy_keys: Array[String] = ["spawn_road", "tavern_door", "smithy_yard", "market_board", "granary_yard", "dungeon_portal", "cove_shore"]
	for i in enc_list.size():
		var pi: Vector3 = enc_list[i]["world_pos"] as Vector3
		for s: Dictionary in st_list:
			var ps: Vector3 = s["world_pos"] as Vector3
			min_st_dist = minf(min_st_dist, Vector2(pi.x - ps.x, pi.z - ps.z).length())
		for ws: Dictionary in ws_list:
			var pw: Vector3 = ws["world_pos"] as Vector3
			min_ws_dist = minf(min_ws_dist, Vector2(pi.x - pw.x, pi.z - pw.z).length())
		for j in range(i + 1, enc_list.size()):
			var pj: Vector3 = enc_list[j]["world_pos"] as Vector3
			min_sib_dist = minf(min_sib_dist, Vector2(pi.x - pj.x, pi.z - pj.z).length())
		for ak: String in legacy_keys:
			if valley.world.anchors.has(ak):
				var av: Vector3 = valley.world.world_pos(Vector3(valley.world.anchors[ak]))
				min_anchor_dist = minf(min_anchor_dist, Vector2(pi.x - av.x, pi.z - av.z).length())
	_ok(
		min_st_dist >= 4.0 and min_ws_dist >= 4.0 and min_sib_dist >= 4.0 and min_anchor_dist >= 4.0,
		"W8-04 Zero overlap vs 6 Wave 7 Stations, 5 Wave 5 Waystones, siblings & legacy anchors (>= 4.0m)",
		"min_st=%.2fm min_ws=%.2fm min_sib=%.2fm min_anchor=%.2fm" % [min_st_dist, min_ws_dist, min_sib_dist, min_anchor_dist]
	)

	# Open-air clearance check above encounter footprints (zero building/tree intrusion)
	var solid_hits := 0
	for e: Dictionary in enc_list:
		var vox: Vector3i = e["voxel"] as Vector3i
		for dz in range(-6, 7, 6):
			for dx in range(-6, 7, 6):
				if valley.world.volume.get_voxel(vox.x + dx, vox.y + 2, vox.z + dz) != 0:
					solid_hits += 1
	_ok(
		solid_hits == 0,
		"W8-05 All 3 roadside encounter footprints occupy clear open valley road/verge space (0 building hits)",
		"solid_hits=%d" % solid_hits
	)

	# Existing Wave 7 station & Wave 5 Waystone proximity interact regression check
	var orig_pos := valley.player_actor.global_position
	var spar_pos: Vector3 = ast.get_station("sparring_ring")["world_pos"] as Vector3
	valley.player_actor.global_position = spar_pos + Vector3(0.0, 0.1, 1.0)
	_dispatch_action(valley, &"interact")
	await _render_frames(1)
	var spar_opened := ast.is_modal_open() and ast.active_station_id() == "sparring_ring" and not valley.is_road_encounter_open()
	valley.action_close_activity_station(false)

	var ws_pos: Vector3 = phub.get_waystone("grand_guild_post")["world_pos"] as Vector3
	valley.player_actor.global_position = ws_pos + Vector3(0.0, 0.1, 1.0)
	_dispatch_action(valley, &"interact")
	await _render_frames(1)
	# UI overhaul: the waystone opens its interaction card, never the codex uninvited.
	var ws_opened := phub.is_card_open() and (not orch.is_codex_open()) and not valley.is_road_encounter_open()
	phub.close_card()
	valley.sync_modal_input_state(true)
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		spar_opened and ws_opened,
		"W8-06 Existing Wave 7 Activity Stations & Wave 5 Waystones `[E]` interact remain 100% intact"
	)

	# --------------------------------------------------------------------------
	# Section 2: Deterministic Grounded Patrol Locomotion
	# --------------------------------------------------------------------------
	print("\n== 2. Deterministic Grounded Hearthguard Patrol Locomotion")
	# Lock auto-tick to deterministic test stepping after verifying live _process ticked patrol > 4000ms
	var live_auto_ticked := enc._patrol_elapsed_ms != 4000
	enc.auto_tick_enabled = false
	enc.set_patrol_elapsed_ms(4000)
	var patrol_p0: Vector3 = enc.get_encounter("road_patrol")["world_pos"] as Vector3
	for _s in 15:
		enc.tick_encounters(0.1)
	var patrol_p1: Vector3 = enc.get_encounter("road_patrol")["world_pos"] as Vector3
	var moved_dist := Vector2(patrol_p1.x - patrol_p0.x, patrol_p1.z - patrol_p0.z).length()
	var patrol_ground_err1 := absf(patrol_p1.y - ValleyRoadEncounters.sample_terrain_y(valley.world, patrol_p1.x, patrol_p1.z))
	_ok(
		live_auto_ticked and moved_dist >= 0.6 and patrol_p1.is_finite() and patrol_ground_err1 <= 0.15,
		"W8-07 tick_encounters(dt) advances Hearthguard Patrol smoothly on grounded terrain",
		"auto_tick=%s moved=%.2fm ground_err=%.4fm" % [str(live_auto_ticked), moved_dist, patrol_ground_err1]
	)

	# Walk a full 16s patrol cycle (forward & reverse) and assert grounded + smooth turnaround
	var max_patrol_err := 0.0
	var min_z := 999.0
	var max_z := -999.0
	var headings_seen: Dictionary = {}
	for _step in 160:
		enc.tick_encounters(0.1)
		var pp: Vector3 = enc.get_encounter("road_patrol")["world_pos"] as Vector3
		var th := ValleyRoadEncounters.sample_terrain_y(valley.world, pp.x, pp.z)
		max_patrol_err = maxf(max_patrol_err, absf(pp.y - th))
		min_z = minf(min_z, pp.z)
		max_z = maxf(max_z, pp.z)
		headings_seen[int(round(rad_to_deg(enc._patrol_heading_rad)))] = true
	_ok(
		max_patrol_err <= 0.15 and (max_z - min_z) >= 4.5 and headings_seen.size() >= 2,
		"W8-08 Full forward/reverse patrol cycle stays grounded (<= 0.15m) & turns smoothly at endpoints",
		"span_z=%.2fm max_err=%.4fm headings=%s" % [max_z - min_z, max_patrol_err, str(headings_seen.keys())]
	)

	# Patrol halts politely when its encounter overlay is open and resumes cleanly after close
	valley.action_open_road_encounter("road_patrol", 0)
	var patrol_paused_pos: Vector3 = enc.get_encounter("road_patrol")["world_pos"] as Vector3
	for _h in 10:
		enc.tick_encounters(0.1)
	var patrol_still_pos: Vector3 = enc.get_encounter("road_patrol")["world_pos"] as Vector3
	valley.action_close_road_encounter(false)
	for _r in 10:
		enc.tick_encounters(0.1)
	var patrol_resumed_pos: Vector3 = enc.get_encounter("road_patrol")["world_pos"] as Vector3
	_ok(
		patrol_paused_pos.distance_to(patrol_still_pos) <= 0.001 and patrol_still_pos.distance_to(patrol_resumed_pos) >= 0.4,
		"W8-09 Patrol halts politely while conversing and resumes smoothly on close"
	)

	# --------------------------------------------------------------------------
	# Section 3: End-to-End Live Actions Across All 3 Roadside Encounters
	# --------------------------------------------------------------------------
	print("\n== 3. Live End-to-End Actions (Salt-Caravan, Hearthguard Patrol, Wandering Minstrel)")
	var disk_audio_ok := true
	var verified_cues: Array[String] = []
	var encounter_receipts: Dictionary = {}

	var walk_and_interact_enc := func(eid: String) -> bool:
		var ep: Vector3 = enc.get_encounter(eid)["world_pos"] as Vector3
		valley.player_actor.global_position = ep + Vector3(0.0, 0.1, 1.35)
		_dispatch_action(valley, &"interact")
		return valley.is_road_encounter_open() and enc.active_encounter_id() == eid

	# --- 3.1 Salt-Merchant Caravan ---
	# QA audit 4 item 5: the cards use the one purse and the one pack now. Before, the encounter kept 360 coppers, six
	# pelts and two barrels of its own, so this section could trade with nothing in hand. It is given real money, one real
	# wolf pelt and (before the bounty) one real fight won on the road; the expectations below are the old ones, read
	# from the purse and the pack.
	ValleyRankVerbs.of(valley.session).settle(0, 500)
	enc._item_ledger.add_goods(0, "wolf_pelt", 2)
	var opened_salt: bool = walk_and_interact_enc.call("salt_caravan")
	await _render_frames(2)
	_ok(
		opened_salt and enc.is_modal_upright() and (not valley.player_ctrl.input_enabled)
		and enc.get_action_button(0) != null and enc.get_action_button(3) != null and enc.get_action_button(3).visible,
		"W8-10 Walking within 4.5m of Salt-Merchant Caravan + `interact` opens upright 4-action UiSkin overlay"
	)

	var s0_before := enc.get_slot_summary(0)
	var nf_j_b := nf.get_journal(0).size()
	enc.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_buy := enc.get_last_action_receipt()
	var s0_after_buy := enc.get_slot_summary(0)
	var buy_audio: Dictionary = r_buy.get("audio_receipt", {}) as Dictionary
	if String(buy_audio.get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_buy.get("audio_cue", "")))
	_ok(
		bool(r_buy.get("ok", false))
		and int(s0_after_buy["salt_provisions"]) == int(s0_before["salt_provisions"]) + 1
		and int(s0_after_buy["coin_cp"]) < int(s0_before["coin_cp"])
		and nf.get_journal(0).size() > nf_j_b
		and String(r_buy.get("audio_cue", "")) == "ui_coin_clink"
		and String(buy_audio.get("source", "")) == "disk",
		"W8-11 Salt-Caravan Button 0 buys Salt Provisions via CaravanRouteSim + ItemLedger + NoticeFeed + ui_coin_clink MP3",
		"salt=%d->%d coin=%d->%d" % [int(s0_before["salt_provisions"]), int(s0_after_buy["salt_provisions"]), int(s0_before["coin_cp"]), int(s0_after_buy["coin_cp"])]
	)

	enc.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_pelt := enc.get_last_action_receipt()
	var s0_after_pelt := enc.get_slot_summary(0)
	if String((r_pelt.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_pelt.get("audio_cue", "")))
	_ok(
		bool(r_pelt.get("ok", false))
		and int(s0_after_pelt["valley_pelts"]) == int(s0_after_buy["valley_pelts"]) - 1
		and int(s0_after_pelt["coin_cp"]) > int(s0_after_buy["coin_cp"]),
		"W8-12 Salt-Caravan Button 1 trades Valley Pelts for deterministic coin payout",
		"pelts=%d->%d coin=%d->%d" % [int(s0_after_buy["valley_pelts"]), int(s0_after_pelt["valley_pelts"]), int(s0_after_buy["coin_cp"]), int(s0_after_pelt["coin_cp"])]
	)

	enc.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_rumour := enc.get_last_action_receipt()
	var s0_after_rum := enc.get_slot_summary(0)
	if String((r_rumour.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_rumour.get("audio_cue", "")))
	_ok(
		bool(r_rumour.get("ok", false))
		and (s0_after_rum["rumours_purchased"] as Array).size() == 1
		and int(s0_after_rum["coin_cp"]) == int(s0_after_pelt["coin_cp"]) - 12
		and String((r_rumour.get("sim_result", {}) as Dictionary).get("headline", "")) != ""
		and String(r_rumour.get("audio_cue", "")) == "trader_hum",
		"W8-13 Salt-Caravan Button 2 purchases live regional Trade Rumour via RumourContractEngine + trader_hum MP3",
		"headline=%s" % String((r_rumour.get("sim_result", {}) as Dictionary).get("headline", "")).substr(0, 48)
	)

	enc.get_action_button(3).pressed.emit()
	await _render_frames(1)
	var r_man := enc.get_last_action_receipt()
	var s0_after_man := enc.get_slot_summary(0)
	if String((r_man.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_man.get("audio_cue", "")))
	encounter_receipts["salt_caravan"] = {
		"salt": int(s0_after_man["salt_provisions"]),
		"pelts": int(s0_after_man["valley_pelts"]),
		"rumours": (s0_after_man["rumours_purchased"] as Array).size(),
		"audits": int(s0_after_man["manifest_audits"]),
		"coin_cp": int(s0_after_man["coin_cp"]),
	}
	_ok(
		bool(r_man.get("ok", false)) and int(s0_after_man["manifest_audits"]) == 1
		and int((r_man.get("sim_result", {}) as Dictionary).get("cargo_count", 0)) >= 3
		and String(r_man.get("audio_cue", "")) == "page_turn",
		"W8-14 Salt-Caravan Button 3 inspects live Caravan Manifest + page_turn MP3",
		str(encounter_receipts["salt_caravan"])
	)
	valley.action_close_road_encounter(false)

	# --- 3.2 Hearthguard Road Patrol ---
	var opened_patrol: bool = walk_and_interact_enc.call("road_patrol")
	await _render_frames(2)
	_ok(
		opened_patrol and enc.is_modal_upright() and enc.get_action_button(3).visible,
		"W8-15 Walking within 4.5m of live Hearthguard Patrol + `interact` opens upright 4-action overlay"
	)

	enc.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_threat := enc.get_last_action_receipt()
	var threat_sim: Dictionary = r_threat.get("sim_result", {}) as Dictionary
	if String((r_threat.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_threat.get("audio_cue", "")))
	_ok(
		bool(r_threat.get("ok", false)) and int(threat_sim.get("predator_heads", 0)) > 0
		and String(threat_sim.get("risk_band", "")) != ""
		and String(r_threat.get("audio_cue", "")) == "ui_notice_chime",
		"W8-16 Hearthguard Patrol Button 0 reads live WildlifeEcologySim predator threat report",
		"wolves=%d raid_pct=%d band=%s" % [int(threat_sim.get("predator_heads", 0)), int(threat_sim.get("raid_pressure_pct", 0)), String(threat_sim.get("risk_band", ""))]
	)

	# The planted fault of the old card: a bounty with no deed behind it. The watch pays nothing and says so.
	var purse_no_deed := valley.session.surfaces.coin_of(0)
	var no_deed := enc.perform_encounter_action("road_patrol", "claim_bounty_stipend", 0)
	_ok(not bool(no_deed.get("ok", true)) and String(no_deed.get("reason_text", "")) != "" and valley.session.surfaces.coin_of(0) == purse_no_deed,
		"W8-17a A bounty without a deed is refused in words and pays nothing", String(no_deed.get("reason_text", "")))
	_win_road_fight(valley.session, 1)
	var coin_before_bounty := int(enc.get_slot_summary(0)["coin_cp"])
	nf_j_b = nf.get_journal(0).size()
	enc.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_bounty := enc.get_last_action_receipt()
	var s0_after_bounty := enc.get_slot_summary(0)
	if String((r_bounty.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_bounty.get("audio_cue", "")))
	_ok(
		bool(r_bounty.get("ok", false))
		and int(s0_after_bounty["bounty_stipends_claimed"]) == 1
		and int(s0_after_bounty["coin_cp"]) > coin_before_bounty
		and int((r_bounty.get("sim_result", {}) as Dictionary).get("stipend_cp", 0)) > 0
		and nf.get_journal(0).size() > nf_j_b,
		"W8-17 Hearthguard Patrol Button 1 claims road-clearance bounty stipend via MercenaryCompanySim + WildlifeEcologySim",
		"stipend=%d coin=%d->%d" % [int((r_bounty.get("sim_result", {}) as Dictionary).get("stipend_cp", 0)), coin_before_bounty, int(s0_after_bounty["coin_cp"])]
	)

	var trails_before := enc.wildlife_sim.get_slot_spoor_trails(0).size()
	enc.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_sight := enc.get_last_action_receipt()
	var trails_after := enc.wildlife_sim.get_slot_spoor_trails(0).size()
	if String((r_sight.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_sight.get("audio_cue", "")))
	_ok(
		bool(r_sight.get("ok", false)) and trails_after > trails_before
		and int(enc.get_slot_summary(0)["sightings_logged"]) == 1
		and String(r_sight.get("audio_cue", "")) == "step_stone_1",
		"W8-18 Hearthguard Patrol Button 2 logs poaching/bandit sighting in WildlifeEcologySim & boosts road safety",
		"trails=%d->%d safety=%d%%" % [trails_before, trails_after, int((r_sight.get("sim_result", {}) as Dictionary).get("patrol_safety", 0))]
	)

	var comp_id_s0 := int(enc.get_slot_summary(0)["company_id"])
	var morale_before_r := int(enc.mercenary_sim.get_company(comp_id_s0).get("morale_bp", 0))
	enc.get_action_button(3).pressed.emit()
	await _render_frames(1)
	var r_rally := enc.get_last_action_receipt()
	var morale_after_r := int(enc.mercenary_sim.get_company(comp_id_s0).get("morale_bp", 0))
	if String((r_rally.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_rally.get("audio_cue", "")))
	encounter_receipts["road_patrol"] = {
		"bounties": int(enc.get_slot_summary(0)["bounty_stipends_claimed"]),
		"total_bounty_cp": int(enc.get_slot_summary(0)["total_bounty_cp"]),
		"sightings": int(enc.get_slot_summary(0)["sightings_logged"]),
		"morale_bp": morale_after_r,
	}
	_ok(
		bool(r_rally.get("ok", false)) and morale_after_r > morale_before_r
		and String(r_rally.get("audio_cue", "")) == "clang_metal",
		"W8-19 Hearthguard Patrol Button 3 executes Escort Rally Check in MercenaryCompanySim + clang_metal MP3",
		"morale_bp=%d->%d" % [morale_before_r, morale_after_r]
	)
	valley.action_close_road_encounter(false)

	# --- 3.3 Wandering Ballad Minstrel ---
	var opened_bard: bool = walk_and_interact_enc.call("wandering_minstrel")
	await _render_frames(2)
	_ok(
		opened_bard and enc.is_modal_upright()
		and enc.get_action_button(2).visible and enc.get_action_button(3) == null,
		"W8-20 Walking within 4.5m of Wandering Minstrel + `interact` opens upright 3-action overlay"
	)

	var morale_b_bard := int(enc.get_slot_summary(0)["morale_points"])
	enc.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_ballad := enc.get_last_action_receipt()
	var m_rec_ballad: Dictionary = r_ballad.get("music_receipt", {}) as Dictionary
	if String((r_ballad.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_ballad.get("audio_cue", "")))
	_ok(
		bool(r_ballad.get("ok", false))
		and int(enc.get_slot_summary(0)["ballads_heard"]) == 1
		and int(enc.get_slot_summary(0)["morale_points"]) > morale_b_bard
		and bool(m_rec_ballad.get("applied", false))
		and orch.current_music_mood() == AdaptiveMusicDirector.STATE_TAVERN_HEARTH,
		"W8-21 Wandering Minstrel Button 0 plays Hearthfolk Ballad & swells AdaptiveMusicDirector to tavern_hearth",
		"mood=%s morale=%d->%d" % [String(orch.current_music_mood()), morale_b_bard, int(enc.get_slot_summary(0)["morale_points"])]
	)

	enc.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_verse := enc.get_last_action_receipt()
	var verse_sim: Dictionary = r_verse.get("sim_result", {}) as Dictionary
	var m_rec_verse: Dictionary = r_verse.get("music_receipt", {}) as Dictionary
	if String((r_verse.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_verse.get("audio_cue", "")))
	_ok(
		bool(r_verse.get("ok", false))
		and int(verse_sim.get("stanza_count", 0)) == 4
		and bool(verse_sim.get("chronicle_bound", false))
		and bool(m_rec_verse.get("applied", false))
		and orch.current_music_mood() == AdaptiveMusicDirector.STATE_VICTORY_FLOURISH
		and String(r_verse.get("audio_cue", "")) == "ui_level_unlock",
		"W8-22 Wandering Minstrel Button 1 commissions 4-stanza Chronicle Verse in FestivalTourneySim + victory_flourish",
		"title=%s mood=%s" % [String(verse_sim.get("title", "")), String(orch.current_music_mood())]
	)

	var notes_before := (enc.get_slot_summary(0)["journal_notes"] as Array).size()
	nf_j_b = nf.get_journal(0).size()
	enc.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_tale := enc.get_last_action_receipt()
	var s0_after_tale := enc.get_slot_summary(0)
	if String((r_tale.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_tale.get("audio_cue", "")))
	encounter_receipts["wandering_minstrel"] = {
		"ballads": int(s0_after_tale["ballads_heard"]),
		"verses": int(s0_after_tale["verses_commissioned"]),
		"tales": int(s0_after_tale["road_tales_shared"]),
		"morale": int(s0_after_tale["morale_points"]),
		"notes": (s0_after_tale["journal_notes"] as Array).size(),
	}
	_ok(
		bool(r_tale.get("ok", false))
		and int(s0_after_tale["road_tales_shared"]) == 1
		and (s0_after_tale["journal_notes"] as Array).size() > notes_before
		and nf.get_journal(0).size() > nf_j_b,
		"W8-23 Wandering Minstrel Button 2 shares Road Tale -> morale + journal note + Codex + NoticeFeed",
		str(encounter_receipts["wandering_minstrel"])
	)
	valley.action_close_road_encounter(false)
	valley.player_actor.global_position = orig_pos

	var sb_hist_s0 := valley.sound_bank.history_for_slot(0)
	_ok(
		disk_audio_ok and AudioServer.is_bus_mute(0) and sb_hist_s0.size() >= 11,
		"W8-24 All roadside encounter cues dispatch real on-disk SoundBank MP3s with headless mute preserved",
		"cues=%s hist=%d" % [str(verified_cues), sb_hist_s0.size()]
	)

	# --------------------------------------------------------------------------
	# Section 4: Strict Multi-Slot Isolation (Slot 0 vs Slot 1)
	# --------------------------------------------------------------------------
	print("\n== 4. Strict Multi-Slot Isolation (Slot 0 vs Slot 1)")
	enc.register_slot(1, {"display_name": "Rival Wayfarer S1"})
	var s1_sum_b := RealmRng.hash_variant(enc.get_slot_summary(1))
	var s1_car_b := RealmRng.hash_variant(enc.caravan_sim.get_slot_state(1))
	var s1_rum_b := RealmRng.hash_variant(enc.rumour_sim.get_slot_state(1))
	var s1_wild_b := RealmRng.hash_variant(enc.wildlife_sim.get_slot_ledger(1))
	var s1_merc_b := RealmRng.hash_variant(enc.mercenary_sim.get_slot_state(1))
	var s1_fest_b := RealmRng.hash_variant(enc.festival_sim.get_slot_state(1))
	var s1_nf_b := nf.get_journal(1).size() if nf.has_slot(1) else 0
	_ok(
		enc.has_slot(1) and s1_sum_b != "" and s1_car_b != "" and s1_rum_b != ""
		and s1_wild_b != "" and s1_merc_b != "" and s1_fest_b != "",
		"W8-25 register_slot(1) initializes independent Slot 1 state across all 5 simulators"
	)

	# Mutate Slot 0 across all 3 encounters and assert Slot 1 is 100% untouched
	_win_road_fight(valley.session, 2)
	enc.perform_encounter_action("salt_caravan", "buy_salt_provisions", 0)
	enc.perform_encounter_action("salt_caravan", "purchase_trade_rumour", 0)
	enc.perform_encounter_action("road_patrol", "claim_bounty_stipend", 0)
	enc.perform_encounter_action("road_patrol", "log_poaching_sighting", 0)
	enc.perform_encounter_action("wandering_minstrel", "commission_chronicle_verse", 0)
	var s1_untouched := (
		RealmRng.hash_variant(enc.get_slot_summary(1)) == s1_sum_b
		and RealmRng.hash_variant(enc.caravan_sim.get_slot_state(1)) == s1_car_b
		and RealmRng.hash_variant(enc.rumour_sim.get_slot_state(1)) == s1_rum_b
		and RealmRng.hash_variant(enc.wildlife_sim.get_slot_ledger(1)) == s1_wild_b
		and RealmRng.hash_variant(enc.mercenary_sim.get_slot_state(1)) == s1_merc_b
		and RealmRng.hash_variant(enc.festival_sim.get_slot_state(1)) == s1_fest_b
		and (nf.get_journal(1).size() if nf.has_slot(1) else 0) == s1_nf_b
	)
	_ok(
		s1_untouched,
		"W8-26 Slot 0 actions across all 3 encounters cause ZERO bleed into Slot 1 or Slot 1 NoticeFeed"
	)

	# Mutate Slot 1 across all 3 encounters and assert Slot 0 is 100% untouched
	var s0_sum_b := RealmRng.hash_variant(enc.get_slot_summary(0))
	var s0_car_b := RealmRng.hash_variant(enc.caravan_sim.get_slot_state(0))
	var s0_rum_b := RealmRng.hash_variant(enc.rumour_sim.get_slot_state(0))
	var s0_wild_b := RealmRng.hash_variant(enc.wildlife_sim.get_slot_ledger(0))
	var s0_merc_b := RealmRng.hash_variant(enc.mercenary_sim.get_slot_state(0))
	var s0_fest_b := RealmRng.hash_variant(enc.festival_sim.get_slot_state(0))
	var s0_nf_b := nf.get_journal(0).size()
	var s0_mood_b := orch.current_music_mood()

	enc.perform_encounter_action("salt_caravan", "trade_valley_pelts", 1)
	enc.perform_encounter_action("salt_caravan", "purchase_trade_rumour", 1)
	enc.perform_encounter_action("road_patrol", "claim_bounty_stipend", 1)
	enc.perform_encounter_action("road_patrol", "escort_rally_check", 1)
	enc.perform_encounter_action("wandering_minstrel", "request_ballad", 1)
	enc.perform_encounter_action("wandering_minstrel", "share_road_tale", 1)

	var s0_untouched := (
		RealmRng.hash_variant(enc.get_slot_summary(0)) == s0_sum_b
		and RealmRng.hash_variant(enc.caravan_sim.get_slot_state(0)) == s0_car_b
		and RealmRng.hash_variant(enc.rumour_sim.get_slot_state(0)) == s0_rum_b
		and RealmRng.hash_variant(enc.wildlife_sim.get_slot_ledger(0)) == s0_wild_b
		and RealmRng.hash_variant(enc.mercenary_sim.get_slot_state(0)) == s0_merc_b
		and RealmRng.hash_variant(enc.festival_sim.get_slot_state(0)) == s0_fest_b
		and nf.get_journal(0).size() == s0_nf_b
		and orch.current_music_mood() == s0_mood_b
	)
	var s1_mutated := (
		RealmRng.hash_variant(enc.get_slot_summary(1)) != s1_sum_b
		and RealmRng.hash_variant(enc.caravan_sim.get_slot_state(1)) != s1_car_b
		and RealmRng.hash_variant(enc.rumour_sim.get_slot_state(1)) != s1_rum_b
		and RealmRng.hash_variant(enc.wildlife_sim.get_slot_ledger(1)) != s1_wild_b
		and RealmRng.hash_variant(enc.mercenary_sim.get_slot_state(1)) != s1_merc_b
		and RealmRng.hash_variant(enc.festival_sim.get_slot_state(1)) != s1_fest_b
	)
	_ok(
		s0_untouched and s1_mutated,
		"W8-27 Slot 1 mutates all 3 encounters independently with ZERO bleed into Slot 0 or local music mood"
	)

	# --------------------------------------------------------------------------
	# Section 5: Upright UiSkin Layout (1280x720 & 1920x1080), Esc Close & Mutual Exclusion
	# --------------------------------------------------------------------------
	print("\n== 5. Upright UiSkin Layout (1280x720 & 1920x1080), Close Restoration & Mutual Exclusion")
	var layout_ok := true
	var layout_details: Array[String] = []
	for res_v: Vector2 in [Vector2(1280.0, 720.0), Vector2(1920.0, 1080.0)]:
		for eid: String in ValleyRoadEncounters.ENCOUNTER_ORDER:
			valley.action_open_road_encounter(eid, 0)
			await _render_frames(1)
			var rect := enc.apply_layout_for_size(res_v)
			var in_bounds := rect.position.x >= 0.0 and rect.position.y >= 0.0 \
				and rect.end.x <= res_v.x + 0.5 and rect.end.y <= res_v.y + 0.5 \
				and rect.size.x >= 520.0 * res_v.y / 900.0 - 1.0 and rect.size.y >= 260.0 * res_v.y / 900.0
			# UI overhaul: the overlay is the shared interaction card, 520 du wide on the 900-du canvas (416 px at
			# 720p, 624 px at 1080p) and as tall as its contents; the old fixed pixel minimums are scaled to match.
			var upright := enc.is_modal_upright()
			if not in_bounds or not upright:
				layout_ok = false
			layout_details.append("%dx%d:%s=%dx%d" % [int(res_v.x), int(res_v.y), eid, int(rect.size.x), int(rect.size.y)])
	valley.action_close_road_encounter(false)
	_ok(
		layout_ok,
		"W8-28 Upright UiSkin overlay fits cleanly with zero clipping & zero rotation at 1280x720 and 1920x1080",
		", ".join(layout_details)
	)

	valley.action_open_road_encounter("salt_caravan", 0)
	await _render_frames(1)
	var open_before_esc := valley.is_road_encounter_open() and (not valley.player_ctrl.input_enabled)
	_dispatch_action(valley, &"menu_back")
	await _render_frames(1)
	var closed_after_esc := (not valley.is_road_encounter_open()) and (not valley.pause_menu.visible) and valley.player_ctrl.input_enabled

	valley.action_open_road_encounter("wandering_minstrel", 0)
	await _render_frames(1)
	_dispatch_action(valley, &"ui_cancel")
	await _render_frames(1)
	var closed_after_cancel := (not valley.is_road_encounter_open()) and valley.player_ctrl.input_enabled
	_ok(
		open_before_esc and closed_after_esc and closed_after_cancel,
		"W8-29 Canonical `menu_back` & `ui_cancel` close encounter overlay cleanly & restore movement"
	)

	valley.action_open_road_encounter("salt_caravan", 0)
	await _render_frames(1)
	valley.pause_menu.open()
	await _render_frames(1)
	var excl_pause := (not valley.is_road_encounter_open()) and valley.pause_menu.visible
	valley.pause_menu.close(false)
	await _render_frames(1)

	valley.action_open_road_encounter("road_patrol", 0)
	await _render_frames(1)
	valley.action_open_activity_station("sparring_ring", 0)
	await _render_frames(1)
	var excl_station := (not valley.is_road_encounter_open()) and ast.is_modal_open()
	valley.action_open_road_encounter("wandering_minstrel", 0)
	await _render_frames(1)
	var excl_reverse := valley.is_road_encounter_open() and (not ast.is_modal_open())
	valley.action_open_codex()
	await _render_frames(1)
	var excl_codex := (not valley.is_road_encounter_open()) and orch.is_codex_open()
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		excl_pause and excl_station and excl_reverse and excl_codex,
		"W8-30 Full modal mutual exclusion holds across PauseMenu, ActivityStations & WorldCodex"
	)

	# --------------------------------------------------------------------------
	# Section 6: Lossless $i64 Save/Load Round-Trip (Standalone JSON & Live .rlmsav)
	# --------------------------------------------------------------------------
	print("\n== 6. Save/Load State Round-Trip Exact Equality")
	var exported := valley.export_road_encounters_state()
	var pre_digest := enc.state_digest()
	var json_str := JSON.stringify(exported)
	var parsed: Variant = JSON.parse_string(json_str)
	var has_i64_tag := json_str.find("\"$i64\"") >= 0

	var clone_enc := ValleyRoadEncounters.new(4242)
	var bad_imp := clone_enc.import_state_dict({"format": "bogus/0"})
	var imp_ok := clone_enc.import_state_dict(parsed as Dictionary) if parsed is Dictionary else false
	var post_digest := clone_enc.state_digest()
	var sub_match := (
		clone_enc.caravan_sim.state_hash() == enc.caravan_sim.state_hash()
		and clone_enc.rumour_sim.state_hash() == enc.rumour_sim.state_hash()
		and clone_enc.wildlife_sim.state_digest() == enc.wildlife_sim.state_digest()
		and clone_enc.mercenary_sim.state_hash() == enc.mercenary_sim.state_hash()
		and clone_enc.festival_sim.state_hash() == enc.festival_sim.state_hash()
	)
	var patrol_ms_match := clone_enc._patrol_elapsed_ms == enc._patrol_elapsed_ms
	clone_enc.prepare_for_teardown()
	clone_enc.free()

	_ok(
		imp_ok and (not bad_imp) and has_i64_tag and patrol_ms_match,
		"W8-31 Lossless `$i64` export_state_dict() -> JSON -> import_state_dict() -> bool round-trip & malformed reject",
		"patrol_ms=%d has_i64=%s" % [enc._patrol_elapsed_ms, str(has_i64_tag)]
	)
	_ok(
		pre_digest != "" and pre_digest == post_digest and sub_match,
		"W8-32 Cloned ValleyRoadEncounters & all 5 sub-simulators match bit-identical SHA-256 digest",
		"digest=%s" % pre_digest.substr(0, 16)
	)

	# Live LivingValley Format-3 .rlmsav quick-save & quick-load round-trip
	valley.quick_save_base = saves_dir.path_join("wave8_enc_quick.rlmsav")
	var qsave := valley.action_quick_save(true)
	# Mutate encounter state after save so quick-load must genuinely restore prior state
	enc.perform_encounter_action("salt_caravan", "buy_salt_provisions", 0)
	var mutated_digest := enc.state_digest()
	var qload := valley.action_quick_load(true)
	await _render_frames(3)
	var restored_digest := valley.road_encounters.state_digest()
	_ok(
		bool(qsave.get("ok", false)) and bool(qload.get("ok", false))
		and mutated_digest != pre_digest and restored_digest == pre_digest,
		"W8-33 Live LivingValley .rlmsav quick-save & quick-load restores exact ValleyRoadEncounters digest",
		"pre=%s restored=%s" % [pre_digest.substr(0, 12), restored_digest.substr(0, 12)]
	)

	# --------------------------------------------------------------------------
	# Section 7: 0-Orphan Teardown, Static Hygiene & Bit-Identical Digest
	# --------------------------------------------------------------------------
	print("\n== 7. Clean Teardown (0 Orphans), Static Hygiene & Canonical SHA-256 Digest")
	launcher.return_to_menu()
	await _render_frames(6)
	await _physics_frames(2)
	var after_menu_orphans := _orphan_count()
	var after_menu_amb_fx := _ambience_fx_count()

	launcher.queue_free()
	await _render_frames(6)
	await _physics_frames(2)
	var final_orphans := _orphan_count()
	var final_amb_fx := _ambience_fx_count()

	_ok(
		final_orphans == base_orphans and after_menu_amb_fx == base_amb_fx and final_amb_fx == base_amb_fx,
		"W8-34 LivingValley.prepare_for_teardown() + return-to-menu leaves 0 orphan delta & exact Ambience FX",
		"orphans=%d->%d->%d amb_fx=%d->%d->%d" % [base_orphans, after_menu_orphans, final_orphans, base_amb_fx, after_menu_amb_fx, final_amb_fx]
	)

	# Static hygiene audit on Wave 8 owned scripts
	var hygiene_files: Array[String] = [
		"res://scenes/valley/valley_road_encounters.gd",
		"res://scenes/valley/living_valley.gd",
	]
	var bad_rx := RegEx.new()
	bad_rx.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+|randf\\(|randi\\(|RandomNumberGenerator|var_to_bytes\\(|store_var\\()\\b")
	var singleton_rx := RegEx.new()
	singleton_rx.compile("static\\s+var\\s+(the_)?player|add_to_group\\(&?\"player\"\\)|get_first_node_in_group\\(&?\"player\"\\)")
	var hygiene_hits: Array[String] = []
	for fp: String in hygiene_files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li].strip_edges()
			if ln.begins_with("#"):
				continue
			if bad_rx.search(ln) != null or singleton_rx.search(ln) != null:
				hygiene_hits.append("%s:%d" % [fp, li + 1])
	_ok(
		hygiene_hits.is_empty(),
		"W8-35 Static hygiene audit confirms 0 raw keys, 0 raw RNG, 0 var_to_bytes/store_var & 0 singletons",
		"hits=%s" % str(hygiene_hits)
	)

	var digest_payload := {
		"encounters": seen_ids,
		"receipts": encounter_receipts,
		"verified_cues": verified_cues,
		"state_digest": pre_digest,
		"passed_so_far": _passed,
		"failed_so_far": _failed,
	}
	var wave8_digest := RealmRng.hash_variant(digest_payload)
	_ok(
		wave8_digest.length() == 64 and _failed == 0,
		"W8-36 Canonical WAVE8_VALLEY_ENCOUNTERS_DIGEST computed with 0 failures",
		wave8_digest.substr(0, 16)
	)

	_remove_dir_recursive(tmp_root)
	print("\n======================================================================")
	print("WAVE8_VALLEY_ENCOUNTERS_RESULTS passed=%d failed=%d" % [_passed, _failed])
	print("WAVE8_VALLEY_ENCOUNTERS_DIGEST=%s" % wave8_digest)
	if _failed > 0:
		printerr("FAILURES: %s" % str(_failures))
	quit(0 if _failed == 0 else 1)
