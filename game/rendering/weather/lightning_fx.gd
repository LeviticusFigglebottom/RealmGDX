class_name LightningFX
extends Node3D
## Storm lightning. Most flashes stay inside the clouds; some strike the ground. A strike finds the
## highest thing near its spot (a tree crown, a chimney, a rock) from the voxel landing map, drops a
## jagged bolt of glowing voxels onto it with a few side branches, throws a burst of spark voxels and
## leaves a short warm afterglow. Each flash flickers (leader, return strokes) and lights the clouds
## from inside, the air and the land in cold white. The owner reads `flash` / `flash_dir` each frame.

const BOLT_CUBES := 1400
const SPARKS := 70
## Tests: make the next flash a ground strike, `seconds` from now.
func strike_in(seconds: float) -> void:
	_next = seconds
	_force = true


## Flicker: (time s, brightness). A first stroke, a dim gap, two return strokes, a fade.
const PATTERN := [[0.0, 0.0], [0.02, 1.4], [0.06, 0.25], [0.1, 1.1], [0.15, 0.35], [0.2, 0.9], [0.32, 0.15], [0.6, 0.0]]

var storm := 0.0                 # 0..1 from the weather
var find_target: Callable        # (world xz: Vector2, radius: float) -> Vector3 (INF if unknown ground)
var voxel_scale := 0.0625
var flash := 0.0
var flash_dir := Vector3.UP

var _next := 3.0
var _force := false   # next flash must strike the ground (tests)
var hold := false     # tests: freeze the next strike at its brightest
var _t := 99.0
var _strike := false
var _bolt: MultiMeshInstance3D
var _bolt_mat: ShaderMaterial
var _light: DirectionalLight3D
var _glow: OmniLight3D
var _sparks: GPUParticles3D
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("lightning_fx"))


func _ready() -> void:
	_bolt_mat = ShaderMaterial.new()
	_bolt_mat.shader = load("res://shaders/weather/bolt.gdshader")
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * voxel_scale * 2.0
	cube.material = _bolt_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cube
	mm.instance_count = BOLT_CUBES
	mm.visible_instance_count = 0
	_bolt = MultiMeshInstance3D.new()
	_bolt.multimesh = mm
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)
	_light = DirectionalLight3D.new()
	_light.light_color = Color(0.74, 0.8, 1.0)
	_light.shadow_enabled = true
	_light.visible = false
	add_child(_light)
	_glow = OmniLight3D.new()
	_glow.omni_range = 9.0
	_glow.visible = false
	add_child(_glow)
	_sparks = _make_sparks()
	add_child(_sparks)


