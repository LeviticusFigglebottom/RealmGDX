extends SceneTree
## Wave 8D Live Perf Telemetry HUD, L10n Runtime Bridge & Release Guide Suite (32 Gates).
##
## Verifies end-to-end inside a deterministic headless Godot session:
##   1. WorldHudOrchestrator mounts PerfTelemetryHud (hidden by default) & L10nRuntimeBridge (`en` default),
##      routes canonical InputMap `debug_render_overlay` cleanly (0 double-toggle), handles DevConsole
##      `perf on/off/toggle/status` & `l10n status/en/pseudo/toggle`, suppresses cleanly during PhotoMode
##      & blocking modals, isolates 2 co-op slots, and tears down with 0 leaked orphan nodes.
##   2. MainMenu mounts upright `LocaleToggleButton` (`EN` <-> `PSEUDO +35%`) backed by L10nRuntimeBridge,
##      live-translates menu titles & buttons with 0 clipping/overflow/rotation violations at BOTH
##      1280x720 and 1920x1080, restores `en`, and tears down with 0 orphan nodes.
##   3. Live LivingValley booted via RealmLauncher integrates PerfTelemetryHud (tucked cleanly under
##      CalendarHud with 0 overlap), DevConsole `perf`/`l10n`, PhotoMode/Pause suppression, and 0-orphan
##      return_to_menu() teardown.
##   4. `tools/release_pkg/HOW_TO_PLAY.txt` covers all 4 realms' Wave 5-8 interactive features + controls,
##      static hygiene scan reports 0 violations, and outputs bit-identical `WAVE8_HUD_WIRING_DIGEST`.
##
## Run TWICE headless and assert identical WAVE8_HUD_WIRING_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd

const LauncherScript := preload("res://scenes/launcher.gd")
const MainMenuScene := preload("res://scenes/menu/main_menu.tscn")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _digest: Dictionary = {}
var _temp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, label, ("" if detail == "" else " — " + detail)])
	else:
		_failed += 1
		var msg := "[%s] %s%s" % [gid, label, ("" if detail == "" else " — " + detail)]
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


func _make_temp_dir(tag: String) -> String:
	var base := ProjectSettings.globalize_path("user://wave8d_hud_wiring_tmp")
	var p := base.path_join(tag)
	if DirAccess.dir_exists_absolute(p):
		_rm_tree(p)
	DirAccess.make_dir_recursive_absolute(p)
	if not (base in _temp_dirs):
		_temp_dirs.append(base)
	return p


static func _rm_tree(path: String) -> void:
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
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


static func _subtree_upright(node: Node) -> bool:
	if node == null:
		return false
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


static func _make_action_event(action_name: StringName, pressed: bool = true) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	return ev


