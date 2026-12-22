// VoxelNav: Godot wrapper over nav::Graph. See voxel_nav.h and docs/NAV.md.
#include "voxel_nav.h"

#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <atomic>
#include <climits>
#include <cmath>
#include <thread>
#include "../thread_start.h"

using namespace godot;

void VoxelNav::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "from", "to", "body"), &VoxelNav::setup, DEFVAL(Dictionary()));
	ClassDB::bind_method(D_METHOD("set_non_walkable_materials", "ids"), &VoxelNav::set_non_walkable_materials);
	ClassDB::bind_method(D_METHOD("load_volume", "volume", "from", "to", "offset"), &VoxelNav::load_volume, DEFVAL(Vector3i()));
	ClassDB::bind_method(D_METHOD("load_world", "world", "from", "to"), &VoxelNav::load_world);
	ClassDB::bind_method(D_METHOD("build", "threads"), &VoxelNav::build, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("update_volume", "volume", "from", "to", "offset", "threads"), &VoxelNav::update_volume, DEFVAL(Vector3i()), DEFVAL(1));
	ClassDB::bind_method(D_METHOD("update_world", "world", "from", "to", "threads"), &VoxelNav::update_world, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("set_solid", "voxel", "solid"), &VoxelNav::set_solid);
	ClassDB::bind_method(D_METHOD("set_nostand", "voxel", "nostand"), &VoxelNav::set_nostand);
	ClassDB::bind_method(D_METHOD("add_no_stand_box", "from", "to", "threads"), &VoxelNav::add_no_stand_box, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("rebuild_box", "from", "to", "threads"), &VoxelNav::rebuild_box, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("add_door", "id", "from", "to", "state", "key"), &VoxelNav::add_door, DEFVAL(0), DEFVAL(0));
	ClassDB::bind_method(D_METHOD("set_door_state", "id", "state"), &VoxelNav::set_door_state);
	ClassDB::bind_method(D_METHOD("get_door_state", "id"), &VoxelNav::get_door_state);
	ClassDB::bind_method(D_METHOD("remove_door", "id"), &VoxelNav::remove_door);
	ClassDB::bind_method(D_METHOD("remove_doors_in_box", "from", "to", "threads"), &VoxelNav::remove_doors_in_box, DEFVAL(1));
	ClassDB::bind_method(D_METHOD("add_stair", "id", "from", "to"), &VoxelNav::add_stair);
	ClassDB::bind_method(D_METHOD("remove_stair", "id"), &VoxelNav::remove_stair);
	ClassDB::bind_method(D_METHOD("add_ladder", "id", "bottom", "top"), &VoxelNav::add_ladder);
	ClassDB::bind_method(D_METHOD("remove_ladder", "id"), &VoxelNav::remove_ladder);
	ClassDB::bind_method(D_METHOD("get_ladder", "id"), &VoxelNav::get_ladder);
	ClassDB::bind_method(D_METHOD("find_path", "from", "to", "agent"), &VoxelNav::find_path, DEFVAL(Dictionary()));
	ClassDB::bind_method(D_METHOD("find_paths", "from", "to", "agent", "threads"), &VoxelNav::find_paths, DEFVAL(Dictionary()), DEFVAL(1));
	ClassDB::bind_method(D_METHOD("is_stand", "voxel"), &VoxelNav::is_stand);
	ClassDB::bind_method(D_METHOD("nearest_stand", "point", "snap_r"), &VoxelNav::nearest_stand, DEFVAL(6));
	ClassDB::bind_method(D_METHOD("flood", "from", "agent"), &VoxelNav::flood, DEFVAL(Dictionary()));
	ClassDB::bind_method(D_METHOD("capsule_clear", "feet"), &VoxelNav::capsule_clear);
	ClassDB::bind_method(D_METHOD("get_stats"), &VoxelNav::get_stats);
	ClassDB::bind_method(D_METHOD("get_graph_hash"), &VoxelNav::get_graph_hash);
	ClassDB::bind_method(D_METHOD("set_fault", "fault"), &VoxelNav::set_fault);
	BIND_CONSTANT(OPEN);
	BIND_CONSTANT(CLOSED);
	BIND_CONSTANT(LOCKED);
}

void VoxelNav::setup(const Vector3i &from, const Vector3i &to, const Dictionary &body) {
	nav::Body b;
	b.radius = (float)body.get("radius", b.radius);
	b.height = (int)body.get("height", b.height);
	b.step = (int)body.get("step", b.step);
	b.max_drop = (int)body.get("max_drop", b.max_drop);
	b.slope = (float)body.get("slope", b.slope);
	b.look = (int)body.get("look", b.look);
	b.margin = (float)body.get("margin", b.margin);
	g.init({ from.x, from.y, from.z, to.x, to.y, to.z }, b);
}

void VoxelNav::set_non_walkable_materials(const PackedInt32Array &ids) {
	std::lock_guard<std::mutex> lk(mat_mtx);
	non_walkable.clear();
	int max_id = -1;
	for (int i = 0; i < ids.size(); i++) {
		const int id = ids[i];
		if (id >= 0 && id < 65536 && id > max_id) max_id = id;
	}
	if (max_id < 0) return;
	non_walkable.assign((size_t)max_id + 1, 0);
	for (int i = 0; i < ids.size(); i++) {
		const int id = ids[i];
		if (id >= 0 && id <= max_id) non_walkable[id] = 1;
	}
}

