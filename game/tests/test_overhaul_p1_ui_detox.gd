extends SceneTree
## Phase 1 Verification Suite — Ruthless UI, Main Menu & Diegetic HUD Detox.
##
## Headless ONLY (`--headless`). Verifies:
##   1. MainMenu: <= 5 visible primary buttons on NavPanel, Continue hidden without saves & shown
##      with clean subtitle when a save exists, zero dev diagnostics on boot, Realm Tools drawer
##      toggles cleanly, 2-step New Journey + Advanced World Rules drawer, and 4-tab human-readable
##      Settings with zero raw dot-keys.
##   2. ValleyHUD: zero permanent Price Board / StatusCard / HotkeyStrip, top-center Compass Ribbon,
##      bottom-left auto-fading Vitals bars (0.25 calm -> 1.0 active), bottom-center contextual
##      prompt, and upper-center transient 3.5s Location/Time-of-Day banner.
##   3. WorldHudOrchestrator, RealmTravelSignpost & ValleyPauseMenu: zero permanent Atlas/Season/
##      Calendar/Waypost/PerfTelemetry clutter on ambient boot (even with legacy ctx flags), clean
##      calm PauseMenu, zero dev jargon.
##   4. ValleyPillarHub, ValleyActivityStations, ValleyRoadEncounters & ValleyWildernessSites:
##      zero always-on visible Label3D billboards at spawn distance, proximity gating <= 3.0m,
##      and zero dev/simulator jargon in interaction overlays.
##   5. Deterministic SHA-256 digest + 0 orphan nodes leaked on teardown.

const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const ValleyHudT := preload("res://scenes/valley/valley_hud.gd")
const ValleyPauseMenuT := preload("res://scenes/valley/valley_pause_menu.gd")
const WorldHudOrchT := preload("res://ui/world_hud_orchestrator.gd")
const TravelSignpostT := preload("res://ui/realm_travel_signpost.gd")
const ValleyWorldT := preload("res://scenes/valley/valley_world.gd")
const ValleyPillarHubT := preload("res://scenes/valley/valley_pillar_hub.gd")
const ValleyActivityT := preload("res://scenes/valley/valley_activity_stations.gd")
const ValleyRoadT := preload("res://scenes/valley/valley_road_encounters.gd")
const ValleyWildT := preload("res://scenes/valley/valley_wilderness_sites.gd")

const FORBIDDEN_BOOT_TOKENS: Array[String] = [
	"275 Schema Rules",
	"275 schema rules",
	"PSEUDO",
	"Scene Jump",
	"Slot 0",
	"SLOT 0",
	"79 ACTIONS",
	"35 PREFS",
	"6 Presets",
	"The Old Empire ·",
	"0 Orphans",
]

const FORBIDDEN_SIM_TOKENS: Array[String] = [
	"CaravanRouteSim",
	"ItemLedger",
	"RumourContractEngine",
	"CombatFeelDirector",
	"CampcraftHearthSim",
	"LockpickTrapStealthSim",
	"HorsemanshipStablesSim",
	"CompanionRetinueSim",
	"WildlifeEcologySim",
	"HerbalismSim",
	"AstronomyOmensSim",
	"WeatherClimateSim",
	"MiningFoundrySim",
	"AdaptiveMusicDirector",
	"FestivalTourneySim",
	"MercenaryCompanySim",
	"Deterministic $i64",
	"$i64",
	"SFX:",
	"SoundBank",
	"NoticeFeed",
	"CaptionStrip",
	"PlayerSlots",
	"Slot 0",
	"SLOT 0",
	"G-33",
	"Lotka-Volterra",
	"LIVE SIMULATOR TELEMETRY",
	"MUTATION CONFIRMED",
	"146-SFX",
]

const RAW_DOT_KEY_PREFIXES: Array[String] = [
	"input.",
	"video.",
	"camera.",
	"audio.",
	"display.",
	"ui.",
	"gameplay.",
	"accessibility.",
	"controls.",
	"graphics.",
]

var _passed: int = 0
var _failed: int = 0
var _digest_records: Array[Dictionary] = []


