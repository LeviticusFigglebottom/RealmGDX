#pragma once
// RegionKernel: the hot loops of a region page (docs/slice/b1/PAGING.md), bit for bit what the GDScript does:
//   cells()      = RegionPageField._cells_gd + _page_material (a page's cells: Belorgard's rules, the water level
//                  read per cell, ground materials from the plan's biomes)
//   design_*()   = RegionPageField._build_design_grids over RegionDesign.node (RegionDesignKernel)
//   mesh_tiles() = VoxelTerrainMesher.build_tile (any page, Belorgard included), several tiles into one surface
// Plain data in, plain arrays out; no engine calls, so any worker thread may run them.
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

#include "region_design_kernel.h"

#include <vector>

namespace godot {

class RegionKernel : public RefCounted {
	GDCLASS(RegionKernel, RefCounted)

	int dg = 0;
	bool ragged = true;               // sand and verge end in tongues (ground 4); an older journey keeps its ruled lines
	int64_t seed = 1, gi = 0, gj = 0; // gi, gj: the region cell of this page's cell 0 (broad shade fields run on it)
	double dx0 = 0, dz0 = 0, d_max = 0, x0 = 0, z0 = 0;
	PackedFloat64Array terrace; // RegionPageField.terrace: [near, far, wander, ramp, half, then x, z, r of each calm circle], or empty
	PackedFloat32Array h, road, bed, river, slope, hw, forest, water, dry, rock, moss;
	PackedByteArray kind, dir;

	// A design job (design_begin .. design_end): the grids while their rows are being filled.
	Ref<RegionDesignKernel> job_design;
	int job_dg = 0, job_i0 = 0, job_i1 = 0, job_j0 = 0, job_j1 = 0;
	double job_x0 = 0, job_z0 = 0, job_step = 1.0;
	std::vector<float> job_f[11];
	std::vector<uint8_t> job_kind, job_dir;

	int material(int64_t ci, int64_t cj, double x, double z, double hh, double rd, double rv, double sl, int unit, int k, double w, double wl, double fl, double dr, double rk, double ms, double cv) const;

protected:
	static void _bind_methods();

public:
	void setup(const Dictionary &p);
	Array cells(int ci0, int cj0, int nw, int nh) const;
	// cells() over ground with level pads (RegionPageField.world_pads: 8 doubles a pad). The scripts ask for this
	// method by name: a library without it leaves padded rectangles to the GDScript.
	Array cells_padded(int ci0, int cj0, int nw, int nh, const PackedFloat64Array &pads) const;
	// field: {tiles_h, tiles_r, tiles_m, border, x0, z0}; tables: {top, strata, earth, wet, kind, cls}.
	// Returns [mesh arrays, lowest y, highest y].
	static Array mesh_tiles(const Dictionary &field, const Dictionary &tables, const PackedInt32Array &tiles);
	static PackedFloat32Array node_heights(const Dictionary &field, int ni0, int nj0, int nw, int nh, double mul);
	static PackedFloat32Array bend_nodes(const Dictionary &field);
	static PackedByteArray bent_cells(const Dictionary &field);
	static double vnoise(double x, double z, int64_t s);
	// VoxelTerrainField._find_bumps for a page (RegionPageField): single cells standing above or sunk below all four
	// neighbours in the tiles `ids`, never within `apron` cells of the page's border; flat [ci, cj, new height, ...]
	// in the GDScript's order (tile by tile as listed, row by row).
	static PackedInt32Array find_bumps(const Array &tiles_h, const PackedInt32Array &ids, int apron);
	// The version of this kernel's contract with the scripts (RegionPageField.KERNEL_ABI). Raise both together.
	static int abi() { return 15; }   // 15: a small tor is a knoll, no spike; 14: a journey begun before ground 4 keeps its cells (`ragged`, `broken`), a cliff's edge is no hanging sheet; 13: the shore's sand and the road's verge fray; 12: the open ground's cover follows the land; 11: bare rock bends too, in planes (cell flag 3); 10: natural ground bends (bend_nodes); 9: rock steps up to a metre; 8: small steps in rock too; 7: small steps in the colour of their top (and the shore, water lane); 6: banks that lie back, a waterline that wanders; 5: jointed tors; 4: mesa caps in ledges, landforms eased on the shoulders (3: landforms, lakes and pools)

	// The design grids of a page (or any lattice of `step` metres), filled on any number of threads:
	//   design_begin(...)       sizes the grids; nodes i0..i1 x j0..j1 will be filled, node (i, j) at
	//                           (dx0 + i * step, dz0 + j * step);
	//   design_rows(ja, jb)     fills rows ja..jb-1; calls on disjoint rows may run at once;
	//   design_end()            slopes, then [h, road, bed, river, slope, hw, forest, water, dry, rock, moss, kind,
	//                           dir], which this kernel also keeps for cells().
	void design_begin(const Ref<RegionDesignKernel> &design, int p_dg, double p_dx0, double p_dz0, int i0, int i1, int j0, int j1, double step);
	void design_rows(int ja, int jb);
	Array design_end();
};

} // namespace godot