nav::SolidFn VoxelNav::make_volume_reader(const VoxelVolume *v, const Vector3i &off) const {
	uint8_t flags[256];
	std::vector<uint8_t> nw_snap;
	{
		std::lock_guard<std::mutex> lk(mat_mtx);
		nw_snap = non_walkable;
	}
	for (int i = 0; i < 256; i++) {
		uint8_t fl = (i != 0 && v->palette[i].sway <= 0.0f) ? nav::VOX_SOLID : 0;
		if ((size_t)i < nw_snap.size() && nw_snap[i]) fl |= nav::VOX_NOSTAND;
		flags[i] = fl;
	}
	std::array<uint8_t, 256> tab;
	for (int i = 0; i < 256; i++) tab[i] = flags[i];
	return [v, off, tab](const nav::Box &c, std::vector<uint8_t> &out) {
		const int bx = c.x1 - c.x0, bz = c.z1 - c.z0;
		for (int y = c.y0; y < c.y1; y++)
			for (int z = c.z0; z < c.z1; z++)
				for (int x = c.x0; x < c.x1; x++) {
					const int vx = x - off.x, vy = y - off.y, vz = z - off.z;
					uint8_t s = 0;
					if (v->inside(vx, vy, vz)) s = tab[v->vox[v->idx(vx, vy, vz)]];
					out[(size_t)(x - c.x0) + (size_t)bx * ((z - c.z0) + (size_t)bz * (y - c.y0))] = s;
				}
	};
}

nav::SolidFn VoxelNav::make_world_reader(vw::World *w) const {
	std::vector<uint8_t> nw_snap;
	{
		std::lock_guard<std::mutex> lk(mat_mtx);
		nw_snap = non_walkable;
	}
	return [w, nw_snap](const nav::Box &c, std::vector<uint8_t> &out) {
		vw::Padded P;
		const int bx = c.x1 - c.x0, bz = c.z1 - c.z0;
		// Keep ReadGuard held across BOTH fill_padded and solid_tab lookup (thread-safe).
		vw::World::ReadGuard rg(*w);
		w->fill_padded(c.x0, c.y0, c.z0, c.x1 - c.x0, c.y1 - c.y0, c.z1 - c.z0, P);
		const size_t st_sz = w->solid_tab.size();
		const size_t nw_sz = nw_snap.size();
		for (int y = c.y0; y < c.y1; y++)
			for (int z = c.z0; z < c.z1; z++)
				for (int x = c.x0; x < c.x1; x++) {
					const uint16_t id = P.at(x, y, z);
					uint8_t fl = (id < st_sz && w->solid_tab[id]) ? nav::VOX_SOLID : 0;
					if (id < nw_sz && nw_snap[id]) fl |= nav::VOX_NOSTAND;
					out[(size_t)(x - c.x0) + (size_t)bx * ((z - c.z0) + (size_t)bz * (y - c.y0))] = fl;
				}
	};
}

void VoxelNav::load_volume(const Ref<VoxelVolume> &vol, const Vector3i &from, const Vector3i &to, const Vector3i &off) {
	ERR_FAIL_COND(vol.is_null());
	const nav::Box b{ from.x + off.x, from.y + off.y, from.z + off.z, to.x + off.x, to.y + off.y, to.z + off.z };
	g.load(make_volume_reader(vol.ptr(), off), b);
}

void VoxelNav::load_world(const Ref<VoxelWorld> &world, const Vector3i &from, const Vector3i &to) {
	ERR_FAIL_COND(world.is_null());
	vw::World *w = world->w.get();
	ERR_FAIL_COND(w == nullptr);
	g.load(make_world_reader(w), { from.x, from.y, from.z, to.x, to.y, to.z });
}

void VoxelNav::build(int threads) { g.build_all(threads); }

void VoxelNav::update_volume(const Ref<VoxelVolume> &vol, const Vector3i &from, const Vector3i &to, const Vector3i &off, int threads) {
	ERR_FAIL_COND(vol.is_null());
	const nav::Box b{ from.x + off.x, from.y + off.y, from.z + off.z, to.x + off.x, to.y + off.y, to.z + off.z };
	g.update_from(make_volume_reader(vol.ptr(), off), b, threads);
}

void VoxelNav::update_world(const Ref<VoxelWorld> &world, const Vector3i &from, const Vector3i &to, int threads) {
	ERR_FAIL_COND(world.is_null());
	vw::World *w = world->w.get();
	ERR_FAIL_COND(w == nullptr);
	g.update_from(make_world_reader(w), { from.x, from.y, from.z, to.x, to.y, to.z }, threads);
}

Dictionary VoxelNav::get_ladder(int id) const {
	Dictionary d;
	nav::Ladder l;
	if (g.get_ladder(id, l)) {
		d["valid"] = l.valid;
		d["why"] = String(l.why.c_str());
	} else {
		d["valid"] = false;
		d["why"] = String("ladder not found");
	}
	return d;
}

