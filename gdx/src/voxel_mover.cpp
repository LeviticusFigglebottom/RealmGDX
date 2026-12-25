#include "voxel_mover.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

using namespace godot;

namespace {
const float EPS = 1e-3f;

struct Grid {
	const VoxelVolume *v;
	uint8_t solid_id[256];
	explicit Grid(const VoxelVolume *p) : v(p) {
		for (int k = 0; k < 256; k++) solid_id[k] = (k != 0 && v->palette[k].sway <= 0.0f) ? 1 : 0;
	}
	inline bool solid(int x, int y, int z) const {
		if (y < 0) return true;
		if (x < 0 || z < 0 || x >= v->size.x || y >= v->size.y || z >= v->size.z) return false;
		return solid_id[v->vox[v->idx(x, y, z)]] != 0;
	}
	// any solid voxel overlapping the box [lo, hi] (voxel units)
	bool hits(const Vector3 &lo, const Vector3 &hi) const {
		int x0 = (int)std::floor(lo.x + EPS), x1 = (int)std::floor(hi.x - EPS);
		int y0 = (int)std::floor(lo.y + EPS), y1 = (int)std::floor(hi.y - EPS);
		int z0 = (int)std::floor(lo.z + EPS), z1 = (int)std::floor(hi.z - EPS);
		for (int y = y0; y <= y1; y++)
			for (int z = z0; z <= z1; z++)
				for (int x = x0; x <= x1; x++)
					if (solid(x, y, z)) return true;
		return false;
	}
	// The box moved from p to q along axis `ax` (|q - p| < 1 voxel) and was free at p: only the voxel layers its
	// leading face entered can block it.
	bool hits_slab(const Vector3 &p, const Vector3 &q, const Vector3 &e, int ax) const {
		Vector3 lo = q - e, hi = q + e;
		if (q[ax] > p[ax]) {
			float old_hi = p[ax] + e[ax];
			int l0 = (int)std::floor(old_hi - EPS) + 1, l1 = (int)std::floor(hi[ax] - EPS);
			if (l1 < l0) return false;
			lo[ax] = (float)l0;
			hi[ax] = (float)l1 + 1.0f;
		} else {
			float old_lo = p[ax] - e[ax];
			int l1 = (int)std::floor(old_lo + EPS) - 1, l0 = (int)std::floor(lo[ax] + EPS);
			if (l1 < l0) return false;
			lo[ax] = (float)l0;
			hi[ax] = (float)l1 + 1.0f;
		}
		return hits(lo, hi);
	}
};
} // namespace

void VoxelMover::configure(float p_radius, float p_height, float p_step, float p_scale) {
	radius = MAX(p_radius, 0.001f);
	height = MAX(p_height, 0.001f);
	step = MAX(p_step, 0.0f);
	scale = MAX(p_scale, 1e-6f);
}

bool VoxelMover::overlaps(const Ref<VoxelVolume> &vol, const Vector3 &position) const {
	ERR_FAIL_COND_V(vol.is_null() || vol->vox.empty(), false);
	Grid g(vol.ptr());
	Vector3 e(radius / scale, height * 0.5f / scale, radius / scale);
	Vector3 p = position / scale;
	return g.hits(p - e, p + e);
}

