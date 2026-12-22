#include "voxel_world.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/classes/time.hpp>
#include <algorithm>
#include <atomic>
#include <cstring>
#include <thread>
#include "thread_start.h"

// SurfBuf (native buffers) is defined in voxel_volume.h; the parity check calls VoxelVolume::mesh_region directly.

using namespace godot;

VoxelWorld::VoxelWorld() : w(new vw::World()) {}

static vw::Material to_mat(const PaletteEntry &e) {
	vw::Material m;
	m.r = e.color.r; m.g = e.color.g; m.b = e.color.b; m.a = e.color.a;
	m.sway = e.sway; m.glow = e.glow; m.surface = e.surface;
	return m;
}

void VoxelWorld::set_material(int id, const Color &c, float sway, bool glow, float surface) {
	vw::Material m;
	m.r = c.r; m.g = c.g; m.b = c.b; m.a = c.a; m.sway = sway; m.glow = glow; m.surface = surface;
	w->set_material(id, m);
}

PackedInt32Array VoxelWorld::register_volume_palette(const Ref<VoxelVolume> &vol, bool dedupe) {
	PackedInt32Array map;
	map.resize(256);
	ERR_FAIL_COND_V(vol.is_null(), map);
	map.set(0, 0);
	for (int i = 1; i < 256; i++) map.set(i, w->register_material(to_mat(vol->palette[i]), dedupe));
	return map;
}

void VoxelWorld::set_mesh_params(float scale, const Vector3 &off) {
	w->mp.scale = scale;
	w->mp.off[0] = off.x; w->mp.off[1] = off.y; w->mp.off[2] = off.z;
}

void VoxelWorld::import_volume(const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &id_map) {
	ERR_FAIL_COND(vol.is_null() || vol->vox.empty());
	ERR_FAIL_COND_MSG(origin.x % vw::SEC || origin.y % vw::SEC || origin.z % vw::SEC, "VoxelWorld: import origin must be section-aligned (64).");
	int map[256];
	for (int i = 0; i < 256; i++) map[i] = id_map.size() == 256 ? id_map[i] : i;
	int org[3] = { origin.x, origin.y, origin.z };
	w->import_dense_u8(vol->vox.data(), vol->size.x, vol->size.y, vol->size.z, org, map);
}

void VoxelWorld::bake_all_sky(int threads) {
	w->bake_all_sky(threads > 0 ? threads : (int)MAX(1u, MIN(std::thread::hardware_concurrency(), 8u)));
}

template <typename P, typename T>
static P packed_from(const std::vector<float> &src, size_t n) {
	P a;
	a.resize((int64_t)n);
	if (n) memcpy((void *)a.ptrw(), src.data(), n * sizeof(T));
	return a;
}

Ref<ArrayMesh> VoxelWorld::make_mesh(const vw::SectionMesh &m) {
	static const char *NAMES[3] = { "solid", "sway", "glow" };
	Ref<ArrayMesh> mesh;
	mesh.instantiate();
	for (int s = 0; s < 3; s++) {
		const vw::MeshBuf &b = m.s[s];
		size_t n = b.verts();
		if (!n) continue;
		Array a;
		a.resize(Mesh::ARRAY_MAX);
		a[Mesh::ARRAY_VERTEX] = packed_from<PackedVector3Array, Vector3>(b.pos, n);
		a[Mesh::ARRAY_NORMAL] = packed_from<PackedVector3Array, Vector3>(b.nrm, n);
		a[Mesh::ARRAY_COLOR] = packed_from<PackedColorArray, Color>(b.col, n);
		a[Mesh::ARRAY_TEX_UV] = packed_from<PackedVector2Array, Vector2>(b.uv, n);
		a[Mesh::ARRAY_TEX_UV2] = packed_from<PackedVector2Array, Vector2>(b.uv2, n);
		PackedInt32Array idx;
		idx.resize((int64_t)b.idx.size());
		memcpy(idx.ptrw(), b.idx.data(), b.idx.size() * 4);
		a[Mesh::ARRAY_INDEX] = idx;
		mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, a);
		mesh->surface_set_name(mesh->get_surface_count() - 1, NAMES[s]);
	}
	return mesh;
}

