// MatterRemesher: see matter_remesh.h. The liquid and gas meshers are line-by-line copies of
// MatterSim::build_liquid_mesh / build_gas_mesh with native buffers; keep them in step with matter_sim.cpp
// (spikes/world/tools/perf_fire.gd verify=1 compares every chunk against the originals).
#include "matter_remesh.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/worker_thread_pool.hpp>
#include <algorithm>
#include <cstring>

using namespace godot;

namespace {
const float QUAD_UV[4][2] = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } };
const int LFACE[6][15] = {
	{ 1, 0, 0, 1, 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1 },
	{ -1, 0, 0, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0, 0, 0 },
	{ 0, 1, 0, 0, 1, 0, 0, 1, 1, 1, 1, 1, 1, 1, 0 },
	{ 0, -1, 0, 0, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1 },
	{ 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1 },
	{ 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0 },
};
inline uint32_t phash(int x, int y, int z) {
	uint32_t h = (uint32_t)z * 0x4f9ffb7u ^ (uint32_t)x * 0x466f45du ^ (uint32_t)y * 0x127409fu;
	h = (h >> 13 ^ h) * 0x5bd1e995u;
	return h >> 15 ^ h;
}
template <class P, class T>
P to_packed(const std::vector<T> &src) {
	P out;
	out.resize((int64_t)src.size());
	if (!src.empty()) memcpy((void *)out.ptrw(), src.data(), src.size() * sizeof(T));
	return out;
}
struct NBuf {
	std::vector<Vector3> v, n;
	std::vector<Color> col;
	std::vector<Vector2> uv, uv2;
	std::vector<int32_t> idx;
	void quad_indices(int b) {
		const int q[6] = { b, b + 2, b + 1, b, b + 3, b + 2 };
		idx.insert(idx.end(), q, q + 6);
	}
	void commit(Ref<ArrayMesh> &mesh, const char *name) const {
		if (v.empty()) return;
		Array a;
		a.resize(Mesh::ARRAY_MAX);
		a[Mesh::ARRAY_VERTEX] = to_packed<PackedVector3Array>(v);
		a[Mesh::ARRAY_NORMAL] = to_packed<PackedVector3Array>(n);
		a[Mesh::ARRAY_COLOR] = to_packed<PackedColorArray>(col);
		a[Mesh::ARRAY_TEX_UV] = to_packed<PackedVector2Array>(uv);
		a[Mesh::ARRAY_TEX_UV2] = to_packed<PackedVector2Array>(uv2);
		a[Mesh::ARRAY_INDEX] = to_packed<PackedInt32Array>(idx);
		mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, a);
		mesh->surface_set_name(mesh->get_surface_count() - 1, name);
	}
};

void chunk_box(const MatterSim *s, int c, int &x0, int &x1, int &z0, int &z1) {
	x0 = s->chunk * (c % s->chunks.x);
	z0 = s->chunk * (c / s->chunks.x);
	x1 = s->chunk + x0 < s->size.x ? s->chunk + x0 : s->size.x;
	z1 = s->chunk + z0 < s->size.z ? s->chunk + z0 : s->size.z;
}

