extends SceneTree
## M14 Ship Quality Pack — Comprehensive Headless Verification Suite (`game/polish/`).
##
## Tests all 4 native M14 modules + negative controls + static hygiene + zero leaks:
##   1. AdaptiveMusicDirector (`res://polish/adaptive_music.gd`):
##        - All 7 mood states, studio asset-first (`inn_theme`, `shop_theme`, `chapel_theme`),
##          deterministic medieval Dorian/Aeolian procedural stems (`|sample| <= 0.90`, zero DC,
##          seamless loop, `RealmRng` only), smooth A/B crossfade (`tick_music`),
##          threat hysteresis anti-flap negative control, ClientPrefsStore mixer binding, zero leaks.
##   2. PhotoModeController (`res://polish/photo_mode.gd`):
##        - `UiSkin.build_theme("neutral")` HUD, bounded orbit (`<= 18 m`), floor clearance
##          (flat, custom sampler, live VoxelVolume), clamped FOV/roll/exposure/vignette,
##          all 4 filter presets (deterministic pixel parity), hide-HUD toggle, clean PNG export,
##          strict path-traversal/corrupt-filename rejection negative controls, InputMap/InputBinder
##          routing, zero leaks.
##   3. AccessibilityVerifier (`res://polish/accessibility_verifier.gd`):
##        - All 15 live skins (13 JOB-036 + `dark_rot` + M10 `prehistoric`) WCAG AA/AAA &
##          Machado CVD (`deuteranopia`, `protanopia`, `tritanopia`), semantic status indicators
##          (`market_bands`, `vitals_bars`, `crisis_alerts`), synthetic low-contrast & colour-only
##          negative controls, ClientPrefsStore (`text_size`, `motion_reduction`, `colour_blind_cues`,
##          subtitles/bark captions), `UiStrings` 542-key pseudo-loc, `InputBinder` gamepad coverage.
##   4. MinSpecSignoff (`res://polish/min_spec_signoff.gd`):
##        - Native C++ Chronicle, VoxelVolume mesh & collision, RegionSchedules 1,280 actors (< 5 ms),
##          UiSkin 13-skin build, ProceduralFoley synthesis, zero orphan-node / zero RID leaks.
##   5. Static hygiene scan across `res://polish/**` + bit-identical deterministic master SHA-256.

const AdaptiveMusicT := preload("res://polish/adaptive_music.gd")
const PhotoModeT := preload("res://polish/photo_mode.gd")
const AccessVerifierT := preload("res://polish/accessibility_verifier.gd")
const MinSpecT := preload("res://polish/min_spec_signoff.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const TEST_SEED := 140014

var _passed := 0
var _failed := 0
var _det: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _initialize() -> void:
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_test_adaptive_music()
	_test_photo_mode()
	_test_accessibility_verifier()
	_test_min_spec_signoff()
	_test_static_hygiene()

	var orphan_end := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan_end == orphan_start, "suite.zero_orphan_nodes", "before=%d after=%d" % [orphan_start, orphan_end])
	_det["suite_orphan_delta"] = orphan_end - orphan_start

	var master_digest := RealmRng.hash_variant(_det)
	print("M14_SHIP_QUALITY_DIGEST: %s" % master_digest)
	print("M14_SHIP_QUALITY_TESTS: passed=%d failed=%d master_digest=%s" % [_passed, _failed, master_digest])
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# 1. AdaptiveMusicDirector
# ==============================================================================