static Vector3i sec_of(int64_t k) {
	int sy = (int)(k & 0x1FFFFF), sz = (int)((k >> 21) & 0x1FFFFF), sx = (int)((k >> 42) & 0x1FFFFF);
	if (sy & 0x100000) sy -= 0x200000;
	if (sz & 0x100000) sz -= 0x200000;
	if (sx & 0x100000) sx -= 0x200000;
	return Vector3i(sx, sy, sz);
}

Array VoxelWorld::build_all_meshes(int threads) {
	std::vector<int64_t> keys;
	for (auto &kv : w->secs)
		if (!kv.second->all_air()) keys.push_back(kv.first);
	std::sort(keys.begin(), keys.end());
	std::vector<vw::SectionMesh> out(keys.size());
	std::atomic<size_t> next(0);
	auto work = [&]() {
		for (;;) {
			size_t i = next.fetch_add(1);
			if (i >= keys.size()) break;
			Vector3i s = sec_of(keys[i]);
			w->mesh_section(s.x, s.y, s.z, out[i]);
		}
	};
	int nt = MAX(1, threads);
	std::vector<std::thread> th;
	realm::start_workers(th, nt - 1, work);
	work();
	for (auto &t : th) t.join();
	Array res;
	for (size_t i = 0; i < keys.size(); i++) {
		if (out[i].empty()) continue;
		Dictionary d;
		d["section"] = sec_of(keys[i]);
		d["mesh"] = make_mesh(out[i]);
		res.push_back(d);
	}
	return res;
}

Ref<ArrayMesh> VoxelWorld::build_section_mesh(const Vector3i &s) const {
	vw::SectionMesh m;
	w->mesh_section(s.x, s.y, s.z, m);
	return make_mesh(m);
}

PackedVector3Array VoxelWorld::build_section_collision(const Vector3i &s) const {
	std::vector<float> f;
	w->collision_section(s.x, s.y, s.z, f);
	return packed_from<PackedVector3Array, Vector3>(f, f.size() / 3);
}

Ref<ArrayMesh> VoxelWorld::build_mesh_like_volume(const Vector2i &from, const Vector2i &to) const {
	vw::SectionMesh m;
	w->mesh_columns_like_volume(from.x, to.x, from.y, to.y, m);
	return make_mesh(m);
}

static uint64_t fnv(const void *p, size_t n, uint64_t h = 1469598103934665603ull) {
	const uint8_t *b = (const uint8_t *)p;
	for (size_t i = 0; i < n; i++) { h ^= b[i]; h *= 1099511628211ull; }
	return h;
}
// One hash per quad: its 4 vertices (all attributes) + the triangle split, independent of buffer position.
static void quad_hashes(const float *pos, const float *nrm, const float *col, const float *uv, const float *uv2, const int32_t *idx, size_t nidx, int surface, std::vector<uint64_t> &out) {
	for (size_t q = 0; q + 6 <= nidx; q += 6) {
		int base = idx[q];
		for (int k = 1; k < 6; k++) base = std::min(base, (int)idx[q + k]);
		uint64_t h = fnv(&surface, sizeof surface);  // the surface (solid / sway / glow) is part of a quad's identity
		for (int k = 0; k < 4; k++) {
			int v = base + k;
			h = fnv(pos + v * 3, 12, h); h = fnv(nrm + v * 3, 12, h); h = fnv(col + v * 4, 16, h); h = fnv(uv + v * 2, 8, h); h = fnv(uv2 + v * 2, 8, h);
		}
		int rel[6];
		for (int k = 0; k < 6; k++) rel[k] = idx[q + k] - base;
		out.push_back(fnv(rel, sizeof rel, h));
	}
}