func _ok(tag: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		push_error("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])
	_digest_records.append({"tag": tag, "ok": cond, "msg": msg})


static func _collect_visible_texts(node: Node, out: Array[String]) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is Label:
		var t := (node as Label).text.strip_edges()
		if t != "":
			out.append(t)
	elif node is Button:
		var t := (node as Button).text.strip_edges()
		if t != "":
			out.append(t)
	elif node is RichTextLabel:
		var t := (node as RichTextLabel).text.strip_edges()
		if t != "":
			out.append(t)
	for ch: Node in node.get_children():
		_collect_visible_texts(ch, out)


static func _find_forbidden_in_texts(texts: Array[String], tokens: Array[String]) -> Array[String]:
	var hits: Array[String] = []
	for s: String in texts:
		for tok: String in tokens:
			if s.find(tok) >= 0:
				hits.append("'%s' in '%s'" % [tok, s.substr(0, 96)])
	return hits


static func _find_raw_dot_keys(texts: Array[String]) -> Array[String]:
	var hits: Array[String] = []
	for s: String in texts:
		var low := s.to_lower()
		for pfx: String in RAW_DOT_KEY_PREFIXES:
			var idx := low.find(pfx)
			if idx >= 0:
				# Confirm alphanumeric token after dot (avoid matching prose like "audio.")
				var after_idx := idx + pfx.length()
				if after_idx < low.length():
					var ch := low.unicode_at(after_idx)
					if (ch >= 97 and ch <= 122) or ch == 95:
						hits.append("'%s' in '%s'" % [pfx, s.substr(0, 80)])
	return hits


static func _is_subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _is_subtree_upright(ch):
			return false
	return true


static func _count_visible_label3d(node: Node) -> int:
	if node == null or not is_instance_valid(node):
		return 0
	var cnt := 0
	if node is Label3D and (node as Label3D).visible:
		cnt += 1
	for ch: Node in node.get_children():
		cnt += _count_visible_label3d(ch)
	return cnt


static func _rm_dir_recursive(path: String) -> void:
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
				_rm_dir_recursive(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("\n=== Phase 1 Overhaul Verification: Ruthless UI, Main Menu & Diegetic HUD Detox ===")

	await process_frame
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	await _test_main_menu_detox()
	await _test_valley_hud_and_orchestrator_detox()
	await _test_signpost_and_pause_detox()
	await _test_valley_3d_billboards_and_modals_detox()

	await process_frame
	await process_frame
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - baseline_orphans
	_ok("ORPHANS", orphan_delta == 0,
		"0 orphan nodes leaked across full Phase 1 verification (baseline=%d, after=%d, delta=%d)" % [
			baseline_orphans, after_orphans, orphan_delta
		])

	var digest := RealmRng.hash_variant(_digest_records)
	print("\n=== Phase 1 Summary: %d PASSED, %d FAILED | Digest: %s ===" % [_passed, _failed, digest])
	# A script that fails to compile aborts its section without a FAIL: missing checks are a failure.
	if _passed + _failed < 20:
		printerr("[FAIL] only %d of 20 checks ran" % (_passed + _failed))
		_failed += 1
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. Calm Atmospheric Main Menu & 4-Tab Human-Readable Settings
# ==============================================================================

func _test_main_menu_detox() -> void:
	print("\n-- 1. MainMenu Title Detox, Realm Tools Drawer, 2-Step Flow & 4-Tab Settings --")
	var tmp_root := OS.get_user_data_dir().path_join("p1_ui_detox_test_tmp")
	_rm_dir_recursive(tmp_root)
	DirAccess.make_dir_recursive_absolute(tmp_root)
	var saves_dir := tmp_root.path_join("saves")
	var prefs_dir := tmp_root.path_join("prefs")
	DirAccess.make_dir_recursive_absolute(saves_dir)
	DirAccess.make_dir_recursive_absolute(prefs_dir)

	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = saves_dir
	menu.prefs_dir = prefs_dir
	menu.enable_backdrop = true
	root.add_child(menu)
	await process_frame

	# 1A. Primary buttons on NavPanel <= 5, Continue hidden with 0 saves, zero WorldPreviewCard
	var nav_panel := menu.find_child("NavPanel", true, false) as Control
	var primary_vis: Array[Button] = []
	if nav_panel != null:
		for ch: Node in nav_panel.find_children("*", "Button", true, false):
			var b := ch as Button
			if b.visible:
				primary_vis.append(b)
	var cont_btn := menu.find_child("ContinueButton", true, false) as Button
	var promo_card := menu.find_child("WorldPreviewCard", true, false) as Control
	_ok("MENU", nav_panel != null and primary_vis.size() == 4 and primary_vis.size() <= 5 and cont_btn != null and not cont_btn.visible and promo_card == null,
		"MainMenu boots with 4 visible primary buttons (<=5), Continue hidden without save, and WorldPreviewCard removed")

	# 1B. Zero dev diagnostics or direct jump clutter visible on title boot
	var boot_texts: Array[String] = []
	_collect_visible_texts(menu, boot_texts)
	var boot_bad := _find_forbidden_in_texts(boot_texts, FORBIDDEN_BOOT_TOKENS)
	var quick_valley_btn := menu.find_child("QuickValleyButton", true, false) as Button
	var codex_btn := menu.find_child("CodexButton", true, false) as Button
	var coop_btn := menu.find_child("CoopButton", true, false) as Button
	var realm_tools_closed := (not menu.is_realm_tools_open())
	var tools_modal := menu.find_child("RealmToolsModal", true, false) as Control
	var hidden_clutter_ok := (tools_modal != null and not tools_modal.visible
		and quick_valley_btn != null and not quick_valley_btn.is_visible_in_tree()
		and codex_btn != null and not codex_btn.is_visible_in_tree()
		and coop_btn != null and not coop_btn.is_visible_in_tree())
	_ok("MENU", boot_bad.is_empty() and realm_tools_closed and hidden_clutter_ok and _is_subtree_upright(menu),
		"Zero dev diagnostics or direct scene-jump/Codex/Co-op/PSEUDO buttons visible on boot (hits=%s)" % str(boot_bad))

	# 1C. Realm Tools drawer toggles cleanly open & closed
	menu.toggle_realm_tools()
	await process_frame
	var open_ok := menu.is_realm_tools_open() and quick_valley_btn != null and quick_valley_btn.is_visible_in_tree()
	menu.toggle_realm_tools()
	await process_frame
	var closed_again := (not menu.is_realm_tools_open()) and quick_valley_btn != null and (not quick_valley_btn.is_visible_in_tree())
	_ok("MENU", open_ok and closed_again,
		"Realm Tools drawer toggles open & closed cleanly, housing direct realms, Codex, Co-op & L10n")

	# 1D. Continue appears with clean subtitle when a valid save exists (still <= 5 primary buttons)
	var wdir := saves_dir.path_join("world-detox")
	DirAccess.make_dir_recursive_absolute(wdir)
	var sav_path := wdir.path_join("manual.rlmsav")
	var env := SaveGame.build_envelope({
		"world_seed": 42, "tick": 1440 * 2, "theme_id": "fantasy", "registry_hash": 0,
		"game_build": "test", "schema_version": 2, "knob_table": "", "journal_cursor": 0,
		"player_slot_count": 1, "save_serial": 1, "save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "Belorgard", "world_id": "world-detox",
	}, [
		SaveGame.make_chunk("KNOB", "{}".to_utf8_buffer()),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload([0])),
	])
	SaveGame.atomic_write(sav_path, env["bytes"], false)
	menu.refresh_save_discovery()
	await process_frame
	var primary_with_save := 0
	for ch: Node in nav_panel.find_children("*", "Button", true, false):
		if (ch as Button).visible:
			primary_with_save += 1
	var cont_sub := menu.find_child("ContinueSubLabel", true, false) as Label
	var sub_txt := cont_sub.text if cont_sub != null else ""
	_ok("MENU", cont_btn.visible and primary_with_save == 5 and sub_txt.find("Slot") < 0 and sub_txt.length() > 0,
		"Continue appears cleanly when a save exists (5 primary buttons, subtitle='%s')" % sub_txt)

	# 1E. Streamlined 2-step New Journey flow + optional Advanced World Rules drawer
	menu.start_new_game_flow()
	await process_frame
	var adv_drawer := menu.find_child("AdvancedWorldRulesDrawer", true, false) as Control
	var adv_hidden_init := adv_drawer != null and not adv_drawer.visible
	menu.set_advanced_world_rules_open(true)
	await process_frame
	var adv_open := adv_drawer != null and adv_drawer.visible
	menu.set_advanced_world_rules_open(false)
	await process_frame
	_ok("MENU", adv_hidden_init and adv_open and not adv_drawer.visible,
		"New Journey opens cleanly with Advanced World Rules tucked in collapsible drawer")

	# 1F. Human-Readable Settings with ZERO raw dot-keys & Graphics Quality controls.
	# UI overhaul: the title mounts the shared settings window (res://ui/settings_window.gd) instead of its own
	# form, so the tabs are that window's tab row (display, audio, controls, accessibility, gameplay).
	menu.show_screen(MainMenu.SCREEN_SETTINGS)
	await process_frame
	var settings_win := menu.settings_window()
	var tabs_container := (settings_win.find_child("TabRow", true, false) as Control) if settings_win != null else null
	var tab_btns: Array[Button] = []
	if tabs_container != null:
		for ch: Node in tabs_container.get_children():
			if ch is Button and (ch as Button).visible:
				tab_btns.append(ch as Button)
	var tab_labels: Array[String] = []
	for tb: Button in tab_btns:
		tab_labels.append(tb.text)

	var dot_key_hits: Array[String] = []
	for tid: String in ["graphics", "audio", "controls", "gameplay"]:
		menu.select_settings_tab(tid)
		await process_frame
		var s_texts: Array[String] = []
		_collect_visible_texts(menu, s_texts)
		for hit: String in _find_raw_dot_keys(s_texts):
			dot_key_hits.append("[%s] %s" % [tid, hit])

	# Verify Graphics Quality preset selector & performance widgets exist & work cleanly
	menu.select_settings_tab("graphics")
	await process_frame
	var gfx_ok := (
		menu.graphics_widget_registry.has("quality")
		and menu.graphics_widget_registry.has("shadow_quality")
		and menu.graphics_widget_registry.has("foliage_density")
		and menu.graphics_widget_registry.has("fps_cap")
	)
	var want_tabs := menu.settings_tab_ids().size()
	var pref_count: int = ClientPrefsStore.new(true).pref_count()
	var bound_count := menu.settings_widget_registry.size()
	_ok("SETTINGS", want_tabs >= 4 and tab_btns.size() == want_tabs and dot_key_hits.is_empty() and gfx_ok and bound_count == pref_count and bound_count >= 40,
		"Shared settings window shows its clean tabs (%s), Graphics Quality choices, %d/%d prefs bound, and ZERO raw dot-keys (hits=%s)" % [
			", ".join(tab_labels), bound_count, pref_count, str(dot_key_hits)
		])

	menu.show_screen(MainMenu.SCREEN_TITLE)
	root.remove_child(menu)
	menu.free()
	_rm_dir_recursive(tmp_root)
	await process_frame


# ==============================================================================
# 2. Minimal Diegetic ValleyHUD & De-Cluttered WorldHudOrchestrator
# ==============================================================================

func _test_valley_hud_and_orchestrator_detox() -> void:
	print("\n-- 2. Minimal Diegetic ValleyHUD & De-Cluttered WorldHudOrchestrator --")
	var hud: ValleyHUD = ValleyHudT.new()
	root.add_child(hud)
	await process_frame

	# 2A. Zero permanent Price Board, Status Card, or Hotkey Strip
	var no_price_board := (not hud.has_permanent_price_board()) \
		and hud.find_child("MarketPriceBoardCard", true, false) == null \
		and hud.find_child("ValleyStatusCard", true, false) == null \
		and hud.find_child("HotkeyStrip", true, false) == null
	var compass_vis := hud._compass_ribbon != null and hud._compass_ribbon.visible
	var vitals_vis := hud._vitals_box != null and hud._vitals_box.visible
	_ok("HUD", no_price_board and compass_vis and vitals_vis and _is_subtree_upright(hud),
		"ValleyHUD boots with Compass Ribbon + Vitals Cluster and ZERO permanent Price Board / StatusCard / HotkeyStrip")

	# 2B. Contextual prompt starts hidden, shows on demand, clears cleanly
	var prompt_init_hidden := not hud.is_prompt_visible()
	hud.show_prompt("[E] Talk to Marta")
	var prompt_shown := hud.is_prompt_visible() and hud.prompt_text() == "[E] Talk to Marta"
	hud.clear_prompt()
	var prompt_cleared := not hud.is_prompt_visible()
	_ok("HUD", prompt_init_hidden and prompt_shown and prompt_cleared,
		"Contextual [E] prompt starts hidden, displays on proximity, and hides cleanly")

	# 2C. Vitals rest a shade paler when full & calm, brighten to 1.0 in combat / sprint / low-stat, and fade back.
	# At rest at most 0.80 (it was 0.40; the lead's decision after the playtest of 12-23): the bars were lost against bright ground.
	hud.set_vitals(1.0, 1.0, 1.0, "Iron Sword", false, false)
	hud.tick_hud_effects(1.5)
	var calm_alpha := hud.vitals_opacity()
	hud.set_vitals(0.62, 0.45, 0.90, "Iron Sword", true, false)
	hud.tick_hud_effects(0.6)
	var active_alpha := hud.vitals_opacity()
	hud.set_vitals(1.0, 1.0, 1.0, "Iron Sword", false, false)
	hud.tick_hud_effects(1.5)
	var faded_back_alpha := hud.vitals_opacity()
	_ok("HUD", calm_alpha <= 0.80 and active_alpha >= 0.95 and faded_back_alpha <= 0.80,
		"Vitals auto-fade cleanly (calm=%.2f -> combat=%.2f -> calm=%.2f)" % [calm_alpha, active_alpha, faded_back_alpha])

	# 2D. Transient Location/Time-of-Day banner displays on arrival and fades completely away after 3.5s
	hud.show_location_banner("Belorgard · Golden Afternoon")
	hud.tick_hud_effects(0.4)
	var banner_shown := hud.is_location_banner_visible()
	hud.tick_hud_effects(4.2)
	var banner_faded := not hud.is_location_banner_visible()
	_ok("HUD", banner_shown and banner_faded,
		"Transient Location/Time-of-Day banner fades in on arrival and disappears cleanly after 3.5s")

	# 2E. Compass heading & ambient HUD string audit
	hud.set_compass_heading(PI * 0.5)
	var hud_texts: Array[String] = []
	_collect_visible_texts(hud, hud_texts)
	var hud_bad := _find_forbidden_in_texts(hud_texts, FORBIDDEN_SIM_TOKENS)
	_ok("HUD", hud_bad.is_empty(),
		"ValleyHUD ambient text has ZERO dev/simulator jargon (hits=%s)" % str(hud_bad))

	root.remove_child(hud)
	hud.free()

	# 2F. WorldHudOrchestrator ignores legacy ambient clutter flags & keeps banners/perf hidden
	var orch: WorldHudOrchestrator = WorldHudOrchT.new()
	root.add_child(orch)
	await process_frame
	orch.bind_world({
		"player_slot": 0,
		"place_name": "Belorgard",
		"route_open_map_to_atlas": true,
		"show_atlas_pill": true,
		"show_season_calendar_hud": true,
		"manage_mouse_mode": false,
	})
	await process_frame

	var atlas_hidden := (not orch.show_atlas_pill) and (not orch.atlas_status_pill.visible)
	var season_hidden := (not orch.show_season_calendar_hud) and (not orch.calendar_season_hud.visible)
	var cal_hidden := (not orch.show_ambient_calendar_hud) and (not orch.calendar_hud.visible)
	var perf_hidden := orch.perf_telemetry_hud != null and (not orch.perf_telemetry_hud.is_hud_visible())
	# Verify on-demand Almanac toggle reveals and then cleanly re-hides calendar_season_hud
	orch.toggle_season_almanac(true)
	var almanac_opens := orch.calendar_season_hud.almanac_expanded and orch.calendar_season_hud.visible
	orch.toggle_season_almanac(false)
	var almanac_hides := (not orch.calendar_season_hud.almanac_expanded) and (not orch.calendar_season_hud.visible)

	_ok("ORCH", atlas_hidden and season_hidden and cal_hidden and perf_hidden and almanac_opens and almanac_hides,
		"WorldHudOrchestrator hides Atlas pill, Season banner, Calendar card & PerfTelemetry on ambient boot; Almanac toggles on demand")

	orch.prepare_for_teardown()
	root.remove_child(orch)
	orch.free()
	await process_frame


# ==============================================================================
# 3. RealmTravelSignpost & Calm ValleyPauseMenu Detox
# ==============================================================================

func _test_signpost_and_pause_detox() -> void:
	print("\n-- 3. RealmTravelSignpost Pill Detox & Calm ValleyPauseMenu --")
	var sp: RealmTravelSignpost = TravelSignpostT.new()
	root.add_child(sp)
	await process_frame

	var pill_panel := sp.find_child("SignpostPillPanel", true, false) as Control
	var pill_hidden_ambient := (not sp.show_travel_pill) and pill_panel != null and (not pill_panel.visible)
	sp.open_overlay(0)
	sp.record_journey(0, "valley", "hamlet", "fantasy")
	await process_frame
	var sp_texts: Array[String] = []
	_collect_visible_texts(sp, sp_texts)
	var sp_forbidden: Array[String] = FORBIDDEN_SIM_TOKENS.duplicate()
	sp_forbidden.append_array(["4 PLAYABLE REALMS", "HOPS", "0x", "THEME:", "Living Chronicle residents"])
	var sp_bad := _find_forbidden_in_texts(sp_texts, sp_forbidden)
	sp.close_overlay(false)
	var still_hidden_after_close := pill_panel != null and (not pill_panel.visible)
	_ok("WAYPOST", pill_hidden_ambient and still_hidden_after_close and sp_bad.is_empty() and sp.is_subtree_upright(),
		"RealmTravelSignpost hides floating WAYPOST pill during ambient play and scrubs dev jargon (hits=%s)" % str(sp_bad))

	sp.prepare_for_teardown()
	root.remove_child(sp)
	sp.free()

	# Calm ValleyPauseMenu check
	var pm: ValleyPauseMenu = ValleyPauseMenuT.new()
	root.add_child(pm)
	pm.visible = true
	await process_frame
	var pm_texts: Array[String] = []
	_collect_visible_texts(pm, pm_texts)
	var pm_forbidden: Array[String] = FORBIDDEN_SIM_TOKENS.duplicate()
	pm_forbidden.append_array(["10-Screen", ".rlmsav", "850+ Entries", "Worldline", "G-48"])
	var pm_bad := _find_forbidden_in_texts(pm_texts, pm_forbidden)
	var has_clean_buttons := (
		pm.find_child("ResumeButton", true, false) != null
		and pm.find_child("JournalMapButton", true, false) != null
		and pm.find_child("SettingsMenuButton", true, false) != null
		and pm.find_child("QuickSaveMenuButton", true, false) != null
		and pm.find_child("MainMenuButton", true, false) != null
	)
	_ok("PAUSE", has_clean_buttons and pm_bad.is_empty() and pm.fits_viewport(Vector2(1280, 720)) and _is_subtree_upright(pm),
		"ValleyPauseMenu presents calm 5-action menu fitting 720p with zero dev jargon (hits=%s)" % str(pm_bad))

	root.remove_child(pm)
	pm.free()
	await process_frame


# ==============================================================================
# 4. Zero Floating 3D Billboard Spam & Scrubbed Interaction Overlays
# ==============================================================================

func _test_valley_3d_billboards_and_modals_detox() -> void:
	print("\n-- 4. Zero 3D Billboard Spam & Scrubbed World Interaction Overlays --")
	var world: ValleyWorld = ValleyWorldT.new()
	world.ground.resize(ValleyWorld.NX * ValleyWorld.NZ)
	world.ground.fill(ValleyWorld.GROUND_Y)
	root.add_child(world)

	var pillars: ValleyPillarHub = ValleyPillarHubT.new()
	var stations: ValleyActivityStations = ValleyActivityT.new(4242)
	var roads: ValleyRoadEncounters = ValleyRoadT.new(4242)
	var wilds: ValleyWildernessSites = ValleyWildT.new(4242)
	root.add_child(pillars)
	root.add_child(stations)
	root.add_child(roads)
	root.add_child(wilds)

	pillars.build_waystones(world, true)
	stations.build_stations(world, true)
	roads.build_encounters(world, true)
	wilds.build_sites(world, true)
	await process_frame

	# 4A. ZERO always-on visible Label3D billboards at spawn across all 4 systems!
	var vis_billboards := (
		_count_visible_label3d(pillars)
		+ _count_visible_label3d(stations)
		+ _count_visible_label3d(roads)
		+ _count_visible_label3d(wilds)
	)
	_ok("3D_UI", vis_billboards == 0,
		"ZERO always-on visible Label3D billboards across Waystones, Activity Stations, Road Encounters & Wilderness Sites (count=%d)" % vis_billboards)

	# 4B. Verify proximity gating (<= 3.0m & faced) on synthetic Label3D billboards
	var probe_ws := pillars.find_child("Waystone_grand_guild_post", true, false) as Node3D
	var prox_ok := false
	if probe_ws != null:
		var test_lbl := Label3D.new()
		test_lbl.name = "ProximityBillboard"
		test_lbl.visible = false
		probe_ws.add_child(test_lbl)
		var ws_pos := probe_ws.position
		# Far away (> 3.0m) -> hidden
		pillars.update_proximity_labels(ws_pos + Vector3(0.0, 0.0, 6.0), Vector3(0.0, 0.0, -1.0), 3.0)
		var far_hidden := not test_lbl.visible
		# Close (<= 3.0m) but facing away -> hidden
		pillars.update_proximity_labels(ws_pos + Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, 1.0), 3.0)
		var back_hidden := not test_lbl.visible
		# Close (<= 3.0m) and facing -> visible
		pillars.update_proximity_labels(ws_pos + Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, -1.0), 3.0)
		var near_facing_vis := test_lbl.visible
		prox_ok = far_hidden and back_hidden and near_facing_vis
	_ok("3D_UI", prox_ok,
		"Proximity 3D labels stay hidden > 3.0m or when facing away, revealing only within <= 3.0m when faced")

	# 4C. Audit all Activity Station, Road Encounter & Wilderness Site overlays for ZERO dev jargon
	var station_bad: Array[String] = []
	for sid_k: String in ValleyActivityStations.STATION_ORDER:
		stations.open_station(sid_k, 0)
		await process_frame
		var acts: Array = stations.get_station(sid_k).get("actions", []) as Array
		if not acts.is_empty():
			stations.perform_station_action(sid_k, String((acts[0] as Dictionary)["id"]), 0)
			await process_frame
		var tx: Array[String] = []
		_collect_visible_texts(stations._modal_layer, tx)
		for h: String in _find_forbidden_in_texts(tx, FORBIDDEN_SIM_TOKENS):
			station_bad.append("[%s] %s" % [sid_k, h])
	stations.close_station(false)
	_ok("MODAL_JARGON", station_bad.is_empty(),
		"All 6 ValleyActivityStations modals contain ZERO dev/simulator jargon (hits=%s)" % str(station_bad))

	var road_bad: Array[String] = []
	for eid_k: String in ValleyRoadEncounters.ENCOUNTER_ORDER:
		roads.open_encounter(eid_k, 0)
		await process_frame
		var acts: Array = roads.get_encounter(eid_k).get("actions", []) as Array
		if not acts.is_empty():
			roads.perform_encounter_action(eid_k, String((acts[0] as Dictionary)["id"]), 0)
			await process_frame
		var tx: Array[String] = []
		_collect_visible_texts(roads._modal_layer, tx)
		for h: String in _find_forbidden_in_texts(tx, FORBIDDEN_SIM_TOKENS):
			road_bad.append("[%s] %s" % [eid_k, h])
	roads.close_encounter(false)
	_ok("MODAL_JARGON", road_bad.is_empty(),
		"All 3 ValleyRoadEncounters modals contain ZERO dev/simulator jargon (hits=%s)" % str(road_bad))

	var wild_bad: Array[String] = []
	for wid_k: String in ValleyWildernessSites.SITE_ORDER:
		wilds.open_site(wid_k, 0)
		await process_frame
		var acts: Array = wilds.get_site(wid_k).get("actions", []) as Array
		if not acts.is_empty():
			wilds.perform_site_action(wid_k, String((acts[0] as Dictionary)["id"]), 0)
			await process_frame
		var tx: Array[String] = []
		_collect_visible_texts(wilds._modal_layer, tx)
		for h: String in _find_forbidden_in_texts(tx, FORBIDDEN_SIM_TOKENS):
			wild_bad.append("[%s] %s" % [wid_k, h])
	wilds.close_site(false)
	_ok("MODAL_JARGON", wild_bad.is_empty(),
		"All 4 ValleyWildernessSites modals contain ZERO dev/simulator jargon (hits=%s)" % str(wild_bad))

	# Clean 0-orphan teardown
	pillars.teardown()
	stations.clear_stations()
	roads.prepare_for_teardown()
	wilds.prepare_for_teardown()
	root.remove_child(pillars)
	root.remove_child(stations)
	root.remove_child(roads)
	root.remove_child(wilds)
	root.remove_child(world)
	pillars.free()
	stations.free()
	roads.free()
	wilds.free()
	world.free()
	await process_frame