func _test_adaptive_music() -> void:
	var orphan0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var prefs := ClientPrefsStore.new(true)
	var bank := SoundBank.new()
	bank.setup(SoundBank.DEFAULT_SOUNDS_JSON, SoundBank.DEFAULT_REQUESTS_REL, prefs, 0)

	var dir := AdaptiveMusicT.new()
	var init_res := dir.setup(bank, prefs, 0, TEST_SEED)
	_check(bool(init_res["ok"]), "music.setup_ok")
	_check(AdaptiveMusicT.known_states().size() == 7, "music.seven_states")

	# A. Verify all 7 states resolve: 3 mapped studio MP3s + 4 procedural Dorian/Aeolian stems
	var studio_expected := {
		&"peaceful_settlement": &"shop_theme",
		&"tavern_hearth": &"inn_theme",
		&"dark_place_dread": &"chapel_theme",
	}
	var resolved_sources: Dictionary = {}
	for st: StringName in AdaptiveMusicT.ALL_STATES:
		var res := dir.resolve_state_stream(st)
		_check(bool(res.get("ok", false)) and res.get("stream", null) != null, "music.resolve_%s" % String(st))
		resolved_sources[String(st)] = String(res.get("source", ""))
		if studio_expected.has(st):
			_check(String(res.get("source", "")) == "disk", "music.studio_disk_%s" % String(st), "got %s" % str(res.get("source", "")))
			_check(res.get("cue", &"") == studio_expected[st], "music.studio_cue_%s" % String(st))
		else:
			_check(String(res.get("source", "")) == "procedural", "music.proc_unrecorded_%s" % String(st), "got %s" % str(res.get("source", "")))
	_det["music_sources"] = resolved_sources

	# B. Verify deterministic Dorian/Aeolian procedural stems across ALL 7 states (clip-free <= 0.90, 0 DC, loopable)
	var stem_hashes: Dictionary = {}
	var seen_hashes: Dictionary = {}
	for st: StringName in AdaptiveMusicT.ALL_STATES:
		var w1 := AdaptiveMusicT.synthesize_stem(st, TEST_SEED, 2.0)
		var w2 := AdaptiveMusicT.synthesize_stem(st, TEST_SEED, 2.0)
		var w_alt := AdaptiveMusicT.synthesize_stem(st, TEST_SEED + 77, 2.0)
		var i1 := AdaptiveMusicT.inspect_stem_pcm(w1)
		var i2 := AdaptiveMusicT.inspect_stem_pcm(w2)
		var i_alt := AdaptiveMusicT.inspect_stem_pcm(w_alt)
		var tag := String(st)
		_check(int(i1["samples"]) == 44100, "music.stem_samples_%s" % tag)
		_check(float(i1["peak_abs"]) <= 0.90 and not bool(i1["clipped_90"]), "music.stem_clip_free_%s" % tag, "peak=%.4f" % float(i1["peak_abs"]))
		_check(absf(float(i1["dc_offset"])) < 0.002, "music.stem_zero_dc_%s" % tag, "dc=%.6f" % float(i1["dc_offset"]))
		_check(float(i1["rms"]) >= 0.04, "music.stem_non_silent_%s" % tag, "rms=%.4f" % float(i1["rms"]))
		_check(not bool(i1["has_nan"]), "music.stem_finite_%s" % tag)
		_check(int(i1["loop_mode"]) == AudioStreamWAV.LOOP_FORWARD, "music.stem_loop_mode_%s" % tag)
		_check(float(i1["loop_seam_delta"]) < 0.08, "music.stem_seamless_loop_%s" % tag, "seam=%.4f" % float(i1["loop_seam_delta"]))
		_check(String(i1["sha256"]) == String(i2["sha256"]), "music.stem_deterministic_%s" % tag)
		_check(String(i1["sha256"]) != String(i_alt["sha256"]), "music.stem_seed_sensitive_%s" % tag)
		_check(not seen_hashes.has(String(i1["sha256"])), "music.stem_unique_%s" % tag)
		seen_hashes[String(i1["sha256"])] = tag
		stem_hashes[tag] = String(i1["sha256"])
	_det["music_stem_hashes"] = stem_hashes

	# C. Smooth A/B crossfade via tick_music(delta)
	var r_tav := dir.set_state(AdaptiveMusicT.STATE_TAVERN_HEARTH, 0.0)
	_check(bool(r_tav["ok"]) and dir.current_state() == AdaptiveMusicT.STATE_TAVERN_HEARTH, "music.enter_tavern_hearth")
	var r_cmb := dir.set_state(AdaptiveMusicT.STATE_COMBAT_SKIRMISH, 1.0)
	_check(bool(r_cmb["ok"]) and dir.current_state() == AdaptiveMusicT.STATE_COMBAT_SKIRMISH, "music.crossfade_to_combat")
	dir.tick_music(0.35)
	_check(dir.is_crossfading(), "music.crossfade_in_progress_midway")
	for _k in 8:
		dir.tick_music(0.20)
	_check(not dir.is_crossfading(), "music.crossfade_completed")
	var snap := dir.mixer_snapshot()
	var act_ch := int(snap["active_channel"])
	var off_ch := 1 - act_ch
	_check(float(snap["ch%d_gain" % act_ch]) > 0.30, "music.active_channel_audible")
	_check(float(snap["ch%d_gain" % off_ch]) <= 0.0001, "music.outgoing_channel_silenced")

	# D. Negative control: unknown state rejected
	var r_bad := dir.set_state(&"nonexistent_mood")
	_check(not bool(r_bad["ok"]), "music.neg_unknown_state_rejected")

	# E. Negative control: rapid threat flapping suppressed by hysteresis & dwell guard!
	dir.set_state(AdaptiveMusicT.STATE_WILDERNESS_TRAVEL, 0.0)
	dir.evaluate_context({"threat": 0.82, "in_combat": false}, 0.1)
	_check(dir.current_state() == AdaptiveMusicT.STATE_COMBAT_SKIRMISH, "music.hysteresis_enter_combat")
	var trans_after_enter := dir.transition_count()
	var flaps_before := dir.suppressed_flap_count()

	# Oscillate threat rapidly across hysteresis band (0.38..0.72) every 0.25s
	var osc_threats: Array[float] = [0.42, 0.70, 0.38, 0.68, 0.45, 0.74, 0.40, 0.66, 0.36, 0.71]
	for th: float in osc_threats:
		dir.evaluate_context({"threat": th, "in_combat": false}, 0.25)
	_check(dir.current_state() == AdaptiveMusicT.STATE_COMBAT_SKIRMISH, "music.neg_flap_stayed_in_combat")
	_check(dir.transition_count() == trans_after_enter, "music.neg_flap_zero_spurious_transitions", "before=%d after=%d" % [trans_after_enter, dir.transition_count()])
	_check(dir.suppressed_flap_count() > flaps_before, "music.neg_flap_recorded_suppressions", "suppressed=%d" % dir.suppressed_flap_count())

	# Brief drop below exit threshold (0.10 for 0.5s < combat_release_hold_s=2.0) must STILL stay latched
	dir.evaluate_context({"threat": 0.10, "in_combat": false}, 0.5)
	_check(dir.current_state() == AdaptiveMusicT.STATE_COMBAT_SKIRMISH, "music.hysteresis_release_hold_latched")

	# Sustained calm below exit threshold (3.0s) cleanly exits combat back to wilderness
	for _s in 6:
		dir.evaluate_context({"threat": 0.05, "in_combat": false}, 0.5)
	_check(dir.current_state() == AdaptiveMusicT.STATE_WILDERNESS_TRAVEL, "music.hysteresis_exits_after_sustained_calm", "got %s" % String(dir.current_state()))

	# Context transitions across peaceful_settlement, tavern_hearth, dungeon_tension, dark_place_dread
	dir.tick_music(3.0)
	dir.evaluate_context({"in_settlement": true, "threat": 0.0}, 0.1)
	_check(dir.current_state() == AdaptiveMusicT.STATE_PEACEFUL_SETTLEMENT, "music.ctx_peaceful_settlement")
	# Rapid room flip before dwell completes must be suppressed
	var pre_room_flaps := dir.suppressed_flap_count()
	dir.evaluate_context({"in_tavern": true, "in_settlement": true, "threat": 0.0}, 0.2)
	_check(dir.current_state() == AdaptiveMusicT.STATE_PEACEFUL_SETTLEMENT and dir.suppressed_flap_count() > pre_room_flaps, "music.neg_rapid_room_flap_suppressed")
	dir.tick_music(3.0)
	dir.evaluate_context({"in_tavern": true, "in_settlement": true, "threat": 0.0}, 0.1)
	_check(dir.current_state() == AdaptiveMusicT.STATE_TAVERN_HEARTH, "music.ctx_tavern_hearth")
	dir.tick_music(3.0)
	dir.evaluate_context({"in_dungeon": true, "threat": 0.40}, 0.1)
	_check(dir.current_state() == AdaptiveMusicT.STATE_DUNGEON_TENSION, "music.ctx_dungeon_tension")
	dir.tick_music(3.0)
	dir.evaluate_context({"in_dark_place": true, "in_dungeon": true, "threat": 0.40}, 0.1)
	_check(dir.current_state() == AdaptiveMusicT.STATE_DARK_PLACE_DREAD, "music.ctx_dark_place_dread")
	dir.set_state(AdaptiveMusicT.STATE_WILDERNESS_TRAVEL, 0.0)

	# F. Victory flourish triggers and cleanly returns to underlying ambient state
	dir.trigger_victory(1.5, 0.2)
	_check(dir.current_state() == AdaptiveMusicT.STATE_VICTORY_FLOURISH, "music.victory_flourish_active")
	for _v in 10:
		dir.tick_music(0.2)
	_check(dir.current_state() == AdaptiveMusicT.STATE_WILDERNESS_TRAVEL, "music.victory_auto_returned", "got %s" % String(dir.current_state()))

	# G. ClientPrefsStore per-slot mixer integration (`audio.music_volume`, `audio.master_volume`)
	prefs.set_pref(0, "audio.master_volume", 0.80)
	prefs.set_pref(0, "audio.music_volume", 0.50)
	prefs.set_pref(1, "audio.master_volume", 1.00)
	prefs.set_pref(1, "audio.music_volume", 0.90)
	var g0 := dir.apply_prefs(0)
	var g1 := dir.music_gain_for_slot(1)
	_check(absf(float(g0["effective"]) - 0.40) < 0.001, "music.prefs_slot0_effective_gain")
	_check(absf(float(g1["effective"]) - 0.90) < 0.001, "music.prefs_slot1_isolated")
	prefs.set_pref(0, "audio.music_volume", 0.0)
	dir.apply_prefs(0)
	var music_bus_idx := AudioServer.get_bus_index(SoundBank.BUS_MUSIC)
	_check(music_bus_idx != -1 and AudioServer.is_bus_mute(music_bus_idx), "music.prefs_zero_mutes_music_bus")
	prefs.set_pref(0, "audio.music_volume", 0.70)
	dir.apply_prefs(0)
	_check(not AudioServer.is_bus_mute(music_bus_idx), "music.prefs_unmutes_music_bus")

	# H. Clean zero-leak teardown
	dir.teardown(true)
	dir.free()
	bank.free()
	var orphan1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan1 == orphan0, "music.zero_orphan_leaks", "before=%d after=%d" % [orphan0, orphan1])


