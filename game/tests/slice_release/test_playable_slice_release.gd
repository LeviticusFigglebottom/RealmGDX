extends SceneTree
## Full-Slice Playable Release UX Polish & Wave 6 Integration Verification Suite (36 Gates).
##
## Verifies every Full-Slice Playable Release deliverable end-to-end with strict determinism,
## zero raw keys/RNG/player singletons, zero orphan leaks, and exact Ambience bus cleanup:
##   1. RealmLauncher boot -> MainMenu tooltips (all 4 realms + core nav), optional SoundBank foley,
##      Settings, and default 6-chapter World Codex (508 entries)
##   2. LivingValley launch -> the one-column gilt ValleyPauseMenu (spec S05) fits BOTH 1600x900 & 1280x720
##      (including text_scale=1.50!) with 0 clipping/overflow and all canonical button names intact
##   3. Wave 6 Interactive RPG Pillars wired into DevConsole (>= 76 live subsystems across >= 7 domains)
##      and extended 10-chapter WorldCodexModel (>= 850 entries, 0 duplicates, 2P slot isolation)
##   4. LivingValley Quick Save (.rlmsav) -> Return to Main Menu -> Continue & Load Game discovery ->
##      seamless reload -> Return to Main Menu (0 orphans)
##   5. All 4 Playable Realms (Living Valley, Belorgard Hamlet, The Sunken Flagon Inn, Sunken Vault
##      Dungeon with Walk/Fly button & controls hint) launch & return cleanly with 0 orphan nodes
##   6. Static hygiene audit + bit-identical SHA-256 `SLICE_RELEASE_DIGEST` across consecutive runs.
##
## Run TWICE headless to confirm bit-identical SLICE_RELEASE_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/slice_release/test_playable_slice_release.gd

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


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _subtree_upright(node: Node) -> bool:
	if node == null:
		return false
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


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


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== FULL-SLICE PLAYABLE RELEASE UX POLISH & WAVE 6 VERIFICATION SUITE ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("slice_release_test_tmp")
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

	var menu: MainMenu = launcher.menu_node

	# ==========================================================================
	# 1. Main Menu Polish: Tooltips, 4 Direct-Entry Realms, Optional SoundBank Foley, Settings & Default Codex
	# ==========================================================================
	print("\n== 1. Main Menu Full-Slice Polish, Tooltips, Foley, Settings & Default Codex")

	var boot_rep := launcher.run_boot_check()
	_ok(
		bool(boot_rep.get("ok", false)) and menu != null and is_instance_valid(menu)
		and menu.visible and launcher.active_scene_id == RealmLauncher.SCENE_MENU,
		"SR-01 RealmLauncher boots cleanly into live MainMenu",
		"actions=%d prefs=%d" % [int(boot_rep.get("input_action_count", 0)), int(boot_rep.get("client_prefs_count", 0))]
	)

	var realm_btn_names: Array[String] = [
		"QuickValleyButton", "QuickHamletButton", "QuickInnButton", "QuickDungeonButton",
	]
	var realm_tips_ok := true
	var realm_tip_lens: Dictionary = {}
	for bname: String in realm_btn_names:
		var b := menu.find_child(bname, true, false) as Button
		var tlen := b.tooltip_text.strip_edges().length() if b != null else 0
		realm_tip_lens[bname] = tlen
		if b == null or tlen < 24:
			realm_tips_ok = false
	_ok(
		realm_tips_ok,
		"SR-02 All 4 direct-entry realm buttons expose rich evocative tooltip_text descriptions",
		str(realm_tip_lens)
	)

	var nav_btn_names: Array[String] = [
		"ContinueButton", "NewGameButton", "LoadGameButton", "CoopButton", "CodexButton", "SettingsButton",
	]
	var nav_tips_ok := true
	var nav_tip_lens: Dictionary = {}
	for bname: String in nav_btn_names:
		var b := menu.find_child(bname, true, false) as Button
		var tlen := b.tooltip_text.strip_edges().length() if b != null else 0
		nav_tip_lens[bname] = tlen
		if b == null or tlen < 20:
			nav_tips_ok = false
	_ok(
		nav_tips_ok and _subtree_upright(menu),
		"SR-03 Continue, New Game, Load, Co-op, World Codex & Settings buttons expose crisp tooltips & stay upright",
		str(nav_tip_lens)
	)

	# Optional SoundBank UI foley hook on MainMenu (zero orphans on detach & free)
	var test_sb := SoundBank.new()
	test_sb.name = "MenuTestSoundBank"
	root.add_child(test_sb)
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)
	menu.attach_sound_bank(test_sb)
	var foley_before := menu.get_menu_foley_count()
	var settings_btn := menu.find_child("SettingsButton", true, false) as Button
	if settings_btn != null:
		settings_btn.pressed.emit()
	await _render_frames(2)
	var settings_opened := (menu.current_screen == MainMenu.SCREEN_SETTINGS) and menu.settings_widget_registry.size() >= 30
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _render_frames(2)
	var codex_btn := menu.find_child("CodexButton", true, false) as Button
	if codex_btn != null:
		codex_btn.pressed.emit()
	await _render_frames(3)
	var foley_after := menu.get_menu_foley_count()
	var menu_codex_cnt := menu.codex_model.total_entry_count() if menu.codex_model != null else 0
	var menu_codex_chs := menu.codex_model.get_chapter_order().size() if menu.codex_model != null else 0
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _render_frames(3)
	menu.attach_sound_bank(null)
	test_sb.queue_free()
	await _render_frames(3)
	_ok(
		settings_opened and foley_after >= foley_before + 2 and AudioServer.is_bus_mute(0),
		"SR-04 Optional SoundBank menu UI foley fires cleanly on Settings & Codex clicks with headless mute preserved",
		"foley=%d->%d settings_widgets=%d" % [foley_before, foley_after, menu.settings_widget_registry.size()]
	)
	_ok(
		menu_codex_cnt == 508 and menu_codex_chs == 6 and menu.codex_screen == null,
		"SR-05 MainMenu default World Codex keeps its 6 chapters and 508 entries (the 507 of Wave 3 and the tyrant guard of the creatures lane) & tears down cleanly",
		"entries=%d chapters=%d" % [menu_codex_cnt, menu_codex_chs]
	)

	# ==========================================================================
	# 2. Living Valley: the pause column (1600x900 & 1280x720 + text_scale=1.50)
	# ==========================================================================
	print("\n== 2. Living Valley Pause Column & Non-Overflow Layout Verification")
	var v_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_VALLEY,
		"seed": 4242,
		"jump_in_year": 50,
		"enable_autosave": false,
		"slot": 0,
	})
	await _render_frames(4)
	await _physics_frames(2)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var dc: DevConsole = orch.dev_console if orch != null else null
	var pm: ValleyPauseMenu = valley.pause_menu if valley != null else null

	_ok(
		bool(v_res.get("ok", false)) and valley != null and orch != null and dc != null and pm != null,
		"SR-06 LivingValley boots cleanly with WorldHudOrchestrator, DevConsole & ValleyPauseMenu",
		"settlement=%s" % (valley.session.settlement_name() if valley != null and valley.session != null else "none")
	)

	# The pause menu is the one gilt column of UI_GODOT_AUDIT_SPEC S05 (it replaced the 2-column grid): every
	# canonical action by name, in order, Resume first and primary; one column, no grid; the place and the date
	# over it; the foot line names the key that goes back to the world. (The codex is reached from the journal,
	# spec S17; its 850+ entries are gated in section 3. Its old "850+" button label is dev jargon on the pause
	# menu now, test_overhaul_p1_ui_detox.)
	var p_column := pm.find_child("PauseColumn", true, false) as VBoxContainer
	var p_grids := p_column.find_children("*", "GridContainer", true, false) if p_column != null else []
	var pm_resume := pm.find_child("ResumeButton", true, false) as Button
	var pm_journal := pm.find_child("JournalMapButton", true, false) as Button
	var pm_settings := pm.find_child("SettingsMenuButton", true, false) as Button
	var pm_save := pm.find_child("QuickSaveMenuButton", true, false) as Button
	var pm_menu := pm.find_child("MainMenuButton", true, false) as Button
	var pm_quit := pm.find_child("QuitDesktopButton", true, false) as Button
	var pm_title := pm.find_child("PauseTitle", true, false) as Label
	var pm_status := pm.find_child("PauseSubtitle", true, false) as Label
	var pm_foot := pm.find_child("PauseFeedbackLabel", true, false) as Label
	pm.refresh()
	var pm_actions: Array[Button] = [pm_resume, pm_journal, pm_settings, pm_save, pm_menu, pm_quit]
	var actions_ok := true
	var last_index := -1
	for b: Button in pm_actions:
		actions_ok = actions_ok and b != null and b.text.strip_edges() != "" and is_zero_approx(b.rotation) \
			and p_column != null and p_column.is_ancestor_of(b) and b.get_index() > last_index
		if b != null:
			last_index = b.get_index()
	var pause_key := ""
	if valley != null and valley.input_binder != null:
		var pk: Array = valley.input_binder.get_effective_binding(0, "pause").get("keys", [])
		pause_key = InputBinder.human_label(pk[0]) if not pk.is_empty() else ""
	var pause_action_count := 0
	for b: Button in pm_actions:
		pause_action_count += 1 if b != null else 0
	_ok(
		p_column != null and p_grids.is_empty() and actions_ok
		and pm_resume.theme_type_variation == &"PrimaryButton"
		and pm_title != null and pm_title.text.strip_edges() != "" and pm_status != null and pm_status.text.strip_edges() != ""
		and pm_foot != null and pause_key != "" and pm_foot.text.begins_with(pause_key) and pm_foot.text.find("back to the world") >= 0,
		"SR-07 ValleyPauseMenu is one gilt column (spec S05) with every canonical action named in order, Resume first, and a foot line naming the pause key",
		"column=%s grids=%d actions=%d/6 title='%s' status='%s' foot='%s'" % [
			str(p_column != null), p_grids.size(), pause_action_count,
			pm_title.text if pm_title != null else "", pm_status.text if pm_status != null else "", pm_foot.text if pm_foot != null else ""]
	)

	# Test fit inside 1600x900 @ 1.0, 1280x720 @ 1.0, AND 1280x720 @ text_scale=1.50!
	var orig_vp_sz := root.size
	pm.open()
	await _render_frames(2)

	root.size = Vector2i(1600, 900)
	pm.set_text_scale(1.0)
	await _render_frames(3)
	var rect_900 := pm.get_panel_rect()
	var fits_900 := pm.fits_viewport(Vector2(1600.0, 900.0)) and rect_900.size.x <= 1600.0 and rect_900.size.y <= 900.0
	_ok(
		fits_900 and _subtree_upright(pm),
		"SR-08 The ValleyPauseMenu column fits strictly inside 1600x900 with 0 overflow & 100% upright",
		"rect=%s" % str(rect_900)
	)

	root.size = Vector2i(1280, 720)
	pm.set_text_scale(1.0)
	await _render_frames(3)
	var rect_720 := pm.get_panel_rect()
	var fits_720 := pm.fits_viewport(Vector2(1280.0, 720.0)) and rect_720.end.x <= 1600.0 and rect_720.end.y <= 900.0  # canvas du: a 1280x720 window is a 1600x900 du canvas (keep_height)
	_ok(
		fits_720,
		"SR-09 The ValleyPauseMenu column fits strictly inside 1280x720 at text_scale=1.00 with 0 clipping",
		"rect=%s" % str(rect_720)
	)

	pm.set_text_scale(1.50)
	await _render_frames(3)
	var rect_720_big := pm.get_panel_rect()
	var fits_720_big := pm.fits_viewport(Vector2(1280.0, 720.0)) and rect_720_big.end.x <= 1600.0 and rect_720_big.end.y <= 900.0  # canvas du: a 1280x720 window is a 1600x900 du canvas (keep_height)
	_ok(
		fits_720_big,
		"SR-10 The ValleyPauseMenu column fits strictly inside 1280x720 even at text_scale=1.50 with 0 overflow",
		"rect=%s" % str(rect_720_big)
	)

	pm.set_text_scale(1.0)
	root.size = orig_vp_sz
	pm.close(false)
	await _render_frames(2)

	# ==========================================================================
	# 3. Wave 6 Live Interactive RPG Pillars: Extended WorldCodex (850+ / 10 Ch) & DevConsole (76+ Subsystems)
	# ==========================================================================
	print("\n== 3. Wave 6 Live Interactive RPG Pillars: 850+ Codex (10 Chapters) & 76+ DevConsole Subsystems")

	var cm := orch.ensure_codex_model()
	var ch_order := cm.get_chapter_order()
	var ch_counts := cm.chapter_counts()
	var codex_total := cm.total_entry_count()
	var seen_ids: Dictionary = {}
	var dup_cnt := 0
	for cid: String in ch_order:
		for eid: String in cm.get_chapter_entry_ids(cid):
			if seen_ids.has(eid):
				dup_cnt += 1
			seen_ids[eid] = true
	_ok(
		codex_total >= 850 and ch_order.size() == 10 and dup_cnt == 0 and seen_ids.size() == codex_total,
		"SR-11 Extended WorldCodexModel indexes >= 850 live entries across 10 chapters with 0 duplicates",
		"total=%d chapters=%d dupes=%d" % [codex_total, ch_order.size(), dup_cnt]
	)

	var def_cm := WorldCodexModel.new(42, null, true)
	_ok(
		def_cm.get_chapter_order().size() == 6 and def_cm.total_entry_count() >= 507
		and not def_cm.include_institutions and not def_cm.include_living_pillars,
		"SR-12 Default 6-chapter WorldCodexModel contract strictly preserved (507/509 entries)",
		"default_total=%d chapters=%d" % [def_cm.total_entry_count(), def_cm.get_chapter_order().size()]
	)

	# Search checks across all 6 newly indexed Wave 6 interactive gameplay mechanics
	var q_cbt := cm.search("unblockable_heavy")
	var q_eco := cm.search("temperate_woodland")
	var q_spoor := cm.search("claw_bark")
	var q_camp := cm.search("venison_pottage")
	var q_ret := cm.search("shieldbearer_veteran")
	var q_form := cm.search("shield_wall")
	var q_lock := cm.search("treasury_wardlock")
	var q_trap := cm.search("tripwire_crossbow")
	var q_puz := cm.search("rune_dial_obelisk")
	_ok(
		not q_cbt.is_empty() and not q_eco.is_empty() and not q_spoor.is_empty()
		and not q_camp.is_empty() and not q_ret.is_empty() and not q_form.is_empty()
		and not q_lock.is_empty() and not q_trap.is_empty() and not q_puz.is_empty(),
		"SR-13 WorldCodex indexes all 6 Wave 6 gameplay pillars (Duels, Food-Webs/Spoor, Campcraft, Retinue, Wardlocks/Traps, Reliquary Puzzles)",
		"cbt=%d eco=%d spoor=%d camp=%d ret=%d form=%d lock=%d trap=%d puz=%d" % [
			q_cbt.size(), q_eco.size(), q_spoor.size(), q_camp.size(), q_ret.size(),
			q_form.size(), q_lock.size(), q_trap.size(), q_puz.size(),
		]
	)

	# 2-Player slot isolation on Wave 6 Codex entries
	cm.register_slot(0)
	cm.register_slot(1)
	var d_p0 := cm.discover_entry(0, "livel:camp_recipe_venison_pottage", "slice_test", 3100)
	var d_p1 := cm.discover_entry(1, "craft:puzzle_mech_rune_dial_obelisk", "slice_test", 3101)
	_ok(
		bool(d_p0.get("ok", false)) and bool(d_p1.get("ok", false))
		and cm.is_discovered(0, "livel:camp_recipe_venison_pottage")
		and not cm.is_discovered(1, "livel:camp_recipe_venison_pottage")
		and cm.is_discovered(1, "craft:puzzle_mech_rune_dial_obelisk")
		and not cm.is_discovered(0, "craft:puzzle_mech_rune_dial_obelisk"),
		"SR-14 Strict 2-player slot discovery isolation on Wave 6 Codex entries (0 cross-slot bleed)"
	)

	# Open live WorldCodexScreen inside LivingValley -> verify upright & WCAG AA >= 4.5:1
	var cx_open := valley.action_open_codex(WorldCodexModel.CHAPTER_CRAFTWORKS, "hearthfolk")
	await _render_frames(2)
	var cx_scr := orch.codex_screen
	var cx_up := cx_scr != null and bool(cx_scr.audit_upright_controls().get("ok", false))
	var cx_wcag := float(cx_scr.audit_wcag_contrast().get("min_measured_contrast", 0.0)) if cx_scr != null else 0.0
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		bool(cx_open.get("ok", false)) and cx_up and cx_wcag >= 4.5,
		"SR-15 Live in-world WorldCodexScreen renders expanded 10-chapter catalog upright & WCAG >= 4.5:1",
		"wcag=%.2f:1" % cx_wcag
	)

	# DevConsole: >= 76 registered subsystems + standalone autocomplete("s") preservation
	orch.set_dev_console_open(true)
	await _render_frames(1)

	var r_pil := dc.run_command("pillars")
	var pil_d: Dictionary = r_pil.get("data", {}) as Dictionary
	var sub_total := dc.subsystem_count()
	var domains: Array = pil_d.get("domains", []) as Array
	_ok(
		bool(r_pil.get("ok", false)) and sub_total >= 76
		and int(pil_d.get("total_subsystems", 0)) == sub_total
		and ("gameplay" in domains) and domains.size() >= 7,
		"SR-16 DevConsole registers >= 76 live subsystems across >= 7 domains including `gameplay`",
		"total=%d domains=%s" % [sub_total, str(domains)]
	)

	var r_pil_gp := dc.run_command("pillars gameplay")
	var gp_ids: Array = (r_pil_gp.get("data", {}) as Dictionary).get("subsystem_ids", []) as Array
	_ok(
		bool(r_pil_gp.get("ok", false)) and gp_ids.size() >= 6,
		"SR-17 DevConsole `pillars gameplay` filters to all Wave 6 interactive gameplay pillars",
		"gameplay=%s" % str(gp_ids)
	)

	var w6_pillars: Array[String] = [
		"combat_feel",
		"wildlife_ecology",
		"campcraft",
		"companion_retinue",
		"stealth_heists",
		"dungeon_puzzles",
	]
	var w6_hashes: Dictionary = {}
	var w6_gate_idx := 18
	for pid: String in w6_pillars:
		var r := dc.run_command("pillar " + pid)
		var rdata: Dictionary = r.get("data", {}) as Dictionary
		var sh := String(rdata.get("state_hash", ""))
		var metrics: Array = rdata.get("metrics", []) as Array
		if sh != "":
			w6_hashes[pid] = sh.substr(0, 12)
		_ok(
			bool(r.get("ok", false)) and sh.length() == 64 and not metrics.is_empty(),
			"SR-%02d DevConsole `pillar %s` instantiates live & returns deterministic SHA-256 state_hash" % [w6_gate_idx, pid],
			"metrics=%s hash=%s" % [str(metrics), sh.substr(0, 12)]
		)
		w6_gate_idx += 1

	var standalone_dc := DevConsole.new()
	var ac_s := standalone_dc.autocomplete("s")
	standalone_dc.free()
	var ac_w6 := dc.autocomplete("pillar dungeon_p")
	var r_cs := dc.run_command("codex_stats")
	var r_st := dc.run_command("status")
	_ok(
		(ac_s.get("candidates", []) as Array) == ["save", "skin", "status"]
		and String(ac_w6.get("completed", "")) == "pillar dungeon_puzzles"
		and bool(r_cs.get("ok", false)) and int((r_cs.get("data", {}) as Dictionary).get("total_entries", 0)) >= 850
		and bool(r_st.get("ok", false)) and int((r_st.get("data", {}) as Dictionary).get("live_subsystems", 0)) == sub_total,
		"SR-24 DevConsole preserves standalone autocomplete('s'), completes Wave 6 pillars & reports stats in `status`/`codex_stats`",
		"ac_w6='%s' codex=%d subs=%d" % [
			String(ac_w6.get("completed", "")),
			int((r_cs.get("data", {}) as Dictionary).get("total_entries", 0)),
			int((r_st.get("data", {}) as Dictionary).get("live_subsystems", 0)),
		]
	)

	orch.set_dev_console_open(false)
	await _render_frames(1)

	# ==========================================================================
	# 4. Quick Save (.rlmsav) -> Return to Main Menu -> Continue & Load Discovery -> Reload
	# ==========================================================================
	print("\n== 4. Living Valley Quick Save -> MainMenu Continue/Load Discovery -> Seamless Reload")

	var qsave_path := saves_dir.path_join("slice_release_quick.rlmsav")
	valley.quick_save_base = qsave_path
	var qs_res := valley.action_quick_save(true)
	var saved_file := String(qs_res.get("path", qsave_path))
	var val_sav := SaveGame.validate_file(saved_file)
	_ok(
		bool(qs_res.get("ok", false)) and FileAccess.file_exists(saved_file) and bool(val_sav.get("ok", false)),
		"SR-25 LivingValley Quick Save writes a valid Format-3 .rlmsav file",
		"file=%s" % saved_file.get_file()
	)

	var ret_v1 := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_after_v1 := _orphan_count() - base_orphans
	var amb_after_v1 := _ambience_fx_count()
	_ok(
		bool(ret_v1.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and menu.visible and orph_after_v1 == 0 and amb_after_v1 == base_amb_fx,
		"SR-26 LivingValley -> Return to Main Menu tears down cleanly (0 orphans, exact Ambience FX)",
		"orphans=%d amb_fx=%d/%d" % [orph_after_v1, amb_after_v1, base_amb_fx]
	)

	var cont_btn := menu.find_child("ContinueButton", true, false) as Button
	var discovered_n := menu.discovered_saves.size()
	var latest_p := String(menu.latest_valid_save.get("path", ""))
	_ok(
		discovered_n >= 1 and not menu.latest_valid_save.is_empty()
		and cont_btn != null and not cont_btn.disabled
		and latest_p.ends_with(".rlmsav"),
		"SR-27 MainMenu Continue & Load Game discover and validate the LivingValley .rlmsav save",
		"discovered=%d latest=%s" % [discovered_n, latest_p.get_file()]
	)

	# Reload seamlessly via MainMenu Continue!
	var cont_res := menu.trigger_continue()
	await _render_frames(5)
	await _physics_frames(2)
	var reloaded_valley := launcher.active_world as LivingValley
	_ok(
		bool(cont_res.get("ok", false)) and reloaded_valley != null
		and launcher.active_scene_id == RealmLauncher.SCENE_VALLEY
		and String(launcher.active_session_config.get("mode", "")) == "load_game",
		"SR-28 MainMenu Continue seamlessly reloads LivingValley from saved .rlmsav",
		"scene=%s mode=%s" % [launcher.active_scene_id, String(launcher.active_session_config.get("mode", ""))]
	)

	var ret_v2 := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_after_v2 := _orphan_count() - base_orphans
	_ok(
		bool(ret_v2.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_MENU and orph_after_v2 == 0,
		"SR-29 Reloaded LivingValley -> Return to Main Menu leaves 0 orphan nodes",
		"orphans=%d" % orph_after_v2
	)

	# ==========================================================================
	# 5. All Remaining Playable Realms Round-Trip (Hamlet, Inn, Sunken Vault Dungeon w/ Walk/Fly HUD)
	# ==========================================================================
	print("\n== 5. Playable Realms Round-Trip: Belorgard Hamlet, Sunken Flagon Inn & Sunken Vault Dungeon")

	# 5A. Belorgard Hamlet
	var h_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_HAMLET,
		"seed": 1,
		"preset": "old_empire",
		"build_visual_meshes": false,
		"slot": 0,
	})
	await _physics_frames(4)
	await _render_frames(3)
	var hamlet_ok := bool(h_res.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_HAMLET \
		and launcher.active_world != null and launcher.active_world.get("player_ctrl") != null
	var ret_h := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_hamlet := _orphan_count() - base_orphans
	_ok(
		hamlet_ok and bool(ret_h.get("ok", false)) and orph_hamlet == 0,
		"SR-30 Belorgard Hamlet launches & returns to Main Menu cleanly with 0 orphan nodes",
		"ok=%s orphans=%d" % [str(hamlet_ok), orph_hamlet]
	)

	# 5B. The Sunken Flagon Inn
	var i_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_INN,
		"preset": "sellsword",
		"slot": 0,
	})
	await _physics_frames(6)
	await _render_frames(3)
	var inn_node: Node = launcher.active_world
	var inn_ok := bool(i_res.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_INN \
		and inn_node != null and inn_node.get("bubble") != null and inn_node.get("panel") != null
	var ret_i := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_inn := _orphan_count() - base_orphans
	_ok(
		inn_ok and bool(ret_i.get("ok", false)) and orph_inn == 0,
		"SR-31 The Sunken Flagon Inn launches & returns to Main Menu cleanly with 0 orphan nodes",
		"ok=%s orphans=%d" % [str(inn_ok), orph_inn]
	)

	# 5C. Sunken Vault Dungeon (Enhanced Walk/Fly Toggle Button + Controls Hint Strip + Upright + Return)
	var d_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_DUNGEON,
		"slot": 0,
	})
	await _physics_frames(4)
	await _render_frames(3)
	var dung_node: Node = launcher.active_world
	var dung_hud := dung_node.find_child("DungeonLauncherHud", true, false) if dung_node != null else null
	var dung_panel := dung_node.find_child("DungeonReturnPanel", true, false) if dung_node != null else null
	var dung_menu_btn := dung_node.find_child("MainMenuButton", true, false) as Button if dung_node != null else null
	var dung_walk_btn := dung_node.find_child("WalkModeButton", true, false) as Button if dung_node != null else null
	var dung_hint := dung_node.find_child("DungeonControlsHint", true, false) as Label if dung_node != null else null

	var walk_initial := bool(dung_node.get("_walking")) if dung_node != null else false
	var walk_lbl_initial := dung_walk_btn.text if dung_walk_btn != null else ""
	if dung_walk_btn != null:
		dung_walk_btn.pressed.emit()
	await _render_frames(2)
	var walk_after_click := bool(dung_node.get("_walking")) if dung_node != null else false
	var walk_lbl_after := dung_walk_btn.text if dung_walk_btn != null else ""
	if dung_walk_btn != null:
		dung_walk_btn.pressed.emit()
	await _render_frames(2)
	var walk_restored := bool(dung_node.get("_walking")) if dung_node != null else true
	var walk_lbl_restored := dung_walk_btn.text if dung_walk_btn != null else ""

	_ok(
		bool(d_res.get("ok", false)) and dung_hud != null and dung_panel != null
		and dung_menu_btn != null and dung_walk_btn != null and dung_hint != null
		and dung_hint.text == "[W][A][S][D] Move · [Right Click] Look · [E] Doors · [Tab] Walk/Fly · [Esc] Free Cursor"   # filled from actions (InputPrompt): the dungeon's walk/fly is debug_freecam_toggle
		and _subtree_upright(dung_hud),
		"SR-32 Sunken Vault Dungeon mounts enhanced dark-stone HUD with Walk/Fly button & controls hint strip (100% upright)",
		"hint='%s'" % (dung_hint.text if dung_hint != null else "")
	)
	_ok(
		(not walk_initial) and walk_lbl_initial == "WALK MODE"
		and walk_after_click and walk_lbl_after == "FLY MODE"
		and (not walk_restored) and walk_lbl_restored == "WALK MODE",
		"SR-33 Sunken Vault WalkModeButton toggles world_inst._toggle_walk() cleanly (WALK MODE <-> FLY MODE)",
		"states=%s/%s/%s labels=%s/%s/%s" % [
			str(walk_initial), str(walk_after_click), str(walk_restored),
			walk_lbl_initial, walk_lbl_after, walk_lbl_restored,
		]
	)

	if dung_menu_btn != null:
		dung_menu_btn.pressed.emit()
	else:
		launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_dung := _orphan_count() - base_orphans

	# Final full RealmLauncher teardown
	launcher.queue_free()
	await _render_frames(5)
	await _physics_frames(2)
	var final_orphans := _orphan_count() - base_orphans
	var final_amb_fx := _ambience_fx_count()
	_ok(
		orph_dung == 0 and final_orphans == 0 and final_amb_fx == base_amb_fx,
		"SR-34 Sunken Vault return & full RealmLauncher teardown leave 0 orphan nodes & exact Ambience bus FX",
		"dung_orph=%d final_orph=%d amb_fx=%d/%d" % [orph_dung, final_orphans, final_amb_fx, base_amb_fx]
	)

	# ==========================================================================
	# 6. Static Hygiene Audit & Canonical Bit-Identical Digest
	# ==========================================================================
	print("\n== 6. Static Hygiene Audit & Deterministic SLICE_RELEASE_DIGEST")
	var owned_scripts: Array[String] = [
		"res://scenes/launcher.gd",
		"res://scenes/menu/main_menu.gd",
		"res://scenes/valley/valley_pause_menu.gd",
		"res://ui/codex/world_codex_model.gd",
		"res://ui/dev_console.gd",
		"res://ui/world_hud_orchestrator.gd",
	]
	var violations: Array[String] = []
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\bget_player\\s*\\(|static\\s+var\\s+(the_|local_)?player\\b")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(rand" + "f|rand" + "i|randfn|randf_range|randi_range|RandomNumber" + "Generator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_" + "bytes|store_" + "var)\\b")
	for sp: String in owned_scripts:
		var abs_p := ProjectSettings.globalize_path(sp)
		var lines := FileAccess.get_file_as_string(abs_p).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var st := ln.strip_edges()
			if st.begins_with("#"):
				continue
			var code := ln.split("#", true, 1)[0]
			if re_raw_key.search(code) != null:
				violations.append("%s:%d raw_key" % [sp, li + 1])
			if re_singleton.search(code) != null:
				violations.append("%s:%d singleton" % [sp, li + 1])
			if re_rng.search(code) != null:
				violations.append("%s:%d raw_rng" % [sp, li + 1])
			if re_bin.search(code) != null:
				violations.append("%s:%d unsafe_bin" % [sp, li + 1])
	_ok(
		violations.is_empty(),
		"SR-35 Static hygiene scan across all 6 owned release-polish scripts (0 raw keys/singletons/RNG/unsafe IO)",
		"violations=%s" % (str(violations) if not violations.is_empty() else "0")
	)

	_digest = {
		"menu_codex_6ch": menu_codex_cnt,
		"default_codex_6ch": def_cm.total_entry_count(),
		"extended_codex_10ch": codex_total,
		"extended_codex_chapters": ch_counts,
		"subsystems_total": sub_total,
		"gameplay_pillars": gp_ids,
		"wave6_pillar_hashes": w6_hashes,
		"pause_column_actions": pause_action_count,
		"pause_fits_900": fits_900,
		"pause_fits_720": fits_720,
		"pause_fits_720_150": fits_720_big,
		"walk_toggle_ok": (not walk_initial) and walk_after_click and (not walk_restored),
		"final_orphans": final_orphans,
		"hygiene_clean": violations.is_empty(),
	}
	var digest_sha := RealmRng.hash_variant(_digest)
	_ok(
		digest_sha.length() == 64 and _failed == 0,
		"SR-36 Canonical deterministic SLICE_RELEASE_DIGEST computed cleanly",
		"sha256=%s" % digest_sha.substr(0, 16)
	)

	_remove_dir_recursive(tmp_root)

	print("SLICE_RELEASE_DIGEST=%s" % digest_sha)
	print("=== Full-Slice Release Suite Summary: %d passed, %d failed (codex=%d, subsystems=%d, orphans=%d) ===" % [
		_passed, _failed, codex_total, sub_total, final_orphans,
	])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
