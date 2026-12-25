#pragma once
// VoxelWorld: the sparse, streamed voxel world (M1 Track V). Thin Godot wrapper over vw::World (src/world/vw_core.*).
// VoxelVolume stays untouched as the parity oracle; this class imports its bytes and palette for parity tests.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/array_mesh.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include "voxel_volume.h"
#include "world/vw_core.h"
#include <memory>

namespace godot {

class VoxelWorld : public RefCounted {
	GDCLASS(VoxelWorld, RefCounted)
protected:
	static void _bind_methods();

public:
	std::unique_ptr<vw::World> w;
	VoxelWorld();

	// materials
	void set_material(int id, const Color &color, float sway, bool glow, float surface);
	PackedInt32Array register_volume_palette(const Ref<VoxelVolume> &vol, bool dedupe);
	int get_material_count() const { return w->next_mat; }
	// parity path
	void set_mesh_params(float scale, const Vector3 &offset);
	void import_volume(const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &id_map);
	void bake_all_sky(int threads = 0);  // 0 = min(hardware threads, 8)
	Array build_all_meshes(int threads);
	Ref<ArrayMesh> build_section_mesh(const Vector3i &section) const;
	PackedVector3Array build_section_collision(const Vector3i &section) const;
	Ref<ArrayMesh> build_mesh_like_volume(const Vector2i &from, const Vector2i &to) const;
	Dictionary compare_with_volume(const Ref<VoxelVolume> &vol, int chunk, float scale, const Vector3 &offset) const;
	void set_legacy_collision_winding(bool on) { w->legacy_winding = on; }
	// voxels
	int get_voxel(int x, int y, int z) const { return w->get_voxel(x, y, z); }
	void set_voxel(int x, int y, int z, int id) { w->set_voxel(x, y, z, (uint16_t)CLAMP(id, 0, 65535)); }
	int process_sky(int budget_usec) { return w->process_sky(budget_usec); }
	int sky_pending() const { return (int)w->sky_queue.size(); }
	PackedByteArray save_deltas() const;
	bool load_deltas(const PackedByteArray &data);
	// streaming
	void configure_streaming(int height_voxels, int mesh_radius, int collision_radius, int threads);
	void set_terrain_structures(float rate, int wall_mat, int glow_mat);
	void set_terrain_heightfield(int seed, float base, float amp, float period, const PackedInt32Array &mats);
	void set_focus(const Vector3 &voxel_pos) { w->set_focus((int)Math::floor(voxel_pos.x), (int)Math::floor(voxel_pos.y), (int)Math::floor(voxel_pos.z)); }
	void set_actor(int id, const Vector3 &voxel_pos) { w->set_actor(id, (int)Math::floor(voxel_pos.x), (int)Math::floor(voxel_pos.y), (int)Math::floor(voxel_pos.z)); }
	void remove_actor(int id) { w->remove_actor(id); }
	// M2 (switch-over API, docs in gdx/docs/VOXELWORLD_API.md)
	void set_focus_points(const PackedVector3Array &voxel_positions);
	int get_focus_count() const { return (int)w->focus_count(); }
	Dictionary extract_volume(const Vector3i &origin, const Vector3i &size) const;
	int write_back_volume(const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &ids);
	int get_column_top(int x, int z) const;
	void update() { w->update(); }
	Array poll(int budget_usec, int max_items);
	int jobs_inflight() const { return w->jobs_inflight(); }
	int outputs_pending() const { return (int)w->outputs_pending(); }
	Dictionary get_stats() const;
	PackedFloat32Array take_mesh_times();

	static Ref<ArrayMesh> make_mesh(const vw::SectionMesh &m);
};

}  // namespace godot
