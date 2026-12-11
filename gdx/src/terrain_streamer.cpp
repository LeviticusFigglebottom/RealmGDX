#include "terrain_streamer.h"

#include <thread>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/classes/dir_access.hpp>
#include <godot_cpp/classes/physics_server3d.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <chrono>
#include <cstring>
#include <unordered_set>

using namespace godot;
using vw::floordiv;
using vw::SEC;

static inline int64_t now_us() { return (int64_t)Time::get_singleton()->get_ticks_usec(); }
static inline int64_t ck(int x, int z) { return vw::ckey(x, z); }
static constexpr int CHUNK = 4;  // columns per LOD chunk edge (16 m)

TerrainStreamer::TerrainStreamer() {}
TerrainStreamer::~TerrainStreamer() {
	lod_pool.reset();  // join workers before anything they touch goes away
	clear();
}

// ---------------------------------------------------------------- setup

static float num(const Dictionary &d, const char *k, float def) { return d.has(k) ? (float)(double)d[k] : def; }
static int inum(const Dictionary &d, const char *k, int def) { return d.has(k) ? (int)(int64_t)d[k] : def; }
static void range(const Dictionary &d, const char *k, float &lo, float &hi) {
	if (!d.has(k)) return;
	Array a = d[k];
	if (a.size() >= 2) { lo = (float)(double)a[0]; hi = (float)(double)a[1]; }
}

bool TerrainStreamer::set_map(int seed, const Array &biomes, const Dictionary &params) {
	ERR_FAIL_COND_V_MSG(biomes.is_empty() || biomes.size() > 64, false, "TerrainStreamer: 1..64 biomes");
	auto m = std::make_shared<sm::WorldMap>();
	m->p.seed = (uint32_t)seed;
	m->p.size = inum(params, "size", 256);
	m->p.cell = inum(params, "cell", 256);
	m->p.blur = inum(params, "blur", 3);
	m->p.vscale = num(params, "vscale", 0.7f);
	m->p.y0 = inum(params, "y0", 40);
	m->p.height = inum(params, "height", 512);
	m->p.flora_mult = num(params, "flora_mult", 1.0f);
	m->p.cover_mult = num(params, "cover_mult", 1.0f);
	static const char *OPS[] = { "none", "oak", "birch", "pine", "bush", "fern", "boulder", "stump" };
	for (int i = 0; i < biomes.size(); i++) {
		Dictionary d = biomes[i];
		sm::BiomeProfile b;
		b.id = String(d.get("id", "biome")).utf8().get_data();
		range(d, "temp", b.temp_lo, b.temp_hi);
		range(d, "rain", b.rain_lo, b.rain_hi);
		range(d, "elev", b.elev_lo, b.elev_hi);
		b.weight = num(d, "weight", 1);
		b.base_m = num(d, "base_m", 20); b.relief_m = num(d, "relief_m", 20); b.roughness = num(d, "roughness", 0.5f);
		b.octaves = inum(d, "octaves", 4); b.warp = num(d, "warp", 0); b.ridge = num(d, "ridge", 0);
		b.top = (uint16_t)inum(d, "top", 1); b.top_n = (uint16_t)MAX(1, inum(d, "top_n", 1));
		b.sub = (uint16_t)inum(d, "sub", 2); b.sub_n = (uint16_t)MAX(1, inum(d, "sub_n", 1));
		b.deep = (uint16_t)inum(d, "deep", 3); b.deep_n = (uint16_t)MAX(1, inum(d, "deep_n", 1));
		b.stone = (uint16_t)inum(d, "stone", 3);
		b.cliff = (uint16_t)inum(d, "cliff", 3); b.cliff_n = (uint16_t)MAX(1, inum(d, "cliff_n", 1));
		b.sub_depth = inum(d, "sub_depth", 13); b.deep_depth = MAX(b.sub_depth + 1, inum(d, "deep_depth", 96));
		if (d.has("far_rgb")) { Color c = d["far_rgb"]; b.far_rgb[0] = c.r; b.far_rgb[1] = c.g; b.far_rgb[2] = c.b; }
		Array cov = d.get("cover", Array());
		for (int k = 0; k < cov.size(); k++) {
			Dictionary c = cov[k];
			sm::CoverDef cd;
			cd.mat = (uint16_t)inum(c, "mat", 0); cd.n = (uint16_t)MAX(1, inum(c, "n", 1));
			cd.density = num(c, "density", 0); cd.max_h = CLAMP(inum(c, "max_h", 2), 1, 8);
			if (cd.mat && cd.density > 0) b.cover.push_back(cd);
		}
		Array fl = d.get("flora", Array());
		for (int k = 0; k < fl.size(); k++) {
			Dictionary f = fl[k];
			sm::FloraDef fd;
			String op = f.get("op", "none");
			for (int o = 0; o < 8; o++)
				if (op == OPS[o]) fd.op = (sm::FloraDef::Op)o;
			fd.density_per_ha = num(f, "density", 0);
			fd.slope_max = num(f, "slope_max", 1);
			range(f, "scale", fd.scale_lo, fd.scale_hi);
			fd.trunk = (uint16_t)inum(f, "trunk", 0); fd.trunk_n = (uint16_t)MAX(1, inum(f, "trunk_n", 1));
			fd.leaf = (uint16_t)inum(f, "leaf", 0); fd.leaf_n = (uint16_t)MAX(1, inum(f, "leaf_n", 1));
			if (fd.op != sm::FloraDef::NONE && fd.density_per_ha > 0) b.flora.push_back(fd);
		}
		m->biomes.push_back(b);
	}
	m->build();
	map = m;
	terrain = std::make_shared<sm::MapTerrain>(map);
	if (W) W->terrain = terrain;
	return true;
}

void TerrainStreamer::setup(const Ref<VoxelWorld> &world, const RID &p_scenario, const RID &p_space, const Dictionary &materials) {
	ERR_FAIL_COND(world.is_null());
	vworld = world;
	W = world->w.get();
	scenario = p_scenario;
	space = p_space;
	mat_voxel = materials.get("voxel", RID());
	mat_sway = materials.get("sway", mat_voxel);
	mat_glow = materials.get("glow", mat_voxel);
	mat_lod = materials.get("lod", mat_voxel);
	mat_far = materials.get("far", mat_voxel);
	if (terrain) W->terrain = terrain;
}

void TerrainStreamer::configure(int height_voxels, const Dictionary &radii, int world_threads, int lod_threads) {
	ERR_FAIL_COND_MSG(!W || !terrain, "TerrainStreamer: set_map and setup first");
	ERR_FAIL_COND_MSG(height_voxels != map->p.height, "TerrainStreamer: height must match the map params height");
	H = MAX(1, height_voxels / SEC);
	Rm = inum(radii, "mesh", 10);
	Rcoll = inum(radii, "collision", 2);
	near_extra = inum(radii, "near_extra", 4);
	lod_chunks = inum(radii, "lod_chunks", 8);
	far_tiles = inum(radii, "far_tiles", 8);
	W->height_sections = H;
	W->mesh_radius = Rm;
	W->collision_radius = Rcoll;
	W->terrain = terrain;
	mp = W->mp;
	W->start_streaming(MAX(1, world_threads));
	lod_pool.reset(new vw::Pool(MAX(1, lod_threads)));
}

