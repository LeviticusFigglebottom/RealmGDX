extends SceneTree
## Wave 9C Living Valley Wilderness Exploration Sites Verification Suite (38 Gates).
##
## Verifies end-to-end inside live LivingValley (booted via RealmLauncher):
##   1. Grounded mounting of all 4 Belorgard countryside wilderness landmarks
##      (`herbalist_glade`, `standing_stone_shrine`, `wildlife_tracking_blind`, `quarry_outcrop`),
##      abs(y - terrain_h) <= 0.15 m, safe clearance >= 6.0 m from ALL 5 Waystones,
##      6 Wave 7 Activity Stations, 3 Wave 8A Road Encounters (including patrol endpoints),
##      hamlet buildings, and swimming cove.
##   2. Live end-to-end actions across all 4 wilderness sites backed by real canonical simulators:
##      - HerbalismSim + ItemLedger (gather herbs, brew poultice, log botanical survey note)
##      - AstronomyOmensSim + WeatherClimateSim + AdaptiveMusicDirector (celestial alignment,
##        offering candle, roadfarer's blessing + live NoticeFeed toast)
##      - WildlifeEcologySim (G-33 colour-blind shape spoor inspection, $i64 wind-scent bearing,
##        valley wildlife census)
##      - MiningFoundrySim + ItemLedger (chip iron seam, assay mineral purity, load salvaged ore)
##   3. Strict 2-player multi-slot isolation (Slot 0 vs Slot 1 zero cross-slot bleed).
##   4. Upright Hearthfolk UiSkin overlay layout at 1280x720 and 1920x1080 (zero clipping,
##      zero rotation), Esc close restoration, tab switching & full modal mutual exclusion.
##   5. Lossless `$i64` JSON save/load round-trip AND live `.rlmsav` quick-save/load exact equality.
##   6. 0-orphan teardown delta, static hygiene audit & bit-identical `WAVE9_WILDERNESS_DIGEST`.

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


