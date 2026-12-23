extends SceneTree
## The scenic places' forms by themselves, one picture each: from where he comes (+z), at a man's eye a little drawn back, a grey
## figure 1.75 m high beside it for size. Needs a display (Xvfb with a software Vulkan will do: such a frame is
## `llvmpipe / NOT GPU-verified` and judges shape and colour only, never the look in the world).
##   godot --path game --script res://world/wild/scenic/tools/scenic_studio.gd -- out=<dir> [only=a,b] [hour=day|low|night] [far=1.0] [side=0]
##     far: how much further back (1.5: half as far again); side: degrees round the form

var arg := {"out": "", "only": "", "hour": "day", "far": "1.0", "side": "0"}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(String(arg["out"]))
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(960, 600)
	DisplayServer.window_set_size(Vector2i(960, 600))
	root.msaa_3d = Viewport.MSAA_2X
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.6, 0.8, 30.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	var hour := String(arg["hour"])
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = {"day": Color.LIGHT_STEEL_BLUE, "low": Color.BURLYWOOD, "night": Color.MIDNIGHT_BLUE.darkened(0.6)}[hour]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.LIGHT_STEEL_BLUE
	e.ambient_light_energy = {"day": 0.45, "low": 0.35, "night": 0.10}[hour]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-18 if hour == "low" else -48, -35, 0)
	sun.light_energy = {"day": 1.5, "low": 1.4, "night": 0.10}[hour]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	root.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color.DARK_OLIVE_GREEN.darkened(0.45)
	fm.roughness = 1.0
	fl.material_override = fm
	root.add_child(fl)
	var man := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = 1.75
	cm.radius = 0.24
	man.mesh = cm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color.DIM_GRAY
	man.material_override = mm
	root.add_child(man)
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	cam.make_current()
	var tmat := ShaderMaterial.new()
	tmat.shader = load("res://shaders/nature_tree.gdshader")
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/voxel_glow.gdshader")
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/nature_pool.gdshader")
	var fs: RefCounted = (load("res://world/foliage/biome_flora_set.gd") as GDScript).new()
	var only := String(arg["only"]).split(",", false)
	for id: String in ScenicPieces.ids():
		if not only.is_empty() and not only.has(id):
			continue
		var t0 := Time.get_ticks_usec()
		var made := ScenicPieces.make(id, 77)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var holder := Node3D.new()
		root.add_child(holder)
		ScenicView.dress(holder, made, tmat, gmat, pmat)
		if holder.has_node(ScenicView.NIGHT_PART):
			(holder.get_node(ScenicView.NIGHT_PART) as Node3D).visible = hour == "night"
		for t: Array in made["trees"]:
			var lv: Array = fs.call(&"fine_levels", String(t[0]))
			if lv.is_empty():
				print("NO SUCH TREE ", t[0])
				continue
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (lv[0] as Dictionary)["arrays"])
			am.surface_set_material(0, tmat)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.position = t[1]
			mi.scale = Vector3.ONE * 1.36 * float(t[2])
			mi.set_instance_shader_parameter(&"tree_like", 1.0)
			holder.add_child(mi)
		var box := AABB()
		for q: Vector3 in made["arrays"][Mesh.ARRAY_VERTEX]:
			box = box.expand(q)
		var wide := maxf(maxf(box.size.x, box.size.z), box.size.y * 1.5)
		var back := (wide * 0.72 + 1.6) * float(arg["far"])
		var ang := deg_to_rad(float(arg["side"]))
		cam.position = Vector3(sin(ang) * back, 1.7 + wide * 0.16, cos(ang) * back)
		cam.look_at(Vector3(0, minf(box.end.y * 0.42, 12.0), 0))
		man.position = Vector3(-minf(wide * 0.34 + 0.8, back * 0.42), 0.875, 1.0)
		for _f in 8:
			await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(String(arg["out"]).path_join(id + ("" if hour == "day" else "_" + hour) + ".png"))
		var tris := (made["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("FORM %s: %d triangles, %.0f ms, %.1f x %.1f x %.1f m, %d solids, %d trees%s" % [id, tris, ms, box.size.x, box.size.y, box.size.z, (made["solids"] as Array).size(),
			(made["trees"] as Array).size(), ", glows" if made.has("glow") else ""])
		holder.queue_free()
	quit()