void TerrainStreamer::set_option(const String &key, const Variant &v) {
	if (key == "skirts") opt_skirts = v;
	else if (key == "lod") opt_lod = v;
	else if (key == "far") opt_far = v;
	else if (key == "hold_fullres") opt_hold = v;
	else if (key == "shadows_lod") opt_shadows_lod = v;
	else if (key == "max_lod_inflight") max_lod_inflight = (int)v;
	else if (key == "collision_budget_usec") coll_budget_us = (int)v;
	else ERR_PRINT("TerrainStreamer: unknown option " + key);
}

void TerrainStreamer::free_sec(SecObj &o) {
	RenderingServer *rs = RenderingServer::get_singleton();
	PhysicsServer3D *ps = PhysicsServer3D::get_singleton();
	if (o.inst.is_valid() && rs) rs->free_rid(o.inst);
	if (o.mesh.is_valid() && rs) rs->free_rid(o.mesh);
	if (o.body.is_valid() && ps) ps->free_rid(o.body);
	if (o.shape.is_valid() && ps) ps->free_rid(o.shape);
	o.inst = o.mesh = o.body = o.shape = RID();
}
void TerrainStreamer::free_tile(Tile &t) {
	RenderingServer *rs = RenderingServer::get_singleton();
	if (t.inst.is_valid() && rs) rs->free_rid(t.inst);
	if (t.mesh.is_valid() && rs) rs->free_rid(t.mesh);
	t.inst = t.mesh = RID();
	t.vis = false;
}

void TerrainStreamer::clear() {
	// let in-flight mesh conversions land, then free what they made (else RS meshes leak at exit)
	while (lod_inflight.load() > 0 || sec_inflight.load() > 0) std::this_thread::sleep_for(std::chrono::milliseconds(1));
	{
		std::lock_guard<std::mutex> lk(res_m);
		for (Res &r : results)
			if (r.mesh.is_valid()) RenderingServer::get_singleton()->free_rid(r.mesh);
		results.clear();
	}
	for (auto &kv : secs) free_sec(kv.second);
	for (auto &kv : ctiles) free_tile(kv.second);
	for (auto &kv : chunks) free_tile(kv.second);
	for (auto &kv : fars) free_tile(kv.second);
	secs.clear(); ctiles.clear(); chunks.clear(); fars.clear(); disp.clear(); col_shown.clear(); col_done.clear(); touched.clear(); chunk_ready.clear(); coll_pending.clear();
}

// ---------------------------------------------------------------- focus / actors

void TerrainStreamer::set_focus_points(const PackedVector3Array &pts) {
	focus.clear();
	for (int64_t i = 0; i < pts.size(); i++) {
		Vector3 p = pts[i];
		focus.push_back({ (int)Math::floor(p.x), (int)Math::floor(p.y), (int)Math::floor(p.z) });
	}
	if (W && !focus.empty()) W->set_focus_points(focus);
}
void TerrainStreamer::set_actor(int id, const Vector3 &p) {
	actors[id] = { (int)Math::floor(p.x), (int)Math::floor(p.y), (int)Math::floor(p.z) };
	if (W) W->set_actor(id, actors[id][0], actors[id][1], actors[id][2]);
}
void TerrainStreamer::remove_actor(int id) {
	actors.erase(id);
	if (W) W->remove_actor(id);
}

int TerrainStreamer::cheb_cols(int sx, int sz) const {
	int d = INT32_MAX;
	for (auto &f : focus) d = MIN(d, MAX(std::abs(sx - floordiv(f[0], SEC)), std::abs(sz - floordiv(f[2], SEC))));
	return d;
}
// Chebyshev distance (columns) from the nearest focus column to the nearest column of chunk (cx, cz)
int TerrainStreamer::chunk_dist_cols(int cx, int cz) const {
	int d = INT32_MAX;
	for (auto &f : focus) {
		int fx = floordiv(f[0], SEC), fz = floordiv(f[2], SEC);
		int x0 = cx * CHUNK, z0 = cz * CHUNK;
		int dx = fx < x0 ? x0 - fx : (fx > x0 + CHUNK - 1 ? fx - (x0 + CHUNK - 1) : 0);
		int dz = fz < z0 ? z0 - fz : (fz > z0 + CHUNK - 1 ? fz - (z0 + CHUNK - 1) : 0);
		d = MIN(d, MAX(dx, dz));
	}
	return d;
}
int TerrainStreamer::chunk_cheb(int cx, int cz) const {
	int d = INT32_MAX;
	for (auto &f : focus) d = MIN(d, MAX(std::abs(cx - floordiv(f[0], SEC * CHUNK)), std::abs(cz - floordiv(f[2], SEC * CHUNK))));
	return d;
}
int TerrainStreamer::far_cheb(int tx, int tz) const {
	int d = INT32_MAX;
	for (auto &f : focus) d = MIN(d, MAX(std::abs(tx - floordiv(f[0], fp.tile)), std::abs(tz - floordiv(f[2], fp.tile))));
	return d;
}

// ---------------------------------------------------------------- uploads

static Array TerrainStreamer_to_arrays(const vw::MeshBuf &b);

Array TerrainStreamer::to_arrays(const vw::MeshBuf &b) { return TerrainStreamer_to_arrays(b); }
static Array TerrainStreamer_to_arrays(const vw::MeshBuf &b) {
	size_t n = b.verts();
	Array a;
	a.resize(RenderingServer::ARRAY_MAX);
	PackedVector3Array pos, nrm;
	PackedColorArray col;
	PackedVector2Array uv, uv2;
	PackedInt32Array idx;
	pos.resize((int64_t)n); nrm.resize((int64_t)n); col.resize((int64_t)n); uv.resize((int64_t)n); uv2.resize((int64_t)n);
	idx.resize((int64_t)b.idx.size());
	if (n) {
		memcpy((void *)pos.ptrw(), b.pos.data(), n * 12);
		memcpy((void *)nrm.ptrw(), b.nrm.data(), n * 12);
		memcpy((void *)col.ptrw(), b.col.data(), n * 16);
		memcpy((void *)uv.ptrw(), b.uv.data(), n * 8);
		memcpy((void *)uv2.ptrw(), b.uv2.data(), n * 8);
		memcpy((void *)idx.ptrw(), b.idx.data(), b.idx.size() * 4);
	}
	a[RenderingServer::ARRAY_VERTEX] = pos;
	a[RenderingServer::ARRAY_NORMAL] = nrm;
	a[RenderingServer::ARRAY_COLOR] = col;
	a[RenderingServer::ARRAY_TEX_UV] = uv;
	a[RenderingServer::ARRAY_TEX_UV2] = uv2;
	a[RenderingServer::ARRAY_INDEX] = idx;
	return a;
}