Dictionary VoxelWorld::compare_with_volume(const Ref<VoxelVolume> &vol, int chunk, float scale, const Vector3 &off) const {
	Dictionary r;
	ERR_FAIL_COND_V(vol.is_null() || vol->vox.empty(), r);
	uint64_t t0 = Time::get_singleton()->get_ticks_usec();
	// 1. voxels
	int64_t vdiff = 0;
	for (int y = 0; y < vol->size.y; y++)
		for (int z = 0; z < vol->size.z; z++)
			for (int x = 0; x < vol->size.x; x++) {
				uint8_t a = vol->vox[vol->idx(x, y, z)];
				uint16_t b = w->get_voxel(x, y, z);
				vdiff += (a != 0) != (b != 0) || (a != 0 && !(w->mats[b] == to_mat(vol->palette[a])));
			}
	r["voxel_diff"] = vdiff;
	// 2. sky cells (the volume must have been baked)
	int64_t sdiff = 0, scells = 0;
	if (!vol->sky.empty()) {
		for (int cy = 0; cy < vol->sky_size.y; cy++)
			for (int cz = 0; cz < vol->sky_size.z; cz++)
				for (int cx = 0; cx < vol->sky_size.x; cx++) {
					uint8_t a = vol->sky[(size_t)(cy * vol->sky_size.z + cz) * vol->sky_size.x + cx];
					const vw::Section *s = w->find(vw::floordiv(cx, vw::SC), vw::floordiv(cy, vw::SC), vw::floordiv(cz, vw::SC));
					uint8_t b = s ? s->sky_at(vw::Section::cell(cx - s->sx * vw::SC, cy - s->sy * vw::SC, cz - s->sz * vw::SC)) : 255;
					sdiff += a != b;
					scells++;
				}
	}
	r["sky_cells"] = scells;
	r["sky_diff"] = sdiff;
	// 3. column meshes in VoxelVolume order: raw buffers must be byte-identical
	vw::MeshParams keep = w->mp;
	w->mp.scale = scale; w->mp.off[0] = off.x; w->mp.off[1] = off.y; w->mp.off[2] = off.z;
	int nx = (vol->size.x + chunk - 1) / chunk, nz = (vol->size.z + chunk - 1) / chunk;
	int64_t chunks = 0, chunks_equal = 0, vol_quads = 0;
	std::vector<uint64_t> hv, hw;
	for (int cz = 0; cz < nz; cz++)
		for (int cx = 0; cx < nx; cx++) {
			int x0 = cx * chunk, x1 = MIN(x0 + chunk, vol->size.x), z0 = cz * chunk, z1 = MIN(z0 + chunk, vol->size.z);
			SurfBuf sb[3];
			vol->mesh_region(x0, x1, z0, z1, scale, off, sb);
			vw::SectionMesh m;
			w->mesh_columns_like_volume(x0, x1, z0, z1, m);
			bool eq = true;
			for (int s = 0; s < 3; s++) {
				const vw::MeshBuf &b = m.s[s];
				size_t n = b.verts();
				// no early exit: the oracle's quad multiset and count stay complete even when a chunk differs
				bool same = (size_t)sb[s].v.size() == n && (size_t)sb[s].idx.size() == b.idx.size();
				if (same && n)
					same = memcmp(sb[s].v.data(), b.pos.data(), n * 12) == 0 && memcmp(sb[s].n.data(), b.nrm.data(), n * 12) == 0 && memcmp(sb[s].col.data(), b.col.data(), n * 16) == 0 &&
						memcmp(sb[s].uv.data(), b.uv.data(), n * 8) == 0 && memcmp(sb[s].uv2.data(), b.uv2.data(), n * 8) == 0 && memcmp(sb[s].idx.data(), b.idx.data(), b.idx.size() * 4) == 0;
				eq &= same;
				quad_hashes((const float *)sb[s].v.data(), (const float *)sb[s].n.data(), (const float *)sb[s].col.data(), (const float *)sb[s].uv.data(), (const float *)sb[s].uv2.data(),
						sb[s].idx.data(), (size_t)sb[s].idx.size(), s, hv);
				vol_quads += sb[s].idx.size() / 6;
			}
			chunks++;
			chunks_equal += eq;
		}
	r["chunks"] = chunks;
	r["chunks_identical"] = chunks_equal;
	r["volume_quads"] = vol_quads;
	// 4. the real render path: 64^3 section meshes, compared as a multiset of quads against the volume's
	int64_t sec_quads = 0;
	for (auto &kv : w->secs) {
		vw::SectionMesh m;
		Vector3i s = sec_of(kv.first);
		w->mesh_section(s.x, s.y, s.z, m);
		for (int k = 0; k < 3; k++) {
			const vw::MeshBuf &b = m.s[k];
			quad_hashes(b.pos.data(), b.nrm.data(), b.col.data(), b.uv.data(), b.uv2.data(), b.idx.data(), b.idx.size(), k, hw);
			sec_quads += b.idx.size() / 6;
		}
	}
	w->mp = keep;
	std::sort(hv.begin(), hv.end());
	std::sort(hw.begin(), hw.end());
	r["section_quads"] = sec_quads;
	r["section_quads_match"] = hv == hw;
	r["ms"] = (double)(Time::get_singleton()->get_ticks_usec() - t0) / 1000.0;
	return r;
}

