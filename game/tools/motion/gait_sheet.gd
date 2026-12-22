extends SceneTree
## Lane prod-motion: people walking past a standing camera, to judge the walk by eye.
##   godot --path game --fixed-fps 60 --script res://tools/motion/gait_sheet.gd -- out=<dir> [cols=9] [only=run,man]
## Row by row: a man, an old woman, a boy, a watchman, a priest, a man under a sack, a sad and a glad woman, one running.
## Each row is one stride in `cols` steps, everybody drawn where they really were, so a foot that slides shows.

const WHO := [
	["man", "commoner", "m", "adult", 1.44, 0.0, 0.0],
	["old_woman", "commoner", "f", "elder", 1.18, 0.0, 0.0],
	["boy", "commoner", "m", "child", 1.25, 0.0, 0.0],
	["guard", "guard", "m", "adult", 1.44, 0.0, 0.0],
	["priest", "priest", "m", "adult", 1.44, 0.0, 0.0],
	["sack", "farmer", "m", "adult", 1.3, 0.0, 0.8],
	["sad", "commoner", "f", "adult", 1.3, -60.0, 0.0],
	["glad", "commoner", "f", "adult", 1.44, 60.0, 0.0],
	["run", "guard", "m", "adult", 4.6, 0.0, 0.0],
]
var _out := "user://gait"
var _cols := 9
var _only := PackedStringArray()


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("cols="):
			_cols = int(a.substr(5))
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(1920, 540))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 12)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.42, 0.34)
	ground.material_override = gm
	root.add_child(ground)
	for x in range(-20, 21):
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.02, 0.004, 1.2)
		b.mesh = bm
		b.position = Vector3(x * 0.25, 0.0, 0.0)
		root.add_child(b)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.15
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.95, 8.0), Vector3(0, 0.95, 0))
	cam.make_current()
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	for w: Array in WHO:
		if not _only.is_empty() and not String(w[0]) in _only:
			continue
		var look := NpcAssembler.look_for({person_seed = hash(w[0]) & 0xFFFF, lineage_seed = 5, culture = &"hearthfolk", role = StringName(w[1]),
			wealth = &"common", sex = StringName(w[2]), age_band = StringName(w[3])}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
		root.add_child(rig)
		if w[0] == "sack":
			rig.hold(&"weapon_r", AiProps.make_prop(&"sack"))
		var an := RigAnimator.new(style)
		an.leg_k = rig.leg_k
		an.hips_rest = (rig.rest[&"hips"] as Vector3).y
		an.ready = false
		if &"walk" in an:
			an.set(&"walk", load("res://rig/walk_style.gd").call(&"of", look, 7, w[5]))
			an.set(&"load_k", w[6])
		var v := float(w[4])
		var strip: Image = null
		var x := -v * 2.0
		var t := 0.0
		for _i in 90:
			await process_frame       # the sculpted body is made on a worker
		var stride_s := 1.0
		var at0 := -1.0
		var shots := 0
		var p0 := 0.0
		while shots < _cols:
			await process_frame
			var dt := 1.0 / 60.0
			t += dt
			x += v * dt
			an.speed = v
			an.local_vel = Vector3(0, 0, v)
			var pose := NpcAssembler.apply_posture(an.evaluate(dt), look, false, 7.0)
			if w[0] == "sack":
				ResidentPoses.apply(pose, &"carry", t)
			rig.set_pose(pose)
			rig.rotation.y = PI * 0.5
			rig.position = Vector3(x, 0, 0)
			if t < 2.0:
				continue
			if at0 < 0.0:
				at0 = t
				p0 = an.phase
			if an.phase - p0 < float(shots) * TAU / float(_cols - 1):
				continue
			cam.position.x = x
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var h := img.get_height()
			var cell := img.get_region(Rect2i(img.get_width() / 2 - h * 2 / 5, 0, h * 4 / 5, h))
			if strip == null:
				strip = Image.create(cell.get_width() * _cols, h, false, cell.get_format())
			strip.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(cell.get_width() * shots, 0))
			shots += 1
		strip.save_png("%s/gait_%s.png" % [_out, w[0]])
		rig.queue_free()
	quit()