void liquid_bufs(const MatterSim *s, int c, float scale, const Vector3 &off, NBuf &mb) {
	int x0, x1, z0, z1;
	chunk_box(s, c, x0, x1, z0, z1);
	const uint8_t *cells = s->cells.data();
	for (int y = 0; y < s->size.y; y++)
		for (int z = z0; z < z1; z++)
			for (int x = x0; x < x1; x++) {
				uint32_t i = s->idx(x, y, z);
				const MatterSim::Mat &m = s->mats[cells[i]];
				if (m.phase != MatterSim::PHASE_LIQUID) continue;
				float top = 0.82f;
				if (s->inside(x, y + 1, z) && s->mats[cells[s->idx(x, y + 1, z)]].phase == MatterSim::PHASE_LIQUID) top = 1.0f;
				float h = (s->temp[i] - s->ambient) / 1200.0f;
				float heat = 0.0f;
				if (0.0f <= h) heat = h <= 1.0f ? h : 1.0f;
				Vector2 uv(m.emission, heat);
				Vector2 uv2((float)m.style, (float)s->charge[i] / 255.0f);
				for (int f = 0; f < 6; f++) {
					const int *F = LFACE[f];
					int nx = x + F[0], ny = y + F[1], nz = z + F[2];
					if (!s->inside(nx, ny, nz)) continue;
					uint32_t n = s->idx(nx, ny, nz);
					uint8_t np = s->mats[cells[n]].phase;
					bool emit = np == MatterSim::PHASE_GAS || (np == MatterSim::PHASE_LIQUID && cells[n] != cells[i] && f == 2);
					if (!emit) continue;
					int b = (int)mb.v.size();
					for (int k = 0; k < 4; k++) {
						const int *V = F + 3 + k * 3;
						float vy = V[1] ? top : 0.0f;
						mb.v.push_back(Vector3(((float)(V[0] + x) + off.x) * scale, (vy + (float)y + off.y) * scale, ((float)(z + V[2]) + off.z) * scale));
						mb.n.push_back(Vector3((float)F[0], (float)F[1], (float)F[2]));
						mb.col.push_back(m.color);
						mb.uv.push_back(uv);
						mb.uv2.push_back(uv2);
					}
					mb.quad_indices(b);
				}
			}
}

void gas_bufs(const MatterSim *s, int c, float scale, const Vector3 &off, NBuf &blend, NBuf &add) {
	int x0, x1, z0, z1;
	chunk_box(s, c, x0, x1, z0, z1);
	const uint8_t *cells = s->cells.data();
	for (int y = 0; y < s->size.y; y += 2)
		for (int z = z0; z < z1; z += 2)
			for (int x = x0; x < x1; x += 2) {
				float br = 0, bg = 0, bb = 0, ba = 0, be = 0, bn = 0;
				float ar = 0, ag = 0, ab = 0, aa = 0, ae = 0, an = 0;
				for (int dy = 0; dy < 2; dy++)
					for (int dz = 0; dz < 2; dz++)
						for (int dx = 0; dx < 2; dx++) {
							int cx = x + dx, cy = y + dy, cz = z + dz;
							if (!s->inside(cx, cy, cz)) continue;
							uint32_t i = s->idx(cx, cy, cz);
							if (cells[i] == 0) continue;
							const MatterSim::Mat &m = s->mats[cells[i]];
							if (m.phase != MatterSim::PHASE_GAS) continue;
							float sc = 1.0f;
							if (!(m.lifetime <= 0.0f)) {
								float f = ((float)s->life[i] / (m.lifetime * 60.0f)) * 1.6f;
								sc = 0.15f;
								if (0.15f <= f) sc = f <= 1.0f ? f : 1.0f;
							}
							float as = m.color.a * sc, es = m.emission * sc;
							if (m.style == 1) {
								aa = aa + as;
								ar = ar + m.color.r;
								ag = ag + m.color.g;
								ab = ab + m.color.b;
								ae = ae + es;
								an = an + 1.0f;
							} else {
								br = br + m.color.r;
								bg = bg + m.color.g;
								bb = bb + m.color.b;
								ba = ba + as;
								be = be + es;
								bn = bn + 1.0f;
							}
						}
				if (!(0.0f < bn) && !(0.0f < an)) continue;
				uint32_t h = phash(x, y, z);
				Vector3 p(((float)x + 1.0f + off.x) * scale, ((float)y + 1.0f + off.y) * scale, ((float)z + 1.0f + off.z) * scale);
				float hv = (float)(h & 0xff) / 2550.0f;
				if (0.0f < bn) {
					float al = (ba / 8.0f) * 1.6f;
					Color col(br / bn, bg / bn, bb / bn, al <= 1.0f ? al : 1.0f);
					Vector2 uv2((bn / 8.0f + 1.0f) * scale * 1.6f, hv + be / bn);
					int b = (int)blend.v.size();
					for (int k = 0; k < 4; k++) {
						blend.v.push_back(p);
						blend.n.push_back(Vector3(0, 1, 0));
						blend.col.push_back(col);
						blend.uv.push_back(Vector2(QUAD_UV[k][0], QUAD_UV[k][1]));
						blend.uv2.push_back(uv2);
					}
					blend.quad_indices(b);
				}
				if (0.0f < an) {
					float al = (aa / 8.0f) * 2.0f;
					Color col(ar / an, ag / an, ab / an, al <= 1.0f ? al : 1.0f);
					Vector2 uv2((an / 8.0f + 0.9f) * scale * 1.5f, hv + ae / an);
					int b = (int)add.v.size();
					for (int k = 0; k < 4; k++) {
						add.v.push_back(p);
						add.n.push_back(Vector3(0, 1, 0));
						add.col.push_back(col);
						add.uv.push_back(Vector2(QUAD_UV[k][0], QUAD_UV[k][1]));
						add.uv2.push_back(uv2);
					}
					add.quad_indices(b);
				}
			}
}