# ==============================================================================
# 2. PhotoModeController
# ==============================================================================

func _test_photo_mode() -> void:
	var orphan0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var binder := InputBinder.new(true)
	binder.apply_slot_to_input_map(0)

	var pm := PhotoModeT.new()
	pm.bind_input_binder(binder, 0)
	var anchor := Vector3(10.0, 2.0, 10.0)
	pm.default_floor_y = 1.5
	var st := pm.activate(anchor, null, 0, true)
	_check(bool(st["active"]), "photo.activate_ok")
	_check(pm.active_theme != null and String(pm.active_theme.get_meta("skin_id", "")) == "neutral", "photo.neutral_uiskin_theme")
	_check(pm.all_hud_controls_upright(), "photo.hud_controls_upright")
	_check(SkinLib.contrast_ratio(pm.active_spec["ink_color"], pm.active_spec["ground_color"]) >= 4.5, "photo.hud_wcag_contrast")

	# A. Orbit radius strictly bounded <= 18.0 m even under extreme orbit + pan requests
	pm.set_orbit(45.0, -10.0, 42.0)
	pm.set_pan_offset(Vector3(60.0, 20.0, -45.0))
	var pos_far := pm.compute_bounded_camera_pos()
	_check(pos_far.distance_to(anchor) <= PhotoModeT.MAX_ORBIT_RADIUS_M + 0.001, "photo.orbit_radius_bounded_18m", "dist=%.3f" % pos_far.distance_to(anchor))

	# B. Floor clearance enforcement (flat floor, custom sampler, and live VoxelVolume)
	pm.reset_camera()
	pm.set_orbit(0.0, 75.0, 12.0)  # Steep pitch pushing camera far below anchor
	var pos_flat := pm.compute_bounded_camera_pos()
	_check(pos_flat.y >= pm.default_floor_y + PhotoModeT.MIN_FLOOR_CLEARANCE_M - 0.001, "photo.floor_clearance_flat", "y=%.3f" % pos_flat.y)

	pm.floor_sampler = func(_x: float, _z: float) -> float: return 6.0
	var pos_hill := pm.compute_bounded_camera_pos()
	_check(pos_hill.y >= 6.0 + PhotoModeT.MIN_FLOOR_CLEARANCE_M - 0.001, "photo.floor_clearance_sampler", "y=%.3f" % pos_hill.y)
	_check(pos_hill.distance_to(anchor) <= PhotoModeT.MAX_ORBIT_RADIUS_M + 0.001, "photo.floor_clearance_keeps_18m_bound", "dist=%.3f" % pos_hill.distance_to(anchor))
	pm.floor_sampler = Callable()

	# Live VoxelVolume floor clearance check
	var fvol := VoxelVolume.new()
	fvol.create(Vector3i(32, 32, 32))
	for z in 32:
		for x in 32:
			for y in 20:
				fvol.set_voxel(x, y, z, 1)
	pm.bind_floor_volume(fvol, 1.0, Vector3(0.0, 0.0, 0.0))
	pm.anchor_pos = Vector3(16.0, 21.0, 16.0)
	pm.set_orbit(0.0, 75.0, 10.0)
	var pos_vox := pm.compute_bounded_camera_pos()
	_check(pos_vox.y >= 20.0 + PhotoModeT.MIN_FLOOR_CLEARANCE_M - 0.001, "photo.floor_clearance_voxel_volume", "y=%.3f" % pos_vox.y)
	pm.voxel_volume = null
	pm.anchor_pos = anchor

	# C. Parameter clamping & NaN/Inf safety (FOV 30..100, Roll -30..+30, Exposure, Vignette)
	_check(is_equal_approx(pm.set_fov(10.0), 30.0), "photo.fov_clamp_min_30")
	_check(is_equal_approx(pm.set_fov(160.0), 100.0), "photo.fov_clamp_max_100")
	_check(is_equal_approx(pm.set_fov(NAN), 100.0), "photo.fov_nan_guarded")
	_check(is_equal_approx(pm.set_roll(-75.0), -30.0), "photo.roll_clamp_min_neg30")
	_check(is_equal_approx(pm.set_roll(75.0), 30.0), "photo.roll_clamp_max_pos30")
	_check(is_equal_approx(pm.set_roll(INF), 30.0), "photo.roll_inf_guarded")
	_check(is_equal_approx(pm.set_exposure(0.1), PhotoModeT.MIN_EXPOSURE), "photo.exposure_clamp_min")
	_check(is_equal_approx(pm.set_exposure(5.0), PhotoModeT.MAX_EXPOSURE), "photo.exposure_clamp_max")
	_check(is_equal_approx(pm.set_vignette(-0.5), 0.0), "photo.vignette_clamp_min")
	_check(is_equal_approx(pm.set_vignette(2.5), 1.0), "photo.vignette_clamp_max")

	_check(is_equal_approx(pm.set_roll(30.0), 30.0), "photo.roll_apply_30_deg")
	var cam_up_tilted := pm.get_camera().transform.basis.y
	_check(absf(cam_up_tilted.dot(Vector3.UP) - cos(deg_to_rad(30.0))) < 0.05, "photo.roll_tilts_camera_basis_up", "dot=%.3f" % cam_up_tilted.dot(Vector3.UP))
	pm.set_roll(0.0)
	_check(not bool(pm.export_photo(null, "empty_test", "user://photos/m14_gate_tmp")["ok"]), "photo.neg_reject_null_image")

	# D. All 4 filter presets produce distinct, deterministic graded pixel outputs
	var src_img := _make_test_rgb_image(48, 32)
	var filter_hashes: Dictionary = {}
	var seen_fh: Dictionary = {}
	var means: Dictionary = {}
	for preset: StringName in PhotoModeT.FILTER_PRESETS:
		var g1 := PhotoModeT.apply_filter_to_image(src_img, preset, 1.0, 0.20)
		var g2 := PhotoModeT.apply_filter_to_image(src_img, preset, 1.0, 0.20)
		var h1 := _hash_image_bytes(g1)
		var h2 := _hash_image_bytes(g2)
		var tag := String(preset)
		_check(h1 == h2 and h1.length() == 64, "photo.filter_deterministic_%s" % tag)
		_check(not seen_fh.has(h1), "photo.filter_distinct_%s" % tag)
		seen_fh[h1] = tag
		filter_hashes[tag] = h1
		means[tag] = _image_mean_rgb(g1)
	_check((means["parchment_sepia"] as Vector3).x > (means["parchment_sepia"] as Vector3).z, "photo.filter_sepia_warm_r_gt_b")
	_check((means["cold_chronicle"] as Vector3).z > (means["cold_chronicle"] as Vector3).x, "photo.filter_cold_cool_b_gt_r")
	_check(not pm.set_filter_preset(&"neon_invalid"), "photo.neg_invalid_filter_rejected")
	_det["photo_filter_hashes"] = filter_hashes

	# E. Hide-HUD toggle hides both Photo Mode HUD and registered external HUD node cleanly
	var ext_hud := Control.new()
	ext_hud.visible = true
	pm.register_external_hud(ext_hud)
	_check(pm.hud_panel_visible() and ext_hud.visible, "photo.hud_initially_visible")
	pm.toggle_hud()
	_check(pm.hud_hidden and (not pm.hud_panel_visible()) and (not ext_hud.visible), "photo.hud_hidden_toggle")
	pm.toggle_hud()
	_check((not pm.hud_hidden) and pm.hud_panel_visible() and ext_hud.visible, "photo.hud_restored_toggle")
	pm.unregister_external_hud(ext_hud)
	ext_hud.free()

	# F. InputMap / InputBinder action routing (ZERO raw KEY_* / MOUSE_BUTTON_*)
	pm.set_filter_preset(PhotoModeT.PRESET_NATURAL)
	var ev_next := InputEventAction.new()
	ev_next.action = PhotoModeT.ACTION_FILTER_NEXT
	ev_next.pressed = true
	_check(pm.handle_input_event(ev_next), "photo.input_action_filter_next_handled")
	_check(pm.filter_preset == PhotoModeT.PRESET_PARCHMENT_SEPIA, "photo.input_action_filter_cycled")

	var ev_hud := InputEventAction.new()
	ev_hud.action = PhotoModeT.ACTION_TOGGLE_HUD
	ev_hud.pressed = true
	_check(pm.handle_input_event(ev_hud) and pm.hud_hidden, "photo.input_action_toggle_hud")
	pm.toggle_hud()

	var ev_step_before := pm.yaw_deg
	pm.step_camera(0.5, {"look": Vector2(1.0, 0.0), "move": Vector3(0.5, 0.0, 0.0)})
	_check(not is_equal_approx(pm.yaw_deg, ev_step_before), "photo.step_camera_orbit_moved")

	# G. Clean PNG export + strict path-traversal / corrupt filename rejection negative controls!
	var tmp_dir := "user://photos/m14_gate_tmp"
	var abs_tmp := ProjectSettings.globalize_path(tmp_dir)
	_clear_dir(abs_tmp)
	pm.set_filter_preset(PhotoModeT.PRESET_COLD_CHRONICLE)
	var exp_ok := pm.export_photo(src_img, "hearthbrook_vista", tmp_dir, true)
	_check(bool(exp_ok["ok"]), "photo.export_valid_png", String(exp_ok.get("error", "")))
	var saved_abs := String(exp_ok.get("abs_path", ""))
	_check(FileAccess.file_exists(saved_abs), "photo.export_file_exists")
	var reloaded := Image.load_from_file(saved_abs)
	_check(reloaded != null and reloaded.get_width() == 48 and reloaded.get_height() == 32, "photo.export_png_reloadable")

	var exp_auto := pm.export_photo(src_img, "", tmp_dir, true)
	_check(bool(exp_auto["ok"]) and String(exp_auto["filename"]).ends_with(".png"), "photo.export_auto_filename")

	# Negative controls: path traversal & corrupt filenames MUST be rejected
	var bad_names: Array[String] = [
		"../escape.png",
		"..\\escape.png",
		"sub/escape.png",
		"sub\\escape.png",
		"C:/Windows/evil.png",
		"/etc/passwd",
		".hidden.png",
		"CON.png",
		"nul",
		"COM1.png",
		"bad*name?.png",
		"two.dots.png",
		"   ",
	]
	for bn: String in bad_names:
		var br := pm.export_photo(src_img, bn, tmp_dir, false)
		_check(not bool(br["ok"]), "photo.neg_reject_filename_%s" % bn.replace("/", "_").replace("\\", "_").replace(":", "_"))

	var bad_dir1 := pm.export_photo(src_img, "ok_name", "user://photos/../escape", false)
	var bad_dir2 := pm.export_photo(src_img, "ok_name", "res://polish", false)
	_check(not bool(bad_dir1["ok"]) and String(bad_dir1["code"]) == "path_traversal", "photo.neg_reject_dir_traversal")
	_check(not bool(bad_dir2["ok"]) and String(bad_dir2["code"]) == "unsafe_dir_scheme", "photo.neg_reject_non_user_dir")

	_clear_dir(abs_tmp)
	_check(not DirAccess.dir_exists_absolute(abs_tmp), "photo.tmp_dir_cleaned")

	# H. Exit via InputMap action & clean zero-leak teardown
	var ev_exit := InputEventAction.new()
	ev_exit.action = PhotoModeT.ACTION_EXIT
	ev_exit.pressed = true
	_check(pm.handle_input_event(ev_exit) and not pm.active, "photo.input_action_exit")
	pm.teardown()
	pm.free()
	var orphan1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan1 == orphan0, "photo.zero_orphan_leaks", "before=%d after=%d" % [orphan0, orphan1])


