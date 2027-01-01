extends SceneTree
## A roll in pictures: light, in mail and cloak with a shield, in plate; ahead, back and to a side; and the quick step with his eyes on one
## foe. Twelve moments of each from his side, all the way through and up out of it, on one sheet: <dir>/<who>_<way>.jpg
##   godot --path game --fixed-fps 60 --script res://tools/motion/roll_sheet.gd -- out=<dir> [only=small,heavy] [ways=ahead,left]

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const CELL := Vector2i(320, 270)
const WAYS := {"ahead": Vector3(0, 0, 1), "back": Vector3(0, 0, -1), "left": Vector3(1, 0, 0), "slant": Vector3(-0.7, 0, 0.7), "step": Vector3(1, 0, 0)}
const KG := {"small": 3.0, "heavy": 24.0, "plate": 36.0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://roll"
	var only := PackedStringArray(["small", "heavy", "plate"])
	var ways := PackedStringArray(WAYS.keys())
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
		elif s.begins_with("only="):
			only = s.substr(5).split(",")
		elif s.begins_with("ways="):
			ways = s.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(CELL * 2)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 60, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_ := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 1, 30)
	shape.shape = box
	shape.position.y = -0.5
	floor_.add_child(shape)
	root.add_child(floor_)
	for i in 30:                                       # boards half a metre wide, so that one sees him go
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(12, 0.1, 0.5)
		m.mesh = b
		m.position = Vector3(0, -0.05, (i - 15) * 0.5)
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.45, 0.42, 0.34) if i % 2 == 0 else Color(0.38, 0.36, 0.30)
		m.material_override = mt
		floor_.add_child(m)
	var cam := Camera3D.new()
	cam.fov = 28.0
	root.add_child(cam)
	cam.make_current()
	for who: String in only:
		for way: String in ways:
			if way == "step" and who != "small":
				continue
			await _one(out, who, way, cam)
	quit()


func _one(out: String, who: String, way: String, cam: Camera3D) -> void:
	var a: RigActor = Sheet.person(root, who)
	a.bears_kg = KG[who]
	a.position = Vector3(0, 0.02, 0)
	a.fsm.set_tuning(CombatProfiles.resolve("arming_sword", "tp"), "arming_sword", CombatProfiles.doc().get("shared", {}) as Dictionary)
	if way == "step":
		a.rival_at = Vector3(0, 0, 5)
	a.set_physics_process(false)
	var d: Vector3 = WAYS[way]
	# he goes from left to right over the picture
	var side := d.cross(Vector3.UP).normalized()
	for i in 90:
		a.tick(DT)
		await physics_frame
	if not a.dodge(d):
		print("ROLL %s %s: refused" % [who, way])
	var how := a.dodge_how()
	var time := a.fsm.dodge_time()
	var n := 12
	var last := time + 0.22
	var sheet := Image.create(CELL.x * 4, CELL.y * 3, false, Image.FORMAT_RGB8)
	var got := 0
	var t := 0.0
	while got < n:
		if t >= last * float(got) / float(n - 1) - 0.001:
			var at := a.global_position + Vector3(0, 0.62, 0)
			cam.look_at_from_position(at - side * 5.2 + Vector3(0, 0.5, 0), at)
			await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * (got % 4), CELL.y * (got / 4)))
			got += 1
			continue
		a.tick(DT)
		await physics_frame
		t += DT
	sheet.save_jpg("%s/%s_%s.jpg" % [out, who, way], 0.85)
	print("ROLL %s %s: %s, %.2f s, table %.2f m, went %.2f m" % [who, way, how.kind, time, how.far, a.global_position.length()])
	a.queue_free()
	await process_frame
