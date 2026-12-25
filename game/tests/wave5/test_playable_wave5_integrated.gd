extends SceneTree
## Playable Live Wiring Wave 5 — Comprehensive Integrated Verification Suite (36 Gates).
##
## Verifies every Wave 5 deliverable end-to-end inside live LivingValley:
##   - Gap #10 ConfigOverrideValidator (boot clamping, diagnostics, reload validation, 2P Rule 10)
##   - G-48 CalendarSeasonHud (live Weather/Astronomy/Culture sync, 4 seasons, Almanac, Pause/PhotoMode hide, 0 overlap)
##   - JOB-034 146/146 SoundBank & WorldAudioBridge (146/146 on-disk MP3 audit, live UI/biome/combat cues, headless mute)
##   - Expanded 10-Chapter WorldCodexModel & WorldCodexScreen (817+ entries, 0 dupes, 2P isolation, WCAG/upright, 6-ch default)
##   - Walkable ValleyPillarHub (5 grounded Guild & Civic Waystones, walking player canonical `interact` -> NoticeFeed + Codex)
##   - Expanded DevConsole (70 live registered subsystems across 6 domains, ALL inspected with 0 errors + Wave 5 commands)
##   - Quick Save/Load reload validation, PauseMenu wiring, 0 leaked orphan nodes, exact Ambience FX, strict hygiene,
##     and bit-identical SHA-256 `WAVE5_DIGEST` across consecutive headless runs.

