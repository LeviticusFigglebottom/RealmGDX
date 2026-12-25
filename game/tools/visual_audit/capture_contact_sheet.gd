extends SceneTree
## The 12-shot visual audit contact sheet (docs/CLAUDE_VISUAL_AUDIT_BRIEF.md section 4, tools/visual_audit/shots.json).
## Drives the REAL scenes (title screen, living valley) to fixed poses in a real Forward+ window and saves one PNG per
## shot, part and resolution, named as `python tools/visual_audit/contact_sheet.py list` prints them.
## Run (never headless):
##   godot --path game --script res://tools/visual_audit/capture_contact_sheet.gd -- out=<dir> [only=03,07] [res=1920x1080]
## Gear turnarounds (8 angles of one figure tiled into one 1920x1080 sheet, native pixels), instead of the shots:
##   ... -- out=<dir> turn=hero:arming_sword+heater_shield,hero:great_dane_axe,villager,patron,bandit [armour=soldier]
##   hero:<archetype>[+<shield>] is the player; villager and bandit are the nearest live ones; patron is an inn
##   patron's rig stood in the valley (patrons live in the inn bubble, which the valley does not load).
## Nothing here stages a diorama: every shot is the scene a player gets, with the player moved and the clock set.

const RES_ALL: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1280, 720)]
const SMALL_ONLY: Array[String] = ["02", "03"]   # shots that also get a 1280x720 capture
const BARK_SPEAKER := "merchant"
const BARK_TEXT := "Fine goods, fair weight."

var _out := "user://visual_audit"
var _only: Array[String] = []
var _res_filter: Array[Vector2i] = []
var _lv: Node
var _res := Vector2i(1920, 1080)
var _log: Array[String] = []
var _hour := -1
var _cam_local := Transform3D.IDENTITY
var _cam_local_saved := false
var _extras := false
var _extras_ui_only := false
var _turn: Array[String] = []


## Where the gear and pose shots stand: on the east highroad, clear of the villagers' walking routes (the
## first spot, 7.5 m west of here, had people walking through the frame).
const POSE_SPOT := Vector2(13.5, -0.6)


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			for s in a.substr(5).split(",", false):
				_only.append(s)
		elif a == "extras=1":
			_extras = true
		elif a == "extras=ui":   # the UI surfaces only (x10 hub pages .. x26), without the world walk
			_extras = true
			_extras_ui_only = true
		elif a.begins_with("turn="):
			for s in a.substr(5).split(",", false):
				_turn.append(s)
		elif a.begins_with("armour="):
			GearLayers.set_kit_for_slot(0, StringName(a.substr(7)))
		elif a.begins_with("res="):
			for s in a.substr(4).split(",", false):
				var p := s.split("x")
				_res_filter.append(Vector2i(int(p[0]), int(p[1])))
	call_deferred("_run")


func _want(id: String) -> bool:
	if _res == Vector2i(1280, 720) and not (id in SMALL_ONLY):
		return false
	return _only.is_empty() or id in _only


func _note(s: String) -> void:
	print("capture: ", s)
	_log.append(s)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _set_res(res: Vector2i) -> void:
	_res = res
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(res)
	await _frames(8)
	var got := DisplayServer.window_get_size()
	if got != res:
		_note("WARNING window is %s, wanted %s" % [got, res])