# ==============================================================================
# 3. AccessibilityVerifier
# ==============================================================================

func _test_accessibility_verifier() -> void:
	var orphan0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var report := AccessVerifierT.run_full_audit(1080, 1.0)
	_check(bool(report["ok"]), "a11y.full_audit_ok")

	var skins: Dictionary = report["skins"]
	_check(bool(skins["ok"]), "a11y.all_15_skins_ok", str(skins.get("failed_skins", [])))
	_check(int(skins["skin_count"]) == 15, "a11y.skin_count_15", "got %d" % int(skins["skin_count"]))
	_check(int(skins["passed_count"]) == 15, "a11y.all_15_skins_passed")
	_check(int(skins["aaa_body_count"]) == 15, "a11y.all_15_skins_aaa_body")
	_check(float(skins["min_body_contrast"]) >= 7.0, "a11y.min_body_contrast_aaa")
	_check(float(skins["min_muted_contrast"]) >= 4.5, "a11y.min_muted_contrast_aa")
	_check(float(skins["min_label_contrast"]) >= 4.5, "a11y.min_label_contrast_aa")

	# Semantic indicators under Normal + Deut + Prot + Trit
	var sem: Dictionary = report["semantics"]
	_check(bool(sem["ok"]), "a11y.semantic_indicators_ok", str(sem.get("errors", [])))
	_check(int(sem["group_count"]) == 3, "a11y.three_semantic_groups")
	for g: Dictionary in (sem["groups"] as Array):
		_check(bool(g["unique_symbols"]), "a11y.semantic_unique_symbols_%s" % String(g["id"]))

	# ClientPrefsStore + Captions
	var pc: Dictionary = report["prefs_and_captions"]
	_check(bool(pc["ok"]), "a11y.prefs_and_captions_ok", str(pc.get("errors", [])))
	_check(bool(pc["motion_reduction_bob_zero"]), "a11y.motion_reduction_bob_zero")
	_check(int(pc["text_scales_tested"]) >= 5, "a11y.text_size_scales_verified")
	_check(int(pc["colour_blind_modes_count"]) == 5, "a11y.colour_blind_modes_verified")

	# UiStrings pseudo-localization (542 keys)
	var strs: Dictionary = report["ui_strings"]
	_check(bool(strs["ok"]), "a11y.ui_strings_pseudo_loc_ok", str(strs.get("errors", [])))
	# The table only grows (542 at M14; the Track 3b panel models added theirs): every key must still expand.
	_check(int(strs["key_count"]) >= 542, "a11y.ui_strings_542_keys", "got %d" % int(strs["key_count"]))
	_check(int(strs["expanded_count"]) == int(strs["key_count"]), "a11y.ui_strings_all_542_expanded",
		"%d of %d" % [int(strs["expanded_count"]), int(strs["key_count"])])
	_check(int(strs["placeholder_keys_checked"]) == int(strs["placeholder_keys_preserved"]), "a11y.ui_strings_placeholders_preserved")

	# InputBinder gamepad coverage
	var gp: Dictionary = report["gamepad"]
	_check(bool(gp["ok"]), "a11y.gamepad_coverage_ok", str(gp.get("errors", [])))
	_check(int(gp["conflict_count"]) == 0, "a11y.gamepad_zero_conflicts")
	# Every menu action the data has; there were thirteen, and never fewer (the map's three came on 24 December: 16).
	var cover := String(gp["menu_direct_coverage"]).split("/")
	_check(cover[0] == cover[1] and int(cover[1]) >= 13, "a11y.gamepad_menu_every_action", String(gp["menu_direct_coverage"]))
	_check(int(gp["direct_gamepad_bound"]) >= 38, "a11y.gamepad_direct_38_plus")
	_check(String(gp.get("pad_pages", "")) == "9/9", "a11y.gamepad_pad_pages_9_of_9")   # lane b-pad: slice pages by pad and keyboard
	_check((gp["uncovered_actions"] as Array).is_empty(), "a11y.gamepad_zero_uncovered_gameplay_actions")

	# Negative control 1: synthetic low-contrast skin MUST be rejected by WCAG + CVD audit
	var bad_skin := SkinLib.get_skin_spec("neutral")
	bad_skin["id"] = "synthetic_low_contrast"
	bad_skin["ground_hex"] = "#585858"
	bad_skin["ink_hex"] = "#6b6b6b"
	bad_skin["muted_ink_hex"] = "#606060"
	bad_skin["label_ink_hex"] = "#646464"
	bad_skin.erase("ground")
	bad_skin.erase("ink")
	bad_skin.erase("ink_muted")
	var bad_skin_res := AccessVerifierT.audit_skin_spec(bad_skin, 1080, 1.0)
	_check(not bool(bad_skin_res["ok"]), "a11y.neg_low_contrast_skin_rejected")
	_check((bad_skin_res["errors"] as Array).size() >= 6, "a11y.neg_low_contrast_wcag_and_cvd_errors", "errs=%d" % (bad_skin_res["errors"] as Array).size())

	# Negative control 2: synthetic colour-only red/green indicator group without shape cues MUST be rejected under CVD
	var bad_sem := {
		"id": "synthetic_color_only",
		"bg_hex": "#16110c",
		"min_contrast": 3.0,
		"items": [
			{"id": "danger", "label": "DANGER", "symbol": "●", "hex": "#b84434"},
			{"id": "healthy", "label": "HEALTHY", "symbol": "●", "hex": "#4a8e38"},
		],
	}
	var bad_sem_res := AccessVerifierT.audit_semantic_group(bad_sem)
	_check(not bool(bad_sem_res["ok"]), "a11y.neg_color_only_semantic_rejected")
	_check(not bool(bad_sem_res["unique_symbols"]), "a11y.neg_duplicate_symbol_detected")
	_check(int(bad_sem_res["pair_failures"]) > 0, "a11y.neg_cvd_pair_collapse_detected")

	# CVD neutral-gray invariance math check (Machado matrices preserve grays)
	var gray := Color(0.5, 0.5, 0.5)
	for mode: String in AccessVerifierT.CVD_MODES:
		var sg := AccessVerifierT.simulate_cvd(gray, mode)
		_check(absf(sg.r - 0.5) < 0.01 and absf(sg.g - 0.5) < 0.01 and absf(sg.b - 0.5) < 0.01, "a11y.cvd_gray_invariant_%s" % mode)

	_det["a11y_digest"] = String(report["digest"])
	var orphan1 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphan1 == orphan0, "a11y.zero_orphan_leaks", "before=%d after=%d" % [orphan0, orphan1])


