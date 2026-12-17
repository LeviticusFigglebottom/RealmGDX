#pragma once
// RegionKernel: the hot loops of a region page (docs/slice/b1/PAGING.md), bit for bit what the GDScript does:
//   cells()      = VoxelTerrainField.cells_of + _material for pages outside Belorgard
//   mesh_tiles() = VoxelTerrainMesher.build_tile (any page, Belorgard included), several tiles into one surface
// Plain data in, plain arrays out; no engine calls, so any worker thread may run them.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace godot {

class RegionKernel : public RefCounted {
	GDCLASS(RegionKernel, RefCounted)

	int dg = 0;
	int64_t seed = 1, gi = 0, gj = 0; // gi, gj: the region cell of this page's cell 0 (broad shade fields run on it)
	double dx0 = 0, dz0 = 0, d_max = 0, x0 = 0, z0 = 0, water_level = 0;
	PackedFloat32Array h, road, bed, river, slope, hw, forest;
	PackedByteArray kind, dir;

	int material(int64_t ci, int64_t cj, double x, double z, double hh, double rd, double rv, double sl, int unit, int k, double w, int along_z, double fl) const;

protected:
	static void _bind_methods();

public:
	void setup(const Dictionary &p);
	Array cells(int ci0, int cj0, int nw, int nh) const;
	// field: {tiles_h, tiles_r, tiles_m, border, x0, z0}; tables: {top, strata, earth, wet, kind, cls}.
	// Returns [mesh arrays, lowest y, highest y].
	static Array mesh_tiles(const Dictionary &field, const Dictionary &tables, const PackedInt32Array &tiles);
	static PackedFloat32Array node_heights(const Dictionary &field, int ni0, int nj0, int nw, int nh, double mul);
	static double vnoise(double x, double z, int64_t s);
};

} // namespace godot
