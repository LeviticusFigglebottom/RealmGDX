extends SceneTree
## A sheet of what deeds leave on the body (BodyMarks), drawn in a window: the hero's hands close, one square for none, then
## soot 1..3, frost 1..3, rot 1..3 and light 1..3; the last square is the whole man with soot 3. One figure, marked anew for
## each square. Out: user://marks_sheet.png, or `-- out=<file>`; `-- dusk` for a low light.
##   godot --path game --script res://magic/tools/marks_sheet.gd -- out=C:/tmp/marks.png

const CELL := 300


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://marks_sheet.png"
	var dusk := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
		dusk = dusk or a == "dusk"
	FigureModel.enabled = true
	root.size = Vector2i(600, 600)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.10, 0.11, 0.15) if dusk else Color(0.55, 0.62, 0.70)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.55, 0.7)
	env.environment.ambient_light_energy = 0.12 if dusk else 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 0.12 if dusk else 1.1
	root.add_child(sun)
	var rd := HeroLook.rig_desc(HeroLook.default_appearance())
	rd["worn_kit"] = {"pieces": {}, "tunic": &"gear_madder", "trous": &"gear_undyed", "boot": &"gear_leather", "belt": &"gear_leather"}
	var r := VoxelRig.new()
	root.add_child(r)
	r.build(rd, null, null)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var rows: Array[Vector4] = [Vector4.ZERO]
	for i in 4:
		for s: float in BodyMarks.rule(BodyMarks.TINTS[i])["strength"]:
			var m := Vector4.ZERO
			m[i] = s
			rows.append(m)
	rows.append(Vector4(1, 0, 0, 0))
	var sheet := Image.create(CELL * 7, CELL * 2, false, Image.FORMAT_RGB8)
	for i in rows.size():
		var whole := i == rows.size() - 1
		var hand := r.bones[&"hand_r"].global_position as Vector3
		cam.fov = 34.0 if whole else 24.0
		cam.position = Vector3(0, 1.0, 3.2) if whole else hand + Vector3(-0.35, 0.05, 0.80)
		cam.look_at(Vector3(0, 0.9, 0) if whole else hand + Vector3(0, -0.06, 0))
		r.set_marks(rows[i])
		for _i in 30 if i == 0 else 6:
			await process_frame
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(CELL, CELL)
		sheet.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i((i % 7) * CELL, (i / 7) * CELL))
	sheet.save_png(out)
	print("marks sheet: ", out)
	FigureModel.settle()
	quit(0)