# ==============================================================================
# 4. MinSpecSignoff
# ==============================================================================

func _test_min_spec_signoff() -> void:
	var report := MinSpecT.run_full_signoff(TEST_SEED)
	_check(bool(report["ok"]), "minspec.full_signoff_ok")

	var chron: Dictionary = report["chronicle"]
	_check(bool(chron["ok"]), "minspec.chronicle_budget_ok", "ms/day=%.3f %s" % [float(chron.get("ms_per_day", -1.0)), String(chron.get("error", ""))])
	_check(int(chron["tick_delta"]) > 0, "minspec.chronicle_ticks_advanced")

	var vox: Dictionary = report["voxel_volume"]
	_check(bool(vox["ok"]), "minspec.voxel_volume_budget_ok", "mesh=%.2fms col=%.2fms" % [float(vox.get("mesh_ms", -1.0)), float(vox.get("collision_ms", -1.0))])
	_check(int(vox["mesh_vertex_count"]) > 0 and int(vox["collision_vertex_count"]) > 0, "minspec.voxel_non_empty_geometry")

	var sched: Dictionary = report["region_schedules"]
	_check(bool(sched["ok"]), "minspec.region_schedules_1280_under_5ms", "avg=%.3fms max=%.3fms" % [float(sched.get("avg_step_ms", -1.0)), float(sched.get("max_step_ms", -1.0))])
	_check(int(sched["actor_count"]) == 1280, "minspec.region_schedules_1280_actors")
	_check(float(sched["max_step_ms"]) < 5.0, "minspec.region_schedules_strictly_under_5ms")

	var skins: Dictionary = report["ui_skins"]
	_check(bool(skins["ok"]), "minspec.uiskin_13_budget_ok", "cold_avg=%.2fms cached=%.3fms" % [float(skins.get("cold_avg_ms", -1.0)), float(skins.get("cached_total_ms", -1.0))])
	_check(int(skins["built_count"]) == 13, "minspec.uiskin_all_13_built")

	var foley: Dictionary = report["procedural_foley"]
	_check(bool(foley["ok"]), "minspec.foley_budget_ok", "avg=%.2fms stem=%.2fms" % [float(foley.get("avg_cue_ms", -1.0)), float(foley.get("stem_ms", -1.0))])
	_check(bool(foley["all_cues_clean"]) and bool(foley["stem_clean"]), "minspec.foley_and_stem_hygiene_ok")

	var leaks: Dictionary = report["leaks"]
	_check(bool(leaks["ok"]), "minspec.zero_leaks_ok", String(leaks.get("error", "")))
	_check(int(leaks["orphan_delta"]) == 0, "minspec.zero_orphan_delta")
	_check(int(leaks["physics_objects_delta"]) == 0, "minspec.zero_physics_delta")
	_check(int(leaks["custom_rid_delta"]) == 0, "minspec.zero_rid_delta")

	var vdig := String(report["verdict_digest"])
	_check(vdig.length() == 64, "minspec.verdict_digest_sha256")
	_det["minspec_verdict"] = MinSpecT.deterministic_verdict(report)

	print("MIN_SPEC_SUMMARY: chron=%.2fms/d vox_mesh=%.2fms vox_col=%.2fms sched1280=%.2fms skins13=%.1fms foley_avg=%.1fms orphans=%d rids=%d" % [
		float(chron["ms_per_day"]),
		float(vox["mesh_ms"]),
		float(vox["collision_ms"]),
		float(sched["avg_step_ms"]),
		float(skins["cold_total_ms"]),
		float(foley["avg_cue_ms"]),
		int(leaks["orphan_delta"]),
		int(leaks["custom_rid_delta"]),
	])


