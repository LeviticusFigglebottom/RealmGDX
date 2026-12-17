extends SceneTree
## Iteration stage: a grid of heads from plain face dictionaries, at conversation distance.
## godot --path game --script res://rig/figure/tools/head_stage.gd -- out=<png> [yaw=20] [mood=rest] [res=4]
## Headless: dump=<file> writes the triangles (position, normal, linear colour; 9 floats a corner) for an offline look.

const FACES: Array[Dictionary] = [
	{skin = ["#f0cfae", "#dcb08c", "#b98664", "#8f5f45"], hair = ["#8a5a34", "#6e4526", "#4f3019"], iris = "#4a7aa0", sex = "m", hair_style = "short", jaw = "square", brows = "thick", beard = "stubble", marks = ["scar_cheek"]},
	{skin = ["#f3d6bd", "#e2b897", "#c08d6e", "#95644c"], hair = ["#b8622e", "#964a20", "#6c3214"], iris = "#4f7d4a", sex = "f", hair_style = "long", brows = "soft", freckles = true, mouth = "full", nose = "button"},
	{skin = ["#9a6844", "#7e5234", "#5f3b25", "#432818"], hair = ["#2e2320", "#211917", "#15100f"], iris = "#5a3a20", sex = "f", hair_style = "braids", brows = "arched", mouth = "full", nose = "broad"},
	{skin = ["#5a3a28", "#472c1e", "#351f15", "#25150e"], hair = ["#2a2422", "#1e1a19", "#131010"], iris = "#6a4420", sex = "m", hair_style = "cropped", beard = "short", nose = "broad", jaw = "square", eyes = "deep"},
	{skin = ["#eccaa8", "#d8ab85", "#b58260", "#8a5b42"], hair = ["#d8d4ca", "#bab5aa", "#938e84"], iris = "#6a8290", sex = "m", age = "elder", hair_style = "bald", beard = "long", nose = "hooked", eyes = "heavy", brows = "heavy"},
	{skin = ["#e6c09a", "#cf9f78", "#aa7855", "#80543b"], hair = ["#4a3a30", "#382b24", "#261c18"], iris = "#5a4630", sex = "m", hair_style = "receding", beard = "moustache", jaw = "round", stout = 0.9, rosy = true, nose = "button"},
	{skin = ["#d9ad80", "#be8f62", "#996b45", "#714a2e"], hair = ["#3a2c22", "#2a1f18", "#1c1410"], iris = "#3f5a3a", sex = "f", hair_style = "bun", brows = "thin", eyes = "narrow", mouth = "thin", nose = "long"},
	{skin = ["#f0cfae", "#dcb08c", "#b98664", "#8f5f45"], hair = ["#d8b060", "#b88c40", "#8a642a"], iris = "#4a7aa0", sex = "m", age = "child", hair_style = "wild"},
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://heads.png"
	var yaw := 20.0
	var mood := "rest"
	var res := 4
	var dump := ""
	var tris := PackedFloat32Array()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("yaw="):
			yaw = float(a.substr(4))
		elif a.begins_with("mood="):
			mood = a.substr(5)
		elif a.begins_with("dump="):
			dump = a.substr(5)
		elif a.begins_with("res="):
			res = int(a.substr(4))
	root.size = Vector2i(1600, 900)
	var stage := Node3D.new()
	root.add_child(stage)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6b7684")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9b4c8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_color = Color("#ffeccb")
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	stage.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.25
	cam.position = Vector3(0, 0, 3)
	stage.add_child(cam)
	cam.current = true
	var pick := {"rest": [&"eyes_open", &"brow_rest", &"mouth_rest"], "angry": [&"eyes_half", &"brow_angry", &"mouth_grim"], "pleased": [&"eyes_open", &"brow_up", &"mouth_smile"],
		"hurt": [&"eyes_shut", &"brow_sad", &"mouth_shout"], "talk": [&"eyes_open", &"brow_rest", &"mouth_talk"]}
	for i in FACES.size():
		var fc := {}
		for k: String in FACES[i]:
			var val: Variant = FACES[i][k]
			fc[k] = (val as Array).map(func(c: String) -> Color: return Color(c)) if k in ["skin", "hair"] else val
		fc.iris = Color(fc.iris)
		fc.beard_ramp = fc.hair
		fc.brow_colour = (fc.hair[1] as Color).darkened(0.1)
		fc.seed = i
		var t0 := Time.get_ticks_usec()
		var ops := FigureOps.new()
		var hd := FigureHead.new(ops, fc, 0.0)
		hd.build()
		hd.features()
		var t1 := Time.get_ticks_usec()
		var s: Object = ClassDB.instantiate(&"FigureSculptor")
		ops.materials_to(s)
		var js := PackedVector3Array()
		js.resize(FigureOps.bone_count())
		s.call(&"set_joints", js)
		var cells: int = s.call(&"sculpt", ops.list, res)
		var t2 := Time.get_ticks_usec()
		var fold := PackedInt32Array()
		for b: StringName in pick[mood]:
			fold.append_array([FigureOps.bone_index(b), 2])
		var arr: Array = s.call(&"bake", PackedInt32Array([2]), 1, fold, false)
		var t3 := Time.get_ticks_usec()
		print("head %d: ops %d us, sculpt %d us, bake %d us, %d cells, %d verts" % [i, t1 - t0, t2 - t1, t3 - t2, cells, (arr[0] as PackedVector3Array).size()])
		if dump != "":
			add_tris(tris, arr, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(-0.82 + 0.545 * (i % 4), 0.1 if i < 4 else -0.52, 0)))
			continue
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, RigBake.material())
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.position = Vector3(-0.82 + 0.545 * (i % 4), 0.1 if i < 4 else -0.52, 0)
		mi.rotation_degrees.y = yaw
		stage.add_child(mi)
	if dump != "":
		FileAccess.open(dump, FileAccess.WRITE).store_buffer(tris.to_byte_array())
		quit()
		return
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	quit()


static func add_tris(to: PackedFloat32Array, arr: Array, x: Transform3D) -> void:
	if arr.is_empty():
		return
	var p: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
		var v := x * p[i]
		var m := x.basis * n[i]
		to.append_array([v.x, v.y, v.z, m.x, m.y, m.z, c[i].r, c[i].g, c[i].b])