uint64_t fnv(const void *p, size_t n, uint64_t h = 1469598103934665603ull) {
	const uint8_t *b = (const uint8_t *)p;
	for (size_t i = 0; i < n; i++) h = (h ^ b[i]) * 1099511628211ull;
	return h;
}

// Returns the number of layers meshed.
int inc_mesh(MatterRemesher::MeshCache &C, const VoxelVolume *v, int x0, int x1, int z0, int z1, float scale, const Vector3 &off, SurfBuf *out) {
	const int H = v->size.y;
	int sx0 = MAX(x0 - 1, 0), sx1 = MIN(x1 + 1, v->size.x), sz0 = MAX(z0 - 1, 0), sz1 = MIN(z1 + 1, v->size.z);
	const int W = sx1 - sx0, D = sz1 - sz0;
	const size_t LAYER = (size_t)W * D;
	int meshed = 0;
	auto layer_changed = [&](int y) -> bool {
		const uint8_t *snap = C.snap.data() + (size_t)y * LAYER;
		for (int z = sz0; z < sz1; z++)
			if (memcmp(snap + (size_t)(z - sz0) * W, &v->vox[v->idx(sx0, y, z)], (size_t)W) != 0) return true;
		return false;
	};
	auto take_layer = [&](int y) {
		uint8_t *snap = C.snap.data() + (size_t)y * LAYER;
		for (int z = sz0; z < sz1; z++) memcpy(snap + (size_t)(z - sz0) * W, &v->vox[v->idx(sx0, y, z)], (size_t)W);
	};
	auto mesh_layer = [&](int y) {
		for (int s = 0; s < 3; s++) C.layers[(size_t)y * 3 + s] = SurfBuf();
		v->mesh_region_y(x0, x1, z0, z1, y, y + 1, scale, off, &C.layers[(size_t)y * 3]);
		meshed++;
	};
	bool same_key = C.valid && C.x0 == x0 && C.x1 == x1 && C.z0 == z0 && C.z1 == z1 && C.H == H && C.scale == scale && C.off == off &&
			C.sx0 == sx0 && C.sx1 == sx1 && C.sz0 == sz0 && C.sz1 == sz1;
	if (!same_key) {
		C = MatterRemesher::MeshCache();
		C.x0 = x0; C.x1 = x1; C.z0 = z0; C.z1 = z1; C.sx0 = sx0; C.sx1 = sx1; C.sz0 = sz0; C.sz1 = sz1; C.H = H;
		C.scale = scale;
		C.off = off;
		C.snap.assign(LAYER * H, 0);
		C.layers.assign((size_t)H * 3, SurfBuf());
		for (int y = 0; y < H; y++) {
			take_layer(y);
			mesh_layer(y);
		}
		C.valid = true;
	} else {
		std::vector<uint8_t> redo((size_t)H, 0);
		for (int y = 0; y < H; y++)
			if (layer_changed(y)) {
				take_layer(y);
				for (int k = MAX(y - 1, 0); k <= MIN(y + 6, H - 1); k++) redo[k] = 1;
			}
		for (int y = 0; y < H; y++)
			if (redo[y]) mesh_layer(y);
	}
	for (int s = 0; s < 3; s++) {
		SurfBuf &o = out[s];
		size_t nv = 0, ni = 0;
		for (int y = 0; y < H; y++) {
			nv += C.layers[(size_t)y * 3 + s].v.size();
			ni += C.layers[(size_t)y * 3 + s].idx.size();
		}
		o.v.reserve(nv); o.n.reserve(nv); o.col.reserve(nv); o.uv.reserve(nv); o.uv2.reserve(nv); o.idx.reserve(ni);
		for (int y = 0; y < H; y++) {
			const SurfBuf &L = C.layers[(size_t)y * 3 + s];
			if (L.v.empty()) continue;
			int32_t base = (int32_t)o.v.size();
			o.v.insert(o.v.end(), L.v.begin(), L.v.end());
			o.n.insert(o.n.end(), L.n.begin(), L.n.end());
			o.col.insert(o.col.end(), L.col.begin(), L.col.end());
			o.uv.insert(o.uv.end(), L.uv.begin(), L.uv.end());
			o.uv2.insert(o.uv2.end(), L.uv2.begin(), L.uv2.end());
			for (int32_t ix : L.idx) o.idx.push_back(ix + base);
		}
	}
	return meshed;
}