PackedByteArray VoxelWorld::save_deltas() const {
	std::vector<uint8_t> v = w->save_deltas();
	PackedByteArray a;
	a.resize((int64_t)v.size());
	if (!v.empty()) memcpy(a.ptrw(), v.data(), v.size());
	return a;
}

bool VoxelWorld::load_deltas(const PackedByteArray &d) { return w->load_deltas(d.ptr(), (size_t)d.size()); }

void VoxelWorld::configure_streaming(int height_voxels, int mesh_radius, int collision_radius, int threads) {
	w->height_sections = MAX(1, (height_voxels + vw::SEC - 1) / vw::SEC);
	w->mesh_radius = MAX(0, mesh_radius);
	w->collision_radius = MAX(0, collision_radius);
	w->start_streaming(threads > 0 ? threads : (int)MAX(1u, MIN(std::thread::hardware_concurrency() / 2, 8u)));
}

void VoxelWorld::set_terrain_heightfield(int seed, float base, float amp, float period, const PackedInt32Array &mats) {
	auto t = std::make_shared<vw::HeightfieldTerrain>();
	t->seed = seed; t->base = base; t->amp = amp; t->period = period;
	// materials: [grass, dirt, stone, tuft] or [grass, n, dirt, n, stone, n, tuft, n] (n consecutive shade ids)
	if (mats.size() >= 8) {
		t->grass = (uint16_t)mats[0]; t->grass_n = (uint16_t)MAX(1, (int)mats[1]);
		t->dirt = (uint16_t)mats[2]; t->dirt_n = (uint16_t)MAX(1, (int)mats[3]);
		t->stone = (uint16_t)mats[4]; t->stone_n = (uint16_t)MAX(1, (int)mats[5]);
		t->tuft = (uint16_t)mats[6]; t->tuft_n = (uint16_t)MAX(1, (int)mats[7]);
	} else if (mats.size() >= 4) {
		t->grass = (uint16_t)mats[0]; t->dirt = (uint16_t)mats[1]; t->stone = (uint16_t)mats[2]; t->tuft = (uint16_t)mats[3];
	}
	w->terrain = t;
}

void VoxelWorld::set_terrain_structures(float rate, int wall_mat, int glow_mat) {
	auto t = std::dynamic_pointer_cast<vw::HeightfieldTerrain>(w->terrain);
	ERR_FAIL_COND_MSG(!t, "set_terrain_heightfield first");
	t->wall_rate = rate; t->wall = (uint16_t)wall_mat; t->wall_glow = (uint16_t)glow_mat;
}

Array VoxelWorld::poll(int budget_usec, int max_items) {
	Array out;
	uint64_t t0 = Time::get_singleton()->get_ticks_usec();
	vw::Output o;
	int n = 0;
	while (n < max_items && w->drain(o)) {
		Dictionary d;
		d["section"] = Vector3i(o.sx, o.sy, o.sz);
		switch (o.op) {
			case vw::Output::MESH:
				d["op"] = "mesh";
				d["mesh"] = o.mesh && !o.mesh->empty() ? Variant(make_mesh(*o.mesh)) : Variant();
				break;
			case vw::Output::COLLISION:
				d["op"] = "collision";
				d["faces"] = packed_from<PackedVector3Array, Vector3>(*o.faces, o.faces->size() / 3);
				break;
			case vw::Output::EVICT: d["op"] = "evict"; break;
			default: d["op"] = "collision_off"; break;
		}
		out.push_back(d);
		n++;
		if ((int64_t)(Time::get_singleton()->get_ticks_usec() - t0) >= budget_usec) break;
	}
	return out;
}

Dictionary VoxelWorld::get_stats() const {
	vw::Stats s = w->stats();
	Dictionary d;
	d["sections"] = s.sections;
	d["columns"] = s.columns;
	d["bricks_uniform"] = s.bricks[0];
	d["bricks_pal4"] = s.bricks[1];
	d["bricks_pal8"] = s.bricks[2];
	d["bricks_dense"] = s.bricks[3];
	d["voxel_bytes"] = s.voxel_bytes;
	d["section_bytes"] = s.section_bytes;
	d["occ_arrays"] = s.occ_arrays;
	d["sky_arrays"] = s.sky_arrays;
	d["delta_entries"] = s.delta_entries;
	d["jobs_gen"] = w->c_gen.load();
	d["jobs_sky"] = w->c_sky.load();
	d["jobs_mesh"] = w->c_mesh.load();
	d["jobs_collision"] = w->c_coll.load();
	d["gen_ms"] = w->t_gen_us.load() / 1000.0;
	d["sky_ms"] = w->t_sky_us.load() / 1000.0;
	d["mesh_ms"] = w->t_mesh_us.load() / 1000.0;
	d["collision_ms"] = w->t_coll_us.load() / 1000.0;
	return d;
}

