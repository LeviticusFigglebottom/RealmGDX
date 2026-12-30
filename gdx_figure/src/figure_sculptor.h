#pragma once
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <cstdint>
#include <cmath>
#include <vector>

namespace godot {

// Sculpts a person from a list of operations (game/rig/figure/figure_ops.gd writes the list) into fine voxel grids,
// one per bone, and meshes them with merged faces. Data in, arrays out: no nodes, no rendering calls, no shared
// state, so any worker thread may run one. The same list at another resolution gives the same silhouette, which is
// how the distant mesh is made.
class FigureSculptor : public RefCounted {
	GDCLASS(FigureSculptor, RefCounted)

	struct Mat {
		std::vector<Color> ramp; // lit -> dark, linear
		float surface = 0.0f;
		bool glow = false;
	};
	struct Grid {
		bool used = false;
		int ox = 0, oy = 0, oz = 0; // first cell, in figure cells
		int sx = 0, sy = 0, sz = 0;
		std::vector<float> d;
		std::vector<uint8_t> mat; // 0 = air, else material + 1
		std::vector<int8_t> lvl;  // shade offset, sixteenths of a ramp step
		std::vector<int8_t> nr;   // three per cell: the way the plane this cell was cut by faces, x127; 0 = not known
		std::vector<int16_t> by;  // whose plane faces out of this cell, not worked out yet: operation + 1, minus for a cut (norm())
		inline void set_n(size_t i, const Vector3 &v) {
			if (!by.empty()) {
				by[i] = 0;
			}
			nr[i * 3] = (int8_t)std::lround(v.x * 127.0f);
			nr[i * 3 + 1] = (int8_t)std::lround(v.y * 127.0f);
			nr[i * 3 + 2] = (int8_t)std::lround(v.z * 127.0f);
		}
		inline Vector3 get_n(size_t i) const { return nr.empty() ? Vector3() : Vector3(nr[i * 3], nr[i * 3 + 1], nr[i * 3 + 2]) / 127.0f; }
		std::vector<uint8_t> rim; // cut edges: bit 2*axis = the plane under this cell along the axis, +1 = the one over it
		inline bool in(int x, int y, int z) const { return x >= 0 && y >= 0 && z >= 0 && x < sx && y < sy && z < sz; }
		inline size_t at(int x, int y, int z) const { return (size_t)x + (size_t)sx * ((size_t)z + (size_t)sz * (size_t)y); }
		inline uint8_t get(int x, int y, int z) const { return in(x, y, z) ? mat[at(x, y, z)] : 0; }
	};
	struct Region {
		int bone = 0, x0 = 0, y0 = 0, w = 0, h = 0; // figure cells; y0 = lowest row
		float u0 = 0, v0 = 0, cs = 0.25f;            // code lattice: left edge, top edge, cell size
		int cols = 0, rows = 0, depth = 1;
		std::vector<int> zs;
		std::vector<float> d; // the surface's own field, per cell of depth
		std::vector<uint8_t> mat;
		std::vector<int8_t> lvl;
		std::vector<Vector3> nr;
	};

	std::vector<Mat> mats;
	std::vector<Vector3> joints; // per bone, figure units from the root
	std::vector<float> scales; // per bone: mesh size against its cells
	std::vector<Grid> grids;
	std::vector<Region> regions;
	int res = 4;