// Mesh creation for a section or tile runs on the pool (RenderingServer is thread-safe; MatterRemesher already
// commits meshes from worker threads). The main thread only creates instances and flips visibility.
static RID make_rs_mesh(const vw::MeshBuf *bufs, int n, const RID *mats) {
	RenderingServer *rs = RenderingServer::get_singleton();
	RID mesh;
	int surf = 0;
	for (int k = 0; k < n; k++) {
		if (!bufs[k].verts()) continue;
		if (!mesh.is_valid()) mesh = rs->mesh_create();
		rs->mesh_add_surface_from_arrays(mesh, RenderingServer::PRIMITIVE_TRIANGLES, TerrainStreamer_to_arrays(bufs[k]));
		if (mats[k].is_valid()) rs->mesh_surface_set_material(mesh, surf, mats[k]);
		surf++;
	}
	return mesh;
}

void TerrainStreamer::take_output(vw::Output &o) {
	RenderingServer *rs = RenderingServer::get_singleton();
	PhysicsServer3D *ps = PhysicsServer3D::get_singleton();
	int64_t key = vw::skey(o.sx, o.sy, o.sz);
	touched.insert(ck(o.sx, o.sz));
	switch (o.op) {
		case vw::Output::MESH: {
			SecObj &s = secs[key];
			s.ticket = ++ticket_ctr;
			if (!o.mesh || o.mesh->empty()) {  // empty: drop what is shown now
				if (s.inst.is_valid()) { rs->free_rid(s.inst); s.inst = RID(); }
				if (s.mesh.is_valid()) { rs->free_rid(s.mesh); s.mesh = RID(); }
				s.mesh_out = true;
				break;
			}
			// convert + create the RS mesh on the pool, nearest first; the old mesh (if any) stays until it lands
			int d = cheb_cols(o.sx, o.sz);
			int64_t prio = (int64_t)d * d * 4 + 1;
			std::shared_ptr<vw::SectionMesh> m = o.mesh;
			uint32_t ticket = s.ticket;
			RID mats[3] = { mat_voxel, mat_sway, mat_glow };
			RID m0 = mats[0], m1 = mats[1], m2 = mats[2];
			sec_inflight++;
			m_sec_inflight_max = MAX(m_sec_inflight_max, (int64_t)sec_inflight.load());
			lod_pool->push(prio, [this, m, key, ticket, m0, m1, m2]() {
				auto t0 = std::chrono::steady_clock::now();
				RID ms[3] = { m0, m1, m2 };
				Res r{ 3, key, ticket, make_rs_mesh(m->s, 3, ms), (int)((m->s[0].idx.size() + m->s[1].idx.size() + m->s[2].idx.size()) / 6), 0.0f };
				r.ms = (float)std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
				{
					std::lock_guard<std::mutex> lk(res_m);
					results.push_back(std::move(r));
				}
				sec_inflight--;
			});
			break;
		}
		case vw::Output::COLLISION: {
			coll_pending[key] = CollPending{ o.sx, o.sy, o.sz, o.faces };
			break;
		}
		case vw::Output::COLLISION_OFF: {
			coll_pending.erase(key);
			auto it = secs.find(key);
			if (it == secs.end()) break;
			if (it->second.body.is_valid()) { ps->free_rid(it->second.body); it->second.body = RID(); }
			if (it->second.shape.is_valid()) { ps->free_rid(it->second.shape); it->second.shape = RID(); }
			it->second.coll = false;
			break;
		}
		case vw::Output::EVICT: {
			coll_pending.erase(key);
			auto it = secs.find(key);
			if (it == secs.end()) break;
			free_sec(it->second);
			secs.erase(it);  // an in-flight conversion finds no entry (or a new ticket) and frees its mesh
			break;
		}
	}
}

void TerrainStreamer::build_collision(int64_t key, const CollPending &c) {
	PhysicsServer3D *ps = PhysicsServer3D::get_singleton();
	int64_t a = now_us();
	SecObj &s = secs[key];
	if (s.body.is_valid()) { ps->free_rid(s.body); s.body = RID(); }
	if (s.shape.is_valid()) { ps->free_rid(s.shape); s.shape = RID(); }
	if (c.faces && !c.faces->empty()) {
		size_t n = c.faces->size() / 3;
		PackedVector3Array f;
		f.resize((int64_t)n);
		memcpy((void *)f.ptrw(), c.faces->data(), n * 12);
		s.shape = ps->concave_polygon_shape_create();
		Dictionary d;
		d["faces"] = f;
		d["backface_collision"] = false;
		ps->shape_set_data(s.shape, d);
		s.body = ps->body_create();
		ps->body_set_mode(s.body, PhysicsServer3D::BODY_MODE_STATIC);
		ps->body_add_shape(s.body, s.shape);
		ps->body_set_space(s.body, space);
	}
	s.coll = true;
	m_coll_ms.push_back((float)(now_us() - a) / 1000.0f);
}

void TerrainStreamer::apply_result(Res &r) {
	RenderingServer *rs = RenderingServer::get_singleton();
	if (r.kind == 3) {
		auto it = secs.find(r.key);
		if (it == secs.end() || it->second.ticket != r.ticket) {
			if (r.mesh.is_valid()) rs->free_rid(r.mesh);
			return;
		}
		SecObj &s = it->second;
		if (s.inst.is_valid()) rs->free_rid(s.inst);
		if (s.mesh.is_valid()) rs->free_rid(s.mesh);
		s.mesh = r.mesh;
		s.inst = RID();
		s.mesh_out = true;
		if (s.mesh.is_valid()) {
			s.inst = rs->instance_create2(s.mesh, scenario);
			int sx = 0, sz = 0;
			{
				// decode the section key's x/z (vw::skey packs 21 bits each)
				int64_t k = r.key;
				sx = (int)(((k >> 42) & 0x1FFFFF) << 11) >> 11;
				sz = (int)(((k >> 21) & 0x1FFFFF) << 11) >> 11;
			}
			auto cs = col_shown.find(ck(sx, sz));
			rs->instance_set_visible(s.inst, (cs != col_shown.end() && cs->second) || (!opt_lod && !opt_hold));
			touched.insert(ck(sx, sz));
		}
		m_lod_ms[3].push_back(r.ms);
		return;
	}
	auto &M = r.kind == 0 ? ctiles : (r.kind == 1 ? chunks : fars);
	auto it = M.find(r.key);
	if (it == M.end() || it->second.ticket != r.ticket || it->second.state != 1) {  // evicted / superseded
		if (r.mesh.is_valid()) rs->free_rid(r.mesh);
		return;
	}
	Tile &t = it->second;
	t.state = 2;
	if (r.kind == 0) chunk_ready[ck(floordiv(vw::ckey_x(r.key), CHUNK), floordiv(vw::ckey_z(r.key), CHUNK))]++;
	t.quads = r.quads;
	t.mesh = r.mesh;
	if (t.mesh.is_valid()) {
		t.inst = rs->instance_create2(t.mesh, scenario);
		bool shadows = r.kind == 0 && opt_shadows_lod;
		rs->instance_geometry_set_cast_shadows_setting(t.inst, shadows ? RenderingServer::SHADOW_CASTING_SETTING_ON : RenderingServer::SHADOW_CASTING_SETTING_OFF);
		t.vis = r.kind == 2 && opt_far;
		rs->instance_set_visible(t.inst, t.vis);
	}
	m_lod_ms[r.kind].push_back(r.ms);
}