Dictionary VoxelMover::move_batch(const Ref<VoxelVolume> &vol, const PackedVector3Array &positions, const PackedVector3Array &velocities, float dt) const {
	Dictionary out;
	ERR_FAIL_COND_V(vol.is_null() || vol->vox.empty(), out);
	ERR_FAIL_COND_V(positions.size() != velocities.size(), out);
	Grid g(vol.ptr());
	const Vector3 e(radius / scale, height * 0.5f / scale, radius / scale);
	const float stepv = step / scale;
	int64_t n = positions.size();
	PackedVector3Array np, nv;
	PackedByteArray fl;
	np.resize(n);
	nv.resize(n);
	fl.resize(n);
	const Vector3 *ip = positions.ptr(), *iv = velocities.ptr();
	Vector3 *op = np.ptrw(), *ov = nv.ptrw();
	uint8_t *of = fl.ptrw();
	for (int64_t a = 0; a < n; a++) {
		Vector3 p = ip[a] / scale, v = iv[a];
		bool floor = false;
		bool ghost = false;
		if (g.hits(p - e, p + e)) {  // started inside: lift to the first free spot, else move without collision
			bool freed = false;
			for (float up = 1.0f; up <= 2.0f * e.y + 1.0f; up += 1.0f) {
				Vector3 q(p.x, std::floor(p.y - e.y + up) + e.y + EPS, p.z);
				if (!g.hits(q - e, q + e)) { p = q; freed = true; break; }
			}
			ghost = !freed;
		}
		Vector3 d = v * (dt / scale);
		float mx = MAX(std::fabs(d.x), MAX(std::fabs(d.y), std::fabs(d.z)));
		int sub = MAX(1, (int)std::ceil(mx / 0.45f));
		Vector3 ds = d / (float)sub;
		for (int s = 0; s < sub; s++) {
			for (int ax = 0; ax < 3; ax += 2) {  // X then Z
				float dd = ds[ax];
				if (dd == 0.0f) continue;
				Vector3 q = p;
				q[ax] += dd;
				if (ghost || !g.hits_slab(p, q, e, ax)) { p = q; continue; }
				// step up onto a ledge of at most `step`
				bool stepped = false;
				if (stepv > 0.0f) {
					float base = std::floor(p.y - e.y + EPS);
					for (float up = 1.0f; up <= std::ceil(stepv); up += 1.0f) {
						float ny = base + up + e.y + EPS;
						if (ny - p.y > stepv + 1.0f) break;
						Vector3 lift(p.x, ny, p.z), q2(q.x, ny, q.z);
						if (!g.hits(lift - e, lift + e) && !g.hits(q2 - e, q2 + e)) { p = q2; stepped = true; break; }
					}
				}
				if (stepped) continue;
				// slide up to the face
				if (dd > 0.0f) {
					float lim = std::floor(p[ax] + e[ax] + dd) - e[ax] - EPS;
					if (lim > p[ax]) p[ax] = lim;
				} else {
					float lim = std::floor(p[ax] - e[ax] + dd) + 1.0f + e[ax] + EPS;
					if (lim < p[ax]) p[ax] = lim;
				}
				v[ax] = 0.0f;
			}
			float dy = ds.y;
			if (dy != 0.0f) {
				Vector3 q = p;
				q.y += dy;
				if (ghost || !g.hits_slab(p, q, e, 1)) p = q;
				else {
					if (dy < 0.0f) {
						float lim = std::floor(p.y - e.y + dy) + 1.0f + e.y + EPS;
						if (lim < p.y) p.y = lim;
						floor = true;
					} else {
						float lim = std::floor(p.y + e.y + dy) - e.y - EPS;
						if (lim > p.y) p.y = lim;
					}
					v.y = 0.0f;
					ds.y = 0.0f;
				}
			}
		}
		if (!floor && !ghost) {  // resting contact: a probe just below the feet
			Vector3 q = p;
			q.y -= 2.0f * EPS + 0.01f;
			if (g.hits_slab(p, q, e, 1)) { floor = true; if (v.y < 0.0f) v.y = 0.0f; }
		}
		op[a] = p * scale;
		ov[a] = v;
		of[a] = floor ? 1 : 0;
	}
	out["positions"] = np;
	out["velocities"] = nv;
	out["on_floor"] = fl;
	return out;
}

void VoxelMover::_bind_methods() {
	ClassDB::bind_method(D_METHOD("configure", "radius", "height", "step", "scale"), &VoxelMover::configure);
	ClassDB::bind_method(D_METHOD("move_batch", "volume", "positions", "velocities", "dt"), &VoxelMover::move_batch);
	ClassDB::bind_method(D_METHOD("overlaps", "volume", "position"), &VoxelMover::overlaps);
}