func _run() -> void:
	print("=== WAVE 8D LIVE PERF TELEMETRY HUD, L10N BRIDGE & RELEASE GUIDE SUITE (32 GATES) ===")
	AudioServer.set_bus_mute(0, true)
	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	# Ensure canonical InputMap actions are loaded cleanly from data/input/actions.json
	var ib := InputBinder.new(true)
	ib.register_defaults_to_input_map()

	await _section_1_orchestrator_unit_and_2p(base_orphans)
	await _section_2_main_menu_locale_switcher(base_orphans)
	await _section_3_live_living_valley_integration(base_orphans, base_amb_fx)
	await _section_4_guide_hygiene_and_digest(base_orphans)

	_cleanup_temp_dirs()
	await _render_frames(2)

	print("=== Wave 8D Suite Summary: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# SECTION 1: WorldHudOrchestrator PerfTelemetryHud, L10nBridge & 2P Isolation
# ==============================================================================

func _section_1_orchestrator_unit_and_2p(base_orphans: int) -> void:
	print("\n== 1. WorldHudOrchestrator PerfTelemetryHud, L10nRuntimeBridge & 2P Isolation (W8D-01..W8D-11)")

	var orig_sz := root.size
	root.size = Vector2i(1920, 1080)
	await _render_frames(2)

	var orch0 := WorldHudOrchestrator.new()
	orch0.name = "TestOrchestratorSlot0"
	orch0.player_slot = 0
	orch0.manage_mouse_mode = false
	root.add_child(orch0)
	await _render_frames(2)

	# W8D-01: Mounted, Perf hidden by default, L10n default `en`
	var p0 := orch0.perf_telemetry_hud
	var l0 := orch0.l10n_bridge
	_gate(
		"W8D-01",
		p0 != null and is_instance_valid(p0) and l0 != null
		and not p0.visible and not orch0.is_perf_telemetry_visible()
		and not orch0.is_perf_telemetry_enabled()
		and orch0.get_active_locale() == "en",
		"WorldHudOrchestrator mounts PerfTelemetryHud (hidden by default) & L10nRuntimeBridge ('en' default)",
		"perf_vis=%s locale=%s" % [str(orch0.is_perf_telemetry_visible()), orch0.get_active_locale()]
	)

	# Disable wall-clock auto sampling for deterministic trace testing
	p0.auto_sample_process = false
	p0.reset_slot_samples(0)

	# W8D-02: bind_world binds slot, realm_id, chunk_count & active_sim_pillars while remaining hidden
	orch0.bind_world({
		"player_slot": 0,
		"place_name": "Alderbrook",
		"realm_id": "living_valley",
		"chunk_count": 24,
		"active_sim_pillars": 79,
		"tick": 1440 * 15 + 720,
	})
	await _render_frames(2)
	var rtags := p0.get_realm_tags(0)
	_gate(
		"W8D-02",
		not orch0.is_perf_telemetry_visible()
		and String(rtags.get("realm_id", "")) == "living_valley"
		and int(rtags.get("chunk_count", 0)) == 24
		and int(rtags.get("active_sim_pillars", 0)) == 79,
		"bind_world() populates PerfTelemetryHud realm tags cleanly while keeping HUD hidden on boot",
		str(rtags)
	)

	# W8D-03: Canonical InputMap `debug_render_overlay` toggle via handle_input_action & dispatch_input_event
	var toggle_events: Array[Array] = []
	orch0.perf_telemetry_toggled.connect(func(sl: int, en: bool) -> void: toggle_events.append([sl, en]))
	var act_on := orch0.handle_input_action(WorldHudOrchestrator.PERF_TELEMETRY_ACTION)
	await _render_frames(2)
	var vis_after_action := orch0.is_perf_telemetry_visible()
	var ev_off := orch0.dispatch_input_event(_make_action_event(WorldHudOrchestrator.PERF_TELEMETRY_ACTION, true))
	await _render_frames(2)
	var vis_after_event := orch0.is_perf_telemetry_visible()
	_gate(
		"W8D-03",
		act_on and vis_after_action and ev_off and not vis_after_event
		and toggle_events == [[0, true], [0, false]],
		"Canonical `debug_render_overlay` action toggles PerfTelemetryHud cleanly with 0 double-toggle",
		"events=%s" % str(toggle_events)
	)

	# W8D-04: Show HUD, verify zero overlap with CalendarHud + upright + WCAG + viewport fit
	var shown := orch0.set_perf_telemetry_visible(true)
	await _render_frames(2)
	var cal_rect := orch0.calendar_hud.get_global_rect()
	var perf_panel := p0.get_hud_panel()
	var perf_rect := perf_panel.get_global_rect() if perf_panel != null else Rect2()
	var perf_audit := p0.audit_hud_layout(Vector2(1920.0, 1080.0))
	var no_overlap := (not perf_rect.intersects(cal_rect)) and perf_rect.position.y >= cal_rect.end.y
	_gate(
		"W8D-04",
		shown and orch0.is_perf_telemetry_visible() and no_overlap
		and orch0.is_all_upright() and bool(perf_audit.get("ok", false)),
		"PerfTelemetryHud docks cleanly below CalendarHud with 0 overlap, upright controls & WCAG AA pass",
		"cal=%s perf=%s audit=%s" % [str(cal_rect), str(perf_rect), str(perf_audit.get("ok", false))]
	)

	# W8D-05: Deterministic $i64 microsecond traces -> GOLD_60FPS / SILVER_30FPS / WARN_SPIKE
	var gold_trace := PackedInt64Array([11000, 12000, 12500, 13000, 14000, 15000, 12200, 11800, 13400, 12900])
	var silver_trace := PackedInt64Array([20000, 21000, 22000, 23000, 24000, 25000, 22500, 21500, 23500, 24500])
	var warn_trace := PackedInt64Array([14000, 15000, 16000, 52000, 15500, 14500, 15200, 14800])
	p0.reset_slot_samples(0)
	p0.record_trace_us(gold_trace, 0)
	var g_gold := String(p0.get_slot_stats(0).get("budget_grade", ""))
	var dig_gold := p0.state_digest()
	p0.reset_slot_samples(0)
	p0.record_trace_us(silver_trace, 0)
	var g_silver := String(p0.get_slot_stats(0).get("budget_grade", ""))
	p0.reset_slot_samples(0)
	p0.record_trace_us(warn_trace, 0)
	var g_warn := String(p0.get_slot_stats(0).get("budget_grade", ""))
	# Restore clean GOLD trace for subsequent console inspection
	p0.reset_slot_samples(0)
	p0.record_trace_us(gold_trace, 0)
	_gate(
		"W8D-05",
		g_gold == PerfTelemetryHud.GRADE_GOLD_60FPS
		and g_silver == PerfTelemetryHud.GRADE_SILVER_30FPS
		and g_warn == PerfTelemetryHud.GRADE_WARN_SPIKE
		and dig_gold.length() == 64,
		"PerfTelemetryHud deterministic $i64 ring buffer grades GOLD_60FPS / SILVER_30FPS / WARN_SPIKE cleanly",
		"grades=%s/%s/%s digest=%s" % [g_gold, g_silver, g_warn, dig_gold.substr(0, 12)]
	)

	# W8D-06: DevConsole `perf on|off|toggle|status` + invalid argument rejection
	var dc0 := orch0.dev_console
	var r_off := dc0.run_command("perf off")
	var v_off := orch0.is_perf_telemetry_visible()
	var r_on := dc0.run_command("perf on")
	var v_on := orch0.is_perf_telemetry_visible()
	var r_st := dc0.run_command("perf status")
	var st_lines := "\n".join(r_st.get("lines", []) as Array)
	var r_tog := dc0.run_command("perf toggle")
	var v_tog := orch0.is_perf_telemetry_visible()
	var r_tog2 := dc0.run_command("perf toggle")
	var v_tog2 := orch0.is_perf_telemetry_visible()
	var r_bad := dc0.run_command("perf invalid_subcmd")
	_gate(
		"W8D-06",
		bool(r_off.get("ok", false)) and not v_off
		and bool(r_on.get("ok", false)) and v_on
		and bool(r_st.get("ok", false))
		and st_lines.contains("p50=") and st_lines.contains("p95=") and st_lines.contains("p99=")
		and st_lines.contains("FPS") and st_lines.contains("Grade=GOLD_60FPS")
		and st_lines.contains("mem=") and st_lines.contains("orphans=")
		and bool(r_tog.get("ok", false)) and not v_tog
		and bool(r_tog2.get("ok", false)) and v_tog2
		and not bool(r_bad.get("ok", true)),
		"DevConsole `perf on/off/toggle/status` controls HUD & prints p50/p95/p99, FPS, grade, mem & orphans",
		"vis=%s->%s->%s->%s" % [str(v_off), str(v_on), str(v_tog), str(v_tog2)]
	)

	# W8D-07: PhotoMode suppression hides PerfTelemetryHud cleanly and restores on exit
	var pm_on := orch0.enter_photo_mode(Vector3(0.0, 2.0, 0.0))
	await _render_frames(2)
	var sup_in_photo := p0.is_suppressed()
	var reasons_photo := Array(p0.get_suppression_reasons())
	var vis_in_photo := orch0.is_perf_telemetry_visible()
	var en_in_photo := orch0.is_perf_telemetry_enabled()
	var pm_off := orch0.exit_photo_mode()
	await _render_frames(2)
	var sup_after_photo := p0.is_suppressed()
	var vis_after_photo := orch0.is_perf_telemetry_visible()
	_gate(
		"W8D-07",
		bool(pm_on.get("ok", false)) and sup_in_photo and ("photo_mode" in reasons_photo)
		and not vis_in_photo and en_in_photo
		and bool(pm_off.get("ok", false)) and not sup_after_photo and vis_after_photo,
		"PhotoMode suppresses PerfTelemetryHud with reason 'photo_mode' and restores cleanly on exit",
		"reasons=%s vis=%s->%s" % [str(reasons_photo), str(vis_in_photo), str(vis_after_photo)]
	)

	# W8D-08: Pause/Codex modal suppression vs DevConsole visibility
	orch0.set_dev_console_open(true)
	await _render_frames(1)
	var vis_in_console := orch0.is_perf_telemetry_visible()
	orch0.set_dev_console_open(false)
	orch0.set_pause_open(true)
	await _render_frames(1)
	var vis_in_pause := orch0.is_perf_telemetry_visible()
	orch0.set_pause_open(false)
	await _render_frames(1)
	var vis_after_pause := orch0.is_perf_telemetry_visible()
	_gate(
		"W8D-08",
		vis_in_console and not vis_in_pause and vis_after_pause,
		"PerfTelemetryHud stays visible while DevConsole is open and suppresses/restores across PauseMenu",
		"console=%s pause=%s restored=%s" % [str(vis_in_console), str(vis_in_pause), str(vis_after_pause)]
	)

	# W8D-09: L10nRuntimeBridge live switching via helper & DevConsole `l10n status/pseudo/en/toggle`
	var probe_lbl := Label.new()
	probe_lbl.name = "L10nProbeLabel"
	orch0.hud_root.add_child(probe_lbl)
	var b_res := orch0.bind_l10n_control(probe_lbl, "menu.new_game")
	var loc_events: Array[Array] = []
	orch0.locale_changed.connect(func(sl: int, loc: String, cnt: int) -> void: loc_events.append([sl, loc, cnt]))
	var r_l_st := dc0.run_command("l10n status")
	var r_l_ps := dc0.run_command("l10n pseudo")
	var txt_ps := probe_lbl.text
	var tip_ps := orch0.calendar_hud.tooltip_text
	var r_l_en := dc0.run_command("l10n en")
	var txt_en := probe_lbl.text
	var r_l_bad := dc0.run_command("l10n invalid_locale_cmd")
	_gate(
		"W8D-09",
		bool(b_res.get("ok", false))
		and bool(r_l_st.get("ok", false)) and int((r_l_st.get("data", {}) as Dictionary).get("key_count", 0)) >= 375
		and bool(r_l_ps.get("ok", false)) and orch0.get_active_locale() == "en"
		and txt_ps.begins_with("[!!") and tip_ps.begins_with("[!!")
		and bool(r_l_en.get("ok", false)) and txt_en == "New Game"
		and not bool(r_l_bad.get("ok", true))
		and loc_events.size() == 2,
		"DevConsole `l10n status/pseudo/en` hot-swaps bound HUD controls live and rejects bad subcommands",
		"ps='%s' en='%s' events=%d" % [txt_ps, txt_en, loc_events.size()]
	)

	# W8D-10: Strict 2-player PlayerSlots isolation (slot 0 vs slot 1)
	var orch1 := WorldHudOrchestrator.new()
	orch1.name = "TestOrchestratorSlot1"
	orch1.player_slot = 1
	orch1.manage_mouse_mode = false
	root.add_child(orch1)
	await _render_frames(2)
	orch1.perf_telemetry_hud.auto_sample_process = false
	orch1.bind_world({"player_slot": 1, "realm_id": "belorgard_hamlet", "chunk_count": 8, "active_sim_pillars": 79})
	orch0.set_perf_telemetry_visible(true)
	orch1.set_perf_telemetry_visible(false)
	orch0.set_active_locale("pseudo")
	orch1.set_active_locale("en")
	await _render_frames(1)
	var iso_ok := (
		orch0.is_perf_telemetry_visible()
		and not orch1.is_perf_telemetry_visible()
		and orch0.get_active_locale() == "pseudo"
		and orch1.get_active_locale() == "en"
		and String(orch0.perf_telemetry_hud.get_realm_tags(0).get("realm_id", "")) == "living_valley"
		and String(orch1.perf_telemetry_hud.get_realm_tags(1).get("realm_id", "")) == "belorgard_hamlet"
	)
	_gate(
		"W8D-10",
		iso_ok,
		"Strict 2-player PlayerSlots isolation across PerfTelemetryHud & L10nRuntimeBridge (0 cross-slot bleed)",
		"s0=(perf=%s,loc=%s) s1=(perf=%s,loc=%s)" % [
			str(orch0.is_perf_telemetry_visible()), orch0.get_active_locale(),
			str(orch1.is_perf_telemetry_visible()), orch1.get_active_locale(),
		]
	)

	# W8D-11: Registered DevConsole subsystems (`pillar perf_telemetry`, `pillar l10n_bridge`) & 0-orphan teardown
	var r_sub_p := dc0.run_command("pillar perf_telemetry")
	var r_sub_l := dc0.run_command("pillar l10n_bridge")
	var sub_l_dig := String((r_sub_l.get("data", {}) as Dictionary).get("state_digest", ""))

	orch0.prepare_for_teardown()
	orch1.prepare_for_teardown()
	orch0.queue_free()
	orch1.queue_free()
	await _render_frames(4)
	var orph_s1 := _orphan_count() - base_orphans
	_gate(
		"W8D-11",
		bool(r_sub_p.get("ok", false)) and bool(r_sub_l.get("ok", false))
		and sub_l_dig.length() == 64 and orph_s1 == 0,
		"DevConsole `pillar perf_telemetry` & `pillar l10n_bridge` pass; 2P orchestrator teardown leaves 0 orphans",
		"orphans=%d l10n_dig=%s" % [orph_s1, sub_l_dig.substr(0, 12)]
	)

	_digest["section1"] = {
		"realm_tags": rtags,
		"toggle_events": toggle_events,
		"grades": [g_gold, g_silver, g_warn],
		"gold_digest": dig_gold,
		"l10n_pseudo_sample": txt_ps,
		"l10n_en_sample": txt_en,
		"l10n_sub_digest": sub_l_dig,
		"iso_ok": iso_ok,
		"orphans": orph_s1,
	}
	root.size = orig_sz


# ==============================================================================
# SECTION 2: MainMenu Live Locale Switcher Pill (`EN` <-> `PSEUDO +35%`)
# ==============================================================================

func _section_2_main_menu_locale_switcher(base_orphans: int) -> void:
	print("\n== 2. MainMenu Live Locale Switcher Pill & 1280x720 / 1920x1080 Zero-Clip Audit (W8D-12..W8D-20)")
	var tmp_saves := _make_temp_dir("menu_saves")
	var tmp_prefs := _make_temp_dir("menu_prefs")
	var orig_sz := root.size

	var stage := Control.new()
	stage.name = "MenuAuditStage"
	stage.set_anchors_preset(Control.PRESET_TOP_LEFT)
	stage.position = Vector2.ZERO
	stage.size = Vector2(1280.0, 720.0)
	root.add_child(stage)

	var menu: MainMenu = MainMenuScene.instantiate() as MainMenu
	menu.player_slot = 0
	menu.saves_root = tmp_saves
	menu.prefs_dir = tmp_prefs
	menu.auto_quit_on_exit = false
	menu.enable_backdrop = false
	stage.add_child(menu)
	await _render_frames(3)

	# W8D-12: LocaleToggleButton & L10nRuntimeBridge mounted, canonical buttons preserved
	var loc_btn := menu.find_child("LocaleToggleButton", true, false) as Button
	var bound_cnt := menu.l10n_bridge.get_slot_binding_count(0) if menu.l10n_bridge != null else 0
	var canonical_btns := [
		"ContinueButton", "NewGameButton", "LoadGameButton", "CoopButton",
		"CodexButton", "SettingsButton", "CreditsButton", "QuitButton",
		"QuickValleyButton", "QuickHamletButton", "QuickInnButton", "QuickDungeonButton",
	]
	var all_btns_found := true
	for bnm: String in canonical_btns:
		if menu.find_child(bnm, true, false) == null:
			all_btns_found = false
	_gate(
		"W8D-12",
		loc_btn != null and loc_btn.text == "EN" and is_zero_approx(loc_btn.rotation)
		and menu.l10n_bridge != null and menu.get_active_locale() == "en"
		and bound_cnt >= 10 and all_btns_found and _subtree_upright(menu),
		"MainMenu mounts upright LocaleToggleButton ('EN'), L10nRuntimeBridge (>=10 bindings) & all 12 canonical buttons",
		"bound=%d btn='%s'" % [bound_cnt, loc_btn.text if loc_btn != null else "missing"]
	)

	# W8D-13: Clicking LocaleToggleButton live-switches to PSEUDO +35%
	var menu_loc_events: Array[Array] = []
	menu.locale_changed.connect(func(sl: int, loc: String, cnt: int) -> void: menu_loc_events.append([sl, loc, cnt]))
	var new_btn := menu.find_child("NewGameButton", true, false) as Button
	var settings_btn := menu.find_child("SettingsButton", true, false) as Button
	var quit_btn := menu.find_child("QuitButton", true, false) as Button
	var en_new_txt := new_btn.text if new_btn != null else ""
	var en_set_txt := settings_btn.text if settings_btn != null else ""

	# W8D-14: Audit at 1280x720 in EN first
	var audit_720_en := menu.audit_l10n_layout(Vector2(1280.0, 720.0))

	loc_btn.pressed.emit()
	await _render_frames(3)
	var ps_new_txt := new_btn.text if new_btn != null else ""
	var ps_set_txt := settings_btn.text if settings_btn != null else ""
	var ps_quit_txt := quit_btn.text if quit_btn != null else ""
	_gate(
		"W8D-13",
		menu.get_active_locale() == "pseudo"
		and loc_btn.text == "PSEUDO +35%"
		and ps_new_txt.begins_with("[!!") and ps_set_txt.begins_with("[!!") and ps_quit_txt.begins_with("[!!")
		and menu_loc_events.size() == 1 and String(menu_loc_events[0][1]) == "pseudo",
		"Clicking LocaleToggleButton live-switches MainMenu to PSEUDO +35% and updates all bound strings",
		"new='%s'->'%s' btn='%s'" % [en_new_txt, ps_new_txt, loc_btn.text]
	)

	_gate(
		"W8D-14",
		bool(audit_720_en.get("ok", false))
		and int(audit_720_en.get("h_overflow_count", 99)) == 0
		and int(audit_720_en.get("v_overflow_count", 99)) == 0
		and int(audit_720_en.get("parent_clip_count", 99)) == 0
		and int(audit_720_en.get("viewport_clip_count", 99)) == 0
		and int(audit_720_en.get("rotation_violations", 99)) == 0,
		"MainMenu passes L10n layout audit at 1280x720 in 'en' (0 overflow, 0 clip, 0 rotation, WCAG AA)",
		"controls=%d contrast=%.2f:1 issues=%s" % [
			int(audit_720_en.get("controls_checked", 0)),
			float(audit_720_en.get("min_contrast_ratio", 0.0)),
			str(audit_720_en.get("issues", [])),
		]
	)

	# W8D-15: Audit at 1280x720 in PSEUDO +35%
	var audit_720_ps := menu.audit_l10n_layout(Vector2(1280.0, 720.0))
	_gate(
		"W8D-15",
		bool(audit_720_ps.get("ok", false))
		and int(audit_720_ps.get("h_overflow_count", 99)) == 0
		and int(audit_720_ps.get("v_overflow_count", 99)) == 0
		and int(audit_720_ps.get("parent_clip_count", 99)) == 0
		and int(audit_720_ps.get("viewport_clip_count", 99)) == 0
		and float(audit_720_ps.get("pseudo_expansion_min", 0.0)) >= 1.35,
		"MainMenu passes L10n layout audit at 1280x720 in 'pseudo' (+35% expansion, 0 clip/overflow)",
		"min_exp=%.2fx issues=%s" % [
			float(audit_720_ps.get("pseudo_expansion_min", 0.0)),
			str(audit_720_ps.get("issues", [])),
		]
	)

	# W8D-16 & W8D-17: Audit at 1920x1080 in PSEUDO +35% and EN
	stage.size = Vector2(1920.0, 1080.0)
	await _render_frames(3)
	var audit_1080_ps := menu.audit_l10n_layout(Vector2(1920.0, 1080.0))

	# Click again to restore EN!
	loc_btn.pressed.emit()
	await _render_frames(3)
	var audit_1080_en := menu.audit_l10n_layout(Vector2(1920.0, 1080.0))

	_gate(
		"W8D-16",
		bool(audit_1080_en.get("ok", false))
		and int(audit_1080_en.get("h_overflow_count", 99)) == 0
		and int(audit_1080_en.get("v_overflow_count", 99)) == 0
		and int(audit_1080_en.get("viewport_clip_count", 99)) == 0,
		"MainMenu passes L10n layout audit at 1920x1080 in 'en' (0 overflow, 0 clip, WCAG AA)",
		"controls=%d contrast=%.2f:1" % [
			int(audit_1080_en.get("controls_checked", 0)),
			float(audit_1080_en.get("min_contrast_ratio", 0.0)),
		]
	)
	_gate(
		"W8D-17",
		bool(audit_1080_ps.get("ok", false))
		and int(audit_1080_ps.get("h_overflow_count", 99)) == 0
		and int(audit_1080_ps.get("v_overflow_count", 99)) == 0
		and int(audit_1080_ps.get("viewport_clip_count", 99)) == 0
		and float(audit_1080_ps.get("pseudo_expansion_min", 0.0)) >= 1.35,
		"MainMenu passes L10n layout audit at 1920x1080 in 'pseudo' (+35% expansion, 0 clip/overflow)",
		"min_exp=%.2fx issues=%s" % [
			float(audit_1080_ps.get("pseudo_expansion_min", 0.0)),
			str(audit_1080_ps.get("issues", [])),
		]
	)

	# W8D-18: Restored cleanly back to English
	_gate(
		"W8D-18",
		menu.get_active_locale() == "en" and loc_btn.text == "EN"
		and new_btn.text == en_new_txt and settings_btn.text == en_set_txt,
		"Second LocaleToggleButton press cleanly restores MainMenu back to canonical 'en'",
		"new='%s' settings='%s'" % [new_btn.text, settings_btn.text]
	)

	# W8D-19 (UI overhaul, docs/UI_GODOT_AUDIT_SPEC.md title screen): the title no longer has a plate round the
	# nav column or a WorldPreviewCard; the column stands straight on the backdrop. What the gate protects is the
	# same thing in the new design: the column keeps >= 26 px clear of every viewport edge, the windows the title
	# opens keep >= 26 px of content margin, and every control stays upright across locale toggles.
	var nav_panel := menu.find_child("NavPanel", true, false) as PanelContainer
	var card_panel := menu.find_child("WorldPreviewCard", true, false)
	var nav_rect := nav_panel.get_global_rect() if nav_panel != null else Rect2()
	var vp_size := stage.size
	var nav_clear := nav_panel != null and nav_rect.size.x > 0.0 \
		and nav_rect.position.x >= 26.0 and nav_rect.position.y >= 26.0 \
		and nav_rect.end.x <= float(vp_size.x) - 26.0 and nav_rect.end.y <= float(vp_size.y) - 26.0
	var win_sb := menu.theme.get_stylebox(&"panel", &"PanelContainer") if menu.theme != null else null
	_gate(
		"W8D-19",
		nav_clear and card_panel == null
		and win_sb != null and win_sb.content_margin_left >= 26.0 and win_sb.content_margin_top >= 26.0
		and _subtree_upright(menu),
		"MainMenu keeps its nav column >= 26px inside the viewport, window margins >= 26px and 100% upright controls across locale toggles",
		"nav=%s vp=%s window_margin=%.0f" % [str(nav_rect), str(vp_size), win_sb.content_margin_left if win_sb != null else -1.0]
	)

	var menu_l10n_dig := menu.l10n_bridge.state_digest()
	stage.queue_free()
	await _render_frames(4)
	var orph_s2 := _orphan_count() - base_orphans
	_gate(
		"W8D-20",
		orph_s2 == 0,
		"MainMenu with L10nRuntimeBridge tears down cleanly with 0 leaked orphan nodes",
		"orphans=%d" % orph_s2
	)

	_digest["section2"] = {
		"bound_count": bound_cnt,
		"en_new": en_new_txt,
		"ps_new": ps_new_txt,
		"ps_set": ps_set_txt,
		"audit_720_en_ok": bool(audit_720_en.get("ok", false)),
		"audit_720_ps_ok": bool(audit_720_ps.get("ok", false)),
		"audit_1080_en_ok": bool(audit_1080_en.get("ok", false)),
		"audit_1080_ps_ok": bool(audit_1080_ps.get("ok", false)),
		"l10n_digest": menu_l10n_dig,
		"orphans": orph_s2,
	}
	root.size = orig_sz


# ==============================================================================
# SECTION 3: Live LivingValley Integration via RealmLauncher
# ==============================================================================

func _section_3_live_living_valley_integration(base_orphans: int, base_amb_fx: int) -> void:
	print("\n== 3. Live LivingValley PerfTelemetryHud, L10n, PhotoMode & 0-Orphan Teardown (W8D-21..W8D-27)")
	var tmp_saves := _make_temp_dir("valley_saves")
	var tmp_prefs := _make_temp_dir("valley_prefs")
	var orig_sz := root.size
	root.size = Vector2i(1920, 1080)

	var launcher: RealmLauncher = LauncherScript.new()
	launcher.name = "RealmLauncher"
	launcher.prefs_dir = tmp_prefs
	launcher.saves_root = tmp_saves
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	root.add_child(launcher)
	await _render_frames(3)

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
	var phud: PerfTelemetryHud = orch.perf_telemetry_hud if orch != null else null
	var dc: DevConsole = orch.dev_console if orch != null else null

	# W8D-21: LivingValley boots with PerfTelemetryHud hidden, realm tags & >=78 subsystems, L10n 'en'
	var v_tags := phud.get_realm_tags(0) if phud != null else {}
	_gate(
		"W8D-21",
		bool(v_res.get("ok", false)) and valley != null and orch != null and phud != null
		and not orch.is_perf_telemetry_visible()
		and String(v_tags.get("realm_id", "")) != "" and String(v_tags.get("realm_id", "")) != "unassigned"
		and int(v_tags.get("active_sim_pillars", 0)) >= 78
		and orch.get_active_locale() == "en",
		"LivingValley boots with PerfTelemetryHud hidden, live realm tags & L10nRuntimeBridge ('en')",
		"tags=%s locale=%s" % [str(v_tags), orch.get_active_locale() if orch != null else ""]
	)

	# Seed deterministic trace on live valley PerfTelemetryHud
	phud.auto_sample_process = false
	phud.reset_slot_samples(0)
	phud.record_trace_us(PackedInt64Array([10200, 11400, 11900, 12400, 11800, 11100, 12100, 11500]), 0)

	# W8D-22: Dispatch canonical `debug_render_overlay` -> PerfTelemetryHud toggles ON cleanly with 0 overlap
	orch.dispatch_input_event(_make_action_event(WorldHudOrchestrator.PERF_TELEMETRY_ACTION, true))
	await _render_frames(3)
	var p_rect := phud.get_hud_panel().get_global_rect() if phud.get_hud_panel() != null else Rect2()
	var c_rect := orch.calendar_hud.get_global_rect()
	var s_rect := orch.get_season_calendar_screen_rect()
	var a_rect := orch.atlas_status_pill.get_global_rect()
	var st_rect: Rect2 = valley.hud.ambient_panel_rects().get("status_card", Rect2()) as Rect2
	var valley_no_overlap := (
		not p_rect.intersects(c_rect)
		and not p_rect.intersects(s_rect)
		and not p_rect.intersects(a_rect)
		and (st_rect.size == Vector2.ZERO or not p_rect.intersects(st_rect))
		and p_rect.position.y >= c_rect.end.y
		and bool(phud.audit_hud_layout(Vector2(1920.0, 1080.0)).get("ok", false))
	)
	_gate(
		"W8D-22",
		orch.is_perf_telemetry_visible() and valley_no_overlap and orch.is_all_upright(),
		"Live LivingValley `debug_render_overlay` toggles PerfTelemetryHud ON with 0 overlap against all ambient HUDs",
		"perf=%s cal=%s season=%s" % [str(p_rect), str(c_rect), str(s_rect)]
	)

	# W8D-23: Live LivingValley DevConsole `perf status`, `l10n pseudo`, `l10n status`, `l10n en`
	orch.set_dev_console_open(true)
	await _render_frames(1)
	var vr_ps := dc.run_command("perf status")
	var vr_lps := dc.run_command("l10n pseudo")
	var vr_lst := dc.run_command("l10n status")
	var vr_len := dc.run_command("l10n en")
	var v_l_dig := String((vr_len.get("data", {}) as Dictionary).get("state_digest", ""))
	orch.set_dev_console_open(false)
	await _render_frames(1)
	_gate(
		"W8D-23",
		bool(vr_ps.get("ok", false))
		and String(((vr_ps.get("data", {}) as Dictionary).get("stats", {}) as Dictionary).get("budget_grade", "")) == PerfTelemetryHud.GRADE_GOLD_60FPS
		and bool(vr_lps.get("ok", false)) and String((vr_lps.get("data", {}) as Dictionary).get("locale", "")) == "pseudo"
		and bool(vr_lst.get("ok", false)) and String((vr_lst.get("data", {}) as Dictionary).get("locale", "")) == "pseudo"
		and bool(vr_len.get("ok", false)) and String((vr_len.get("data", {}) as Dictionary).get("locale", "")) == "en",
		"Live LivingValley DevConsole drives `perf status` & `l10n pseudo/status/en` cleanly",
		"l10n_dig=%s" % v_l_dig.substr(0, 12)
	)

	# W8D-24: Live LivingValley PhotoMode suppresses PerfTelemetryHud & restores cleanly on close
	valley.action_toggle_photo_mode(true)
	await _render_frames(2)
	var v_pm_hid := (not orch.is_perf_telemetry_visible()) and ("photo_mode" in Array(phud.get_suppression_reasons()))
	valley.action_toggle_photo_mode(false)
	await _render_frames(2)
	var v_pm_rest := orch.is_perf_telemetry_visible()
	_gate(
		"W8D-24",
		v_pm_hid and v_pm_rest,
		"Live LivingValley PhotoMode cleanly suppresses PerfTelemetryHud and restores it on exit",
		"hid=%s restored=%s" % [str(v_pm_hid), str(v_pm_rest)]
	)

	# W8D-25: Live LivingValley PauseMenu suppresses PerfTelemetryHud & restores cleanly on close
	valley.pause_menu.open()
	await _render_frames(2)
	var v_pause_hid := not orch.is_perf_telemetry_visible()
	valley.pause_menu.close(false)
	await _render_frames(2)
	var v_pause_rest := orch.is_perf_telemetry_visible()
	_gate(
		"W8D-25",
		v_pause_hid and v_pause_rest,
		"Live LivingValley PauseMenu cleanly suppresses PerfTelemetryHud and restores it on close",
		"hid=%s restored=%s" % [str(v_pause_hid), str(v_pause_rest)]
	)

	# W8D-26: LivingValley return_to_menu() tears down with 0 orphans & exact Ambience bus FX
	var ret_res := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_after_ret := _orphan_count() - base_orphans
	var amb_after_ret := _ambience_fx_count()
	_gate(
		"W8D-26",
		bool(ret_res.get("ok", false)) and orph_after_ret == 0 and amb_after_ret == base_amb_fx,
		"LivingValley -> return_to_menu() tears down PerfTelemetryHud & L10nBridge with 0 orphans & exact Ambience FX",
		"orphans=%d amb_fx=%d/%d" % [orph_after_ret, amb_after_ret, base_amb_fx]
	)

	# W8D-27: Full RealmLauncher teardown leaves 0 orphans
	launcher.queue_free()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_after_launcher := _orphan_count() - base_orphans
	_gate(
		"W8D-27",
		orph_after_launcher == 0,
		"Full RealmLauncher + MainMenu teardown leaves 0 leaked orphan nodes",
		"orphans=%d" % orph_after_launcher
	)

	_digest["section3"] = {
		"valley_realm": String(v_tags.get("realm_id", "")),
		"valley_pillars": int(v_tags.get("active_sim_pillars", 0)),
		"valley_no_overlap": valley_no_overlap,
		"valley_l10n_digest": v_l_dig,
		"photo_suppressed_and_restored": v_pm_hid and v_pm_rest,
		"pause_suppressed_and_restored": v_pause_hid and v_pause_rest,
		"orphans_after_ret": orph_after_ret,
		"orphans_after_launcher": orph_after_launcher,
	}
	root.size = orig_sz


# ==============================================================================
# SECTION 4: HOW_TO_PLAY.txt Coverage, Static Hygiene & Bit-Identical Digest
# ==============================================================================

func _section_4_guide_hygiene_and_digest(base_orphans: int) -> void:
	print("\n== 4. HOW_TO_PLAY.txt Wave 5-8 Coverage, Static Hygiene & Digest (W8D-28..W8D-32)")

	var repo_root := ProjectSettings.globalize_path("res://").simplify_path().get_base_dir()
	var guide_path := repo_root.path_join("tools/release_pkg/HOW_TO_PLAY.txt")
	var guide_exists := FileAccess.file_exists(guide_path)
	var guide_txt := FileAccess.get_file_as_string(guide_path) if guide_exists else ""

	# W8D-28: All 4 realms covered as a player reaches them + zero personal paths.
	# (2026-12-16, WS11: the guide was rewritten for players and lists only what the release reaches; the
	# hidden valley waystones, stations, encounters and sites are no longer advertised. See
	# docs/slice/ws11-docs/README.md.)
	var realm_tokens: Array[String] = [
		"LIVING VALLEY", "Belorgard", "Ser Aldric", "smithy yard", "watchtower crag", "HOLLOWBONE BARROW",
		"Halungard Hamlet", "Sunken Flagon", "Sunken Vault", "Vault Warden", "F7",
	]
	var missing_realm_tokens: Array[String] = []
	for tok: String in realm_tokens:
		if guide_txt.find(tok) == -1:
			missing_realm_tokens.append(tok)
	var clean_paths := guide_txt.find("C:\\Users\\") == -1 and guide_txt.find("C:/Users/") == -1
	_gate(
		"W8D-28",
		guide_exists and missing_realm_tokens.is_empty() and clean_paths,
		"HOW_TO_PLAY.txt covers all 4 playable realms' Wave 5-8 interactive features cleanly",
		"missing=%s" % (str(missing_realm_tokens) if not missing_realm_tokens.is_empty() else "0")
	)

	# W8D-29: Photo mode and quick save / load documented; the developer overlays (perf HUD, console, pseudo-locale)
	# are developer tools and must stay out of the player guide (WS11, 2026-12-16).
	var feature_tokens: Array[String] = [
		"Photo mode", "F5", "F9", ".rlmsav", "Save Journey",
	]
	var dev_only_tokens: Array[String] = [
		"Perf Telemetry", "debug_render_overlay", "PSEUDO", "Developer Console", "DevConsole",
	]
	var missing_feat_tokens: Array[String] = []
	for tok: String in feature_tokens:
		if guide_txt.find(tok) == -1:
			missing_feat_tokens.append(tok)
	for tok: String in dev_only_tokens:
		if guide_txt.find(tok) != -1:
			missing_feat_tokens.append("unexpected:" + tok)
	_gate(
		"W8D-29",
		guide_exists and missing_feat_tokens.is_empty(),
		"HOW_TO_PLAY.txt documents Photo mode & QuickSave/Load and keeps developer overlays out",
		"missing=%s" % (str(missing_feat_tokens) if not missing_feat_tokens.is_empty() else "0")
	)

	# W8D-30: Static hygiene audit across all owned Wave 8D GDScript files
	var scan_paths: Array[String] = [
		"res://ui/world_hud_orchestrator.gd",
		"res://scenes/menu/main_menu.gd",
		"res://tests/wave8_hud_wiring/test_wave8_hud_perf_l10n.gd",
	]
	var violations: Array[String] = []
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\bget_player\\s*\\(|static\\s+var\\s+(the_|local_)?player\\b")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(rand" + "f|rand" + "i|rand" + "fn|rand" + "f_range|rand" + "i_range|RandomNumber" + "Generator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_" + "bytes|store_" + "var)\\b")
	for sp: String in scan_paths:
		var abs_p := ProjectSettings.globalize_path(sp)
		var lines := FileAccess.get_file_as_string(abs_p).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var stripped := ln.strip_edges()
			if stripped.begins_with("#"):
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
	_gate(
		"W8D-30",
		violations.is_empty(),
		"Static hygiene scan across Wave 8D owned scripts (0 raw keys, 0 singletons, 0 RNG, 0 unsafe IO)",
		"violations=%s" % (str(violations) if not violations.is_empty() else "0")
	)

	# W8D-31: Final zero-orphan check & headless mute preserved
	await _render_frames(2)
	var final_orph := _orphan_count() - base_orphans
	_gate(
		"W8D-31",
		final_orph == 0 and AudioServer.is_bus_mute(0),
		"Zero orphan nodes at suite exit & headless AudioServer mute preserved",
		"orphan_delta=%d" % final_orph
	)

	_digest["section4"] = {
		"guide_ok": guide_exists and missing_realm_tokens.is_empty() and missing_feat_tokens.is_empty() and clean_paths,
		"guide_sha": RealmRng.hash_variant(guide_txt),
		"hygiene_clean": violations.is_empty(),
		"final_orphans": final_orph,
	}

	var digest_sha := RealmRng.hash_variant(_digest)
	_gate(
		"W8D-32",
		digest_sha.length() == 64 and _failed == 0,
		"Canonical deterministic WAVE8_HUD_WIRING_DIGEST computed cleanly",
		"sha256=%s" % digest_sha
	)
	print("WAVE8_HUD_WIRING_DIGEST=%s" % digest_sha)
