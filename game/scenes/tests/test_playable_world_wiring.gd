extends SceneTree
## Step 6e Playable Inn & Hamlet Full-Stack Wiring Integration Verification Suite.
##
## Verifies live end-to-end mounting, signal routing, mutual suppression, Format-3 saves,
## swimming/needs, audio playback, and 0-orphan teardown across BOTH playable scenes:
##   1. Live `InnEvening` (`res://scenes/inn/inn_evening.tscn`):
##        - `SoundBank` + `WorldAudioBridge` + `CaptionStrip` (slot 0, ClientPrefsStore synced)
##        - Real sword swing + Flame spell cast -> acoustically non-silent SoundBank cues
##        - Live bark caption routed cleanly to slot-0 CaptionStrip (slot-1 isolated)
##        - `WorldHudOrchestrator` (all 10 Player Screens + CalendarHud + NoticeToastBar +
##          OnboardingOverlay + DevConsole), mutual suppression with DialoguePanel & PauseMenu
##        - `AutosaveManager` via canonical InputMap `quick_save` / `quick_load` writing &
##          restoring a validated Format-3 `.rlmsav` snapshot (0 raw KEY_*)
##        - Clean `_exit_tree()` teardown -> 0 orphan nodes
##   2. Live `HamletDemo` (`res://scenes/hamlet/hamlet_demo.tscn`):
##        - `SoundBank` + `WorldAudioBridge` (biome ambience + footsteps/swim) + `CaptionStrip`
##        - `SwimController` + `NeedsSim` (`wet_cold`) attached to player RigActor, responding
##          live to a water volume (water_splash cue + wetness rise)
##        - `WorldHudOrchestrator` (10 screens + CalendarHud + DevConsole) with mutual
##          suppression against `HamletPauseMenu`
##        - Clean `_exit_tree()` teardown -> 0 orphan nodes
##   3. Static hygiene across `inn_evening.gd` & `hamlet_demo.gd`: 0 raw KEY_*/MOUSE_BUTTON_*,
##      0 player singletons, 0 raw RNG, 0 var_to_bytes/store_var.
##
## Run headless TWICE to verify determinism & zero leaks:
##   Godot --headless --fixed-fps 60 --path game --script res://scenes/tests/test_playable_world_wiring.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"
const HAMLET_SCENE := "res://scenes/hamlet/hamlet_demo.tscn"

