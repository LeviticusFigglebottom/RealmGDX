class_name SurfaceConditions
extends Node
## Runs the world's surface-condition simulation (VoxelConditions, in the claude_voxel module) and
## hands its grid to the voxel material. Wetness today; snow, soot and moss later share the grid.
## Weather and the clock feed it: rain (0..1), sun (0..1, how hard it is drying), wind (0..2).
## Gameplay asks wetness_at() and calls splash() for spills, buckets and splashes.

const STEP := 0.25   # seconds between simulation steps (the grid is coarse; this is plenty)

var rain := 0.0
var sun := 1.0
var wind := 0.3

var _sim := VoxelConditions.new()
var _offset: Vector3   # voxel -> world: (v + offset) * scale
var _scale := 1.0
var _acc := 0.0


func setup(volume: VoxelVolume, water_levels: PackedFloat32Array, water_size: Vector2i,
		offset: Vector3, scale: float, materials: Array) -> void:
	_offset = offset
	_scale = scale
	_sim.setup(volume)
	# Rain soaks open ground in ~20 s; drying takes ~15 min in full sun, ~1 h in still shade,
	# so the world stays visibly wet long after a shower.
	_sim.set_rates(20.0, 3600.0, 900.0)
	_sim.set_water_levels(water_levels, water_size)
	var extent := Vector3(_sim.get_size()) * float(_sim.get_cell()) * scale
	for m: ShaderMaterial in materials:
		m.set_shader_parameter(&"wetness_grid", _sim.get_texture())
		m.set_shader_parameter(&"grid_origin", offset * scale)
		m.set_shader_parameter(&"grid_extent", extent)
	for i in 4:  # settle the shorelines: damp band above the water, wicking into banks
		_sim.step(30.0, 0.0, 0.0, 0.0)


## Fast-forward rain for `seconds` (tests and time skips).
func soak(seconds: float, amount := 1.0) -> void:
	var t := 0.0
	while t < seconds:
		_sim.step(5.0, amount, 0.0, 0.0)
		t += 5.0


func texture() -> Texture3D:
	return _sim.get_texture()


func grid_origin() -> Vector3:
	return _offset * _scale


func grid_extent() -> Vector3:
	return Vector3(_sim.get_size()) * float(_sim.get_cell()) * _scale


func wetness_at(world: Vector3) -> float:
	return _sim.get_wetness(world / _scale - _offset)


func splash(world: Vector3, radius: float, amount: float) -> void:
	_sim.add_wetness(world / _scale - _offset, radius / _scale, amount)


func _process(delta: float) -> void:
	_acc += delta
	if _acc >= STEP:
		_sim.step(_acc, rain, sun, wind)
		_acc = 0.0
