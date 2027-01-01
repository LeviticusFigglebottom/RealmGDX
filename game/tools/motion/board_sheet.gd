extends "res://tools/motion/stand_sheet.gd"
## A shield on his back with a bow, from the side and aslant, standing, walking and running, the bow flat on his back (0) and with its string off him, as it was (1); 2: the
## scabbard beside the board at 45 degrees, as it was.
## Run (a window): godot --path game --fixed-fps 60 --script res://tools/motion/board_sheet.gd -- out=DIR [ways=0]


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 25, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.42, 0.34)
	ground.material_override = gm
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 24.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.05, 4.4), Vector3(0, 0.85, 0))
	cam.make_current()
	var man: Dictionary = PEOPLE["lent"]
	var men := {"kite_cloak": {worn = ["cloak"]}, "kite": {}, "heater_cloak": {shield = "heater_shield", worn = ["cloak"]}, "round": {shield = "round_shield"}}
	var ways := PackedStringArray(["1", "0"])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("ways="):
			ways = arg.substr(5).split(",")
	for who: String in men:
		for way: String in ways:
			ArmsWorn.string_off = 0.30 * int(way == "1")
			ArmsWorn.by_board = 0.0 if way in ["1", "2"] else 0.5236
			var a := dressed(root, man.merged(men[who], true))
			for _i in 200:
				await process_frame
			a.rig.stowed = true
			a.anim.stowed = true
			a.rig.sling(&"")
			var strip: Image = null
			var k := 0
			for shot: Array in [["stand", 90.0], ["stand", 135.0], ["stand", 180.0], ["stand", -120.0], ["walk", 90.0], ["run", 110.0]]:
				a.rotation.y = deg_to_rad(shot[1])
				var v: float = {"walk": 1.6, "run": 4.2}.get(shot[0], 0.0)
				a.anim.speed = v
				a.anim.local_vel = Vector3(0, 0, v)
				for _i in 75:
					a._pose(a.anim.evaluate(1.0 / 60.0))
					await process_frame
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				var h := img.get_height()
				var wide := int(h * 0.7)
				var cell := img.get_region(Rect2i((img.get_width() - wide) / 2, 0, wide, h))
				if strip == null:
					strip = Image.create(wide * 6, h, false, cell.get_format())
				strip.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(wide * k, 0))
				k += 1
			strip.resize(strip.get_width() * 2 / 5, strip.get_height() * 2 / 5)
			strip.save_jpg("%s/%s_%s.jpg" % [_out, who, way], 0.9)
			a.queue_free()
			await process_frame
	quit()
