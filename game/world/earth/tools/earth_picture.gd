extends "res://world/earth/tests/test_earth_ground.gd"
## A picture of dug ground without a world round it (lane DG): a pit, a passage and an ore wall on a made-up page.
##   godot --path game --script res://world/earth/tools/earth_picture.gd -- <out dir>
## Under Xvfb this is a software render (llvmpipe / NOT GPU-verified).

func _init() -> void:
	_shoot.call_deferred()


func _shoot() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	EarthMesher.ensure_tables()
	var f := field()
	var l := ledger(f)
	for z in range(4, 16):
		for x in range(8, 26):
			for y in range(l.base_top(x, z) - 11 + maxi(0, 14 - x), l.base_top(x, z)):
				l.set_cell(Vector3i(x, y, z), 0)
	for x in range(26, 40):
		for z in range(8, 12):
			for y in range(10, 17):
				l.set_cell(Vector3i(x, y, z), 0)
	var holes := {Vector2i(0, 0): true, Vector2i(1, 0): true}
	var c := EarthMesher.cut(M.build_tile(f, 36), holes)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/grammar/voxel_terrain.gdshader")
	mat.set_shader_parameter(&"albedo_gain", 0.5)
	var root3 := Node3D.new()
	get_root().add_child(root3)
	var all: Array = [(c["rest"] as EarthMesher.Quads).arrays()]
	for p: Vector2i in holes:
		all.append(EarthMesher.patch(l.plot_copy(p), c["plots"][p], true)["arrays"])
	for a: Array in all:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		root3.add_child(mi)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	root3.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#9fb4c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#b8c4d0")
	env.environment.ambient_light_energy = 0.8
	root3.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 60.0
	root3.add_child(cam)
	get_root().size = Vector2i(1280, 720)
	var shots := {"pit": [Vector3(-2.5, 9.0, 8.0), Vector3(5.0, 4.0, 2.0)], "in_the_pit": [Vector3(3.2, 4.6, 2.6), Vector3(9.0, 3.2, 2.4)]}
	for nm: String in shots:
		cam.look_at_from_position(shots[nm][0], shots[nm][1])
		for _i in 8:
			await process_frame
		get_root().get_texture().get_image().save_png(dir.path_join("earth_%s.png" % nm))
	quit(0)
