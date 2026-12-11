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
	if (probe_inst.is_valid() && RenderingServer::get_singleton()) RenderingServer::get_singleton()->free_rid(probe_inst);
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
	W->collision_lookahead_s = coll_lookahead_ms / 1000.0f;
	mp = W->mp;
	W->start_streaming(MAX(1, world_threads));
	streaming = true;
	lod_pool.reset(new vw::Pool(MAX(1, lod_threads)));
	apply_cover_collision();
}

void TerrainStreamer::apply_cover_collision() {
	if (!W || !map) return;
	sm::set_cover_collision(*map, W->mats.data(), W->solid_tab.data(), opt_cover_collides, W->mat_pinned.data());
}

void TerrainStreamer::set_option(const String &key, const Variant &v) {
	if (key == "skirts") opt_skirts = v;
	else if (key == "lod") opt_lod = v;
	else if (key == "far") opt_far = v;
	else if (key == "hold_fullres") opt_hold = v;
	else if (key == "shadows_lod") opt_shadows_lod = v;
	else if (key == "max_lod_inflight") max_lod_inflight = (int)v;
	else if (key == "collision_budget_usec") coll_budget_us = (int)v;
	else if (key == "cover_collides") {
		// Before configure only (fix pass 2, verification note 11): mid-stream, workers read solid_tab while this
		// writes it, and shapes already built would keep the old solidity.
		if (streaming) {
			ERR_PRINT("TerrainStreamer: cover_collides must be set before configure(); ignored");
			return;
		}
		opt_cover_collides = v;
		apply_cover_collision();
	} else if (key == "collision_lookahead_ms") {
		coll_lookahead_ms = MAX(0, (int)v);
		if (W) W->collision_lookahead_s = coll_lookahead_ms / 1000.0f;
	} else if (key == "upload_vertices") {  // fixed per-frame vertex budget (turns the adaptive budget off)
		up_vtx_budget = MAX(1000, (int)v);
		opt_adaptive = false;
	} else if (key == "upload_adaptive") opt_adaptive = v;
	else if (key == "upload_flush_ms") {  // adaptive target: the RS flush per frame is kept within [0.5x, 1x] of this
		flush_hi_ms = MAX(0.2f, (float)(double)v);
		flush_lo_ms = flush_hi_ms * 0.5f;
	} else ERR_PRINT("TerrainStreamer: unknown option " + key);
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
void TerrainStreamer::free_tile_later(Tile &t) {
	RenderingServer *rs = RenderingServer::get_singleton();
	if (t.inst.is_valid() && t.vis && rs) rs->instance_set_visible(t.inst, false);
	if (t.inst.is_valid()) rid_free_q.push_back(t.inst);
	if (t.mesh.is_valid()) rid_free_q.push_back(t.mesh);
	t.inst = t.mesh = RID();
	t.vis = false;
}
void TerrainStreamer::free_sec_later(SecObj &o) {
	RenderingServer *rs = RenderingServer::get_singleton();
	PhysicsServer3D *ps = PhysicsServer3D::get_singleton();
	if (o.inst.is_valid() && rs) rs->instance_set_visible(o.inst, false);
	if (o.inst.is_valid()) rid_free_q.push_back(o.inst);
	if (o.mesh.is_valid()) rid_free_q.push_back(o.mesh);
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
	up_q.clear();
	if (RenderingServer::get_singleton())
		for (RID &r : rid_free_q) RenderingServer::get_singleton()->free_rid(r);
	rid_free_q.clear();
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
void TerrainStreamer::set_actor(int id, const Vector3 &p, const Vector3 &v) {
	actors[id] = { (int)Math::floor(p.x), (int)Math::floor(p.y), (int)Math::floor(p.z) };
	actor_vel[id] = { v.x, v.y, v.z };
	if (W) {
		W->set_actor(id, actors[id][0], actors[id][1], actors[id][2]);
		W->set_actor_velocity(id, v.x, v.y, v.z);
	}
}
void TerrainStreamer::remove_actor(int id) {
	actors.erase(id);
	actor_vel.erase(id);
	if (W) W->remove_actor(id);
}
int TerrainStreamer::actor_cheb(int sx, int sz) const {
	int d = INT32_MAX;
	for (auto &a : actors) d = MIN(d, MAX(std::abs(sx - floordiv(a.second[0], SEC)), std::abs(sz - floordiv(a.second[2], SEC))));
	return d;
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
			// queued for the budgeted upload (nearest first); the old mesh (if any) stays until the new one lands
			int d = cheb_cols(o.sx, o.sz);
			UpItem u{ 3, key, s.ticket, (int64_t)d * d * 4 + 1, o.mesh, nullptr, 0, 0.0f, 0 };
			for (int k = 0; k < 3; k++) u.verts += o.mesh->s[k].verts();
			up_q.push_back(std::move(u));
			up_sorted = false;
			break;
		}
		case vw::Output::COLLISION: {
			coll_pending[key] = CollPending{ o.sx, o.sy, o.sz, o.faces, m_frames };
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
			free_sec_later(it->second);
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
	float us = (float)(now_us() - a);
	m_coll_ms.push_back(us / 1000.0f);
	size_t tris = c.faces ? c.faces->size() / 9 : 0;
	m_coll_tris.push_back((float)tris);
	if (tris >= 200) coll_us_per_tri = CLAMP(0.9f * coll_us_per_tri + 0.1f * (us / tris), 0.1f, 3.0f);  // clamp: a preempted build must not stall the budget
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
		int64_t up_prio = w.prio * 4 + (kind == 0 ? 0 : 2);
		lod_pool->push(up_prio, [this, T, mats, mpp, sk, fpp, kind, x, z, k, ticket, up_prio]() {
			auto t0 = std::chrono::steady_clock::now();
			Res r{ kind, k, ticket, RID(), 0, 0.0f };
			r.buf = std::make_shared<vw::MeshBuf>();
			r.prio = up_prio;
			if (kind == 2) {
				sm::FarMesh F;
				sm::build_far_tile(*T, fpp, mpp, x, z, F);
				r.quads = (int)(F.m.idx.size() / 6);
				*r.buf = std::move(F.m);
			} else {
				sm::LodMesh L;
				if (kind == 0) sm::build_lod_tile(*T, mats, mpp, x, z, 1, sk, L);
				else sm::build_lod_tile(*T, mats, mpp, x * CHUNK, z * CHUNK, CHUNK, sk, L);
				r.quads = (int)(L.m.idx.size() / 6);
				*r.buf = std::move(L.m);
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

// Budgeted RS mesh creation: nearest first, at most up_vtx_budget vertices a frame (at least one item). Items whose
// section / tile was evicted or superseded meanwhile are dropped without creating anything.
void TerrainStreamer::dispatch_uploads() {
	m_up_queue_max = MAX(m_up_queue_max, (int64_t)up_q.size());
	if (up_q.empty()) { m_up_vtx.push_back(0); return; }
	if (!up_sorted) std::stable_sort(up_q.begin(), up_q.end(), [](const UpItem &a, const UpItem &b) { return a.prio < b.prio; });
	up_sorted = true;
	size_t vtx = 0, i = 0, n = 0;
	for (; i < up_q.size(); i++) {
		UpItem &u = up_q[i];
		bool live;
		if (u.kind == 3) {
			auto it = secs.find(u.key);
			live = it != secs.end() && it->second.ticket == u.ticket;
		} else {
			auto &M = u.kind == 0 ? ctiles : (u.kind == 1 ? chunks : fars);
			auto it = M.find(u.key);
			live = it != M.end() && it->second.ticket == u.ticket && it->second.state == 1;
		}
		if (!live) { m_up_dropped++; continue; }  // dropped
		if (n > 0 && (double)(vtx + u.verts) > up_vtx_budget) break;
		vtx += u.verts;
		n++;
		m_up_n[u.kind]++;
		m_up_v[u.kind] += (int64_t)u.verts;
		sec_inflight++;
		m_sec_inflight_max = MAX(m_sec_inflight_max, (int64_t)sec_inflight.load());
		UpItem job = std::move(u);
		RID mats[3] = { mat_voxel, mat_sway, mat_glow };
		RID m0 = mats[0], m1 = mats[1], m2 = mats[2], lm = mat_lod, fm = mat_far;
		lod_pool->push(job.prio, [this, job, m0, m1, m2, lm, fm]() {
			auto t0 = std::chrono::steady_clock::now();
			Res r{ job.kind, job.key, job.ticket, RID(), job.quads, job.build_ms };
			if (job.kind == 3) {
				RID ms[3] = { m0, m1, m2 };
				r.mesh = make_rs_mesh(job.sec->s, 3, ms);
				r.quads = (int)((job.sec->s[0].idx.size() + job.sec->s[1].idx.size() + job.sec->s[2].idx.size()) / 6);
				r.ms = 0.0f;
			} else r.mesh = make_rs_mesh(job.tile.get(), 1, job.kind == 2 ? &fm : &lm);
			r.ms += (float)std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
			{
				std::lock_guard<std::mutex> lk(res_m);
				results.push_back(std::move(r));
			}
			sec_inflight--;
		});
	}
	up_q.erase(up_q.begin(), up_q.begin() + i);
	m_up_vtx.push_back((float)vtx);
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
	// 1. chunk display states. Round 2: no per-frame hash sets; a chunk inside an earlier focus point's window is
	// skipped (same state either way), and the windows' display states are cached in small dense grids below.
	auto earlier = [&](size_t fi, int x, int z, int shift, int R) {  // inside the window of a focus before fi?
		for (size_t j = 0; j < fi; j++)
			if (std::abs(x - floordiv(focus[j][0], shift)) <= R && std::abs(z - floordiv(focus[j][2], shift)) <= R) return true;
		return false;
	};
	for (size_t fi = 0; fi < focus.size(); fi++) {
		auto &f = focus[fi];
		int fcx = floordiv(f[0], SEC * CHUNK), fcz = floordiv(f[2], SEC * CHUNK);
		int R = lod_chunks + 1;
		for (int cz = fcz - R; cz <= fcz + R; cz++)
			for (int cx = fcx - R; cx <= fcx + R; cx++) {
				if (fi > 0 && earlier(fi, cx, cz, SEC * CHUNK, R)) continue;
				int64_t k = ck(cx, cz);
				int dn = chunk_dist_cols(cx, cz), dc = chunk_cheb(cx, cz);
				auto dit = disp.find(k);
				uint8_t cur = dit != disp.end() ? dit->second : D_NONE, nw = cur;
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
				if (dit != disp.end()) dit->second = nw;
				else disp.emplace(k, nw);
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
	// per focus: the display states of the chunks under its column window (+-WR columns), one hash find per chunk
	const int WR = MAX(Rm + 4, Rm + near_extra + 1);
	struct Grid { int cx0 = 0, cz0 = 0, n = 0; std::vector<uint8_t> v; };
	std::vector<Grid> grids(focus.size());
	for (size_t fi = 0; fi < focus.size(); fi++) {
		Grid &g = grids[fi];
		int fx = floordiv(focus[fi][0], SEC), fz = floordiv(focus[fi][2], SEC);
		g.cx0 = floordiv(fx - WR, CHUNK);
		g.cz0 = floordiv(fz - WR, CHUNK);
		g.n = floordiv(fx + WR, CHUNK) - g.cx0 + 1;
		g.n = MAX(g.n, floordiv(fz + WR, CHUNK) - g.cz0 + 1);
		g.v.assign((size_t)g.n * g.n, D_NONE);
		for (int z = 0; z < g.n; z++)
			for (int x = 0; x < g.n; x++) {
				auto it = disp.find(ck(g.cx0 + x, g.cz0 + z));
				if (it != disp.end()) g.v[(size_t)z * g.n + x] = it->second;
			}
	}
	auto gdisp = [&](const Grid &g, int sx, int sz) -> uint8_t {
		int x = floordiv(sx, CHUNK) - g.cx0, z = floordiv(sz, CHUNK) - g.cz0;
		if (x < 0 || z < 0 || x >= g.n || z >= g.n) return disp_of_col(sx, sz);
		return g.v[(size_t)z * g.n + x];
	};
	// 2. full-res columns (within the mesh ring + eviction margin). The 3x3 column neighbourhood spans at most 2x2
	// chunks: a column is shown when it is done and the chunks of its corner neighbours are all NEAR.
	for (size_t fi = 0; fi < focus.size(); fi++) {
		auto &f = focus[fi];
		const Grid &g = grids[fi];
		int fx = floordiv(f[0], SEC), fz = floordiv(f[2], SEC), R = Rm + 3;
		for (int sz = fz - R; sz <= fz + R; sz++)
			for (int sx = fx - R; sx <= fx + R; sx++) {
				if (fi > 0 && earlier(fi, sx, sz, SEC, R)) continue;
				int64_t k = ck(sx, sz);
				bool show;
				if (!opt_lod) show = !opt_hold || done(sx, sz);
				else
					show = gdisp(g, sx - 1, sz - 1) == D_NEAR && gdisp(g, sx + 1, sz - 1) == D_NEAR && gdisp(g, sx - 1, sz + 1) == D_NEAR &&
							gdisp(g, sx + 1, sz + 1) == D_NEAR && done(sx, sz);
				auto cs = col_shown.find(k);
				bool was = cs != col_shown.end() && cs->second;
				if (show == was) continue;
				if (cs != col_shown.end()) cs->second = show;
				else col_shown.emplace(k, show);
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
	for (size_t fi = 0; fi < focus.size(); fi++) {
		auto &f = focus[fi];
		const Grid &g = grids[fi];
		int fx = floordiv(f[0], SEC), fz = floordiv(f[2], SEC);
		for (int sz = fz - Rn; sz <= fz + Rn; sz++)
			for (int sx = fx - Rn; sx <= fx + Rn; sx++) {
				if (fi > 0 && earlier(fi, sx, sz, SEC, Rn)) continue;
				int64_t k = ck(sx, sz);
				auto cs = col_shown.find(k);
				bool full = cs != col_shown.end() && cs->second;
				uint8_t d = gdisp(g, sx, sz);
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

// RS flush probe: a main-thread RenderingServer call first runs every command the pool pushed since the last one
// (the worker-made meshes' GPU buffers), so its duration is the upload cost that landed on this frame.
static float rs_flush_probe(RID &probe) {
	RenderingServer *rs = RenderingServer::get_singleton();
	if (!probe.is_valid()) probe = rs->instance_create();
	int64_t a = now_us();
	rs->instance_set_visible(probe, false);
	return (float)(now_us() - a) / 1000.0f;
}

int TerrainStreamer::update(int budget_usec) {
	if (!W) return 0;
	int64_t tf = now_us();
	float flush = rs_flush_probe(probe_inst);
	int64_t t0 = now_us();
	W->update();
	int64_t t1 = now_us();
	int n = 0;
	vw::Output o;
	while (W->drain(o)) {  // cheap: meshes are queued for the budgeted upload, collision shapes wait for the budget below
		take_output(o);
		n++;
	}
	int64_t td = now_us();
	// Collision shapes (main thread: the physics server builds the BVH here). Order: urgent first (a column within
	// the fence radius 1 of an actor), then by distance to the nearest actor, nearest focus, height. Within
	// collision_budget_usec using a running us-per-triangle estimate; an urgent shape is built even over budget when
	// it is the first of the frame, and a shape that waited > 30 frames gets the first slot (no starvation).
	if (!coll_pending.empty()) {
		struct CO { int urgent, ad, fd, sy; int64_t key; };
		std::vector<CO> order;
		order.reserve(coll_pending.size());
		for (auto &kv : coll_pending) {
			int ad = actor_cheb(kv.second.sx, kv.second.sz);
			order.push_back({ ad <= 1 ? 0 : 1, ad, cheb_cols(kv.second.sx, kv.second.sz), kv.second.sy, kv.first });
		}
		std::sort(order.begin(), order.end(), [](const CO &a, const CO &b) {
			if (a.urgent != b.urgent) return a.urgent < b.urgent;
			if (a.ad != b.ad) return a.ad < b.ad;
			if (a.fd != b.fd) return a.fd < b.fd;
			if (a.sy != b.sy) return a.sy < b.sy;
			return a.key < b.key;
		});
		int64_t tc = now_us();
		int built = 0;
		bool deferred = false;
		for (auto &c : order) {
			auto it = coll_pending.find(c.key);
			size_t tris = it->second.faces ? it->second.faces->size() / 9 : 0;
			float est = (float)tris * coll_us_per_tri, used = (float)(now_us() - tc);
			bool ok = used + est <= (float)coll_budget_us || (built == 0 && (c.urgent == 0 || m_frames - it->second.since > 30));
			if (!ok) { deferred = true; continue; }
			if (used + est > (float)coll_budget_us) m_coll_urgent++;
			build_collision(it->first, it->second);
			coll_pending.erase(it);
			built++;
		}
		if (deferred) m_coll_deferred_frames++;
	}
	int64_t t1b = now_us();
	m_drain_ms.push_back((float)(td - t1) / 1000.0f);
	m_collf_ms.push_back((float)(t1b - td) / 1000.0f);
	std::vector<Res> rs;
	{
		std::lock_guard<std::mutex> lk(res_m);
		rs.swap(results);
	}
	// built LOD / far tiles join the upload queue (their RS meshes are made under the vertex budget)
	for (size_t i = 0; i < rs.size();) {
		if (!rs[i].buf) { i++; continue; }
		Res &r = rs[i];
		UpItem u{ r.kind, r.key, r.ticket, r.prio, nullptr, r.buf, r.quads, r.ms, r.buf->verts() };
		up_q.push_back(std::move(u));
		up_sorted = false;
		rs[i] = std::move(rs.back());
		rs.pop_back();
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
	int64_t ta = now_us();
	m_apply_ms.push_back((float)(ta - t1b) / 1000.0f);
	// the vertex budget follows the measured flush: shrink fast when over the target, grow slowly when well under
	flush += rs_flush_probe(probe_inst);
	m_flush_ms.push_back(flush);
	if (opt_adaptive) {
		if (flush > flush_hi_ms) up_vtx_budget *= 0.7;
		else if (flush < flush_lo_ms) up_vtx_budget *= 1.06;
		up_vtx_budget = CLAMP(up_vtx_budget, (double)up_vtx_min, (double)up_vtx_max);
	}
	m_up_budget.push_back((float)up_vtx_budget);
	dispatch_uploads();
	int64_t t2 = now_us();
	schedule_lod();
	int64_t t2b = now_us();
	resolve_visibility();
	int64_t t2c = now_us();
	m_sched_ms.push_back((float)(t2b - t2) / 1000.0f);
	m_vis_ms.push_back((float)(t2c - t2b) / 1000.0f);
	// evict LOD / far tiles out of range (every 4th frame: only memory waits, the display state never shows them)
	const int Rn = Rm + near_extra;
	if ((m_frames & 3) == 0)
	for (auto it = ctiles.begin(); it != ctiles.end();) {
		int sx = vw::ckey_x(it->first), sz = vw::ckey_z(it->first);
		int64_t chk = ck(floordiv(sx, CHUNK), floordiv(sz, CHUNK));
		bool near_disp = disp.count(chk) && disp[chk] == D_NEAR;
		if (chunk_dist_cols(floordiv(sx, CHUNK), floordiv(sz, CHUNK)) > Rn + 8 && !near_disp) {
			if (it->second.state == 2 && --chunk_ready[chk] <= 0) chunk_ready.erase(chk);
			free_tile_later(it->second);
			it = ctiles.erase(it);
		}
		else ++it;
	}
	if ((m_frames & 3) == 0)
	for (auto it = chunks.begin(); it != chunks.end();) {
		int cx = vw::ckey_x(it->first), cz = vw::ckey_z(it->first);
		bool shown = disp.count(it->first) && disp[it->first] == D_CHUNK;
		if (!shown && (chunk_cheb(cx, cz) > lod_chunks + 1 || chunk_dist_cols(cx, cz) <= Rm)) { free_tile_later(it->second); it = chunks.erase(it); }
		else ++it;
	}
	if ((m_frames & 3) == 0)
	for (auto it = disp.begin(); it != disp.end();) {
		if (chunk_cheb(vw::ckey_x(it->first), vw::ckey_z(it->first)) > lod_chunks + 2) it = disp.erase(it);
		else ++it;
	}
	if ((m_frames & 3) == 0)
	for (auto it = fars.begin(); it != fars.end();) {
		if (far_cheb(vw::ckey_x(it->first), vw::ckey_z(it->first)) > far_tiles + 1) { free_tile_later(it->second); it = fars.erase(it); }
		else ++it;
	}
	m_rid_backlog_max = MAX(m_rid_backlog_max, (int64_t)rid_free_q.size());
	if (!rid_free_q.empty()) {
		RenderingServer *rsv = RenderingServer::get_singleton();
		size_t k = MIN(rid_free_q.size(), (size_t)rid_free_per_frame);
		for (size_t i = 0; i < k; i++) rsv->free_rid(rid_free_q[i]);
		rid_free_q.erase(rid_free_q.begin(), rid_free_q.begin() + k);
	}
	int64_t t3 = now_us();
	m_evict_ms.push_back((float)(t3 - t2c) / 1000.0f);
	{
		std::lock_guard<std::mutex> lk(W->mesh_ms_m);
		m_mesh_ms.insert(m_mesh_ms.end(), W->mesh_ms.begin(), W->mesh_ms.end());
		W->mesh_ms.clear();
	}
	m_frames++;
	m_uploads += n;
	m_backlog_max = MAX(m_backlog_max, (int64_t)W->outputs_pending());
	m_world_ms.push_back((float)(t1 - t0) / 1000.0f);
	// upload = every main-thread upload cost of the frame: both RS flush probes, drain, collision shapes, applying
	// finished meshes (instances) and the upload dispatch
	m_upload_ms.push_back((float)(t2 - t1) / 1000.0f + (float)(t0 - tf) / 1000.0f);
	m_update_ms.push_back((float)(t3 - tf) / 1000.0f);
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

float TerrainStreamer::collision_reach(const Vector3 &p, const Vector3 &dir, float max_voxels, int r) const {
	if (!collision_ready(p, r)) return -1.0f;
	Vector3 d = Vector3(dir.x, 0, dir.z);
	if (d.length_squared() < 1e-12f || max_voxels <= 0.0f) return MAX(0.0f, max_voxels);
	d = d.normalized();
	const float step = SEC * 0.5f;
	int64_t last = ck(floordiv((int)Math::floor(p.x), SEC), floordiv((int)Math::floor(p.z), SEC));
	for (float s = step; ; s += step) {
		float t = MIN(s, max_voxels);
		Vector3 q = p + d * t;
		int64_t c = ck(floordiv((int)Math::floor(q.x), SEC), floordiv((int)Math::floor(q.z), SEC));
		if (c != last) {
			if (!collision_ready(q, r)) return MAX(0.0f, t - step);
			last = c;
		}
		if (t >= max_voxels) return max_voxels;
	}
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
	return W->jobs_inflight() == 0 && W->outputs_pending() == 0 && lod_inflight.load() == 0 && sec_inflight.load() == 0 && results.empty() && up_q.empty() && coll_pending.empty() && last_holes == 0;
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
	d["upload_queue"] = (int64_t)up_q.size();
	d["upload_vertex_budget"] = up_vtx_budget;
	d["focus_points"] = (int64_t)focus.size();
	d["actors"] = (int64_t)actors.size();
	d["cover_collides"] = opt_cover_collides;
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
	d["rs_flush_ms"] = summ(m_flush_ms);
	d["drain_ms"] = summ(m_drain_ms);
	d["collision_frame_ms"] = summ(m_collf_ms);
	d["collision_tris"] = summ(m_coll_tris);
	d["collision_us_per_tri"] = coll_us_per_tri;
	d["collision_over_budget"] = m_coll_urgent;
	d["collision_deferred_frames"] = m_coll_deferred_frames;
	d["apply_ms"] = summ(m_apply_ms);
	d["evict_ms"] = summ(m_evict_ms);
	d["upload_vertices_frame"] = summ(m_up_vtx);
	d["upload_vertex_budget"] = summ(m_up_budget);
	d["upload_queue_max"] = m_up_queue_max;
	d["upload_dropped"] = m_up_dropped;
	{
		static const char *KN[4] = { "column_tile", "chunk_tile", "far_tile", "section" };
		Dictionary u;
		for (int k = 0; k < 4; k++) {
			Dictionary e;
			e["n"] = m_up_n[k];
			e["vertices"] = m_up_v[k];
			u[KN[k]] = e;
		}
		d["upload_by_kind"] = u;
	}
	d["uploads"] = m_uploads;
	d["backlog_max"] = m_backlog_max;
	d["rid_free_backlog_max"] = m_rid_backlog_max;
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
		m_flush_ms.clear(); m_drain_ms.clear(); m_collf_ms.clear(); m_apply_ms.clear(); m_evict_ms.clear(); m_coll_tris.clear();
		m_up_vtx.clear(); m_up_budget.clear();
		m_coll_urgent = m_coll_deferred_frames = m_up_queue_max = m_up_dropped = 0;
		for (int k = 0; k < 4; k++) m_up_n[k] = m_up_v[k] = 0;
		for (auto &v : m_lod_ms) v.clear();
		m_frames = m_uploads = m_backlog_max = m_hole_frames = m_max_holes = m_overlap = 0;
		m_rid_backlog_max = 0;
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
	ClassDB::bind_method(D_METHOD("set_actor", "id", "voxel_pos", "voxel_vel"), &TerrainStreamer::set_actor, DEFVAL(Vector3()));
	ClassDB::bind_method(D_METHOD("remove_actor", "id"), &TerrainStreamer::remove_actor);
	ClassDB::bind_method(D_METHOD("update", "upload_budget_usec"), &TerrainStreamer::update);
	ClassDB::bind_method(D_METHOD("collision_ready", "voxel_pos", "radius_sections"), &TerrainStreamer::collision_ready, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("collision_reach", "voxel_pos", "voxel_dir", "max_voxels", "radius_sections"), &TerrainStreamer::collision_reach, DEFVAL(1));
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