var _passed := 0
var _failed := 0
var _tmp_dirs: Array[String] = []
var _digest: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, label: String, detail: Variant = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	var suffix := (" " + str(detail)) if str(detail) != "" else ""
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, suffix])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_action_event(action: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	ev.strength = 1.0
	return ev


func _stream_is_non_silent(stream: AudioStream) -> bool:
	if stream == null:
		return false
	if stream is AudioStreamWAV:
		var st := ProceduralFoley.inspect_pcm(stream as AudioStreamWAV)
		return (
			int(st["samples"]) >= 256
			and not bool(st["has_nan"])
			and not bool(st["clipped"])
			and float(st["rms"]) >= 0.003
			and float(st["peak_abs"]) >= 0.05
		)
	if stream is AudioStreamMP3:
		return not (stream as AudioStreamMP3).data.is_empty()
	if stream is AudioStreamOggVorbis:
		return stream.get_length() > 0.05
	return stream.get_length() > 0.05


func _find_receipts(log: Array[Dictionary], category: StringName, resolved_prefix: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Dictionary in log:
		if d.get("category", &"") != category:
			continue
		if resolved_prefix != "" and not String(d.get("resolved_name", &"")).begins_with(resolved_prefix):
			continue
		out.append(d)
	return out


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_step6e_world_wiring_" + tag)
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


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== STEP 6E PLAYABLE INN & HAMLET FULL-STACK WIRING SUITE ===")

	await _test_inn_full_stack_wiring()
	await _test_hamlet_full_stack_wiring()
	_test_static_hygiene()

	_cleanup_temps()
	await _render_frames(3)
	await _frames(2)

	var final_orphans := _orphan_count()
	_ok(final_orphans == 0, "Zero orphan nodes remaining at suite exit", "orphans=%d" % final_orphans)

	var digest_hex := RealmRng.hash_variant(_digest)
	print("PLAYABLE WORLD WIRING SUITE %s %d/%d" % ["PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed])
	print("DETERMINISM_DIGEST=%s" % digest_hex)
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. Live InnEvening Full-Stack Wiring
# ==============================================================================

func _test_inn_full_stack_wiring() -> void:
	print("== 1. Live InnEvening: AudioBridge + SoundBank + CaptionStrip + WorldHudOrchestrator + AutosaveManager")
	var tmp_saves := _make_temp_dir("inn_saves")

	var sc: Node = load(INN_SCENE).instantiate()
	sc.set("saves_root", tmp_saves)
	sc.set("world_id", "step6e_inn_wiring")
	sc.set("auto_save_timer_enabled", false)
	root.add_child(sc)
	await _frames(25)
	await _render_frames(2)

	var bank: SoundBank = sc.get("sound_bank") as SoundBank
	var bridge: WorldAudioBridge = sc.get("audio_bridge") as WorldAudioBridge
	var strip: CaptionStrip = sc.get("caption_strip") as CaptionStrip
	var whud: WorldHudOrchestrator = sc.get("world_hud") as WorldHudOrchestrator
	var autosave: AutosaveManager = sc.get("autosave_manager") as AutosaveManager
	var gs: GameSession = sc.get("game_session") as GameSession
	var b = sc.get("bubble")
	var pc: PlayerController = sc.get("pc") as PlayerController
	var a: RigActor = pc.actor if pc != null else null

	var counts: Dictionary = bridge.attached_counts() if bridge != null else {}
	_ok(
		bank != null and bank.entry_count() >= 100
		and bridge != null and bridge.sound_bank == bank
		and int(counts.get("actors", 0)) >= 2
		and int(counts.get("magic", 0)) == 1
		and int(counts.get("matter_watch", 0)) == 1
		and int(counts.get("caption_strips", 0)) == 1
		and strip != null and strip.player_slot == 0 and strip.all_controls_upright() and strip.all_controls_non_focus_stealing(),
		"InnEvening boots with SoundBank, WorldAudioBridge (actor+NPCs+Magic+MatterWatch), and CaptionStrip(slot 0)",
		"entries=%d counts=%s" % [bank.entry_count() if bank != null else 0, str(counts)]
	)

	var cal_snap: Dictionary = whud.calendar_hud.get_snapshot() if (whud != null and whud.calendar_hud != null) else {}
	_ok(
		whud != null and whud.player_slot == 0
		and whud.screens_host != null and whud.screens_host.get_tab_order().size() == 10
		and whud.calendar_hud != null and String(cal_snap.get("place_name", "")) == "The Sunken Flagon" and String(cal_snap.get("ui_place_text", "")) == "The Sunken Flagon"
		and whud.notice_toast_bar != null
		and whud.onboarding_overlay != null and not whud.onboarding_overlay.is_effectively_visible(0)
		and whud.dev_console != null
		and whud.is_all_upright()
		and autosave != null and gs != null,
		"InnEvening mounts WorldHudOrchestrator (10 screens + CalendarHud + Onboarding auto-suppressed + DevConsole) + AutosaveManager",
		"tabs=%d place='%s'" % [whud.screens_host.get_tab_order().size() if whud != null else 0, String(cal_snap.get("place_name", ""))]
	)

	# 1A. Live sword swing -> non-silent SoundBank wpn_swing_blade cue!
	bridge.clear_event_log()
	sc.send(&"attack_press", {"dir": &"auto"})
	await _frames(3)
	sc.send(&"attack_release")
	await _frames(35)
	var swings := _find_receipts(bridge.event_log(), &"swing", "wpn_swing_blade")
	var swing_ok := not swings.is_empty() and bool(swings[0].get("ok", false)) and _stream_is_non_silent(swings[0].get("stream", null) as AudioStream)
	_ok(swing_ok, "Live player sword swing fires non-silent SoundBank cue (wpn_swing_blade)",
		"count=%d cue=%s" % [swings.size(), String(swings[0].get("resolved_name", "")) if not swings.is_empty() else "none"])

	# 1B. Live Flame spell cast -> non-silent SoundBank spell_heat_cast & spell_heat_impact cues!
	bridge.clear_event_log()
	var cast_pt := a.global_position + Vector3(0.0, 0.8, 3.0)
	sc.send(&"cast", {"spell": "ember_dart", "point": cast_pt})
	await _frames(60)
	var casts := _find_receipts(bridge.event_log(), &"spell_cast", "spell_heat_cast")
	var impacts := _find_receipts(bridge.event_log(), &"spell_impact", "spell_heat_impact")
	var cast_ok := not casts.is_empty() and bool(casts[0].get("ok", false)) and _stream_is_non_silent(casts[0].get("stream", null) as AudioStream)
	var impact_ok := not impacts.is_empty() and bool(impacts[0].get("ok", false)) and _stream_is_non_silent(impacts[0].get("stream", null) as AudioStream)
	_ok(cast_ok and impact_ok, "Live Flame cast fires non-silent SoundBank cues (spell_heat_cast + spell_heat_impact)",
		"cast=%d impact=%d" % [casts.size(), impacts.size()])

	# 1C. CaptionStrip live per-slot routing (slot 0 shown, slot 1 ignored)
	strip.clear_captions()
	bank.emit_bark_caption(0, &"bark_marta", "Mind the hearth-sparks.", "Marta", SoundBank.BUS_VOICE)
	bank.emit_bark_caption(1, &"bark_other", "Slot 1 only line.", "Harl", SoundBank.BUS_VOICE)
	var caps_0 := strip.active_caption_texts()
	_ok(strip.visible_caption_count() == 1 and caps_0.size() == 1 and caps_0[0].contains("Mind the hearth-sparks."),
		"CaptionStrip displays slot-0 bark caption while isolating slot-1 captions", caps_0)

	# 1D. Stand facing Marta so interact prompt is visible; test all 10 Player Screens + DevConsole suppression & restore!
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	a.global_position = marta.global_position + Vector3(-1.8, 0.1, -1.0)
	a.velocity = Vector3.ZERO
	b.teleported(a)
	await _frames(4)
	var to_m := marta.global_position + Vector3(0, 1.3, 0) - (a.global_position + Vector3(0, 1.55, 0))
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await _frames(6)
	await _render_frames(2)

	var prompt: Label = sc.hud.get("_prompt")
	var cross: Control = sc.hud.get("_cross")
	_ok(prompt.visible and prompt.text.contains("Marta") and cross.visible and pc.input_enabled,
		"Before opening screens, Marta interact prompt, crosshair, and player input are active",
		"'%s'" % prompt.text)

	# Open all 10 screens cleanly via canonical InputMap actions!
	var all_ten_ok := true
	var screen_actions: Array = [
		[&"open_journal", &"journal"],
		[&"open_inventory", &"inventory"],
		[&"open_map", &"map"],
		[&"open_market", &"market"],
		[&"open_crafting", &"crafting"],
		[&"open_chronicle", &"chronicle"],
		[&"open_character", &"character"],
		[&"open_companions", &"companions"],
		[&"open_council", &"council"],
		[&"open_crime", &"crime"],
	]
	for pair: Array in screen_actions:
		var act: StringName = pair[0]
		var expected_sid: StringName = pair[1]
		var handled := whud.dispatch_input_event(_make_action_event(act))
		await _render_frames(1)
		if not handled or not whud.is_screens_open() or whud.screens_host.active_screen_id() != expected_sid:
			all_ten_ok = false
			print("    [SCREEN FAIL] act=%s expected=%s got=%s" % [String(act), String(expected_sid), String(whud.screens_host.active_screen_id())])
		if prompt.visible or cross.visible or pc.input_enabled or not whud.is_hud_suppressed() or not strip.suppressed:
			all_ten_ok = false
			print("    [SUPP FAIL] screen=%s prompt=%s cross=%s input=%s" % [String(expected_sid), prompt.visible, cross.visible, pc.input_enabled])
	_ok(all_ten_ok, "All 10 Player Screens open via InputMap actions and cleanly suppress prompt, crosshair, captions & input")

	# Close screens via canonical `menu_back` -> prompts, crosshair, captions, and input immediately restore!
	whud.dispatch_input_event(_make_action_event(&"menu_back"))
	await _render_frames(2)
	_ok(not whud.is_screens_open() and not whud.is_hud_suppressed() and prompt.visible and prompt.text.contains("Marta") and cross.visible and pc.input_enabled and not strip.suppressed,
		"Closing PlayerScreens via menu_back restores Marta prompt, crosshair, captions, and input",
		"'%s'" % prompt.text)

	# Open DevConsole via canonical `dev_console` action -> suppresses prompts, runs command, closes on `menu_back`!
	var con_open := whud.dispatch_input_event(_make_action_event(&"dev_console"))
	await _render_frames(2)
	var con_cmd_res: Dictionary = whud.dev_console.run_command("status")
	var con_suppressed_ok := con_open and whud.is_dev_console_open() and not prompt.visible and not cross.visible and not pc.input_enabled and whud.is_hud_suppressed() and bool(con_cmd_res.get("ok", false))
	whud.dispatch_input_event(_make_action_event(&"menu_back"))
	await _render_frames(2)
	var con_restored_ok := not whud.is_dev_console_open() and not whud.is_hud_suppressed() and prompt.visible and prompt.text.contains("Marta") and cross.visible and pc.input_enabled
	_ok(con_suppressed_ok and con_restored_ok, "DevConsole opens via dev_console action, suppresses prompts, runs 'status', and restores on menu_back")

	# Mutual suppression with DialoguePanel and PauseMenu
	whud.open_screen(&"journal")
	await _render_frames(1)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await _frames(6)
	await _render_frames(2)
	var dlg_closed_screen: bool = bool(sc.panel.visible) and whud.is_dialogue_open() and not whud.is_screens_open() and not whud.open_screen(&"inventory")
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await _frames(2)
	sc.panel.close()
	await _render_frames(2)
	whud.open_screen(&"inventory")
	await _render_frames(1)
	sc.menu.open()
	await _render_frames(1)
	var pause_closed_screen: bool = bool(sc.menu.visible) and whud.is_pause_open() and not whud.is_screens_open() and not prompt.visible and not cross.visible
	sc.menu.close()
	await _render_frames(2)
	var post_pause_ok: bool = not bool(sc.menu.visible) and not whud.is_pause_open() and prompt.visible and prompt.text.contains("Marta") and cross.visible
	_ok(dlg_closed_screen and pause_closed_screen and post_pause_ok,
		"Mutual suppression between WorldHudOrchestrator, DialoguePanel, and PauseMenu holds end-to-end")

	# 1E. Live Format-3 `.rlmsav` Quicksave / Quickload via InputMap (`quick_save` / `quick_load`)!
	var saved_pos := a.global_position
	var saved_tick := int(b.store.tick)
	sc.set("spell", 2)
	a.vitals.hp = 88.0
	sc._unhandled_input(_make_action_event(&"quick_save"))
	var qs_res: Dictionary = sc.get("last_quicksave_result")
	var qs_path := String(qs_res.get("path", ""))
	var val_res: Dictionary = SaveGame.validate_file(qs_path) if qs_path != "" else {"ok": false}
	var env_hdr: Dictionary = (val_res.get("envelope", {}) as Dictionary).get("header", {})
	var env_chunks: Dictionary = (val_res.get("envelope", {}) as Dictionary).get("chunks_by_tag", {})
	_ok(
		bool(qs_res.get("ok", false)) and bool(qs_res.get("saved", false))
		and FileAccess.file_exists(qs_path)
		and bool(val_res.get("ok", false))
		and int((val_res.get("envelope", {}) as Dictionary).get("format_version", 0)) == SaveGame.FORMAT_VERSION
		and env_chunks.has("BUBL") and env_chunks.has("PLYR"),
		"InputMap `quick_save` writes a validated Format-3 .rlmsav snapshot (BUBL + PLYR chunks)",
		"path=%s kind=%s" % [qs_path.get_file(), str(env_hdr.get("save_kind", -1))]
	)

	# Mutate live inn state, then restore via canonical `quick_load` InputMap action!
	sc.set("spell", 0)
	a.vitals.hp = 35.0
	b.store.tick = saved_tick + 75
	a.global_position = saved_pos + Vector3(1.5, 0.0, 0.5)
	sc._unhandled_input(_make_action_event(&"quick_load"))
	var ql_res: Dictionary = sc.get("last_quickload_result")
	var restored_ok := (
		bool(ql_res.get("ok", false))
		and int(sc.get("spell")) == 2
		and is_equal_approx(a.vitals.hp, 88.0)
		and int(b.store.tick) == saved_tick
		and a.global_position.distance_to(saved_pos) < 0.05
	)
	_ok(restored_ok, "InputMap `quick_load` restores Format-3 .rlmsav inn state (position, spell, hp, tick)",
		"spell=%d hp=%.1f tick=%d/%d dist=%.3f" % [int(sc.get("spell")), a.vitals.hp, int(b.store.tick), saved_tick, a.global_position.distance_to(saved_pos)])

	_digest["inn"] = {
		"bank_entries": bank.entry_count(),
		"swing_cue": String(swings[0].get("resolved_name", "")) if not swings.is_empty() else "",
		"cast_cue": String(casts[0].get("resolved_name", "")) if not casts.is_empty() else "",
		"impact_cue": String(impacts[0].get("resolved_name", "")) if not impacts.is_empty() else "",
		"all_ten_screens": all_ten_ok,
		"quicksave_format": int((val_res.get("envelope", {}) as Dictionary).get("format_version", 0)),
		"quickload_restored": restored_ok,
	}

	# 1F. Clean teardown -> 0 orphan nodes!
	sc.queue_free()
	await _render_frames(4)
	await _frames(2)
	var inn_orphans := _orphan_count()
	_ok(inn_orphans == 0, "InnEvening clean teardown leaves 0 orphan nodes", "orphans=%d" % inn_orphans)
	_digest["inn_orphans"] = inn_orphans


# ==============================================================================
# 2. Live HamletDemo Full-Stack Wiring
# ==============================================================================

func _test_hamlet_full_stack_wiring() -> void:
	print("== 2. Live HamletDemo: AudioBridge + Biome Ambience + SwimController + NeedsSim + WorldHudOrchestrator")
	var hd: Node = load(HAMLET_SCENE).instantiate()
	hd.set("build_visual_meshes", false)
	root.add_child(hd)
	await _frames(10)
	await _render_frames(2)

	var bank: SoundBank = hd.get("sound_bank") as SoundBank
	var bridge: WorldAudioBridge = hd.get("audio_bridge") as WorldAudioBridge
	var strip: CaptionStrip = hd.get("caption_strip") as CaptionStrip
	var whud: WorldHudOrchestrator = hd.get("world_hud") as WorldHudOrchestrator
	var pmenu: CanvasLayer = hd.get("pause_menu") as CanvasLayer
	var swim: SwimController = hd.get("swim_controller") as SwimController
	var needs: NeedsSim = hd.get("needs_sim") as NeedsSim
	var actor: RigActor = hd.get("player_actor") as RigActor
	var pctrl: PlayerController = hd.get("player_ctrl") as PlayerController
	var world_n: HamletWorld = hd.get("world") as HamletWorld

	var counts: Dictionary = bridge.attached_counts() if bridge != null else {}
	var amb_cue: StringName = bridge.current_ambience_cue() if bridge != null else &""
	_ok(
		bank != null and bridge != null and strip != null
		and int(counts.get("actors", 0)) >= 1
		and int(counts.get("swim", 0)) == 1
		and int(counts.get("caption_strips", 0)) == 1
		and amb_cue != &""
		and swim != null and actor != null and actor.swim_controller == swim
		and needs != null and needs.mode == NeedsSim.MODE_WET_COLD,
		"HamletDemo boots with SoundBank, WorldAudioBridge (ambience+actor+swim), CaptionStrip, SwimController & NeedsSim",
		"amb=%s counts=%s" % [String(amb_cue), str(counts)]
	)

	var cal_snap: Dictionary = whud.calendar_hud.get_snapshot() if (whud != null and whud.calendar_hud != null) else {}
	_ok(
		whud != null and whud.player_slot == 0
		and whud.screens_host != null and whud.screens_host.get_tab_order().size() == 10
		and whud.calendar_hud != null and String(cal_snap.get("place_name", "")) != "" and String(cal_snap.get("place_name", "")) == String(hd.get("place_name")) and String(cal_snap.get("ui_place_text", "")) == String(hd.get("place_name"))
		and whud.dev_console != null
		and whud.is_all_upright()
		and pmenu != null,
		"HamletDemo mounts WorldHudOrchestrator (10 screens + CalendarHud + DevConsole) + HamletPauseMenu",
		"place='%s' tabs=%d" % [String(cal_snap.get("place_name", "")), whud.screens_host.get_tab_order().size() if whud != null else 0]
	)

	# 2A. Live SwimController + NeedsSim + WorldAudioBridge water splash when water volume is present!
	bridge.clear_event_log()
	var pv := world_n.vox(actor.global_position)
	var cx := floori(pv.x)
	var cz := floori(pv.z)
	var surface_vox := pv.y + 18.0
	hd.call(&"register_water_volume", cx - 12, cz - 12, cx + 12, cz + 12, surface_vox)
	await _frames(15)
	var sw_st := swim.state_of(0)
	var nd_st := needs.state_of(0)
	var splashes := _find_receipts(bridge.event_log(), &"water_enter", "water_splash")
	var splash_ok := not splashes.is_empty() and _stream_is_non_silent(splashes[0].get("stream", null) as AudioStream)
	_ok(
		bool(sw_st.get("in_water", false)) and actor.in_water
		and float(nd_st.get("wetness", 0.0)) > 5.0
		and splash_ok,
		"HamletDemo live water volume triggers SwimController, NeedsSim wetness rise, and non-silent water_splash audio",
		"in_water=%s wet=%.1f splash=%d" % [str(sw_st.get("in_water", false)), float(nd_st.get("wetness", 0.0)), splashes.size()]
	)

	# 2B. Live PlayerScreens + DevConsole + mutual suppression with HamletPauseMenu & DemoHUD!
	var hud_panel: Control = hd.get("_hud_panel") as Control
	var before_hud_vis := hud_panel != null and hud_panel.visible
	whud.dispatch_input_event(_make_action_event(&"open_journal"))
	await _render_frames(1)
	var j_ok := whud.is_screens_open() and whud.screens_host.active_screen_id() == &"journal" and not hud_panel.visible and not pctrl.input_enabled
	whud.dispatch_input_event(_make_action_event(&"open_inventory"))
	await _render_frames(1)
	var i_ok := whud.is_screens_open() and whud.screens_host.active_screen_id() == &"inventory" and not hud_panel.visible and not pctrl.input_enabled
	whud.dispatch_input_event(_make_action_event(&"dev_console"))
	await _render_frames(1)
	var c_ok := whud.is_dev_console_open() and not whud.is_screens_open() and not hud_panel.visible and not pctrl.input_enabled
	whud.dispatch_input_event(_make_action_event(&"menu_back"))
	await _render_frames(1)
	var restored_ok := not whud.is_any_modal_open() and hud_panel.visible and pctrl.input_enabled
	_ok(before_hud_vis and j_ok and i_ok and c_ok and restored_ok,
		"HamletDemo opens Journal/Inventory/DevConsole via InputMap, suppresses DemoHUD & input, and restores cleanly")

	# Mutual suppression with HamletPauseMenu
	whud.open_screen(&"map")
	await _render_frames(1)
	pmenu.call(&"open")
	await _render_frames(1)
	var pm_ok := pmenu.visible and whud.is_pause_open() and not whud.is_screens_open() and not hud_panel.visible
	pmenu.call(&"close", false)
	await _render_frames(1)
	var pm_restored := not pmenu.visible and not whud.is_pause_open() and hud_panel.visible and pctrl.input_enabled
	_ok(pm_ok and pm_restored, "HamletDemo mutual suppression with HamletPauseMenu closes screens and restores cleanly")

	_digest["hamlet"] = {
		"settlement": String(hd.get("settlement_name")),
		"ambience_cue": String(amb_cue),
		"in_water": bool(sw_st.get("in_water", false)),
		"splash_ok": splash_ok,
		"screens_and_pause_ok": before_hud_vis and j_ok and i_ok and c_ok and restored_ok and pm_ok and pm_restored,
	}

	# 2C. Clean teardown -> 0 orphan nodes!
	hd.queue_free()
	await _render_frames(4)
	await _frames(2)
	var hamlet_orphans := _orphan_count()
	_ok(hamlet_orphans == 0, "HamletDemo clean teardown leaves 0 orphan nodes", "orphans=%d" % hamlet_orphans)
	_digest["hamlet_orphans"] = hamlet_orphans


# ==============================================================================
# 3. Static Hygiene Verification (0 Raw KEY_*, 0 Player Singletons, 0 Raw RNG)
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


func _test_static_hygiene() -> void:
	print("== 3. Static hygiene: 0 raw KEY_*/MOUSE_BUTTON_*, 0 player singletons, 0 raw RNG, 0 var_to_bytes")
	var re_raw_key := RegEx.new()
	re_raw_key.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
	var re_rng := RegEx.new()
	re_rng.compile(r"\b(randf|randi|randf_range|randi_range|randomize)\s*\(")
	var re_ser := RegEx.new()
	re_ser.compile(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(")
	var singleton_patterns: Array[String] = [
		r"static var (the_)?player ",
		r"static var (local_)?(player|controller)s?\s*[:=]",
		r"static var player_\w+",
		r"/root/(Player|player)",
		r'get_first_node_in_group\(&?"player"\)',
		r'add_to_group\(&?"player"\)',
		r"PlayerController\.(instance|current|singleton)",
		r'Engine\.(register|get)_singleton\(&?"Player',
	]
	var singleton_regs: Array[RegEx] = []
	for pat: String in singleton_patterns:
		var rx := RegEx.new()
		rx.compile(pat)
		singleton_regs.append(rx)

	var raw_hits := 0
	var rng_hits := 0
	var ser_hits := 0
	var singleton_hits := 0
	for res_p: String in ["res://scenes/inn/inn_evening.gd", "res://scenes/hamlet/hamlet_demo.gd"]:
		var abs_p := ProjectSettings.globalize_path(res_p)
		var stripped := _strip_comments_and_strings(FileAccess.get_file_as_string(abs_p))
		for line: String in stripped.split("\n"):
			if re_raw_key.search(line) != null:
				raw_hits += 1
			if re_rng.search(line) != null:
				rng_hits += 1
			if re_ser.search(line) != null:
				ser_hits += 1
			for rx: RegEx in singleton_regs:
				if rx.search(line) != null:
					singleton_hits += 1

	_ok(raw_hits == 0, "0 raw KEY_*/MOUSE_BUTTON_* matches in inn_evening.gd & hamlet_demo.gd", "hits=%d" % raw_hits)
	_ok(singleton_hits == 0, "0 player singleton patterns in inn_evening.gd & hamlet_demo.gd", "hits=%d" % singleton_hits)
	_ok(rng_hits == 0, "0 raw RNG calls in inn_evening.gd & hamlet_demo.gd", "hits=%d" % rng_hits)
	_ok(ser_hits == 0, "0 var_to_bytes / store_var calls in inn_evening.gd & hamlet_demo.gd", "hits=%d" % ser_hits)
	_digest["hygiene"] = {"raw_hits": raw_hits, "singleton_hits": singleton_hits, "rng_hits": rng_hits, "ser_hits": ser_hits}