	struct Op;
	struct Out;
	struct Space;
	int relax = 0;
	bool round_head = true;
	struct Sway {
		int bone = 0, with = 0, mat = -1, axis = 1;
		float from = 0, to = 1, most = 1, fade = 0;
		Vector3 lo, hi;
	};
	std::vector<Sway> sways;
	void hang(int bone, int mat, const Vector3 &p, Out &out) const;
	int skirt = -1, skirt_first = 0, skirt_third = -1; // the bone the skirts are carved on, and the first of its sixteen upper panels
	float skirt_waist = 0, skirt_ring = 0, skirt_z = 0, skirt_ring2 = 0;
	int read(const PackedFloat32Array &ops, std::vector<Op> &list) const;
	static const int BODY = 15; // RigParts.BONES: the rest are interchangeable faces and hands
	static const int HAND_R = 5, HAND_L = 8;
	float prim(const Op &o, const Vector3 &p, float &along, float &cap) const;
	void bounds(const Op &o, Vector3 &lo, Vector3 &hi) const;
	float pattern(const Op &o, const Vector3 &p, float along) const;
	void run(const Op &o, int number);
	void make_room(const std::vector<Op> &list);
	const std::vector<Op> *live = nullptr; // the list being run
	Vector3 facing(const Op &o, const Vector3 &p) const;
	Vector3 norm(Grid &g, size_t i) const;
	float slope(const Op &o) const;
	void stamp(const Op &o);
	void region(const Op &o);
	void plate(const Op &o);
	static Grid downsample(const Grid &g, int f);
	static Grid laid(const Grid &to, const Grid &from);
	void mesh(const Grid &g, int cell_res, const Vector3 &joint, int bone, const Space &all, const std::vector<const Grid *> &lay, Out &out, bool skinned) const;

protected:
	static void _bind_methods();

public:
	void set_materials(const PackedColorArray &colors, const PackedInt32Array &counts, const PackedInt32Array &surfaces);
	void set_joints(const PackedVector3Array &j);
	// Size of each bone's mesh against its cells, about its joint: a head sculpted large has finer cells than a coat.
	void set_scales(const PackedFloat32Array &s);
	// Runs the list at `cells_per_unit` cells per figure unit (1/16 m). Returns the number of solid cells.
	int sculpt(const PackedFloat32Array &ops, int cells_per_unit);
	// Mesh arrays (Mesh.ARRAY_MAX) for some bones, every cell `factor` fine cells wide. `folded` = pairs
	// [from, to]: those bones' cells are first laid over another bone's (the resting face onto the head).
	// 0: every cell is a cube. 1 or more: the painted cells stay, but the surface they lie on is drawn out onto the
	// surface they were cut from (a surface net over the distance field).
	void set_relax(int p_relax) { relax = p_relax; }
	// The head and all on it are round (true ellipsoids, melted joins, eased light); false: cut in planes like the rest.
	void set_round(bool on) { round_head = on; }
	// Corners shared with a second bone. Rows of 14: bone, second bone, material (-1 any), axis, from, to, most, box lo xyz,
	// box hi xyz, fade (metres from the box's sides over which it dies out). Metres in the bone's own space.
	void set_sways(const PackedFloat32Array &rows);
	// The cloth round the legs (FigureCloth): carved on `bone` in the hips' space, hung on the panels from `first`.
	void set_skirt(int bone, int first, float waist, float ring, float z) { skirt = bone, skirt_first = first, skirt_waist = waist, skirt_ring = ring, skirt_z = z; }
	// ... and what hangs below `height` on the eight from `first`.
	void set_skirt_fold(int first, float height) { skirt_third = first, skirt_ring2 = height; }
	// Runs more operations on the figure as it stands.
	void add(const PackedFloat32Array &ops);
	PackedFloat32Array front(int bone, const PackedVector2Array &points, const PackedInt32Array &own) const;
	Array bake(const PackedInt32Array &bones, int factor, const PackedInt32Array &folded, bool skinned) const;
	// The box of a bone's solid cells, figure units relative to the bone's joint.
	AABB bone_box(int bone) const;
	int cell_count(int bone) const;
	// What is at these points of a bone (same space as bone_box): 0 for air, else the surface kind of the cell + 1.
	PackedInt32Array surface_at(int bone, const PackedVector3Array &points) const;
	// A bone as seen from outside, for tests: a flat picture `cols` by `rows` wide, `step` units a texel, looking along
	// the eye's -z for `deep` units. Each texel is the index of the material met first + 1, plus 256 times the steps
	// (0.4 cells of the bone's own) it took to get there; 0 for air.
	PackedInt32Array look(int bone, const Transform3D &eye, float step, int cols, int rows, float deep) const;
	int64_t digest() const;
};

} // namespace godot
