extends SceneTree
## Wave 7 Playable Living Valley Interactive RPG Activity Stations Verification Suite (36 Gates).
##
## Verifies end-to-end inside live LivingValley (booted via RealmLauncher):
##   1. All 6 ValleyActivityStations grounded cleanly on terrain & non-overlapping with
##      ValleyPillarHub's 5 Waystones, village buildings, roads, and legacy interact anchors.
##   2. Walking player + canonical `interact` InputMap action opens each of the 6 stations,
##      executes live simulator actions via the UiSkin Interactive Activity Modal buttons,
##      verifies real simulator mutations, real on-disk SoundBank 146-SFX MP3 audio dispatch,
##      NoticeFeed toast/journal delivery & CaptionStrip emission.
##   3. Strict 2-player PlayerSlots isolation (Slot 0 actions never bleed into Slot 1, and vice versa).
##   4. Canonical `menu_back` closing & mutual exclusion with PauseMenu, PhotoMode, WorldCodex & Atlas.
##   5. Lossless `$i64` export_state_dict() / import_state_dict() JSON round-trip & identical digest.
##   6. Return to Main Menu teardown leaves 0 leaked orphan nodes & exact Ambience bus FX,
##      plus static hygiene audit & bit-identical SHA-256 `WAVE7_VALLEY_DIGEST` across runs.

