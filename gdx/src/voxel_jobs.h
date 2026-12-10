#pragma once
// VoxelCollisionJob (M2 perf, not in the reference): VoxelVolume collision built off the main thread.
// start() takes a solidity snapshot of the requested columns (1 byte per voxel, one cell of margin; the only
// main-thread cost), then worker threads run the greedy pass per chunk. Each chunk's faces are byte-identical to
// VoxelVolume.build_collision(origin, origin + chunk, scale, offset) on the volume as it was at start(); edits made
// after start() are not seen (rebuild those chunks). Optional: reversed winding (outward faces, so
// ConcavePolygonShape3D.backface_collision is not needed) and ConcavePolygonShape3D creation on the workers.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/array.hpp>
#include "voxel_volume.h"
#include <atomic>
#include <thread>
#include <vector>

namespace godot {

class VoxelCollisionJob : public RefCounted {
	GDCLASS(VoxelCollisionJob, RefCounted)
protected:
	static void _bind_methods();

public:
	CollisionGrid grid;
	std::vector<Vector2i> origins;
	std::vector<std::vector<Vector3>> faces;
	std::vector<Variant> shapes;
	std::vector<std::thread> workers;
	std::atomic<int> next{ 0 }, done{ 0 };
	std::atomic<uint64_t> work_us{ 0 };
	int chunk = 64, nx = 0, nz = 0;
	Vector2i from, to;
	float scale = 1.0f;
	Vector3 offset;
	bool reverse = false, make_shapes = false, running = false;
	uint64_t t_start = 0, snapshot_us = 0, wall_us = 0;

	~VoxelCollisionJob();
	bool start(const Ref<VoxelVolume> &vol, const Vector2i &p_from, const Vector2i &p_to, int p_chunk, float p_scale, const Vector3 &p_offset, bool reverse_winding = false, bool p_make_shapes = false, int threads = 4);
	bool is_done() const;
	float get_progress() const;
	void wait();
	// [{origin: Vector2i, faces: PackedVector3Array, shape: ConcavePolygonShape3D (make_shapes only)}], chunks with
	// no faces are left out. Waits if the job is still running.
	Array take_results();
	Dictionary get_timing() const;
	void _work();
};

} // namespace godot