PackedFloat32Array VoxelWorld::take_mesh_times() {
	PackedFloat32Array a;
	std::lock_guard<std::mutex> lk(w->mesh_ms_m);
	a.resize((int64_t)w->mesh_ms.size());
	for (size_t i = 0; i < w->mesh_ms.size(); i++) a.set((int64_t)i, w->mesh_ms[i]);
	w->mesh_ms.clear();
	return a;
}

void VoxelWorld::set_focus_points(const PackedVector3Array &pts) {
	std::vector<std::array<int, 3>> v;
	for (int64_t i = 0; i < pts.size(); i++) {
		Vector3 p = pts[i];
		v.push_back({ (int)Math::floor(p.x), (int)Math::floor(p.y), (int)Math::floor(p.z) });
	}
	w->set_focus_points(v);
}

// A dense window of the world as a VoxelVolume (for MatterSim.set_target / import_volume, VoxelLiquid, builders and
// VoxelMover), with a local palette: ids[local] = global id. At most 255 distinct materials in the window.
Dictionary VoxelWorld::extract_volume(const Vector3i &origin, const Vector3i &size) const {
	Dictionary r;
	ERR_FAIL_COND_V(size.x < 1 || size.y < 1 || size.z < 1, r);
	vw::Padded P;
	{
		std::shared_lock<std::shared_mutex> lk(w->mtx);
		w->fill_padded(origin.x, origin.y, origin.z, size.x, size.y, size.z, P);
	}
	std::vector<int> local(65536, -1);
	PackedInt32Array ids;
	ids.push_back(0);
	local[0] = 0;
	Ref<VoxelVolume> vol;
	vol.instantiate();
	vol->create(size);
	// fill_padded is x-fastest within z within y, like VoxelVolume
	for (size_t i = 0; i < P.v.size(); i++) {
		uint16_t g = P.v[i];
		int l = local[g];
		if (l < 0) {
			ERR_FAIL_COND_V_MSG(ids.size() >= 256, Dictionary(), "VoxelWorld.extract_volume: more than 255 materials in the window.");
			l = (int)ids.size();
			local[g] = l;
			ids.push_back(g);
			const vw::Material &m = w->mats[g];
			vol->set_palette_entry(l, Color(m.r, m.g, m.b, m.a), m.sway, m.glow);
			vol->palette[l].surface = m.surface;
		}
		vol->vox[i] = (uint8_t)l;
	}
	r["volume"] = vol;
	r["ids"] = ids;
	return r;
}

// Writes a (possibly edited) window back through set_voxel, so edits are logged as save/network deltas, sky is
// updated on change and the affected sections are remeshed. Returns the number of voxels that changed.
int VoxelWorld::write_back_volume(const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &ids) {
	ERR_FAIL_COND_V(vol.is_null() || vol->vox.empty(), 0);
	int changed = 0;
	const Vector3i s = vol->size;
	for (int y = 0; y < s.y; y++)
		for (int z = 0; z < s.z; z++)
			for (int x = 0; x < s.x; x++) {
				uint8_t l = vol->vox[vol->idx(x, y, z)];
				int g = l < ids.size() ? ids[l] : 0;
				int gx = origin.x + x, gy = origin.y + y, gz = origin.z + z;
				if (w->get_voxel(gx, gy, gz) == (uint16_t)g) continue;
				w->set_voxel(gx, gy, gz, (uint16_t)g);
				changed++;
			}
	return changed;
}

int VoxelWorld::get_column_top(int x, int z) const {
	int top = w->bounded ? w->bmax[1] - 1 : w->height_sections * vw::SEC - 1;
	int bot = w->bounded ? w->bmin[1] : 0;
	for (int y = top; y >= bot; y--)
		if (w->get_voxel(x, y, z) != 0) return y;
	return -1;
}

