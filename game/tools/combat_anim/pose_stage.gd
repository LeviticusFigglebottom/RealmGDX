extends SceneTree
## Iteration stage (combat-anim; not evidence): one fighter on a floor, held in a wind-up (or a bow / staff
## phase), photographed from several yaws at the face test's eye heights. Hold the render lock.
## godot --path game --script res://tools/combat_anim/pose_stage.gd -- out=<dir> family=heavy dir=overhead [gesture=flame] [hold=0.8] [yaws=-45,0,45] [eye=1.25]

var _out := "user://pose_stage"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fam := &"heavy"
	var dir := &"overhead"
	var gesture := &""
	var hold := 0.8
	var eye := 1.25
	var yaws: Array = [-45.0, 0.0, 45.0]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("family="):
			fam = StringName(arg.substr(7))
		elif arg.begins_with("dir="):
			dir = StringName(arg.substr(4))
		elif arg.begins_with("gesture="):
			gesture = StringName(arg.substr(8))
		elif arg.begins_with("hold="):
			hold = float(arg.substr(5))
		elif arg.begins_with("eye="):
			eye = float(arg.substr(4))
		elif arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("yaws="):
			yaws = Array(arg.substr(5).split(",")).map(func(x: String) -> float: return float(x))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(640, 640))
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	stage.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	floor_mi.mesh = pm
	stage.add_child(floor_mi)
	var col := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8, 0.2, 8)
	cs.shape = bs
	cs.position.y = -0.1
	col.add_child(cs)
	stage.add_child(col)
	var a: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, RigBake.material(), null, GearLayers.hero_desc(&"soldier"), &"blade")
	for i in 10:
		await process_frame
	a.set_family(fam)
	if gesture != &"":
		a.set_weapon_stance(&"staff_channel")
		a.anim.spell_gesture = gesture
		var st := WeaponKit.make_archetype("spell_staff")
		a.rig.hold(&"weapon_r", st)
		a.weapon = st
	for i in 5:
		await process_frame
	a.command(&"attack_press", {"dir": dir})
	var t0 := a._clock
	while a._clock - t0 < hold:
		await process_frame
	a.standalone = false
	var cam := Camera3D.new()
	cam.fov = 50.0
	stage.add_child(cam)
	cam.current = true
	for y: float in yaws:
		var d := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(y))
		cam.global_position = d * 3.4 + Vector3(0, eye, 0)
		cam.look_at(Vector3(0, 1.0, 0))
		cam.fov = 30.0
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s%s_y%+d.png" % [_out, fam, dir, ("_" + gesture) if gesture != &"" else "", int(y)])
	quit()
