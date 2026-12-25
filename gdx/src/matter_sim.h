#pragma once
// MatterSim: cellular material simulation (heat, phases, fire, corrosion, soaking, charge) over a voxel grid.
// 1:1 port of the reference module class (claude_voxel/matter_sim). See docs/SPEC.md "MatterSim".
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include "voxel_volume.h"
#include <cstdint>
#include <vector>

namespace godot {

class MatterSim : public RefCounted {
	GDCLASS(MatterSim, RefCounted)
protected:
	static void _bind_methods();

public:
	enum Phase { PHASE_SOLID = 0, PHASE_POWDER = 1, PHASE_LIQUID = 2, PHASE_GAS = 3 };
	enum Field { FIELD_TEMPERATURE = 0, FIELD_CHARGE = 1, FIELD_SOAK = 2, FIELD_INTEGRITY = 3, FIELD_ACTIVITY = 4 };

	struct Mat {
		String name;
		uint8_t phase = 0;
		float density = 1000.0f, viscosity = 0.0f, slide = 0.5f, heat_capacity = 1.0f, conductivity = 0.1f;
		float spawn_temp, emit_temp;
		float melt; int melt_into = -1;
		float freeze; int freeze_into = -1;
		float boil; int boil_into = -1;
		float condense; int condense_into = -1;
		float ignite, fuel = 0.0f, burn_temp = 0.0f; int burn_into = 0, flame = -1, smoke = -1;
		float smoke_rate = 0.3f, oxidizer = 0.0f, electric = 0.0f, power = 0.0f;
		float corrosive = 0.0f, resist = 0.5f; int corrode_into = 0, spent_into = -1, fumes = -1;
		float porosity = 0.0f, hardness = 1.0f, brittle = 0.0f; int shatter_into = -1;
		float sanctity = 0.0f, lifetime = 0.0f; int decay_into = 0;
		float glow_temp;
		PackedInt32Array shades;
		Color color = Color(1, 1, 1, 1);
		float emission = 0.0f;
		int style = 0;
		Mat();
	};
	struct BrickLight { float px, py, pz, r, g, b, a, w; };
	struct Discharge { Vector3i pos; float power; float time; uint8_t blame = 0; };

	// grid
	Vector3i size;
	int bx = 0, by = 0, bz = 0;
	uint32_t count = 0;
	float ambient = 15.0f;
	float voxel_size = 1.0f / 16.0f;
	Mat mats[256];
	int mat_count = 0;
	std::vector<Dictionary> defs;
	PackedInt32Array hot_shades;

	std::vector<uint8_t> cells, shade, soak, soaked_with, integ, flags, cause, charge, fall, stamp;
	std::vector<float> temp;
	// Blame (SIM_CONTRACT §10.3): per-cell actor slot, parallel to the process-code `cause` byte. Not part of the
	// reference port; it never feeds back into the simulation, so the parity dumps are unaffected. 0 = environment,
	// 255 = untraceable, 1..254 = live BlameTable slots (the table itself lives in GDScript/the Bubble).
	std::vector<uint8_t> blame;
	uint8_t op_blame = 0;
	// Focus set (MULTIPLAYER_READY rule 5): when non-empty, a brick steps if it is near ANY of these points
	// (each with focus_radius); set_focus() clears it, so the single-focus path is the reference's exactly.
	std::vector<Vector3> focus_points;
	std::vector<uint16_t> life;
	std::vector<uint32_t> sources;
	std::vector<std::vector<uint32_t>> pass_sources;  // per-brick power sources of a parallel pass (serial order)

	std::vector<BrickLight> lights;
	std::vector<uint8_t> awake, busy, brick_aux;
	VoxelVolume *target = nullptr;
	Ref<VoxelVolume> target_ref;
	int chunk = 0;
	Vector2i chunks;
	std::vector<uint8_t> dirty, fluid;
	size_t dirty_cursor = 0;  // take_dirty_chunks_budget: rotating scan (no chunk starves)
	Vector3 focus;
	float focus_radius = 400.0f;
	uint32_t tick = 0;
	float acc = 0.0f;
	float step_rate = 60.0f;
	std::vector<uint32_t> energized;
	PackedVector3Array arcs;
	std::vector<Discharge> discharges;
	bool pending = false;
	int pending_result = 0;
	int stat_stepped = 0, stat_awake = 0, stat_energized = 0;
	float stat_ms = 0.0f;

