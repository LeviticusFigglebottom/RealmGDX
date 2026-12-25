extends SceneTree
## A look at what HamletSky draws, no gate: a cottage with its shutters open, half to and shut, a washing line hung and bare, a byre.
## xvfb-run -a godot --rendering-driver opengl3 --path game --script res://tests/we/hamlet_sky_look.gd -- out=<dir>
## (a software render shows shape only: NOT GPU-verified)

const Craft := preload("res://world/grammar/voxel_craft.gd")


func _initialize() -> void:
	_run.call_deferred()


func _mesh(surfaces: Array, at: Vector3, yaw := 0.0) -> Node3D:
	var m := ArrayMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	for sf: Array in surfaces:
		if (sf[0] as Array).is_empty():
			continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sf[0] as Array)
		m.surface_set_material(m.get_surface_count() - 1, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.rotation.y = yaw
	root.add_child(mi)
	return mi


func _run() -> void:
	var dir := OS.get_user_data_dir()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			dir = a.substr(4)
	root.size = Vector2i(1500, 800)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.66, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	root.add_child(env)
	var craft := Craft.new()
	craft.surfaces_only = true
	var hs := HamletSky.new()
	var leaf := hs.leaf_mesh()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	for si in leaf.get_surface_count():
		leaf.surface_set_material(si, mat)
	for k in 3:
		var pf := craft.build_structure("cottage", 3 + k)
		var house := _mesh(pf["surfaces"], Vector3(-11.0 + 9.0 * k, 0.0, 0.0), 0.5)
		for w: Array in HamletSky.learn("look%d" % k, pf["surfaces"]):
			for l in 2:
				var mi := MeshInstance3D.new()
				mi.mesh = leaf
				mi.transform = HamletSky.leaf_at(w, l, [0.0, 0.5, 1.0][k])
				house.add_child(mi)
	var line: Dictionary = craft.build_prop(HamletSky.LINE, 1)
	var two := HamletSky.split_washing((line["surfaces"] as Array)[0][0])
	_mesh([[two[0]]], Vector3(-8.0, 0.0, 8.0))
	_mesh([[two[1]]], Vector3(-8.0, 0.0, 8.0))
	_mesh([[two[0]]], Vector3(0.0, 0.0, 8.0))
	_mesh(HamletSky.byre_surfaces(HamletSky.byre_for("cow", 3)), Vector3(8.0, 0.0, 6.0), 0.4)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for shot: Array in [["all", Vector3(0, 6, 21), Vector3(0, 1.5, 0)], ["shut", Vector3(12.5, 2.5, 7.0), Vector3(7.5, 2.2, 0)], ["byre", Vector3(9.5, 1.8, 13.0), Vector3(8.0, 1.2, 6.0)]]:
		cam.look_at_from_position(shot[1], shot[2])
		for _i in 6:
			await process_frame
		root.get_texture().get_image().save_png(dir.path_join("hamlet_%s.png" % shot[0]))
	hs.free()
	quit(0)
