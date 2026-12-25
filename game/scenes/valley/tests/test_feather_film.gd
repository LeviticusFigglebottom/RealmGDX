extends "res://scenes/valley/tests/test_aim_clear.gd"
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_feather_film.gd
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
	# the wind blows across the shot, to his right: weak and strong; the same deer near, at a bow's middle range and far
	var to := ahead.cross(Vector3.UP).normalized()
	var az := posmod(roundi(rad_to_deg(atan2(-to.x, to.z))), 360)
	for wide: int in [1920, 1280]:
		root.size = Vector2i(wide, wide * 9 / 16)
		for blows: Array in [["weak", 97], ["strong", 213]]:
			lv.set_live_weather("overcast")
			lv.session.weather_sim.wind_speed_dkts = blows[1]
			lv.session.weather_sim.wind_azimuth_deg = az
			lv.session.weather_sim._recompute_wind_vector()
			for far: float in [20.0, 40.0, 70.0]:
				var at := _ground(stand + ahead * far)
				for view: StringName in ([&"tp", &"fp"] if wide == 1920 else [&"tp"]):
					await _another()             # (the last one may have been shot)
					lv.player_ctrl.set_view(view)
					await _aim(at + Vector3.UP * tall * 0.7, 30, at)
					Input.action_press(&"attack")
					await _aim(at + Vector3.UP * tall * 0.7, 150, at)
					var m: Dictionary = lv.wind_aim.mark
					print("  [FAIL] numbers only: FEATHER %s %d m: carried %.2f m, on the screen by %s, seen %s" % [blows[0], far, (m.get("drift", Vector3.ZERO) as Vector3).length(), lv.hud.wind_mark_offset(), lv.hud.is_wind_mark_visible()])
					var ray := lv._player_aim_ray()
					var mid := at + Vector3.UP * tall * 0.5
					print("  [FAIL] numbers only: he is at %s, the deer at %s (%s in the herd), lens %s looks %s, off the deer by %.1f degrees, solved to %.1f m, %d marks, draw %.2f" % [a.global_position, deer.pos, "still" if hunt.herds().animals.has(deer) else "NOT", ray["origin"], ray["forward"], rad_to_deg((ray["forward"] as Vector3).angle_to(mid - (ray["origin"] as Vector3))), ((m.get("aim", a.global_position) as Vector3) - a.global_position).length(), lv._shot_marks().size(), lv.player_ctrl.ranged_draw])
					await _snap("%d_%s_%s_%d" % [wide, view, blows[0], far])
					a.command(&"attack_cancel")
					Input.action_release(&"attack")
					for i in 70:
						await physics_frame
	print("FILM MARK DONE")
	quit(1)      # numbers only: red, so that every runner prints them


func _aim(to: Vector3, n: int, at: Vector3) -> void:
	for i in n:
		_put(deer, at)
		_look(to)
		a.vitals.reset()
		await physics_frame
		await process_frame