// ---------------------------------------------------------------- scheduling (LOD and far tiles)

void TerrainStreamer::schedule_lod() {
	if (!lod_pool || focus.empty()) return;
	struct Want { int kind; int x, z; int64_t prio; };
	std::vector<Want> want;
	std::unordered_set<int64_t> seen;
	const int Rn = Rm + near_extra;
	if (opt_lod) {
		// column tiles: every column of a chunk within Rn + 4 columns (one chunk of prefetch)
		for (auto &f : focus) {
			int fx = floordiv(f[0], SEC), fz = floordiv(f[2], SEC);
			int R = Rn + 4 + CHUNK;
			for (int z = fz - R; z <= fz + R; z++)
				for (int x = fx - R; x <= fx + R; x++) {
					int cx = floordiv(x, CHUNK), cz = floordiv(z, CHUNK);
					if (chunk_dist_cols(cx, cz) > Rn + 4) continue;
					int64_t k = ck(x, z);
					if (ctiles.count(k) || !seen.insert(k).second) continue;
					int64_t d = (int64_t)(x - fx) * (x - fx) + (int64_t)(z - fz) * (z - fz);
					want.push_back({ 0, x, z, d });
				}
		}
		seen.clear();
		for (auto &f : focus) {
			int fcx = floordiv(f[0], SEC * CHUNK), fcz = floordiv(f[2], SEC * CHUNK);
			for (int z = fcz - lod_chunks; z <= fcz + lod_chunks; z++)
				for (int x = fcx - lod_chunks; x <= fcx + lod_chunks; x++) {
					if (chunk_dist_cols(x, z) <= Rm) continue;  // deep inside the full-res ring: never shown as a chunk
					int64_t k = ck(x, z);
					if (chunks.count(k) || !seen.insert(k).second) continue;
					int64_t d = ((int64_t)(x - fcx) * (x - fcx) + (int64_t)(z - fcz) * (z - fcz)) * CHUNK * CHUNK;
					want.push_back({ 1, x, z, d });
				}
		}
	}
	if (opt_far) {
		seen.clear();
		for (auto &f : focus) {
			int ftx = floordiv(f[0], fp.tile), ftz = floordiv(f[2], fp.tile);
			for (int z = ftz - far_tiles; z <= ftz + far_tiles; z++)
				for (int x = ftx - far_tiles; x <= ftx + far_tiles; x++) {
					int64_t k = ck(x, z);
					if (fars.count(k) || !seen.insert(k).second) continue;
					int64_t c = fp.tile / SEC;
					int64_t d = ((int64_t)(x - ftx) * (x - ftx) + (int64_t)(z - ftz) * (z - ftz)) * c * c + (int64_t)(lod_chunks * CHUNK) * (lod_chunks * CHUNK);
					want.push_back({ 2, x, z, d });
				}
		}
	}
	std::sort(want.begin(), want.end(), [](const Want &a, const Want &b) { return a.prio < b.prio || (a.prio == b.prio && (a.kind < b.kind || (a.kind == b.kind && (a.x < b.x || (a.x == b.x && a.z < b.z))))); });
	for (auto &w : want) {
		if (lod_inflight.load() >= max_lod_inflight) break;
		auto &M = w.kind == 0 ? ctiles : (w.kind == 1 ? chunks : fars);
		int64_t k = ck(w.x, w.z);
		Tile &t = M[k];
		t.state = 1;
		t.ticket = ++ticket_ctr;
		lod_inflight++;
		std::shared_ptr<sm::MapTerrain> T = terrain;
		const vw::Material *mats = W->mats.data();
		vw::MeshParams mpp = mp;
		bool sk = opt_skirts;
		sm::FarParams fpp = fp;
		int kind = w.kind, x = w.x, z = w.z;
		uint32_t ticket = t.ticket;
		RID lm = mat_lod, fm = mat_far;
		lod_pool->push(w.prio * 4 + (kind == 0 ? 0 : 2), [this, T, mats, mpp, sk, fpp, kind, x, z, k, ticket, lm, fm]() {
			auto t0 = std::chrono::steady_clock::now();
			Res r{ kind, k, ticket, RID(), 0, 0.0f };
			if (kind == 2) {
				sm::FarMesh F;
				sm::build_far_tile(*T, fpp, mpp, x, z, F);
				r.quads = (int)(F.m.idx.size() / 6);
				r.mesh = make_rs_mesh(&F.m, 1, &fm);
			} else {
				sm::LodMesh L;
				if (kind == 0) sm::build_lod_tile(*T, mats, mpp, x, z, 1, sk, L);
				else sm::build_lod_tile(*T, mats, mpp, x * CHUNK, z * CHUNK, CHUNK, sk, L);
				r.quads = (int)(L.m.idx.size() / 6);
				r.mesh = make_rs_mesh(&L.m, 1, &lm);
			}
			r.ms = (float)std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
			{
				std::lock_guard<std::mutex> lk(res_m);
				results.push_back(std::move(r));
			}
			lod_inflight--;
		});
	}
}

// ---------------------------------------------------------------- visibility

bool TerrainStreamer::col_complete(int sx, int sz) const {
	for (int sy = 0; sy < H; sy++) {
		vw::Section *s = W->find(sx, sy, sz);  // main thread: no lock needed (only update() mutates secs)
		if (!s) return false;
		if (s->all_air()) continue;
		auto it = secs.find(vw::skey(sx, sy, sz));
		if (it == secs.end() || !it->second.mesh_out) return false;
	}
	return true;
}

