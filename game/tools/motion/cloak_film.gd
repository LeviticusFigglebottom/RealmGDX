extends SceneTree
## Lane prod-motion: a cloak while its wearer stands, walks, runs, stops, sits down, gets up, turns on the spot and goes up
## and down a flight of stairs, from the side and from behind at once. They really go over the ground, for the cloak hangs by how fast that is (VoxelRig._cloak_chain).
##   godot --path game --fixed-fps 60 --script res://tools/motion/cloak_film.gd -- out=<dir> [only=townsman,least_girl,heavy,laden (shield and bow on his back)] [acts=walk,run]
## <dir>/<who>/0000.jpg ...: thirty pictures a second.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const GAIN := 12.0
const PLAY := [[&"stand", 1.0, 0.0], [&"walk", 3.0, 1.4], [&"run", 3.0, 4.6], [&"stop", 1.6, 0.0], [&"sit", 2.6, 0.0], [&"up", 1.4, 0.0], [&"turn", 3.2, 0.0], [&"stairs", 7.5, 1.4]]
const STAIRS := Vector3(40.0, 0.0, 0.0)      # where the flight stands: seven risers up, a landing, seven down
const SIZE := Vector2i(560, 640)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://cloak"
	var acts := PackedStringArray()
	var only := PackedStringArray(["townsman", "least_girl", "heavy", "laden"])
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
		elif s.begins_with("only="):
			only = s.substr(5).split(",")
		elif s.begins_with("acts="):
			acts = s.substr(5).split(",")
	var acts_of := PLAY.filter(func(p: Array) -> bool: return acts.is_empty() or String(p[0]) in acts)
	DisplayServer.window_set_size(Vector2i(640, 360))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	for i in 40:                                       # tiles, so that one sees him go
		_box(Vector3(0.0, -0.05, i * 1.0 - 4.0), Vector3(8.0, 0.1, 1.0), Color(0.45, 0.42, 0.34) * (1.0 if i % 2 == 0 else 0.88))
	var stool := _box(Vector3.ZERO, Vector3(0.5, 0.06, 0.34), Color(0.4, 0.29, 0.2))
	for i in 14:
		var up := mini(i, 13 - i) + 1
		_solid(STAIRS + Vector3(0.0, up * 0.125, 2.0 + 0.4 * i + (1.6 if i > 6 else 0.0)), Vector3(3.0, up * 0.25, 0.4), Color(0.50, 0.48, 0.45) * (1.0 if i % 2 == 0 else 0.88))
	_solid(STAIRS + Vector3(0.0, 0.875, 5.4), Vector3(3.0, 1.75, 1.6), Color(0.47, 0.45, 0.42))
	_solid(STAIRS + Vector3(0.0, -0.05, 6.0), Vector3(8.0, 0.1, 24.0), Color(0.45, 0.42, 0.34))
	var views: Array[SubViewport] = []
	var cams: Array[Camera3D] = []
	for i in 2:
		var v := SubViewport.new()
		v.size = SIZE
		v.world_3d = root.world_3d
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		var c := Camera3D.new()
		c.fov = 26.0
		v.add_child(c)
		c.make_current()
		views.append(v)
		cams.append(c)
	var near := Camera3D.new()                         # (a body is drawn whole, and its cloak worked out, by how far the root's camera is)
	root.add_child(near)
	near.make_current()
	for who in only:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [out, who])
		var a := Sheet.dressed(root, Sheet.PEOPLE["lent"].merged({worn = ["cloak"]})) if who == "laden" else Sheet.person(root, who)
		a.rig.set(&"stowed", true)
		a.anim.set(&"stowed", true)
		a.anim.ready = false
		a.anim.long_skirt = a.rig.long_skirt
		var k: float = float((a.rig.desc.get("physique", {}) as Dictionary).get("h", 26.0)) / 26.0
		var speed := 0.0
		var n := 0
		var yaw := 0.0
		stool.visible = false
		near.look_at_from_position(Vector3(3.0, 1.0, 0.0), Vector3(0.0, 0.9, 0.0))
		for i in 150:
			a._pose(a.anim.evaluate(DT))
			await process_frame
		var since := Time.get_ticks_msec()               # (its body is made beside the game: without it there is no cloak to see)
		while not a.rig._full and DisplayServer.get_name() != "headless" and Time.get_ticks_msec() - since < 15000:
			await process_frame
		for act: Array in acts_of:
			a.anim.sit = &"sit" if act[0] == &"sit" else &""
			stool.visible = act[0] in [&"sit", &"up"]
			if act[0] == &"stairs":                    # (his own body with its collision walks here)
				yaw = 0.0
				a.global_position = STAIRS + Vector3(0.0, 0.05, 0.2)
				a.rotation.y = 0.0
				a.face_yaw = 0.0
				a.velocity = Vector3.ZERO
			for i in int(float(act[1]) / DT):
				if act[0] == &"stairs":
					a.move_dir = Vector3(0.0, 0.0, 1.0)
					a.tick(DT)
				else:
					speed = move_toward(speed, float(act[2]) * k, GAIN * DT)
					var spin := 2.6 if act[0] == &"turn" and i > 20 and i < 140 else 0.0
					yaw += spin * DT
					a.rotation.y = yaw
					a.anim.yaw_rate = spin
					a.anim.heading = yaw
					a.anim.speed = speed
					a.anim.local_vel = Vector3(0.0, 0.0, speed)
					a.position.z += speed * DT
					a._pose(a.anim.evaluate(DT))
				if act[0] == &"sit":
					stool.position = Vector3(a.position.x, a.rig.drawn_bone(0).origin.y - 0.17 * k, a.position.z - 0.12 * k)
				var at := a.position + Vector3(0.0, 0.88 * k, 0.0)
				near.look_at_from_position(at + Vector3(3.0, 0.2, 0.0), at)
				cams[0].look_at_from_position(at + Vector3(4.6 * k, 0.15, 0.0), at)
				cams[1].look_at_from_position(at + Vector3(0.9, 0.35, -4.6 * k), at)
				await process_frame
				n += 1
				if n % 2 == 1 and DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					var im := Image.create(SIZE.x * 2, SIZE.y, false, Image.FORMAT_RGB8)
					for q in 2:
						var one := views[q].get_texture().get_image()
						one.convert(Image.FORMAT_RGB8)
						im.blit_rect(one, Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * q, 0))
					im.save_jpg("%s/%s/%04d.jpg" % [out, who, n / 2], 0.88)
			print("CLOAK FILM %s %s: to picture %d; links %s, hem %.2f m out; shield at %s, it gives %.2f" % [who, act[0], n / 2, a.rig.get(&"_cloak_a"), a.rig._cloak_off.x, a.rig.held(&"weapon_l").get_parent().name if a.rig.held(&"weapon_l") != null else &"none", float(a.rig.get(&"_board_out")) if a.rig.get(&"_board_out") != null else 0.0])
		a.queue_free()
		await process_frame
	quit()


func _box(at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(colour, 1.0)
	m.material_override = mt
	root.add_child(m)
	return m


func _solid(at: Vector3, size: Vector3, colour: Color) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = size
	c.shape = x
	b.add_child(c)
	_box(at, size, colour).add_child(b)
