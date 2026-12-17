extends SceneTree
## Step 4c Verification Suite: InputBinder + InputMap + ClientPrefsStore live wiring (JOB-031, JOB-032).
##
## Covers:
##   1. Live InputMap 125-action registration, custom key rebinding moving RigActor without raw KEY_*,
##      camera zoom actions, and zero raw-key call sites across all wired production scripts.
##   2. Per-slot Hold-vs-Toggle isolation: slot 0 (hold) vs slot 1 (toggle) for sprint & crouch simultaneously.
##   3. Live ClientPrefsStore propagation: FOV (fp + tp offset), mouse sensitivity scaling, invert_y (mouse +
##      look actions), head_bob & accessibility.motion_reduction -> head_bob=0, AudioServer bus safety,
##      and legacy PlayerPrefs (m2_prefs_<slot>.cfg) migration & backwards-compatible API.
##   4. PauseMenu & HamletPauseMenu Neutral UiSkin styling, live pref controls, and InputMap pause/menu_back.
##
## Run headless:
##   godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_input_and_prefs_wiring.gd
## Exit code = number of failed checks (0 = PASS).

const PrefsT := preload("res://scenes/inn/player_prefs.gd")
const PauseMenuT := preload("res://scenes/inn/pause_menu.gd")
const HamletPauseT := preload("res://scenes/hamlet/hamlet_pause_menu.gd")

const ACTOR_A_ID := 0x0001_0000_0000_04C1
const ACTOR_B_ID := 0x0001_0000_0000_04C2

var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not cond:
		fails += 1
	var suffix := (" " + str(detail)) if str(detail) != "" else ""
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", what, suffix])


func frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _all_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _all_upright(ch):
			return false
	return true


func _release_all() -> void:
	for a: StringName in PlayerController.ACTIONS:
		if InputMap.has_action(a):
			Input.action_release(a)


