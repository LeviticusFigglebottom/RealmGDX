extends SceneTree
## Lane prod-motion: a weapon drawn and put away, as in play (RigActor._put_away), tick by tick, from the side and from behind.
##   godot --path game --fixed-fps 60 --script res://tools/motion/draw_strip.gd -- out=<dir> [arch=bastard_longsword,recurve_bow] [every=3]
## Writes <arch>_<draws|away>_<side|back>.jpg: a picture every `every` ticks, left to right, from the start of the reach.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const VIEWS := {"side": 90.0, "back": 180.0}
const COLS := 7


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {"out": "user://draw", "arch": "bastard_longsword,recurve_bow", "every": "3"}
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
	sun.rotation_degrees = Vector3(-42, 25, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.25, 5.2), Vector3(0, 1.1, 0))
	cam.make_current()
	for arch: String in String(args.arch).split(","):
		var w: Dictionary = (Sheet.PEOPLE["owner"] as Dictionary).duplicate()
		w.arch = arch
		w.shield = ""
		var a := Sheet.dressed(root, w)
		a.rests_arms = true
		a._armed_with = a.weapon
		for i in 120:
			_tick(a)
			await process_frame
		for view: String in VIEWS:
			a.rotation.y = deg_to_rad(float(VIEWS[view]))
			for foe: bool in [true, false]:
				a.anim.ready = not foe
				a.rig.stowed = foe
				a.anim.stowed = foe
				a.anim.reach_t = -1.0
				a._fought_t = INF if foe else -INF
				for i in 60:
					_tick(a)
					await process_frame
				a.anim.ready = foe
				if not foe:
					a._fought_t = -INF
					for i in 60:                       # he has let the fight go, and stands easy
						_tick(a)
						await process_frame
					a._fought_t = INF
				var cells: Array[Image] = []
				for i in int(args.every) * COLS * 2:
					a._put_away(1.0 / 60.0)
					_tick(a)
					await process_frame
					if i % int(args.every) == 0:
						await RenderingServer.frame_post_draw
						var img := root.get_texture().get_image()
						var wide := int(img.get_height() * 0.72)
						var cell := img.get_region(Rect2i((img.get_width() - wide) / 2, 0, wide, img.get_height()))
						cell.resize(wide / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
						cells.append(cell)
				var size := cells[0].get_size()
				var sheet := Image.create(size.x * COLS, size.y * 2, false, cells[0].get_format())
				for i in cells.size():
					sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % COLS, i / COLS) * size)
				sheet.save_jpg("%s/%s_%s_%s.jpg" % [out, arch, "draws" if foe else "away", view], 0.92)
				print("strip ", arch, " ", "draws" if foe else "away", " ", view, " stowed now ", a.rig.stowed)
		a.queue_free()
		await process_frame
	quit()


func _tick(a: RigActor) -> void:
	a._pose(a.anim.evaluate(1.0 / 60.0))