func _make_sparks() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 75.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 6.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.damping_min = 0.5
	pm.damping_max = 1.5
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.85))
	ramp.set_color(1, Color(1.0, 0.45, 0.12, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(4.0, 3.2, 2.4)   # HDR: the sparks bloom
	var box := BoxMesh.new()
	box.size = Vector3.ONE * voxel_scale
	box.material = m
	p.draw_pass_1 = box
	p.amount = SPARKS
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _process(delta: float) -> void:
	_t += delta
	if hold and _strike and _t > 0.02:
		_t = 0.02
	flash = _flicker(_t)
	if storm > 0.05:
		_next -= delta
		if _next <= 0.0:
			_fire()
			_next = _rng.next_range(2.5, 9.0) / clampf(storm, 0.3, 1.0)
	_light.visible = flash > 0.01
	_light.light_energy = flash * (2.4 if _strike else 1.0)
	_bolt.visible = _strike and flash > 0.05
	_bolt_mat.set_shader_parameter(&"energy", flash)
	var after := clampf(1.0 - (_t - 0.15) / 0.8, 0.0, 1.0)   # warm afterglow at the strike
	_glow.visible = _strike and after > 0.0
	_glow.light_energy = maxf(flash * 5.0, after * after * 2.5)
	_glow.light_color = Color(0.8, 0.85, 1.0).lerp(Color(1.0, 0.55, 0.2), 1.0 - flash / 1.4)


func _flicker(t: float) -> float:
	for i in range(1, PATTERN.size()):
		if t < PATTERN[i][0]:
			var a: Array = PATTERN[i - 1]
			var b: Array = PATTERN[i]
			return lerpf(a[1], b[1], (t - a[0]) / (b[0] - a[0]))
	return 0.0


## A bolt onto `hit` now, whatever the storm's own clock says (cloud WE: the world struck something there). The land's
## cold light and the jag are the same as any strike's; no camera is asked.
func strike_at(hit: Vector3) -> void:
	_t = 0.0
	_strike = true
	_strike_down(hit, hit + Vector3(0.0, 30.0, 12.0))


func _strike_down(hit: Vector3, eye: Vector3) -> void:
	var top := hit + Vector3(_rng.next_range(-6.0, 6.0), 40.0, _rng.next_range(-6.0, 6.0))
	_build_bolt(top, hit)
	flash_dir = (top - eye).normalized()
	_light.look_at_from_position(top, hit, Vector3.FORWARD if absf((hit - top).normalized().y) > 0.99 else Vector3.UP)
	_glow.global_position = hit + Vector3(0, 0.4, 0)
	_sparks.global_position = hit + Vector3(0, 0.05, 0)
	_sparks.restart()
	_sparks.emitting = true


func _fire() -> void:
	_t = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var a := _rng.next_f01() * TAU
	if _force:  # tests: strike in front of the camera
		var f := -cam.global_basis.z
		a = atan2(f.z, f.x) + _rng.next_range(-0.3, 0.3)
	var spot := Vector2(eye.x, eye.z) + Vector2(cos(a), sin(a)) * _rng.next_range(5.0, 16.0)
	var hit := Vector3.INF
	if (_force or _rng.next_f01() < 0.45) and find_target.is_valid():
		hit = find_target.call(spot, 3.0)
	_force = false
	_strike = hit.is_finite()
	if _strike:
		_strike_down(hit, eye)
	else:  # in-cloud: somewhere up in the sky
		flash_dir = Vector3(cos(a) * 0.8, _rng.next_range(0.25, 0.7), sin(a) * 0.8).normalized()
		_light.look_at_from_position(eye + flash_dir * 50.0, eye, Vector3.FORWARD if flash_dir.y > 0.99 else Vector3.UP)


## A jagged path of voxel cubes from the cloud down to `hit`, plus a few branches.
func _build_bolt(top: Vector3, hit: Vector3) -> void:
	var cubes: Array[Vector3] = []
	var path := _jag(top, hit, 1.4)
	_voxelise(path, cubes)
	for b in _rng.next_int_range(2, 4):
		var from: Vector3 = path[_rng.next_int_range(1, path.size() / 2)]
		var dir := Vector3(_rng.next_range(-1.0, 1.0), -_rng.next_range(0.6, 1.2), _rng.next_range(-1.0, 1.0)).normalized()
		_voxelise(_jag(from, from + dir * _rng.next_range(4.0, 11.0), 0.9), cubes)
	var mm := _bolt.multimesh
	var n := mini(cubes.size(), BOLT_CUBES)
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis(), cubes[i]))
	mm.visible_instance_count = n


func _jag(a: Vector3, b: Vector3, wiggle: float) -> PackedVector3Array:
	var pts := PackedVector3Array([a])
	var steps := maxi(4, int(a.distance_to(b) / 1.1))
	for i in range(1, steps):
		var t := float(i) / steps
		var p := a.lerp(b, t)
		p += Vector3(_rng.next_range(-1.0, 1.0), _rng.next_range(-0.3, 0.3), _rng.next_range(-1.0, 1.0)) * wiggle * sin(t * PI)
		pts.append(p)
	pts.append(b)
	return pts


func _voxelise(pts: PackedVector3Array, out: Array[Vector3]) -> void:
	var g := voxel_scale * 2.0
	var last := Vector3.INF
	for i in range(pts.size() - 1):
		var seg := pts[i + 1] - pts[i]
		var steps := maxi(1, int(seg.length() / (g * 0.7)))
		for s in steps:
			var q := ((pts[i] + seg * (float(s) / steps)) / g).round() * g
			if q != last:
				out.append(q)
				last = q
