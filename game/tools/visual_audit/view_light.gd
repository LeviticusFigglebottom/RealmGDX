extends SceneTree
## The same hand, sleeve and weapon at the same place and hour in his own eyes and from outside: both must take the light alike.
## `old=<file>`: first a picture with another text of the first person's shader, then with the game's.
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/view_light.gd -- out=<dir> [old=<file>]
## A window (gdrun.sh -w). Writes <dir>/<hour>_<fp_old|fp|tp>.png.

var _args := {"out": "user://view_light"}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			_args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_args["out"], name])
	print("LIGHT ", name)


func _main() -> void:
	DirAccess.make_dir_recursive_absolute(String(_args["out"]))
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(lv)
	await _wait(150)
	var pc: PlayerController = lv.get("player_ctrl")
	pc.input_enabled = false
	lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	var hero: RigActor = lv.get("player_actor")
	var yard: Vector3 = (((lv.get("world") as Node).call("get_combat_anchors") as Dictionary)["village_training_yard"] as Dictionary)["center"]
	lv.get("world").call("teleport_player", hero, yard + Vector3(1.0, 0.1, 1.5))
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.03
	root.add_child(cam)
	var sh := ViewModel.get_viewmodel_shader()
	var now := sh.code
	for hour: float in [12.0, 17.5]:
		lv.get("atmosphere_rig").call("set_hour", hour, true)
		pc.set_view(&"fp")
		pc.cam.make_current()
		hero.fsm.set_block(true)
		await _wait(120)
		if _args.has("old"):
			sh.code = FileAccess.get_file_as_string(String(_args["old"]))
			await _wait(30)
			await _shot("%d_fp_old" % int(hour))
			sh.code = now
			await _wait(30)
		await _shot("%d_fp" % int(hour))
		pc.set_view(&"tp")
		await _wait(50)
		var c: Vector3 = hero.weapon.global_position if is_instance_valid(hero.weapon) else hero.global_position + Vector3.UP * 1.2
		cam.make_current()
		# from over his shoulder, as his own eye has it
		cam.look_at_from_position(hero.global_position + Vector3(0, 1.75, 0) + hero.global_basis.z * 0.25 - hero.global_basis.x * 0.1, c)
		await _wait(8)
		cam.make_current()
		await _shot("%d_tp" % int(hour))
		cam.clear_current(true)
	quit()
