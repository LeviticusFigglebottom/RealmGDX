extends SceneTree
## Lane prod-motion: what the free hand does by a weapon held in one hand, from the side and three quarters.
##   godot --path game --fixed-fps 60 --script res://tools/motion/hand_sheet.gd -- out=<dir> [arch=rondel_dagger,arming_sword,...]
## Writes <arch>.jpg, two rows (his left side, three quarters): on guard, the same two seconds later, a foe winding up at 0.1 s
## and at 0.5 s, let down, and his own cut from the right and thrust at the wind-up's end and in the blow.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const VIEWS := [-90.0, -35.0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {"out": "user://hand", "arch": "rondel_dagger,arming_sword,flanged_mace,battle_axe"}
	for s: String in OS.get_cmdline_user_args():
		args[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(args.out)
	DirAccess.make_dir_recursive_absolute(out)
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
	sun.rotation_degrees = Vector3(-42, -25, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.2, 5.2), Vector3(0, 1.0, 0))
	cam.make_current()
	for arch: String in String(args.arch).split(","):
		var w: Dictionary = (Sheet.PEOPLE["shirt"] as Dictionary).duplicate()
		w.arch = arch
		var a := Sheet.dressed(root, w)
		if a.rig.held(&"weapon_l") != null:
			print("he has something in the left hand")
		var rows: Array = []
		for view: float in VIEWS:
			a.rotation.y = deg_to_rad(view)
			a.anim.ready = true
			var cells: Array[Image] = []
			await _go(a, 150)
			cells.append(await _cell())
			await _go(a, 120)
			cells.append(await _cell())
			a.anim.ward(0.9)
			await _go(a, 6)
			cells.append(await _cell())
			await _go(a, 24)
			cells.append(await _cell())
			await _go(a, 90)
			cells.append(await _cell())
			for dir: StringName in [&"right", &"thrust"]:
				a.fsm.begin_attack(dir, false, false)
				var was := -1
				for i in 90:
					await _go(a, 1)
					var st: int = a.fsm.state
					if was == ActionFSM.State.WINDUP and st == ActionFSM.State.ACTIVE:
						cells.append(await _cell())
						await _go(a, 4)
						cells.append(await _cell())
					was = st
				await _go(a, 60)
			rows.append(cells)
		var size: Vector2i = (rows[0] as Array)[0].get_size()
		var sheet := Image.create(size.x * (rows[0] as Array).size(), size.y * rows.size(), false, (rows[0] as Array)[0].get_format())
		for r in rows.size():
			for i in (rows[r] as Array).size():
				sheet.blit_rect(rows[r][i], Rect2i(Vector2i.ZERO, size), Vector2i(i, r) * size)
		sheet.save_jpg("%s/%s.jpg" % [out, arch], 0.92)
		print("hand sheet ", arch, " ", (rows[0] as Array).size(), " pictures, stance ", a.anim.get_effective_weapon_stance())
		a.queue_free()
		await process_frame
	quit()


func _go(a: RigActor, ticks: int) -> void:
	for i in ticks:
		a.fsm.tick(1.0 / 60.0)
		a._pose(a.anim.evaluate(1.0 / 60.0))
		await process_frame


func _cell() -> Image:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var wide := int(img.get_height() * 0.6)
	var cell := img.get_region(Rect2i((img.get_width() - wide) / 2, 0, wide, img.get_height()))
	cell.resize(wide / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	return cell