struct Item {
	int kind;  // 0 voxel mesh, 1 collision, 2 liquid, 3 gas
	int chunk;
	int slot;  // index into the per-chunk result arrays
};

struct BuildCtx {
	const MatterSim *sim;
	const VoxelVolume *vol;
	float scale;
	Vector3 off;
	std::vector<Item> items;
	std::vector<SurfBuf> vmesh;             // 3 per voxel chunk
	std::vector<std::vector<Vector3>> vcol;  // 1 per voxel chunk
	std::vector<NBuf> fl;                    // 3 per fluid chunk: liquid, blend, add
	std::vector<uint64_t> us;
	MatterRemesher::MeshCache *cache = nullptr;  // per chunk (indexed by chunk id), incremental mode only
	std::vector<int> layers_meshed;              // per item
	bool commit_here = false;               // commit_on_workers: build the ArrayMesh/packed arrays in the task
	std::vector<Variant> res;               // per item, when commit_here
	static void run(void *ud, uint32_t k) {
		BuildCtx *c = (BuildCtx *)ud;
		const Item &it = c->items[k];
		uint64_t t0 = Time::get_singleton()->get_ticks_usec();
		const MatterSim *s = c->sim;
		int x0, x1, z0, z1;
		chunk_box(s, it.chunk, x0, x1, z0, z1);
		switch (it.kind) {
			case 0:
				if (c->cache)
					c->layers_meshed[k] = inc_mesh(c->cache[it.chunk], c->vol, MAX(x0, 0), MIN(x1, c->vol->size.x), MAX(z0, 0), MIN(z1, c->vol->size.z), c->scale, c->off, &c->vmesh[(size_t)it.slot * 3]);
				else {
					c->vol->mesh_region(MAX(x0, 0), MIN(x1, c->vol->size.x), MAX(z0, 0), MIN(z1, c->vol->size.z), c->scale, c->off, &c->vmesh[(size_t)it.slot * 3]);
					c->layers_meshed[k] = c->vol->size.y;
				}
				break;
			case 1: c->vol->collision_region(MAX(x0, 0), MIN(x1, c->vol->size.x), MAX(z0, 0), MIN(z1, c->vol->size.z), c->scale, c->off, c->vcol[it.slot]); break;
			case 2: liquid_bufs(s, it.chunk, c->scale, c->off, c->fl[(size_t)it.slot * 3]); break;
			case 3: gas_bufs(s, it.chunk, c->scale, c->off, c->fl[(size_t)it.slot * 3 + 1], c->fl[(size_t)it.slot * 3 + 2]); break;
		}
		if (c->commit_here) {
			switch (it.kind) {
				case 0: c->res[k] = VoxelVolume::commit_mesh(&c->vmesh[(size_t)it.slot * 3]); c->vmesh[(size_t)it.slot * 3] = {}; c->vmesh[(size_t)it.slot * 3 + 1] = {}; c->vmesh[(size_t)it.slot * 3 + 2] = {}; break;
				case 1: c->res[k] = VoxelVolume::faces_to_packed(c->vcol[it.slot]); std::vector<Vector3>().swap(c->vcol[it.slot]); break;
				case 2: {
					Ref<ArrayMesh> m;
					m.instantiate();
					c->fl[(size_t)it.slot * 3].commit(m, "liquid");
					c->res[k] = m;
				} break;
				case 3: {
					Ref<ArrayMesh> m;
					m.instantiate();
					c->fl[(size_t)it.slot * 3 + 1].commit(m, "blend");
					c->fl[(size_t)it.slot * 3 + 2].commit(m, "add");
					c->res[k] = m;
				} break;
			}
		}
		c->us[k] = Time::get_singleton()->get_ticks_usec() - t0;
	}
};
} // namespace

