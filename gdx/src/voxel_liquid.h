#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

// Water surface mesher: flat "top" quads (run-merged along X, shore distance in COLOR.r, smoothed
// flow in UV2) and vertical "fall" walls where a cell steps down to a lower wet neighbour.
// Ported from the reference fork's claude_voxel/voxel_liquid.cpp (docs/SPEC.md).
class VoxelLiquid : public RefCounted {
	GDCLASS(VoxelLiquid, RefCounted)
protected:
	static void _bind_methods();
public:
	static Ref<ArrayMesh> build_mesh(const PackedFloat32Array &levels, const Vector2i &size, float scale, const Vector3 &offset, int max_run = 8);
};

} // namespace godot
