#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <cstdint>
#include <vector>

namespace godot {
struct SurfBuf;

struct PaletteEntry { Color color; float sway = 0.0f; bool glow = false; float surface = 0.0f; };

class VoxelVolume : public RefCounted {
	GDCLASS(VoxelVolume, RefCounted)
protected:
	static void _bind_methods();
public:
	Vector3i size;
	std::vector<uint8_t> vox;
	PaletteEntry palette[256];
	// sky: 8^3-cell occupancy (0..255) and baked openness (0..255), both indexed (y*gz + z)*gx + x
	Vector3i sky_size;
	std::vector<uint8_t> occ, sky;
	float sample_sky(const Vector3 &p) const;
	void sky_cell(int cx, int cy, int cz);
	inline bool solid_ao(int x, int y, int z) const { return y < 0 || (inside(x, y, z) && vox[idx(x, y, z)] != 0); }

	inline bool inside(int x, int y, int z) const { return x >= 0 && y >= 0 && z >= 0 && x < size.x && y < size.y && z < size.z; }
	inline int64_t idx(int x, int y, int z) const { return x + (int64_t)size.x * (z + (int64_t)size.z * y); }

	void create(const Vector3i &p_size);
	Vector3i get_size() const { return size; }
	void set_voxel(int x, int y, int z, int id);
	int get_voxel(int x, int y, int z) const;
	void fill_box(const Vector3i &from, const Vector3i &to, int id);
	void fill_column(int x, int z, int y_from, int y_to, int id);
	int get_column_top(int x, int z) const;
	void set_palette_entry(int id, const Color &color, float sway, bool glow);
	void set_palette_surface(int id, int surface);
	PackedByteArray get_data() const;
	void set_data(const PackedByteArray &data);

	void mesh_region(int x0, int x1, int z0, int z1, float scale, const Vector3 &off, SurfBuf *sb) const;
	void collision_region(int x0, int x1, int z0, int z1, float scale, const Vector3 &off, PackedVector3Array &out) const;
	PackedVector3Array build_collision(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const;
	Ref<Image> build_height_image(const Vector2i &from, const Vector2i &size, const PackedFloat32Array &water, const Vector2i &water_size) const;
	Array build_chunks(int chunk, float scale, const Vector3 &offset, bool collision = true) const;
	Ref<ArrayMesh> build_mesh(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const;
	void bake_sky(const Vector3i &from = Vector3i(), const Vector3i &to = Vector3i());
	void fill_blob(const Vector3 &centre, const Vector3 &radii, const PackedInt32Array &ids, float roughness = 0.25f, int seed = 0, bool only_air = false);
	void fill_taper(const Vector3 &a, const Vector3 &b, float radius_a, float radius_b, const PackedInt32Array &ids, int seed = 0, bool only_air = false);
	void fill_cone(const Vector3 &base, float height, float radius_base, float radius_top, const PackedInt32Array &ids, float roughness = 0.2f, int seed = 0, bool only_air = false);
	static float hash3(int x, int y, int z);
	static float value_noise(float x, float z, int seed);
	static float fbm(float x, float z, int seed, int octaves = 4);
};

} // namespace godot