void TerrainStreamer::resolve_visibility() {
	RenderingServer *rs = RenderingServer::get_singleton();
	if (focus.empty()) return;
	const int Rn = Rm + near_extra;
	for (int64_t k : touched) col_done[k] = col_complete(vw::ckey_x(k), vw::ckey_z(k));
	touched.clear();
	auto done = [&](int sx, int sz) { auto it = col_done.find(ck(sx, sz)); return it != col_done.end() && it->second; };
	// 1. chunk display states
	std::unordered_set<int64_t> seen;
	for (auto &f : focus) {
		int fcx = floordiv(f[0], SEC * CHUNK), fcz = floordiv(f[2], SEC * CHUNK);
		int R = lod_chunks + 1;
		for (int cz = fcz - R; cz <= fcz + R; cz++)
			for (int cx = fcx - R; cx <= fcx + R; cx++) {
				int64_t k = ck(cx, cz);
				if (!seen.insert(k).second) continue;
				int dn = chunk_dist_cols(cx, cz), dc = chunk_cheb(cx, cz);
				uint8_t cur = disp.count(k) ? disp[k] : D_NONE, nw = cur;
				auto cr = chunk_ready.find(k);
				bool all16 = cr != chunk_ready.end() && cr->second >= CHUNK * CHUNK;
				auto chit = chunks.find(k);
				bool ch_ready = chit != chunks.end() && chit->second.state == 2;
				if (!opt_lod) nw = D_NONE;
				else if (dn <= Rn) nw = all16 ? D_NEAR : (ch_ready ? D_CHUNK : D_NONE);
				else if (dc <= lod_chunks) nw = ch_ready ? D_CHUNK : (all16 ? D_NEAR : D_NONE);
				else if (dc > lod_chunks) nw = (cur != D_NONE && dc <= lod_chunks + 1) ? cur : D_NONE;  // hysteresis ring
				if (nw == D_CHUNK && !ch_ready) nw = D_NONE;
				if (nw == D_NEAR && !all16) nw = D_NONE;
				disp[k] = nw;
				if (chit != chunks.end() && chit->second.inst.is_valid()) {
					bool v = nw == D_CHUNK;
					if (v != chit->second.vis) { rs->instance_set_visible(chit->second.inst, v); chit->second.vis = v; }
				}
			}
	}
	auto disp_of_col = [&](int sx, int sz) -> uint8_t {
		auto it = disp.find(ck(floordiv(sx, CHUNK), floordiv(sz, CHUNK)));
		return it == disp.end() ? D_NONE : it->second;
	};
	// 2. full-res columns (within the mesh ring + eviction margin)
	seen.clear();
	for (auto &f : focus) {
		int fx = floordiv(f[0], SEC), fz = floordiv(f[2], SEC), R = Rm + 3;
		for (int sz = fz - R; sz <= fz + R; sz++)
			for (int sx = fx - R; sx <= fx + R; sx++) {
				int64_t k = ck(sx, sz);
				if (!seen.insert(k).second) continue;
				bool show;
				if (!opt_lod) show = !opt_hold || done(sx, sz);
				else {
					show = done(sx, sz) && disp_of_col(sx, sz) == D_NEAR;
					for (int dz = -1; dz <= 1 && show; dz++)
						for (int dx = -1; dx <= 1 && show; dx++) show = disp_of_col(sx + dx, sz + dz) == D_NEAR;
				}
				bool was = col_shown.count(k) && col_shown[k];
				if (show == was) continue;
				col_shown[k] = show;
				for (int sy = 0; sy < H; sy++) {
					auto it = secs.find(vw::skey(sx, sy, sz));
					if (it != secs.end() && it->second.inst.is_valid()) rs->instance_set_visible(it->second.inst, show);
				}
			}
	}
	// columns that left the window: hide (their sections are being evicted)
	for (auto it = col_shown.begin(); it != col_shown.end();) {
		int sx = vw::ckey_x(it->first), sz = vw::ckey_z(it->first);
		if (cheb_cols(sx, sz) > Rm + 3) {
			for (int sy = 0; sy < H; sy++) {
				auto s = secs.find(vw::skey(sx, sy, sz));
				if (s != secs.end() && s->second.inst.is_valid()) rs->instance_set_visible(s->second.inst, false);
			}
			it = col_shown.erase(it);
		} else ++it;
	}
	for (auto it = col_done.begin(); it != col_done.end();) {
		if (cheb_cols(vw::ckey_x(it->first), vw::ckey_z(it->first)) > Rm + 6) it = col_done.erase(it);
		else ++it;
	}
	// 3. LOD column tiles
	for (auto &kv : ctiles) {
		Tile &t = kv.second;
		if (t.state != 2 || !t.inst.is_valid()) continue;
		int sx = vw::ckey_x(kv.first), sz = vw::ckey_z(kv.first);
		auto cs = col_shown.find(kv.first);
		bool v = disp_of_col(sx, sz) == D_NEAR && !(cs != col_shown.end() && cs->second);
		if (v != t.vis) { rs->instance_set_visible(t.inst, v); t.vis = v; }
	}
	// 4. holes / overlaps in the near zone
	int holes = 0;
	seen.clear();
	for (auto &f : focus) {
		int fx = floordiv(f[0], SEC), fz = floordiv(f[2], SEC);
		for (int sz = fz - Rn; sz <= fz + Rn; sz++)
			for (int sx = fx - Rn; sx <= fx + Rn; sx++) {
				int64_t k = ck(sx, sz);
				if (!seen.insert(k).second) continue;
				auto cs = col_shown.find(k);
				bool full = cs != col_shown.end() && cs->second;
				uint8_t d = disp_of_col(sx, sz);
				auto ct = ctiles.find(k);
				bool tile = d == D_NEAR && ct != ctiles.end() && ct->second.state == 2;
				bool tile_vis = ct != ctiles.end() && ct->second.vis;
				if (opt_lod && !full && !tile && d != D_CHUNK) holes++;
				if (!opt_lod && !full) holes++;
				if (full && tile_vis) m_overlap++;
			}
	}
	last_holes = holes;
	m_max_holes = MAX(m_max_holes, (int64_t)holes);
	if (holes) m_hole_frames++;
}

// ---------------------------------------------------------------- update

