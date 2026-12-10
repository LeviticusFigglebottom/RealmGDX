extends Node3D
## Close-up check of every critter model in a row on a stone slab (tools/capture.gd). Views: all,
## rat, bugs, flyers.

var _cam: Camera3D
var _views := {
	&"all": [Vector3(0.0, 0.5, 1.0), Vector3(0.0, 0.05, 0.0)],
	&"rat": [Vector3(-0.2, 0.3, 0.55), Vector3(-0.5, 0.06, 0.0)],
	&"ratside": [Vector3(-0.85, 0.22, 0.25), Vector3(-0.5, 0.06, 0.0)],
	&"bugs": [Vector3(0.0, 0.3, 0.4), Vector3(0.0, 0.0, 0.0)],
	&"flyers": [Vector3(0.45, 0.3, 0.55), Vector3(0.45, 0.12, 0.0)],
	&"moths": [Vector3(0.45, 0.55, 0.2), Vector3(0.45, 0.12, 0.13)],
	&"bats": [Vector3(0.5, 0.62, -0.12), Vector3(0.5, 0.38, -0.45)],
}


func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/voxel.gdshader")
	mat.set_shader_parameter(&"conditions", 0.0)
	mat.set_shader_parameter(&"sky_occlusion", 0.0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#202226")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6a6e78")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.2, 0.4, 0.4)
	lamp.light_color = Color("#ffc888")
	lamp.light_energy = 0.8
	lamp.omni_range = 2.0
	add_child(lamp)
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 0.02, 1.0)
	slab.mesh = bm
	slab.position.y = -0.01
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#4a4640")
	slab.material_override = sm
	add_child(slab)
	var m := CritterModels.new()
	var rat := CritterRig.new().setup(m.rat(), mat)
	rat.position = Vector3(-0.5, 0, 0)
	rat.rotation.y = 0.9
	add_child(rat)
	var x := -0.2
	for kind: StringName in [&"beetle", &"roach", &"spider"]:
		for f in 2:
			var v: VoxelVolume = m.call(kind, f)
			_place(v, CritterModels.BUG_VOXEL, Vector3(x, 0, f * 0.22 - 0.11), mat)
		x += 0.2
	for f in 3:
		_place(m.moth(f), CritterModels.BUG_VOXEL, Vector3(0.32 + f * 0.13, 0.12, 0.14), mat)
	for f: int in [0, 2, 4]:
		_place(m.bat(f), CritterModels.BAT_VOXEL, Vector3(0.3 + f * 0.1, 0.2, -0.45), mat)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	var view := &"all"
	for a in OS.get_cmdline_user_args():
		if _views.has(StringName(a)):
			view = StringName(a)
	set_view(view)


func _place(v: VoxelVolume, voxel: float, at: Vector3, mat: Material) -> void:
	var s := v.get_size()
	var mi := MeshInstance3D.new()
	mi.mesh = v.build_mesh(Vector2i.ZERO, Vector2i(s.x, s.z), voxel, -Vector3(s.x / 2.0, 0, s.z / 2.0))
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, mat)
	mi.position = at
	mi.rotation.y = 0.5
	add_child(mi)


func set_view(view: StringName) -> void:
	_cam.position = _views[view][0]
	_cam.look_at(_views[view][1])
