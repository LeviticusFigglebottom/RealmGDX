extends "res://scenes/valley/tests/test_aim_clear.gd"
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_mark_film.gd
## Pictures (a window): the crosshair as the game draws it, over meadow, wood, sky and at night, at 1280 and 1920; and the view that
## draws in while he holds at full draw.
var out := "user://"


func _snap(nm: String) -> void:
	print("FILM MARK %s fov %.2f" % [nm, lv.player_ctrl.cam.fov])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, nm])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	create_timer(290.0).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1920, 1080)
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("mark_film")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	a = lv.player_actor
	for i in 30:
		await physics_frame
	lv.set_live_weather("clear")
	hunt = ValleyLand.of(lv).hunt
	await _another()
	if deer == null or not await _find():
		print("FILM no place")
		quit(1)
		return
	tall = float(ValleyHunt.kind("deer")["tall"])
	lv.world.teleport_player(a, stand + Vector3.UP * 0.2)
	lv.player_ctrl.set_view(&"tp")
	for i in 200:
		await physics_frame
	await _hold("wpn.ranged.longbow")
	var at := _ground(stand + ahead * 40.0)
	for wide: int in [1920, 1280]:
		root.size = Vector2i(wide, wide * 9 / 16)
		for view: StringName in [&"tp", &"fp"]:
			lv.player_ctrl.set_view(view)
			await _aim(at + Vector3.UP * tall * 0.7, 40, at)
			await _snap("%d_%s_rest" % [wide, view])
			Input.action_press(&"attack")
			for i in 400:
				await _aim(at + Vector3.UP * tall * 0.7, 1, at)
				if lv.player_ctrl.ranged_draw >= 0.98:
					break
			await _aim(at + Vector3.UP * tall * 0.7, 12, at)
			await _snap("%d_%s_full" % [wide, view])
			await _aim(at + Vector3.UP * tall * 0.7, 110, at)
			await _snap("%d_%s_held" % [wide, view])
			for to: Array in [["sky", ahead * 20.0 + Vector3.UP * 14.0], ["wood", ahead.rotated(Vector3.UP, -0.42) * 14.0 + Vector3.UP * 2.2]]:
				await _aim(a.global_position + (to[1] as Vector3), 24, at)
				await _snap("%d_%s_%s" % [wide, view, to[0]])
			lv.player_ctrl.set_view(view)
			a.command(&"attack_cancel")
			Input.action_release(&"attack")
			for i in 130:
				await physics_frame
		# in motion: he walks through the meadow, bow in hand and the dot before him
		lv.player_ctrl.set_view(&"fp")
		lv.player_ctrl.cam_pitch = -0.12
		Input.action_press(&"move_forward")
		for k in 5:
			for i in 9:
				await physics_frame
				await process_frame
			await _snap("%d_walk_%d" % [wide, k])
		Input.action_release(&"move_forward")
		lv.world.teleport_player(a, stand + Vector3.UP * 0.2)
	lv.atmosphere_rig.set_hour(23.5, true)
	lv.player_ctrl.set_view(&"tp")
	for i in 60:
		await physics_frame
	for wide: int in [1280, 1920]:
		root.size = Vector2i(wide, wide * 9 / 16)
		Input.action_press(&"attack")
		await _aim(a.global_position + ahead * 20.0 + Vector3.UP * 9.0, 130, at)
		await _snap("%d_tp_night_sky" % wide)
		await _aim(at + Vector3.UP * tall * 0.7, 30, at)
		await _snap("%d_tp_night_meadow" % wide)
		Input.action_release(&"attack")
		for i in 130:
			await physics_frame
	print("FILM MARK DONE")
	quit()


func _aim(to: Vector3, n: int, at: Vector3) -> void:
	for i in n:
		_put(deer, at)
		_look(to)
		a.vitals.reset()
		await physics_frame
		await process_frame