nav::Caps VoxelNav::caps_of(const Dictionary &a) {
	nav::Caps c;
	c.open_doors = (bool)a.get("open_doors", c.open_doors);
	c.climb = (bool)a.get("climb", c.climb);
	c.smooth = (bool)a.get("smooth", c.smooth);
	c.door_cost = std::max(0, (int)a.get("door_cost", c.door_cost));
	c.max_expand = std::max(0, (int)a.get("max_expand", c.max_expand));
	const PackedInt32Array k = a.get("keys", PackedInt32Array());
	for (int i = 0; i < k.size(); i++) c.keys.push_back(k[i]);
	return c;
}

static const char *kind_name(uint8_t k) { return k == nav::LK_STAIR ? "stair" : k == nav::LK_LADDER ? "ladder" : "door"; }

Dictionary VoxelNav::result_dict(const nav::PathResult &r) const {
	Dictionary d;
	d["ok"] = r.ok;
	d["partial"] = r.partial;
	d["why"] = String(r.why.c_str());
	std::vector<std::array<float, 3>> cpts, rpts;
	g.stand_points(r.cells, cpts);
	g.stand_points(r.raw, rpts);
	PackedVector3Array pts, raw;
	pts.resize((int64_t)cpts.size());
	for (size_t i = 0; i < cpts.size(); i++) pts.set((int64_t)i, Vector3(cpts[i][0], cpts[i][1], cpts[i][2]));
	raw.resize((int64_t)rpts.size());
	for (size_t i = 0; i < rpts.size(); i++) raw.set((int64_t)i, Vector3(rpts[i][0], rpts[i][1], rpts[i][2]));
	d["points"] = pts;
	d["raw_points"] = raw;
	Array links;
	for (const nav::PathLink &l : r.links) {
		Dictionary e;
		e["kind"] = String(kind_name(l.kind));
		e["id"] = l.id;
		e["from"] = l.from;
		e["to"] = l.to;
		links.push_back(e);
	}
	d["links"] = links;
	d["cost"] = r.cost;
	d["expanded"] = r.expanded;
	return d;
}

Dictionary VoxelNav::find_path(const Vector3 &from, const Vector3 &to, const Dictionary &agent) const {
	return result_dict(g.find_path(from.x, from.y, from.z, to.x, to.y, to.z, caps_of(agent)));
}

Array VoxelNav::find_paths(const PackedVector3Array &from, const PackedVector3Array &to, const Dictionary &agent, int threads) const {
	const int n = (int)std::min(from.size(), to.size());
	const nav::Caps caps = caps_of(agent);
	std::vector<nav::PathResult> res(n);
	std::vector<Vector3> f(n), t(n);
	for (int i = 0; i < n; i++) { f[i] = from[i]; t[i] = to[i]; }
	std::atomic<int> next{ 0 };
	auto work = [&]() {
		for (;;) {
			const int i = next.fetch_add(1);
			if (i >= n) break;
			res[i] = g.find_path(f[i].x, f[i].y, f[i].z, t[i].x, t[i].y, t[i].z, caps);
		}
	};
	threads = std::max(1, std::min(threads, 32));
	std::vector<std::thread> th;
	realm::start_workers(th, threads - 1, work);
	work();
	for (auto &x : th) x.join();
	Array out;
	for (int i = 0; i < n; i++) out.push_back(result_dict(res[i]));
	return out;
}

bool VoxelNav::is_stand(const Vector3i &p) const {
	return g.is_stand(p.x, p.y, p.z);
}

Vector3i VoxelNav::nearest_stand(const Vector3 &p, int snap_r) const {
	const uint32_t n = g.nearest_node(p.x, p.y, p.z, snap_r);
	int x, y, z;
	if (n == nav::NONE32 || !g.node_pos(n, x, y, z)) return Vector3i(INT_MIN, INT_MIN, INT_MIN);
	return Vector3i(x, y, z);
}

PackedVector3Array VoxelNav::flood(const Vector3 &from, const Dictionary &agent) const {
	const auto pts = g.flood_points(from.x, from.y, from.z, caps_of(agent));
	std::vector<std::array<float, 3>> fpts;
	g.stand_points(pts, fpts);
	PackedVector3Array out;
	out.resize((int64_t)fpts.size());
	for (size_t i = 0; i < fpts.size(); i++)
		out.set((int64_t)i, Vector3(fpts[i][0], fpts[i][1], fpts[i][2]));
	return out;
}

bool VoxelNav::capsule_clear(const Vector3 &p) const {
	return g.capsule_clear(p.x, p.y, p.z);
}

Dictionary VoxelNav::get_stats() const {
	const nav::Stats s = g.stats();
	Dictionary d;
	d["nodes"] = s.nodes;
	d["edges"] = s.edges;
	d["tiles"] = s.tiles;
	d["columns"] = s.columns;
	d["ladders_valid"] = s.ladders_valid;
	d["build_ms"] = s.build_ms;
	return d;
}