PackedInt32Array MatterRemesher::take_chunks(const Ref<MatterSim> &sim_ref, int kind, int max_chunks, const PackedVector3Array &focus_points) {
	PackedInt32Array out;
	ERR_FAIL_COND_V(sim_ref.is_null(), out);
	ERR_FAIL_COND_V(kind != KIND_VOXEL && kind != KIND_FLUID, out);
	MatterSim *s = sim_ref.ptr();
	s->_wait();
	std::vector<uint8_t> &flag = kind == KIND_VOXEL ? s->dirty : s->fluid;
	if (flag.empty()) return out;
	size_t n = flag.size();
	if (max_chunks <= 0) {
		for (size_t k = 0; k < n; k++)
			if (flag[k]) { out.push_back((int32_t)k); flag[k] = 0; }
		return out;
	}
	std::vector<std::pair<float, int32_t>> list;
	const Vector3 *fp = focus_points.ptr();
	int64_t nf = focus_points.size();
	for (size_t k = 0; k < n; k++)
		if (flag[k]) {
			float best = 0.0f;
			if (nf > 0) {
				best = 3.0e38f;
				for (int64_t f = 0; f < nf; f++) {
					float cx = ((float)(k % s->chunks.x) + 0.5f) * s->chunk - fp[f].x, cz = ((float)(k / s->chunks.x) + 0.5f) * s->chunk - fp[f].z;
					best = MIN(best, cx * cx + cz * cz);
				}
			}
			list.push_back({ best, (int32_t)k });
		}
	if ((int)list.size() <= max_chunks) {
		for (auto &e : list) { out.push_back(e.second); flag[e.second] = 0; }
		return out;
	}
	int n_near = nf > 0 ? (max_chunks + 1) / 2 : 0;
	std::partial_sort(list.begin(), list.begin() + n_near, list.end());
	for (int i = 0; i < n_near; i++) { out.push_back(list[i].second); flag[list[i].second] = 0; }
	size_t &cur = cursor[kind];
	for (size_t st = 0; st < n && out.size() < max_chunks; st++) {
		size_t k = (cur + st) % n;
		if (!flag[k]) continue;
		out.push_back((int32_t)k);
		flag[k] = 0;
		cur = (k + 1) % n;
	}
	return out;
}

int MatterRemesher::pending(const Ref<MatterSim> &sim_ref, int kind) const {
	ERR_FAIL_COND_V(sim_ref.is_null(), 0);
	MatterSim *s = sim_ref.ptr();
	s->_wait();
	const std::vector<uint8_t> &flag = kind == KIND_VOXEL ? s->dirty : s->fluid;
	int c = 0;
	for (uint8_t d : flag) c += d != 0;
	return c;
}