int TerrainStreamer::update(int budget_usec) {
	if (!W) return 0;
	int64_t t0 = now_us();
	W->update();
	int64_t t1 = now_us();
	int n = 0;
	vw::Output o;
	while (W->drain(o)) {  // cheap: meshes go to the pool, collision shapes are built here (near actors only)
		take_output(o);
		n++;
	}
	// collision shapes: nearest (to any focus) first, ~1.5 ms a frame, at least one (the fence covers the wait)
	if (!coll_pending.empty()) {
		std::vector<std::pair<int, int64_t>> order;
		order.reserve(coll_pending.size());
		for (auto &kv : coll_pending) order.push_back({ cheb_cols(kv.second.sx, kv.second.sz) * 64 + kv.second.sy, kv.first });
		std::sort(order.begin(), order.end());
		int64_t tc = now_us();
		for (size_t i = 0; i < order.size(); i++) {
			if (i > 0 && now_us() - tc >= coll_budget_us) break;
			auto it = coll_pending.find(order[i].second);
			build_collision(it->first, it->second);
			coll_pending.erase(it);
		}
	}
	int64_t t1b = now_us();
	std::vector<Res> rs;
	{
		std::lock_guard<std::mutex> lk(res_m);
		rs.swap(results);
	}
	// nearest first within the budget (sections and tiles alike)
	std::stable_sort(rs.begin(), rs.end(), [&](const Res &a, const Res &b) { return (a.kind == 3) > (b.kind == 3); });
	size_t used = 0;
	for (; used < rs.size(); used++) {
		if ((now_us() - t1b) >= budget_usec) break;
		int64_t a = now_us();
		apply_result(rs[used]);
		m_item_ms.push_back((float)(now_us() - a) / 1000.0f);
		n++;
	}
	if (used < rs.size()) {
		std::lock_guard<std::mutex> lk(res_m);
		results.insert(results.begin(), std::make_move_iterator(rs.begin() + used), std::make_move_iterator(rs.end()));
	}
	int64_t t2 = now_us();
	schedule_lod();
	int64_t t2b = now_us();
	resolve_visibility();
	int64_t t2c = now_us();
	m_sched_ms.push_back((float)(t2b - t2) / 1000.0f);
	m_vis_ms.push_back((float)(t2c - t2b) / 1000.0f);
	// evict LOD / far tiles out of range (every frame: maps are small)
	const int Rn = Rm + near_extra;
	for (auto it = ctiles.begin(); it != ctiles.end();) {
		int sx = vw::ckey_x(it->first), sz = vw::ckey_z(it->first);
		int64_t chk = ck(floordiv(sx, CHUNK), floordiv(sz, CHUNK));
		bool near_disp = disp.count(chk) && disp[chk] == D_NEAR;
		if (chunk_dist_cols(floordiv(sx, CHUNK), floordiv(sz, CHUNK)) > Rn + 8 && !near_disp) {
			if (it->second.state == 2 && --chunk_ready[chk] <= 0) chunk_ready.erase(chk);
			free_tile(it->second);
			it = ctiles.erase(it);
		}
		else ++it;
	}
	for (auto it = chunks.begin(); it != chunks.end();) {
		int cx = vw::ckey_x(it->first), cz = vw::ckey_z(it->first);
		bool shown = disp.count(it->first) && disp[it->first] == D_CHUNK;
		if (!shown && (chunk_cheb(cx, cz) > lod_chunks + 1 || chunk_dist_cols(cx, cz) <= Rm)) { free_tile(it->second); it = chunks.erase(it); }
		else ++it;
	}
	for (auto it = disp.begin(); it != disp.end();) {
		if (chunk_cheb(vw::ckey_x(it->first), vw::ckey_z(it->first)) > lod_chunks + 2) it = disp.erase(it);
		else ++it;
	}
	for (auto it = fars.begin(); it != fars.end();) {
		if (far_cheb(vw::ckey_x(it->first), vw::ckey_z(it->first)) > far_tiles + 1) { free_tile(it->second); it = fars.erase(it); }
		else ++it;
	}
	int64_t t3 = now_us();
	{
		std::lock_guard<std::mutex> lk(W->mesh_ms_m);
		m_mesh_ms.insert(m_mesh_ms.end(), W->mesh_ms.begin(), W->mesh_ms.end());
		W->mesh_ms.clear();
	}
	m_frames++;
	m_uploads += n;
	m_backlog_max = MAX(m_backlog_max, (int64_t)W->outputs_pending());
	m_world_ms.push_back((float)(t1 - t0) / 1000.0f);
	m_upload_ms.push_back((float)(t2 - t1) / 1000.0f);
	m_update_ms.push_back((float)(t3 - t0) / 1000.0f);
	return n;
}

// ---------------------------------------------------------------- queries

bool TerrainStreamer::collision_ready(const Vector3 &p, int r) const {
	if (!W) return false;
	int fx = floordiv((int)Math::floor(p.x), SEC), fz = floordiv((int)Math::floor(p.z), SEC);
	for (int sz = fz - r; sz <= fz + r; sz++)
		for (int sx = fx - r; sx <= fx + r; sx++)
			for (int sy = 0; sy < H; sy++) {
				vw::Section *s = W->find(sx, sy, sz);
				if (!s) return false;
				if (s->all_air()) continue;
				auto it = secs.find(vw::skey(sx, sy, sz));
				if (it == secs.end() || !it->second.coll) return false;
			}
	return true;
}

int TerrainStreamer::ground_height(int x, int z) const { return terrain ? terrain->ground(x, z) : 0; }
int TerrainStreamer::biome_index_at(int x, int z) const { return map ? map->biome_at(x, z) : -1; }
String TerrainStreamer::biome_at(int x, int z) const {
	if (!map) return String();
	return String(map->biomes[map->biome_at(x, z)].id.c_str());
}
PackedInt32Array TerrainStreamer::biome_counts(const Vector3i &from, const Vector3i &to, int step) const {
	PackedInt32Array c;
	if (!map) return c;
	c.resize(map->nb);
	c.fill(0);
	step = MAX(1, step);
	for (int z = from.z; z < to.z; z += step)
		for (int x = from.x; x < to.x; x += step) c.set(map->biome_at(x, z), c[map->biome_at(x, z)] + 1);
	return c;
}
String TerrainStreamer::map_hash() const {
	if (!map) return String();
	char b[24];
	snprintf(b, sizeof b, "%016llx", (unsigned long long)map->hash());
	return String(b);
}

bool TerrainStreamer::is_settled() const {
	if (!W) return false;
	std::lock_guard<std::mutex> lk(const_cast<std::mutex &>(res_m));
	return W->jobs_inflight() == 0 && W->outputs_pending() == 0 && lod_inflight.load() == 0 && sec_inflight.load() == 0 && results.empty() && coll_pending.empty() && last_holes == 0;
}

Dictionary TerrainStreamer::get_state() const {
	Dictionary d;
	int fr_shown = 0, ct_vis = 0, ch_vis = 0, far_vis = 0, bodies = 0, inst = 0;
	for (auto &kv : col_shown) fr_shown += kv.second;
	for (auto &kv : ctiles) ct_vis += kv.second.vis;
	for (auto &kv : chunks) ch_vis += kv.second.vis;
	for (auto &kv : fars) far_vis += kv.second.vis;
	for (auto &kv : secs) { bodies += kv.second.body.is_valid(); inst += kv.second.inst.is_valid(); }
	d["fullres_columns_shown"] = fr_shown;
	d["section_instances"] = inst;
	d["collision_bodies"] = bodies;
	d["lod_column_tiles"] = (int64_t)ctiles.size();
	d["lod_column_tiles_visible"] = ct_vis;
	d["lod_chunks"] = (int64_t)chunks.size();
	d["lod_chunks_visible"] = ch_vis;
	d["far_tiles"] = (int64_t)fars.size();
	d["far_tiles_visible"] = far_vis;
	d["holes"] = last_holes;
	d["world_jobs"] = W ? W->jobs_inflight() : 0;
	d["world_backlog"] = W ? (int64_t)W->outputs_pending() : 0;
	d["lod_jobs"] = lod_inflight.load();
	d["section_uploads_inflight"] = sec_inflight.load();
	d["collision_pending"] = (int64_t)coll_pending.size();
	d["focus_points"] = (int64_t)focus.size();
	d["actors"] = (int64_t)actors.size();
	return d;
}

