extends SceneTree
## Lane creatures: the smugglers' queen with her chain and her rope (creatures/hand_line.gd), six moments beside each other.
##   godot --path game --script res://tools/creatures/line_frames.gd -- out=<dir>

const MOMENTS := [["chain", 0.2], ["chain", 0.55], ["chain", 0.8], ["hook", 0.2], ["hook_stuck", 0.5], ["swings_over", 0.4]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.substr(4)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 620)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.9, 0.0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.69, 0.76)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.82)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var floor_m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(60, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.34, 0.31)
	q.material = mat
	floor_m.mesh = q
	vp.add_child(floor_m)
	var stage := Node3D.new()
	vp.add_child(stage)
	PersonFoe._style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	PersonFoe._warm = CrowdRigFactory.new(false)
	for i in MOMENTS.size():
		var p := PersonFoe.make(stage, "smugglers", "queen", 3, 11)
		p._got[0] = PersonFoe._describe(p.row, 991, true)
		p._raise()
		p.rig.visible = true
		var at := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3((i - 2.5) * 4.0, 0, 0))
		for k in 3:
			p.show(at, String(MOMENTS[i][0]), float(MOMENTS[i][1]), 0.55, 0.1, 0.0, 1, Vector3.ZERO, 3.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.6
	vp.add_child(cam)
	cam.position = Vector3(0.6, 3.0, 9.0)
	cam.look_at(Vector3(0.6, 1.6, 0))
	for k in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join("queen_line_acts.png"))
	quit(0)
