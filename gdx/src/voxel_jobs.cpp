#include "voxel_jobs.h"
#include "thread_start.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/concave_polygon_shape3d.hpp>

using namespace godot;

static inline uint64_t now_us() { return Time::get_singleton()->get_ticks_usec(); }

VoxelCollisionJob::~VoxelCollisionJob() {
	for (auto &t : workers)
		if (t.joinable()) t.join();
}

bool VoxelCollisionJob::start(const Ref<VoxelVolume> &vol, const Vector2i &p_from, const Vector2i &p_to, int p_chunk, float p_scale, const Vector3 &p_offset, bool reverse_winding, bool p_make_shapes, int threads) {
	ERR_FAIL_COND_V_MSG(running, false, "VoxelCollisionJob: already running; wait() or take_results() first.");
	ERR_FAIL_COND_V(vol.is_null() || vol->vox.empty(), false);
	ERR_FAIL_COND_V(p_chunk < 1, false);
	for (auto &t : workers)
		if (t.joinable()) t.join();
	workers.clear();
	uint64_t t0 = now_us();
	t_start = t0;
	from = Vector2i(MAX(p_from.x, 0), MAX(p_from.y, 0));
	to = Vector2i(MIN(p_to.x, vol->size.x), MIN(p_to.y, vol->size.z));
	ERR_FAIL_COND_V(to.x <= from.x || to.y <= from.y, false);
	chunk = p_chunk;
	scale = p_scale;
	offset = p_offset;
	reverse = reverse_winding;
	make_shapes = p_make_shapes;
	nx = (to.x - from.x + chunk - 1) / chunk;
	nz = (to.y - from.y + chunk - 1) / chunk;
	origins.clear();
	for (int j = 0; j < nz; j++)
		for (int i = 0; i < nx; i++) origins.push_back(Vector2i(from.x + i * chunk, from.y + j * chunk));
	faces.assign(origins.size(), {});
	shapes.assign(origins.size(), Variant());
	vol->make_solid_grid(from.x, to.x, from.y, to.y, grid);
	snapshot_us = now_us() - t0;
	next = 0;
	done = 0;
	work_us = 0;
	running = true;
	int nt = MAX(1, MIN(threads, (int)origins.size()));
	if (realm::start_workers(workers, nt, [this]() { _work(); }) == 0) _work();      // no thread to be had: here and now
	return true;
}

void VoxelCollisionJob::_work() {
	for (;;) {
		int i = next.fetch_add(1);
		if (i >= (int)origins.size()) break;
		uint64_t t0 = now_us();
		Vector2i o = origins[i];
		std::vector<Vector3> &f = faces[i];
		VoxelVolume::collision_from_grid(grid, o.x, MIN(o.x + chunk, to.x), o.y, MIN(o.y + chunk, to.y), scale, offset, f);
		if (reverse)
			for (size_t k = 0; k + 2 < f.size(); k += 3) std::swap(f[k + 1], f[k + 2]);
		if (make_shapes && !f.empty()) {
			Ref<ConcavePolygonShape3D> sh;
			sh.instantiate();
			sh->set_faces(VoxelVolume::faces_to_packed(f));
			shapes[i] = sh;
		}
		work_us.fetch_add(now_us() - t0);
		done.fetch_add(1);
	}
}

bool VoxelCollisionJob::is_done() const { return !running || done.load() >= (int)origins.size(); }

float VoxelCollisionJob::get_progress() const { return origins.empty() ? 1.0f : (float)done.load() / (float)origins.size(); }

void VoxelCollisionJob::wait() {
	for (auto &t : workers)
		if (t.joinable()) t.join();
	workers.clear();
	if (running) {
		wall_us = now_us() - t_start;
		running = false;
	}
}

Array VoxelCollisionJob::take_results() {
	wait();
	Array out;
	for (size_t i = 0; i < origins.size(); i++) {
		if (faces[i].empty()) continue;
		Dictionary d;
		d["origin"] = origins[i];
		d["faces"] = VoxelVolume::faces_to_packed(faces[i]);
		if (make_shapes) d["shape"] = shapes[i];
		out.push_back(d);
	}
	faces.clear();
	shapes.clear();
	origins.clear();
	grid.s.clear();
	grid.s.shrink_to_fit();
	return out;
}

Dictionary VoxelCollisionJob::get_timing() const {
	Dictionary d;
	d["snapshot_usec"] = (int64_t)snapshot_us;
	d["work_usec"] = (int64_t)work_us.load();
	d["wall_usec"] = (int64_t)wall_us;
	d["chunks"] = (int64_t)(nx * nz);
	return d;
}

void VoxelCollisionJob::_bind_methods() {
	ClassDB::bind_method(D_METHOD("start", "volume", "from", "to", "chunk", "scale", "offset", "reverse_winding", "make_shapes", "threads"), &VoxelCollisionJob::start, DEFVAL(false), DEFVAL(false), DEFVAL(4));
	ClassDB::bind_method(D_METHOD("is_done"), &VoxelCollisionJob::is_done);
	ClassDB::bind_method(D_METHOD("get_progress"), &VoxelCollisionJob::get_progress);
	ClassDB::bind_method(D_METHOD("wait"), &VoxelCollisionJob::wait);
	ClassDB::bind_method(D_METHOD("take_results"), &VoxelCollisionJob::take_results);
	ClassDB::bind_method(D_METHOD("get_timing"), &VoxelCollisionJob::get_timing);
}