void VoxelWorld::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_material", "id", "color", "sway", "glow", "surface"), &VoxelWorld::set_material);
	ClassDB::bind_method(D_METHOD("register_volume_palette", "volume", "dedupe"), &VoxelWorld::register_volume_palette, DEFVAL(true));
	ClassDB::bind_method(D_METHOD("get_material_count"), &VoxelWorld::get_material_count);
	ClassDB::bind_method(D_METHOD("set_mesh_params", "scale", "offset"), &VoxelWorld::set_mesh_params);
	ClassDB::bind_method(D_METHOD("import_volume", "volume", "origin", "id_map"), &VoxelWorld::import_volume, DEFVAL(PackedInt32Array()));
	ClassDB::bind_method(D_METHOD("bake_all_sky", "threads"), &VoxelWorld::bake_all_sky, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("build_all_meshes", "threads"), &VoxelWorld::build_all_meshes, DEFVAL(8));
	ClassDB::bind_method(D_METHOD("build_section_mesh", "section"), &VoxelWorld::build_section_mesh);
	ClassDB::bind_method(D_METHOD("build_section_collision", "section"), &VoxelWorld::build_section_collision);
	ClassDB::bind_method(D_METHOD("build_mesh_like_volume", "from", "to"), &VoxelWorld::build_mesh_like_volume);
	ClassDB::bind_method(D_METHOD("compare_with_volume", "volume", "chunk", "scale", "offset"), &VoxelWorld::compare_with_volume);
	ClassDB::bind_method(D_METHOD("set_legacy_collision_winding", "on"), &VoxelWorld::set_legacy_collision_winding);
	ClassDB::bind_method(D_METHOD("get_voxel", "x", "y", "z"), &VoxelWorld::get_voxel);
	ClassDB::bind_method(D_METHOD("set_voxel", "x", "y", "z", "id"), &VoxelWorld::set_voxel);
	ClassDB::bind_method(D_METHOD("process_sky", "budget_usec"), &VoxelWorld::process_sky);
	ClassDB::bind_method(D_METHOD("sky_pending"), &VoxelWorld::sky_pending);
	ClassDB::bind_method(D_METHOD("save_deltas"), &VoxelWorld::save_deltas);
	ClassDB::bind_method(D_METHOD("load_deltas", "data"), &VoxelWorld::load_deltas);
	ClassDB::bind_method(D_METHOD("configure_streaming", "height_voxels", "mesh_radius", "collision_radius", "threads"), &VoxelWorld::configure_streaming, DEFVAL(0));
	ClassDB::bind_method(D_METHOD("set_terrain_heightfield", "seed", "base", "amp", "period", "materials"), &VoxelWorld::set_terrain_heightfield);
	ClassDB::bind_method(D_METHOD("set_terrain_structures", "rate", "wall_material", "glow_material"), &VoxelWorld::set_terrain_structures);
	ClassDB::bind_method(D_METHOD("set_focus", "voxel_pos"), &VoxelWorld::set_focus);
	ClassDB::bind_method(D_METHOD("set_actor", "id", "voxel_pos"), &VoxelWorld::set_actor);
	ClassDB::bind_method(D_METHOD("remove_actor", "id"), &VoxelWorld::remove_actor);
	ClassDB::bind_method(D_METHOD("set_focus_points", "voxel_positions"), &VoxelWorld::set_focus_points);
	ClassDB::bind_method(D_METHOD("get_focus_count"), &VoxelWorld::get_focus_count);
	ClassDB::bind_method(D_METHOD("extract_volume", "origin", "size"), &VoxelWorld::extract_volume);
	ClassDB::bind_method(D_METHOD("write_back_volume", "volume", "origin", "ids"), &VoxelWorld::write_back_volume);
	ClassDB::bind_method(D_METHOD("get_column_top", "x", "z"), &VoxelWorld::get_column_top);
	ClassDB::bind_method(D_METHOD("update"), &VoxelWorld::update);
	ClassDB::bind_method(D_METHOD("poll", "budget_usec", "max_items"), &VoxelWorld::poll, DEFVAL(64));
	ClassDB::bind_method(D_METHOD("jobs_inflight"), &VoxelWorld::jobs_inflight);
	ClassDB::bind_method(D_METHOD("outputs_pending"), &VoxelWorld::outputs_pending);
	ClassDB::bind_method(D_METHOD("get_stats"), &VoxelWorld::get_stats);
	ClassDB::bind_method(D_METHOD("take_mesh_times"), &VoxelWorld::take_mesh_times);
}
