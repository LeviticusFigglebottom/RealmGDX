class_name WildSmoke
extends CPUParticles3D
## The smoke of wet leaves thrown on a fire (WildArts `smoke`): one cloud that wells up, lies `lasts_s` and blows off.

const FADE_S := 4.0

var _left := 0.0


static func make(radius_m: float, lasts_s: float) -> WildSmoke:
	var p := WildSmoke.new()
	p.name = "WildSmoke"
	p._left = lasts_s + FADE_S + 1.0
	p.amount = 90
	p.lifetime = FADE_S
	p.explosiveness = 0.0
	p.preprocess = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius_m * 0.62
	p.direction = Vector3.UP
	p.spread = 60.0
	p.gravity = Vector3(0.12, 0.10, 0.05)
	p.initial_velocity_min = 0.10
	p.initial_velocity_max = 0.45
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -10.0
	p.angular_velocity_max = 10.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.5
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(0.35, 0.9))
	grow.add_point(Vector2(1.0, 1.25))
	p.scale_amount_curve = grow
	var fades := Gradient.new()
	fades.offsets = PackedFloat32Array([0.0, 0.18, 0.65, 1.0])
	fades.colors = PackedColorArray([Color(0.66, 0.64, 0.56, 0.0), Color(0.62, 0.61, 0.55, 0.55), Color(0.56, 0.56, 0.53, 0.42), Color(0.5, 0.5, 0.49, 0.0)])
	p.color_ramp = fades
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius_m * 0.62
	var m := StandardMaterial3D.new()
	m.albedo_texture = _puff()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX       # it is as dark as the night it lies in
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.proximity_fade_enabled = true                       # it lies on the ground, it is not cut off by it
	m.proximity_fade_distance = 0.9
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position.y = 0.9
	return p


static var _tex: ImageTexture = null

## A ball of smoke with a ragged edge.
static func _puff() -> ImageTexture:
	if _tex != null:
		return _tex
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.055
	n.fractal_octaves = 3
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := clampf(1.0 - d - 0.28 * (n.get_noise_2d(x, y) + 0.35), 0.0, 1.0)
			var g := 0.86 + 0.14 * n.get_noise_2d(x + 90.0, y)
			im.set_pixel(x, y, Color(g, g, g, smoothstep(0.0, 0.55, a)))
	_tex = ImageTexture.create_from_image(im)
	return _tex


func _process(dt: float) -> void:
	_left -= dt
	if _left <= 0.0:
		queue_free()