Dictionary MatterRemesher::build(const Ref<MatterSim> &sim_ref, const PackedInt32Array &voxel_chunks, const PackedInt32Array &fluid_chunks, float scale, const Vector3 &offset, int flags) {
	Dictionary out;
	ERR_FAIL_COND_V(sim_ref.is_null(), out);
	MatterSim *s = sim_ref.ptr();
	s->_wait();
	uint64_t t0 = Time::get_singleton()->get_ticks_usec();
	BuildCtx ctx;
	ctx.sim = s;
	ctx.vol = s->target;
	ctx.scale = scale;
	ctx.off = offset;
	int nchunks = s->chunks.x * s->chunks.y;
	int nv = (int)voxel_chunks.size(), nfl = (int)fluid_chunks.size();
	bool vox_ok = ctx.vol && !ctx.vol->vox.empty();
	std::vector<uint8_t> seen((size_t)MAX(nchunks, 0), 0);  // a chunk listed twice would share its cache entry
	for (int i = 0; i < nv; i++) {
		int c = voxel_chunks[i];
		ERR_CONTINUE(c < 0 || c >= nchunks);
		if (!vox_ok) break;
		if (seen[c]++) continue;
		if (flags & BUILD_MESH) ctx.items.push_back({ 0, c, i });
		if (flags & BUILD_COLLISION) ctx.items.push_back({ 1, c, i });
	}
	for (int i = 0; i < nfl; i++) {
		int c = fluid_chunks[i];
		ERR_CONTINUE(c < 0 || c >= nchunks);
		if (flags & BUILD_LIQUID) ctx.items.push_back({ 2, c, i });
		if (flags & BUILD_GAS) ctx.items.push_back({ 3, c, i });
	}
	ctx.vmesh.resize((size_t)nv * 3);
	ctx.vcol.resize((size_t)nv);
	ctx.fl.resize((size_t)nfl * 3);
	ctx.us.assign(ctx.items.size(), 0);
	ctx.layers_meshed.assign(ctx.items.size(), 0);
	if (incremental && vox_ok) {
		const VoxelVolume *v = ctx.vol;
		uint64_t sig = fnv(&v->size, sizeof(v->size));
		sig = fnv(&s->chunk, sizeof(s->chunk), sig);
		sig = fnv(v->palette, sizeof(v->palette), sig);
		sig = fnv(&v->sky_size, sizeof(v->sky_size), sig);
		if (!v->sky.empty()) sig = fnv(v->sky.data(), v->sky.size(), sig);
		if (v != cache_vol || sig != cache_sig || (int)mcache.size() != nchunks) {
			mcache.clear();
			mcache.resize((size_t)nchunks);
			cache_vol = v;
			cache_sig = sig;
		}
		ctx.cache = mcache.data();
	}
	ctx.commit_here = commit_on_workers;
	if (ctx.commit_here) ctx.res.assign(ctx.items.size(), Variant());
	if (ctx.items.size() == 1) {
		BuildCtx::run(&ctx, 0);
	} else if (!ctx.items.empty()) {
		WorkerThreadPool *wtp = WorkerThreadPool::get_singleton();
		WorkerThreadPool::GroupID g = wtp->add_native_group_task(&BuildCtx::run, &ctx, (int)ctx.items.size(), threads, true, "MatterRemesher");
		wtp->wait_for_group_task_completion(g);
	}
	uint64_t t1 = Time::get_singleton()->get_ticks_usec();
	Array va, fa;
	if (ctx.commit_here) {
		std::vector<Dictionary> vd((size_t)nv), fd((size_t)nfl);
		for (size_t k = 0; k < ctx.items.size(); k++) {
			const Item &it = ctx.items[k];
			Dictionary &d = it.kind < 2 ? vd[it.slot] : fd[it.slot];
			d["chunk"] = it.chunk;
			static const char *KEY[4] = { "mesh", "faces", "liquid", "gas" };
			d[KEY[it.kind]] = ctx.res[k];
		}
		for (auto &d : vd)
			if (!d.is_empty()) va.push_back(d);
		for (auto &d : fd)
			if (!d.is_empty()) fa.push_back(d);
		nv = 0;
		nfl = 0;  // skip the main-thread commit below
	}
	for (int i = 0; i < nv && vox_ok; i++) {
		int c = voxel_chunks[i];
		if (c < 0 || c >= nchunks) continue;
		Dictionary d;
		d["chunk"] = c;
		if (flags & BUILD_MESH) d["mesh"] = VoxelVolume::commit_mesh(&ctx.vmesh[(size_t)i * 3]);
		if (flags & BUILD_COLLISION) d["faces"] = VoxelVolume::faces_to_packed(ctx.vcol[i]);
		va.push_back(d);
	}
	for (int i = 0; i < nfl; i++) {
		int c = fluid_chunks[i];
		if (c < 0 || c >= nchunks) continue;
		Dictionary d;
		d["chunk"] = c;
		if (flags & BUILD_LIQUID) {
			Ref<ArrayMesh> m;
			m.instantiate();
			ctx.fl[(size_t)i * 3].commit(m, "liquid");
			d["liquid"] = m;
		}
		if (flags & BUILD_GAS) {
			Ref<ArrayMesh> m;
			m.instantiate();
			ctx.fl[(size_t)i * 3 + 1].commit(m, "blend");
			ctx.fl[(size_t)i * 3 + 2].commit(m, "add");
			d["gas"] = m;
		}
		fa.push_back(d);
	}
	uint64_t t2 = Time::get_singleton()->get_ticks_usec();
	for (size_t k = 0; k < ctx.items.size(); k++)
		if (ctx.items[k].kind == 0) {
			stat_layers_meshed += (uint64_t)ctx.layers_meshed[k];
			stat_layers_total += (uint64_t)(vox_ok ? ctx.vol->size.y : 0);
		}
	uint64_t work = 0;
	for (int k = 0; k < 4; k++) { last_kind_us[k] = 0; last_kind_max_us[k] = 0; }
	for (size_t k = 0; k < ctx.us.size(); k++) {
		work += ctx.us[k];
		int kd = ctx.items[k].kind;
		last_kind_us[kd] += ctx.us[k];
		last_kind_max_us[kd] = MAX(last_kind_max_us[kd], ctx.us[k]);
	}
	last_work_us = work;
	last_commit_us = t2 - t1;
	last_wall_us = t2 - t0;
	out["voxel"] = va;
	out["fluid"] = fa;
	return out;
}