func _save(name: String) -> void:
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "%s/%s_%dx%d.png" % [_out, name, _res.x, _res.y]
	if img.get_size() != _res:
		_note("WARNING %s is %s, resizing to %s" % [name, img.get_size(), _res])
		img.resize(_res.x, _res.y, Image.INTERPOLATE_LANCZOS)
	var err := img.save_png(path)
	_note("%s %s" % ["saved" if err == OK else "FAILED", path])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_contact_sheet: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_note("gpu: %s | %s | renderer %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(),
		ProjectSettings.get_setting("rendering/renderer/rendering_method")])
	var resolutions: Array[Vector2i] = RES_ALL if _res_filter.is_empty() else _res_filter
	# Shot 01: the title screen, alone, as it first appears.
	var do_title := (_only.is_empty() and _turn.is_empty()) or "01" in _only
	if do_title:
		var menu: Node = (load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate()
		root.add_child(menu)
		await _seconds(2.5)
		for res: Vector2i in resolutions:
			if res == Vector2i(1280, 720):
				continue
			await _set_res(res)
			await _seconds(0.6)
			await _save("01_title")
		menu.queue_free()
		await _frames(10)
	if _only.size() == 1 and _only[0] == "01":
		_finish()
		return

	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _seconds(6.0)
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	var q := load("res://polish/graphics_quality.gd")
	_note("quality as the game starts: %s" % str(q.call("get_current_preset_name")))
	if _extras:
		await _set_res(Vector2i(1920, 1080))
		await _save("x00_first_frame_as_played")
	q.call("apply_preset", "High", _lv, root)
	_note("quality for the sheet: %s" % str(q.call("get_current_preset_name")))
	await _frames(10)

	if not _turn.is_empty():
		await _set_res(Vector2i(1920, 1080))
		await _turnarounds()
		if _only.is_empty():
			_finish()
			return
	for res: Vector2i in resolutions:
		await _set_res(res)
		await _valley_shots()
	if _extras:
		await _set_res(Vector2i(1920, 1080))
		await _extra_shots()
	_finish()


func _finish() -> void:
	var f := FileAccess.open(_out + "/capture_log.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_log) + "\n")
		f.close()
	quit()


# ---------------------------------------------------------------- helpers

func _world() -> Variant:
	return _lv.get("world")


func _actor() -> Node3D:
	return _lv.get("player_actor") as Node3D


func _pc() -> Variant:
	return _lv.get("player_ctrl")


func _set_hour(hour: int) -> void:
	# At baseline the valley's clock is the Chronicle tick, which sits at midnight for a new journey and does not move
	# during play (see BASELINE.md). The shots name a time of day, so this hands the game's own AtmosphereRig the same
	# weather snapshot with the hour replaced. Nothing else about the scene changes.
	_hour = hour
	var session: Variant = _lv.get("session")
	var w: Variant = _world()
	var snap: Dictionary = (session.call("sync_weather_to_world", String(w.get("biome_id")), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = hour
	snap["minute"] = 0
	var c := _actor().global_position
	var rig: Variant = _lv.get("atmosphere_rig")
	if rig != null:
		rig.call("set_hour", float(hour), true)
		rig.call("apply_snapshot", snap, {"target_center": Vector3(c.x, c.y - 1.2, c.z), "volume_radius": 18.0, "volume_height": 13.0,
			"apply_shader_globals": true, "precip_density_scale": 1.0})
	await _frames(4)


## Puts the hero at (x, z) on the ground, looking toward `look` (x, z), with the game's own third-person camera.
func _place(x: float, z: float, look: Vector2, pitch := PlayerController.TP_INITIAL_PITCH) -> void:
	var w: Variant = _world()
	var y := float(w.call("ground_y_at", x, z)) + 0.4
	var a := _actor()
	w.call("teleport_player", a, Vector3(x, y, z))
	var d := (look - Vector2(x, z)).normalized()
	a.set("face_yaw", atan2(d.x, d.y))
	a.rotation.y = atan2(d.x, d.y)
	var pc: Variant = _pc()
	if _cam_local_saved:
		(pc.get("cam") as Camera3D).transform = _cam_local
		_cam_local_saved = false
	pc.set("camera_override", false)
	if String(pc.get("view")) != "tp":
		pc.call("set_view", &"tp")
	pc.set("cam_yaw", atan2(-d.x, -d.y))
	pc.set("cam_pitch", pitch)
	await _seconds(1.6)   # land, let the spring camera and the streamer settle
	_note("placed hero %s cam %s view %s" % [a.global_position.snappedf(0.1), (pc.get("cam") as Camera3D).global_position.snappedf(0.1), pc.get("view")])
	if _hour >= 0:
		await _set_hour(_hour)


## Free camera for the gear shots: `dist` metres from the hero's chest, at `angle` radians round from the hero's front.
func _orbit_cam(angle: float, dist: float, height := 1.25, look_height := 1.05) -> void:
	var a := _actor()
	var pc: Variant = _pc()
	var cam := pc.get("cam") as Camera3D
	if not _cam_local_saved:
		_cam_local = cam.transform   # the controller moves the camera's parent; keep its local pose to hand back
		_cam_local_saved = true
	pc.set("camera_override", true)
	var fy := float(a.get("face_yaw"))
	var fwd := Vector3(sin(fy + angle), 0.0, cos(fy + angle))
	var eye := a.global_position + fwd * dist + Vector3(0, height, 0)
	cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(a.global_position + Vector3(0, look_height, 0), Vector3.UP)
	cam.make_current()
	await _frames(6)


func _equip(slot: int, archetype := "", shield := "") -> void:
	if archetype != "":
		_lv.call("action_equip_weapon_in_slot", slot, archetype, "steel", shield)
	_lv.call("action_select_weapon_slot", slot)
	await _seconds(0.5)


func _close_everything() -> void:
	var pm: Variant = _lv.get("pause_menu")
	if pm != null and bool(pm.get("visible")):
		pm.call("close", false)
	var orch: Variant = _lv.get("hud_orchestrator")
	if orch != null and (orch as Object).has_method("close_screens"):
		orch.call("close_screens")
	var fsm: Variant = _actor().get("fsm")
	if fsm != null:
		fsm.call("set_block", false)
	_lv.call("_set_bow_rig_draw", 0.0)
	_lv.call("_set_staff_rig_charge", 0.0)
	await _frames(4)


# ---------------------------------------------------------------- the shots

func _valley_shots() -> void:
	var lm: Dictionary = _world().call("get_landmarks")
	var square := Vector2(0.0, -6.0)

	if _want("02"):
		await _set_hour(12)
		await _place(0.0, 2.0, square)
		var pm: Variant = _lv.get("pause_menu")
		pm.call("open")
		await _seconds(0.6)
		await _save("02a_pause_column")
		pm.call("_show_settings_view", true, false)
		await _seconds(0.5)
		# One shot per settings tab when the pause menu's settings is the tabbed window (res://ui/settings_window.gd);
		# a build whose settings is a single view gets the same view four times, as the baseline did.
		var sw: Variant = pm.call("settings_window") if pm.has_method("settings_window") else null
		for part: Array in [["02b_pause_settings_graphics", "display"], ["02c_pause_settings_audio", "audio"],
				["02d_pause_settings_controls", "controls"], ["02e_pause_settings_gameplay", "gameplay"],
				["02f_pause_settings_accessibility", "accessibility"]]:
			if sw != null and sw.has_method("select_tab"):
				sw.call("select_tab", String(part[1]))
				await _frames(4)
			elif String(part[1]) == "accessibility":
				continue
			await _save(String(part[0]))
		pm.call("_show_settings_view", false, false)
		await _close_everything()

	if _want("03"):
		await _set_hour(12)
		var re: Dictionary = _lv.call("get_road_encounter_positions")
		var mpos: Vector3 = re.get("salt_caravan", Vector3(16.8, 3.3, -1.8))
		await _place(mpos.x - 3.2, mpos.z + 1.4, Vector2(mpos.x, mpos.z))
		await _equip(1)
		var strip := _lv.get("caption_strip") as CaptionStrip
		strip.clear_captions()
		strip.push_caption(&"bark_merchant", BARK_TEXT, SoundBank.BUS_VOICE, BARK_SPEAKER, false)
		await _seconds(0.5)
		await _save("03_hud_caption")
		strip.clear_captions()

	if _want("04") or _want("05") or _want("06"):
		await _set_hour(12)
		await _place(POSE_SPOT.x, POSE_SPOT.y, Vector2(POSE_SPOT.x + 14.0, POSE_SPOT.y - 0.9))   # on the east highroad just outside the crossroads
		if _want("04"):
			await _equip(1, "arming_sword", "heater_shield")
			var names := ["04a_turnaround_front", "04c_turnaround_left", "04b_turnaround_back", "04d_turnaround_right"]
			for i in 4:
				await _orbit_cam(float(i) * PI * 0.5, 3.0)
				await _save(names[i])
		if _want("05"):
			await _equip(1, "arming_sword", "heater_shield")
			await _orbit_cam(-0.6, 2.5)
			await _save("05a_sword_shield_idle")
			_actor().get("fsm").call("set_block", true)
			await _seconds(0.7)
			await _orbit_cam(-0.6, 2.5)
			await _save("05b_sword_shield_block")
			_actor().get("fsm").call("set_block", false)
			await _seconds(0.4)
		if _want("06"):
			var kits := [["06a_poses_dane_axe", "great_dane_axe"], ["06b_poses_warhammer", "lucerne_warhammer"], ["06c_poses_spear", "ash_spear"],
				["06d_poses_bow", "recurve_bow"], ["06e_poses_staff", "spell_staff"]]
			for k: Array in kits:
				await _equip(2, String(k[1]))
				if k[1] == "recurve_bow":
					# The ready stance first (06d), then a draw held the way the game holds one: the attack
					# button down, the FSM waiting at the end of its wind-up (06f side-on, 06g as played).
					await _orbit_cam(-0.6, 3.0)
					await _save(String(k[0]))
					var fsm: Variant = _actor().get("fsm")
					fsm.call("begin_attack", &"right", true)
					await _seconds(1.6)
					_note("shot 06f: bow fsm state %s draw %.2f rig draw %.2f" % [str(fsm.get("state")), float(fsm.call("draw_amount")), float(_actor().get("anim").get("bow_draw_weight"))])
					await _orbit_cam(-1.35, 3.0)
					await _save("06f_poses_bow_drawn")
					var pcb: Variant = _pc()
					(pcb.get("cam") as Camera3D).transform = _cam_local
					_cam_local_saved = false
					pcb.set("camera_override", false)
					await _seconds(0.8)
					await _save("06g_bow_drawn_in_play")
					fsm.call("feint")
					await _seconds(0.3)
					_lv.call("_set_bow_rig_draw", 0.0)
					_actor().get("anim").set("bow_draw_weight", 0.0)
					continue
				elif k[1] == "spell_staff":
					# The bow shots end in a feint, which leaves the guard up: 06e used to show the staff's block.
					var sf: Variant = _actor().get("fsm")
					sf.call("set_block", false)
					await _seconds(0.6)
					_note("shot 06e: staff fsm state %s block_w %.2f" % [str(sf.get("state")), float(_actor().get("anim").get("block_w"))])
					_lv.call("_set_staff_rig_charge", 1.0)
					await _seconds(0.5)
					await _orbit_cam(-1.35, 3.0)
					await _save("06h_poses_staff_side")
				await _seconds(0.5)
				await _orbit_cam(-0.6, 3.0)
				await _save(String(k[0]))
				_lv.call("_set_bow_rig_draw", 0.0)
				_lv.call("_set_staff_rig_charge", 0.0)
			# put the default loadout back in slot 2
			_lv.call("action_equip_weapon_in_slot", 2, "great_dane_axe", "steel", "")
		await _place(POSE_SPOT.x, POSE_SPOT.y, Vector2(POSE_SPOT.x + 14.0, POSE_SPOT.y - 0.9))
		await _equip(1)

	if _want("07"):
		await _set_hour(10)
		await _place(0.0, 7.0, square)
		await _save("07_belorgard_square")

	if _want("08"):
		await _set_hour(17)
		var tav: Vector3 = lm.get("tavern", Vector3(-28, 2.5, -24))
		var door: Vector3 = lm.get("tavern_door", Vector3(-14.5, 3.2, -14.5))
		var dir := (Vector2(door.x, door.z) - Vector2(tav.x, tav.z)).normalized()
		# 5 m out, not 8: from 8 m the lens stood against a bunting pole that cut the left third of the frame, and a
		# step to the right puts it under a stall's awning (rehearsal of the Phase A audit, 2026-12-17).
		var stand := Vector2(door.x, door.z) + dir * 5.0
		await _place(stand.x, stand.y, Vector2(tav.x, tav.z), 0.02)
		await _save("08_cottage_flagon")

	if _want("09"):
		await _set_hour(12)
		var br: Vector3 = lm.get("stone_bridge", Vector3(-66, 2.3, 6))
		await _place(br.x + 26.0, br.z - 3.0, Vector2(br.x, br.z))
		await _save("09_highroad_bridge_mill")

	if _want("10"):
		await _set_hour(17)
		# Baseline geography: the shrine sits on the east highroad and the watchtower is 180 m south-west, so no one
		# frame holds both. This is the Deepwood trail looking along it; BASELINE.md notes the mismatch with the brief.
		await _place(68.3, 104.0, Vector2(92.0, 120.0))
		await _save("10_deepwood_shrine_tower")

	if _want("11"):
		await _set_hour(12)
		await _combat_shots()

	if _want("13"):
		await _first_person_family_shots()

	if _want("12"):
		await _set_hour(12)
		await _place(0.0, 7.0, square)
		var orch: Variant = _lv.get("hud_orchestrator")
		var ph: Variant = orch.get("perf_telemetry_hud") if orch != null else null
		if ph != null:
			ph.call("set_hud_enabled", true, 0)
		await _seconds(1.5)
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		_note("shot 12 at %s: draw calls %d, fps %d" % [_res, dc, int(Engine.get_frames_per_second())])
		await _save("12_safe_zone_perf")
		if ph != null:
			ph.call("set_hud_enabled", false, 0)


func _nearest_enemy(prefix: String) -> Dictionary:
	var ce: Variant = _lv.get("combat_encounters")
	var best := {}
	var bd := 1e9
	for t_v: Variant in ce.call("_all_targets"):
		var t := t_v as Dictionary
		if not String(t.get("id", "")).begins_with(prefix):
			continue
		var p: Vector3 = t.get("pos", Vector3.ZERO)
		var d := p.distance_to(_actor().global_position)
		if d < bd:
			bd = d
			best = t
	return best


func _combat_shots() -> void:
	var ca: Dictionary = _world().call("get_combat_anchors")
	var camp: Dictionary = ca.get("watchtower_bandit_camp", {})
	var c: Vector3 = camp.get("center", Vector3(-42, 20.6, 172))
	await _place(c.x + 6.0, c.z - 6.0, Vector2(c.x, c.z))
	await _equip(1, "arming_sword", "heater_shield")
	var pc: Variant = _pc()
	var got_windup := false
	var got_block := false
	var prev_state := ""
	var end := Time.get_ticks_msec() + 45000
	var a := _actor()
	while Time.get_ticks_msec() < end and not (got_windup and got_block):
		await process_frame
		var e := _nearest_enemy("bandit")
		if e.is_empty():
			break
		var ep: Vector3 = e.get("pos", c)
		var d := Vector2(ep.x - a.global_position.x, ep.z - a.global_position.z)
		if d.length() > 0.05:
			var n := d.normalized()
			a.set("face_yaw", atan2(n.x, n.y))
			# Locked on, the game's own camera frames both fighters; until the lock takes, look at the enemy.
			if not bool(pc.call("is_locked")):
				pc.set("cam_yaw", atan2(-n.x, -n.y))
				if d.length() < 14.0:
					pc.call("press_lock_on")
		var st := String(e.get("state", ""))
		if st == "windup" and not got_windup and d.length() < 4.5:
			await _frames(6)
			await _save("11a_combat_windup")
			got_windup = true
			a.get("fsm").call("set_block", true)
		elif got_windup and not got_block and String((_lv.get("last_enemy_attack_event") as Dictionary).get("result", "")) in ["blocked", "guard_broken"]:
			# The blow has just landed on the guard: the spark lives 0.34 s, so save while it is in the air.
			await _frames(3)
			var fx: Variant = _lv.get("combat_feedback_vfx")
			var ev: Dictionary = _lv.get("last_enemy_attack_event")
			_note("shot 11b: %s by %s, %d spark cubes live, %d fps" % [ev.get("result", ""), ev.get("attacker_id", ""), int(fx.call("live_cube_count")) if fx != null else -1, int(Engine.get_frames_per_second())])
			await _save("11b_combat_block_spark")
			got_block = true
		prev_state = st
	if not got_windup:
		_note("WARNING shot 11a: no bandit wind-up within 45 s; saving the frame as it stands")
		await _save("11a_combat_windup")
	if not got_block:
		_note("WARNING shot 11b: no blocked blow seen; saving the frame as it stands")
		a.get("fsm").call("set_block", true)
		await _seconds(0.5)
		await _save("11b_combat_block_spark")
	a.get("fsm").call("set_block", false)
	await _first_person_combat_shot(c)
	var vit: Variant = a.get("vitals")
	_note("combat: enemy state at end %s, parry event %s" % [prev_state, str(_lv.get("last_parry_event"))])
	if vit != null:
		_note("combat: player vitals %s" % str(vit))


## The same fight through the hero's eyes: first person, an enemy winding up, its telegraph and the crosshair.
func _first_person_combat_shot(c: Vector3) -> void:
	var pc: Variant = _pc()
	var a := _actor()
	if bool(pc.call("is_locked")):
		pc.call("press_lock_on")
	pc.call("set_view", &"fp")
	a.get("fsm").call("set_block", true)       # guard up between shots so the hero lives to see the wind-up
	var end := Time.get_ticks_msec() + 30000
	var got := false
	while Time.get_ticks_msec() < end and not got:
		await process_frame
		var e := _nearest_enemy("bandit")
		if e.is_empty():
			break
		var ep: Vector3 = e.get("pos", c)
		var d := Vector2(ep.x - a.global_position.x, ep.z - a.global_position.z)
		if d.length() > 0.05:
			var n := d.normalized()
			a.set("face_yaw", atan2(n.x, n.y))
			pc.set("cam_yaw", atan2(-n.x, -n.y))
			pc.set("cam_pitch", -0.05)
		if String(e.get("state", "")) == "windup" and d.length() < 4.5:
			a.get("fsm").call("set_block", false)
			await _frames(8)
			var fx: Variant = _lv.get("combat_feedback_vfx")
			_note("shot 11c: %d telegraph cubes, %d spark cubes live" % [int(fx.call("telegraph_cube_count")) if fx != null else -1, int(fx.call("live_cube_count")) if fx != null else -1])
			await _save("11c_first_person_windup")
			got = true
	if not got:
		_note("WARNING shot 11c: no bandit wind-up in first person within 30 s; saving the frame as it stands")
		await _save("11c_first_person_windup")
	a.get("fsm").call("set_block", false)
	pc.call("set_view", &"tp")


## First person at rest and on guard with each weapon family (VOXEL_GEAR_SPEC G-9): the view model's
## forearms, weapon and shield, with how much of the screen they cover and where.
func _first_person_family_shots() -> void:
	await _set_hour(12)
	await _place(POSE_SPOT.x, POSE_SPOT.y, Vector2(POSE_SPOT.x + 14.0, POSE_SPOT.y - 0.9))
	var pc: Variant = _pc()
	var kits := [["13a_fp_sword_shield", 1, "arming_sword", "heater_shield"], ["13b_fp_dane_axe", 2, "great_dane_axe", ""],
		["13c_fp_spear", 2, "ash_spear", ""], ["13d_fp_bow", 2, "recurve_bow", ""], ["13e_fp_staff", 2, "spell_staff", ""],
		["13f_fp_dagger", 2, "rondel_dagger", ""]]
	for k: Array in kits:
		await _equip(int(k[1]), String(k[2]), String(k[3]))
		pc.call("set_view", &"fp")
		pc.set("cam_pitch", -0.06)
		await _seconds(0.8)
		_note("shot %s: %s" % [k[0], _vm_cover()])
		await _save(String(k[0]))
		if String(k[2]) == "arming_sword":
			_actor().get("fsm").call("set_block", true)
			await _seconds(0.6)
			_note("shot 13a2_fp_sword_shield_block: %s" % _vm_cover())
			await _save("13a2_fp_sword_shield_block")
			_actor().get("fsm").call("set_block", false)
			await _seconds(0.4)
		elif String(k[2]) == "recurve_bow":
			var fsm: Variant = _actor().get("fsm")
			fsm.call("begin_attack", &"right", true)
			await _seconds(1.6)
			_note("shot 13d2_fp_bow_drawn: %s" % _vm_cover())
			await _save("13d2_fp_bow_drawn")
			fsm.call("feint")
			await _seconds(0.3)
			fsm.call("set_block", false)
			_lv.call("_set_bow_rig_draw", 0.0)
			_actor().get("anim").set("bow_draw_weight", 0.0)
		pc.call("set_view", &"tp")
		await _seconds(0.3)
	_lv.call("action_equip_weapon_in_slot", 2, "great_dane_axe", "steel", "")
	await _equip(1, "arming_sword", "heater_shield")


## The view model's screen coverage, measured from its own triangles: whole screen, the lower third, the
## middle ninth (where the crosshair and the target are).
func _vm_cover() -> String:
	var vm := _pc().get("vm") as ViewModel
	if vm == null:
		return "no view model"
	var asp := float(_res.x) / float(_res.y)
	var cov: Dictionary = vm.coverage(Vector2i(160, 90), asp)
	var cells: PackedByteArray = cov.cells
	var low := 0
	var mid := 0
	var all := 0
	for gy in 90:
		for gx in 160:
			if cells[gy * 160 + gx] == 0:
				continue
			all += 1
			if gy < 30:
				low += 1                      # grid y runs up from the bottom of the screen
			if gy >= 30 and gy < 60 and gx >= 53 and gx < 107:
				mid += 1
	return "view model covers %.1f%% of the screen, %.1f%% of its cover is in the lower third, %.2f%% of the middle ninth is covered" % [
		100.0 * all / 14400.0, 100.0 * low / maxf(all, 1.0), 100.0 * mid / (30.0 * 54.0)]


# ---------------------------------------------------------------- extras (surface list evidence, not part of the 12)

func _first_id(system: Variant, lister: String) -> String:
	if system == null or not (system is Object) or not (system as Object).has_method(lister):
		return ""
	var rows: Variant = (system as Object).call(lister)
	if rows is Array and not (rows as Array).is_empty() and (rows as Array)[0] is Dictionary:
		return String(((rows as Array)[0] as Dictionary).get("id", ""))
	return ""


func _extra_shots() -> void:
	await _set_hour(12)
	await _place(0.0, 7.0, Vector2(0.0, -6.0))
	for scr: String in ["journal", "inventory", "map", "market", "crafting", "chronicle", "character", "companions", "council", "crime"]:
		if bool(_lv.call("action_open_realm_hub", StringName(scr))):
			await _seconds(0.6)
			await _save("x10_hub_" + scr)
			var orch: Variant = _lv.get("hud_orchestrator")
			orch.call("close_screens")
			await _frames(6)
		else:
			_note("extra: hub screen %s did not open" % scr)
	var calls := [["x20_codex", "action_open_codex", "action_close_codex"], ["x21_notice_board", "action_open_notice_board", "action_close_notice_board"],
		["x22_atlas", "action_open_atlas", "action_close_atlas"]]
	for c: Array in calls:
		_lv.call(String(c[1]))
		await _seconds(0.6)
		await _save(String(c[0]))
		_lv.call(String(c[2]))
		await _frames(6)
	# The waystone, as the interact key opens it (the first one the hub lists).
	var hub: Variant = _lv.get("pillar_hub")
	var ws_id := _first_id(hub, "list_waystones")
	var wr: Variant = _lv.call("action_interact_waystone", ws_id, false)
	await _seconds(0.6)
	await _save("x23_waystone")
	_note("extra x23_waystone (%s) -> ok=%s" % [ws_id, str((wr as Dictionary).get("ok", false)) if wr is Dictionary else str(wr)])
	if hub != null and hub.has_method("close_card"):
		hub.call("close_card")
	_lv.call("action_close_codex")
	await _frames(6)
	# Stations, road encounters and wilderness sites are named by the systems themselves (ids differ per build).
	for st: Array in [["x24_station", "action_open_activity_station", "action_close_activity_station", "activity_stations", "list_stations"],
			["x25_road_encounter", "action_open_road_encounter", "action_close_road_encounter", "road_encounters", "list_encounters"],
			["x26_wilderness_site", "action_open_wilderness_site", "action_close_wilderness_site", "wilderness_sites", "list_sites"]]:
		var sid := _first_id(_lv.get(String(st[3])), String(st[4]))
		var r: Variant = _lv.call(String(st[1]), sid)
		await _seconds(0.6)
		await _save(String(st[0]))
		_note("extra %s (%s) -> %s" % [st[0], sid, str(r).left(160)])
		_lv.call(String(st[2]))
		await _frames(6)
	if _extras_ui_only:
		return
	# first person
	_pc().call("set_view", &"fp")
	await _seconds(0.8)
	await _save("x30_first_person")
	_pc().call("set_view", &"tp")
	# walk-up views of the named landmarks, for the world audit
	var lm: Dictionary = _world().call("get_landmarks")
	for k: String in ["watermill", "wayside_shrine", "watchtower_crag", "farmland_barn", "old_quarry", "standing_stones", "sunken_barrow", "waterfall_cascade", "wheat_terraces", "granary", "smithy"]:
		if not lm.has(k):
			continue
		var p: Vector3 = lm[k]
		var from := Vector2(p.x, p.z) + (Vector2(0.0, 0.0) - Vector2(p.x, p.z)).normalized() * 14.0
		await _place(from.x, from.y, Vector2(p.x, p.z), 0.0)
		await _save("x40_landmark_" + k)
	# open country between landmarks, as a player walking the road sees it
	for i in 5:
		var x := 40.0 + 45.0 * float(i)
		await _place(x, -5.0 - 0.05 * x, Vector2(x + 30.0, -8.0 - 0.05 * x), -0.05)
		await _save("x50_highroad_%03dm" % int(x))
	await _set_hour(0)
	await _place(0.0, 7.0, Vector2(0.0, -6.0))
	await _save("x60_square_midnight")


# ---------------------------------------------------------------- gear turnarounds (turn=...)

## Camera `dist` metres from `node`'s chest, `angle` radians round from its front (yaw `front`).
func _orbit_node(node: Node3D, front: float, angle: float, dist: float, height: float, look_height: float) -> void:
	var pc: Variant = _pc()
	var cam := pc.get("cam") as Camera3D
	if not _cam_local_saved:
		_cam_local = cam.transform
		_cam_local_saved = true
	pc.set("camera_override", true)
	var fwd := Vector3(sin(front + angle), 0.0, cos(front + angle))
	var eye := node.global_position + fwd * dist + Vector3(0, height, 0)
	cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(node.global_position + Vector3(0, look_height, 0), Vector3.UP)
	cam.make_current()
	await _frames(5)


## Eight views of `node`, 45 degrees apart starting at its front, tiled 4 x 2 at native pixels and saved.
func _turn_sheet(name: String, node: Node3D, front: float) -> void:
	var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	for i in 8:
		await _orbit_node(node, front, float(i) * PI * 0.25, 3.1, 1.0, 0.86)
		# Passers-by walk between the lens and the subject at this range; hide any other rig within 7 m for
		# the frame (the sheet is a study of one figure, and the README says so).
		var hidden: Array[Node3D] = []
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is VoxelRig and n != node and not node.is_ancestor_of(n) and not n.is_ancestor_of(node) \
					and (n as Node3D).visible and (n as Node3D).global_position.distance_to(node.global_position) < 7.0:
				(n as Node3D).visible = false
				hidden.append(n)
				continue
			stack.append_array(n.get_children())
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var sz := img.get_size()
		sheet.blit_rect(img, Rect2i((sz.x - 480) / 2, (sz.y - 540) / 2, 480, 540), Vector2i((i % 4) * 480, (i / 4) * 540))
		for h in hidden:
			if is_instance_valid(h):
				h.visible = true
	var path := "%s/%s_1920x1080.png" % [_out, name]
	var err := sheet.save_png(path)
	_note("%s %s" % ["saved" if err == OK else "FAILED", path])


func _turnarounds() -> void:
	await _set_hour(12)
	await _place(POSE_SPOT.x, POSE_SPOT.y, Vector2(POSE_SPOT.x + 14.0, POSE_SPOT.y - 0.9))   # where shots 04-06 stand
	var hud: Variant = _lv.get("hud_orchestrator")
	for spec: String in _turn:
		if spec.begins_with("hero:"):
			var kit := spec.substr(5).split("+")
			await _equip(1, kit[0], kit[1] if kit.size() > 1 else "")
			await _seconds(0.6)
			var a := _actor()
			await _turn_sheet("turn_hero_" + spec.substr(5).replace("+", "_"), a, float(a.get("face_yaw")))
		elif spec == "villager":
			var best: Node3D = null
			for v: Dictionary in _world().get("villagers"):
				var r := v.get("rig") as Node3D
				if r != null and (best == null or r.global_position.distance_to(_actor().global_position) < best.global_position.distance_to(_actor().global_position)):
					best = r
			if best != null:
				await _turn_sheet("turn_villager", best, best.rotation.y)
			else:
				_note("WARNING turn: no villager found")
		elif spec == "patron":
			var rig := VoxelRig.new()
			var look := NpcLook.from_reference_patron(NpcLook.patron_recipes()[2][0])
			look.recipe[&"pose"] = &"stand"
			rig.build(RigParts.patron(look), StandardMaterial3D.new(), StandardMaterial3D.new())
			var at := _actor().global_position + Vector3(2.5, 0.0, 2.5)
			at.y = float(_world().call("ground_y_at", at.x, at.z))
			(_world() as Node).add_child(rig)
			rig.global_position = at
			await _seconds(0.4)
			await _turn_sheet("turn_patron", rig, 0.0)
			rig.queue_free()
		elif spec == "guard":
			# The hamlet's own watchman (valley_world's villager with the guard role), as the game built him.
			var gr: Node3D = null
			for v: Dictionary in _world().get("villagers"):
				if String(v.get("role", "")) == "guard":
					gr = v.get("rig") as Node3D
			if gr != null:
				await _place(gr.global_position.x + 4.0, gr.global_position.z + 4.0, Vector2(gr.global_position.x, gr.global_position.z))
				await _turn_sheet("turn_guard", gr, gr.rotation.y)
			else:
				_note("WARNING turn: no guard villager found")
		elif spec == "duelist":
			var de := _nearest_enemy("duelist")
			var dr := de.get("rig") as Node3D
			if dr != null:
				var dp := dr.global_position
				await _place(dp.x + 5.0, dp.z + 5.0, Vector2(dp.x, dp.z))
				await _turn_sheet("turn_duelist", dr, dr.rotation.y)
			else:
				_note("WARNING turn: no duelist rig found")
		elif spec == "outlaw":
			# NOT a valley spawn: NpcAssembler's outlaw kit on a figure the tool builds (the camp's bandits
			# get it once the encounter file passes role or gear_kit; see requests/feel.md).
			var olook: NpcLook = NpcAssembler.look_for({person_seed = 811, lineage_seed = 270, culture = &"hearthfolk",
				role = &"bandit", wealth = &"poor", sex = &"m", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
			# He stands exactly where the hero's own turnaround is taken (open paving all round); the hero
			# steps 7 m up the east road, out of every tile.
			await _place(POSE_SPOT.x, POSE_SPOT.y, Vector2(POSE_SPOT.x + 14.0, POSE_SPOT.y - 0.9))
			var oat := _actor().global_position
			await _place(POSE_SPOT.x + 7.0, POSE_SPOT.y, Vector2(POSE_SPOT.x, POSE_SPOT.y))
			var orig := NpcAssembler.spawn(olook, _world() as Node)
			oat.y = float(_world().call("ground_y_at", oat.x, oat.z))
			orig.global_position = oat
			await _seconds(0.4)
			await _turn_sheet("turn_outlaw_kit", orig, 0.0)
			orig.queue_free()
		elif spec == "bandit":
			var ca: Dictionary = _world().call("get_combat_anchors")
			var camp: Dictionary = ca.get("watchtower_bandit_camp", {})
			var c: Vector3 = camp.get("center", Vector3(-42, 20.6, 172))
			await _place(c.x + 16.0, c.z - 16.0, Vector2(c.x, c.z))
			var e := _nearest_enemy("bandit")
			var br := e.get("rig") as Node3D
			if br != null:
				await _turn_sheet("turn_bandit", br, br.rotation.y)
			else:
				_note("WARNING turn: no bandit rig found")
	if hud == null:
		_note("turn: no hud orchestrator")
