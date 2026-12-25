extends "res://scenes/valley/tests/test_aim_clear.gd"
## Pictures (a window): third person, the deer 15, 24 and 40 m off, at full draw and as the arrow comes to it; the old way beside it.
var out := "user://"


func _snap(nm: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.92)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	create_timer(285.0).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1280, 720)
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("lens_film")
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
	lv.session.weather_sim.wind_speed_dkts = 0
	lv.session.weather_sim._recompute_wind_vector()
	hunt = ValleyLand.of(lv).hunt
	await _another()
	if deer == null or not _find():
		print("FILM no place")
		quit(1)
		return
	tall = float(ValleyHunt.kind("deer")["tall"])
	lv.world.teleport_player(a, stand + Vector3.UP * 0.2)
	lv.player_ctrl.set_view(&"tp")
	for i in 240:
		await physics_frame
	await _hold("wpn.ranged.longbow")
	for how: Array in [[15.0, true], [24.0, true], [40.0, true], [24.0, false]]:
		PlayerController.watches_shots = how[1]
		await _film("%s_%02d" % ["new" if how[1] else "old", int(how[0])], _ground(stand + ahead * float(how[0])))
	PlayerController.watches_shots = true
	print("FILM LENS DONE")
	quit()


func _film(nm: String, at: Vector3) -> void:
	hunt.hp.clear()
	a.vitals.reset()
	if deer == null or not hunt.herds().animals.has(deer):
		await _another()
	lv.last_projectile_fired = {}
	Input.action_press(&"attack")
	for i in 110:
		_put(deer, at)
		_look(at + Vector3.UP * (tall + OVER))          # (a hand over its back, so that it still stands there afterwards)
		await physics_frame
		await process_frame
	_tell(nm + "_drawn", at)
	await _snap(nm + "_drawn")
	Input.action_release(&"attack")
	var far := at.distance_to(a.global_position)
	for i in 150:
		_put(deer, at)
		await physics_frame
		await process_frame
		var p: Variant = lv.last_projectile_fired.get("projectile")
		if is_instance_valid(p) and ((p as Node3D).global_position - a.global_position).dot(ahead) > far - 1.0:
			_tell(nm + "_there", at)
			await _snap(nm + "_there")
			break
	for i in 100:
		_put(deer, at)
		await physics_frame


func _tell(nm: String, at: Vector3) -> void:
	var cam := lv.player_ctrl.cam
	var it := _before(cam.global_position, at + Vector3.UP * tall * 0.6)
	print("FILM MARK %s deer %s back %s of %s; before it: %s" % [nm, cam.unproject_position(at + Vector3.UP * tall * 0.6), cam.unproject_position(at + Vector3.UP * tall), root.get_visible_rect().size, it if it != "" else "nothing of him"])