Dictionary MatterRemesher::get_last_timing() const {
	Dictionary d;
	d["work_usec"] = (int64_t)last_work_us;
	d["commit_usec"] = (int64_t)last_commit_us;
	d["wall_usec"] = (int64_t)last_wall_us;
	d["layers_meshed_total"] = (int64_t)stat_layers_meshed;
	d["layers_total"] = (int64_t)stat_layers_total;
	static const char *KN[4] = { "mesh", "collision", "liquid", "gas" };
	for (int k = 0; k < 4; k++) {
		d[String(KN[k]) + "_usec"] = (int64_t)last_kind_us[k];
		d[String(KN[k]) + "_max_usec"] = (int64_t)last_kind_max_us[k];
	}
	return d;
}

void MatterRemesher::_bind_methods() {
	ClassDB::bind_method(D_METHOD("take_chunks", "sim", "kind", "max_chunks", "focus_points"), &MatterRemesher::take_chunks, DEFVAL(PackedVector3Array()));
	ClassDB::bind_method(D_METHOD("pending", "sim", "kind"), &MatterRemesher::pending);
	ClassDB::bind_method(D_METHOD("build", "sim", "voxel_chunks", "fluid_chunks", "scale", "offset", "flags"), &MatterRemesher::build, DEFVAL(Vector3()), DEFVAL((int)BUILD_ALL));
	ClassDB::bind_method(D_METHOD("set_threads", "n"), &MatterRemesher::set_threads);
	ClassDB::bind_method(D_METHOD("get_last_timing"), &MatterRemesher::get_last_timing);
	ClassDB::bind_method(D_METHOD("set_commit_on_workers", "on"), &MatterRemesher::set_commit_on_workers);
	ClassDB::bind_method(D_METHOD("set_incremental", "on"), &MatterRemesher::set_incremental);
	ClassDB::bind_method(D_METHOD("invalidate_cache"), &MatterRemesher::invalidate_cache);
	BIND_ENUM_CONSTANT(KIND_VOXEL);
	BIND_ENUM_CONSTANT(KIND_FLUID);
	BIND_ENUM_CONSTANT(BUILD_MESH);
	BIND_ENUM_CONSTANT(BUILD_COLLISION);
	BIND_ENUM_CONSTANT(BUILD_LIQUID);
	BIND_ENUM_CONSTANT(BUILD_GAS);
	BIND_ENUM_CONSTANT(BUILD_ALL);
}
