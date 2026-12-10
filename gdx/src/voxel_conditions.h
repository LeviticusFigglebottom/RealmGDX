#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/image_texture3d.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <vector>
#include "voxel_volume.h"

namespace godot {

// Surface-condition simulation (wetness) on the volume's 8-voxel sky grid, exposed to shaders as
// an R8 ImageTexture3D. Ported from the reference fork's claude_voxel/voxel_conditions.cpp.
class VoxelConditions : public RefCounted {
	GDCLASS(VoxelConditions, RefCounted)
protected:
	static void _bind_methods();
public:
	Vector3i size;
	int cell = 8;
	std::vector<float> wet, exposure, water;
	float soak_rate = 1.0f / 25.0f, dry_shade_rate = 1.0f / 3600.0f, dry_sun_rate = 1.0f / 900.0f;
	TypedArray<Image> images;
	Ref<ImageTexture3D> texture;

	inline size_t at(int x, int y, int z) const { return (size_t)(z * size.y + y) * size.x + x; }

	void setup(const Ref<VoxelVolume> &volume);
	void set_water_levels(const PackedFloat32Array &levels, const Vector2i &lsize);
	void step(float dt, float rain, float sun, float wind);
	void set_rates(float soak_seconds, float dry_shade_seconds, float dry_sun_seconds);
	void add_wetness(const Vector3 &voxel, float radius, float amount);
	float get_wetness(const Vector3 &voxel) const;
	Vector3i get_size() const { return size; }
	int get_cell() const { return cell; }
	Ref<ImageTexture3D> get_texture() const { return texture; }
};

} // namespace godot