static Dictionary summ(std::vector<float> v) {
	Dictionary d;
	d["n"] = (int64_t)v.size();
	if (v.empty()) return d;
	std::sort(v.begin(), v.end());
	auto p = [&](double q) { size_t k = (size_t)std::ceil(q / 100.0 * v.size()); return v[std::min(std::max<size_t>(k, 1), v.size()) - 1]; };
	d["p50"] = p(50); d["p95"] = p(95); d["p99"] = p(99); d["max"] = v.back();
	double s = 0;
	for (float x : v) s += x;
	d["mean"] = s / v.size();
	return d;
}

Dictionary TerrainStreamer::get_metrics(bool reset) {
	Dictionary d;
	d["frames"] = m_frames;
	d["update_ms"] = summ(m_update_ms);
	d["world_update_ms"] = summ(m_world_ms);
	d["upload_ms"] = summ(m_upload_ms);
	d["upload_item_ms"] = summ(m_item_ms);
	d["lod_column_job_ms"] = summ(m_lod_ms[0]);
	d["section_upload_job_ms"] = summ(m_lod_ms[3]);
	d["schedule_ms"] = summ(m_sched_ms);
	d["visibility_ms"] = summ(m_vis_ms);
	d["collision_shape_ms"] = summ(m_coll_ms);
	d["section_upload_inflight_max"] = m_sec_inflight_max;
	d["lod_chunk_job_ms"] = summ(m_lod_ms[1]);
	d["far_job_ms"] = summ(m_lod_ms[2]);
	d["mesh_job_ms"] = summ(m_mesh_ms);
	d["uploads"] = m_uploads;
	d["backlog_max"] = m_backlog_max;
	d["hole_frames"] = m_hole_frames;
	d["max_holes"] = m_max_holes;
	d["overlap_column_frames"] = m_overlap;
	if (terrain) {
		std::vector<float> all;
		std::map<int, std::vector<float>> per;
		{
			std::lock_guard<std::mutex> lk(terrain->tm);
			for (size_t i = gen_seen; i < terrain->gen_times.size(); i++) {
				all.push_back(terrain->gen_times[i].ms);
				per[terrain->gen_times[i].thread].push_back(terrain->gen_times[i].ms);
			}
			if (reset) gen_seen = terrain->gen_times.size();
		}
		d["section_gen_ms"] = summ(all);
		Array pw;
		for (auto &kv : per) {
			Dictionary x = summ(kv.second);
			x["thread"] = kv.first;
			pw.push_back(x);
		}
		d["section_gen_per_worker"] = pw;
	}
	if (reset) {
		m_upload_ms.clear(); m_update_ms.clear(); m_world_ms.clear(); m_item_ms.clear(); m_mesh_ms.clear();
		m_sched_ms.clear(); m_vis_ms.clear(); m_coll_ms.clear(); m_sec_inflight_max = 0;
		for (auto &v : m_lod_ms) v.clear();
		m_frames = m_uploads = m_backlog_max = m_hole_frames = m_max_holes = m_overlap = 0;
	}
	return d;
}

Dictionary TerrainStreamer::check_seams() {
	Dictionary d;
	std::unordered_map<int64_t, int> mask;  // LOD column tile -> edges that border a shown full-res column
	for (auto &kv : col_shown) {
		if (!kv.second) continue;
		int sx = vw::ckey_x(kv.first), sz = vw::ckey_z(kv.first);
		const int nb[4][3] = { { -1, 0, 0 }, { 1, 0, 1 }, { 0, -1, 2 }, { 0, 1, 3 } };  // tile at (dx,dz) sees this column on edge e
		for (auto &q : nb) {
			int64_t k = ck(sx + q[0], sz + q[1]);
			auto it = ctiles.find(k);
			if (it == ctiles.end() || !it->second.vis) continue;
			mask[k] |= 1 << q[2];
		}
	}
	int64_t rows = 0, gaps = 0, bad = 0;
	for (auto &kv : mask) bad += sm::seam_check_tile(*terrain, W->mats.data(), vw::ckey_x(kv.first), vw::ckey_z(kv.first), kv.second, opt_skirts, rows, gaps);
	// every near-zone column covered exactly once
	int64_t overlaps = 0;
	for (auto &kv : col_shown) {
		if (!kv.second) continue;
		auto it = ctiles.find(kv.first);
		if (it != ctiles.end() && it->second.vis) overlaps++;
	}
	d["boundary_tiles"] = (int64_t)mask.size();
	d["edge_rows"] = rows;
	d["uncovered_rows"] = bad;
	d["gap_voxels"] = gaps;
	d["overlaps"] = overlaps;
	d["holes"] = last_holes;
	d["skirts"] = opt_skirts;
	return d;
}

// ---------------------------------------------------------------- prefabs

bool TerrainStreamer::place_prefab(const String &key, const Vector3i &o, const Vector3i &s, const PackedByteArray &bytes) {
	ERR_FAIL_COND_V(!terrain || s.x <= 0 || s.y <= 0 || s.z <= 0, false);
	ERR_FAIL_COND_V_MSG(bytes.size() != (int64_t)s.x * s.y * s.z * 2, false, "place_prefab: expected size.x*size.y*size.z u16 voxels");
	// stub limitation: the area must not be streamed yet (TerrainFn purity; no regeneration path)
	for (int sz = floordiv(o.z - 1, SEC); sz <= floordiv(o.z + s.z, SEC); sz++)
		for (int sx = floordiv(o.x - 1, SEC); sx <= floordiv(o.x + s.x, SEC); sx++) {
			ERR_FAIL_COND_V_MSG(W && W->find(sx, 0, sz), false, "place_prefab: area already streamed (stub: place prefabs before the area loads)");
			ERR_FAIL_COND_V_MSG(ctiles.count(ck(sx, sz)) || chunks.count(ck(floordiv(sx, CHUNK), floordiv(sz, CHUNK))), false, "place_prefab: LOD already built here");
		}
	sm::PrefabStamp p;
	p.ox = o.x; p.oy = o.y; p.oz = o.z; p.nx = s.x; p.ny = s.y; p.nz = s.z;
	p.key = key.utf8().get_data();
	p.v.resize((size_t)s.x * s.y * s.z);
	memcpy(p.v.data(), bytes.ptr(), p.v.size() * 2);
	auto cur = std::atomic_load(&terrain->prefabs);
	auto nw = std::make_shared<std::vector<sm::PrefabStamp>>(*cur);
	nw->push_back(std::move(p));
	std::atomic_store(&terrain->prefabs, std::shared_ptr<const std::vector<sm::PrefabStamp>>(nw));
	return true;
}

bool TerrainStreamer::place_prefab_volume(const String &key, const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &id_map) {
	ERR_FAIL_COND_V(vol.is_null() || vol->vox.empty(), false);
	Vector3i s = vol->size;
	PackedByteArray b;
	b.resize((int64_t)s.x * s.y * s.z * 2);
	uint16_t *d = (uint16_t *)b.ptrw();
	// VoxelVolume index: x + sx * (z + sz * y)? Both use x fastest, then z, then y (VoxelVolume::idx)
	for (int64_t i = 0; i < (int64_t)s.x * s.y * s.z; i++) {
		int v = vol->vox[(size_t)i];
		d[i] = (uint16_t)(id_map.size() == 256 ? id_map[v] : v);
	}
	return place_prefab(key, origin, s, b);
}

