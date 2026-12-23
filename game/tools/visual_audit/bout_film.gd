extends SceneTree
## A film of the friendly bout as the player sees it: he holds his guard against Ser Aldric, cuts when Aldric has struck, then lets it fall and loses; the
## bout ends, Aldric steps back with his blade down, the hero gets up and stands beside him. One picture every 1/15 s of play.
## godot --path game --script res://tools/visual_audit/bout_film.gd -- out=C:/dir [view=tp|fp]      (needs a window)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_user_data_dir()
	var view := &"tp"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
		elif s.begins_with("view="):
			view = StringName(s.trim_prefix("view="))
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("bout_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for i in 30:
		await physics_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.set_live_weather("clear")
	if lv.ai_director != null:
		lv.ai_director.set_hour(12.0)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.call("set_hour", 12.0, true)
	var ce := lv.combat_encounters
	ce.set_duelist_present(true)
	var al: Dictionary = ce._targets_by_id["duelist_ser_aldric"]
	var a := lv.player_actor
	var pc := lv.player_ctrl
	lv.world.teleport_player(a, (al["pos"] as Vector3) + Vector3(0.0, 0.2, 1.8))
	pc.set_view(view)
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	lv.action_select_weapon_slot(1)
	for i in 90:
		_look(pc, a, al["pos"])
		await physics_frame
	ce.start_sparring_duel()
	var shot := 0
	var t := 0.0
	var over := -1.0
	var cut_at := -9.0
	while t < 40.0 and (over < 0.0 or t < over + 8.0):
		_look(pc, a, al["pos"])
		if bool(al["spar_active"]):
			var open := t < 12.0 and String(al["state"]) == "recover"      # he strikes when the other has struck
			a.command(&"block", {"on": t < 12.0 and not open and t > cut_at + 0.7})
			if open and t > cut_at + 1.5:
				cut_at = t
				a.command(&"attack_press", {"dir": &"auto"})
				a.command(&"attack_release", {})
		elif over < 0.0:
			over = t
			print("bout over at %.1f s, picture %d" % [t, shot])
		await physics_frame
		t += 1.0 / 60.0
		if t >= shot / 15.0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/bout_%03d_hp%d_%s.jpg" % [out, shot, roundi(a.vitals.hp), al["state"]], 0.9)
			shot += 1
	print("film done, %d pictures" % shot)
	OS.kill(OS.get_process_id())


func _look(pc: PlayerController, a: RigActor, at: Vector3) -> void:
	var d := at - a.global_position
	pc.cam_yaw = lerp_angle(pc.cam_yaw, wrapf(atan2(d.x, d.z) + PI, -PI, PI), 0.12)
	a.face_yaw = wrapf(pc.cam_yaw - PI, -PI, PI)
