class_name VoxelFlame
extends MultiMeshInstance3D
## A flame made of voxel cubes: each cube rises from the base, drifts, shrinks and cools from
## yellow to deep red. One MultiMesh per flame; `size` scales it (torch ~0.6, brazier ~1.4).
## WS9b: with `field` set (a VoxelFlameField, rendering/voxel_flame_field.gd) the flame draws nothing itself and the
## field draws every registered flame's cubes, the same cubes, colours and motion, in one MultiMesh.

const COLORS := [Color("#fff0a0"), Color("#ffd060"), Color("#ffa030"), Color("#ff6a18"), Color("#d83a0c")]

var size := 1.0
var cubes := 12
var voxel := 1.0 / 16.0
var _seeds: PackedFloat32Array
var _t := 0.0
var field: Node = null               # VoxelFlameField, set before _ready (null: this flame draws itself)
var xforms: Array[Transform3D] = []  # with a field: each cube's local transform this frame (cube size `voxel`)
var colors: PackedColorArray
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
	_t = RealmRng.draw_f01(1, eid, RealmRng.STREAM_FIRE_SPREAD, key, cubes) * 10.0
	if field != null:
		xforms.resize(cubes)
		colors.resize(cubes)
		multimesh.visible_instance_count = 0
		field.call(&"register", self)


func _process(delta: float) -> void:
	_t += delta
	for i in cubes:
		var life := fposmod(_t * 1.6 + _seeds[i], 1.0)            # 0 born at the base .. 1 gone
		var k := float(i) / cubes
		var sway := sin(_t * 9.0 + _seeds[i] * 20.0) * 0.6
		var p := Vector3(sway * (0.5 + life) + (k - 0.5) * 1.6, life * 5.5, cos(_t * 7.0 + _seeds[i] * 13.0) * 0.6 * life) * voxel * size
		var sc := (1.0 - life * 0.8) * size * (1.2 if i % 3 == 0 else 0.9)
		var x := Transform3D(Basis.from_scale(Vector3.ONE * maxf(sc, 0.05)), p)
		var c: Color = COLORS[mini(int(life * COLORS.size()), COLORS.size() - 1)] * (3.2 - life * 1.8)   # HDR: the core blooms
		last_xform = x
		last_color = c
		if field != null:
			xforms[i] = x
			colors[i] = c
		else:
			multimesh.set_instance_transform(i, x)
			multimesh.set_instance_color(i, c)
