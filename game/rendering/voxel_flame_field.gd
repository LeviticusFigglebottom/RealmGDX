class_name VoxelFlameField
extends MultiMeshInstance3D
## WS9b: every VoxelFlame of a scene in one MultiMesh (one draw call instead of one per torch, candle and brazier:
## the dungeon had ~40 in view).
## P1 perf (round six): the cubes move on the GPU. Each instance is one cube of a flame, animated by
## rendering/voxel_fire.gdshader (the valley's fires use the same shader). That shader is VoxelFlame.pose and
## VoxelFlame.heat in GLSL. Each instance carries the cube's seed, its tongue, the flame's phase and its size in
## INSTANCE_CUSTOM. A registered flame runs no script, and no flame cube is posed on the CPU each frame: the inn's
## 103 flames were 1 236 pose() calls a frame.
## The field rewrites a flame's cubes only when the flame moves, is hidden or shown, or goes, polling POLL_S apart.
## The cube, the unshaded look, the colours and the shadow setting are the flame's own.

const VOXEL := 1.0 / 16.0
const POLL_S := 0.1                 # how often moved, hidden or freed flames are noticed (they are almost all fixed)

var _flames: Array = []
var _seen: Array = []                # per flame: [global transform, visible] as last written
var _dirty := true
var _poll := 0.0


func _init() -> void:
	name = "VoxelFlameField"
	top_level = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * VOXEL
	var sm := ShaderMaterial.new()
	sm.shader = load("res://rendering/voxel_fire.gdshader")
	cube.material = sm
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = cube
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func register(f: Node) -> void:
	_flames.append(f)
	_seen.append([])
	_dirty = true


func flame_count() -> int:
	return _flames.size()


func _process(dt: float) -> void:
	_poll -= dt
	if not _dirty and _poll > 0.0:
		return
	_poll = POLL_S
	if not _dirty:
		for j in _flames.size():
			var f: Object = _flames[j]
			if not is_instance_valid(f):
				_dirty = true
				break
			var s: Array = _seen[j]
			var fl := f as VoxelFlame
			if s.is_empty() or s[0] != fl.global_transform or s[1] != fl.is_visible_in_tree():
				_write_flame(j, _first_cube(j))
	if _dirty:
		rebuild()


## Every flame's cubes again (a flame came or went).
func rebuild() -> void:
	_dirty = false
	var live: Array = []
	for f in _flames:
		if is_instance_valid(f):
			live.append(f)
	_flames = live
	_seen.resize(_flames.size())
	var total := 0
	for f: VoxelFlame in _flames:
		total += f.cubes
	if multimesh.instance_count != total:
		multimesh.instance_count = total
	var k := 0
	var box := AABB()
	for j in _flames.size():
		_write_flame(j, k)
		var p: Vector3 = (_flames[j] as VoxelFlame).global_position
		box = AABB(p, Vector3.ZERO) if j == 0 else box.expand(p)
		k += (_flames[j] as VoxelFlame).cubes
	custom_aabb = box.grow(2.0)          # the shader lifts a cube up to about 1 m over its flame's base


func _first_cube(j: int) -> int:
	var k := 0
	for i in j:
		k += (_flames[i] as VoxelFlame).cubes
	return k


func _write_flame(j: int, k: int) -> void:
	var f: VoxelFlame = _flames[j]
	var vis := f.is_visible_in_tree()
	_seen[j] = [f.global_transform, vis]
	for i in f.cubes:
		multimesh.set_instance_transform(k + i, cube_transform(f, i))
		multimesh.set_instance_custom_data(k + i, cube_custom(f, i))


## Cube i of flame f in the field: at the flame's global transform, scaled from the field's cube to the flame's voxel.
## Zero scale while the flame is hidden. The shader moves the cube from there.
static func cube_transform(f: VoxelFlame, i: int) -> Transform3D:
	var g := f.global_transform
	if not f.is_visible_in_tree() or f.seeds().size() != f.cubes or i >= f.cubes:
		return Transform3D(Basis.from_scale(Vector3.ZERO), g.origin)
	return g * Transform3D(Basis.from_scale(Vector3.ONE * (f.voxel / VOXEL)), Vector3.ZERO)


## INSTANCE_CUSTOM for cube i of flame f (rendering/voxel_fire.gdshader): r its seed, g its tongue / 2, b the flame's
## phase (the shader's own = b * 10, as VoxelFlame's), a the flame's size / 4.
static func cube_custom(f: VoxelFlame, i: int) -> Color:
	var tongue := i % 3 if f.cubes > 4 else 0
	return Color(f.seeds()[i], float(tongue) / 2.0, f.phase(), f.size / 4.0)


## What the shader draws for that cube `t` seconds into the field's clock: [local transform in the flame's voxels,
## colour], the same as the flame's own pose at its time own + t. Tests compare it with a lone flame.
static func cube_at(f: VoxelFlame, i: int, t: float) -> Array:
	var tongue := i % 3 if f.cubes > 4 else 0
	var own := f.phase() * 10.0
	var posed := VoxelFlame.pose(t + own, f.seeds()[i], tongue, own)
	var x := Transform3D(Basis.from_scale(Vector3.ONE * maxf(float(posed[1]) * f.size, 0.02)), (posed[0] as Vector3) * f.voxel * f.size)
	return [x, VoxelFlame.heat(posed[2])]