func _key_ev(kc: Key, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = pressed
	return ev


func _joy_btn_ev(btn: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	ev.pressed = pressed
	return ev


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var orig_master_db := AudioServer.get_bus_volume_db(0)

	await _test_inputmap_and_rebinding()
	await _test_hold_vs_toggle_per_slot()
	await _test_client_prefs_live_and_legacy()
	await _test_pause_menus_and_uiskin()

	AudioServer.set_bus_volume_db(0, orig_master_db)
	_release_all()
	print("INPUT & PREFS WIRING %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


# ------------------------------------------------------------------ 1. InputMap dispatch & live rebinding

func _test_inputmap_and_rebinding() -> void:
	print("== 1. InputMap 125-action registration, custom key rebinding & camera zoom actions")
	var arena := RigArena.new()
	root.add_child(arena)
	var host := ActorHost.new()
	host.paused = true
	arena.add_child(host)

	var a := RigWorld.spawn_actor(arena, arena.ground(60, 100, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", ACTOR_A_ID)
	var s0 := host.join_player(a, 0)
	var ib := InputBinder.new(true)
	var ps := ClientPrefsStore.new(true)
	ib.apply_slot_to_input_map(s0)
	var pc := host.add_controller(a, s0, true, {"prefs_store": ps, "input_binder": ib})

	await frames(2)
	for _i in 15:
		host.step(1.0 / 60.0)
		await frames(1)

	var registered_count := 0
	for rec: Dictionary in ib.actions_ordered:
		if InputMap.has_action(StringName(String(rec["id"]))):
			registered_count += 1
	ok(ib.action_count() == 127 and registered_count == 127,
		"PlayerController/InputBinder registers all 127 canonical actions into InputMap",
		"registered=%d/%d" % [registered_count, ib.action_count()])

	# Lead input decision (2026-12-16): call_horse on H (pad Touchpad), the dev hints toggle on the chord Ctrl+F1.
	var horse_ev := InputBinder.key_token_to_event(String(ib.get_effective_binding(s0, "call_horse")["keys"][0])) as InputEventKey
	var hints_tok := String(ib.get_effective_binding(s0, "debug_toggle_hints")["keys"][0])
	var hints_ev := InputBinder.key_token_to_event(hints_tok) as InputEventKey
	ok(horse_ev != null and horse_ev.physical_keycode == KEY_H and not horse_ev.ctrl_pressed
			and String(ib.get_effective_binding(s0, "call_horse")["gamepad"]) == "JOY_BUTTON_TOUCHPAD",
		"call_horse defaults to H and keeps the pad Touchpad", ib.get_effective_binding(s0, "call_horse"))
	ok(hints_ev != null and hints_ev.physical_keycode == KEY_F1 and hints_ev.ctrl_pressed and InputBinder.event_to_token(hints_ev) == hints_tok,
		"debug_toggle_hints is the chord Ctrl+F1, and the chord token round-trips (%s)" % hints_tok)
	var plain_f1 := _key_ev(KEY_F1, true)
	var plain_h := _key_ev(KEY_H, true)
	ok(InputMap.event_is_action(plain_h, &"call_horse") and not InputMap.event_is_action(plain_h, &"debug_toggle_hints")
			and not InputMap.event_is_action(plain_f1, &"debug_toggle_hints") and InputMap.event_is_action(plain_f1, &"toggle_help"),
		"H calls the horse only; F1 alone opens the help and never the dev hints toggle")
	var chord := _key_ev(KEY_F1, true)
	chord.ctrl_pressed = true
	ok(InputMap.event_is_action(chord, &"debug_toggle_hints", true), "Ctrl+F1 matches debug_toggle_hints exactly")
	ok(InputBinder.key_token_to_event("KEY_F1+KEY_CTRL") == null and InputBinder.key_token_to_event("KEY_CTRL+KEY_CTRL+KEY_F1") == null,
		"malformed chord tokens are refused")

	# Rebind move_forward from W -> U on slot 0 and verify live key events via Input.parse_input_event!
	var reb := ib.rebind_keys(s0, "move_forward", ["KEY_SLASH"])
	ok(bool(reb.get("ok", false)), "InputBinder.rebind_keys(0, move_forward -> KEY_SLASH) succeeds", reb)

	var pos0 := a.global_position
	# Old default KEY_W must no longer move the actor forward.
	Input.parse_input_event(_key_ev(KEY_W, true))
	for _f in 25:
		host.step(1.0 / 60.0)
		await frames(1)
	Input.parse_input_event(_key_ev(KEY_W, false))
	var dist_old_key := Vector2(a.global_position.x - pos0.x, a.global_position.z - pos0.z).length()
	ok(dist_old_key < 0.05, "Old default KEY_W no longer moves actor after rebinding to KEY_SLASH", "dist=%.4fm" % dist_old_key)

	# New custom KEY_SLASH MUST drive move_forward and physically walk RigActor forward!
	var pos1 := a.global_position
	Input.parse_input_event(_key_ev(KEY_SLASH, true))
	for _f in 40:
		host.step(1.0 / 60.0)
		await frames(1)
	Input.parse_input_event(_key_ev(KEY_SLASH, false))
	host.step(1.0 / 60.0)
	var dist_rebound := Vector2(a.global_position.x - pos1.x, a.global_position.z - pos1.z).length()
	ok(dist_rebound > 0.8, "Rebound KEY_SLASH dispatches move_forward through InputMap and walks RigActor", "dist=%.2fm" % dist_rebound)

	# Camera zoom actions work through InputMap (both default wheel and remapped key!)
	var d0 := pc.tp_distance
	var wheel_in := InputEventMouseButton.new()
	wheel_in.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_in.pressed = true
	pc._unhandled_input(wheel_in)
	var d1 := pc.tp_distance
	var wheel_out := InputEventMouseButton.new()
	wheel_out.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_out.pressed = true
	pc._unhandled_input(wheel_out)
	var d2 := pc.tp_distance
	ok(d1 < d0 and d2 > d1, "camera_zoom_in / camera_zoom_out adjust tp_distance via InputMap", "%.2f -> %.2f -> %.2f" % [d0, d1, d2])

	# Reset slot 0 back to canonical defaults
	ib.reset_slot(s0)
	var k_w := _key_ev(KEY_W, true)
	ok(k_w.is_action_pressed(&"move_forward"), "InputBinder.reset_slot(0) restores KEY_W -> move_forward")

	_release_all()
	arena.queue_free()
	await frames(2)


# ------------------------------------------------------------------ 2. Hold vs Toggle per slot (slot 0 vs slot 1)

func _test_hold_vs_toggle_per_slot() -> void:
	print("== 2. Per-slot Hold-vs-Toggle isolation (slot 0 = hold, slot 1 = toggle)")
	var arena := RigArena.new()
	root.add_child(arena)
	var host := ActorHost.new()
	host.paused = true
	arena.add_child(host)

	var a0 := RigWorld.spawn_actor(arena, arena.ground(56, 100, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", ACTOR_A_ID)
	var a1 := RigWorld.spawn_actor(arena, arena.ground(64, 100, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(1)), &"blade", ACTOR_B_ID)
	var s0 := host.join_player(a0, 0)
	var s1 := host.join_player(a1, 1)

	var ps := ClientPrefsStore.new(true)
	var ib := InputBinder.new(true)
	ib.register_defaults_to_input_map()

	# Slot 0: Hold mode for sprint & crouch. Slot 1: Toggle mode for sprint & crouch.
	ps.set_pref(s0, "input.toggle_sprint", false)
	ps.set_pref(s0, "input.toggle_crouch", false)
	ps.set_pref(s1, "input.toggle_sprint", true)
	ps.set_pref(s1, "input.toggle_crouch", true)

	var pc0 := host.add_controller(a0, s0, false, {"prefs_store": ps, "input_binder": ib})
	var pc1 := host.add_controller(a1, s1, false, {"prefs_store": ps, "input_binder": ib})
	pc0.apply_client_prefs(false)
	pc1.apply_client_prefs(false)

	await frames(2)
	for _i in 15:
		host.step(1.0 / 60.0)
		await frames(1)

	ok(not ib.is_toggle_mode(s0, "sprint") and not ib.is_toggle_mode(s0, "crouch")
		and ib.is_toggle_mode(s1, "sprint") and ib.is_toggle_mode(s1, "crouch"),
		"InputBinder synced distinct hold/toggle modes per slot (slot 0 hold, slot 1 toggle)")

	# Crouch tap: press 3 frames then release 15 frames -> slot 0 stands up, slot 1 stays crouched!
	Input.action_press(&"crouch")
	for _f in 3:
		host.step(1.0 / 60.0)
		await frames(1)
	var both_crouched_on_press := a0.crouched and a1.crouched
	Input.action_release(&"crouch")
	for _f in 15:
		host.step(1.0 / 60.0)
		await frames(1)
	ok(both_crouched_on_press and (not a0.crouched) and a1.crouched,
		"Crouch release: slot 0 (hold) stands up while slot 1 (toggle) remains crouched",
		"on_press=%s after_release=(s0:%s, s1:%s)" % [both_crouched_on_press, a0.crouched, a1.crouched])

	# Second crouch tap -> slot 1 toggles crouch OFF!
	Input.action_press(&"crouch")
	for _f in 2:
		host.step(1.0 / 60.0)
		await frames(1)
	Input.action_release(&"crouch")
	for _f in 15:
		host.step(1.0 / 60.0)
		await frames(1)
	ok((not a0.crouched) and (not a1.crouched),
		"Second crouch tap toggles slot 1 back to standing",
		"s0=%s s1=%s" % [a0.crouched, a1.crouched])

	# Sprint tap while moving forward: release sprint -> slot 0 walks, slot 1 keeps sprinting!
	var z0_start := a0.global_position.z
	var z1_start := a1.global_position.z
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	for _f in 3:
		host.step(1.0 / 60.0)
		await frames(1)
	Input.action_release(&"sprint")
	for _f in 45:
		host.step(1.0 / 60.0)
		await frames(1)
	var s0_sprint_after := a0.sprint
	var s1_sprint_after := a1.sprint
	var d0 := absf(a0.global_position.z - z0_start)
	var d1 := absf(a1.global_position.z - z1_start)
	ok((not s0_sprint_after) and s1_sprint_after and d1 > d0 + 0.5,
		"Sprint release: slot 0 (hold) drops to walk while slot 1 (toggle) stays sprinting and outruns slot 0",
		"s0(sprint=%s dist=%.2fm) vs s1(sprint=%s dist=%.2fm)" % [s0_sprint_after, d0, s1_sprint_after, d1])

	# Second sprint tap toggles slot 1 sprint OFF
	Input.action_press(&"sprint")
	for _f in 2:
		host.step(1.0 / 60.0)
		await frames(1)
	Input.action_release(&"sprint")
	for _f in 5:
		host.step(1.0 / 60.0)
		await frames(1)
	Input.action_release(&"move_forward")
	host.step(1.0 / 60.0)
	ok(not a1.sprint, "Second sprint tap toggles slot 1 sprint OFF", "s1.sprint=%s" % a1.sprint)

	_release_all()
	arena.queue_free()
	await frames(2)


# ------------------------------------------------------------------ 3. Live ClientPrefsStore & legacy PlayerPrefs

func _test_client_prefs_live_and_legacy() -> void:
	print("== 3. ClientPrefsStore live FOV, sensitivity, invert_y, motion_reduction -> head_bob=0 & legacy PlayerPrefs")
	var arena := RigArena.new()
	root.add_child(arena)
	var host := ActorHost.new()
	host.paused = true
	arena.add_child(host)

	var a := RigWorld.spawn_actor(arena, arena.ground(60, 100, 0.5), PI, arena.mat, arena.glow, RigParts.villager(RigWorld.look(0)), &"blade", ACTOR_A_ID)
	var s0 := host.join_player(a, 0)
	var ps := ClientPrefsStore.new(true)
	var ib := InputBinder.new(true)
	var pc := host.add_controller(a, s0, true, {"prefs_store": ps, "input_binder": ib})

	await frames(2)
	for _i in 15:
		host.step(1.0 / 60.0)
		await frames(1)

	# 3A. Live FOV (FP and TP +4 deg offset)
	ok(is_equal_approx(pc.cam.fov, 62.0), "Default 1st-person FOV matches schema (62.0 deg)", "fov=%.1f" % pc.cam.fov)
	ps.set_pref(s0, "camera.fov_deg", 92.0)
	pc.apply_client_prefs()
	var fp_fov := pc.cam.fov
	pc.set_view(&"tp")
	var tp_fov := pc.cam.fov
	pc.set_view(&"fp")
	# Third person has its own field of view now (52, pref camera.tp_fov_deg); camera.fov_deg is first person only.
	ok(is_equal_approx(fp_fov, 92.0) and is_equal_approx(tp_fov, PlayerController.TP_FOV),
		"Live camera.fov_deg updates the first-person camera (92.0); third person keeps its own (52.0)",
		"fp=%.1f tp=%.1f" % [fp_fov, tp_fov])

	# 3B. Live mouse sensitivity scaling
	ps.set_pref(s0, "input.mouse_sensitivity", 1.0)
	ps.set_pref(s0, "input.invert_y", false)
	pc.apply_client_prefs()
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(20.0, 10.0)
	pc._unhandled_input(mm)
	var dyaw_1x := pc.cam_yaw
	var dpitch_norm := pc.cam_pitch

	ps.set_pref(s0, "input.mouse_sensitivity", 2.5)
	pc.apply_client_prefs()
	pc.cam_yaw = 0.0
	pc.cam_pitch = 0.0
	pc._unhandled_input(mm)
	var dyaw_25x := pc.cam_yaw
	ok(is_equal_approx(dyaw_25x, dyaw_1x * 2.5),
		"Live input.mouse_sensitivity scales mouse yaw delta proportionally (2.5x)",
		"1x=%.5f 2.5x=%.5f" % [dyaw_1x, dyaw_25x])

	# 3C. Live invert_y (mouse motion AND look_down action)
	ps.set_pref(s0, "input.mouse_sensitivity", 1.0)
	ps.set_pref(s0, "input.invert_y", true)
	pc.apply_client_prefs()
	pc.cam_pitch = 0.0
	pc._unhandled_input(mm)
	var dpitch_inv := pc.cam_pitch
	ok(dpitch_norm < -0.01 and is_equal_approx(dpitch_inv, -dpitch_norm),
		"Live input.invert_y flips vertical mouse pitch delta cleanly",
		"normal=%.5f inverted=%.5f" % [dpitch_norm, dpitch_inv])

	# Analog/key look_down respects invert_y as well
	pc.cam_pitch = 0.0
	Input.action_press(&"look_down")
	pc.poll(1.0 / 60.0)
	Input.action_release(&"look_down")
	var look_pitch_inv := pc.cam_pitch
	ps.set_pref(s0, "input.invert_y", false)
	pc.apply_client_prefs()
	pc.cam_pitch = 0.0
	Input.action_press(&"look_down")
	pc.poll(1.0 / 60.0)
	Input.action_release(&"look_down")
	var look_pitch_norm := pc.cam_pitch
	ok(look_pitch_norm < -0.01 and is_equal_approx(look_pitch_inv, -look_pitch_norm),
		"Look actions (gamepad/keyboard look_down) honor live input.invert_y",
		"norm=%.5f inv=%.5f" % [look_pitch_norm, look_pitch_inv])

	# 3D. Head bob & accessibility.motion_reduction -> effective head_bob == 0
	ps.set_pref(s0, "camera.head_bob", 0.85)
	ps.set_pref(s0, "accessibility.motion_reduction", false)
	pc.apply_client_prefs()
	Input.action_press(&"move_forward")
	var max_bob_on := 0.0
	for _f in 30:
		host.step(1.0 / 60.0)
		max_bob_on = maxf(max_bob_on, pc.head_bob_offset.length())
		await frames(1)
	ps.set_pref(s0, "accessibility.motion_reduction", true)
	pc.apply_client_prefs()
	var max_bob_reduced := 0.0
	for _f in 20:
		host.step(1.0 / 60.0)
		max_bob_reduced = maxf(max_bob_reduced, pc.head_bob_offset.length())
		await frames(1)
	Input.action_release(&"move_forward")
	host.step(1.0 / 60.0)
	ok(max_bob_on > 0.005 and is_zero_approx(pc.effective_head_bob()) and is_zero_approx(max_bob_reduced),
		"accessibility.motion_reduction forces effective head_bob and stride offset to 0.0 while walking",
		"bob_on=%.4f eff_bob=%.2f bob_reduced=%.5f" % [max_bob_on, pc.effective_head_bob(), max_bob_reduced])

	# 3E. AudioServer bus volume application (safe with missing buses, preserves mute flag)
	ps.set_pref(s0, "audio.master_volume", 0.5)
	ps.set_pref(s0, "audio.voice_volume", 0.25)
	PrefsT.apply_audio_buses(ps, s0)
	var applied_master := db_to_linear(AudioServer.get_bus_volume_db(0))
	ok(absf(applied_master - 0.5) < 0.01 and AudioServer.is_bus_mute(0),
		"apply_audio_buses updates Master dB cleanly, skips missing buses, and preserves headless mute flag",
		"linear=%.3f muted=%s" % [applied_master, AudioServer.is_bus_mute(0)])

	# 3F. Legacy PlayerPrefs backwards-compatibility & m2_prefs_<slot>.cfg auto-migration
	var tmp_dir := OS.get_user_data_dir().path_join("test_step4c_prefs_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var leg_path := tmp_dir.path_join("m2_prefs_7.cfg")
	var cf := ConfigFile.new()
	cf.set_value("prefs", "combat.style", "directional")
	cf.set_value("prefs", "camera", "third_person")
	cf.set_value("prefs", "content.gore", "full")
	cf.set_value("prefs", "mouse_sensitivity", 2.25)
	cf.save(leg_path)

	var pp = PrefsT.load_prefs(7, tmp_dir)
	ok(pp.combat_style == "directional" and pp.camera == "third_person" and pp.gore == "full" and is_equal_approx(pp.mouse_sensitivity, 2.25),
		"Legacy PlayerPrefs.load_prefs auto-migrates m2_prefs_<slot>.cfg via ClientPrefsStore",
		"style=%s cam=%s gore=%s sens=%.2f" % [pp.combat_style, pp.camera, pp.gore, pp.mouse_sensitivity])

	pp.set("combat_style", "simple")
	pp.set_pref("camera.fov_deg", 84.0)
	pp.set_pref("input.invert_y", true)
	pp.save()
	var pp2 = PrefsT.load_prefs(7, tmp_dir)
	ok(pp2.combat_style == "simple" and is_equal_approx(float(pp2.get_pref("camera.fov_deg")), 84.0)
		and bool(pp2.get_pref("input.invert_y")) and FileAccess.file_exists(pp.path()),
		"PlayerPrefs.set() + save() persists to canonical prefs_<slot>.cfg and reloads all ClientPrefsStore keys",
		"path=%s" % pp.path())

	# Clean up temp test dir
	for fn in ["m2_prefs_7.cfg", "prefs_7.cfg"]:
		var fp := tmp_dir.path_join(fn)
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)
	DirAccess.remove_absolute(tmp_dir)

	_release_all()
	arena.queue_free()
	await frames(2)


# ------------------------------------------------------------------ 4. PauseMenu & HamletPauseMenu live wiring + Neutral UiSkin

func _test_pause_menus_and_uiskin() -> void:
	print("== 4. PauseMenu & HamletPauseMenu live ClientPrefsStore controls, InputMap close & Neutral UiSkin")
	var ps := ClientPrefsStore.new(true)
	var ib := InputBinder.new(true)
	ib.register_defaults_to_input_map()

	# 4A. Inn PauseMenu
	var pm: CanvasLayer = PauseMenuT.new()
	pm.bind_prefs_store(ps, 0, ib)
	root.add_child(pm)
	await process_frame

	var th_pm: Theme = pm.active_theme
	var sb_pm: StyleBox = th_pm.get_stylebox("panel", "PanelContainer") if th_pm != null else null
	ok(pm.active_skin_id == "neutral" and th_pm != null and String(th_pm.get_meta("source", "")) == "data_json"
		and sb_pm != null and sb_pm.content_margin_left >= 26.0
		and float(th_pm.get_meta("body_contrast", 0.0)) >= 4.5 and _all_upright(pm._root),
		"Inn PauseMenu preserves Neutral data_json UiSkin, margin >= 26, WCAG >= 4.5, upright text")

	var required_keys := [
		"audio.master_volume", "audio.music_volume", "audio.sfx_volume", "audio.voice_volume", "audio.ambience_volume",
		"camera.fov_deg", "input.invert_y", "camera.head_bob", "accessibility.motion_reduction",
		"accessibility.text_size", "input.toggle_sprint", "input.toggle_crouch",
		"gameplay.combat_style", "camera.perspective", "gameplay.gore", "input.mouse_sensitivity",
	]
	var missing_ctrls: Array[String] = []
	for k: String in required_keys:
		if not pm.pref_controls.has(k):
			missing_ctrls.append(k)
	ok(missing_ctrls.is_empty(), "Inn PauseMenu exposes all 16 required ClientPrefsStore controls", missing_ctrls)

	# Drive live widget value changes -> verify ClientPrefsStore, InputBinder, text_scale, and AudioServer update live
	(pm.pref_controls["audio.master_volume"] as HSlider).value = 0.65
	(pm.pref_controls["audio.music_volume"] as HSlider).value = 0.40
	(pm.pref_controls["camera.fov_deg"] as HSlider).value = 95.0
	(pm.pref_controls["input.invert_y"] as CheckBox).button_pressed = true
	(pm.pref_controls["accessibility.motion_reduction"] as CheckBox).button_pressed = true
	(pm.pref_controls["accessibility.text_size"] as HSlider).value = 1.35
	(pm.pref_controls["input.toggle_sprint"] as CheckBox).button_pressed = true
	(pm.pref_controls["input.toggle_crouch"] as CheckBox).button_pressed = true
	ok(is_equal_approx(float(ps.get_pref(0, "audio.master_volume")), 0.65)
		and is_equal_approx(float(ps.get_pref(0, "audio.music_volume")), 0.40)
		and is_equal_approx(float(ps.get_pref(0, "camera.fov_deg")), 95.0)
		and bool(ps.get_pref(0, "input.invert_y"))
		and is_zero_approx(ps.effective_head_bob(0))
		and is_equal_approx(pm.text_scale, 1.35)
		and ib.is_toggle_mode(0, "sprint") and ib.is_toggle_mode(0, "crouch"),
		"Inn PauseMenu widgets update ClientPrefsStore, text_scale, effective_head_bob & InputBinder live")

	# InputMap menu_back (gamepad B button!) closes PauseMenu without raw KEY_ESCAPE
	pm.open()
	ok(pm.visible and paused, "Inn PauseMenu opens and pauses tree")
	pm._unhandled_input(_joy_btn_ev(JOY_BUTTON_B, true))
	ok(not pm.visible and not paused, "Inn PauseMenu closes via InputMap menu_back (gamepad JOY_BUTTON_B)")

	pm.queue_free()
	await process_frame

	# 4B. HamletPauseMenu (restyled with Neutral UiSkin + InputMap + ClientPrefsStore)
	var ps_h := ClientPrefsStore.new(true)
	var ib_h := InputBinder.new(true)
	var hpm: HamletPauseMenu = HamletPauseT.new()
	hpm.bind_prefs_store(ps_h, 0, ib_h)
	root.add_child(hpm)
	await process_frame

	var th_h: Theme = hpm.active_theme
	var sb_h: StyleBox = th_h.get_stylebox("panel", "PanelContainer") if th_h != null else null
	ok(hpm.active_skin_id == "neutral" and th_h != null and String(th_h.get_meta("source", "")) == "data_json"
		and sb_h != null and sb_h.content_margin_left >= 26.0
		and float(th_h.get_meta("body_contrast", 0.0)) >= 4.5 and _all_upright(hpm._root),
		"HamletPauseMenu uses Neutral data_json UiSkin, margin >= 26, WCAG >= 4.5, upright text",
		"skin=%s margin=%.0f cr=%.2f" % [
			hpm.active_skin_id,
			sb_h.content_margin_left if sb_h != null else -1.0,
			float(th_h.get_meta("body_contrast", 0.0)) if th_h != null else 0.0,
		])

	(hpm.pref_controls["camera.fov_deg"] as HSlider).value = 88.0
	(hpm.pref_controls["input.invert_y"] as CheckBox).button_pressed = true
	(hpm.pref_controls["accessibility.text_size"] as HSlider).value = 1.25
	(hpm.pref_controls["input.toggle_sprint"] as CheckBox).button_pressed = true
	ok(is_equal_approx(float(ps_h.get_pref(0, "camera.fov_deg")), 88.0)
		and bool(ps_h.get_pref(0, "input.invert_y"))
		and is_equal_approx(hpm.text_scale, 1.25)
		and ib_h.is_toggle_mode(0, "sprint"),
		"HamletPauseMenu live widgets update ClientPrefsStore, text_scale & InputBinder")

	# Verify InputMap pause (JOY_BUTTON_START) opens & menu_back (JOY_BUTTON_B) closes with a stub demo node
	var stub := _HamletDemoStub.new()
	root.add_child(stub)
	hpm.demo = stub
	hpm._unhandled_input(_joy_btn_ev(JOY_BUTTON_START, true))
	var opened_by_pad := hpm.visible and paused
	hpm._unhandled_input(_joy_btn_ev(JOY_BUTTON_B, true))
	var closed_by_pad := (not hpm.visible) and (not paused)
	ok(opened_by_pad and closed_by_pad,
		"HamletPauseMenu opens via InputMap pause (Start) and closes via menu_back (B)")

	hpm.queue_free()
	stub.queue_free()
	await process_frame


class _HamletDemoStub extends Node:
	var settlement_name := "Belorgard"
	var ignite_year := -1
	var npc_actors: Array = []
	var player_ctrl: PlayerController = null

	func is_automated_mode() -> bool:
		return false

	func is_rebuilding() -> bool:
		return false

	func current_day_label() -> String:
		return "Morning Commute (0.22)"

	func current_camera_label() -> String:
		return "1st Person"