# ==============================================================================
# 5. Static Hygiene Audit across `game/polish/**`
# ==============================================================================

func _test_static_hygiene() -> void:
	var core_files: Array[String] = [
		"res://polish/adaptive_music.gd",
		"res://polish/photo_mode.gd",
		"res://polish/accessibility_verifier.gd",
		"res://polish/min_spec_signoff.gd",
	]
	var forbidden := [
		[r'\b(randf|randi|randf_range|randi_range|randomize)\s*\(', "raw engine RNG"],
		[r'\bRandomNumberGenerator\b', "raw RandomNumberGenerator"],
		[r'\b(var_to_bytes|store_var|get_var|bytes_to_var)\b', "forbidden binary serialization"],
		[r'^\s*func\s+(to_dict|from_dict)\s*\(', "unmapped to_dict/from_dict"],
		[r'\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b', "raw key/mouse token"],
		[r'static var (the_)?player\b', "player singleton"],
		[r'get_first_node_in_group\(&?"player"\)', "player group singleton"],
	]
	var compiled: Array = []
	for p: Array in forbidden:
		var rx := RegEx.new()
		rx.compile(String(p[0]))
		compiled.append([rx, String(p[1])])

	var total_hits := 0
	for fp: String in core_files:
		_check(FileAccess.file_exists(fp), "hygiene.file_exists_%s" % fp.get_file())
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for idx in lines.size():
			var ln := lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			for item: Array in compiled:
				if (item[0] as RegEx).search(ln) != null:
					total_hits += 1
					printerr("HYGIENE HIT %s:%d (%s): %s" % [fp, idx + 1, String(item[1]), ln.strip_edges()])
	_check(total_hits == 0, "hygiene.zero_violations_in_polish", "hits=%d" % total_hits)
	_det["hygiene_hits"] = total_hits


