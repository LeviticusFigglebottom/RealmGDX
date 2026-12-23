class_name Underwater
extends Node3D
## Switches the view to underwater when the camera dips below a water surface: the full-screen
## underwater pass (shaders/underwater.gdshader), drifting silt around the eye, and no above-water
## haze. Reads the same body values as the surface material, so above and below agree.
## Works anywhere: it only needs water_height(x, z) for the column the camera is in (a river takes river_height, by the point).

var water_height: Callable          # world (x, z) -> surface y, or -INF
var river_height: Callable          # the same for a river: world point -> surface y, or -INF
var surface_material: ShaderMaterial
var environment: Environment
var hide_when_under: Array[Node3D] = []   # above-water things (dust motes) that vanish under water

var river := false                        # the outdoor rivers' water (voxel_water.gdshader), not the lake's
var river_look: Callable                  # (ShaderMaterial): gives the pass the country's water colours

var _quad: MeshInstance3D
var _mat: ShaderMaterial
var _silt: GPUParticles3D
var _fog_was := true
var _under := false


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/underwater.gdshader")
	_mat.render_priority = -1          # before the water surface, which handles looking up at it
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_quad = MeshInstance3D.new()
	_quad.mesh = q
	_quad.material_override = _mat
	_quad.extra_cull_margin = 16384.0
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.visible = false
	add_child(_quad)
	_silt = _make_silt()
	add_child(_silt)
	if surface_material:
		for k in [&"absorption", &"scatter_color", &"clarity"]:
			_mat.set_shader_parameter(k, surface_material.get_shader_parameter(k))
	if river:
		_mat.set_shader_parameter(&"river", true)
		if river_look.is_valid():
			river_look.call(_mat)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not (river_height if river else water_height).is_valid():
		return
	var p := cam.global_position
	var h: float = river_height.call(p) if river else water_height.call(p.x, p.z)
	var near_surface := h > -INF and p.y < h + 0.25
	_quad.visible = near_surface
	_quad.global_position = p - cam.global_basis.z * 0.5
	_mat.set_shader_parameter(&"water_level", h)
	_mat.set_shader_parameter(&"submerged", 1.0 if near_surface else 0.0)
	var under := h > -INF and p.y < h
	_silt.emitting = under
	_silt.global_position = p - cam.global_basis.z * 2.0
	if under != _under:
		_under = under
		for n in hide_when_under:
			n.visible = not under
		if environment == null:
			environment = get_viewport().find_world_3d().environment
		if environment:
			if under:
				_fog_was = environment.fog_enabled
				environment.fog_enabled = false
			else:
				environment.fog_enabled = _fog_was


func _make_silt() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 300
	p.lifetime = 6.0
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-6, -6, -6), Vector3(12, 12, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(3, 2, 3)
	pm.gravity = Vector3(0, -0.01, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.05
	pm.turbulence_enabled = true
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.05
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.75, 0.9, 0.85)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA   # no specks right in the lens
	m.distance_fade_min_distance = 0.4
	m.distance_fade_max_distance = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.012)
	q.material = m
	p.draw_pass_1 = q
	return p