static func _dist_xz_to_box(p: Vector3, box_min: Vector3, box_max: Vector3) -> float:
	var dx := maxf(box_min.x - p.x, maxf(0.0, p.x - box_max.x))
	var dz := maxf(box_min.z - p.z, maxf(0.0, p.z - box_max.z))
	return Vector2(dx, dz).length()


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== WAVE 9C LIVING VALLEY WILDERNESS EXPLORATION SITES SUITE (38 GATES) ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("wave9_valley_wilderness_test_%d" % OS.get_process_id())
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
	# Section 1: Boot, Terrain Grounding & Spatial Clearance (>= 6.0 m)
	# --------------------------------------------------------------------------
	print("\n== 1. LivingValley Boot, Terrain Grounding & Spatial Non-Overlap (>= 6.0 m)")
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
	var wild: ValleyWildernessSites = valley.wilderness_sites if valley != null else null
	var nf: NoticeFeed = valley.session.notice_feed if (valley != null and valley.session != null) else null
	var ledger: ItemLedger = valley.session.m9_world.item_ledger if (valley != null and valley.session != null and valley.session.m9_world != null) else null

	# Lock road patrol auto-tick so quick-save digest comparisons stay strictly deterministic
	if enc != null:
		enc.auto_tick_enabled = false
		enc.set_patrol_elapsed_ms(4000)

	_ok(
		bool(launch_res.get("ok", false)) and valley != null and orch != null
		and phub != null and ast != null and enc != null and wild != null
		and valley.sound_bank != null and nf != null and ledger != null
		and wild.site_count() == 4 and enc.encounter_count() == 3
		and ast.station_count() == 6 and phub.waystone_count() == 5,
		"W9-01 LivingValley boots with 4 ValleyWildernessSites alongside 3 Encounters, 6 Stations & 5 Waystones",
		"wilderness=%d encounters=%d stations=%d waystones=%d" % [
			wild.site_count() if wild != null else 0,
			enc.encounter_count() if enc != null else 0,
			ast.station_count() if ast != null else 0,
			phub.waystone_count() if phub != null else 0,
		]
	)

	var site_list := wild.list_sites()
	var site_positions := valley.get_wilderness_site_positions()
	var seen_ids: Array[String] = []
	var pos_ok := site_list.size() == 4 and site_positions.size() == 4
	for s: Dictionary in site_list:
		var sid_s := String(s.get("id", ""))
		seen_ids.append(sid_s)
		var wp: Variant = s.get("world_pos")
		if not (wp is Vector3) or not (wp as Vector3).is_finite() or not site_positions.has(sid_s):
			pos_ok = false
	_ok(
		pos_ok and seen_ids == ValleyWildernessSites.SITE_ORDER,
		"W9-02 All 4 wilderness sites expose finite positions & canonical IDs",
		"ids=%s" % str(seen_ids)
	)

	var max_ground_err := 0.0
	for sid_s: String in ValleyWildernessSites.SITE_ORDER:
		var wp: Vector3 = site_positions[sid_s] as Vector3
		var th := ValleyWildernessSites.sample_terrain_y(valley.world, wp.x, wp.z)
		max_ground_err = maxf(max_ground_err, absf(wp.y - th))
	_ok(
		max_ground_err <= 0.15,
		"W9-03 All 4 wilderness sites grounded flush on live valley terrain (abs(y - h) <= 0.15 m)",
		"max_err=%.4fm" % max_ground_err
	)

	# Clearance >= 6.0 m vs ALL 5 Waystones, 6 Wave 7 Stations, 3 Wave 8A Road Encounters (incl. patrol endpoints) & siblings
	var min_ws_dist := 999.0
	var min_st_dist := 999.0
	var min_enc_dist := 999.0
	var min_sib_dist := 999.0
	var st_list := ast.list_stations()
	var ws_list := phub.list_waystones()
	var enc_list := enc.list_encounters()
	var patrol_pts: Array[Vector3] = [enc._patrol_start_w, enc._patrol_end_w]
	for i in site_list.size():
		var pi: Vector3 = site_list[i]["world_pos"] as Vector3
		for ws: Dictionary in ws_list:
			var pw: Vector3 = ws["world_pos"] as Vector3
			min_ws_dist = minf(min_ws_dist, Vector2(pi.x - pw.x, pi.z - pw.z).length())
		for st: Dictionary in st_list:
			var ps: Vector3 = st["world_pos"] as Vector3
			min_st_dist = minf(min_st_dist, Vector2(pi.x - ps.x, pi.z - ps.z).length())
		for e: Dictionary in enc_list:
			var pe: Vector3 = e["world_pos"] as Vector3
			min_enc_dist = minf(min_enc_dist, Vector2(pi.x - pe.x, pi.z - pe.z).length())
		for pp: Vector3 in patrol_pts:
			min_enc_dist = minf(min_enc_dist, Vector2(pi.x - pp.x, pi.z - pp.z).length())
		for j in range(i + 1, site_list.size()):
			var pj: Vector3 = site_list[j]["world_pos"] as Vector3
			min_sib_dist = minf(min_sib_dist, Vector2(pi.x - pj.x, pi.z - pj.z).length())
	_ok(
		min_ws_dist >= 6.0 and min_st_dist >= 6.0 and min_enc_dist >= 6.0 and min_sib_dist >= 6.0,
		"W9-04 Safe clearance >= 6.0 m from ALL 5 Waystones, 6 Stations, 3 Road Encounters & siblings",
		"min_ws=%.2fm min_st=%.2fm min_enc=%.2fm min_sib=%.2fm" % [min_ws_dist, min_st_dist, min_enc_dist, min_sib_dist]
	)

	# Clearance >= 6.0 m from ALL hamlet buildings + swimming cove + 0 open-air voxel collisions
	var min_bldg_dist := 999.0
	var solid_hits := 0
	var cove_min := valley.world.world_pos(Vector3(float(ValleyWorld.SWIM_COVE_RECT.position.x), 0.0, float(ValleyWorld.SWIM_COVE_RECT.position.y)))
	var cove_max := valley.world.world_pos(Vector3(float(ValleyWorld.SWIM_COVE_RECT.end.x), 0.0, float(ValleyWorld.SWIM_COVE_RECT.end.y)))
	for s: Dictionary in site_list:
		var wp: Vector3 = s["world_pos"] as Vector3
		var vox: Vector3i = s["voxel"] as Vector3i
		min_bldg_dist = minf(min_bldg_dist, _dist_xz_to_box(wp, cove_min, cove_max))
		for sk: Variant in valley.world.structures.keys():
			var bd: Dictionary = valley.world.structures[sk] as Dictionary
			var orig: Vector3i = bd.get("lot_origin", bd.get("origin", Vector3i.ZERO)) as Vector3i
			var lsz: Vector3i = bd.get("lot_size", Vector3i(116, 120, 112)) as Vector3i
			var bmin := valley.world.world_pos(Vector3(float(orig.x), 0.0, float(orig.z)))
			var bmax := valley.world.world_pos(Vector3(float(orig.x + lsz.x), 0.0, float(orig.z + lsz.z)))
			min_bldg_dist = minf(min_bldg_dist, _dist_xz_to_box(wp, bmin, bmax))
		for dz in range(-6, 7, 6):
			for dx in range(-6, 7, 6):
				if valley.world.volume.get_voxel(vox.x + dx, vox.y + 2, vox.z + dz) != 0:
					solid_hits += 1
	_ok(
		min_bldg_dist >= 6.0 and solid_hits == 0,
		"W9-05 Safe clearance >= 6.0 m from ALL hamlet buildings & cove + 0 solid open-air collisions",
		"min_bldg=%.2fm solid_hits=%d" % [min_bldg_dist, solid_hits]
	)

	# Existing Wave 5 Waystone, Wave 7 Station & Wave 8A Road Encounter `[E]` interact intact
	var orig_pos := valley.player_actor.global_position
	valley.player_actor.global_position = (ast.get_station("sparring_ring")["world_pos"] as Vector3) + Vector3(0.0, 0.1, 1.0)
	_dispatch_action(valley, &"interact")
	await _render_frames(1)
	var reg_st_ok := ast.is_modal_open() and not valley.is_wilderness_site_open()
	valley.action_close_activity_station(false)

	valley.player_actor.global_position = (phub.get_waystone("grand_guild_post")["world_pos"] as Vector3) + Vector3(0.0, 0.1, 1.0)
	_dispatch_action(valley, &"interact")
	await _render_frames(1)
	# UI overhaul: the waystone opens its interaction card, never the codex uninvited.
	var reg_ws_ok := phub.is_card_open() and (not orch.is_codex_open()) and not valley.is_wilderness_site_open()
	phub.close_card()
	valley.sync_modal_input_state(true)
	valley.action_close_codex()

	valley.player_actor.global_position = (enc.get_encounter("salt_caravan")["world_pos"] as Vector3) + Vector3(0.0, 0.1, 1.2)
	_dispatch_action(valley, &"interact")
	await _render_frames(1)
	var reg_enc_ok := valley.is_road_encounter_open() and not valley.is_wilderness_site_open()
	valley.action_close_road_encounter(false)
	await _render_frames(1)
	_ok(
		reg_st_ok and reg_ws_ok and reg_enc_ok,
		"W9-06 Existing Wave 5 Waystones, Wave 7 Stations & Wave 8A Road Encounters `[E]` interact 100% intact"
	)

	# Helper closure: walk beside a wilderness landmark and press canonical `interact`
	var walk_and_interact_site := func(site_id: String) -> bool:
		var sp: Vector3 = wild.get_site(site_id)["world_pos"] as Vector3
		valley.player_actor.global_position = sp + Vector3(0.0, 0.1, 1.4)
		_dispatch_action(valley, &"interact")
		return valley.is_wilderness_site_open() and wild.active_site_id() == site_id

	var disk_audio_ok := true
	var verified_cues: Array[String] = []
	var site_receipts: Dictionary = {}

	# --------------------------------------------------------------------------
	# Section 2: Moonwort Herbalist Glade (HerbalismSim + ItemLedger)
	# --------------------------------------------------------------------------
	print("\n== 2. Moonwort Herbalist Glade (HerbalismSim + ItemLedger)")
	var opened_herb: bool = walk_and_interact_site.call("herbalist_glade")
	await _render_frames(2)
	_ok(
		opened_herb and wild.is_modal_upright() and (not valley.player_ctrl.input_enabled)
		and wild.get_action_button(0) != null and wild.get_action_button(2) != null,
		"W9-07 Walking within 4.5 m of Moonwort Herbalist Glade + `interact` opens upright 3-action overlay"
	)

	var comm_before_herb := (ledger.slot_state(0).get("commodities", {}) as Dictionary).size()
	var nf_j_b := nf.get_journal(0).size()
	wild.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_gather := wild.get_last_action_receipt()
	var s0_herb1 := wild.get_slot_summary(0)
	var comm_after_herb := (ledger.slot_state(0).get("commodities", {}) as Dictionary).size()
	if String((r_gather.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_gather.get("audio_cue", "")))
	_ok(
		bool(r_gather.get("ok", false)) and int(s0_herb1["herbs_gathered"]) >= 2
		and comm_after_herb >= comm_before_herb and comm_after_herb > 0
		and nf.get_journal(0).size() > nf_j_b
		and String(r_gather.get("audio_cue", "")) == "step_grass",
		"W9-08 Herbalist Glade Button 0 gathers Moonwort & Comfrey via HerbalismSim + ItemLedger + step_grass MP3",
		"gathered=%d ledger_stacks=%d" % [int(s0_herb1["herbs_gathered"]), comm_after_herb]
	)

	var items_before_brew := (ledger.slot_state(0).get("items", {}) as Dictionary).size()
	wild.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_brew := wild.get_last_action_receipt()
	var brew_sim: Dictionary = r_brew.get("sim_result", {}) as Dictionary
	var items_after_brew := (ledger.slot_state(0).get("items", {}) as Dictionary).size()
	if String((r_brew.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_brew.get("audio_cue", "")))
	_ok(
		bool(r_brew.get("ok", false)) and int(wild.get_slot_summary(0)["poultices_brewed"]) == 1
		and int(brew_sim.get("poultice_serial", 0)) > RealmRng.MAX_JSON_SAFE_INT
		and items_after_brew > items_before_brew
		and String(r_brew.get("audio_cue", "")) == "mug_set",
		"W9-09 Herbalist Glade Button 1 brews Field Poultice in HerbalismSim -> mints ItemLedger remedy",
		"potency_bps=%d item_id=%d" % [int(brew_sim.get("potency_bps", 0)), int(brew_sim.get("alchemy_item_id", 0))]
	)

	wild.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_note := wild.get_last_action_receipt()
	var note_sim: Dictionary = r_note.get("sim_result", {}) as Dictionary
	var s0_herb_end := wild.get_slot_summary(0)
	if String((r_note.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_note.get("audio_cue", "")))
	site_receipts["herbalist_glade"] = {
		"gathered": int(s0_herb_end["herbs_gathered"]),
		"poultices": int(s0_herb_end["poultices_brewed"]),
		"notes": int(s0_herb_end["botanical_notes_logged"]),
		"catalog_count": wild.herbalism_sim.get_herbal_catalog(0).size(),
	}
	_ok(
		bool(r_note.get("ok", false)) and int(s0_herb_end["botanical_notes_logged"]) == 1
		and int(note_sim.get("entry_id", 0)) > RealmRng.MAX_JSON_SAFE_INT
		and wild.herbalism_sim.get_herbal_catalog(0).size() >= 1
		and String(r_note.get("audio_cue", "")) == "page_turn",
		"W9-10 Herbalist Glade Button 2 logs Botanical Survey Note into Illustrated Herbal + page_turn MP3",
		str(site_receipts["herbalist_glade"])
	)
	valley.action_close_wilderness_site(false)

	# --------------------------------------------------------------------------
	# Section 3: Elder Moss Standing-Stone Wayshrine (Astronomy + Weather + Music)
	# --------------------------------------------------------------------------
	print("\n== 3. Elder Moss Standing-Stone Wayshrine (AstronomyOmensSim + WeatherClimateSim + AdaptiveMusicDirector)")
	var opened_shrine: bool = walk_and_interact_site.call("standing_stone_shrine")
	await _render_frames(2)
	_ok(
		opened_shrine and wild.is_modal_upright(),
		"W9-11 Walking within 4.5 m of Elder Moss Standing-Stone Wayshrine + `interact` opens upright overlay"
	)

	wild.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_align := wild.get_last_action_receipt()
	var a_s0 := wild.astronomy_sim.get_slot_state(0)
	if String((r_align.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_align.get("audio_cue", "")))
	_ok(
		bool(r_align.get("ok", false)) and int(wild.get_slot_summary(0)["alignments_read"]) == 1
		and (a_s0.get("charted_constellations", []) as Array).size() >= 1
		and (a_s0.get("eclipse_predictions", []) as Array).size() >= 1
		and String(r_align.get("audio_cue", "")) == "ui_notice_chime",
		"W9-12 Wayshrine Button 0 reads Celestial Alignment & charts constellation in AstronomyOmensSim",
		"moon=%s charted=%d" % [String(wild.get_slot_summary(0)["last_lunar_phase"]), (a_s0.get("charted_constellations", []) as Array).size()]
	)

	wild.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_candle := wild.get_last_action_receipt()
	var m_candle: Dictionary = r_candle.get("music_receipt", {}) as Dictionary
	if String((r_candle.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_candle.get("audio_cue", "")))
	_ok(
		bool(r_candle.get("ok", false)) and int(wild.get_slot_summary(0)["candles_lit"]) == 1
		and valley.session.weather_sim.get_slot_shelter(0) == 4500
		and bool(m_candle.get("applied", false))
		and orch.current_music_mood() == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT
		and String(r_candle.get("audio_cue", "")) == "matter_ignite",
		"W9-13 Wayshrine Button 1 lights Offering Candle (+shelter in WeatherClimateSim, calm mood, matter_ignite MP3)",
		"shelter=%d mood=%s" % [valley.session.weather_sim.get_slot_shelter(0), String(orch.current_music_mood())]
	)

	var morale_b_bless := int(wild.get_slot_summary(0)["morale_points"])
	var warmth_b_bless := int(wild.get_slot_summary(0)["warmth_bonus"])
	nf_j_b = nf.get_journal(0).size()
	wild.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_bless := wild.get_last_action_receipt()
	var m_bless: Dictionary = r_bless.get("music_receipt", {}) as Dictionary
	var s0_shrine_end := wild.get_slot_summary(0)
	if String((r_bless.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_bless.get("audio_cue", "")))
	site_receipts["standing_stone_shrine"] = {
		"alignments": int(s0_shrine_end["alignments_read"]),
		"candles": int(s0_shrine_end["candles_lit"]),
		"blessings": int(s0_shrine_end["blessings_invoked"]),
		"morale": int(s0_shrine_end["morale_points"]),
		"warmth": int(s0_shrine_end["warmth_bonus"]),
	}
	_ok(
		bool(r_bless.get("ok", false)) and int(s0_shrine_end["blessings_invoked"]) == 1
		and int(s0_shrine_end["morale_points"]) > morale_b_bless
		and int(s0_shrine_end["warmth_bonus"]) > warmth_b_bless
		and bool(m_bless.get("applied", false))
		and orch.current_music_mood() == AdaptiveMusicDirector.STATE_VICTORY_FLOURISH
		and nf.get_journal(0).size() > nf_j_b
		and String(r_bless.get("audio_cue", "")) == "spell_sanctity_cast",
		"W9-14 Wayshrine Button 2 invokes Roadfarer's Blessing (+morale/warmth, victory_flourish, NoticeFeed, spell_sanctity_cast)",
		str(site_receipts["standing_stone_shrine"])
	)
	valley.action_close_wilderness_site(false)

	# --------------------------------------------------------------------------
	# Section 4: Stag-Hollow Spoor & Hunter's Blind (WildlifeEcologySim)
	# --------------------------------------------------------------------------
	print("\n== 4. Stag-Hollow Spoor & Hunter's Blind (WildlifeEcologySim + G-33 Shapes)")
	var opened_blind: bool = walk_and_interact_site.call("wildlife_tracking_blind")
	await _render_frames(2)
	_ok(
		opened_blind and wild.is_modal_upright(),
		"W9-15 Walking within 4.5 m of Stag-Hollow Hunter's Blind + `interact` opens upright overlay"
	)

	wild.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_spoor1 := wild.get_last_action_receipt()
	var sp1_sim: Dictionary = r_spoor1.get("sim_result", {}) as Dictionary
	wild.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_spoor2 := wild.get_last_action_receipt()
	var sp2_sim: Dictionary = r_spoor2.get("sim_result", {}) as Dictionary
	if String((r_spoor1.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_spoor1.get("audio_cue", "")))
	_ok(
		bool(r_spoor1.get("ok", false)) and bool(r_spoor2.get("ok", false))
		and bool(sp1_sim.get("colour_blind_active", false)) and bool(sp2_sim.get("colour_blind_active", false))
		and String(sp1_sim.get("shape_glyph", "")) == "chevron_hoof" and String(sp1_sim.get("badge_token", "")) == "^V"
		and String(sp2_sim.get("shape_glyph", "")) == "triple_slash" and String(sp2_sim.get("badge_token", "")) == "///"
		and wild.wildlife_sim.get_slot_spoor_trails(0).size() >= 2,
		"W9-16 Hunter's Blind Button 0 inspects Stag & Wolf spoor with distinct G-33 colour-blind shape tags (^V & ///)",
		"stag=%s wolf=%s trails=%d" % [String(sp1_sim.get("badge_token", "")), String(sp2_sim.get("badge_token", "")), wild.wildlife_sim.get_slot_spoor_trails(0).size()]
	)

	wild.get_action_button(1).pressed.emit() # downwind
	await _render_frames(1)
	var r_scent_down := wild.get_last_action_receipt()
	wild.get_action_button(1).pressed.emit() # crosswind
	await _render_frames(1)
	wild.get_action_button(1).pressed.emit() # upwind
	await _render_frames(1)
	var r_scent_up := wild.get_last_action_receipt()
	var d_down := int(((r_scent_down.get("sim_result", {}) as Dictionary).get("red_deer", {}) as Dictionary).get("detection_distance_mm", 0))
	var d_up := int(((r_scent_up.get("sim_result", {}) as Dictionary).get("red_deer", {}) as Dictionary).get("detection_distance_mm", 0))
	if String((r_scent_down.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_scent_down.get("audio_cue", "")))
	_ok(
		bool(r_scent_down.get("ok", false)) and bool(r_scent_up.get("ok", false))
		and d_down > 0 and d_up > d_down
		and String(r_scent_down.get("audio_cue", "")) == "spell_air_cast",
		"W9-17 Hunter's Blind Button 1 measures live $i64 Wind-Scent Bearing (downwind < upwind detection)",
		"downwind=%dmm upwind=%dmm" % [d_down, d_up]
	)

	wild.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_census := wild.get_last_action_receipt()
	var cen_sim: Dictionary = r_census.get("sim_result", {}) as Dictionary
	var s0_wild_end := wild.get_slot_summary(0)
	if String((r_census.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_census.get("audio_cue", "")))
	site_receipts["wildlife_tracking_blind"] = {
		"spoor": int(s0_wild_end["spoor_inspected"]),
		"scents": int(s0_wild_end["scent_checks"]),
		"census": int(s0_wild_end["census_submissions"]),
		"herbivores": int(cen_sim.get("herbivore_heads", 0)),
		"predators": int(cen_sim.get("predator_heads", 0)),
	}
	_ok(
		bool(r_census.get("ok", false)) and int(s0_wild_end["census_submissions"]) == 1
		and int(cen_sim.get("herbivore_heads", 0)) > 0 and int(cen_sim.get("predator_heads", 0)) > 0
		and String(r_census.get("audio_cue", "")) == "page_turn",
		"W9-18 Hunter's Blind Button 2 submits live Valley Wildlife Census + page_turn MP3",
		str(site_receipts["wildlife_tracking_blind"])
	)
	valley.action_close_wilderness_site(false)

	# --------------------------------------------------------------------------
	# Section 5: Old Quarry Ore Outcrop & Prospector's Cairn (MiningFoundrySim)
	# --------------------------------------------------------------------------
	print("\n== 5. Old Quarry Ore Outcrop & Prospector's Cairn (MiningFoundrySim + ItemLedger)")
	var opened_quarry: bool = walk_and_interact_site.call("quarry_outcrop")
	await _render_frames(2)
	_ok(
		opened_quarry and wild.is_modal_upright(),
		"W9-19 Walking within 4.5 m of Old Quarry Ore Outcrop + `interact` opens upright overlay"
	)

	wild.get_action_button(0).pressed.emit()
	await _render_frames(1)
	var r_chip := wild.get_last_action_receipt()
	var m_st_chip := wild.mining_sim.get_slot_state(0)
	var raw_iron_after := int((m_st_chip.get("raw_ore_stock", {}) as Dictionary).get("hematite_iron", 0))
	if String((r_chip.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_chip.get("audio_cue", "")))
	_ok(
		bool(r_chip.get("ok", false)) and int(wild.get_slot_summary(0)["ore_chipped_tons"]) == 2
		and raw_iron_after >= 2 and String(r_chip.get("audio_cue", "")) == "clang_metal",
		"W9-20 Quarry Outcrop Button 0 chips Hematite Iron Seam in live MiningFoundrySim + clang_metal MP3",
		"raw_iron=%dt" % raw_iron_after
	)

	var claim_id_s0 := int(wild.get_slot_summary(0)["quarry_claim_id"])
	var purity_before := int(wild.mining_sim.get_claim(claim_id_s0).get("purity_bp", 0))
	wild.get_action_button(1).pressed.emit()
	await _render_frames(1)
	var r_assay := wild.get_last_action_receipt()
	var purity_after := int(wild.mining_sim.get_claim(claim_id_s0).get("purity_bp", 0))
	if String((r_assay.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_assay.get("audio_cue", "")))
	_ok(
		bool(r_assay.get("ok", false)) and int(wild.get_slot_summary(0)["assays_completed"]) == 1
		and purity_after > purity_before and String(r_assay.get("audio_cue", "")) == "step_stone_1",
		"W9-21 Quarry Outcrop Button 1 assays & concentrates mineral purity (+600 bp) + step_stone_1 MP3",
		"purity_bp=%d->%d" % [purity_before, purity_after]
	)

	var coin_before_load := int(wild.get_slot_summary(0)["coin_cp"])
	var lcoin_before := int(ledger.slot_state(0).get("coin", 0))
	wild.get_action_button(2).pressed.emit()
	await _render_frames(1)
	var r_load := wild.get_last_action_receipt()
	var s0_q_end := wild.get_slot_summary(0)
	var lcoin_after := int(ledger.slot_state(0).get("coin", 0))
	var comms_s0: Dictionary = ledger.slot_state(0).get("commodities", {}) as Dictionary
	# What the haulers pay for leaves with them (cloud Z; before, the ore stayed in the pack and could be sold again).
	var has_ferrous_comm := comms_s0.has("ferrous.deep|raw|prime") or comms_s0.has("ferrous.deep|raw|common")
	if String((r_load.get("audio_receipt", {}) as Dictionary).get("source", "")) != "disk":
		disk_audio_ok = false
	verified_cues.append(String(r_load.get("audio_cue", "")))
	site_receipts["quarry_outcrop"] = {
		"chipped": int(s0_q_end["ore_chipped_tons"]),
		"assays": int(s0_q_end["assays_completed"]),
		"purity_bp": int(s0_q_end["last_assay_purity_bp"]),
		"loads": int(s0_q_end["ore_loaded_loads"]),
		"salvage_cp": int(s0_q_end["salvage_coin_cp"]),
	}
	_ok(
		bool(r_load.get("ok", false)) and int(s0_q_end["ore_loaded_loads"]) == 1
		and int(s0_q_end["coin_cp"]) > coin_before_load and lcoin_after > lcoin_before
		and not has_ferrous_comm and String(r_load.get("audio_cue", "")) == "ui_coin_clink",
		"W9-22 Quarry Outcrop Button 2 sells a load of ore to the haulers: coin in ledger & purse, the ore gone + ui_coin_clink MP3",
		str(site_receipts["quarry_outcrop"])
	)
	valley.action_close_wilderness_site(false)
	valley.player_actor.global_position = orig_pos

	var sb_hist_s0 := valley.sound_bank.history_for_slot(0)
	_ok(
		disk_audio_ok and AudioServer.is_bus_mute(0) and sb_hist_s0.size() >= 12,
		"W9-23 All 12+ wilderness action cues dispatch verified on-disk SoundBank MP3s (headless mute preserved)",
		"cues=%d hist=%d" % [verified_cues.size(), sb_hist_s0.size()]
	)

	# --------------------------------------------------------------------------
	# Section 6: Strict Multi-Slot Isolation (Slot 0 vs Slot 1)
	# --------------------------------------------------------------------------
	print("\n== 6. Strict Multi-Slot Isolation (Slot 0 vs Slot 1)")
	wild.register_slot(1, {"display_name": "Scout Wayfarer S1"})
	var s1_sum_b := RealmRng.hash_variant(wild.get_slot_summary(1))
	var s1_herb_b := RealmRng.hash_variant(wild.herbalism_sim.get_slot_state(1))
	var s1_astro_b := RealmRng.hash_variant(wild.astronomy_sim.get_slot_state(1))
	var s1_wild_b := RealmRng.hash_variant(wild.wildlife_sim.get_slot_ledger(1))
	var s1_mine_b := RealmRng.hash_variant(wild.mining_sim.get_slot_state(1))
	var s1_ldgr_b := RealmRng.hash_variant(ledger.slot_state(1))
	var s1_nf_b := nf.get_journal(1).size() if nf.has_slot(1) else 0
	_ok(
		wild.has_slot(1) and s1_sum_b != "" and s1_herb_b != "" and s1_astro_b != ""
		and s1_wild_b != "" and s1_mine_b != "" and s1_ldgr_b != "",
		"W9-24 register_slot(1) initializes independent Slot 1 state across all 4 simulators & ItemLedger"
	)

	# Mutate Slot 0 across all 4 wilderness sites and assert Slot 1 is 100% untouched
	wild.perform_site_action("herbalist_glade", "gather_herbs", 0)
	wild.perform_site_action("standing_stone_shrine", "read_celestial_alignment", 0)
	wild.perform_site_action("wildlife_tracking_blind", "inspect_spoor", 0)
	wild.perform_site_action("quarry_outcrop", "chip_ore_seam", 0)
	var s1_untouched := (
		RealmRng.hash_variant(wild.get_slot_summary(1)) == s1_sum_b
		and RealmRng.hash_variant(wild.herbalism_sim.get_slot_state(1)) == s1_herb_b
		and RealmRng.hash_variant(wild.astronomy_sim.get_slot_state(1)) == s1_astro_b
		and RealmRng.hash_variant(wild.wildlife_sim.get_slot_ledger(1)) == s1_wild_b
		and RealmRng.hash_variant(wild.mining_sim.get_slot_state(1)) == s1_mine_b
		and RealmRng.hash_variant(ledger.slot_state(1)) == s1_ldgr_b
		and (nf.get_journal(1).size() if nf.has_slot(1) else 0) == s1_nf_b
	)
	_ok(
		s1_untouched,
		"W9-25 Slot 0 actions across all 4 wilderness sites cause ZERO bleed into Slot 1"
	)

	# Mutate Slot 1 across all 4 wilderness sites and assert Slot 0 & local music mood are 100% untouched
	var s0_sum_b := RealmRng.hash_variant(wild.get_slot_summary(0))
	var s0_herb_b := RealmRng.hash_variant(wild.herbalism_sim.get_slot_state(0))
	var s0_astro_b := RealmRng.hash_variant(wild.astronomy_sim.get_slot_state(0))
	var s0_wild_b := RealmRng.hash_variant(wild.wildlife_sim.get_slot_ledger(0))
	var s0_mine_b := RealmRng.hash_variant(wild.mining_sim.get_slot_state(0))
	var s0_ldgr_b := RealmRng.hash_variant(ledger.slot_state(0))
	var s0_nf_b := nf.get_journal(0).size()
	var s0_mood_b := orch.current_music_mood()

	wild.perform_site_action("herbalist_glade", "gather_herbs", 1)
	wild.perform_site_action("herbalist_glade", "log_botanical_note", 1)
	wild.perform_site_action("standing_stone_shrine", "read_celestial_alignment", 1)
	wild.perform_site_action("standing_stone_shrine", "light_offering_candle", 1)
	wild.perform_site_action("wildlife_tracking_blind", "inspect_spoor", 1)
	wild.perform_site_action("wildlife_tracking_blind", "submit_wildlife_census", 1)
	wild.perform_site_action("quarry_outcrop", "chip_ore_seam", 1)
	wild.perform_site_action("quarry_outcrop", "load_salvaged_ore", 1)

	var s0_untouched := (
		RealmRng.hash_variant(wild.get_slot_summary(0)) == s0_sum_b
		and RealmRng.hash_variant(wild.herbalism_sim.get_slot_state(0)) == s0_herb_b
		and RealmRng.hash_variant(wild.astronomy_sim.get_slot_state(0)) == s0_astro_b
		and RealmRng.hash_variant(wild.wildlife_sim.get_slot_ledger(0)) == s0_wild_b
		and RealmRng.hash_variant(wild.mining_sim.get_slot_state(0)) == s0_mine_b
		and RealmRng.hash_variant(ledger.slot_state(0)) == s0_ldgr_b
		and nf.get_journal(0).size() == s0_nf_b
		and orch.current_music_mood() == s0_mood_b
	)
	var s1_mutated := (
		RealmRng.hash_variant(wild.get_slot_summary(1)) != s1_sum_b
		and RealmRng.hash_variant(wild.herbalism_sim.get_slot_state(1)) != s1_herb_b
		and RealmRng.hash_variant(wild.astronomy_sim.get_slot_state(1)) != s1_astro_b
		and RealmRng.hash_variant(wild.wildlife_sim.get_slot_ledger(1)) != s1_wild_b
		and RealmRng.hash_variant(wild.mining_sim.get_slot_state(1)) != s1_mine_b
		and RealmRng.hash_variant(ledger.slot_state(1)) != s1_ldgr_b
	)
	_ok(
		s0_untouched and s1_mutated,
		"W9-26 Slot 1 mutates all 4 wilderness sites independently with ZERO bleed into Slot 0 or local music"
	)

	# --------------------------------------------------------------------------
	# Section 7: Upright UiSkin Layout (1280x720 & 1920x1080), Esc Close & Mutual Exclusion
	# --------------------------------------------------------------------------
	print("\n== 7. Upright Hearthfolk UiSkin Layout, Esc Restoration & Mutual Exclusion")
	var layout_ok := true
	var layout_details: Array[String] = []
	for res_v: Vector2 in [Vector2(1280.0, 720.0), Vector2(1920.0, 1080.0)]:
		for sid_s: String in ValleyWildernessSites.SITE_ORDER:
			valley.action_open_wilderness_site(sid_s, 0)
			await _render_frames(1)
			var rect := wild.apply_layout_for_size(res_v)
			var in_bounds := rect.position.x >= 0.0 and rect.position.y >= 0.0 \
				and rect.end.x <= res_v.x + 0.5 and rect.end.y <= res_v.y + 0.5 \
				and rect.size.x >= 520.0 * res_v.y / 900.0 - 1.0 and rect.size.y >= 260.0 * res_v.y / 900.0
			# UI overhaul: the overlay is the shared interaction card, 520 du wide on the 900-du canvas (416 px at
			# 720p, 624 px at 1080p) and as tall as its contents; the old fixed pixel minimums are scaled to match.
			var upright := wild.is_modal_upright()
			if not in_bounds or not upright:
				layout_ok = false
			layout_details.append("%dx%d:%s=%dx%d" % [int(res_v.x), int(res_v.y), sid_s.substr(0, 6), int(rect.size.x), int(rect.size.y)])
	valley.action_close_wilderness_site(false)
	_ok(
		layout_ok,
		"W9-27 Upright Hearthfolk UiSkin overlay fits cleanly with 0 clipping & 0 rotation at 1280x720 & 1920x1080",
		", ".join(layout_details)
	)

	valley.action_open_wilderness_site("standing_stone_shrine", 0)
	await _render_frames(1)
	var open_before_esc := valley.is_wilderness_site_open() and (not valley.player_ctrl.input_enabled)
	_dispatch_action(valley, &"menu_back")
	await _render_frames(1)
	var closed_after_esc := (not valley.is_wilderness_site_open()) and (not valley.pause_menu.visible) and valley.player_ctrl.input_enabled

	valley.action_open_wilderness_site("quarry_outcrop", 0)
	await _render_frames(1)
	_dispatch_action(valley, &"ui_cancel")
	await _render_frames(1)
	var closed_after_cancel := (not valley.is_wilderness_site_open()) and valley.player_ctrl.input_enabled
	_ok(
		open_before_esc and closed_after_esc and closed_after_cancel,
		"W9-28 Canonical `menu_back` & `ui_cancel` close wilderness overlay cleanly & restore movement"
	)

	# Full modal mutual exclusion across PauseMenu, ActivityStations, RoadEncounters & WorldCodex
	valley.action_open_wilderness_site("herbalist_glade", 0)
	await _render_frames(1)
	valley.pause_menu.open()
	await _render_frames(1)
	var excl_pause := (not valley.is_wilderness_site_open()) and valley.pause_menu.visible
	valley.pause_menu.close(false)
	await _render_frames(1)

	valley.action_open_wilderness_site("standing_stone_shrine", 0)
	await _render_frames(1)
	valley.action_open_activity_station("sparring_ring", 0)
	await _render_frames(1)
	var excl_station := (not valley.is_wilderness_site_open()) and ast.is_modal_open()

	valley.action_open_wilderness_site("wildlife_tracking_blind", 0)
	await _render_frames(1)
	var excl_station_rev := valley.is_wilderness_site_open() and (not ast.is_modal_open())

	valley.action_open_road_encounter("salt_caravan", 0)
	await _render_frames(1)
	var excl_enc := (not valley.is_wilderness_site_open()) and valley.is_road_encounter_open()

	valley.action_open_wilderness_site("quarry_outcrop", 0)
	await _render_frames(1)
	var excl_enc_rev := valley.is_wilderness_site_open() and (not valley.is_road_encounter_open())

	valley.action_open_codex()
	await _render_frames(1)
	var excl_codex := (not valley.is_wilderness_site_open()) and orch.is_codex_open()
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		excl_pause and excl_station and excl_station_rev and excl_enc and excl_enc_rev and excl_codex,
		"W9-29 Full modal mutual exclusion holds across PauseMenu, ActivityStations, RoadEncounters & WorldCodex"
	)

	# The site is on the shared interaction card, which has no quick-switcher tabs (docs/UI_GODOT_AUDIT_SPEC.md
	# section 7): opening another site replaces what the one card shows.
	valley.action_open_wilderness_site("herbalist_glade", 0)
	await _render_frames(1)
	var tabs_ok := true
	for sid_s: String in ValleyWildernessSites.SITE_ORDER:
		valley.action_open_wilderness_site(sid_s, 0)
		await _render_frames(1)
		if wild.active_site_id() != sid_s or not wild.is_modal_upright() or not orch.is_interaction_card_open():
			tabs_ok = false
	valley.action_close_wilderness_site(false)
	_ok(
		tabs_ok,
		"W9-30 The one interaction card switches cleanly across all 4 landmarks"
	)

	# --------------------------------------------------------------------------
	# Section 8: Lossless $i64 Save/Load Round-Trip (Standalone JSON & Live .rlmsav)
	# --------------------------------------------------------------------------
	print("\n== 8. Lossless $i64 Save/Load Round-Trip & Accounting Integrity")
	var exported := valley.export_wilderness_sites_state()
	var pre_digest := wild.state_digest()
	var json_str := JSON.stringify(exported)
	var parsed: Variant = JSON.parse_string(json_str)
	var has_i64_tag := json_str.find("\"$i64\"") >= 0

	var clone_wild := ValleyWildernessSites.new(4242)
	var bad_imp := clone_wild.import_state_dict({"format": "bogus/0"})
	var imp_ok := clone_wild.import_state_dict(parsed as Dictionary) if parsed is Dictionary else false
	var post_digest := clone_wild.state_digest()
	var sub_match := (
		clone_wild.herbalism_sim.state_hash() == wild.herbalism_sim.state_hash()
		and clone_wild.astronomy_sim.state_hash() == wild.astronomy_sim.state_hash()
		and clone_wild.wildlife_sim.state_digest() == wild.wildlife_sim.state_digest()
		and clone_wild.mining_sim.state_hash() == wild.mining_sim.state_hash()
	)
	clone_wild.prepare_for_teardown()
	clone_wild.free()

	_ok(
		imp_ok and (not bad_imp) and has_i64_tag,
		"W9-31 Lossless `$i64` export_state_dict() -> JSON -> import_state_dict() -> bool & malformed reject",
		"has_i64=%s" % str(has_i64_tag)
	)
	_ok(
		pre_digest != "" and pre_digest == post_digest and sub_match,
		"W9-32 Cloned ValleyWildernessSites & all 4 sub-simulators match bit-identical SHA-256 digest",
		"digest=%s" % pre_digest.substr(0, 16)
	)

	# Live LivingValley Format-3 .rlmsav quick-save & quick-load round-trip
	var prev_patrol_tick: bool = bool(enc.auto_tick_enabled)
	enc.auto_tick_enabled = false
	var pre_enc_digest := enc.state_digest()
	valley.quick_save_base = saves_dir.path_join("wave9_wild_quick.rlmsav")
	var qsave := valley.action_quick_save(true)
	wild.perform_site_action("quarry_outcrop", "chip_ore_seam", 0)
	var mutated_digest := wild.state_digest()
	var qload := valley.action_quick_load(true)
	if valley.road_encounters != null:
		valley.road_encounters.auto_tick_enabled = false
	await _render_frames(3)
	var restored_digest := valley.wilderness_sites.state_digest()
	var restored_enc_digest := valley.road_encounters.state_digest()
	if valley.road_encounters != null:
		valley.road_encounters.auto_tick_enabled = prev_patrol_tick
	_ok(
		bool(qsave.get("ok", false)) and bool(qload.get("ok", false))
		and mutated_digest != pre_digest and restored_digest == pre_digest
		and restored_enc_digest == pre_enc_digest,
		"W9-33 Live LivingValley .rlmsav quick-save/load restores exact Wilderness & Road Encounters digests",
		"pre=%s restored=%s" % [pre_digest.substr(0, 12), restored_digest.substr(0, 12)]
	)

	var acct := valley.wilderness_sites.mining_sim.verify_accounting_balance()
	_ok(
		bool(acct.get("ok", false)) and int(acct.get("drift_cp", -1)) == 0,
		"W9-34 MiningFoundrySim verifies exact 0 cp accounting conservation across all slots & treasury",
		"drift_cp=%d" % int(acct.get("drift_cp", -1))
	)

	# Cycle hamlet cleanly and verify all 4 wilderness sites re-ground cleanly on hamlet #1
	valley.action_cycle_hamlet()
	await _render_frames(3)
	var cyc_err := 0.0
	for sid_s: String in ValleyWildernessSites.SITE_ORDER:
		var wp: Vector3 = valley.get_wilderness_site_positions()[sid_s] as Vector3
		cyc_err = maxf(cyc_err, absf(wp.y - ValleyWildernessSites.sample_terrain_y(valley.world, wp.x, wp.z)))
	_ok(
		valley.wilderness_sites.site_count() == 4 and cyc_err <= 0.15,
		"W9-35 Hamlet cycle cleanly rebuilds & re-grounds all 4 wilderness sites (<= 0.15 m)",
		"hamlet=%s max_err=%.4fm" % [valley.session.settlement_name(), cyc_err]
	)

	# --------------------------------------------------------------------------
	# Section 9: Clean 0-Orphan Teardown, Static Hygiene & Canonical Digest
	# --------------------------------------------------------------------------
	print("\n== 9. Clean Teardown (0 Orphans), Static Hygiene & Canonical SHA-256 Digest")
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
		"W9-36 LivingValley.prepare_for_teardown() + return-to-menu leaves 0 orphan delta & exact Ambience FX",
		"orphans=%d->%d->%d amb_fx=%d->%d->%d" % [base_orphans, after_menu_orphans, final_orphans, base_amb_fx, after_menu_amb_fx, final_amb_fx]
	)

	var hygiene_files: Array[String] = [
		"res://scenes/valley/valley_wilderness_sites.gd",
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
		"W9-37 Static hygiene audit confirms 0 raw keys, 0 raw RNG, 0 var_to_bytes/store_var & 0 singletons",
		"hits=%s" % str(hygiene_hits)
	)

	var digest_payload := {
		"sites": seen_ids,
		"receipts": site_receipts,
		"verified_cues": verified_cues,
		"state_digest": pre_digest,
		"passed_so_far": _passed,
		"failed_so_far": _failed,
	}
	var wave9_digest := RealmRng.hash_variant(digest_payload)
	_ok(
		wave9_digest.length() == 64 and _failed == 0,
		"W9-38 Canonical WAVE9_WILDERNESS_DIGEST computed with 0 failures",
		wave9_digest.substr(0, 16)
	)

	_remove_dir_recursive(tmp_root)
	print("\n======================================================================")
	print("WAVE9_WILDERNESS_RESULTS passed=%d failed=%d" % [_passed, _failed])
	print("WAVE9_WILDERNESS_DIGEST=%s" % wave9_digest)
	if _failed > 0:
		printerr("FAILURES: %s" % str(_failures))
	quit(0 if _failed == 0 else 1)
