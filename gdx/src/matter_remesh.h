#pragma once
// MatterRemesher (M2 perf, not in the reference): budgeted, multi-focus chunk selection and a parallel batch
// remesh for a MatterSim and its target VoxelVolume.
//  - take_chunks(sim, kind, max, focus_points): like MatterSim.take_dirty_chunks_budget, for voxel (kind 0) or
//    fluid/gas (kind 1) chunks, and for a SET of focus points (MULTIPLAYER_READY rule 5): half the budget goes to
//    the chunks nearest any point, the rest to a rotating scan so nothing starves.
//  - build(sim, voxel_chunks, fluid_chunks, scale, offset, flags): voxel mesh + collision faces (from the target
//    volume) and liquid + gas meshes (from the sim) for many chunks at once, on WorkerThreadPool, into native
//    buffers; only the ArrayMesh/packed-array commit runs on the calling thread. Each output is byte-identical to
//    VoxelVolume.build_mesh / build_collision and MatterSim.build_liquid_mesh / build_gas_mesh for that chunk.
// It reads MatterSim's public state and never writes it, so the simulation (and the 226-file gate) is untouched.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include "matter_sim.h"

namespace godot {

class MatterRemesher : public RefCounted {
	GDCLASS(MatterRemesher, RefCounted)
protected:
	static void _bind_methods();

public:
	enum Kind { KIND_VOXEL = 0, KIND_FLUID = 1 };
	enum Flags { BUILD_MESH = 1, BUILD_COLLISION = 2, BUILD_LIQUID = 4, BUILD_GAS = 8, BUILD_ALL = 15 };
	// Incremental voxel meshing: per chunk, a snapshot of its voxels (plus a 1-column margin) and the mesher output
	// per y layer. A rebuild diffs the snapshot layer by layer and re-meshes only layers c-1 .. c+6 around each
	// changed layer c (a voxel's quads read layers y-6 .. y+1: sway stacking below, faces and AO at +-1), then
	// concatenates the layers. The mesher emits in y-major order, so the result is byte-identical to a full
	// VoxelVolume.build_mesh. Invalidated when the target, its size, palette or sky change (checksummed per build).
	struct MeshCache {
		bool valid = false;
		int x0 = 0, x1 = 0, z0 = 0, z1 = 0, sx0 = 0, sx1 = 0, sz0 = 0, sz1 = 0, H = 0;
		float scale = 0.0f;
		Vector3 off;
		std::vector<uint8_t> snap;    // H layers of (sz1 - sz0) rows of (sx1 - sx0) bytes
		std::vector<SurfBuf> layers;  // H * 3 surfaces
	};
	std::vector<MeshCache> mcache;
	const VoxelVolume *cache_vol = nullptr;
	uint64_t cache_sig = 0;
	bool incremental = true;
	uint64_t stat_layers_meshed = 0, stat_layers_total = 0;
	void set_incremental(bool on) { incremental = on; }
	void invalidate_cache() { mcache.clear(); }

	size_t cursor[2] = { 0, 0 };
	int threads = -1;  // WorkerThreadPool tasks for one build (-1 = pool size)
	// Build the ArrayMeshes and packed arrays inside the worker tasks too (default). ArrayMesh creation and
	// add_surface_from_arrays are safe off the main thread (as in threaded resource loading); off = commit here.
	bool commit_on_workers = true;
	uint64_t last_work_us = 0, last_commit_us = 0, last_wall_us = 0;
	uint64_t last_kind_us[4] = { 0, 0, 0, 0 }, last_kind_max_us[4] = { 0, 0, 0, 0 };  // per item kind: sum, max

	PackedInt32Array take_chunks(const Ref<MatterSim> &sim, int kind, int max_chunks, const PackedVector3Array &focus_points);
	int pending(const Ref<MatterSim> &sim, int kind) const;
	Dictionary build(const Ref<MatterSim> &sim, const PackedInt32Array &voxel_chunks, const PackedInt32Array &fluid_chunks, float scale, const Vector3 &offset, int flags);
	void set_threads(int n) { threads = n; }
	void set_commit_on_workers(bool on) { commit_on_workers = on; }
	Dictionary get_last_timing() const;
};

} // namespace godot

VARIANT_ENUM_CAST(MatterRemesher::Kind);
VARIANT_ENUM_CAST(MatterRemesher::Flags);
