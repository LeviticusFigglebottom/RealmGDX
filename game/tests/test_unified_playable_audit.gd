extends SceneTree
## Independent Skeptical Unified Game Playable & Visual Audit Suite.
##
## Headless adversarial audit (run TWICE to confirm bit-identical digest & 0 orphans):
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/test_unified_playable_audit.gd
##
## Forward+ Vulkan 1600x900 2x2 playable contact-sheet capture:
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1600x900 --path game --script res://tests/test_unified_playable_audit.gd -- --capture

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const AUDIT_PNG_REL := "res://tests/results/unified_game_audit.png"
const CAP_W := 1600
const CAP_H := 900
const SettingsWindowT := preload("res://ui/settings_window.gd")

var _passed := 0
var _failed := 0
var _tmp_dirs: Array[String] = []
var _digest: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _ok(section: String, cond: bool, label: String, detail: Variant = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	var suffix := (" — " + str(detail)) if str(detail) != "" else ""
	var line := "  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", section, label, suffix]
	if cond:
		print(line)
	else:
		printerr(line)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("unified_playable_audit_" + tag)
	_remove_dir_recursive(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp_dirs.append(base)
	return base


static func _remove_dir_recursive(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_remove_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temps() -> void:
	for d: String in _tmp_dirs:
		_remove_dir_recursive(d)
	_tmp_dirs.clear()


static func _count_rotated_controls(node: Node) -> int:
	var n := 0
	if node is Control and absf((node as Control).rotation) > 1e-5:
		n += 1
	for c in node.get_children():
		n += _count_rotated_controls(c)
	return n


## The settings of data/config/client_prefs.json that Settings does not show on any tab. The data says how many there are (a number
## written here, 35 and then 43, was red at every new setting and would have let a lost one pass beside a new one). No data is no answer.
## The two the window names itself as having no plain row (SettingsWindow.NO_ROW) are left out here; the picture's preset has a row of its
## own instead, asked for where this is called.
static func _settings_without_a_row(registry: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var doc: Variant = DataRoot.load_json("config/client_prefs.json")
	var rows: Array = (doc as Dictionary).get("prefs", []) if doc is Dictionary else []
	if rows.is_empty():
		out.append("config/client_prefs.json")
	for row: Dictionary in rows:
		var key := String(row.get("key", ""))
		if key in SettingsWindowT.NO_ROW:
			continue
		if key == "" or String((registry.get(key, {}) as Dictionary).get("tab", "")) == "":
			out.append(key)
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var user_args := OS.get_cmdline_user_args()
	if "--capture" in user_args:
		var cap_done := await _run_forward_plus_capture()
		_cleanup_temps()
		await _render_frames(4)
		await _frames(2)
		var cap_orphans := _orphan_count()
		_ok("CAPTURE", cap_done and cap_orphans == 0, "Forward+ capture completed cleanly with 0 orphan nodes", "done=%s orphans=%d" % [str(cap_done), cap_orphans])
		print("UNIFIED_VISUAL_CAPTURE %s %d/%d" % ["PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed])
		quit(0 if _failed == 0 else 1)
		return

	if root != null:
		root.size = Vector2i(CAP_W, CAP_H)
	print("==========================================================================")
	print("INDEPENDENT SKEPTICAL UNIFIED GAME PLAYABLE AUDIT")
	print("==========================================================================")

	await _test_1_project_entry_and_startup_controls()
	await _test_2_main_menu_ux_and_direct_world_entry()
	await _test_3_full_three_world_roundtrip_and_saves()
	await _test_4_adversarial_edge_cases()
	_test_5_static_hygiene()

	_cleanup_temps()
	await _render_frames(4)
	await _frames(2)

	var final_orphans := _orphan_count()
	_ok("TEARDOWN", final_orphans == 0, "Zero orphan nodes at suite exit", "orphans=%d" % final_orphans)
	_digest["final_orphans"] = final_orphans

	var digest_hex := RealmRng.hash_variant(_digest)
	print("--------------------------------------------------------------------------")
	print("UNIFIED_AUDIT_DIGEST=%s" % digest_hex)
	print("UNIFIED_PLAYABLE_AUDIT %s %d/%d" % ["PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. Project Entry & Subprocess Startup Controls (--check-boot, --nodata)
# ==============================================================================

func _test_1_project_entry_and_startup_controls() -> void:
	print("-- 1. Project Entry (project.godot -> launcher.tscn), --check-boot & --nodata --")
	var main_scene := String(ProjectSettings.get_setting("application/run/main_scene", ""))
	var page := load("res://scenes/first_page.gd") as GDScript
	_ok("BOOT", main_scene == "res://scenes/first_page.tscn" and String(page.get_script_constant_map().get("LAUNCHER", "")) == LAUNCHER_SCENE,
		"project.godot starts with the first page, and the first page puts in res://scenes/launcher.tscn", main_scene)

	var game_dir := ProjectSettings.globalize_path("res://").simplify_path()
	var exe := OS.get_executable_path()

	# 1a. Subprocess launcher.tscn -- --check-boot -> exit 0, PASS banner, 0 errors/leaks
	var out_boot: Array = []
	var rc_boot := OS.execute(exe, ["--headless", "--path", game_dir, LAUNCHER_SCENE, "--", "--check-boot"], out_boot, true)
	var txt_boot := "\n".join(out_boot)
	var boot_clean := rc_boot == 0 \
		and txt_boot.find("REALM_LAUNCHER_BOOT_CHECK PASS") != -1 \
		and txt_boot.find("ERROR:") == -1 \
		and txt_boot.find("SCRIPT ERROR:") == -1 \
		and txt_boot.find("ObjectDB instances leaked") == -1
	_ok("BOOT", boot_clean, "Subprocess launcher.tscn -- --check-boot exits 0 with PASS and 0 errors/leaks", "rc=%d" % rc_boot)

	# 1b. Subprocess launcher.tscn -- --nodata -> clean exit code 2, missing data message, 0 SCRIPT ERROR
	var out_nodata: Array = []
	var rc_nodata := OS.execute(exe, ["--headless", "--path", game_dir, LAUNCHER_SCENE, "--", "--nodata"], out_nodata, true)
	var txt_nodata := "\n".join(out_nodata)
	var nodata_clean := rc_nodata == 2 \
		and txt_nodata.find("missing data/") != -1 \
		and txt_nodata.find("SCRIPT ERROR:") == -1 \
		and txt_nodata.find("ObjectDB instances leaked") == -1
	_ok("BOOT", nodata_clean, "Subprocess launcher.tscn -- --nodata fails fast (rc=2) with clean error and 0 SCRIPT ERROR", "rc=%d" % rc_nodata)

	# 1c. Subprocess --check-boot with --nodata -> clean exit code 1, FAIL banner, 0 SCRIPT ERROR (regression check for MainMenu null-pref crash)
	var out_cb_nd: Array = []
	var rc_cb_nd := OS.execute(exe, ["--headless", "--path", game_dir, LAUNCHER_SCENE, "--", "--nodata", "--check-boot"], out_cb_nd, true)
	var txt_cb_nd := "\n".join(out_cb_nd)
	var cb_nd_clean := rc_cb_nd == 1 \
		and txt_cb_nd.find("REALM_LAUNCHER_BOOT_CHECK FAIL") != -1 \
		and txt_cb_nd.find("SCRIPT ERROR:") == -1
	_ok("BOOT", cb_nd_clean, "Subprocess launcher.tscn -- --nodata --check-boot exits 1 with FAIL banner and 0 SCRIPT ERROR", "rc=%d" % rc_cb_nd)

	_digest["boot"] = {
		"main_scene": main_scene,
		"rc_boot": rc_boot,
		"rc_nodata": rc_nodata,
		"rc_cb_nd": rc_cb_nd,
	}


# ==============================================================================
# 2. Live MainMenu Interactivity, Real-Player World Reachability & Screens
# ==============================================================================

func _test_2_main_menu_ux_and_direct_world_entry() -> void:
	print("-- 2. Live MainMenu Interactivity, All-3-Worlds Reachability, Settings & Credits --")
	var tmp_saves := _make_temp_dir("ux_saves")
	var tmp_prefs := _make_temp_dir("ux_prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(2)

	var menu := launcher.menu_node
	var btn_cont: Button = menu.find_child("ContinueButton", true, false) as Button
	var btn_new: Button = menu.find_child("NewGameButton", true, false) as Button
	var btn_load: Button = menu.find_child("LoadGameButton", true, false) as Button
	var btn_set: Button = menu.find_child("SettingsButton", true, false) as Button
	var btn_cred: Button = menu.find_child("CreditsButton", true, false) as Button
	var btn_quit: Button = menu.find_child("QuitButton", true, false) as Button
	var btn_valley: Button = menu.find_child("QuickValleyButton", true, false) as Button
	var btn_hamlet: Button = menu.find_child("QuickHamletButton", true, false) as Button
	var btn_inn: Button = menu.find_child("QuickInnButton", true, false) as Button

	# UI overhaul (docs/UI_GODOT_AUDIT_SPEC.md, title screen): with no save Continue is absent (disabled and
	# hidden), Credits is a text link under the column, and the three direct-entry buttons live in the Realm Tools
	# window, which is a developer shortcut and is closed until asked for.
	var btn_cred_link: Button = menu.find_child("CreditsLinkButton", true, false) as Button
	var core_btns_ok := btn_cont != null and btn_cont.disabled and not btn_cont.is_visible_in_tree() \
		and btn_new != null and not btn_new.disabled and btn_new.is_visible_in_tree() \
		and btn_load != null and not btn_load.disabled \
		and btn_set != null and not btn_set.disabled \
		and btn_cred != null and not btn_cred.disabled \
		and btn_cred_link != null and btn_cred_link.is_visible_in_tree() \
		and btn_quit != null and not btn_quit.disabled
	_ok("MENU_UX", core_btns_ok, "MainMenu mounts live with Continue absent (no save) and New/Load/Settings/Quit plus a Credits link")

	var world_hidden_first := btn_valley != null and not btn_valley.is_visible_in_tree()
	menu.set_realm_tools_open(true)
	await _render_frames(1)
	var world_btns_ok := world_hidden_first and btn_valley != null and btn_valley.is_visible_in_tree() \
		and btn_hamlet != null and btn_hamlet.is_visible_in_tree() \
		and btn_inn != null and btn_inn.is_visible_in_tree()
	menu.set_realm_tools_open(false)
	await _render_frames(1)
	_ok("MENU_UX", world_btns_ok, "MainMenu keeps the direct-entry buttons for Living Valley, Belorgard Hamlet and The Sunken Flagon off the title and shows them in Realm Tools",
		"[%s, %s, %s]" % [
			btn_valley.text if btn_valley != null else "missing",
			btn_hamlet.text if btn_hamlet != null else "missing",
			btn_inn.text if btn_inn != null else "missing",
		])

	var rot_n := _count_rotated_controls(menu)
	_ok("MENU_UX", rot_n == 0, "MainMenu controls are 100% upright (0 rotated controls)", "rotated=%d" % rot_n)

	# Interactive screen navigation: Settings (every pref of the data) -> Credits (CREDITS.md) -> Load -> Title
	btn_set.pressed.emit()
	await _render_frames(1)
	var unset := _settings_without_a_row(menu.settings_widget_registry)
	var settings_ok := menu.current_screen == MainMenu.SCREEN_SETTINGS and unset.is_empty() \
		and menu.settings_window().find_child("GraphicsRow_quality", true, false) != null
	# Planted: one setting that the window lost, and one that stands on no tab, are both seen.
	var planted := menu.settings_widget_registry.duplicate(true)
	planted.erase("gameplay.gore")
	(planted.get("audio.sfx_volume", {}) as Dictionary)["tab"] = ""
	_ok("MENU_UX", _settings_without_a_row(planted) == PackedStringArray(["audio.sfx_volume", "gameplay.gore"]),
		"planted: a setting of the data that Settings has no row for is named", str(_settings_without_a_row(planted)))
	var sv_prefs := menu.apply_and_save_settings()
	btn_cred.pressed.emit()
	await _render_frames(1)
	var credits_ok := menu.current_screen == MainMenu.SCREEN_CREDITS and menu.credits_text_loaded.find("Cinzel") != -1
	btn_load.pressed.emit()
	await _render_frames(1)
	var load_ok := menu.current_screen == MainMenu.SCREEN_LOAD_GAME
	menu.show_screen(MainMenu.SCREEN_TITLE)
	await _render_frames(1)
	_ok("MENU_UX", settings_ok and bool(sv_prefs.get("ok", false)) and credits_ok and load_ok and menu.current_screen == MainMenu.SCREEN_TITLE,
		"MainMenu navigates cleanly across Settings (all %d prefs of the data), Credits(live CREDITS.md), Load Game, and back to Title" % menu.settings_widget_registry.size(),
		"settings %s without a row: %s, saved=%s credits=%s load=%s" % [str(settings_ok), str(unset), str(sv_prefs.get("ok", false)), str(credits_ok), str(load_ok)])

	_digest["menu_ux"] = {
		"core_btns": core_btns_ok,
		"world_btns": world_btns_ok,
		"rotated": rot_n,
		"settings_widgets": menu.settings_widget_registry.size(),
	}

	launcher.queue_free()
	await _render_frames(4)
	_ok("MENU_UX", _orphan_count() == 0, "MainMenu UX test teardown leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ==============================================================================
# 3. Full 3-World Round-Trip Stress Test + Journal/DevConsole/QuickSave/Continue
# ==============================================================================

func _test_3_full_three_world_roundtrip_and_saves() -> void:
	print("-- 3. Full Round-Trip: Menu -> Living Valley (Journal/DevConsole/QuickSave) -> Menu -> 2nd Wizard -> Continue -> Hamlet -> Menu -> Inn -> Menu --")
	var tmp_saves := _make_temp_dir("rt_saves")
	var tmp_prefs := _make_temp_dir("rt_prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(2)

	var menu := launcher.menu_node
	var btn_cont: Button = menu.find_child("ContinueButton", true, false) as Button
	var btn_new: Button = menu.find_child("NewGameButton", true, false) as Button
	var btn_hamlet: Button = menu.find_child("QuickHamletButton", true, false) as Button
	var btn_inn: Button = menu.find_child("QuickInnButton", true, false) as Button

	# --- Leg 1: New Game Wizard (realm, the Advanced door with rules and history, origin, who you are) -> Enter World -> Living Valley ---
	btn_new.pressed.emit()
	await _render_frames(1)
	var wiz_next: Button = menu.find_child("WizardNextButton", true, false) as Button
	# Rules and history stand behind the one Advanced door of the realm step; the way on goes realm -> origin.
	var steps_ok := menu.current_wizard_step == MainMenu.STEP_REALM and not menu.advanced_world_rules_open
	for st: int in [MainMenu.STEP_RULES, MainMenu.STEP_HISTORY]:
		menu.set_wizard_step(st)
		await _render_frames(1)
		steps_ok = steps_ok and menu.current_wizard_step == st and menu.advanced_world_rules_open
	menu.set_advanced_world_rules_open(false)
	await _render_frames(1)
	steps_ok = steps_ok and menu.current_wizard_step == MainMenu.STEP_REALM and not menu.advanced_world_rules_open
	wiz_next.pressed.emit()
	await _render_frames(1)
	var on_spawn_step := steps_ok and menu.current_screen == MainMenu.SCREEN_NEW_GAME and menu.current_wizard_step == MainMenu.STEP_ORIGIN
	# Spawn Picker's Next opens Who You Are (P5 creator); its Begin Journey enters the world.
	wiz_next.pressed.emit()
	await _render_frames(1)
	on_spawn_step = on_spawn_step and menu.current_screen == MainMenu.SCREEN_CREATOR
	if menu.current_screen == MainMenu.SCREEN_CREATOR:
		var creator_begin := menu.find_child("CharacterCreatorView", true, false)
		if creator_begin != null:
			creator_begin.call(&"begin")
	await _frames(5)
	await _render_frames(3)

	var valley: LivingValley = launcher.active_world as LivingValley
	var valley_mounted := on_spawn_step and valley != null and is_instance_valid(valley) \
		and launcher.active_scene_id == RealmLauncher.SCENE_VALLEY \
		and not menu.visible \
		and valley.hud_orchestrator != null \
		and valley.hud_orchestrator.screens_host != null \
		and valley.hud_orchestrator.screens_host.get_tab_order().size() == 10 \
		and valley.hud_orchestrator.calendar_hud != null \
		and valley.hud_orchestrator.notice_toast_bar != null \
		and valley.hud_orchestrator.dev_console != null \
		and valley.autosave_manager != null \
		and valley.autosave_root == tmp_saves
	_ok("ROUNDTRIP", valley_mounted, "New Game Wizard (5 steps -> Enter World) launches live Living Valley with full WorldHudOrchestrator & saves_root",
		"scene=%s spawn_step=%s menu=%s saves=%s tabs=%d" % [launcher.active_scene_id, on_spawn_step, menu.visible, valley != null and valley.autosave_root == tmp_saves, valley.hud_orchestrator.screens_host.get_tab_order().size() if (valley != null and valley.hud_orchestrator != null) else 0])

	# Open Journal & DevConsole inside Living Valley
	var j_opened := valley.hud_orchestrator.open_screen(&"journal")
	var j_state_ok := j_opened and valley.hud_orchestrator.is_screens_open() \
		and valley.hud_orchestrator.screens_host.active_screen_id() == &"journal" \
		and valley.hud_orchestrator.is_hud_suppressed() \
		and not valley.player_ctrl.input_enabled
	valley.hud_orchestrator.close_screens()
	var j_closed_ok := not valley.hud_orchestrator.is_screens_open() and valley.player_ctrl.input_enabled

	var cal_tick_before := int(valley.hud_orchestrator.calendar_hud.get_snapshot().get("tick", 0))
	var dc_opened := valley.hud_orchestrator.set_dev_console_open(true)
	var dc_cmd := valley.hud_orchestrator.dev_console.run_command("tick 60")
	var cal_tick_after := int(valley.hud_orchestrator.calendar_hud.get_snapshot().get("tick", 0))
	var dc_closed := not valley.hud_orchestrator.set_dev_console_open(false)
	_ok("ROUNDTRIP", j_state_ok and j_closed_ok and dc_opened and bool(dc_cmd.get("ok", false)) and cal_tick_after == cal_tick_before + 60 and dc_closed,
		"Living Valley Journal & DevConsole (`tick 60`) open, mutate CalendarHud, suppress/restore cleanly",
		"tick %d->%d" % [cal_tick_before, cal_tick_after])

	# Quick Save (.rlmsav) inside Living Valley
	var qs_valley := valley.action_quick_save()
	var qs_valley_path := String(qs_valley.get("path", ""))
	var qs_valley_val := SaveGame.validate_file(qs_valley_path) if qs_valley_path != "" else {"ok": false}
	_ok("ROUNDTRIP", bool(qs_valley.get("ok", false)) and bool(qs_valley_val.get("ok", false)) and qs_valley_path.begins_with(tmp_saves),
		"Living Valley Quick Save writes validated Format-3 .rlmsav inside launcher saves_root",
		qs_valley_path.get_file())

	# Return to Menu via ValleyPauseMenu's MainMenuButton!
	valley.pause_menu.open()
	await _render_frames(1)
	var v_mm_btn: Button = valley.pause_menu.find_child("MainMenuButton", true, false) as Button
	_ok("ROUNDTRIP", v_mm_btn != null and v_mm_btn.visible, "ValleyPauseMenu shows live Return to Main Menu button")
	v_mm_btn.pressed.emit()
	await _render_frames(5)
	await _frames(3)

	var orphans_after_valley := _orphan_count()
	var cont_discovered := not btn_cont.disabled and menu.discovered_saves.size() == 1 \
		and String(menu.latest_valid_save.get("path", "")) == qs_valley_path
	_ok("ROUNDTRIP", launcher.active_world == null and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and not paused and menu.visible and orphans_after_valley == 0 and cont_discovered,
		"Living Valley -> Return to Menu leaves 0 orphans, unpauses, and Continue discovers the new .rlmsav",
		"orphans=%d saves=%d continue_enabled=%s" % [orphans_after_valley, menu.discovered_saves.size(), str(not btn_cont.disabled)])

	# --- Leg 1b: Re-entering New Game Wizard a SECOND time (same preset/seed) MUST NOT fail! ---
	btn_new.pressed.emit()
	await _render_frames(1)
	menu.set_wizard_step(4)
	await _render_frames(1)
	var r2 := menu.launch_new_world()
	await _frames(4)
	await _render_frames(2)
	var second_wiz_ok := bool(r2.get("ok", false)) and launcher.active_scene_id == RealmLauncher.SCENE_VALLEY and launcher.active_world != null
	launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)
	var orphans_after_wiz2 := _orphan_count()
	_ok("ROUNDTRIP", second_wiz_ok and orphans_after_wiz2 == 0,
		"Second New Game Wizard launch with same preset/seed succeeds after Return-to-Menu with 0 orphans",
		"ok=%s err='%s' orphans=%d" % [str(bool(r2.get("ok", false))), String(r2.get("error", "")), orphans_after_wiz2])

	# --- Leg 1c: Continue button loads the saved Living Valley .rlmsav cleanly ---
	btn_cont.pressed.emit()
	await _frames(4)
	await _render_frames(2)
	var cont_loaded_ok := launcher.active_world is LivingValley \
		and launcher.active_scene_id == RealmLauncher.SCENE_VALLEY \
		and String(launcher.active_session_config.get("mode", "")) == "load_game" \
		and String(launcher.active_session_config.get("save_path", "")) == qs_valley_path
	launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)
	var orphans_after_cont := _orphan_count()
	_ok("ROUNDTRIP", cont_loaded_ok and orphans_after_cont == 0,
		"Continue button loads Living Valley .rlmsav cleanly and returns to Menu with 0 orphans",
		"orphans=%d" % orphans_after_cont)

	# --- Leg 2: MainMenu -> QuickHamletButton -> Belorgard Hamlet -> Return to Menu (0 orphans!) ---
	btn_hamlet.pressed.emit()
	await _frames(4)
	await _render_frames(3)
	var hamlet: HamletDemo = launcher.active_world as HamletDemo
	var h_mm_btn: Button = hamlet.pause_menu.find_child("MainMenuButton", true, false) as Button if (hamlet != null and hamlet.pause_menu != null) else null
	var hamlet_ok := hamlet != null and is_instance_valid(hamlet) \
		and launcher.active_scene_id == RealmLauncher.SCENE_HAMLET \
		and String(hamlet.settlement_name) == "Belorgard" \
		and hamlet.npc_actors.size() > 0 \
		and hamlet.world_hud != null and hamlet.world_hud.calendar_hud != null \
		and hamlet.saves_root == tmp_saves \
		and h_mm_btn != null
	_ok("ROUNDTRIP", hamlet_ok, "MainMenu QuickHamletButton launches live Belorgard Hamlet with villagers, CalendarHud, saves_root & MAIN MENU button",
		"settlement=%s pop=%d" % [String(hamlet.settlement_name) if hamlet != null else "", hamlet.npc_actors.size() if hamlet != null else 0])

	var hamlet_pop := hamlet.npc_actors.size() if hamlet != null else 0
	if hamlet != null and hamlet.pause_menu != null:
		hamlet.pause_menu.open()
		await _render_frames(1)
	if h_mm_btn != null:
		h_mm_btn.pressed.emit()
	else:
		launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)
	var orphans_after_hamlet := _orphan_count()
	_ok("ROUNDTRIP", launcher.active_world == null and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and not paused and menu.visible and orphans_after_hamlet == 0,
		"Belorgard Hamlet -> Return to Menu tears down cleanly with 0 orphans",
		"orphans=%d" % orphans_after_hamlet)

	# --- Leg 3: MainMenu -> QuickInnButton -> The Sunken Flagon -> QuickSave -> Return to Menu (0 orphans!) ---
	btn_inn.pressed.emit()
	await _frames(8)
	await _render_frames(3)
	var inn: Node = launcher.active_world
	var i_mm_btn: Button = inn.get("menu").find_child("MainMenuButton", true, false) as Button if (inn != null and inn.get("menu") != null) else null
	var inn_ok := inn != null and is_instance_valid(inn) \
		and launcher.active_scene_id == RealmLauncher.SCENE_INN \
		and inn.get("bubble") != null and inn.get("pc") != null and inn.get("panel") != null \
		and inn.get("world_hud") != null \
		and String(inn.get("saves_root")) == tmp_saves \
		and i_mm_btn != null
	_ok("ROUNDTRIP", inn_ok, "MainMenu QuickInnButton launches live The Sunken Flagon with WorldHudOrchestrator, saves_root & MAIN MENU button",
		"saves_root_matched=%s" % str(inn != null and String(inn.get("saves_root")) == tmp_saves))

	var qs_inn: Dictionary = inn.call(&"quicksave", "Sunken Flagon Audit Save", true) if inn != null else {}
	var qs_inn_path := String(qs_inn.get("path", ""))
	var qs_inn_val := SaveGame.validate_file(qs_inn_path) if qs_inn_path != "" else {"ok": false}
	_ok("ROUNDTRIP", bool(qs_inn.get("ok", false)) and bool(qs_inn.get("saved", false)) and bool(qs_inn_val.get("ok", false)) and qs_inn_path.begins_with(tmp_saves),
		"The Sunken Flagon quicksave writes validated Format-3 .rlmsav inside launcher saves_root",
		qs_inn_path.get_file())

	if inn != null and inn.get("menu") != null:
		inn.get("menu").call(&"open")
		await _render_frames(1)
	if i_mm_btn != null:
		i_mm_btn.pressed.emit()
	else:
		launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)
	var orphans_after_inn := _orphan_count()
	_ok("ROUNDTRIP", launcher.active_world == null and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and not paused and menu.visible and orphans_after_inn == 0 and menu.discovered_saves.size() == 2,
		"The Sunken Flagon -> Return to Menu leaves 0 orphans and MainMenu discovers both Valley & Inn saves",
		"orphans=%d saves=%d" % [orphans_after_inn, menu.discovered_saves.size()])

	_digest["roundtrip"] = {
		"valley_tick_delta": cal_tick_after - cal_tick_before,
		"orphans_after_valley": orphans_after_valley,
		"second_wiz_ok": second_wiz_ok,
		"cont_loaded_ok": cont_loaded_ok,
		"hamlet_pop": hamlet_pop,
		"orphans_after_hamlet": orphans_after_hamlet,
		"orphans_after_inn": orphans_after_inn,
		"total_saves_discovered": menu.discovered_saves.size(),
	}

	launcher.queue_free()
	await _render_frames(4)
	await _frames(2)
	_ok("ROUNDTRIP", _orphan_count() == 0, "Round-trip launcher teardown leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ==============================================================================
# 4. Adversarial Edge Cases (Corrupt .rlmsav Quarantine, Rapid Double-Clicks)
# ==============================================================================

func _test_4_adversarial_edge_cases() -> void:
	print("-- 4. Adversarial Edge Cases: Corrupt .rlmsav Quarantine & Rapid Double-Click Stress --")
	var tmp_saves := _make_temp_dir("adv_saves")
	var tmp_prefs := _make_temp_dir("adv_prefs")

	# Seed 1 valid Format-3 save + 4 distinct corrupt .rlmsav variants
	var wdir := tmp_saves.path_join("adv_world")
	DirAccess.make_dir_recursive_absolute(wdir)
	var env := SaveGame.build_envelope({
		"world_seed": 99, "tick": 518400 * 4, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "audit", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 10, "save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "Intact Chronicle", "world_id": "adv_world",
	}, [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0])),
	])
	var valid_p := wdir.path_join("good.rlmsav")
	SaveGame.atomic_write(valid_p, env["bytes"], false)

	var flipped: PackedByteArray = (env["bytes"] as PackedByteArray).duplicate()
	if flipped.size() > 24:
		flipped[flipped.size() - 8] = flipped[flipped.size() - 8] ^ 0xFF

	var corrupt_files := [
		["empty.rlmsav", PackedByteArray()],
		["ascii_junk.rlmsav", "NOT_A_VALID_RLMSAV_FILE".to_utf8_buffer()],
		["trunc_magic.rlmsav", PackedByteArray([82, 76, 77, 83, 65, 86, 0, 0, 3, 0])],
		["bitflip_crc.rlmsav", flipped],
	]
	var corrupt_paths: Array[String] = []
	for cf: Array in corrupt_files:
		var cp := wdir.path_join(String(cf[0]))
		var fa := FileAccess.open(cp, FileAccess.WRITE)
		fa.store_buffer(cf[1] as PackedByteArray)
		fa.close()
		corrupt_paths.append(cp)

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(2)

	var menu := launcher.menu_node
	var valid_n := 0
	var quar_n := 0
	for entry: Dictionary in menu.discovered_saves:
		if bool(entry["ok"]):
			valid_n += 1
		else:
			quar_n += 1

	var all_corrupt_refused := true
	for cp: String in corrupt_paths:
		if bool(menu.trigger_load_save(cp).get("ok", false)):
			all_corrupt_refused = false
		if bool(launcher.load_world_from_save(cp).get("ok", false)):
			all_corrupt_refused = false

	_ok("ADVERSARIAL", valid_n == 1 and quar_n == 4 and all_corrupt_refused
		and String(menu.latest_valid_save.get("label", "")) == "Intact Chronicle"
		and launcher.active_scene_id == RealmLauncher.SCENE_MENU and launcher.active_world == null,
		"MainMenu quarantines all 4 corrupt .rlmsav variants cleanly without crashing while keeping valid Continue intact",
		"valid=%d quarantined=%d refused=%s" % [valid_n, quar_n, str(all_corrupt_refused)])

	# Rapid double-click on start_world (both via signal emit AND direct start_world_from_config) & return_to_menu!
	var started_n := [0]
	var returned_n := [0]
	launcher.world_started.connect(func(_sid: String, _w: Node, _cfg: Dictionary) -> void: started_n[0] += 1)
	launcher.returned_to_menu.connect(func(_prev: String) -> void: returned_n[0] += 1)

	var btn_valley: Button = menu.find_child("QuickValleyButton", true, false) as Button
	# Double-click QuickValleyButton in the exact same frame + direct duplicate start_world_from_config!
	btn_valley.pressed.emit()
	btn_valley.pressed.emit()
	var dup_res := launcher.start_world_from_config({"scene": "valley", "slot": 0})
	var host_children_after_dbl := launcher._world_host.get_child_count()
	await _frames(4)
	await _render_frames(2)
	_ok("ADVERSARIAL", started_n[0] == 1 and host_children_after_dbl == 1 and bool(dup_res.get("deduplicated", false)),
		"Rapid double-click on start_world does NOT double-spawn (1 world_started, 1 WorldHost child)",
		"started=%d children=%d dedup=%s" % [started_n[0], host_children_after_dbl, str(dup_res.get("deduplicated", false))])

	# Triple rapid return_to_menu() in the exact same frame!
	var r_a := launcher.return_to_menu()
	var r_b := launcher.return_to_menu()
	var r_c := launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)
	var orphans_after_dbl := _orphan_count()
	_ok("ADVERSARIAL", returned_n[0] == 1
		and bool(r_a.get("ok", false)) and not bool(r_a.get("already_in_menu", false))
		and bool(r_b.get("ok", false)) and bool(r_b.get("already_in_menu", false))
		and bool(r_c.get("ok", false)) and bool(r_c.get("already_in_menu", false))
		and launcher.active_world == null and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and orphans_after_dbl == 0,
		"Rapid triple return_to_menu() is idempotent (1 returned_to_menu signal, 0 crashes, 0 orphans)",
		"returned=%d orphans=%d" % [returned_n[0], orphans_after_dbl])

	_digest["adversarial"] = {
		"valid_saves": valid_n,
		"quarantined_saves": quar_n,
		"all_corrupt_refused": all_corrupt_refused,
		"double_start_count": started_n[0],
		"double_host_children": host_children_after_dbl,
		"triple_return_count": returned_n[0],
		"orphans_after_dbl": orphans_after_dbl,
	}

	launcher.queue_free()
	await _render_frames(4)
	await _frames(2)
	_ok("ADVERSARIAL", _orphan_count() == 0, "Adversarial edge-case launcher teardown leaves 0 orphan nodes", "orphans=%d" % _orphan_count())


# ==============================================================================
# 5. Static Hygiene Verification Across Owned Production & Audit Scripts
# ==============================================================================

static func _strip_comments_and_strings(src: String) -> String:
	var out := ""
	var n := src.length()
	var i := 0
	while i < n:
		var ch := src.substr(i, 1)
		if ch == "#":
			while i < n and src.substr(i, 1) != "\n":
				i += 1
			continue
		if ch == "\"" or ch == "'":
			var q := ch
			out += " "
			i += 1
			while i < n:
				var c2 := src.substr(i, 1)
				if c2 == "\n":
					out += "\n"
					i += 1
					break
				if c2 == "\\" and i + 1 < n:
					i += 2
					continue
				i += 1
				if c2 == q:
					break
			continue
		out += ch
		i += 1
	return out


func _test_5_static_hygiene() -> void:
	print("-- 5. Static Hygiene Scan (0 Raw Keys, 0 Singletons, 0 Raw RNG, 0 var_to_bytes) --")
	var re_raw := RegEx.new()
	re_raw.compile("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(randf|randi|randf_range|randi_range|randomize)\\s*\\(")
	var re_ser := RegEx.new()
	re_ser.compile("\\b(var_to_bytes|bytes_to_var|store_var|get_var)\\s*\\(")

	var files := [
		"res://scenes/launcher.gd",
		"res://scenes/menu/main_menu.gd",
		"res://tests/test_unified_playable_audit.gd",
	]
	var raw_hits := 0
	var rng_hits := 0
	var ser_hits := 0
	for res_p: String in files:
		var abs_p := ProjectSettings.globalize_path(res_p)
		var stripped := _strip_comments_and_strings(FileAccess.get_file_as_string(abs_p))
		for line: String in stripped.split("\n"):
			if re_raw.search(line) != null:
				raw_hits += 1
			if re_rng.search(line) != null:
				rng_hits += 1
			if re_ser.search(line) != null:
				ser_hits += 1

	_ok("HYGIENE", raw_hits == 0 and rng_hits == 0 and ser_hits == 0,
		"Owned scripts have 0 raw key checks, 0 raw RNG calls, and 0 var_to_bytes/store_var calls",
		"raw=%d rng=%d ser=%d" % [raw_hits, rng_hits, ser_hits])
	_digest["hygiene"] = {"raw": raw_hits, "rng": rng_hits, "ser": ser_hits}


# ==============================================================================
# Forward+ Vulkan 1600x900 2x2 Live Playable Contact Sheet (--capture)
# ==============================================================================

static func _image_luma_stats(img: Image) -> Dictionary:
	if img == null or img.is_empty():
		return {"mean": 0.0, "std": 0.0}
	var w := img.get_width()
	var h := img.get_height()
	var step_x := maxi(1, w / 64)
	var step_y := maxi(1, h / 36)
	var sum := 0.0
	var sum2 := 0.0
	var n := 0
	for y in range(0, h, step_y):
		for x in range(0, w, step_x):
			var c := img.get_pixel(x, y)
			var l := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			sum += l
			sum2 += l * l
			n += 1
	if n == 0:
		return {"mean": 0.0, "std": 0.0}
	var mean := sum / float(n)
	var var_v := maxf(0.0, sum2 / float(n) - mean * mean)
	return {"mean": mean, "std": sqrt(var_v)}


func _capture_live_window(settle_frames := 10) -> Image:
	for _i in settle_frames:
		await process_frame
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _run_forward_plus_capture() -> bool:
	print("==========================================================================")
	print("FORWARD+ VULKAN 1600x900 UNIFIED PLAYABLE 2x2 CONTACT SHEET CAPTURE")
	print("==========================================================================")
	if DisplayServer.get_name() == "headless":
		_ok("CAPTURE", false, "Forward+ visual capture requires windowed Vulkan (do not pass --headless)")
		return false

	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	root.size = Vector2i(CAP_W, CAP_H)
	await _render_frames(4)

	var tmp_saves := _make_temp_dir("cap_saves")
	var tmp_prefs := _make_temp_dir("cap_prefs")

	# Write a real Format-3 .rlmsav so MainMenu's Continue & Load Game (1) are visibly live!
	var wdir := tmp_saves.path_join("draidor_chronicle")
	DirAccess.make_dir_recursive_absolute(wdir)
	var env := SaveGame.build_envelope({
		"world_seed": 1, "tick": 518400 * 3 + 1440 * 42, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "audit-cap", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 3, "save_kind": SaveGame.SAVE_KIND_QUICK,
		"label": "Draidor (Old Empire)", "world_id": "draidor_chronicle",
	}, [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0])),
	])
	SaveGame.atomic_write(wdir.path_join("quick.rlmsav"), env["bytes"], false)

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(6)

	# --- Quad 1 (Top-Left): Live MainMenu via res://scenes/launcher.tscn ---
	var img_menu := await _capture_live_window(10)
	var st_menu := _image_luma_stats(img_menu)
	_ok("CAPTURE", float(st_menu["mean"]) > 0.04 and float(st_menu["std"]) > 0.04,
		"Quad 1 (MainMenu via launcher.tscn) rendered live non-blank frame",
		"%dx%d mean=%.3f std=%.3f" % [img_menu.get_width(), img_menu.get_height(), float(st_menu["mean"]), float(st_menu["std"])])

	# --- Quad 2 (Top-Right): Live The Living Valley (living_valley.tscn) + CalendarHud + NoticeToastBar ---
	launcher.menu_node.launch_world_scene("valley", {"seed": 1, "preset": "old_empire", "enable_autosave": false})
	await _frames(8)
	await _render_frames(6)
	var valley: LivingValley = launcher.active_world as LivingValley
	if valley != null:
		# Pump TerrainStreamer & settle visuals, trigger a real Chronicle notice toast, frame hamlet cleanly in 3rd-person!
		if valley.world != null:
			for _p in 14:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		if valley.player_ctrl != null:
			valley.player_ctrl.set_view(&"tp")
			var gc_w := valley.world.world_pos(Vector3(valley.world.anchors.green_centre))
			var to_gc := gc_w - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_gc.x, -to_gc.z)
			valley.player_ctrl.cam_pitch = -0.16
			valley.player_ctrl.tp_distance = 4.2
		if valley.hud_orchestrator != null and valley.hud_orchestrator.onboarding_overlay != null:
			valley.hud_orchestrator.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
		if valley.hud != null:
			valley.hud.refresh(valley.session, valley.world, valley.current_camera_label(), false)
		# Trigger a real Chronicle deed (`burn_granary` -> urgency "now" BuildingBurned) so NoticeToastBar
		# renders a live brass-bordered toast card cleanly underneath CalendarHud!
		valley.action_perform_deed("burn_granary")
		if valley.hud_orchestrator != null:
			valley.hud_orchestrator._layout_hud()
			if valley.hud_orchestrator.notice_toast_bar != null:
				valley.hud_orchestrator.notice_toast_bar.poll(int(valley.session.chronicle.call(&"get_tick")) * 1000)
	await _frames(6)
	var img_valley := await _capture_live_window(12)
	var st_valley := _image_luma_stats(img_valley)
	_ok("CAPTURE", float(st_valley["mean"]) > 0.04 and float(st_valley["std"]) > 0.04,
		"Quad 2 (The Living Valley + CalendarHud + NoticeToastBar) rendered live non-blank frame",
		"%dx%d mean=%.3f std=%.3f" % [img_valley.get_width(), img_valley.get_height(), float(st_valley["mean"]), float(st_valley["std"])])

	launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)

	# --- Quad 3 (Bottom-Left): Live Belorgard Hamlet (hamlet_demo.tscn) + CalendarHud + Villagers ---
	launcher.menu_node.launch_world_scene("hamlet", {
		"seed": 1,
		"preset": "old_empire",
		"build_visual_meshes": true,
	})
	await _frames(8)
	await _render_frames(6)
	var hamlet: HamletDemo = launcher.active_world as HamletDemo
	if hamlet != null:
		# Advance to Market Green (0.72) so villagers congregate across the green in view of the player!
		hamlet.set_day_time(0.72)
		if hamlet.player_ctrl != null:
			hamlet.player_ctrl.set_view(&"tp")
			hamlet.player_ctrl.tp_distance = 3.8
			hamlet.player_ctrl.cam_pitch = -0.14
		if hamlet.world_hud != null:
			hamlet.world_hud._layout_hud()
			if hamlet.world_hud.onboarding_overlay != null:
				hamlet.world_hud.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
	await _frames(18)
	var img_hamlet := await _capture_live_window(12)
	var st_hamlet := _image_luma_stats(img_hamlet)
	_ok("CAPTURE", float(st_hamlet["mean"]) > 0.04 and float(st_hamlet["std"]) > 0.04,
		"Quad 3 (Belorgard Hamlet + CalendarHud + Villagers) rendered live non-blank frame",
		"%dx%d mean=%.3f std=%.3f" % [img_hamlet.get_width(), img_hamlet.get_height(), float(st_hamlet["mean"]), float(st_hamlet["std"])])

	launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)

	# --- Quad 4 (Bottom-Right): Live The Sunken Flagon (inn_evening.tscn) + WorldHudOrchestrator + Marta ---
	launcher.menu_node.launch_world_scene("inn", {"slot": 0})
	await _frames(14)
	await _render_frames(8)
	var inn: Node = launcher.active_world
	if inn != null:
		var actor: RigActor = inn.call(&"local_actor") as RigActor
		var pc_obj: PlayerController = inn.get("pc") as PlayerController
		var bub: Variant = inn.get("bubble")
		var inn_hud: Variant = inn.get("hud")
		if inn_hud != null and inn_hud.get("_help") is Control:
			(inn_hud.get("_help") as Control).visible = false
		if actor != null and bub != null:
			var marta_id: int = int(bub.store.person_by_key(&"marta"))
			var marta_actor: RigActor = bub.npcs.get(marta_id) as RigActor
			if marta_actor != null and pc_obj != null:
				# Stand cleanly on the open common-room floor (matching capture.gd open floor) facing Marta behind the bar!
				var open_floor_pos: Vector3 = inn.call(&"vpos", Vector3(244.0, float(DungeonBuilder.FY) + 0.5, 452.0))
				actor.global_position = open_floor_pos
				actor.velocity = Vector3.ZERO
				actor.reset_physics_interpolation()
				bub.teleported(actor)
				var look_target := marta_actor.global_position + Vector3(0.0, 1.35, 0.0)
				var eye_pos := actor.global_position + Vector3(0.0, 1.55, 0.0)
				var to_m := look_target - eye_pos
				var look_yaw := atan2(-to_m.x, -to_m.z)
				actor.rotation.y = atan2(to_m.x, to_m.z)
				actor.face_yaw = actor.rotation.y
				pc_obj.set_view(&"fp")
				pc_obj.cam_yaw = look_yaw
				pc_obj.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
		var wh: WorldHudOrchestrator = inn.get("world_hud") as WorldHudOrchestrator
		if wh != null:
			wh._layout_hud()
			if wh.onboarding_overlay != null:
				wh.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
	await _frames(10)
	var img_inn := await _capture_live_window(12)
	var st_inn := _image_luma_stats(img_inn)
	_ok("CAPTURE", float(st_inn["mean"]) > 0.03 and float(st_inn["std"]) > 0.03,
		"Quad 4 (The Sunken Flagon + WorldHudOrchestrator + Marta) rendered live non-blank frame",
		"%dx%d mean=%.3f std=%.3f" % [img_inn.get_width(), img_inn.get_height(), float(st_inn["mean"]), float(st_inn["std"])])

	# Tear down launcher completely BEFORE compositing the crisp 1600x900 contact sheet
	launcher.return_to_menu()
	await _render_frames(4)
	launcher.queue_free()
	await _render_frames(5)
	await _frames(2)

	# --- Composite 1600x900 2x2 Contact Sheet with crisp UiSkin Neutral brass/walnut framing ---
	var comp_layer := CanvasLayer.new()
	comp_layer.layer = 100
	root.add_child(comp_layer)

	var bg := ColorRect.new()
	bg.color = Color.html("#120d09")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	comp_layer.add_child(bg)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 42)
	outer.add_theme_constant_override(&"margin_right", 42)
	outer.add_theme_constant_override(&"margin_top", 8)
	outer.add_theme_constant_override(&"margin_bottom", 8)
	comp_layer.add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 8)
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(root_vb)

	# Header bar
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 12)
	root_vb.add_child(hdr)

	var h_left := Label.new()
	h_left.text = "REALMGDX · UNIFIED PLAYABLE & VISUAL AUDIT (LIVE LAUNCHER -> ALL 3 PLAYABLE WORLDS)"
	h_left.theme = neutral_th
	h_left.theme_type_variation = &"SectionLabel"
	h_left.add_theme_font_size_override(&"font_size", 13)
	h_left.add_theme_color_override(&"font_color", Color.html("#d4b06a"))
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)

	var h_right := Label.new()
	h_right.text = "1600x900 Vulkan Forward+ · 0 Orphans · 0 Raw Keys"
	h_right.theme = neutral_th
	h_right.theme_type_variation = &"SubtitleLabel"
	h_right.add_theme_font_size_override(&"font_size", 14)
	h_right.add_theme_color_override(&"font_color", Color.html("#c4b69e"))
	hdr.add_child(h_right)

	# 2x2 Grid of live captures
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grid)

	var quads := [
		{
			"title": "1 · LIVE LAUNCHER (MAIN MENU)",
			"sub": "res://scenes/launcher.tscn · Continue + Direct World Entry",
			"img": img_menu,
		},
		{
			"title": "2 · THE LIVING VALLEY (DRAIDOR)",
			"sub": "living_valley.tscn · CalendarHud + NoticeToastBar + Market Slate",
			"img": img_valley,
		},
		{
			"title": "3 · BELORGARD HAMLET",
			"sub": "hamlet_demo.tscn · CalendarHud + Physical Villagers (Market Green)",
			"img": img_hamlet,
		},
		{
			"title": "4 · THE SUNKEN FLAGON (INN)",
			"sub": "inn_evening.tscn · WorldHudOrchestrator (CalendarHud) + Marta",
			"img": img_inn,
		},
	]
	for q: Dictionary in quads:
		grid.add_child(_build_quad_card(neutral_th, String(q["title"]), String(q["sub"]), q["img"] as Image))

	var final_img := await _capture_live_window(6)
	var out_abs := ProjectSettings.globalize_path(AUDIT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	var saved_ok := save_err == OK and final_img.get_width() == CAP_W and final_img.get_height() == CAP_H
	_ok("CAPTURE", saved_ok, "Saved 1600x900 unified_game_audit.png contact sheet",
		"%s (%dx%d)" % [out_abs, final_img.get_width(), final_img.get_height()])
	if saved_ok:
		print("SAVED %s %dx%d" % [out_abs, final_img.get_width(), final_img.get_height()])

	comp_layer.queue_free()
	await _render_frames(3)
	return saved_ok


static func _build_quad_card(neutral_th: Theme, title_txt: String, sub_txt: String, raw_img: Image) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#1a140f")
	sb.border_color = Color.html("#8b7245")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(4)
	card.add_theme_stylebox_override(&"panel", sb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	vb.add_child(bar)

	var tl := Label.new()
	tl.text = title_txt
	tl.theme = neutral_th
	tl.theme_type_variation = &"SectionLabel"
	tl.add_theme_font_size_override(&"font_size", 11)
	tl.add_theme_color_override(&"font_color", Color.html("#e3c17c"))
	bar.add_child(tl)

	var sl := Label.new()
	sl.text = sub_txt
	sl.theme = neutral_th
	sl.theme_type_variation = &"SubtitleLabel"
	sl.add_theme_font_size_override(&"font_size", 12)
	sl.add_theme_color_override(&"font_color", Color.html("#bfb199"))
	sl.clip_text = true
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(sl)

	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(raw_img)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tr)

	return card
