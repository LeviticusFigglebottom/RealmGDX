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
// Native mesh buffers (M2 perf): the mesher appends to std::vectors and copies once into the packed arrays at the
// Godot boundary (commit_mesh). Element layout is identical, so the output is byte-identical to the old
// per-element PackedArray::push_back path, each of which was a call through the extension interface.
struct SurfBuf {
	std::vector<Vector3> v, n;
	std::vector<Color> col;
	std::vector<Vector2> uv, uv2;
	std::vector<int32_t> idx;
};

// Padded solidity snapshot for collision: s[((y + 1) * PZ + (z - oz + 1)) * PX + (x - ox + 1)], one cell of margin.
struct CollisionGrid {
	std::vector<uint8_t> s;
	int ox = 0, oz = 0, PX = 0, PY = 0, PZ = 0;
};

struct PaletteEntry { Color color; float sway = 0.0f; bool glow = false; float surface = 0.0f; };

struct MergeOut;   // voxel_volume.cpp: one band's merged fans and the tile's corner grid (corner-only borders)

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
	void mesh_region_y(int x0, int x1, int z0, int z1, int y0, int y1, float scale, const Vector3 &off, SurfBuf *sb) const;
	void collision_region(int x0, int x1, int z0, int z1, float scale, const Vector3 &off, std::vector<Vector3> &out) const;
	void make_solid_grid(int x0, int x1, int z0, int z1, CollisionGrid &g) const;
	static void collision_from_grid(const CollisionGrid &g, int x0, int x1, int z0, int z1, float scale, const Vector3 &off, std::vector<Vector3> &out);
	// M2: helpers for batch builders (MatterSim.build_remesh, VoxelJobs): commit native buffers at the Godot boundary.
	static PackedVector3Array faces_to_packed(const std::vector<Vector3> &f);
	static Ref<ArrayMesh> commit_mesh(SurfBuf *sb);
	PackedVector3Array build_collision(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const;
	Ref<Image> build_height_image(const Vector2i &from, const Vector2i &size, const PackedFloat32Array &water, const Vector2i &water_size) const;
	Array build_chunks(int chunk, float scale, const Vector3 &offset, bool collision = true) const;
	Ref<ArrayMesh> build_mesh(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const;
	// P1 perf: build_mesh with same-looking solid faces merged per layer (the same picture, far fewer vertices).
	Ref<ArrayMesh> build_mesh_merged(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const;
	// The same surfaces as [[mesh arrays, name], ...] and nothing sent to the card. Colours and normals are rounded as the
	// card's buffers round them, so whoever merges them gets what a mesh read back would have given.
	Array build_arrays_merged(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const;
	static Array as_read_back(const Array &arrays);
	void merged_surfaces(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset, SurfBuf *sb) const;
	void mesh_region_merged(int x0, int x1, int z0, int z1, int y0, int y1, float scale, const Vector3 &off, SurfBuf *sb, MergeOut *mo = nullptr) const;
	// P1 perf round nine: true = every lattice point on a merged face's border is a vertex (round eight); false (the
	// default) = only the points where another face has a corner. Process-wide; for the A/B check.
	static void set_merged_all_borders(bool p_all);
	static bool get_merged_all_borders();
	static void refuse_threads_after(int n);      // tests: thread_start.h
	void bake_sky(const Vector3i &from = Vector3i(), const Vector3i &to = Vector3i());
	void fill_blob(const Vector3 &centre, const Vector3 &radii, const PackedInt32Array &ids, float roughness = 0.25f, int seed = 0, bool only_air = false);
	void fill_taper(const Vector3 &a, const Vector3 &b, float radius_a, float radius_b, const PackedInt32Array &ids, int seed = 0, bool only_air = false);
	void fill_cone(const Vector3 &base, float height, float radius_base, float radius_top, const PackedInt32Array &ids, float roughness = 0.2f, int seed = 0, bool only_air = false);
	static float hash3(int x, int y, int z);
	static float value_noise(float x, float z, int seed);
	static float fbm(float x, float z, int seed, int octaves = 4);
};

} // namespace godot