# ==============================================================================
# Helpers
# ==============================================================================

static func _make_test_rgb_image(w: int, h: int) -> Image:
	var data := PackedByteArray()
	data.resize(w * h * 3)
	for y in h:
		for x in w:
			var idx := (y * w + x) * 3
			var r := clampi(int(round((float(x) / float(maxi(1, w - 1))) * 220.0 + 25.0)), 0, 255)
			var g := clampi(int(round((float(y) / float(maxi(1, h - 1))) * 210.0 + 30.0)), 0, 255)
			var b := clampi(int(round((1.0 - float(x) / float(maxi(1, w - 1))) * 195.0 + 40.0)), 0, 255)
			data[idx] = r
			data[idx + 1] = g
			data[idx + 2] = b
	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, data)


static func _hash_image_bytes(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%dx%d|%d|" % [img.get_width(), img.get_height(), int(img.get_format())]).to_utf8_buffer())
	ctx.update(img.get_data())
	return ctx.finish().hex_encode()


static func _image_mean_rgb(img: Image) -> Vector3:
	var data := img.get_data()
	var n := maxi(1, img.get_width() * img.get_height())
	var sr := 0.0
	var sg := 0.0
	var sb := 0.0
	for i in n:
		sr += float(data[i * 3])
		sg += float(data[i * 3 + 1])
		sb += float(data[i * 3 + 2])
	return Vector3(sr / float(n), sg / float(n), sb / float(n))


static func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))
	DirAccess.remove_absolute(abs_dir)