const LauncherScript := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _digest_payload: Dictionary = {}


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


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== WAVE 7 LIVING VALLEY INTERACTIVE RPG ACTIVITY STATIONS SUITE (36 GATES) ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("wave7_valley_stations_test")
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
	# Section 1: Boot, Grounding, Spatial Clearance & Waystone Coexistence
	# --------------------------------------------------------------------------
	print("\n== 1. LivingValley Boot, Station Grounding & Spatial Clearance")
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
	var nf: NoticeFeed = valley.session.notice_feed if (valley != null and valley.session != null) else null

	_ok(
		bool(launch_res.get("ok", false)) and valley != null and orch != null
		and phub != null and ast != null and valley.sound_bank != null
		and valley.audio_bridge != null and nf != null
		and ast.station_count() == 6 and phub.waystone_count() == 5,
		"W7-01 LivingValley boots via RealmLauncher with 6 ValleyActivityStations alongside 5 Waystones",
		"stations=%d waystones=%d settlement=%s" % [
			ast.station_count() if ast != null else 0,
			phub.waystone_count() if phub != null else 0,
			valley.session.settlement_name() if valley != null and valley.session != null else "none",
		]
	)

	var st_list := ast.list_stations()
	var ws_list := phub.list_waystones()
	var expected_ids := ValleyActivityStations.STATION_ORDER
	var grounded_ok := st_list.size() == 6
	var seen_ids: Array[String] = []
	for s: Dictionary in st_list:
		seen_ids.append(String(s.get("id", "")))
		var wp: Variant = s.get("world_pos")
		if not bool(s.get("grounded", false)) or not (wp is Vector3) or not (wp as Vector3).is_finite():
			grounded_ok = false
	_ok(
		grounded_ok and seen_ids == expected_ids,
		"W7-02 All 6 Activity Stations grounded cleanly on LivingValley terrain with canonical IDs",
		"ids=%s" % str(seen_ids)
	)

	# Spatial separation checks vs Waystones, vs each other, and vs legacy interact anchors
	var min_ws_dist := 999.0
	var min_st_dist := 999.0
	var min_anchor_dist := 999.0
	var legacy_anchor_keys: Array[String] = ["spawn_road", "tavern_door", "smithy_yard", "market_board", "granary_yard", "dungeon_portal"]
	for i in st_list.size():
		var pi: Vector3 = st_list[i]["world_pos"] as Vector3
		for ws: Dictionary in ws_list:
			var pw: Vector3 = ws["world_pos"] as Vector3
			min_ws_dist = minf(min_ws_dist, Vector2(pi.x - pw.x, pi.z - pw.z).length())
		for j in range(i + 1, st_list.size()):
			var pj: Vector3 = st_list[j]["world_pos"] as Vector3
			min_st_dist = minf(min_st_dist, Vector2(pi.x - pj.x, pi.z - pj.z).length())
		for ak: String in legacy_anchor_keys:
			if valley.world.anchors.has(ak):
				var av: Vector3 = valley.world.world_pos(Vector3(valley.world.anchors[ak]))
				min_anchor_dist = minf(min_anchor_dist, Vector2(pi.x - av.x, pi.z - av.z).length())
	_ok(
		min_ws_dist >= 4.0 and min_st_dist >= 4.0 and min_anchor_dist >= 4.0,
		"W7-03 Zero overlap against all 5 Waystones, sibling Stations & legacy interact anchors (>= 4.0m)",
		"min_ws=%.2fm min_st=%.2fm min_anchor=%.2fm" % [min_ws_dist, min_st_dist, min_anchor_dist]
	)

	# Verify open air above grounded station voxels (zero building wall intrusion!)
	var open_air_ok := true
	var solid_hits := 0
	for s: Dictionary in st_list:
		var vox: Vector3i = s["voxel"] as Vector3i
		for dz in range(-6, 7, 6):
			for dx in range(-6, 7, 6):
				if valley.world.volume.get_voxel(vox.x + dx, vox.y + 2, vox.z + dz) != 0:
					open_air_ok = false
					solid_hits += 1
	_ok(
		open_air_ok and solid_hits == 0,
		"W7-04 All 6 Activity Station footprints occupy clear open Village Green space (0 building collisions)",
		"solid_hits=%d" % solid_hits
	)

	# Verify existing ValleyPillarHub Waystone canonical `interact` still works with zero regression
	var orig_pos := valley.player_actor.global_position
	var ws_guild := phub.get_waystone("grand_guild_post")
	valley.player_actor.global_position = (ws_guild["world_pos"] as Vector3) + Vector3(0.0, 0.1, 1.0)
	_dispatch_action(valley, &"interact")
	await _render_frames(2)
	# UI overhaul: the waystone speaks on the interaction card and never opens the codex uninvited; the card's
	# one choice ("Read more in the codex") opens it at the waystone's chapter.
	var ws_on_card := phub.is_card_open() and (not orch.is_codex_open()) and String(valley.last_waystone_receipt.get("waystone_id", "")) == "grand_guild_post"
	if phub.get_card_button(0) != null:
		phub.get_card_button(0).pressed.emit()
	await _render_frames(2)
	var ws_opened_codex := orch.is_codex_open() and not phub.is_card_open()
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		ws_on_card and ws_opened_codex and not ast.is_modal_open(),
		"W7-05 Waystone proximity + canonical `interact` opens its interaction card (no codex uninvited); the card's choice opens the codex",
		"card=%s codex_after_choice=%s" % [str(ws_on_card), str(ws_opened_codex)]
	)

	# --------------------------------------------------------------------------
	# Section 2: Walking Player + Canonical `interact` (E) Across All 6 Stations
	# --------------------------------------------------------------------------
	print("\n== 2. Interactive UiSkin Activity Stations (Walking + Canonical `interact` + Live Simulators)")
	var station_receipts: Dictionary = {}
	var disk_audio_ok := true
	var verified_cues: Array[String] = []

	# Helper closure to walk beside station and press canonical `interact`
	var walk_and_open := func(st_id: String) -> bool:
		var sd := ast.get_station(st_id)
		var wp: Vector3 = sd["world_pos"] as Vector3
		valley.player_actor.global_position = wp + Vector3(0.0, 0.1, 1.1)
		_dispatch_action(valley, &"interact")
		return ast.is_modal_open() and ast.active_station_id() == st_id

	# --- 2.1 Captain's Tilting Pell & Sparring Ring (CombatFeelDirector) ---
	var opened_spar: bool = walk_and_open.call("sparring_ring")
	await _render_frames(2)
	_ok(
		opened_spar and ast.is_modal_upright() and not valley.player_ctrl.input_enabled
		and ast.get_action_button(0) != null and ast.get_action_button(1) != null and ast.get_action_button(2) != null,
		"W7-06 Walking player + canonical `interact` opens Captain's Sparring Ring upright UiSkin modal (3 buttons)"
	)

	var j_before := nf.get_journal(0).size()
	var t_before := nf.get_toasts(0).size() + nf.get_pending_toasts(0).size()
	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_parry := ast.get_last_action_receipt()
	var parry_audio: Dictionary = r_parry.get("audio_receipt", {}) as Dictionary
	var ps_s0 := ast.combat_sim.get_slot_state(0)
	var p_stats: Dictionary = ps_s0.get("stats", {}) as Dictionary
	var j_after_p := nf.get_journal(0).size()
	var t_after_p := nf.get_toasts(0).size() + nf.get_pending_toasts(0).size()
	if String(parry_audio.get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_parry.get("audio_cue", "")))
	_ok(
		bool(r_parry.get("ok", false))
		and String((r_parry.get("sim_result", {}) as Dictionary).get("outcome", "")) == "PERFECT_PARRY"
		and int(p_stats.get("perfect_parries", 0)) >= 1
		and String(r_parry.get("audio_cue", "")) == "combat_parry"
		and String(parry_audio.get("source", "")) == "disk"
		and (j_after_p > j_before or t_after_p > t_before),
		"W7-07 Sparring Ring Button 0 triggers CombatFeelDirector PERFECT_PARRY + golden sparks + combat_parry MP3 + NoticeFeed",
		"parries=%d cue=%s src=%s nf_j=%d->%d nf_t=%d->%d" % [
			int(p_stats.get("perfect_parries", 0)), String(r_parry.get("audio_cue", "")),
			String(parry_audio.get("source", "")), j_before, j_after_p, t_before, t_after_p,
		]
	)

	ast.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_riposte := ast.get_last_action_receipt()
	ast.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_drill := ast.get_last_action_receipt()
	var ps_s0_after := ast.combat_sim.get_slot_state(0)
	var p_stats_after: Dictionary = ps_s0_after.get("stats", {}) as Dictionary
	if String((r_riposte.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_riposte.get("audio_cue", "")))
	station_receipts["sparring_ring"] = {
		"parries": int(p_stats_after.get("perfect_parries", 0)),
		"ripostes": int(p_stats_after.get("ripostes_landed", 0)),
		"hits": int(p_stats_after.get("hits_landed", 0)),
		"weapon": String(ps_s0_after.get("weapon_family", "")),
	}
	_ok(
		bool(r_riposte.get("ok", false)) and bool(r_drill.get("ok", false))
		and (int(p_stats_after.get("ripostes_landed", 0)) + int(p_stats_after.get("hits_landed", 0))) >= 2
		and String(r_riposte.get("audio_cue", "")) == "clang_metal"
		and String(ps_s0_after.get("weapon_family", "")) != "blade",
		"W7-08 Sparring Ring Riposte & Directional Pell Drill mutate CombatFeelDirector + clang_metal MP3",
		str(station_receipts["sparring_ring"])
	)
	valley.action_close_activity_station(false)

	# --- 2.2 Traveller's Campfire & Cauldron (CampcraftHearthSim) ---
	var opened_hearth: bool = walk_and_open.call("travellers_hearth")
	await _render_frames(2)
	_ok(opened_hearth and ast.is_modal_upright(), "W7-09 Walking player + canonical `interact` opens Traveller's Hearth modal")

	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_stoke := ast.get_last_action_receipt()
	var camp_after_fire := ast.campcraft_sim.get_slot_state(0)
	if String((r_stoke.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_stoke.get("audio_cue", "")))
	_ok(
		bool(r_stoke.get("ok", false)) and bool(camp_after_fire.get("fire_lit", false))
		and int(camp_after_fire.get("fire_hours_left_milli", 0)) > 0
		and String(r_stoke.get("audio_cue", "")) == "matter_ignite",
		"W7-10 Traveller's Hearth Button 0 ignites Seasoned Oak in CampcraftHearthSim + matter_ignite MP3",
		"fire_lit=%s hrs_m=%d" % [str(camp_after_fire.get("fire_lit", false)), int(camp_after_fire.get("fire_hours_left_milli", 0))]
	)

	j_before = nf.get_journal(0).size()
	ast.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_stew := ast.get_last_action_receipt()
	var camp_after_stew := ast.campcraft_sim.get_slot_state(0)
	var buffs_s0: Dictionary = camp_after_stew.get("buffs", {}) as Dictionary
	var cstats_s0: Dictionary = camp_after_stew.get("stats", {}) as Dictionary
	if String((r_stew.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_stew.get("audio_cue", "")))
	_ok(
		bool(r_stew.get("ok", false)) and int(cstats_s0.get("meals_cooked", 0)) >= 1
		and int(cstats_s0.get("meals_eaten", 0)) >= 1
		and int(buffs_s0.get("warmth_milli_c", 0)) > 0 and int(buffs_s0.get("stamina_buff_milli", 0)) > 0
		and String(r_stew.get("audio_cue", "")) == "fire_hearth"
		and nf.get_journal(0).size() > j_before,
		"W7-11 Traveller's Hearth Button 1 brews & sups Venison Pottage -> live warmth/stamina buffs + fire_hearth MP3",
		"warmth_mC=%d stam_m=%d" % [int(buffs_s0.get("warmth_milli_c", 0)), int(buffs_s0.get("stamina_buff_milli", 0))]
	)

	var sharp_before := int((camp_after_stew.get("gear", {}) as Dictionary).get("blade_sharpness_milli", 0))
	ast.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_hone := ast.get_last_action_receipt()
	var camp_after_hone := ast.campcraft_sim.get_slot_state(0)
	var sharp_after := int((camp_after_hone.get("gear", {}) as Dictionary).get("blade_sharpness_milli", 0))
	station_receipts["travellers_hearth"] = {
		"fire_lit": bool(camp_after_hone.get("fire_lit", false)),
		"warmth_milli_c": int(buffs_s0.get("warmth_milli_c", 0)),
		"blade_sharpness_milli": sharp_after,
	}
	_ok(
		bool(r_hone.get("ok", false)) and sharp_after > sharp_before
		and int((camp_after_hone.get("stats", {}) as Dictionary).get("gear_actions", 0)) >= 1,
		"W7-12 Traveller's Hearth Button 2 whetstone-hones blade (+durability & sharpness in CampcraftHearthSim)",
		"sharpness=%d->%d" % [sharp_before, sharp_after]
	)
	valley.action_close_activity_station(false)

	# --- 2.3 Guild Practice Strongbox & Tripwire Frame (LockpickTrapStealthSim) ---
	var opened_box: bool = walk_and_open.call("guild_strongbox")
	await _render_frames(2)
	_ok(opened_box and ast.is_modal_upright(), "W7-13 Walking player + canonical `interact` opens Guild Strongbox modal")

	ast.get_action_button(0).pressed.emit()
	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_pin := ast.get_last_action_receipt()
	var sd_s0 := ast.stealth_sim.get_slot_state(0)
	var lk_s0 := ast.stealth_sim.get_lock_state("valley_wardlock_s0")
	if String((r_pin.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_pin.get("audio_cue", "")))
	_ok(
		bool(r_pin.get("ok", false)) and int((sd_s0.get("stats", {}) as Dictionary).get("pins_set", 0)) >= 2
		and int(lk_s0.get("active_pin_index", 0)) == 2
		and String(r_pin.get("audio_cue", "")) == "ui_coin_clink",
		"W7-14 Guild Strongbox Button 0 sets 5-pin Treasury Wardlock shear-line pins + ui_coin_clink MP3",
		"pins_set=%d/%d" % [int(lk_s0.get("active_pin_index", 0)), int(lk_s0.get("pin_count", 5))]
	)

	var pick_dur_before := int(sd_s0.get("pick_durability_milli", 0))
	ast.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_spool := ast.get_last_action_receipt()
	var sd_s0_spool := ast.stealth_sim.get_slot_state(0)
	if String((r_spool.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_spool.get("audio_cue", "")))
	_ok(
		bool(r_spool.get("ok", false)) and int(sd_s0_spool.get("pick_durability_milli", 0)) < pick_dur_before
		and String(r_spool.get("audio_cue", "")) == "door_locked",
		"W7-15 Guild Strongbox Button 1 probes spool counter-rotation tension + door_locked MP3",
		"dur=%d->%d outcome=%s" % [pick_dur_before, int(sd_s0_spool.get("pick_durability_milli", 0)), String((r_spool.get("sim_result", {}) as Dictionary).get("outcome", ""))]
	)

	j_before = nf.get_journal(0).size()
	ast.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_trap := ast.get_last_action_receipt()
	var sd_s0_trap := ast.stealth_sim.get_slot_state(0)
	var salv_s0: Dictionary = sd_s0_trap.get("salvage_inventory", {}) as Dictionary
	station_receipts["guild_strongbox"] = {
		"pins_set": int((sd_s0_trap.get("stats", {}) as Dictionary).get("pins_set", 0)),
		"traps_disarmed": int((sd_s0_trap.get("stats", {}) as Dictionary).get("traps_disarmed", 0)),
		"bowstring_coil": int(salv_s0.get("bowstring_coil", 0)),
	}
	_ok(
		bool(r_trap.get("ok", false)) and int((sd_s0_trap.get("stats", {}) as Dictionary).get("traps_disarmed", 0)) >= 1
		and int(salv_s0.get("bowstring_coil", 0)) >= 1
		and nf.get_journal(0).size() > j_before,
		"W7-16 Guild Strongbox Button 2 disarms Tripwire Crossbow & salvages Bowstring Coil + NoticeFeed",
		str(station_receipts["guild_strongbox"])
	)
	valley.action_close_activity_station(false)

	# --- 2.4 Coaching Stables Post & Farrier Anvil (HorsemanshipStablesSim) ---
	var opened_stables: bool = walk_and_open.call("royal_stables")
	await _render_frames(2)
	_ok(opened_stables and ast.is_modal_upright(), "W7-17 Walking player + canonical `interact` opens Royal Stables modal")

	var m_before := ast.horsemanship_sim.get_mount_state(0)
	var bond_before := int(m_before.get("bond_milli", 0))
	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_groom := ast.get_last_action_receipt()
	var m_after_g := ast.horsemanship_sim.get_mount_state(0)
	if String((r_groom.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_groom.get("audio_cue", "")))
	_ok(
		bool(r_groom.get("ok", false)) and int(m_after_g.get("bond_milli", 0)) > bond_before
		and String(r_groom.get("audio_cue", "")) == "step_dirt_1",
		"W7-18 Royal Stables Button 0 grooms Destrier & increases mount Bond in HorsemanshipStablesSim + step_dirt_1 MP3",
		"bond=%d->%d" % [bond_before, int(m_after_g.get("bond_milli", 0))]
	)

	# QA audit 4 item 5: the farrier's button sold shoes for "24 silver" of a purse nobody holds, for a horse nobody rides.
	# In a journey it is gone (NOT_IN_A_JOURNEY): the card has two buttons, and asking for the shoes changes nothing. The
	# simulator's own shoeing is still pinned here, on a bare node with no journey bound.
	var shoes_before := RealmRng.hash_variant(ast.horsemanship_sim.get_slot_state(0))
	var r_refused := ast.perform_station_action("royal_stables", "fit_winter_calkins", 0)
	_ok(ast.get_action_button(2) == null and not bool(r_refused.get("ok", true)) and String(r_refused.get("reason_text", "")) != ""
		and RealmRng.hash_variant(ast.horsemanship_sim.get_slot_state(0)) == shoes_before,
		"W7-18a No farrier's button that sells what is not there; the card keeps the grooming and the ring", str(r_refused))
	var bare := ValleyActivityStations.new(4242)
	bare.build_stations(valley.world, false)
	var r_bare := bare.perform_station_action("royal_stables", "fit_winter_calkins", 0)
	var bare_shoes := String(bare.horsemanship_sim.get_mount_state(0).get("shoe_type", ""))
	bare.free()
	ast.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_charge := ast.get_last_action_receipt()
	var m_after_c := ast.horsemanship_sim.get_mount_state(0)
	var hs_s0 := ast.horsemanship_sim.get_slot_state(0)
	station_receipts["royal_stables"] = {
		"bond_milli": int(m_after_c.get("bond_milli", 0)),
		"shoe_type": bare_shoes,
		"charges": int((hs_s0.get("stats", {}) as Dictionary).get("charges_executed", 0)),
		"shock_kj": int((r_charge.get("sim_result", {}) as Dictionary).get("shock_power_milli_j", 0)) / 1000000,
	}
	_ok(
		bool(r_bare.get("ok", false)) and bool(r_charge.get("ok", false))
		and bare_shoes == "winter_calkin_shoes"
		and String(r_bare.get("audio_cue", "")) == "clang_metal"
		and int((hs_s0.get("stats", {}) as Dictionary).get("charges_executed", 0)) >= 1
		and int((r_charge.get("sim_result", {}) as Dictionary).get("shock_power_milli_j", 0)) > 0,
		"W7-19 Royal Stables Farrier fits Winter Calkin Shoes (clang_metal MP3) & executes Couched Lance Charge",
		str(station_receipts["royal_stables"])
	)
	valley.action_close_activity_station(false)

	# --- 2.5 Sworn Retinue Banner & Map-Table (CompanionRetinueSim) ---
	# A stranger leads nobody, and the table offers them no band to order; with one hired sword it does.
	var alone := ast.band_size(0)
	var band := WarBandModel.new(valley.session, 0)
	var hired := band.hire(String((band.hire_cards()[0] as Dictionary).get("kind", "")))
	_ok(alone == 0 and ast.band_size(0) == 1, "W7-20a nobody follows a stranger; a hired sword does", str(hired.get("message", "")))
	var opened_council: bool = walk_and_open.call("war_council_table")
	await _render_frames(2)
	_ok(opened_council and ast.is_modal_upright(), "W7-20 Walking player + canonical `interact` opens War Council Table modal")

	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_f1 := ast.get_last_action_receipt()
	var f1_id := String(ast.retinue_sim.get_slot_state(0).get("active_formation", ""))
	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var f2_id := String(ast.retinue_sim.get_slot_state(0).get("active_formation", ""))
	if String((r_f1.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_f1.get("audio_cue", "")))
	_ok(
		bool(r_f1.get("ok", false)) and f1_id == "wedge_charge" and f2_id == "ambush_crescent"
		and String(r_f1.get("audio_cue", "")) == "ui_notice_chime",
		"W7-21 War Council Button 0 switches formations SHIELD_WALL -> WEDGE_CHARGE -> AMBUSH_CRESCENT + ui_notice_chime MP3",
		"f1=%s f2=%s" % [f1_id, f2_id]
	)

	var mor_before := int(ast.retinue_sim.get_slot_state(0).get("morale_milli", 0))
	ast.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_rally := ast.get_last_action_receipt()
	ast.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_banter := ast.get_last_action_receipt()
	var rs_s0 := ast.retinue_sim.get_slot_state(0)
	var mor_after := int(rs_s0.get("morale_milli", 0))
	var banter_lines: Array = (r_banter.get("sim_result", {}) as Dictionary).get("lines", []) as Array
	station_receipts["war_council_table"] = {
		"formation": f2_id,
		"morale_milli": mor_after,
		"banter_lines": banter_lines.size(),
	}
	_ok(
		bool(r_rally.get("ok", false)) and bool(r_banter.get("ok", false))
		and mor_after > mor_before and not banter_lines.is_empty(),
		"W7-22 War Council Rally Horn lifts battle morale & Council Banter emits companion lines",
		"morale=%d->%d lines=%d" % [mor_before, mor_after, banter_lines.size()]
	)
	valley.action_close_activity_station(false)

	# --- 2.6 Woodland Hunter's Spoor Post (WildlifeEcologySim) ---
	var opened_hunt: bool = walk_and_open.call("hunters_trailhead")
	await _render_frames(2)
	var trails_before := ast.wildlife_sim.get_slot_spoor_trails(0).size()
	ast.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_spoor := ast.get_last_action_receipt()
	ast.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_scent := ast.get_last_action_receipt()
	ast.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_web := ast.get_last_action_receipt()
	var trails_after := ast.wildlife_sim.get_slot_spoor_trails(0).size()
	var scent_d: Dictionary = r_scent.get("sim_result", {}) as Dictionary
	var up_mm := int((scent_d.get("upwind", {}) as Dictionary).get("detection_distance_mm", 0))
	var dn_mm := int((scent_d.get("downwind", {}) as Dictionary).get("detection_distance_mm", 0))
	if String((r_spoor.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_spoor.get("audio_cue", "")))
	station_receipts["hunters_trailhead"] = {
		"trails": trails_after,
		"upwind_mm": up_mm,
		"downwind_mm": dn_mm,
		"raid_pct": int(((r_web.get("sim_result", {}) as Dictionary).get("survey", {}) as Dictionary).get("raid_pressure_pct", 0)),
	}
	_ok(
		opened_hunt and ast.is_modal_upright()
		and bool(r_spoor.get("ok", false)) and bool(r_scent.get("ok", false)) and bool(r_web.get("ok", false))
		and trails_after > trails_before and up_mm > dn_mm and dn_mm > 0
		and String(r_spoor.get("audio_cue", "")) == "step_grass",
		"W7-23 Hunter's Trailhead inspects Red Stag/Dire Wolf G-33 spoor, upwind>downwind scent & food-web + step_grass MP3",
		str(station_receipts["hunters_trailhead"])
	)
	valley.action_close_activity_station(false)
	valley.player_actor.global_position = orig_pos

	# --------------------------------------------------------------------------
	# Section 3: Strict 2-Player PlayerSlots Isolation (0 Cross-Slot Bleed)
	# --------------------------------------------------------------------------
	print("\n== 3. Strict 2-Player PlayerSlots Isolation & 146-SFX Audio Verification")
	ast.ensure_slot_initialized(1)
	var s1_combat_b := RealmRng.hash_variant(ast.combat_sim.get_slot_state(1))
	var s1_camp_b := RealmRng.hash_variant(ast.campcraft_sim.get_slot_state(1))
	var s1_stealth_b := RealmRng.hash_variant(ast.stealth_sim.get_slot_state(1))
	var s1_lock_b := RealmRng.hash_variant(ast.stealth_sim.get_lock_state("valley_wardlock_s1"))
	var s1_horse_b := RealmRng.hash_variant((ast.horsemanship_sim.export_state_dict().get("slots", {}) as Dictionary).get("1", {}))
	var s1_ret_b := RealmRng.hash_variant(ast.retinue_sim.get_slot_state(1))
	var s1_wild_b := RealmRng.hash_variant(ast.wildlife_sim.get_slot_ledger(1))
	var s1_nf_b := nf.get_journal(1).size() if nf.has_slot(1) else 0
	_ok(
		s1_combat_b != "" and s1_camp_b != "" and s1_stealth_b != "" and s1_horse_b != "" and s1_ret_b != "" and s1_wild_b != "",
		"W7-24 Slot 1 initializes cleanly across all 6 live simulators independently from Slot 0"
	)

	# Mutate Slot 0 across all 6 stations and verify Slot 1 is 100% untouched!
	ast.perform_station_action("sparring_ring", "perfect_parry", 0)
	ast.perform_station_action("travellers_hearth", "stoke_oak", 0)
	ast.perform_station_action("guild_strongbox", "pick_wardlock_pin", 0)
	ast.perform_station_action("royal_stables", "groom_destrier", 0)
	ast.perform_station_action("war_council_table", "cycle_formation", 0)
	ast.perform_station_action("hunters_trailhead", "inspect_spoor", 0)
	var s1_unchanged := (
		RealmRng.hash_variant(ast.combat_sim.get_slot_state(1)) == s1_combat_b
		and RealmRng.hash_variant(ast.campcraft_sim.get_slot_state(1)) == s1_camp_b
		and RealmRng.hash_variant(ast.stealth_sim.get_slot_state(1)) == s1_stealth_b
		and RealmRng.hash_variant(ast.stealth_sim.get_lock_state("valley_wardlock_s1")) == s1_lock_b
		and RealmRng.hash_variant((ast.horsemanship_sim.export_state_dict().get("slots", {}) as Dictionary).get("1", {})) == s1_horse_b
		and RealmRng.hash_variant(ast.retinue_sim.get_slot_state(1)) == s1_ret_b
		and RealmRng.hash_variant(ast.wildlife_sim.get_slot_ledger(1)) == s1_wild_b
		and (nf.get_journal(1).size() if nf.has_slot(1) else 0) == s1_nf_b
	)
	_ok(
		s1_unchanged,
		"W7-25 Slot 0 actions across all 6 stations cause ZERO bleed into Slot 1 simulators or NoticeFeed"
	)

	# Now mutate Slot 1 across all 6 stations and verify Slot 0 is 100% untouched!
	var s0_combat_b := RealmRng.hash_variant(ast.combat_sim.get_slot_state(0))
	var s0_camp_b := RealmRng.hash_variant(ast.campcraft_sim.get_slot_state(0))
	var s0_stealth_b := RealmRng.hash_variant(ast.stealth_sim.get_slot_state(0))
	var s0_horse_b := RealmRng.hash_variant((ast.horsemanship_sim.export_state_dict().get("slots", {}) as Dictionary).get("0", {}))
	var s0_ret_b := RealmRng.hash_variant(ast.retinue_sim.get_slot_state(0))
	var s0_wild_b := RealmRng.hash_variant(ast.wildlife_sim.get_slot_ledger(0))
	var s0_nf_b := nf.get_journal(0).size()

	ast.perform_station_action("sparring_ring", "perfect_parry", 1)
	ast.perform_station_action("travellers_hearth", "brew_pottage", 1)
	ast.perform_station_action("guild_strongbox", "disarm_crossbow_trap", 1)
	ast.perform_station_action("royal_stables", "groom_destrier", 1)      # was the farrier's shoes, no longer sold (W7-18a)
	ast.perform_station_action("war_council_table", "sound_rally_horn", 1)
	ast.perform_station_action("hunters_trailhead", "inspect_spoor", 1)
	var s0_unchanged := (
		RealmRng.hash_variant(ast.combat_sim.get_slot_state(0)) == s0_combat_b
		and RealmRng.hash_variant(ast.campcraft_sim.get_slot_state(0)) == s0_camp_b
		and RealmRng.hash_variant(ast.stealth_sim.get_slot_state(0)) == s0_stealth_b
		and RealmRng.hash_variant((ast.horsemanship_sim.export_state_dict().get("slots", {}) as Dictionary).get("0", {})) == s0_horse_b
		and RealmRng.hash_variant(ast.retinue_sim.get_slot_state(0)) == s0_ret_b
		and RealmRng.hash_variant(ast.wildlife_sim.get_slot_ledger(0)) == s0_wild_b
		and nf.get_journal(0).size() == s0_nf_b
	)
	var s1_mutated := (
		RealmRng.hash_variant(ast.combat_sim.get_slot_state(1)) != s1_combat_b
		and RealmRng.hash_variant(ast.campcraft_sim.get_slot_state(1)) != s1_camp_b
		and RealmRng.hash_variant(ast.stealth_sim.get_slot_state(1)) != s1_stealth_b
		and RealmRng.hash_variant((ast.horsemanship_sim.export_state_dict().get("slots", {}) as Dictionary).get("1", {})) != s1_horse_b
		and RealmRng.hash_variant(ast.retinue_sim.get_slot_state(1)) != s1_ret_b
		and RealmRng.hash_variant(ast.wildlife_sim.get_slot_ledger(1)) != s1_wild_b
	)
	_ok(
		s0_unchanged and s1_mutated,
		"W7-26 Slot 1 mutates all 6 simulators independently with ZERO bleed into Slot 0"
	)

	var sb_hist_s0 := valley.sound_bank.history_for_slot(0)
	var sb_caps_s0 := valley.sound_bank.captions_for_slot(0)
	_ok(
		disk_audio_ok and AudioServer.is_bus_mute(0) and sb_hist_s0.size() >= 10 and sb_caps_s0.size() >= 6,
		"W7-27 All station SFX cues dispatch real on-disk 146-SFX MP3s + CaptionStrip with headless mute preserved",
		"cues=%s hist=%d caps=%d" % [str(verified_cues), sb_hist_s0.size(), sb_caps_s0.size()]
	)

	# --------------------------------------------------------------------------
	# Section 4: Canonical `menu_back` & Full Modal Mutual Exclusion
	# --------------------------------------------------------------------------
	print("\n== 4. Canonical `menu_back` Closing & Modal Mutual Exclusion")
	valley.action_open_activity_station("sparring_ring")
	await _render_frames(1)
	var open_before_back := ast.is_modal_open() and (not valley.player_ctrl.input_enabled)
	_dispatch_action(valley, &"menu_back")
	await _render_frames(1)
	_ok(
		open_before_back and (not ast.is_modal_open()) and (not valley.pause_menu.visible) and valley.player_ctrl.input_enabled,
		"W7-28 Canonical `menu_back` closes Activity Station modal cleanly without opening PauseMenu"
	)

	valley.action_open_activity_station("travellers_hearth")
	await _render_frames(1)
	valley.pause_menu.open()
	await _render_frames(1)
	var closed_on_pause := (not ast.is_modal_open()) and valley.pause_menu.visible
	valley.pause_menu.close(false)
	await _render_frames(1)
	_ok(
		closed_on_pause and (not valley.pause_menu.visible) and valley.player_ctrl.input_enabled,
		"W7-29 Opening ValleyPauseMenu enforces strict mutual exclusion and closes active Activity Station"
	)

	valley.action_open_activity_station("guild_strongbox")
	await _render_frames(1)
	valley.action_toggle_photo_mode(true)
	await _render_frames(2)
	var closed_on_photo := (not ast.is_modal_open()) and orch.is_photo_mode_open()
	valley.action_toggle_photo_mode(false)
	await _render_frames(2)

	valley.action_open_activity_station("royal_stables")
	await _render_frames(1)
	valley.action_open_codex()
	await _render_frames(1)
	var closed_on_codex := (not ast.is_modal_open()) and orch.is_codex_open()
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		closed_on_photo and closed_on_codex,
		"W7-30 PhotoMode & WorldCodex enforce strict mutual exclusion with Activity Station modal"
	)

	valley.action_open_activity_station("war_council_table")
	await _render_frames(1)
	valley.action_open_atlas()
	await _render_frames(1)
	var closed_on_atlas := (not ast.is_modal_open()) and orch.is_atlas_open()
	valley.action_close_atlas()
	await _render_frames(1)
	valley.action_open_activity_station("hunters_trailhead")
	await _render_frames(1)
	var mrect := ast.get_modal_rect()
	var upright_open := ast.is_modal_upright() and mrect.size.x >= 500.0 and mrect.size.y >= 300.0
	valley.action_close_activity_station(false)
	_ok(
		closed_on_atlas and upright_open,
		"W7-31 Atlas mutual exclusion works & Activity Station UiSkin modal renders upright cleanly",
		"modal_rect=%s" % str(mrect)
	)

	# --------------------------------------------------------------------------
	# Section 5: Lossless `$i64` export_state_dict() / import_state_dict() Round-Trip
	# --------------------------------------------------------------------------
	print("\n== 5. Lossless `$i64` State Persistence & Canonical SHA-256 Digest")
	var exported := ast.export_state_dict()
	var pre_digest := ast.state_digest()
	var json_str := JSON.stringify(exported)
	var parsed: Variant = JSON.parse_string(json_str)
	var has_i64_tag := json_str.find("\"$i64\"") >= 0

	var clone_st := ValleyActivityStations.new(4242)
	var imp_res := clone_st.import_state_dict(parsed as Dictionary) if parsed is Dictionary else {"ok": false}
	var post_digest := clone_st.state_digest()
	var expected_tag := ValleyActivityStations.STATION_STATE_TAG | int(imp_res.get("total_actions", 0))
	var tag_preserved := int(imp_res.get("state_tag_i64", 0)) == expected_tag
	var sub_digests_match := (
		clone_st.combat_sim.state_digest() == ast.combat_sim.state_digest()
		and clone_st.campcraft_sim.state_digest() == ast.campcraft_sim.state_digest()
		and clone_st.stealth_sim.state_digest() == ast.stealth_sim.state_digest()
		and clone_st.horsemanship_sim.state_digest() == ast.horsemanship_sim.state_digest()
		and clone_st.retinue_sim.state_digest() == ast.retinue_sim.state_digest()
		and clone_st.wildlife_sim.state_digest() == ast.wildlife_sim.state_digest()
	)
	clone_st.clear_stations()
	clone_st.free()

	_ok(
		bool(imp_res.get("ok", false)) and has_i64_tag and tag_preserved and int(imp_res.get("slots", 0)) == 2,
		"W7-32 Lossless `$i64` export_state_dict() -> JSON -> import_state_dict() preserves >2^53 tags & 2 slots",
		"total_actions=%d slots=%d" % [int(imp_res.get("total_actions", 0)), int(imp_res.get("slots", 0))]
	)
	_ok(
		pre_digest != "" and pre_digest == post_digest and sub_digests_match,
		"W7-33 Cloned ValleyActivityStations & all 6 sub-simulators match bit-identical SHA-256 digest",
		"digest=%s" % pre_digest.substr(0, 16)
	)

	# --------------------------------------------------------------------------
	# Section 6: Clean Teardown (0 Orphans, Exact Ambience FX) & Static Hygiene
	# --------------------------------------------------------------------------
	print("\n== 6. Clean Return-to-Menu Teardown, Static Hygiene & Bit-Identical Digest")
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
		"W7-34 Return to Main Menu teardown leaves 0 leaked orphan nodes & exact Ambience bus FX",
		"orphans=%d->%d->%d amb_fx=%d->%d->%d" % [base_orphans, after_menu_orphans, final_orphans, base_amb_fx, after_menu_amb_fx, final_amb_fx]
	)

	# Static hygiene audit on Wave 7 owned scripts
	var hygiene_files: Array[String] = [
		"res://scenes/valley/valley_activity_stations.gd",
		"res://scenes/valley/living_valley.gd",
	]
	var bad_rx := RegEx.new()
	bad_rx.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+|randf\\(|randi\\(|RandomNumberGenerator|var_to_bytes\\(|store_var\\()\\b")
	var hygiene_hits: Array[String] = []
	for fp: String in hygiene_files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li].strip_edges()
			if ln.begins_with("#"):
				continue
			if bad_rx.search(ln) != null:
				hygiene_hits.append("%s:%d" % [fp, li + 1])
	_ok(
		hygiene_hits.is_empty(),
		"W7-35 Static hygiene check confirms 0 raw keys, 0 raw RNG & 0 var_to_bytes/store_var",
		"hits=%s" % str(hygiene_hits)
	)

	_digest_payload = {
		"stations": seen_ids,
		"receipts": station_receipts,
		"verified_cues": verified_cues,
		"state_digest": pre_digest,
		"passed_so_far": _passed,
		"failed_so_far": _failed,
	}
	var wave7_digest := RealmRng.hash_variant(_digest_payload)
	_ok(
		wave7_digest.length() == 64 and _failed == 0,
		"W7-36 Canonical WAVE7_VALLEY_DIGEST computed with 0 failures",
		wave7_digest.substr(0, 16)
	)

	_remove_dir_recursive(tmp_root)
	print("\n======================================================================")
	print("WAVE7_VALLEY_RESULTS passed=%d failed=%d" % [_passed, _failed])
	print("WAVE7_VALLEY_DIGEST=%s" % wave7_digest)
	if _failed > 0:
		printerr("FAILURES: %s" % str(_failures))
	quit(0 if _failed == 0 else 1)