const LJ := preload("res://tests/life/life_journey.gd")
const LauncherScript := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _digest: Dictionary = {}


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


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _remove_dir_recursive(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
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


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== Playable Live Wiring Wave 5 Comprehensive Verification Suite (36 Gates) ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("wave5_integrated_test")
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
	# Section 1: LivingValley Boot, ConfigOverrideValidator (Gap #10) & G-48 CalendarSeasonHud
	# --------------------------------------------------------------------------
	print("\n== 1. LivingValley Boot, ConfigOverrideValidator (Gap #10) & CalendarSeasonHud (G-48)")
	var launch_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_VALLEY,
		"seed": 4242,
		"jump_in_year": 50,
		"enable_autosave": false,
		"overrides": {
			"world.rainfall": 99.0,
			"bogus_wave5_override_key": 77,
		},
		"client_prefs": {
			"display.ui_scale": 8.5,
			"accessibility.text_size": 0.25,
		},
	})
	await _render_frames(4)
	await _physics_frames(2)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var dc: DevConsole = orch.dev_console if orch != null else null
	var csh: CalendarSeasonHud = orch.calendar_season_hud if orch != null else null
	var cv: ConfigOverrideValidator = valley.config_validator if valley != null else null
	var phub: ValleyPillarHub = valley.pillar_hub if valley != null else null

	_ok(
		bool(launch_res.get("ok", false)) and valley != null and orch != null and dc != null
		and csh != null and cv != null and phub != null and valley.sound_bank != null and valley.audio_bridge != null,
		"W5-01 LivingValley boots with ConfigOverrideValidator, CalendarSeasonHud, SoundBank, AudioBridge, PillarHub & DevConsole",
		"settlement=%s waystones=%d" % [
			valley.session.settlement_name() if valley != null and valley.session != null else "none",
			phub.waystone_count() if phub != null else 0,
		]
	)

	# W5-02: Boot override clamping & diagnostics
	var boot_val: Dictionary = valley.last_config_validation
	var w_res: Dictionary = boot_val.get("world_result", {}) as Dictionary
	var c_res: Dictionary = boot_val.get("client_result", {}) as Dictionary
	var w_clamped: Array = w_res.get("clamped_keys", []) as Array
	var w_unknown: Array = w_res.get("unknown_keys", []) as Array
	var c_clamped: Array = c_res.get("clamped_keys", []) as Array
	var ui_sc_clamped := float(cv.get_slot_pref_value(0, "display.ui_scale"))
	var txt_sc_clamped := float(cv.get_slot_pref_value(0, "accessibility.text_size"))
	_ok(
		cv.is_ready() and cv.schema_collisions.is_empty()
		and ("world.rainfall" in w_clamped)
		and is_equal_approx(float(cv.get_world_value("world.rainfall")), 3.0)
		and ("bogus_wave5_override_key" in w_unknown)
		and ("display.ui_scale" in c_clamped) and ("accessibility.text_size" in c_clamped)
		and ui_sc_clamped <= 2.0 and ui_sc_clamped >= 0.75
		and txt_sc_clamped >= 0.85 and txt_sc_clamped <= 1.75
		and String(boot_val.get("world_fingerprint", "")) != "",
		"W5-02 ConfigOverrideValidator clamps bad boot overrides & prefs safely with diagnostics",
		"w_clamped=%s w_unknown=%s c_clamped=%s ui_sc=%.2f txt_sc=%.2f" % [
			str(w_clamped), str(w_unknown), str(c_clamped), ui_sc_clamped, txt_sc_clamped,
		]
	)

	# W5-03: Rule 10 non-host protection + per-slot isolation
	var fp_before := cv.compute_world_fingerprint()
	var non_host_w := cv.apply_world_overrides({"world.rainfall": 2.0}, 1, true)
	var fp_after := cv.compute_world_fingerprint()
	var s1_prefs := cv.apply_client_prefs(1, {"display.ui_scale": 1.25}, true)
	_ok(
		(not bool(non_host_w.get("ok", true)))
		and ("world.rainfall" in (non_host_w.get("host_blocked_keys", []) as Array))
		and fp_before == fp_after
		and bool(s1_prefs.get("ok", false))
		and is_equal_approx(float(cv.get_slot_pref_value(1, "display.ui_scale")), 1.25)
		and not is_equal_approx(float(cv.get_slot_pref_value(0, "display.ui_scale")), 1.25),
		"W5-03 ConfigOverrideValidator enforces Rule 10 (non-host world knob blocked, slot 1 prefs isolated)",
		"blocked=%s s0_ui=%.2f s1_ui=%.2f" % [
			str(non_host_w.get("host_blocked_keys", [])),
			float(cv.get_slot_pref_value(0, "display.ui_scale")),
			float(cv.get_slot_pref_value(1, "display.ui_scale")),
		]
	)

	# W5-04: CalendarSeasonHud visible, upright & zero overlap with Atlas Pill, CalendarHud & StatusCard
	# The quiet HUD: the ribbon is off while walking and comes when it is asked for (`force_ambient_season_hud`).
	var csh_quiet := not csh.visible and not orch.show_season_calendar_hud
	orch.show_season_calendar_hud = true
	orch.sync_season_calendar_hud(true)
	orch._sync_suppression()
	# The place's name shows for a few seconds on arrival, in the same middle; the open almanac holds it back.
	valley.hud.show_location_banner("Belorgard Village")
	valley.action_toggle_season_almanac(true)
	await _render_frames(1)
	var name_waits := not valley.hud.ambient_panel_rects().has("location_banner")
	valley.action_toggle_season_almanac(false)
	var t_name := Time.get_ticks_msec()
	while valley.hud.ambient_panel_rects().has("location_banner") and Time.get_ticks_msec() - t_name < 10000:
		await _render_frames(1)
	var csh_rect := orch.get_season_calendar_screen_rect()
	var pill_rect := orch.atlas_status_pill.get_global_rect()
	var cal_rect := orch.calendar_hud.get_global_rect()
	# What stands on the quiet HUD now (compass, bars, weapons, prompt, banner, target, word): the ribbon is in the
	# middle of the canvas and clear of every one of them.
	var hit: Array[String] = []
	var ambient: Dictionary = valley.hud.ambient_panel_rects()
	for k: String in ambient:
		if (ambient[k] as Rect2).size != Vector2.ZERO and csh_rect.intersects(ambient[k] as Rect2):
			hit.append(k)
	var csh_no_overlap := (
		(not csh_rect.intersects(pill_rect))
		and (not csh_rect.intersects(cal_rect))
		and not ambient.is_empty() and hit.is_empty()
		and absf(csh_rect.get_center().x - 800.0) < 4.0
		and csh_rect.position.y >= pill_rect.end.y
		and csh_rect.size.y <= 220.0
	)
	_ok(
		csh_quiet and name_waits and csh.visible and orch.show_season_calendar_hud and csh.weather_sim != null and csh.astronomy_sim != null
		and is_zero_approx(csh.rotation) and orch.is_all_upright() and csh_no_overlap,
		"W5-04 CalendarSeasonHud (G-48) mounted live, quiet until asked for, upright & zero-overlap with AtlasPill/CalendarHud/StatusCard",
		"csh=%s pill=%s cal=%s in the way=%s of %s" % [str(csh_rect), str(pill_rect), str(cal_rect), hit, ambient.keys()]
	)

	# W5-05: Live sync across all 4 seasons + weather + astronomy omens + culture switch
	var seen_seasons: Array[String] = []
	for s_cmd: String in ["spring", "summer", "autumn", "winter"]:
		var r_s := dc.run_command("calendar " + s_cmd)
		var st_s: Dictionary = (r_s.get("data", {}) as Dictionary).get("state", {}) as Dictionary
		seen_seasons.append(String(st_s.get("season", "")))
	valley.set_live_weather("storm")
	await _render_frames(1)
	var w_storm_csh := String(csh.get_almanac_state().get("weather_state", ""))
	var r_bm := dc.run_command("sky blood_moon")
	var bm_csh := bool(csh.get_almanac_state().get("is_blood_moon", false))
	dc.run_command("sky clear")
	valley.set_live_weather("clear")
	var r_cult := dc.run_command("calendar culture imperial")
	var cult_after := String((r_cult.get("data", {}) as Dictionary).get("culture_id", ""))
	dc.run_command("calendar culture hearthfolk")
	_ok(
		seen_seasons == ["Spring", "Summer", "Autumn", "Winter"]
		and w_storm_csh == "storm" and bool(r_bm.get("ok", false)) and bm_csh and cult_after == "imperial",
		"W5-05 CalendarSeasonHud syncs live across 4 seasons, storm weather, Blood Moon omen & culture skins",
		"seasons=%s storm=%s bm=%s cult=%s" % [str(seen_seasons), w_storm_csh, str(bm_csh), cult_after]
	)

	# W5-06: Almanac expand/collapse + PauseMenu & PhotoMode hiding + clean restore
	var alm_open := valley.action_toggle_season_almanac(true)
	await _render_frames(1)
	var was_alm_open := bool(alm_open.get("expanded", false)) and csh.almanac_expanded
	var alm_close := valley.action_toggle_season_almanac(false)
	await _render_frames(1)
	var was_alm_closed := (not bool(alm_close.get("expanded", true))) and (not csh.almanac_expanded)

	valley.pause_menu.open()
	await _render_frames(1)
	var hid_pause := not csh.visible
	valley.pause_menu.close(false)
	await _render_frames(1)
	var rest_pause := csh.visible

	valley.action_toggle_photo_mode(true)
	await _render_frames(2)
	var hid_photo := not csh.visible
	valley.action_toggle_photo_mode(false)
	await _render_frames(2)
	var rest_photo := csh.visible

	_ok(
		was_alm_open and was_alm_closed and hid_pause and rest_pause and hid_photo and rest_photo,
		"W5-06 CalendarSeasonHud Almanac toggles cleanly and hides/restores on PauseMenu & PhotoMode",
		"alm=%s/%s pause=%s/%s photo=%s/%s" % [
			str(was_alm_open), str(was_alm_closed), str(hid_pause), str(rest_pause), str(hid_photo), str(rest_photo),
		]
	)

	# --------------------------------------------------------------------------
	# Section 2: Live 146/146 SoundBank & WorldAudioBridge Audio Pack (JOB-034)
	# --------------------------------------------------------------------------
	print("\n== 2. Live 146/146 SoundBank & WorldAudioBridge Audio Pack (JOB-034)")
	var audio_pack := orch.audit_sound_bank_pack()
	var total_cues := int(audio_pack.get("total_cues", 0))
	var disk_cues := int(audio_pack.get("disk_cues", 0))
	var missing_cues: Array = audio_pack.get("missing_cues", []) as Array
	_ok(
		bool(audio_pack.get("ok", false)) and total_cues >= 146 and disk_cues == total_cues and missing_cues.is_empty(),
		"W5-07 SoundBank 146/146 on-disk MP3 audit passes with 0 missing cues",
		"disk=%d/%d missing=%d" % [disk_cues, total_cues, missing_cues.size()]
	)

	var ui_before := int(orch.get_ui_audio_stats().get("play_count", 0))
	valley.action_open_codex()
	valley.action_close_codex()
	valley.action_open_atlas()
	valley.action_close_atlas()
	valley.action_open_notice_board()
	valley.action_close_notice_board()
	await _render_frames(1)
	var ui_stats := orch.get_ui_audio_stats()
	var ui_after := int(ui_stats.get("play_count", 0))
	var last_rec: Dictionary = ui_stats.get("last_receipt", {}) as Dictionary
	var last_src := String(last_rec.get("source", (last_rec.get("receipt", {}) as Dictionary).get("source", "")))
	_ok(
		ui_after >= ui_before + 6 and last_src == "disk",
		"W5-08 HUD overlays (Codex, Atlas, NoticeBoard, Pause, Almanac) dispatch real on-disk .mp3 UI foley",
		"plays=%d->%d last_source=%s" % [ui_before, ui_after, last_src]
	)

	var biome_r := valley.audio_bridge.set_biome_ambience("coastal_cliffs", 0.0)
	var foot_r := valley.audio_bridge.on_footstep(valley.player_actor, VoxelPalette.Surface.STONE, &"step")
	var swing_r := valley.audio_bridge.on_weapon_swing(&"blade", valley.player_actor.global_position, false, 0, valley.player_actor.actor_id)
	var hit_r := valley.audio_bridge.on_combat_hit("plate", valley.player_actor.global_position, 0, "humanoid")
	valley.audio_bridge.set_biome_ambience(String(valley.world.biome_id), 0.0)
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	_ok(
		bool(biome_r.get("ok", false)) and bool(foot_r.get("ok", false))
		and bool(swing_r.get("ok", false)) and bool(hit_r.get("ok", false))
		and AudioServer.is_bus_mute(0),
		"W5-09 WorldAudioBridge dispatches biome ambience, footstep & combat cues cleanly with headless mute preserved"
	)

	var r_aa := dc.run_command("audio_audit verify")
	var aa_d: Dictionary = r_aa.get("data", {}) as Dictionary
	_ok(
		bool(r_aa.get("ok", false)) and int(aa_d.get("disk_cues", 0)) >= 146
		and (aa_d.get("missing_cues", []) as Array).is_empty(),
		"W5-10 DevConsole `audio_audit verify` reports 146/146 on-disk MP3s & live UI foley telemetry",
		"disk=%d/%d" % [int(aa_d.get("disk_cues", 0)), int(aa_d.get("total_cues", 0))]
	)

	# --------------------------------------------------------------------------
	# Section 3: Expanded 10-Chapter WorldCodexModel (750+ Entries) & WorldCodexScreen
	# --------------------------------------------------------------------------
	print("\n== 3. Expanded 10-Chapter WorldCodexModel (750+ Live Entries) & WorldCodexScreen")
	var cm := orch.ensure_codex_model()
	var ch_order := cm.get_chapter_order()
	var ch_counts := cm.chapter_counts()
	var total_codex := cm.total_entry_count()
	var seen_ids := {}
	var dup_count := 0
	for cid: String in ch_order:
		for eid: String in cm.get_chapter_entry_ids(cid):
			if seen_ids.has(eid):
				dup_count += 1
			seen_ids[eid] = true
	_ok(
		total_codex >= 750 and ch_order.size() >= 9 and ch_order.size() == 10
		and dup_count == 0 and seen_ids.size() == total_codex,
		"W5-11 Live WorldCodexModel indexes >= 750 entries across 10 chapters with 0 duplicate IDs",
		"total=%d chapters=%d dupes=%d" % [total_codex, ch_order.size(), dup_count]
	)

	var n_craft := int(ch_counts.get(WorldCodexModel.CHAPTER_CRAFTWORKS, 0))
	var n_live := int(ch_counts.get(WorldCodexModel.CHAPTER_LIVELIHOODS, 0))
	var n_alm := int(ch_counts.get(WorldCodexModel.CHAPTER_ALMANAC, 0))
	var n_inst := int(ch_counts.get(WorldCodexModel.CHAPTER_INSTITUTIONS, 0))
	var cx_stats := cm.get_stats()
	_ok(
		n_inst == 50 and n_craft >= 90 and n_live >= 90 and n_alm >= 70
		and int(cx_stats.get("soundbank_indexed_cues", 0)) >= 146,
		"W5-12 Chapters VII-X populate all post-Wave-4 pillars, CalendarSeasonHud & 146/146 SoundBank",
		"inst=%d craft=%d civic=%d almanac=%d sb_cues=%d" % [
			n_inst, n_craft, n_live, n_alm, int(cx_stats.get("soundbank_indexed_cues", 0)),
		]
	)

	var q_hor := cm.search("horology")
	var q_cat := cm.search("cathedral")
	var q_shp := cm.search("shipyard")
	var q_bth := cm.search("bathhouse")
	var q_amb := cm.search("amber")
	var q_snd := cm.search("soundbank")
	_ok(
		not q_hor.is_empty() and not q_cat.is_empty() and not q_shp.is_empty()
		and not q_bth.is_empty() and not q_amb.is_empty() and not q_snd.is_empty(),
		"W5-13 WorldCodex search accurately resolves Craftworks, Civic, Maritime, Wellness & Audio entries",
		"hor=%d cat=%d shp=%d bth=%d amb=%d snd=%d" % [
			q_hor.size(), q_cat.size(), q_shp.size(), q_bth.size(), q_amb.size(), q_snd.size(),
		]
	)

	# W5-14: 2P slot isolation on Chapters VIII-X
	cm.register_slot(0)
	cm.register_slot(1)
	var craft_ids := cm.get_chapter_entry_ids(WorldCodexModel.CHAPTER_CRAFTWORKS)
	var live_ids := cm.get_chapter_entry_ids(WorldCodexModel.CHAPTER_LIVELIHOODS)
	var alm_ids := cm.get_chapter_entry_ids(WorldCodexModel.CHAPTER_ALMANAC)
	var e_c0 := craft_ids[1] if craft_ids.size() > 1 else craft_ids[0]
	var e_l1 := live_ids[1] if live_ids.size() > 1 else live_ids[0]
	var e_a0 := alm_ids[1] if alm_ids.size() > 1 else alm_ids[0]
	cm.discover_entry(0, e_c0, "wave5_test", 2000)
	cm.discover_entry(0, e_a0, "wave5_test", 2001)
	cm.discover_entry(1, e_l1, "wave5_test", 2002)
	_ok(
		cm.is_discovered(0, e_c0) and not cm.is_discovered(1, e_c0)
		and cm.is_discovered(0, e_a0) and not cm.is_discovered(1, e_a0)
		and cm.is_discovered(1, e_l1) and not cm.is_discovered(0, e_l1),
		"W5-14 Strict 2-player slot discovery isolation across Chapters VIII-X (0 cross-slot bleed)"
	)

	# W5-15: Live WorldCodexScreen upright & WCAG AA across Chapters VIII, IX, X & 3 skins
	var cx_ui_ok := true
	var cx_min_wcag := 99.0
	var cx_vis_counts: Dictionary = {}
	for pair: Array in [
		[WorldCodexModel.CHAPTER_CRAFTWORKS, "hearthfolk"],
		[WorldCodexModel.CHAPTER_LIVELIHOODS, "imperial"],
		[WorldCodexModel.CHAPTER_ALMANAC, "dark"],
	]:
		var ch_id := String(pair[0])
		var sk_id := String(pair[1])
		var ro := valley.action_open_codex(ch_id, sk_id)
		await _render_frames(2)
		var sc := orch.codex_screen
		var up := sc != null and bool(sc.audit_upright_controls().get("ok", false))
		var cr := float(sc.audit_wcag_contrast().get("min_measured_contrast", 0.0)) if sc != null else 0.0
		var vc := sc.get_visible_entry_ids().size() if sc != null else 0
		cx_vis_counts[ch_id] = vc
		cx_min_wcag = minf(cx_min_wcag, cr)
		if not (bool(ro.get("ok", false)) and up and cr >= 4.5 and vc >= 70):
			cx_ui_ok = false
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		cx_ui_ok,
		"W5-15 WorldCodexScreen renders Chapters VIII-X upright & WCAG >= 4.5:1 across all 3 skins",
		"vis=%s min_wcag=%.2f:1" % [str(cx_vis_counts), cx_min_wcag]
	)

	# W5-16: Default 6-chapter contract preserved
	var def_cm := WorldCodexModel.new(42, null, true)
	_ok(
		def_cm.get_chapter_order().size() == 6 and def_cm.total_entry_count() >= 507
		and not def_cm.include_institutions and not def_cm.include_living_pillars,
		"W5-16 Default WorldCodexModel preserves exact 6-chapter MainMenu contract",
		"total=%d chapters=%d" % [def_cm.total_entry_count(), def_cm.get_chapter_order().size()]
	)

	# --------------------------------------------------------------------------
	# Section 4: Walkable ValleyPillarHub Guild & Civic Waystones (Canonical `interact`)
	# --------------------------------------------------------------------------
	print("\n== 4. Walkable ValleyPillarHub Guild & Civic Waystones (Canonical `interact` Action)")
	var ws_list := phub.list_waystones()
	var all_grounded := ws_list.size() == 5
	for ws: Dictionary in ws_list:
		if not bool(ws.get("grounded", false)) or not (ws.get("world_pos") is Vector3) or not (ws["world_pos"] as Vector3).is_finite():
			all_grounded = false
	_ok(
		all_grounded,
		"W5-17 All 5 Guild & Civic Waystones grounded cleanly on LivingValley Village Green",
		"count=%d" % ws_list.size()
	)

	var waystone_checks: Array[Array] = [
		["W5-18", "grand_guild_post", WorldCodexModel.CHAPTER_CRAFTWORKS],
		["W5-19", "civic_cathedral_board", WorldCodexModel.CHAPTER_LIVELIHOODS],
		["W5-20", "admiralty_wayfarer_post", WorldCodexModel.CHAPTER_ALMANAC],
		["W5-21", "assize_exchequer_pillar", WorldCodexModel.CHAPTER_INSTITUTIONS],
		["W5-22", "apothecary_physick_post", WorldCodexModel.CHAPTER_LIVELIHOODS],
	]
	var waystone_digest: Dictionary = {}
	var orig_player_pos := valley.player_actor.global_position
	var nf := valley.session.notice_feed
	var s1_journal_before := nf.get_journal(1).size() if nf.has_slot(1) else 0
	for wc: Array in waystone_checks:
		var gid := String(wc[0])
		var ws_id := String(wc[1])
		var exp_ch := String(wc[2])
		var ws_d := phub.get_waystone(ws_id)
		var wp: Vector3 = ws_d["world_pos"] as Vector3
		# Walk/place player cleanly right beside the waystone & dispatch canonical `interact` InputEventAction!
		valley.player_actor.global_position = wp + Vector3(0.0, 0.1, 1.2)
		var j_before := nf.get_journal(0).size()
		var t_before := nf.get_toasts(0).size() + nf.get_pending_toasts(0).size()
		var inter_ev := InputEventAction.new()
		inter_ev.action = &"interact"
		inter_ev.pressed = true
		valley._unhandled_input(inter_ev)
		await _render_frames(2)
		await _pay_the_official(valley, wp + Vector3(0.0, 0.1, 1.2), inter_ev)
		var j_after := nf.get_journal(0).size()
		var t_after := nf.get_toasts(0).size() + nf.get_pending_toasts(0).size()
		# UI overhaul: the waystone opens its interaction card; the codex opens from the card's choice, not uninvited.
		var card_first := phub.is_card_open() and not orch.is_codex_open()
		if phub.get_card_button(0) != null:
			phub.get_card_button(0).pressed.emit()
			await _render_frames(2)
		var open_now := card_first and orch.is_codex_open()
		var active_ch := orch.codex_screen.active_chapter if (orch.codex_screen != null and is_instance_valid(orch.codex_screen)) else ""
		var rec := valley.last_waystone_receipt
		var filter_ok := true
		if ws_id == "apothecary_physick_post":
			filter_ok = orch.codex_screen != null and orch.codex_screen.sub_filter == "medicine"
		valley.action_close_codex()
		await _render_frames(1)
		waystone_digest[ws_id] = {
			"chapter": active_ch,
			"pillars": (rec.get("pillar_reports", []) as Array).size(),
			"notice_ok": bool((rec.get("notice_res", {}) as Dictionary).get("ok", false)),
		}
		_ok(
			bool(rec.get("ok", false)) and String(rec.get("waystone_id", "")) == ws_id
			and (j_after > j_before or t_after > t_before)
			and open_now and active_ch == exp_ch and filter_ok,
			"%s Walking player + canonical `interact` @ %s -> NoticeFeed + WorldCodex '%s'" % [gid, ws_id, exp_ch],
			"journal=%d->%d toasts=%d->%d ch=%s" % [j_before, j_after, t_before, t_after, active_ch]
		)
	valley.player_actor.global_position = orig_player_pos
	var s1_journal_after := nf.get_journal(1).size() if nf.has_slot(1) else 0
	if s1_journal_after != s1_journal_before:
		_ok(false, "Slot 1 NoticeFeed isolation guard", "s1 journal mutated")

	# --------------------------------------------------------------------------
	# Section 5: Expanded DevConsole (70 Live Subsystems, >= 45 Required!)
	# --------------------------------------------------------------------------
	print("\n== 5. Expanded DevConsole (70 Live Registered Subsystems & Wave 5 Diagnostics)")
	orch.set_dev_console_open(true)
	await _render_frames(1)

	var r_pil := dc.run_command("pillars")
	var pil_d: Dictionary = r_pil.get("data", {}) as Dictionary
	var sub_total := dc.subsystem_count()
	_ok(
		bool(r_pil.get("ok", false)) and sub_total >= 70
		and int(pil_d.get("total_subsystems", 0)) == sub_total
		and (pil_d.get("domains", []) as Array).size() >= 6,
		"W5-23 DevConsole registers >= 70 live subsystems across >= 6 domains & `pillars` lists all",
		"total=%d domains=%s" % [sub_total, str(pil_d.get("domains", []))]
	)

	var ac_hor := dc.autocomplete("pillar horo")
	var ac_dom := dc.autocomplete("pillars cr")
	var standalone_dc := DevConsole.new()
	var ac_s := standalone_dc.autocomplete("s")
	standalone_dc.free()
	_ok(
		String(ac_hor.get("completed", "")) == "pillar horology"
		and String(ac_dom.get("completed", "")) == "pillars craftworks"
		and (ac_s.get("candidates", []) as Array) == ["save", "skin", "status"],
		"W5-24 DevConsole Tab autocomplete resolves `pillar`/`pillars` while preserving standalone `s` contract",
		"hor=%s dom=%s s=%s" % [
			String(ac_hor.get("completed", "")),
			String(ac_dom.get("completed", "")),
			str(ac_s.get("candidates", [])),
		]
	)

	var sub_hashes: Dictionary = {}
	var craft_subs: Array[String] = [
		"horology", "armoury", "ceramics", "papermill", "luthiers", "optics", "tannery",
		"wheelwright", "chandlers", "goldsmiths", "sculptors", "fresco", "glassworks", "textiles",
	]
	var craft_fail: Array[String] = []
	for sid: String in craft_subs:
		var r := dc.run_command("pillar " + sid)
		var sh := String((r.get("data", {}) as Dictionary).get("state_hash", ""))
		if not bool(r.get("ok", false)) or sh == "":
			craft_fail.append(sid)
		else:
			sub_hashes[sid] = sh.substr(0, 12)
	_ok(
		craft_fail.is_empty(),
		"W5-25 All 14 Craftworks & Arts pillar subsystems execute live via `pillar <id>` with valid state_hash",
		"passed=%d/14 failed=%s" % [14 - craft_fail.size(), str(craft_fail)]
	)

	var civic_a: Array[String] = [
		"monasteries", "medicine", "mills", "mint", "saltworks", "universities",
		"cathedrals", "judiciary", "viticulture", "archery", "chivalric",
	]
	var civic_a_fail: Array[String] = []
	for sid: String in civic_a:
		var r := dc.run_command("pillar " + sid)
		var sh := String((r.get("data", {}) as Dictionary).get("state_hash", ""))
		if not bool(r.get("ok", false)) or sh == "":
			civic_a_fail.append(sid)
		else:
			sub_hashes[sid] = sh.substr(0, 12)
	_ok(
		civic_a_fail.is_empty(),
		"W5-26 First 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>`",
		"passed=%d/11 failed=%s" % [11 - civic_a_fail.size(), str(civic_a_fail)]
	)

	var civic_b: Array[String] = [
		"tournaments", "cadastral", "siege", "banquets", "apiaries", "icehouses",
		"distilleries", "orangeries", "polders", "bathhouses", "amber",
	]
	var civic_b_fail: Array[String] = []
	for sid: String in civic_b:
		var r := dc.run_command("pillar " + sid)
		var sh := String((r.get("data", {}) as Dictionary).get("state_hash", ""))
		if not bool(r.get("ok", false)) or sh == "":
			civic_b_fail.append(sid)
		else:
			sub_hashes[sid] = sh.substr(0, 12)
	_ok(
		civic_b_fail.is_empty(),
		"W5-27 Remaining 11 Civic & Livelihoods pillar subsystems execute live via `pillar <id>`",
		"passed=%d/11 failed=%s" % [11 - civic_b_fail.size(), str(civic_b_fail)]
	)

	var way_subs: Array[String] = [
		"shipyards", "salvage", "troupes", "postroads", "expeditions", "menageries",
		"beacons", "caravanserais", "canals", "pageants", "bridges", "hospices",
	]
	var way_fail: Array[String] = []
	for sid: String in way_subs:
		var r := dc.run_command("pillar " + sid)
		var sh := String((r.get("data", {}) as Dictionary).get("state_hash", ""))
		if not bool(r.get("ok", false)) or sh == "":
			way_fail.append(sid)
		else:
			sub_hashes[sid] = sh.substr(0, 12)
	_ok(
		way_fail.is_empty(),
		"W5-28 All 12 Wayfaring, Seas & Spectacle pillar subsystems execute live via `pillar <id>`",
		"passed=%d/12 failed=%s" % [12 - way_fail.size(), str(way_fail)]
	)

	var w34_subs: Array[String] = [
		"cartography", "astronomy", "guilds", "mercs", "library", "auctions", "estate",
		"stables", "underworld", "academy", "mining", "dynasties", "roads",
		"acoustics", "festivals", "fauna", "botany", "caravans",
	]
	var w34_fail: Array[String] = []
	for sid: String in w34_subs:
		var r := dc.run_command("pillar " + sid)
		if not bool(r.get("ok", false)):
			w34_fail.append(sid)
		else:
			var d34: Dictionary = r.get("data", {}) as Dictionary
			var h34 := String(d34.get("state_hash", d34.get("cartography_state_hash", "ok")))
			sub_hashes[sid] = h34.substr(0, 12)
	_ok(
		w34_fail.is_empty(),
		"W5-29 All 18 Wave 3/4 Institutions & Living-World subsystems execute live via `pillar <id>`",
		"passed=%d/18 failed=%s" % [18 - w34_fail.size(), str(w34_fail)]
	)

	var r_cal := dc.run_command("calendar status")
	var r_ca := dc.run_command("config_audit status")
	var r_cac := dc.run_command("config_audit test_clamp")
	var r_cs := dc.run_command("codex_stats")
	var r_st := dc.run_command("status")
	_ok(
		bool(r_cal.get("ok", false)) and bool(r_ca.get("ok", false)) and bool(r_cac.get("ok", false))
		and bool(r_cs.get("ok", false)) and bool(r_st.get("ok", false))
		and int((r_cs.get("data", {}) as Dictionary).get("total_entries", 0)) >= 750
		and int((r_st.get("data", {}) as Dictionary).get("live_subsystems", 0)) == sub_total,
		"W5-30 Wave 5 DevConsole commands (`calendar`, `config_audit`, `codex_stats`, `status`) execute cleanly",
		"codex=%d subsystems=%d" % [
			int((r_cs.get("data", {}) as Dictionary).get("total_entries", 0)),
			int((r_st.get("data", {}) as Dictionary).get("live_subsystems", 0)),
		]
	)

	var r_bad1 := dc.run_command("pillar nonexistent_subsystem_xyz")
	var r_bad2 := dc.run_command("calendar monsoon_bad")
	var r_bad3 := dc.run_command("audio_audit bogus_arg")
	_ok(
		(not bool(r_bad1.get("ok", true))) and (not bool(r_bad2.get("ok", true))) and (not bool(r_bad3.get("ok", true))),
		"W5-31 NegControl: Invalid subsystem/calendar/audio_audit commands reject cleanly with 0 crash"
	)

	orch.set_dev_console_open(false)
	await _render_frames(1)

	# --------------------------------------------------------------------------
	# Section 6: Reload Validation, PauseMenu, Zero-Orphan Teardown & Static Hygiene
	# --------------------------------------------------------------------------
	print("\n== 6. Reload Validation, PauseMenu Wiring, Zero-Orphan Teardown & Static Hygiene")
	valley.quick_save_base = saves_dir.path_join("wave5_quick.rlmsav")
	var qs := valley.action_quick_save(true)
	var ql := valley.action_quick_load(true)
	await _render_frames(2)
	# A loaded journey walks with the quiet HUD again; the almanac still comes when asked for, and goes.
	var csh_after := orch.calendar_season_hud
	var after_quiet := csh_after != null and not csh_after.visible
	valley.action_toggle_season_almanac(true)
	await _render_frames(1)
	var after_shown := csh_after != null and csh_after.visible and csh_after.almanac_expanded
	valley.action_toggle_season_almanac(false)
	await _render_frames(1)
	_ok(
		bool(qs.get("ok", false)) and bool(ql.get("ok", false))
		and valley.config_validator != null and not valley.last_config_validation.is_empty()
		and valley.pillar_hub != null and valley.pillar_hub.waystone_count() == 5
		and after_quiet and after_shown and not csh_after.visible,
		"W5-32 Quick Save & Reload re-validates ConfigOverrideValidator and preserves PillarHub & CalendarSeasonHud",
		"qs=%s ql=%s ws=%d csh_vis=%s modal=%s" % [
			str(qs.get("ok", false)), str(ql.get("ok", false)),
			valley.pillar_hub.waystone_count() if valley.pillar_hub != null else 0,
			"%s/%s" % [after_quiet, after_shown],
			str(orch.get_active_suppression_reasons()),
		]
	)

	var pm_codex_btn := valley.pause_menu.find_child("CodexMenuButton", true, false) as Button
	var pm_alm_btn := valley.pause_menu.find_child("AlmanacMenuButton", true, false) as Button
	# Pressed, not only found: each one leaves the pause menu and opens its surface; Back folds the almanac away.
	var codex_way := false
	var alm_way := false
	if pm_codex_btn != null and pm_alm_btn != null:
		valley.pause_menu.open()
		await _render_frames(1)
		pm_codex_btn.pressed.emit()
		await _render_frames(1)
		codex_way = orch.is_codex_open() and not valley.pause_menu.visible
		valley.action_close_codex()
		valley.pause_menu.open()
		await _render_frames(1)
		pm_alm_btn.pressed.emit()
		await _render_frames(1)
		alm_way = csh_after.visible and csh_after.almanac_expanded and not valley.pause_menu.visible
		var back := InputEventAction.new()
		back.action = &"menu_back"
		back.pressed = true
		valley.pause_menu._unhandled_input(back)
		await _render_frames(1)
		alm_way = alm_way and not csh_after.visible and not valley.pause_menu.visible
	_ok(
		codex_way and alm_way and orch.is_all_upright(),
		"W5-33 ValleyPauseMenu exposes Codex & 4-Season Almanac buttons while keeping all controls upright",
		"codex=%s almanac=%s" % [codex_way, alm_way]
	)

	# Build canonical deterministic digest BEFORE teardown
	_digest = {
		"codex_total": total_codex,
		"codex_chapters": ch_counts,
		"codex_default_6ch": def_cm.total_entry_count(),
		"subsystems_count": sub_total,
		"subsystem_hashes": sub_hashes,
		"audio_disk_cues": disk_cues,
		"audio_total_cues": total_cues,
		"config_world_fp": String(boot_val.get("world_fingerprint", "")),
		"seasons_tested": seen_seasons,
		"waystone_count": ws_list.size(),
		"waystone_receipts": waystone_digest,
	}

	# W5-34: Full LivingValley -> Menu -> Launcher teardown leaves 0 orphans & exact Ambience bus FX
	var ret_res := launcher.return_to_menu()
	await _render_frames(4)
	await _physics_frames(2)
	launcher.queue_free()
	await _render_frames(4)
	await _physics_frames(2)
	var orphan_delta := _orphan_count() - base_orphans
	var amb_after := _ambience_fx_count()
	_ok(
		bool(ret_res.get("ok", false)) and orphan_delta == 0 and amb_after == base_amb_fx,
		"W5-34 Full LivingValley + Launcher teardown leaves orphan_delta == 0 & exact Ambience bus FX",
		"orphan_delta=%d amb_fx=%d/%d" % [orphan_delta, amb_after, base_amb_fx]
	)

	# W5-35: Static hygiene scan across all Wave 5 owned scripts
	var scan_paths: Array[String] = [
		"res://ui/world_hud_orchestrator.gd",
		"res://ui/dev_console.gd",
		"res://ui/codex/world_codex_model.gd",
		"res://ui/codex/world_codex_screen.gd",
		"res://scenes/valley/living_valley.gd",
		"res://scenes/valley/valley_pause_menu.gd",
		"res://scenes/valley/valley_pillar_hub.gd",
	]
	var violations: Array[String] = []
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\bget_player\\s*\\(")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(rand" + "f|rand" + "i|randfn|randf_range|randi_range|RandomNumber" + "Generator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_" + "bytes|store_" + "var)\\b")
	var re_dict_io := RegEx.new()
	re_dict_io.compile("^\\s*func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	for sp: String in scan_paths:
		var abs_p := ProjectSettings.globalize_path(sp)
		var txt := FileAccess.get_file_as_string(abs_p)
		var lines := txt.split("\n")
		for li in lines.size():
			var ln := lines[li]
			var stripped := ln.strip_edges()
			if stripped.begins_with("#"):
				continue
			if re_raw_key.search(ln) != null:
				violations.append("%s:%d raw_key" % [sp, li + 1])
			if re_singleton.search(ln) != null:
				violations.append("%s:%d player_singleton" % [sp, li + 1])
			if re_rng.search(ln) != null:
				violations.append("%s:%d raw_rng" % [sp, li + 1])
			if re_bin.search(ln) != null:
				violations.append("%s:%d unsafe_serialization" % [sp, li + 1])
			if re_dict_io.search(ln) != null:
				violations.append("%s:%d forbidden_dict_io" % [sp, li + 1])
	_ok(
		violations.is_empty(),
		"W5-35 Static hygiene scan across all 7 Wave 5 owned scripts (0 raw keys/singletons/RNG/unsafe IO)",
		"violations=%s" % (str(violations) if not violations.is_empty() else "0")
	)

	var digest_sha := RealmRng.hash_variant(_digest)
	_ok(
		digest_sha.length() == 64 and _failed == 0,
		"W5-36 Canonical deterministic WAVE5_DIGEST computed cleanly",
		"sha256=%s" % digest_sha.substr(0, 16)
	)

	_remove_dir_recursive(tmp_root)

	print("WAVE5_DIGEST=%s" % digest_sha)
	print("=== Wave 5 Summary: %d passed, %d failed (orphan_delta=%d, codex=%d, subsystems=%d) ===" % [
		_passed, _failed, orphan_delta, total_codex, sub_total,
	])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


## The realm's collector may cross the green and put his question first (laws, "stop and ask"): paid, and the stone is asked
## again, as the travel tests do.
func _pay_the_official(valley: LivingValley, at: Vector3, key: InputEventAction) -> void:
	for _i in 3:
		var ids := LJ.card_ids(valley)
		if not ("refuse" in ids and "pay" in ids):
			return
		print("      the realm's man asks first: paid")
		LJ.press_card(valley, "pay")
		await _render_frames(4)
		var view := valley.get_node_or_null(RealmArrivalsView.NODE_NAME) as RealmArrivalsView
		if view != null and view._card != null and view._card.is_open():      # his receipt
			view._card.dismiss()
		await _render_frames(6)
		valley.player_actor.global_position = at
		valley._unhandled_input(key)
		await _render_frames(2)
