class_name AirFX
extends Node3D
## Small life in the air around the camera: dust motes that only show where light falls on them
## (so they sparkle inside sunbeams and vanish in shade), and fireflies that come out after dusk.
## Both live in a box that follows the camera, so they cost the same anywhere in an endless world.

const BOX := Vector3(16, 6, 16)

var atmosphere: Atmosphere

var _dust: GPUParticles3D
var _flies: GPUParticles3D
var _fly_mat: StandardMaterial3D


func _ready() -> void:
	# Dust: adds only the direct light that reaches it, so it shows in beams and vanishes in shade.
	var dm := ShaderMaterial.new()
	dm.shader = load("res://shaders/mote.gdshader")
	_dust = _cloud(1400, 14.0, 0.014, dm, 0.05)
	# Fireflies: emissive, so they bloom; they blink by fading in and out over their life.
	_fly_mat = StandardMaterial3D.new()
	_fly_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fly_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fly_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_fly_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_fly_mat.vertex_color_use_as_albedo = true
	_fly_mat.albedo_color = Color(2.6, 3.2, 0.9)
	_flies = _cloud(70, 5.0, 0.035, _fly_mat, 0.5)
	var pm: ParticleProcessMaterial = _flies.process_material
	pm.emission_box_extents = Vector3(BOX.x, 1.2, BOX.z) * 0.5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.35, 0.55, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt


func _cloud(amount: int, lifetime: float, size: float, mat: Material, speed: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(-BOX, BOX * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = BOX * 0.5
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.3
	pm.initial_velocity_max = speed
	pm.turbulence_enabled = true
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_noise_speed = Vector3(0.05, 0.02, 0.05)
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.06
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	p.draw_pass_1 = q
	add_child(p)
	return p


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or atmosphere == null:
		return
	# Box centred a little ahead of the eye, where motes can actually be seen.
	global_position = cam.global_position - cam.global_basis.z * BOX.x * 0.3
	var night := 1.0 - atmosphere.daylight
	_dust.amount_ratio = lerpf(1.0, 0.25, night)
	_flies.emitting = night > 0.35
	_flies.amount_ratio = smoothstep(0.35, 0.9, night)
	var w := atmosphere.wind_dir.normalized() * atmosphere.wind_now * 0.25
	(_dust.process_material as ParticleProcessMaterial).gravity = Vector3(w.x, 0.0, w.y)
