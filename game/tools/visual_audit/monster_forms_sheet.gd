extends SceneTree
## Lane dungeons: every body of data/monsters/forms.json (and the hand-made ones) standing by a man's height, one sheet.
##   godot --path game --script res://tools/visual_audit/monster_forms_sheet.gd -- out=<dir> [only=a,b]
## Headless (--headless): builds each and prints its size and voxels; exits 1 when one does not build.

const W := 300
const H := 300


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "."
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("only="):
			only = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var md := MonsterData.new()
	md.load_all()
	var rb := MonsterRigBuilder.new(MonsterPalette.new(md.palette_groups))
	var ids: Array = ["skeleton", "goblin_tribe", "giant_spider", "restless_ghost"] + MonsterForms.rows().keys()
	if not only.is_empty():
		ids = Array(only)
	var head := DisplayServer.get_name() == "headless"
	var bad := 0
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	if not head:
		root.size = Vector2i(900, 900)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.DIM_GRAY.darkened(0.45)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color.LIGHT_STEEL_BLUE
		env.ambient_light_energy = 0.5
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.glow_enabled = true
		var we := WorldEnvironment.new()
		we.environment = env
		world.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, 0.6, 0.0)
		sun.light_energy = 1.3
		world.add_child(sun)
		var pole := MeshInstance3D.new()               # 1.75 m, a man
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 1.75, 0.05)
		pole.mesh = bm
		pole.position = Vector3(-1.05, 0.875, 0.0)
		world.add_child(pole)
		cam.fov = 40.0
		world.add_child(cam)
		cam.make_current()
	var cols := 9
	var sheet := Image.create(cols * W, ((ids.size() + cols - 1) / cols) * H, false, Image.FORMAT_RGB8)
	for i in ids.size():
		var t := Time.get_ticks_msec()
		var rig := rb.build(String(ids[i]), 1, &"none")
		var mesh: ArrayMesh = OccupantBody.bake(rig) if bool(rig.get("ok", false)) else null
		if mesh == null:
			bad += 1
			print("FORM FAIL ", ids[i], " ", rig.get("error", ""))
			continue
		print("FORM ", ids[i], " h %.2f vox %d %d ms aabb %s" % [float(rig.height_m), int(rig.total_voxels), Time.get_ticks_msec() - t, mesh.get_aabb().size])
		if head:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.rotation.y = 0.55
		world.add_child(mi)
		var size := maxf(2.0, maxf(mesh.get_aabb().size.y, mesh.get_aabb().size.x) * 1.15)
		cam.position = Vector3(0.0, size * 0.62, size * 1.75)
		cam.look_at(Vector3(0.0, size * 0.42, 0.0))
		for k in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var sd := mini(img.get_width(), img.get_height())
		img = img.get_region(Rect2i((img.get_width() - sd) / 2, (img.get_height() - sd) / 2, sd, sd))
		img.resize(W, H, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, W, H), Vector2i((i % cols) * W, (i / cols) * H))
		mi.free()
	if not head:
		sheet.save_jpg(out.path_join("monster_forms.jpg"), 0.92)
		print("FORMS ", ids)
		OS.kill(OS.get_process_id())
	print("SUMMARY: %d/%d PASS, %d FAIL" % [ids.size() - bad, ids.size(), bad])
	quit(1 if bad > 0 else 0)
