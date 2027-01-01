#pragma once
// RegionDesignKernel: RegionDesign's pure pieces (game/world/region/region_design.gd) in C++, bit for bit:
// the plan's lattices, the seeded detail, the river and its levels, roads, hamlet pads, the climb past the bounds,
// the biomes' landforms, lakes and pools.
// Every number is a double and every operation is + - * /, sqrt, floor or a comparison, in the order the GDScript
// writes them; nothing here may be reordered, fused (no FMA: see gdx/SConstruct) or replaced by a library call.
// Immutable after setup(), so any number of worker threads may read it.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace godot {

class RegionDesignKernel : public RefCounted {
	GDCLASS(RegionDesignKernel, RefCounted)

	int64_t seed = 1;
	double half = 1000, skirt = 64, depth = 2.25;
	PackedFloat32Array el, bel_h, foot, floor_;
	int en = 0;
	double ecell = 20, eorg = -1000;
	PackedByteArray bio, skind;
	int bn = 0, bk = 0;
	double bcell = 20, borg = -1000;
	PackedFloat64Array bparam, rx, rz, rw, rs, sax, saz, sbx, sbz, shw, sha, shb, pads, gaps;
	// Landforms (RegionDesign._lfk, _lf_has, _lakes).
	PackedFloat64Array lfk, lakes, falls_s;
	PackedByteArray lf_has;
	// The great water (GreatWater, great_water.gd: its numbers G_* and its stations T_*); empty in a country without one.
	PackedFloat32Array gw, gwt;
	double s_mid = 0, s_in = 0, s_out = 0, up_base = 0, dn_base = 0;
	PackedInt32Array rb_start, rb_items, sb_start, sb_items;
	double bk0 = 0;
	int bkn = 1;
	// The gaps' tables (RegionDesign._gtab: gnt entries of 4 a gap, gstep metres apart) and the foot lattice.
	PackedFloat64Array gtab;
	int gnt = 1, fn = 1;
	bool broken = true;               // RegionDesign.broken_sides
	double lean = 0.0;                // RegionDesign.pool_lean
	double gstep = 16, forg = 0, fcell = 40, foot_max = 300;

protected:
	static void _bind_methods();

public:
	// RegionDesign's O_* scratch, by name.
	struct Out {
		double edge, hw, s, water, forest, dry, rock, moss, rough, rise, pad, t, road, bed, kind, rhw, dir, oak, birch, pine, spruce;
		double lf, pa, ps, ta, ts, ba, bs, ma, ms, cover, ca;
	};

	void setup(const Dictionary &p);
	double fb(double x, double z, int octaves, int64_t s_off) const;
	double elev(double x, double z) const;
	double lattice(const float *E, int n, double org, double cell, double x, double z) const;
	double bel_height(double x, double z) const;
	double level(double s) const;
	int bucket(double v) const;
	void river(double x, double z, Out &o) const;
	void road(double x, double z, Out &o) const;
	void country(double x, double z, Out &o) const;
	double rise(double x, double z) const;
	double lf_shape(int q, double x, double z, double a, double sc) const;
	double basins(double x, double z, double h, Out &o) const;
	void pool_centre(double cx, double cz, double out[6]) const;
	double pool_ground(double x, double z, double rough) const;
	double level_f(double s) const;
	double gw_edge(double x, double z, double form[7]) const;
	double gw_shape(const double form[7], double h, double e, double n1, double n2, double riv) const;
	double height(double x, double z, Out &o) const;
	double node(double x, double z, Out &o) const;

	// For scripts: the design height at each (xs[k], zs[k]) outside Belorgard's square, and one node's numbers
	// (the height, then RegionDesign's O_* in order).
	PackedFloat64Array heights(const PackedFloat64Array &xs, const PackedFloat64Array &zs) const;
	PackedFloat64Array node_values(double x, double z) const;
	double height_at(double x, double z) const;
	double great_edge(double x, double z) const;
	double pool_lean() const { return lean; }
	PackedFloat64Array height_values(double x, double z) const;
};

} // namespace godot
