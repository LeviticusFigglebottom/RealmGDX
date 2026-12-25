extends SceneTree
## Step 6g Living Valley Full-Stack Polish & Zero-Raw-Keys Verification Suite.
##
## Run headless TWICE and verify 0 failures, 0 warnings/errors, 0 orphan nodes, and bit-identical digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_valley_polish.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _digest_parts: PackedStringArray = []
var _tmp_dirs: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "", digest_token: String = "") -> void:
	_digest_parts.append("%s|%s|%s|%s" % [gate, label, "1" if cond else "0", digest_token])
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_valley_polish_6g_" + tag)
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


static func _make_key_event(key_name: String, shift := false, ctrl := false) -> InputEventKey:
	var ev := InputEventKey.new()
	var kc := OS.find_keycode_from_string(key_name)
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = true
	ev.shift_pressed = shift
	ev.ctrl_pressed = ctrl
	return ev


static func _make_action_event(action_id: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action_id
	ev.pressed = true
	return ev


static func _lpf_effect_count() -> int:
	var total := 0
	for bus_name: StringName in [SoundBank.BUS_AMBIENCE, SoundBank.BUS_SFX]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			continue
		for ei in AudioServer.get_bus_effect_count(idx):
			if AudioServer.get_bus_effect(idx, ei) is AudioEffectLowPassFilter:
				total += 1
	return total


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	if root != null:
		root.size = Vector2i(1600, 900)
	print("=== STEP 6G LIVING VALLEY FULL-STACK POLISH & ZERO-RAW-KEYS SUITE ===")

	await _test_1_full_runtime_stack_and_audio_captions()
	await _test_2_orchestrator_layout_suppression_and_inputs()
	await _test_3_autosave_rotating_ring_and_quicksave()
	await _test_4_launcher_valley_roundtrip_zero_orphans()

	_cleanup_temps()
	await _render_frames(4)
	await _frames(2)

	var final_orphans := _orphan_count()
	_ok("TEARDOWN", "zero_orphan_nodes_at_suite_exit", final_orphans == 0,
		"orphans=%d lpf=%d" % [final_orphans, _lpf_effect_count()],
		"orphans=%d" % final_orphans)

	var digest := "\n".join(_digest_parts).sha256_text()
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("VALLEY_POLISH_SUITE %s passed=%d failed=%d total=%d" % [
		"ALL_PASS" if _failed == 0 else "FAIL", _passed, _failed, _passed + _failed
	])
	quit(0 if _failed == 0 else 1)


# ================================================================== 1. Audio, WorldAudioBridge, CaptionStrip & Dungeon Ambience

func _test_1_full_runtime_stack_and_audio_captions() -> void:
	print("-- 1. Live SoundBank + WorldAudioBridge + CaptionStrip + Biome Ambience in living_valley.tscn --")
	var tmp_saves := _make_temp_dir("stack_saves")
	var tmp_prefs := _make_temp_dir("stack_prefs")

	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = tmp_saves
	sc.prefs_dir = tmp_prefs
	sc.enable_autosave = false
	root.add_child(sc)
	await _render_frames(3)
	await _frames(2)

	var bank_ok := sc.sound_bank != null and is_instance_valid(sc.sound_bank) and sc.sound_bank.entry_count() >= 70
	var buses := sc.sound_bank.bus_status() if sc.sound_bank != null else {}
	var buses_ok := buses.has(SoundBank.BUS_MASTER) and buses.has(SoundBank.BUS_MUSIC) \
		and buses.has(SoundBank.BUS_SFX) and buses.has(SoundBank.BUS_VOICE) and buses.has(SoundBank.BUS_AMBIENCE)
	var counts := sc.audio_bridge.attached_counts() if sc.audio_bridge != null else {}
	var amb_cue := sc.audio_bridge.current_ambience_cue() if sc.audio_bridge != null else &""
	var bridge_ok := sc.audio_bridge != null and is_instance_valid(sc.audio_bridge) \
		and int(counts.get("actors", 0)) == 1 \
		and int(counts.get("swim", 0)) == 1 \
		and int(counts.get("material_audio", 0)) == 1 \
		and int(counts.get("caption_strips", 0)) == 1 \
		and sc.audio_bridge.current_biome() == "temperate_meadow" \
		and amb_cue == &"amb_temperate"
	_ok("AUDIO", "sound_bank_bridge_caption_strip_mounted_live",
		bank_ok and buses_ok and bridge_ok and sc.caption_strip != null and sc.caption_strip.player_slot == 0,
		"entries=%d counts=%s biome=%s amb=%s" % [
			sc.sound_bank.entry_count() if sc.sound_bank != null else 0,
			str(counts),
			sc.audio_bridge.current_biome() if sc.audio_bridge != null else "",
			String(amb_cue),
		],
		"%s|%s" % [sc.audio_bridge.current_biome() if sc.audio_bridge != null else "", String(amb_cue)])

	# Footstep, combat swing & MaterialAudio bridge fire cleanly
	sc.audio_bridge.clear_event_log()
	var r_step := sc.audio_bridge.on_footstep(sc.player_actor)
	var r_swing := sc.audio_bridge.on_weapon_swing(&"blade", sc.player_actor.global_position, false, sc.local_slot, sc.player_actor.actor_id)
	var ma_emitted := sc.session.audio.play_sfx(sc.local_slot, &"coin_clink", sc.player_actor.global_position)
	var cats: Array[StringName] = []
	for ev: Dictionary in sc.audio_bridge.event_log():
		cats.append(ev.get("category", &"") as StringName)
	var bank_hist := sc.sound_bank.history_for_slot(sc.local_slot)
	var saw_coin_in_bank := false
	for hrec: Dictionary in bank_hist:
		if hrec.get("resolved_name", &"") == &"ui_coin_clink" or hrec.get("cue", &"") == &"coin_clink":
			saw_coin_in_bank = true
			break
	_ok("AUDIO", "footstep_combat_and_material_audio_live",
		bool(r_step.get("ok", false)) and bool(r_swing.get("ok", false)) and (not ma_emitted.is_empty())
		and saw_coin_in_bank and (&"footstep" in cats) and (&"swing" in cats),
		"step=%s swing=%s coin_bridged=%s cats=%s" % [String(r_step.get("cue", &"")), String(r_swing.get("cue", &"")), str(saw_coin_in_bank), str(cats)],
		"%s|%s|%s" % [String(r_step.get("cue", &"")), String(r_swing.get("cue", &"")), str(saw_coin_in_bank)])

	# Swimming in Cove -> water_enter splash + dive submerge filter + surface clear
	sc.audio_bridge.clear_event_log()
	var cove_w := sc.world.cove_water_world() + Vector3(0.0, -2.0 * ValleyWorld.S, 0.0)
	sc.world.teleport_player(sc.player_actor, cove_w)
	await _frames(25)
	sc.player_actor.command(&"swim", {vertical = -1.0})
	await _frames(55)
	var dip_under := sc.audio_bridge.submerge_dip_active()
	var sub_slot := sc.audio_bridge.is_submerged(sc.local_slot)
	sc.player_actor.command(&"swim", {vertical = 1.0})
	await _frames(60)
	var dip_surf := sc.audio_bridge.submerge_dip_active()
	var swim_cats: Array[StringName] = []
	for ev: Dictionary in sc.audio_bridge.event_log():
		swim_cats.append(ev.get("category", &"") as StringName)
	_ok("AUDIO", "cove_swim_splash_submerge_dip_and_surface_clear",
		dip_under and sub_slot and (not dip_surf) and (&"water_enter" in swim_cats) and (&"water_submerge" in swim_cats),
		"dip_under=%s dip_surf=%s cats=%s" % [str(dip_under), str(dip_surf), str(swim_cats)],
		"sub=%s|clr=%s" % [str(dip_under), str(not dip_surf)])

	# CaptionStrip live intake from MaterialAudio -> SoundBank.play_voice -> CaptionStrip + ClientPrefsStore toggle
	sc.caption_strip.clear_captions()
	sc.session.audio.voice_bark(sc.local_slot, &"Innkeeper", &"hearthfolk", "Fresh loaf by the hearth.")
	var shown_on := sc.caption_strip.visible_caption_count()
	sc.prefs_store.set_pref(sc.local_slot, "accessibility.bark_captions", false, true, false)
	sc.audio_bridge.sync_prefs(sc.prefs_store, sc.local_slot)
	var shown_off := sc.caption_strip.visible_caption_count()
	sc.prefs_store.set_pref(sc.local_slot, "accessibility.bark_captions", true, true, false)
	sc.audio_bridge.sync_prefs(sc.prefs_store, sc.local_slot)
	_ok("AUDIO", "caption_strip_slot0_live_and_prefs_gated",
		shown_on == 1 and shown_off == 0 and sc.caption_strip.all_controls_upright() and sc.caption_strip.all_controls_non_focus_stealing(),
		"on=%d off=%d upright=%s no_focus=%s" % [
			shown_on, shown_off, str(sc.caption_strip.all_controls_upright()), str(sc.caption_strip.all_controls_non_focus_stealing())
		],
		"%d->%d" % [shown_on, shown_off])

	# Enter Flooded Reliquary dungeon -> subterranean ambience + dark skin override on CaptionStrip & Orchestrator
	sc.action_toggle_dungeon()
	await _render_frames(2)
	var dung_amb := sc.audio_bridge.current_ambience_cue()
	var dung_dark := sc.caption_strip.dark_override and sc.hud_orchestrator.calendar_hud.dark_override
	sc.action_toggle_dungeon()
	await _render_frames(2)
	var surf_amb := sc.audio_bridge.current_ambience_cue()
	var surf_dark := sc.caption_strip.dark_override or sc.hud_orchestrator.calendar_hud.dark_override
	_ok("AUDIO", "dungeon_transition_switches_ambience_and_dark_override",
		dung_amb != &"amb_temperate" and dung_dark and surf_amb == &"amb_temperate" and (not surf_dark),
		"dungeon=%s dark=%s -> surface=%s dark=%s" % [String(dung_amb), str(dung_dark), String(surf_amb), str(surf_dark)],
		"%s->%s" % [String(dung_amb), String(surf_amb)])

	sc.prepare_for_teardown()
	sc.queue_free()
	await _render_frames(4)
	await _frames(2)
	_ok("AUDIO", "section1_teardown_0_orphans_0_lpf", _orphan_count() == 0 and _lpf_effect_count() == 0,
		"orphans=%d lpf=%d" % [_orphan_count(), _lpf_effect_count()],
		"orphans=%d" % _orphan_count())


# ================================================================== 2. WorldHudOrchestrator (10 Screens + CalendarHud + DevConsole), Layout & Zero-Raw-Key Inputs

func _test_2_orchestrator_layout_suppression_and_inputs() -> void:
	print("-- 2. WorldHudOrchestrator (10 screens + CalendarHud + DevConsole), Zero-Overlap & InputMap Routing --")
	var tmp_saves := _make_temp_dir("hud_saves")
	var tmp_prefs := _make_temp_dir("hud_prefs")

	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = tmp_saves
	sc.prefs_dir = tmp_prefs
	sc.enable_autosave = false
	root.add_child(sc)
	await _render_frames(3)
	await _frames(2)

	var orch := sc.hud_orchestrator
	var mounted_ok := orch != null and is_instance_valid(orch) \
		and orch.screens_host != null and orch.screens_host.get_tab_order().size() == 10 \
		and orch.calendar_hud != null and orch.notice_toast_bar != null \
		and orch.onboarding_overlay != null and orch.dev_console != null \
		and orch.is_all_upright() \
		and sc.hud != null and sc.hud.external_orchestrator_active and sc.hud.toast_bar.suppressed \
		and sc.pause_menu != null
	_ok("HUD", "world_hud_orchestrator_10_screens_mounted_and_upright", mounted_ok,
		"tabs=%d upright=%s ext_orch=%s" % [
			orch.screens_host.get_tab_order().size() if (orch != null and orch.screens_host != null) else 0,
			str(orch.is_all_upright() if orch != null else false),
			str(sc.hud.external_orchestrator_active if sc.hud != null else false),
		],
		"tabs=%d" % (orch.screens_host.get_tab_order().size() if (orch != null and orch.screens_host != null) else 0))

	# Zero-overlap geometry check across CalendarHud & NoticeToastBar (native viewport),
	# plus Draidor Market Slate, Status Card & OnboardingOverlay at 1600x900.
	var cal_r_nat := Rect2(orch.calendar_hud.position, orch.calendar_hud.size)
	var toast_stack: Control = orch.notice_toast_bar.get_node_or_null("ToastStack") as Control
	var toast_top_nat := (orch.notice_toast_bar.position.y + toast_stack.position.y) if toast_stack != null else 0.0
	# Overhaul HUD: the ambient calendar is hidden in the valley, so the toasts hang from the HUD frame's top
	# (32 du); they only drop below the calendar when the calendar is showing.
	var cal_showing := orch.calendar_hud.visible
	var cal_toast_ok := toast_stack != null and (
		(toast_top_nat >= cal_r_nat.end.y - 0.5) if cal_showing else (toast_top_nat >= 32.0 - 0.5))

	orch.viewport_h_override = 900
	if orch.onboarding_overlay != null:
		orch.onboarding_overlay.viewport_h_override = 900
		orch.onboarding_overlay._layout()
	orch._layout_hud()
	sc.hud._layout()
	await _render_frames(1)

	var rects := sc.hud.ambient_panel_rects()
	var compass_r: Rect2 = rects.get("compass_ribbon", Rect2())
	var vitals_r: Rect2 = rects.get("vitals_cluster", Rect2())
	var has_clutter := rects.has("status_card") or rects.has("market_board") or rects.has("hotkey_strip")
	var onboard_card: Control = orch.onboarding_overlay.get_node_or_null("OnboardingAnchor/OnboardingCard") as Control
	var onboard_r := Rect2(onboard_card.position, onboard_card.size) if (onboard_card != null and onboard_card.is_visible_in_tree()) else Rect2()
	var cal_r := Rect2(orch.calendar_hud.position, orch.calendar_hud.size)
	var no_overlap := cal_toast_ok \
		and (not has_clutter) \
		and (not compass_r.intersects(vitals_r)) \
		and ((not cal_showing) or (not compass_r.intersects(cal_r))) \
		and (not vitals_r.intersects(onboard_r)) \
		and ((not cal_showing) or (not vitals_r.intersects(cal_r)))
	_ok("HUD", "zero_overlap_diegetic_hud_onboarding_calendar_toasts", no_overlap,
		"compass=%s vitals=%s onboard=%s cal=%s toast_y=%.1f>=%.1f" % [str(compass_r), str(vitals_r), str(onboard_r), str(cal_r), toast_top_nat, cal_r_nat.end.y],
		"no_overlap=%s" % str(no_overlap))

	# Mutual suppression across ALL 4 modal sources: 10 PlayerScreens, DevConsole, ValleyPauseMenu, ValleyHUD Book/Worldline
	var screen_supp_ok := true
	for sid: StringName in [&"journal", &"inventory", &"map", &"market", &"crafting", &"chronicle", &"character", &"companions", &"council", &"crime"]:
		if not orch.open_screen(sid):
			screen_supp_ok = false
		if not orch.is_hud_suppressed() or not sc.hud.is_ambient_suppressed() or sc.player_ctrl.input_enabled:
			screen_supp_ok = false
	orch.close_screens()
	var restored_after_screens := (not orch.is_hud_suppressed()) and (not sc.hud.is_ambient_suppressed()) and sc.player_ctrl.input_enabled
	_ok("HUD", "all_10_player_screens_open_suppress_and_restore", screen_supp_ok and restored_after_screens,
		"all10=%s restored=%s" % [str(screen_supp_ok), str(restored_after_screens)],
		"10scr=%s" % str(screen_supp_ok and restored_after_screens))

	# DevConsole toggle via canonical `dev_console` InputMap action + live `tick 60` propagates to CalendarHud
	var tick_before := int(orch.calendar_hud.get_snapshot().get("tick", 0))
	var dc_open := orch.dispatch_input_event(_make_action_event(&"dev_console"))
	var dc_supp := dc_open and orch.is_dev_console_open() and sc.hud.is_ambient_suppressed() and (not sc.player_ctrl.input_enabled)
	var cmd_res := orch.dev_console.run_command("tick 60")
	var tick_after := int(orch.calendar_hud.get_snapshot().get("tick", 0))
	var dc_close := orch.dispatch_input_event(_make_action_event(&"menu_back"))
	var dc_restored := dc_close and (not orch.is_dev_console_open()) and (not sc.hud.is_ambient_suppressed()) and sc.player_ctrl.input_enabled
	_ok("HUD", "dev_console_action_toggle_tick_and_mutual_suppression",
		dc_supp and bool(cmd_res.get("ok", false)) and tick_after == tick_before + 60 and dc_restored,
		"tick %d->%d supp=%s restored=%s" % [tick_before, tick_after, str(dc_supp), str(dc_restored)],
		"dt=%d" % (tick_after - tick_before))

	# ValleyPauseMenu toggle via canonical `pause` / `menu_back` actions suppresses orchestrator + ValleyHUD + CaptionStrip
	orch.open_screen(&"journal")
	sc.pause_menu.open()
	await _render_frames(1)
	var pause_supp := sc.pause_menu.visible and paused and orch.is_pause_open() and (not orch.is_screens_open()) \
		and orch.is_hud_suppressed() and sc.hud.is_ambient_suppressed() and sc.caption_strip.suppressed and (not sc.player_ctrl.input_enabled)
	sc.pause_menu._unhandled_input(_make_action_event(&"menu_back"))
	await _render_frames(1)
	var pause_closed := (not sc.pause_menu.visible) and (not paused) and (not orch.is_pause_open()) \
		and (not orch.is_hud_suppressed()) and (not sc.hud.is_ambient_suppressed()) and (not sc.caption_strip.suppressed) and sc.player_ctrl.input_enabled
	_ok("HUD", "pause_menu_inputmap_toggle_and_mutual_suppression",
		pause_supp and pause_closed,
		"supp=%s closed=%s" % [str(pause_supp), str(pause_closed)],
		"pause=%s" % str(pause_supp and pause_closed))

	# Valley InputMap shortcut routing (ZERO raw keys!), as decided in docs/COMBAT_CONTROLS_AUDIT_SPEC.md 7.2 and
	# docs/UI_GODOT_AUDIT_SPEC.md section 7:
	# - W, Shift+W and B open nothing (the old chords are gone: they fired while sprinting forward);
	# - F8 is `open_worldline` for a player (WS4: the live Worldline page, opened and closed by the same key), and the
	#   `debug_worldline` divergence viewer only with --dev-shortcuts in a debug build;
	# - the chronicle book opens through the scene's action and the pause key closes it;
	# - there is no hints toggle (Stage 3), H is call_horse; F1 is Help, so the burn deed is
	#   `debug_deed_burn` (F2) and only with --dev-shortcuts; E at the forge works a smithy shift; E at the old market
	#   board does nothing (WS3: the stall's card sells grain).
	sc._dev_shortcuts = false
	sc._unhandled_input(_make_key_event("W", false, false))
	var plain_w_ignored := not sc.hud.is_any_overlay_open()
	sc._unhandled_input(_make_key_event("W", true, false))
	sc._unhandled_input(_make_key_event("B", false, false))
	plain_w_ignored = plain_w_ignored and not sc.hud.is_any_overlay_open()
	sc._unhandled_input(_make_key_event("F8", false, false))
	var player_f8_ledger: bool = sc.hud._ledger_modal != null and sc.hud._ledger_modal.visible \
		and (sc.hud._wl_modal == null or not sc.hud._wl_modal.visible)
	sc._unhandled_input(_make_key_event("F8", false, false))
	player_f8_ledger = player_f8_ledger and not sc.hud.is_any_overlay_open()
	plain_w_ignored = plain_w_ignored and player_f8_ledger
	sc._dev_shortcuts = true
	sc._unhandled_input(_make_key_event("W", true, false))
	plain_w_ignored = plain_w_ignored and not sc.hud.is_any_overlay_open()
	sc._unhandled_input(_make_key_event("F8", false, false))
	var shift_w_opened: bool = sc.hud._wl_modal != null and sc.hud._wl_modal.visible and (not orch.screens_host.input_enabled) and (not sc.player_ctrl.input_enabled)
	sc._unhandled_input(_make_key_event("F8", false, false))
	var f8_closed := (not sc.hud.is_any_overlay_open()) and orch.screens_host.input_enabled and sc.player_ctrl.input_enabled
	sc.action_toggle_book()
	var b_opened: bool = sc.hud._book_modal != null and sc.hud._book_modal.visible
	sc.pause_menu._unhandled_input(_make_action_event(&"pause"))
	var esc_closed_book := (not sc.hud.is_any_overlay_open()) and (not sc.pause_menu.visible) and sc.player_ctrl.input_enabled
	# Stage 3: there is no developer hints toggle any more (no action, no HUD flag); H is call_horse and opens nothing.
	sc._unhandled_input(_make_key_event("H", false, false))
	var hints_toggled := not InputMap.has_action(&"debug_toggle_hints") and not ("show_hints" in sc.hud) and not sc.hud.is_any_overlay_open()
	sc._dev_shortcuts = false
	sc._unhandled_input(_make_key_event("F1", false, false))
	sc._unhandled_input(_make_key_event("F2", false, false))
	var player_keys_burn_nothing := not bool(sc.session.get_structure_state().get("granary_burned", false))
	sc._dev_shortcuts = true
	sc._unhandled_input(_make_key_event("F2", false, false))
	var f1_burned := player_keys_burn_nothing and bool(sc.session.get_structure_state().get("granary_burned", false))
	sc._dev_shortcuts = false
	# The smithy's work is at the forge (prod-ui: the old green anchor offered it mid-square).
	sc.world.teleport_player(sc.player_actor, sc.world.smithy_pos + Vector3(0.0, 0.2, 5.0))
	var shifts_before := int(sc.session.surfaces.player_state(sc.local_slot).get("shifts_worked", 0))
	sc._unhandled_input(_make_action_event(&"interact"))
	load("res://tests/life/life_journey.gd").call(&"take_shift", sc)      # the smith asks first
	var shifts_after := int(sc.session.surfaces.player_state(sc.local_slot).get("shifts_worked", 0))
	sc.world.teleport_player(sc.player_actor, sc.world.world_pos(Vector3(sc.world.anchors.market_board)))
	var grain_before := int(sc.session.surfaces.player_state(sc.local_slot).get("inventory", {}).get(&"grain", 0))
	sc._unhandled_input(_make_action_event(&"interact"))
	var grain_after := int(sc.session.surfaces.player_state(sc.local_slot).get("inventory", {}).get(&"grain", 0))
	var input_ok := plain_w_ignored and shift_w_opened and f8_closed and b_opened and esc_closed_book \
		and hints_toggled and f1_burned and shifts_after == shifts_before + 1 and grain_after == grain_before
	_ok("INPUT", "zero_raw_key_inputmap_action_routing_verified", input_ok,
		"player_keys_open_nothing=%s dev_f8_opens=%s f8_closes=%s book=%s esc=%s ctrl_f1_hints=%s dev_f2_only_burns=%s E_shift=%d->%d E_grain=%d->%d" % [
			str(plain_w_ignored), str(shift_w_opened), str(f8_closed), str(b_opened),
			str(esc_closed_book), str(hints_toggled), str(f1_burned), shifts_before, shifts_after, grain_before, grain_after
		],
		"in=%s" % str(input_ok))

	sc.prepare_for_teardown()
	sc.queue_free()
	await _render_frames(4)
	await _frames(2)
	_ok("HUD", "section2_teardown_0_orphans", _orphan_count() == 0, "orphans=%d" % _orphan_count(), "orphans=%d" % _orphan_count())


# ================================================================== 3. AutosaveManager Rotating Ring (Sleep / Travel / Dungeon Entry) + QuickSave

func _test_3_autosave_rotating_ring_and_quicksave() -> void:
	print("-- 3. AutosaveManager Rotating Ring on Sleep / Travel / Dungeon Entry + Manual QuickSave/Load --")
	var tmp_saves := _make_temp_dir("auto_saves")
	var tmp_prefs := _make_temp_dir("auto_prefs")

	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = tmp_saves
	sc.prefs_dir = tmp_prefs
	sc.enable_autosave = true
	root.add_child(sc)
	await _render_frames(3)
	await _frames(2)

	# 1. Sleep trigger -> autosave_0.rlmsav
	var r_sleep := sc.action_rest_tavern()
	var p_sleep := String(r_sleep.get("path", ""))
	var v_sleep := SaveGame.validate_file(p_sleep) if p_sleep != "" else {"ok": false}

	# Verify min_gap coalescing defers an immediate second trigger without crashing or duplicating
	var r_deferred := sc.request_valley_autosave(AutosaveManager.TRIGGER_TRAVEL, "Too soon", true)
	var deferred_ok := bool(r_deferred.get("deferred", false)) and String(r_deferred.get("reason", "")) == "min_gap"

	# 2. Advance past min_gap -> Travel trigger -> autosave_1.rlmsav
	sc.autosave_manager.advance_clock(75.0)
	sc.action_cycle_hamlet()
	await _render_frames(2)
	var r_travel := sc.last_autosave_result.duplicate(false)
	var p_travel := String(r_travel.get("path", ""))
	var v_travel := SaveGame.validate_file(p_travel) if p_travel != "" else {"ok": false}

	# 3. Advance past min_gap -> Dungeon entry trigger -> autosave_2.rlmsav
	sc.autosave_manager.advance_clock(75.0)
	sc.action_toggle_dungeon()
	await _render_frames(2)
	var r_dung := sc.last_autosave_result.duplicate(false)
	var p_dung := String(r_dung.get("path", ""))
	var v_dung := SaveGame.validate_file(p_dung) if p_dung != "" else {"ok": false}

	var ring_ok := bool(r_sleep.get("saved", false)) and int(r_sleep.get("ring_index", -1)) == 0 and bool(v_sleep.get("ok", false)) \
		and deferred_ok \
		and bool(r_travel.get("saved", false)) and int(r_travel.get("ring_index", -1)) == 1 and bool(v_travel.get("ok", false)) \
		and bool(r_dung.get("saved", false)) and int(r_dung.get("ring_index", -1)) == 2 and bool(v_dung.get("ok", false)) \
		and p_sleep != p_travel and p_travel != p_dung
	_ok("AUTOSAVE", "rotating_autosave_ring_sleep_travel_dungeon_entry", ring_ok,
		"ring=[%s,%s,%s] deferred=%s" % [
			p_sleep.get_file(), p_travel.get_file(), p_dung.get_file(), str(deferred_ok)
		],
		"%s|%s|%s" % [p_sleep.get_file(), p_travel.get_file(), p_dung.get_file()])

	# Reload an autosave directly into a brand-new ValleySession to verify full Format-3 valley fidelity
	var s_reload := ValleySession.new()
	var ld_auto := s_reload.load_valley(p_travel)
	var reload_auto_ok := bool(ld_auto.get("ok", false)) \
		and String(s_reload.chronicle.call(&"state_hash")) == String(sc.session.chronicle.call(&"state_hash")) \
		and s_reload.active_settlement_id == sc.session.active_settlement_id
	_ok("AUTOSAVE", "autosave_file_reloads_bit_identically_into_valley_session", reload_auto_ok,
		"ok=%s setl=%d hash_eq=%s" % [
			str(bool(ld_auto.get("ok", false))),
			s_reload.active_settlement_id,
			str(String(s_reload.chronicle.call(&"state_hash")) == String(sc.session.chronicle.call(&"state_hash"))),
		],
		String(s_reload.chronicle.call(&"state_hash")).substr(0, 12) if s_reload.chronicle != null else "")

	# Manual QuickSave / QuickLoad alongside AutosaveManager (uses world_dir/quick.rlmsav when quick_save_base == "")
	sc.action_toggle_dungeon() # return to surface
	var saved_sid := sc.session.active_settlement_id
	var qs := sc.action_quick_save()
	var q_file := String(qs.get("path", "")).get_file()
	sc.action_cycle_hamlet()
	await _render_frames(2)
	var moved_sid := sc.session.active_settlement_id
	var ql := sc.action_quick_load()
	await _render_frames(2)
	var q_ok := bool(qs.get("ok", false)) and bool(ql.get("ok", false)) \
		and q_file == AutosaveManager.QUICK_FILENAME \
		and moved_sid != saved_sid and sc.session.active_settlement_id == saved_sid
	_ok("AUTOSAVE", "manual_quicksave_and_quickload_alongside_autosaves", q_ok,
		"file=%s sid %d->%d->%d" % [q_file, saved_sid, moved_sid, sc.session.active_settlement_id],
		"%s|%d" % [q_file, sc.session.active_settlement_id])

	sc.prepare_for_teardown()
	sc.queue_free()
	await _render_frames(4)
	await _frames(2)
	_ok("AUTOSAVE", "section3_teardown_0_orphans", _orphan_count() == 0, "orphans=%d" % _orphan_count(), "orphans=%d" % _orphan_count())


# ================================================================== 4. RealmLauncher -> LivingValley -> return_to_menu() (0 Orphans / 0 Leaks)

func _test_4_launcher_valley_roundtrip_zero_orphans() -> void:
	print("-- 4. RealmLauncher -> start_world({scene: valley}) -> live LivingValley -> return_to_menu() (0 orphans) --")
	var tmp_saves := _make_temp_dir("launcher_saves")
	var tmp_prefs := _make_temp_dir("launcher_prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE)
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(2)

	var started: Array[String] = []
	var returned: Array[String] = []
	launcher.world_started.connect(func(sid: String, _w: Node, _cfg: Dictionary) -> void: started.append(sid))
	launcher.returned_to_menu.connect(func(prev: String) -> void: returned.append(prev))

	launcher.menu_node.start_world.emit({"scene": "valley", "slot": 0})
	await _render_frames(4)
	await _frames(4)

	var valley_node: LivingValley = launcher.active_world as LivingValley
	var mm_btn: Button = valley_node.pause_menu.find_child("MainMenuButton", true, false) as Button if (valley_node != null and valley_node.pause_menu != null) else null
	var live_ok := valley_node != null and is_instance_valid(valley_node) \
		and launcher.active_scene_id == RealmLauncher.SCENE_VALLEY \
		and started == ["valley"] \
		and (not launcher.menu_node.visible) \
		and valley_node.sound_bank != null and valley_node.audio_bridge != null \
		and valley_node.caption_strip != null and valley_node.hud_orchestrator != null \
		and valley_node.autosave_manager != null \
		and valley_node.can_return_to_menu() and mm_btn != null
	_ok("LAUNCHER", "start_world_valley_mounts_full_stack_with_menu_return", live_ok,
		"scene=%s stack_ok=%s btn=%s" % [launcher.active_scene_id, str(live_ok), str(mm_btn != null)],
		"scene=%s" % launcher.active_scene_id)

	# Trigger a real autosave + quicksave inside LivingValley, then open PauseMenu & return_to_menu()!
	if valley_node != null:
		valley_node.action_rest_tavern()
		valley_node.action_quick_save()
		valley_node.pause_menu.open()
		await _render_frames(1)

	var ret_res := launcher.return_to_menu()
	await _render_frames(5)
	await _frames(3)

	var orphans_after_return := _orphan_count()
	var lpf_after_return := _lpf_effect_count()
	var saves_discovered := launcher.menu_node.discovered_saves.size() if launcher.menu_node != null else -1
	var roundtrip_ok := bool(ret_res.get("ok", false)) \
		and (not paused) \
		and launcher.active_world == null \
		and launcher.active_scene_id == RealmLauncher.SCENE_MENU \
		and returned == ["valley"] \
		and launcher.menu_node.visible \
		and launcher.menu_node.current_screen == MainMenu.SCREEN_TITLE \
		and saves_discovered >= 2 \
		and orphans_after_return == 0 \
		and lpf_after_return == 0
	_ok("LAUNCHER", "return_to_menu_tears_down_valley_with_0_orphans_and_discovers_saves", roundtrip_ok,
		"saves=%d orphans=%d lpf=%d paused=%s" % [saves_discovered, orphans_after_return, lpf_after_return, str(paused)],
		"saves=%d|orphans=%d" % [saves_discovered, orphans_after_return])

	launcher.queue_free()
	await _render_frames(4)
	await _frames(2)
	var orphans_after_launcher := _orphan_count()
	_ok("LAUNCHER", "launcher_teardown_0_orphans", orphans_after_launcher == 0,
		"orphans=%d" % orphans_after_launcher, "orphans=%d" % orphans_after_launcher)
