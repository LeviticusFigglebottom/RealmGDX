extends SceneTree
## Verification Suite A — Live-Play Audio Detox, Skyrim/Souls 3rd-Person Camera,
## Heroic Visual Scale, Hidden Village Kiosk Poles & Clean Onboarding Boot.
##
## Run headless TWICE and assert 0 failures, 0 leaked orphan nodes & bit-identical digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://tests/test_live_play_fixes_a.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _digest_parts: PackedStringArray = []
var _tmp_dirs: Array[String] = []
var _base_orphans := 0
var _base_amb_fx := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "", token: String = "") -> void:
	_digest_parts.append("%s|%s|%s" % [gid, "1" if cond else "0", token])
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _settle(phys_n := 3, ren_n := 2) -> void:
	for _i in phys_n:
		await physics_frame
	for _i in ren_n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _make_temp_dir(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("live_play_fixes_a_tmp_" + tag)
	_rm_tree(p)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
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


func _cleanup_temps() -> void:
	for d: String in _tmp_dirs:
		_rm_tree(d)
	_tmp_dirs.clear()


func _release_actions() -> void:
	for a: StringName in PlayerController.ACTIONS:
		if InputMap.has_action(a):
			Input.action_release(a)


func _run() -> void:
	print("==========================================================================")
	print("LIVE PLAY FIXES A -- AUDIO DETOX, SKYRIM/SOULS 3RD-PERSON & CLEAN VILLAGE")
	print("==========================================================================")
	if root != null:
		root.size = Vector2i(1600, 900)
	await _settle(2, 2)
	_base_orphans = _orphan_count()
	_base_amb_fx = _ambience_fx_count()

	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp_saves
	lv.prefs_dir = tmp_prefs
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6, 4)

	# ------------------------------------------------------------------
	# 1. Default 3rd-Person Skyrim/Souls Framing, Active Camera & Hero Scale
	# ------------------------------------------------------------------
	var pc := lv.player_ctrl
	var pa := lv.player_actor
	var cam_ok := pc != null and pc.cam != null and is_instance_valid(pc.cam) and pc.cam.current
	var tp_ok := (
		pc != null
		and pc.view == &"tp"
		# Camera overhaul (docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 0): centred behind the hero, boom 4.0 m,
		# pivot 1.40 m, default pitch -0.24, vertical FOV 52. The old gate asked for the close over-shoulder rig.
		and is_equal_approx(pc.tp_distance, PlayerController.TP_DISTANCE)
		and absf(pc.tp_shoulder) < 0.01
		and is_equal_approx(pc.tp_height, PlayerController.TP_PIVOT_HEIGHT)
		and absf(pc.cam_pitch) <= 0.30
		and pc.cam != null and pc.cam.fov <= 56.0
	)
	var scale_ok := (
		pa != null and pa.rig != null
		# Decided stature (docs/visual-audit/feel/README.md): the hero is measured against 60 villagers and
		# stays at scale 1.0, uniform. The old gate asked for the 1.25x "heroic" rig.
		and pa.rig.scale.is_equal_approx(Vector3.ONE)
		and absf(pa.rig.position.y) < 0.05
	)
	_gate("LFA-01", cam_ok and tp_ok and scale_ok,
		"LivingValley defaults to centred Souls-like 3rd-person (boom 4.0 m, FOV 52), active Camera3D & a hero at scale 1.0",
		"view=%s dist=%.2f sh=%.2f h=%.2f pitch=%.3f fov=%.1f cur=%s rig_scale=%s" % [
			String(pc.view) if pc != null else "none",
			pc.tp_distance if pc != null else -1.0,
			pc.tp_shoulder if pc != null else -1.0,
			pc.tp_height if pc != null else -1.0,
			pc.cam_pitch if pc != null else 0.0,
			pc.cam.fov if (pc != null and pc.cam != null) else 0.0,
			str(pc.cam.current if (pc != null and pc.cam != null) else false),
			str(pa.rig.scale if (pa != null and pa.rig != null) else Vector3.ZERO),
		],
		"%s|%.2f|%.2f|%.2f" % [
			String(pc.view) if pc != null else "",
			pc.tp_distance if pc != null else 0.0,
			pc.tp_shoulder if pc != null else 0.0,
			pa.rig.scale.y if (pa != null and pa.rig != null) else 0.0,
		])

	# ------------------------------------------------------------------
	# 2. Bulletproof 360 Mouse Orbit (MOUSE_MODE_CAPTURED) & Camera-Relative WASD
	# ------------------------------------------------------------------
	var prev_mouse_mode := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pc.force_captured_input_for_test = true
	var yaw0 := pc.cam_yaw
	var pitch0 := pc.cam_pitch

	# Push mouse motion through root Viewport even with a MOUSE_FILTER_STOP Control mounted -> _input MUST still orbit!
	var blocker := Control.new()
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	lv.hud.add_child(blocker)

	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(95.0, -30.0)
	root.push_input(mm)
	var yaw1 := pc.cam_yaw
	var pitch1 := pc.cam_pitch

	# Extreme upward & downward sweeps clamp cleanly within 3rd-person bounds [-1.15, +0.75]
	var mm_up := InputEventMouseMotion.new()
	mm_up.relative = Vector2(0.0, -4000.0)
	root.push_input(mm_up)
	var pitch_hi := pc.cam_pitch
	var mm_dn := InputEventMouseMotion.new()
	mm_dn.relative = Vector2(0.0, 4000.0)
	root.push_input(mm_dn)
	var pitch_lo := pc.cam_pitch

	lv.hud.remove_child(blocker)
	blocker.free()
	pc.force_captured_input_for_test = false

	# Reset pitch & turn camera 90 deg right, then hold move_forward -> hero walks along rotated camera forward!
	pc.cam_pitch = -0.09
	pc.cam_yaw = PI * 0.5
	pc.update_camera(0.016)
	var start_pos := pa.global_position
	var expected_fwd := Vector3(-sin(pc.cam_yaw), 0.0, -cos(pc.cam_yaw)).normalized()
	Input.action_press(&"move_forward")
	for _f in 25:
		await physics_frame
	Input.action_release(&"move_forward")
	await _settle(2, 1)
	var moved_vec := pa.global_position - start_pos
	var moved_flat := Vector3(moved_vec.x, 0.0, moved_vec.z)
	var align_dot := moved_flat.normalized().dot(expected_fwd) if moved_flat.length() > 0.05 else 0.0

	# Verify mouse recapture guard honors modal state
	var can_recap_calm := pc.can_recapture_mouse.is_valid() and bool(pc.can_recapture_mouse.call())
	lv.pause_menu.open()
	await _settle(1, 1)
	var blocked_in_pause := pc.can_recapture_mouse.is_valid() and not bool(pc.can_recapture_mouse.call())
	lv.pause_menu.close()
	await _settle(1, 1)
	Input.mouse_mode = prev_mouse_mode

	var orbit_ok := (
		absf(yaw1 - yaw0) > 0.15
		and pitch1 > pitch0 + 0.05
		and pitch_hi <= PlayerController.TP_PITCH_MAX + 0.001
		and pitch_lo >= PlayerController.TP_PITCH_MIN - 0.001
		and moved_flat.length() > 0.35
		and align_dot > 0.85
		and can_recap_calm
		and blocked_in_pause
	)
	_gate("LFA-02", orbit_ok,
		"Mouse motion under MOUSE_MODE_CAPTURED rotates cam_yaw/cam_pitch (clamped) & WASD moves relative to camera yaw",
		"dyaw=%.3f dpitch=%.3f clamp=[%.2f,%.2f] moved=%.2fm dot=%.2f recap=%s/%s" % [
			yaw1 - yaw0, pitch1 - pitch0, pitch_lo, pitch_hi, moved_flat.length(), align_dot,
			str(can_recap_calm), str(not blocked_in_pause),
		],
		"orbit=%s|dot=%.2f" % [str(orbit_ok), snappedf(align_dot, 0.01)])

	# ------------------------------------------------------------------
	# 3. Audio Detox: Zero 3s Synth Loops, Quiet Studio Ambience & Anti-Spam Cooldown
	# ------------------------------------------------------------------
	var ac := lv.hud_orchestrator.acoustics_director
	var md := lv.hud_orchestrator.music_director
	var sb := lv.sound_bank

	ac.tick(0.5)
	var ac_proc_silent := true
	for i in ac._bed_players.size():
		var bp := ac._bed_players[i]
		if ac._bed_sources[i] == "procedural" and (bp.playing or bp.volume_db > SpatialAcousticsDirector.SILENT_DB + 0.5):
			ac_proc_silent = false
	for lid_v: Variant in ac._overlay_players.keys():
		var lid := lid_v as StringName
		var op := ac._overlay_players[lid] as AudioStreamPlayer
		if String(ac._overlay_sources.get(lid, "procedural")) == "procedural" and (op.playing or op.volume_db > SpatialAcousticsDirector.SILENT_DB + 0.5):
			ac_proc_silent = false

	# Village music resolves to real studio shop_theme (soft <= -17.5 dB); procedural states stay silent!
	var init_mood := md.current_state()
	md.tick_music(3.0)
	var msnap_village := md.mixer_snapshot()
	var village_ch := int(msnap_village["active_channel"])
	var village_db := float(msnap_village["ch%d_db" % village_ch])
	var village_src := md._ch_sources[village_ch]

	md.set_state(AdaptiveMusicDirector.STATE_WILDERNESS_TRAVEL, 0.0)
	md.tick_music(0.5)
	var wild_ch := md._active_idx
	var wild_silent := (not md._players[wild_ch].playing) and md._players[wild_ch].volume_db <= AdaptiveMusicDirector.SILENT_DB + 0.5

	# SoundBank ambience quiet <= -12 dB (target -15 dB)
	sb.tick_crossfade(3.0)
	var amb_st := sb.ambience_state()
	var amb_ch := int(amb_st["active_channel"])
	var amb_target_lin := float(amb_st["ch%d_target" % amb_ch])
	var amb_target_db := linear_to_db(maxf(amb_target_lin, SoundBank.MIN_LINEAR_GAIN))

	# Per-cue anti-spam cooldown prevents rapid duplicate playback within 0.14 s
	sb.enforce_cue_cooldown_in_headless = true
	var r3d_1 := sb.play_3d(&"step_stone", Vector3.ZERO, SoundBank.BUS_SFX, 42, 0)
	var r3d_2 := sb.play_3d(&"step_stone", Vector3.ZERO, SoundBank.BUS_SFX, 42, 0)
	var rui_1 := sb.play_ui(&"ui_click", 42, 0)
	var rui_2 := sb.play_ui(&"ui_click", 42, 0)
	sb.enforce_cue_cooldown_in_headless = false

	var cooldown_ok := (
		sb.cue_cooldown_sec >= 0.12
		and bool(r3d_1.get("ok", false)) and not bool(r3d_1.get("throttled", false))
		and bool(r3d_2.get("ok", false)) and bool(r3d_2.get("throttled", false)) and not bool(r3d_2.get("playing", true))
		and bool(rui_1.get("ok", false)) and not bool(rui_1.get("throttled", false))
		and bool(rui_2.get("ok", false)) and bool(rui_2.get("throttled", false)) and not bool(rui_2.get("playing", true))
	)
	var audio_ok := (
		ac.suppress_procedural_audio_in_live_play
		and ac_proc_silent
		and md.suppress_procedural_stems_in_live_play
		and init_mood == AdaptiveMusicDirector.STATE_PEACEFUL_SETTLEMENT
		and village_src == "disk"
		and village_db <= -17.5
		and wild_silent
		and amb_target_db <= -12.0
		and cooldown_ok
	)
	_gate("LFA-03", audio_ok,
		"Procedural 3s synth loops muted, studio music soft <=-18dB, ambience <=-15dB & anti-spam cooldown active",
		"ac_mute=%s md_mute=%s mood=%s(%s %.1fdB) wild_silent=%s amb=%.1fdB cd=%s" % [
			str(ac.suppress_procedural_audio_in_live_play and ac_proc_silent),
			str(md.suppress_procedural_stems_in_live_play),
			String(init_mood), village_src, village_db, str(wild_silent), amb_target_db, str(cooldown_ok),
		],
		"%s|%.1f|%.1f|%s" % [String(init_mood), snappedf(village_db, 0.5), snappedf(amb_target_db, 0.5), str(cooldown_ok)])

	# ------------------------------------------------------------------
	# 4. Hidden Kiosk Poles, Zero Waystone Prompt/Interact & Suppressed Onboarding
	# ------------------------------------------------------------------
	var kiosks_hidden := (
		not lv.show_legacy_kiosk_props
		and lv.pillar_hub != null and not lv.pillar_hub.visible
		and lv.activity_stations != null and not lv.activity_stations.visible
		and lv.road_encounters != null and not lv.road_encounters.visible
		and lv.wilderness_sites != null and not lv.wilderness_sites.visible
	)
	var spawn_prompt := lv.hud._resolve_parent_proximity_prompt(lv, lv.world.world_pos(Vector3(lv.world.anchors.spawn_road)))
	var ws_guild := lv.pillar_hub.get_waystone("grand_guild_post")
	# Where the hidden kiosk pole stood (polish-r4: the waystone itself now stands on a standing stone by the road,
	# ValleyWaystoneStones, and answers [E] there; the pole's old spot must stay dead).
	var ws_pos: Vector3 = ws_guild.get("kiosk_pos", ws_guild["world_pos"]) as Vector3
	var ws_prompt := lv.hud._resolve_parent_proximity_prompt(lv, ws_pos + Vector3(0.0, 0.1, 0.8))

	# Standing directly beside the hidden Guild Hall Post and pressing [E] must NOT open hidden Waystone Codex!
	lv.last_waystone_receipt.clear()
	lv.world.teleport_player(pa, ws_pos + Vector3(0.0, 0.1, 0.8))
	lv.action_context_interact()
	var ws_blocked := (not lv.hud_orchestrator.is_codex_open()) and lv.last_waystone_receipt.is_empty()

	# OnboardingOverlay suppressed on boot AND stays suppressed after PauseMenu open/close!
	var onb := lv.hud_orchestrator.onboarding_overlay
	var onb_hidden_boot := onb != null and not onb.is_effectively_visible(lv.local_slot)
	lv.pause_menu.open()
	await _settle(1, 1)
	lv.pause_menu.close()
	await _settle(1, 1)
	var onb_hidden_after_pause := onb != null and not onb.is_effectively_visible(lv.local_slot)

	var clean_village_ok := (
		kiosks_hidden
		and spawn_prompt.find("Guild Hall") == -1
		and ws_prompt.find("Guild Hall") == -1
		and ws_blocked
		and onb_hidden_boot
		and onb_hidden_after_pause
	)
	_gate("LFA-04", clean_village_ok,
		"ValleyPillarHub poles hidden, zero hidden kiosk prompts/[E] hijack & OnboardingOverlay suppressed cleanly",
		"kiosks_hidden=%s spawn_prompt='%s' ws_prompt='%s' ws_blocked=%s onb_hidden=%s/%s" % [
			str(kiosks_hidden), spawn_prompt, ws_prompt, str(ws_blocked), str(onb_hidden_boot), str(onb_hidden_after_pause),
		],
		"kiosk=%s|ws_blk=%s|onb=%s" % [str(kiosks_hidden), str(ws_blocked), str(onb_hidden_boot and onb_hidden_after_pause)])

	# ------------------------------------------------------------------
	# 5. Clean 0-Orphan Teardown & Audio Bus FX Hygiene
	# ------------------------------------------------------------------
	_release_actions()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	_cleanup_temps()
	await _settle(3, 4)

	var orphan_delta := _orphan_count() - _base_orphans
	var amb_fx_delta := _ambience_fx_count() - _base_amb_fx
	_gate("LFA-05", orphan_delta == 0 and amb_fx_delta == 0,
		"Full LivingValley teardown leaves 0 leaked orphan nodes & exact Ambience bus FX",
		"orphan_delta=%d amb_fx_delta=%d" % [orphan_delta, amb_fx_delta],
		"orph=%d|fx=%d" % [orphan_delta, amb_fx_delta])

	var digest := "\n".join(_digest_parts).sha256_text()
	print("==========================================================================")
	print("LIVE_PLAY_FIXES_A_DIGEST=%s" % digest)
	print("LIVE_PLAY_FIXES_A_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