int TerrainStreamer::prefab_count() const { return terrain ? (int)std::atomic_load(&terrain->prefabs)->size() : 0; }

// ---------------------------------------------------------------- bindings

void TerrainStreamer::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_map", "seed", "biomes", "params"), &TerrainStreamer::set_map);
	ClassDB::bind_method(D_METHOD("setup", "world", "scenario", "space", "materials"), &TerrainStreamer::setup);
	ClassDB::bind_method(D_METHOD("configure", "height_voxels", "radii", "world_threads", "lod_threads"), &TerrainStreamer::configure);
	ClassDB::bind_method(D_METHOD("set_option", "key", "value"), &TerrainStreamer::set_option);
	ClassDB::bind_method(D_METHOD("clear"), &TerrainStreamer::clear);
	ClassDB::bind_method(D_METHOD("set_focus_points", "voxel_positions"), &TerrainStreamer::set_focus_points);
	ClassDB::bind_method(D_METHOD("set_actor", "id", "voxel_pos"), &TerrainStreamer::set_actor);
	ClassDB::bind_method(D_METHOD("remove_actor", "id"), &TerrainStreamer::remove_actor);
	ClassDB::bind_method(D_METHOD("update", "upload_budget_usec"), &TerrainStreamer::update);
	ClassDB::bind_method(D_METHOD("collision_ready", "voxel_pos", "radius_sections"), &TerrainStreamer::collision_ready, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("ground_height", "x", "z"), &TerrainStreamer::ground_height);
	ClassDB::bind_method(D_METHOD("biome_at", "x", "z"), &TerrainStreamer::biome_at);
	ClassDB::bind_method(D_METHOD("biome_index_at", "x", "z"), &TerrainStreamer::biome_index_at);
	ClassDB::bind_method(D_METHOD("biome_counts", "from", "to", "step"), &TerrainStreamer::biome_counts);
	ClassDB::bind_method(D_METHOD("is_settled"), &TerrainStreamer::is_settled);
	ClassDB::bind_method(D_METHOD("get_state"), &TerrainStreamer::get_state);
	ClassDB::bind_method(D_METHOD("get_metrics", "reset"), &TerrainStreamer::get_metrics, DEFVAL(false));
	ClassDB::bind_method(D_METHOD("check_seams"), &TerrainStreamer::check_seams);
	ClassDB::bind_method(D_METHOD("map_hash"), &TerrainStreamer::map_hash);
	ClassDB::bind_method(D_METHOD("place_prefab", "key", "origin", "size", "u16_voxels"), &TerrainStreamer::place_prefab);
	ClassDB::bind_method(D_METHOD("place_prefab_volume", "key", "volume", "origin", "id_map"), &TerrainStreamer::place_prefab_volume, DEFVAL(PackedInt32Array()));
	ClassDB::bind_method(D_METHOD("prefab_count"), &TerrainStreamer::prefab_count);
}

// ================================================================ PrefabCache (stub)

String PrefabCache::make_key(const String &builder, int version, const PackedByteArray &inputs) {
	CharString b = builder.utf8();
	uint64_t h = sm::fnv(b.get_data(), (size_t)b.length());
	uint32_t v = (uint32_t)version;
	h = sm::fnv(&v, 4, h);
	h = sm::fnv(inputs.ptr(), (size_t)inputs.size(), h);
	char buf[24];
	snprintf(buf, sizeof buf, "%016llx", (unsigned long long)h);
	return String(buf);
}

bool PrefabCache::put(const String &key, const PackedByteArray &data) {
	Entry e;
	e.raw = data.size();
	e.z = data.compress(FileAccess::COMPRESSION_ZSTD);
	std::string k = key.utf8().get_data();
	auto it = mem.find(k);
	if (it != mem.end()) { bytes_z -= it->second.z.size(); bytes_raw -= it->second.raw; }
	bytes_z += e.z.size();
	bytes_raw += e.raw;
	mem[k] = e;
	if (!cache_dir.is_empty()) {
		DirAccess::make_dir_recursive_absolute(cache_dir);
		Ref<FileAccess> f = FileAccess::open(cache_dir.path_join(key + String(".pfb")), FileAccess::WRITE);
		ERR_FAIL_COND_V(f.is_null(), false);
		f->store_32(0x31424650u);  // "PFB1"
		f->store_64((uint64_t)e.raw);
		f->store_buffer(e.z);
	}
	return true;
}

PackedByteArray PrefabCache::get(const String &key) {
	std::string k = key.utf8().get_data();
	auto it = mem.find(k);
	if (it == mem.end() && !cache_dir.is_empty()) {
		String p = cache_dir.path_join(key + String(".pfb"));
		if (FileAccess::file_exists(p)) {
			Ref<FileAccess> f = FileAccess::open(p, FileAccess::READ);
			if (f.is_valid() && f->get_32() == 0x31424650u) {
				Entry e;
				e.raw = (int64_t)f->get_64();
				e.z = f->get_buffer((int64_t)f->get_length() - 12);
				bytes_z += e.z.size();
				bytes_raw += e.raw;
				it = mem.emplace(k, e).first;
				disk_hits++;
			}
		}
	}
	if (it == mem.end()) { misses++; return PackedByteArray(); }
	hits++;
	return it->second.z.decompress(it->second.raw, FileAccess::COMPRESSION_ZSTD);
}

bool PrefabCache::has(const String &key) const { return mem.count(key.utf8().get_data()) != 0; }

Dictionary PrefabCache::get_stats() const {
	Dictionary d;
	d["entries"] = (int64_t)mem.size();
	d["hits"] = hits; d["misses"] = misses; d["disk_hits"] = disk_hits;
	d["bytes_compressed"] = bytes_z; d["bytes_raw"] = bytes_raw;
	return d;
}

void PrefabCache::clear() {
	mem.clear();
	bytes_z = bytes_raw = 0;
}

void PrefabCache::_bind_methods() {
	ClassDB::bind_static_method("PrefabCache", D_METHOD("make_key", "builder", "version", "inputs"), &PrefabCache::make_key);
	ClassDB::bind_method(D_METHOD("set_dir", "dir"), &PrefabCache::set_dir);
	ClassDB::bind_method(D_METHOD("put", "key", "data"), &PrefabCache::put);
	ClassDB::bind_method(D_METHOD("fetch", "key"), &PrefabCache::get);
	ClassDB::bind_method(D_METHOD("has_key", "key"), &PrefabCache::has);
	ClassDB::bind_method(D_METHOD("get_stats"), &PrefabCache::get_stats);
	ClassDB::bind_method(D_METHOD("clear"), &PrefabCache::clear);
}
