#pragma once
// VoxelNav: M3 voxel navigation for Godot (docs/NAV.md). Thin wrapper over nav::Graph (nav_core.*).
// Coordinates are voxels (1 voxel = 1/16 m); a point's y is the feet (the floor top). One VoxelNav per body size;
// any number of agents query it, from any thread (no singleton, no per-agent state inside).
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <mutex>
#include <vector>
#include "nav_core.h"
#include "../voxel_volume.h"
#include "../voxel_world.h"

namespace godot {

class VoxelNav : public RefCounted {
	GDCLASS(VoxelNav, RefCounted)
protected:
	static void _bind_methods();

private:
	mutable std::mutex mat_mtx;
	std::vector<uint8_t> non_walkable; // indexed by material/palette id (up to 65536): 1 = non-walkable surface (VOX_NOSTAND)
	nav::SolidFn make_volume_reader(const VoxelVolume *v, const Vector3i &off) const;
	nav::SolidFn make_world_reader(vw::World *w) const;

public:
	static constexpr int OPEN = nav::OPEN;
	static constexpr int CLOSED = nav::CLOSED;
	static constexpr int LOCKED = nav::LOCKED;

	nav::Graph g;

	// region and body: body keys radius, height, step, max_drop, slope, look, margin (SCALE.md + RigActor defaults)
	void setup(const Vector3i &from, const Vector3i &to, const Dictionary &body);
	// mark palette/material ids that remain solid obstacles but cannot generate stands on top (e.g. straw pallets/beds)
	void set_non_walkable_materials(const PackedInt32Array &ids);
	// voxels: copy solidity (palette sway > 0 or id 0 = not solid; VoxelWorld: its collision table) of the box.
	// offset: nav coordinate = volume coordinate + offset.
	void load_volume(const Ref<VoxelVolume> &vol, const Vector3i &from, const Vector3i &to, const Vector3i &offset);
	void load_world(const Ref<VoxelWorld> &world, const Vector3i &from, const Vector3i &to);
	void build(int threads);
	void update_volume(const Ref<VoxelVolume> &vol, const Vector3i &from, const Vector3i &to, const Vector3i &offset, int threads);
	void update_world(const Ref<VoxelWorld> &world, const Vector3i &from, const Vector3i &to, int threads);
	void set_solid(const Vector3i &p, bool solid) { g.set_solid(p.x, p.y, p.z, solid); }
	void set_nostand(const Vector3i &p, bool nostand) { g.set_nostand(p.x, p.y, p.z, nostand); }
	void add_no_stand_box(const Vector3i &from, const Vector3i &to, int threads) { g.add_no_stand_box({ from.x, from.y, from.z, to.x, to.y, to.z }, threads); }
	void rebuild_box(const Vector3i &from, const Vector3i &to, int threads) { g.rebuild_box({ from.x, from.y, from.z, to.x, to.y, to.z }, threads); }
	// links
	void add_door(int id, const Vector3i &from, const Vector3i &to, int state, int key) { g.add_door(id, { from.x, from.y, from.z, to.x, to.y, to.z }, (uint8_t)state, key); }
	bool set_door_state(int id, int state) { return (state >= 0 && state <= nav::LOCKED) ? g.set_door_state(id, (uint8_t)state) : false; }
	int get_door_state(int id) const { return g.door_state(id); }
	void remove_door(int id) { g.remove_door(id); }
	int remove_doors_in_box(const Vector3i &from, const Vector3i &to, int threads) { return g.remove_doors_in_box({ from.x, from.y, from.z, to.x, to.y, to.z }, threads); }
	void add_stair(int id, const Vector3i &from, const Vector3i &to) { g.add_stair(id, { from.x, from.y, from.z, to.x, to.y, to.z }); }
	void remove_stair(int id) { g.remove_stair(id); }
	void add_ladder(int id, const Vector3i &bottom, const Vector3i &top) { g.add_ladder(id, bottom.x, bottom.y, bottom.z, top.x, top.y, top.z); }
	void remove_ladder(int id) { g.remove_ladder(id); }
	Dictionary get_ladder(int id) const;
	// queries (thread-safe)
	Dictionary find_path(const Vector3 &from, const Vector3 &to, const Dictionary &agent) const;
	Array find_paths(const PackedVector3Array &from, const PackedVector3Array &to, const Dictionary &agent, int threads) const;
	bool is_stand(const Vector3i &p) const;
	Vector3i nearest_stand(const Vector3 &p, int snap_r) const;   // (-2147483648, ...) if none
	PackedVector3Array flood(const Vector3 &from, const Dictionary &agent) const;
	bool capsule_clear(const Vector3 &feet) const;                // the body at a continuous point (feet y)
	Dictionary get_stats() const;
	int64_t get_graph_hash() const { return (int64_t)g.hash(); }
	void set_fault(int f) { g.fault.store(f, std::memory_order_relaxed); }

	static nav::Caps caps_of(const Dictionary &agent);
	Dictionary result_dict(const nav::PathResult &r) const;
};

}  // namespace godot
