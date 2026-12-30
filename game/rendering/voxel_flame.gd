class_name VoxelFlame
extends MultiMeshInstance3D
## A flame made of voxel cubes: three tongues whose cubes rise from the base, lean, shrink and cool from
## amber to deep red. One MultiMesh per flame; `size` scales it (torch ~0.6, brazier ~1.4).
## WS9b: with `field` set (a VoxelFlameField, rendering/voxel_flame_field.gd) the flame draws nothing itself and the
## field draws every registered flame's cubes, the same cubes, colours and motion, in one MultiMesh.
## P1 perf (round six): a fielded flame runs no script after _ready; the field's shader (rendering/voxel_fire.gdshader)
## moves its cubes on the GPU from the seeds and phase set here. A lone flame still poses its own cubes.

const HEAT: Array[Color] = [Color(1.25, 0.70, 0.20), Color(1.20, 0.42, 0.06), Color(0.95, 0.17, 0.02), Color(0.36, 0.03, 0.005)]

var size := 1.0
var cubes := 12
var cold := false                    # a pale blue fire, the watch-fire of something dead (a lone flame only)
var voxel := 1.0 / 16.0
var _seeds: PackedFloat32Array
var _t := 0.0
var _t0 := 0.0                        # the flame's own phase, 0..1
var field: Node = null               # VoxelFlameField, set before _ready (null: this flame draws itself)
var last_xform := Transform3D()      # the last cube posed (tests compare a fielded and a lone flame)
var last_color := Color()


func _ready() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * voxel
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	cube.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = cube
	multimesh.instance_count = cubes
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var eid := RealmRng.hash_string("%d,%d,%d:%.3f" % [roundi(position.x * 16.0), roundi(position.y * 16.0), roundi(position.z * 16.0), size])
	var key := RealmRng.hash_string("voxel_flame")
	_seeds.resize(cubes)
	for i in cubes:
		_seeds[i] = RealmRng.draw_f01(1, eid, RealmRng.STREAM_FIRE_SPREAD, key, i)
	_t0 = RealmRng.draw_f01(1, eid, RealmRng.STREAM_FIRE_SPREAD, key, cubes)
	_t = _t0 * 10.0
	if field != null:
		multimesh.visible_instance_count = 0
		field.call(&"register", self)
		set_process(false)


## The cubes' seeds (the field's shader reads them per instance).
func seeds() -> PackedFloat32Array:
	return _seeds


## The flame's own phase, 0..1.
func phase() -> float:
	return _t0


func _process(delta: float) -> void:
	_t += delta
	for i in cubes:
		var posed := pose(_t, _seeds[i], i % 3 if cubes > 4 else 0, _t0 * 10.0)
		var at: Vector3 = posed[0]
		var x := Transform3D(Basis.from_scale(Vector3.ONE * maxf(float(posed[1]) * size, 0.02)), at * voxel * size)
		var c := heat(posed[2])
		if cold:
			c = Color(c.r * 0.22, c.g * 0.8 + c.r * 0.3, c.r * 0.95)
		last_xform = x
		last_color = c
		multimesh.set_instance_transform(i, x)
		multimesh.set_instance_color(i, c)


## One cube of a flame `t` seconds old: [place in voxels over the base, scale in voxels, heat 0 the core .. 1 the dying
## tip]. Three tongues, the middle one tall, taper and lean together. rendering/voxel_fire.gdshader is the same flame.
static func pose(t: float, seed: float, tongue: int, own: float) -> Array:
	var u := fposmod(t * 1.15 + seed, 1.0)
	var side := tongue > 0
	var lean := sin(t * 5.3 + u * 4.0) * 0.8 + sin(t * 2.1 + own) * 0.6
	var turn := own * 3.0 + float(tongue) * PI
	var out_by := (1.5 if side else 0.0) * (1.0 - 0.6 * u)
	var tall := (4.2 if side else 7.0) * (0.88 + 0.12 * sin(t * 7.0 + float(tongue) * 2.0))
	var loose := (1.0 - u) * 1.3
	return [Vector3(cos(turn) * out_by + (fposmod(seed * 7.13, 1.0) - 0.5) * loose + lean * u, 0.4 + u * tall,
			sin(turn) * out_by + (fposmod(seed * 13.7, 1.0) - 0.5) * loose + cos(t * 4.1 + u * 3.0) * 0.5 * u),
		lerpf(1.9, 0.4, u) * smoothstep(-0.08, 0.16, u), clampf(u + (0.14 if side else 0.0) + (fposmod(seed * 5.3, 1.0) - 0.5) * 0.3, 0.0, 1.0)]


## Amber core, orange, red, a dark ember tip; bright enough to bloom, never so bright that the core goes white.
static func heat(u: float) -> Color:
	if u < 0.28:
		return HEAT[0].lerp(HEAT[1], u / 0.28)
	if u < 0.62:
		return HEAT[1].lerp(HEAT[2], (u - 0.28) / 0.34)
	return HEAT[2].lerp(HEAT[3], (u - 0.62) / 0.38)
