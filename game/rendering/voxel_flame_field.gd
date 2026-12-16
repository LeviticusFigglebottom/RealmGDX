class_name VoxelFlameField
extends MultiMeshInstance3D
## WS9b: every VoxelFlame of a scene in one MultiMesh (one draw call instead of one per torch, candle and brazier:
## the dungeon had ~40 in view). Each registered flame still animates its own cubes (rendering/voxel_flame.gd, the
## same seeds, motion and colours); this field copies them, placed by the flame's global transform and scaled from
## the flame's voxel to the field's cube, after the flames have moved them this frame. A hidden flame (or one under
## a hidden parent) shows nothing. The cube, its unshaded vertex-colour material and the shadow setting are the
## flame's own.

const VOXEL := 1.0 / 16.0

var _flames: Array = []


func _init() -> void:
	name = "VoxelFlameField"
	top_level = true
	process_priority = 50                # after every flame's _process this frame
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	cube.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = cube
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func register(f: Node) -> void:
	_flames.append(f)


func flame_count() -> int:
	return _flames.size()


func _process(_dt: float) -> void:
	var live: Array = []
	var total := 0
	for f in _flames:
		if is_instance_valid(f):
			live.append(f)
			total += int(f.cubes)
	_flames = live
	if multimesh.instance_count != total:
		multimesh.instance_count = total
	var k := 0
	for f: VoxelFlame in _flames:
		for i in f.cubes:
			multimesh.set_instance_transform(k, cube_transform(f, i))
			if f.colors.size() == f.cubes:
				multimesh.set_instance_color(k, f.colors[i])
			k += 1


## Where cube i of flame f is drawn in the field: the flame's own cube transform (cube size f.voxel) placed by the
## flame's global transform and scaled to the field's cube; nothing (zero scale) while the flame is hidden.
static func cube_transform(f: VoxelFlame, i: int) -> Transform3D:
	var g := f.global_transform
	if not f.is_visible_in_tree() or f.xforms.size() != f.cubes:
		return Transform3D(Basis.from_scale(Vector3.ZERO), g.origin)
	var x: Transform3D = f.xforms[i]
	return g * Transform3D(x.basis.scaled(Vector3.ONE * (f.voxel / VOXEL)), x.origin)
