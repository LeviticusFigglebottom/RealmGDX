extends SceneTree
## A quick board of sculpted heads for working on faces and hair: a person a row, five headings, one sun and a blue sky.
## Seconds to run. The pictures to judge by are heads.gd's (the valley's own light); this one is for finding the shape.
## godot --path game --script res://rig/figure/tools/face_board.gd -- out=<png> [who=elder,drover] [cell=300] [light=noon|dusk] [bone=head]
## Headless: dump=<file> writes the triangles instead (position, normal, linear colour; 9 floats a corner), each person's
## count of floats first, for a look without a window.
##   who: creator presets, named people (orin_forge), style:<hair style> or people:<test_body_rules name>; default all eight presets

const YAWS: Array[float] = [0.0, 40.0, 90.0, 140.0, 180.0]


func _initialize() -> void:
	_run.call_deferred()


static func desc(who: String) -> Dictionary:
	for p: Dictionary in HeroLook.presets():
		if String(p.id) == who:
			return HeroLook.rig_desc(p.appearance, HeroLook.DRESSES[0])
	if who.begins_with("people:"):                      # anybody of test_body_rules' cast, by the name it prints
		for e: Array in (load("res://rig/figure/tests/test_body_rules.gd") as GDScript).call(&"people"):
			if String(e[0]) == who.substr(7).replace("_", " "):
				return e[1]
	if who.begins_with("style:"):
		var a: Dictionary = (HeroLook.presets()[1] as Dictionary).appearance.duplicate(true)
		(a.hair as Dictionary)["style"] = who.substr(6)
		return HeroLook.rig_desc(a, HeroLook.DRESSES[0])
	return NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 7 + who.length(), named = StringName(who), role = &"farmer" if who == "wendel_marsh" else &"commoner"}))


func _run() -> void:
	var o := {"out": "user://faces.png", "who": "", "cell": "300", "light": "noon", "dump": "", "bone": "head"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
	var who: PackedStringArray = String(o.who).split(",", false)
	if who.is_empty():
		for p: Dictionary in HeroLook.presets():
			who.append(String(p.id))
	if o.dump != "":
		var f := FileAccess.open(o.dump, FileAccess.WRITE)
		for w: String in who:
			var m := FigureModel.new()
			m.sculpt.plan(desc(w))
			m.ok = true
			var tris := PackedFloat32Array()
			(load("res://rig/figure/tools/head_stage.gd") as GDScript).call(&"add_tris", tris, m.bone_mesh(StringName(o.bone)).surface_get_arrays(0), Transform3D.IDENTITY)
			f.store_32(tris.size())
			f.store_buffer(tris.to_byte_array())
		f.close()
		quit()
		return
	var cell := int(o.cell)
	var vp := SubViewport.new()
	vp.size = Vector2i(cell, cell)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6b7684")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9b4c8") if o.light == "noon" else Color("#7f86a8")
	env.ambient_light_energy = 0.8 if o.light == "noon" else 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42 if o.light == "noon" else -10, 35, 0)
	sun.light_color = Color("#fff4e0") if o.light == "noon" else Color("#ffb070")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24.0
	vp.add_child(cam)
	cam.current = true
	var all := Image.create(cell * YAWS.size(), cell * who.size(), false, Image.FORMAT_RGB8)
	for r in who.size():
		var model := FigureModel.new()
		if not model.sculpt.plan(desc(who[r])):
			continue
		model.ok = true
		var mi := MeshInstance3D.new()
		mi.mesh = model.bone_mesh(StringName(o.bone))
		vp.add_child(mi)
		cam.look_at_from_position(Vector3(0, 0.22, 1.45), Vector3(0, 0.19, 0))
		for c in YAWS.size():
			mi.rotation_degrees.y = YAWS[c]
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			all.blit_rect(im, Rect2i(0, 0, cell, cell), Vector2i(c * cell, r * cell))
		mi.free()
	all.save_png(o.out)
	print("face board: ", o.out)
	quit()