	inline bool inside(int x, int y, int z) const { return x >= 0 && y >= 0 && z >= 0 && x < size.x && y < size.y && z < size.z; }
	inline uint32_t idx(int x, int y, int z) const { return (uint32_t)((y * size.z + z) * size.x + x); }
	inline const Mat &mat_at(uint32_t i) const { return mats[cells[i]]; }

	void _wait();
	int _resolve(const Dictionary &d, const char *key);
	void _wake(int x, int y, int z, uint8_t v);
	void _mark_dirty(int x, int z);
	void _mark_fluid(int x, int z);
	void _set_target_voxel(int x, int y, int z, int id);
	void _refresh_shade(uint32_t i, int x, int y, int z);
	void _set_cell(uint32_t i, int m, uint8_t c, bool keep);
	void _swap(uint32_t a, uint32_t b, const int *pa, const int *pb);
	float _conductance(uint32_t i) const;
	bool _move(int x, int y, int z, uint32_t i, uint32_t *rng);
	void _update_cell(int x, int y, int z, uint32_t *rng, uint8_t *active);
	void _update_brick(int x, int y, int z, uint32_t seed);
	void _solve_charge(float dt);
	void _tick();
	void _decode(uint32_t i, int &x, int &y, int &z) const;

	void create(const Vector3i &p_size, float p_voxel_size);
	Vector3i get_size() const { return size; }
	void set_ambient(float c);
	float get_ambient() const { return ambient; }
	int define_material(const Dictionary &d);
	void link_materials();
	int get_material_id(const String &name) const;
	String get_material_name(int id) const;
	int get_material_count() const { return mat_count; }
	Dictionary get_material(int id) const;
	void set_hot_shades(const PackedInt32Array &ids);
	void import_volume(const Ref<VoxelVolume> &vol, const PackedInt32Array &p2m);
	void set_target(const Ref<VoxelVolume> &vol, int p_chunk);
	void paint(const Vector3 &c, float r, int m, bool replace_solids = false, bool fixed = false);
	void paint_box(const Vector3i &from, const Vector3i &to, int m, bool fixed = true);
	void set_cell(const Vector3i &c, int m, bool fixed = true);
	int get_cell(const Vector3i &c);
	void add_heat(const Vector3 &c, float r, float deg);
	void set_temperature(const Vector3i &c, float t);
	void discharge(const Vector3 &c, float power, float seconds);
	float get_temperature(const Vector3i &c);
	int get_charge(const Vector3i &c);
	Dictionary sample(const Vector3 &c, float r);
	Dictionary probe(const Vector3i &c);
	void set_focus(const Vector3 &c, float r);
	void set_step_rate(float hz);
	int step(float delta);
	void step_once();
	Dictionary get_stats();
	Array get_busy_bricks();
	void start_step(float delta);
	int finish_step();
	PackedInt32Array take_dirty_chunks();
	// Per-tick remesh budget (M1 V10): at most max_chunks dirty chunks, half nearest to `near` (cells), the rest in
	// a rotating scan order; everything else stays dirty for a later tick. Does not touch the simulation.
	PackedInt32Array take_dirty_chunks_budget(int max_chunks, const Vector3 &near);
	int get_dirty_chunk_count();
	PackedInt32Array take_fluid_chunks();
	Vector2i get_chunk_grid() const { return chunks; }
	Ref<ArrayMesh> build_liquid_mesh(int c, float scale, const Vector3 &off);
	Ref<ArrayMesh> build_gas_mesh(int c, float scale, const Vector3 &off);
	Ref<ArrayMesh> build_field_mesh(int c, int field, float scale, const Vector3 &off);
	PackedVector3Array get_arcs();
	Array get_lights(int max);
	// --- blame + focus set (contract extensions, not in the reference)
	void set_op_blame(int slot);
	int get_op_blame() const { return op_blame; }
	int get_blame(const Vector3i &c);
	PackedInt32Array blame_histogram(const Vector3i &from, const Vector3i &to);
	PackedInt32Array count_box_phases(const Vector3i &from, const Vector3i &to, int stride = 1);
	int remap_blame(int from_slot, int to_slot);
	void set_focus_points(const PackedVector3Array &points, float r);
	PackedVector3Array get_focus_points() const;
	uint8_t _hot_blame(int x, int y, int z) const;
};

} // namespace godot

VARIANT_ENUM_CAST(MatterSim::Phase);
VARIANT_ENUM_CAST(MatterSim::Field);
