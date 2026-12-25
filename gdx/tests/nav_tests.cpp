// Native C++ test & benchmark suite for nav_core (M3 Track NAV, docs/NAV.md).
// Covers: ref_stand parity, capsule path validity + swept smoothing check, stair/ladder/door links,
// coverage, determinism (1 vs 4 build threads, 1 vs 4 query threads, multi-agent), incremental dirty-box
// rebuild == full rebuild (burned door, collapsed floor, tile-boundary slope), VoxelWorld integration,
// negative controls for every gate, and p50/p95 perf benchmarks (64^3 build, dirty box, 100 m queries).
#include "nav/nav_core.h"
#include "world/vw_core.h"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <functional>
#include <iostream>
#include <limits>
#include <numeric>
#include <string>
#include <thread>
#include <vector>

using namespace nav;

namespace {

int g_pass = 0;
int g_fail = 0;

void check(bool cond, const char *name, const std::string &detail = "") {
	if (cond) {
		g_pass++;
		std::printf("[PASS] %s%s%s\n", name, detail.empty() ? "" : " — ", detail.c_str());
	} else {
		g_fail++;
		std::printf("[FAIL] %s%s%s\n", name, detail.empty() ? "" : " — ", detail.c_str());
	}
}

struct Grid {
	int nx, ny, nz;
	std::vector<uint8_t> v;
	Grid(int x, int y, int z) : nx(x), ny(y), nz(z), v((size_t)x * y * z, 0) {}
	bool inside(int x, int y, int z) const { return x >= 0 && y >= 0 && z >= 0 && x < nx && y < ny && z < nz; }
	uint8_t get(int x, int y, int z) const { return inside(x, y, z) ? v[(size_t)x + (size_t)nx * ((size_t)z + (size_t)nz * (size_t)y)] : 0; }
	void set(int x, int y, int z, uint8_t s) {
		if (inside(x, y, z)) v[(size_t)x + (size_t)nx * ((size_t)z + (size_t)nz * (size_t)y)] = s;
	}
	void fill(int x0, int y0, int z0, int x1, int y1, int z1, uint8_t s) {
		for (int y = std::max(0, y0); y < std::min(ny, y1); y++)
			for (int z = std::max(0, z0); z < std::min(nz, z1); z++)
				for (int x = std::max(0, x0); x < std::min(nx, x1); x++)
					set(x, y, z, s);
	}
	SolidFn reader() const {
		return [this](const Box &b, std::vector<uint8_t> &out) {
			const int bx = b.x1 - b.x0, bz = b.z1 - b.z0;
			for (int y = b.y0; y < b.y1; y++)
				for (int z = b.z0; z < b.z1; z++)
					for (int x = b.x0; x < b.x1; x++)
						out[(size_t)(x - b.x0) + (size_t)bx * ((size_t)(z - b.z0) + (size_t)bz * (size_t)(y - b.y0))] = get(x, y, z);
		};
	}
};

// Independent continuous capsule check at point (px, py, pz) against effective solidity (doors clear).
bool independent_capsule_clear(const Graph &G, float px, float py, float pz) {
	const Body &b = G.body;
	const Box &reg = G.region();
	const int y = (int)std::floor(py + 0.01f);
	const int cx = (int)std::floor(px), cz = (int)std::floor(pz);
	if (cx < reg.x0 || cx >= reg.x1 || cz < reg.z0 || cz >= reg.z1) return false;
	for (int k = 0; k < b.height; k++)
		if (G.solid(cx, y + k, cz)) return false;
	const int rr = (int)std::ceil(b.radius) + 1;
	for (int dz = -rr; dz <= rr; dz++)
		for (int dx = -rr; dx <= rr; dx++) {
			const int qx = cx + dx, qz = cz + dz;
			const float ex = std::max({ (float)qx - px, 0.0f, px - (float)(qx + 1) });
			const float ez = std::max({ (float)qz - pz, 0.0f, pz - (float)(qz + 1) });
			if (ex * ex + ez * ez >= b.radius * b.radius) continue;
			if (qx < reg.x0 || qx >= reg.x1 || qz < reg.z0 || qz >= reg.z1) return false;
			for (int k = b.step; k < b.height; k++)
				if (G.solid(qx, y + k, qz)) return false;
		}
	return true;
}

// Independent path validator: checks every raw step against ref_stand, step/drop limits, no corner-cutting,
// and densely samples every smoothed segment (except ladder transitions) for continuous capsule clearance.
bool validate_path(const Graph &G, const PathResult &P, const Caps &caps, std::string &why) {
	if (!P.ok || P.raw.empty() || P.cells.empty()) { why = "not ok or empty"; return false; }
	auto solid_fn = [&](int x, int y, int z) -> bool {
		const Box &r = G.region();
		if (x < r.x0 || x >= r.x1 || z < r.z0 || z >= r.z1) return true;
		if (y < r.y0) return true;
		if (y >= r.y1) return false;
		return G.solid(x, y, z);
	};
	for (size_t i = 0; i < P.raw.size(); i++) {
		const auto &c = P.raw[i];
		if (!ref_stand(solid_fn, G.body, c[0], c[1], c[2])) {
			why = "raw step " + std::to_string(i) + " fails ref_stand at (" + std::to_string(c[0]) + "," + std::to_string(c[1]) + "," + std::to_string(c[2]) + ")";
			return false;
		}
	}
	for (size_t i = 0; i + 1 < P.raw.size(); i++) {
		const auto &a = P.raw[i], &b = P.raw[i + 1];
		const int dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2];
		const int d = dir_of(dx, dz);
		if (d < 0) {
			// Must be a valid ladder link
			bool is_ladder = false;
			for (const auto &L : P.raw_links)
				if (L.kind == LK_LADDER && L.from == (int)i && L.to == (int)i + 1) is_ladder = true;
			if (!is_ladder) { why = "non-adjacent non-ladder raw jump at " + std::to_string(i); return false; }
			continue;
		}
		if (dy > G.body.step || dy < -G.body.max_drop) {
			why = "illegal vertical step dy=" + std::to_string(dy) + " at " + std::to_string(i);
			return false;
		}
		if (d >= 4) {
			// Independent diagonal corner-cut check: both orthogonal neighbours must have valid ref_stand within step
			auto has_ortho = [&](int ox, int oz) -> bool {
				const int lo = std::max(a[1], b[1]) - G.body.step;
				const int hi = std::min(a[1], b[1]) + G.body.step;
				for (int y = lo; y <= hi; y++)
					if (ref_stand(solid_fn, G.body, ox, y, oz)) return true;
				return false;
			};
			if (!has_ortho(a[0] + dx, a[2]) || !has_ortho(a[0], a[2] + dz)) {
				why = "diagonal corner-cutting at raw step " + std::to_string(i);
				return false;
			}
		}
	}
	// Check smoothed segments via dense continuous sampling + 3D vertical fidelity (no hill tunneling / valley floating)
	for (size_t i = 0; i + 1 < P.cells.size(); i++) {
		bool is_ladder = false;
		bool is_stair = false;
		for (const auto &L : P.links) {
			if (L.kind == LK_LADDER && L.from == (int)i && L.to == (int)i + 1) is_ladder = true;
			if (L.kind == LK_STAIR && (int)i >= L.from && (int)i + 1 <= L.to) is_stair = true;
		}
		if (is_ladder) continue;
		const auto &a = P.cells[i], &b = P.cells[i + 1];
		if (std::max(std::abs(b[0] - a[0]), std::abs(b[2] - a[2])) <= 1 && a[1] != b[1]) continue;
		const float ax = a[0] + 0.5f, az = a[2] + 0.5f, bx = b[0] + 0.5f, bz = b[2] + 0.5f;
		const float dist = std::hypot(bx - ax, bz - az);
		const int samples = std::max(2, (int)std::ceil(dist * 4.0f));
		const float max_below = (a[1] == b[1]) ? 1.5f : (is_stair ? 2.5f : 2.0f);
		const float max_above = (a[1] == b[1]) ? 1.5f : (is_stair ? 4.0f : 2.5f);
		for (int s = 0; s <= samples; s++) {
			const float t = (float)s / (float)samples;
			const float px = ax + t * (bx - ax);
			const float pz = az + t * (bz - az);
			const float py = (float)a[1] + t * (float)(b[1] - a[1]);
			const int cx = (int)std::floor(px), cz = (int)std::floor(pz);
			// Find nearest stand in column (cx, cz) around py (within +-step)
			bool found_stand = false;
			int best_y = (int)std::round(py);
			for (int dy = 0; dy <= G.body.step; dy++) {
				if (G.is_stand(cx, (int)std::round(py) + dy, cz)) { best_y = (int)std::round(py) + dy; found_stand = true; break; }
				if (dy > 0 && G.is_stand(cx, (int)std::round(py) - dy, cz)) { best_y = (int)std::round(py) - dy; found_stand = true; break; }
			}
			if (!found_stand && dist > 1.5f) {
				why = "smoothed segment " + std::to_string(i) + " deviates vertically/off-floor at (" + std::to_string(px) + "," + std::to_string(py) + "," + std::to_string(pz) + ")";
				return false;
			}
			if (dist > 1.5f && found_stand && (py < (float)best_y - max_below || py > (float)best_y + max_above)) {
				why = "smoothed segment " + std::to_string(i) + " 3D height error py=" + std::to_string(py) + " stand_y=" + std::to_string(best_y);
				return false;
			}
			if (!is_stair && !independent_capsule_clear(G, px, (float)best_y, pz)) {
				// On continuous sloped ramps, capsule is lifted on its rounded bottom: check lifted clearance too
				bool ok_slope = false;
				for (int l = 1; l <= SLOPE_LIFT; l++) {
					if (independent_capsule_clear(G, px, (float)(best_y + l), pz)) { ok_slope = true; break; }
				}
				if (!ok_slope) {
					why = "smoothed segment " + std::to_string(i) + " clips obstacle at (" + std::to_string(px) + "," + std::to_string(best_y) + "," + std::to_string(pz) + ")";
					return false;
				}
			}
		}
	}
	// Check link indices are in range of smoothed cells
	for (const auto &L : P.links) {
		if (L.from < 0 || L.to < L.from || L.to >= (int)P.cells.size()) {
			why = "link index out of range";
			return false;
		}
	}
	(void)caps;
	return true;
}

// Build a synthetic two-storey human-scale cottage with:
// - Ground floor y=1 (solid slab y=0), ceiling/upper deck at y=40 (solid y=40, upper floor stand y=41),
// - Boxed 16-wide straight staircase rising 4 every 5 voxels from ground y=1 to upper y=41 (10 risers, 50 voxels long),
// - Two ground doors (front door id=10 on south wall, side door id=11 on east wall),
// - Internal partition wall with a central doorway (id=12),
// - Enclosed sealed storage cupboard (no doorway) for coverage negative check,
// - Interior pillar for corner-cutting & smoothing checks,
// - Ladder shaft option on the west end.
struct CottageFixture {
	Grid g;
	Box front_door, side_door, inner_door, stair_box, sealed_room;
	std::array<int, 3> outside_front, hall_center, back_room, upper_landing, upper_far, sealed_pt;
	std::array<int, 3> ladder_bot, ladder_top;

	CottageFixture() : g(128, 96, 128) {
		// Ground slab across entire region
		g.fill(0, 0, 0, 128, 1, 128, 1);
		// Outer walls: x in [16, 112), z in [16, 112), y in [1, 80)
		// Thickness = 2 voxels
		g.fill(16, 1, 16, 112, 80, 18, 1);   // north wall
		g.fill(16, 1, 110, 112, 80, 112, 1); // south wall
		g.fill(16, 1, 16, 18, 80, 112, 1);   // west wall
		g.fill(110, 1, 16, 112, 80, 112, 1); // east wall
		// Roof cap at y=80
		g.fill(16, 80, 16, 112, 81, 112, 1);

		// Upper floor slab at y=40 (clear headroom ground = 39 >= 34, upper = 39 >= 34)
		g.fill(18, 40, 18, 110, 41, 110, 1);

		// Front door on south wall: x in [44, 58) (14 wide >= 12), y in [1, 35) (34 tall >= 32), z in [110, 112)
		front_door = { 44, 1, 110, 58, 35, 112 };
		g.fill(front_door.x0, front_door.y0, front_door.z0, front_door.x1, front_door.y1, front_door.z1, 0);

		// Side door on east wall: z in [78, 92) (14 wide), y in [1, 35), x in [110, 112)
		side_door = { 110, 1, 78, 112, 35, 92 };
		g.fill(side_door.x0, side_door.y0, side_door.z0, side_door.x1, side_door.y1, side_door.z1, 0);

		// Internal partition at z in [60, 62), x in [18, 110), ground floor y in [1, 40)
		g.fill(18, 1, 60, 110, 40, 62, 1);
		// Internal doorway: x in [50, 64) (14 wide), y in [1, 35), z in [60, 62)
		inner_door = { 50, 1, 60, 64, 35, 62 };
		g.fill(inner_door.x0, inner_door.y0, inner_door.z0, inner_door.x1, inner_door.y1, inner_door.z1, 0);

		// Interior stone pillar in front hall (x in [72, 78), z in [82, 88), y in [1, 40)) for smoothing/corner tests
		g.fill(72, 1, 82, 78, 40, 88, 1);

		// Enclosed sealed room on ground floor NW corner: x in [18, 32), z in [18, 34), walls at x=32..34 and z=34..36
		// Leaves a 12-voxel-wide approach (x=34..45) to the stair foot at x=46 (SCALE.md R3: >= 12 preferred).
		g.fill(32, 1, 18, 34, 40, 36, 1);
		g.fill(18, 1, 34, 34, 40, 36, 1);
		sealed_room = { 18, 1, 18, 32, 40, 34 };
		sealed_pt = { 25, 1, 26 };

		// Boxed straight staircase in back room along +X:
		// z in [24, 40) (16 wide), foot at x=46 (y=1), 10 risers of rise=4, going=5 -> x=46..95 reaches y=41
		// Cut stairwell through upper floor slab (y=40) over x in [44, 96), z in [24, 40) so headroom >= 39 everywhere
		g.fill(44, 40, 24, 96, 41, 40, 0);
		// Boxed stair side screens (S7) at z=23 and z=40 from y=1..41 along x in [46, 96)
		g.fill(46, 1, 23, 96, 41, 24, 1);
		g.fill(46, 1, 40, 96, 41, 41, 1);
		// Treads: step k = 1..10 at x in [46 + (k-1)*5, 46 + k*5), solid from y=1 to y=1 + k*4
		// Wait: step 1 at x=46..50 has floor top y=5 (solid 1..4), ..., step 10 at x=91..95 has floor top y=41 (solid 1..40), flush with upper slab at x=96!
		for (int k = 1; k <= 10; k++) {
			const int tx0 = 46 + (k - 1) * 5;
			const int tx1 = tx0 + 5;
			const int top_solid = k * 4;  // stand y = top_solid + 1
			g.fill(tx0, 1, 24, tx1, top_solid + 1, 40, 1);
		}
		// Upper balustrade along open stair well sides (z=23 and z=40, y=41..55, x=44..96) and west end (x=43, z=23..41)
		g.fill(44, 41, 23, 96, 55, 24, 1);
		g.fill(44, 41, 40, 96, 55, 41, 1);
		g.fill(43, 41, 23, 44, 55, 41, 1);
		stair_box = { 46, 1, 24, 96, 42, 40 };

		// Hatch opening for ladder test near SW interior: cut upper floor at x in [24, 38), z in [74, 88)
		g.fill(24, 40, 74, 38, 41, 88, 0);
		ladder_bot = { 31, 1, 81 };
		ladder_top = { 31, 41, 93 }; // stand on upper floor just south of the hatch (distance 12 <= 12)

		outside_front = { 51, 1, 120 };
		hall_center   = { 51, 1, 90 };
		back_room     = { 57, 1, 50 };
		upper_landing = { 102, 41, 32 };
		upper_far     = { 30, 41, 100 };
	}
};

double percentile(std::vector<double> v, double p) {
	if (v.empty()) return 0.0;
	std::sort(v.begin(), v.end());
	const size_t idx = std::min(v.size() - 1, (size_t)std::floor(p * (double)(v.size() - 1)));
	return v[idx];
}

// ---------------------------------------------------------------- tests

void test_ref_stand_parity_and_control() {
	CottageFixture F;
	Graph G;
	Body body;
	G.init({ 0, 0, 0, 128, 96, 128 }, body);
	G.load(F.g.reader(), G.region());
	G.build_all(1);

	auto solid_fn = [&](int x, int y, int z) -> bool {
		if (x < 0 || x >= 128 || z < 0 || z >= 128 || y < 0) return true;
		if (y >= 96) return false;
		return F.g.get(x, y, z) != 0;
	};
	int mismatches = 0, total_stands = 0, multi_layer_cols = 0;
	for (int z = 0; z < 128; z++)
		for (int x = 0; x < 128; x++) {
			int col_stands = 0;
			for (int y = 1; y < 96; y++) {
				const bool got = G.is_stand(x, y, z);
				const bool ref = ref_stand(solid_fn, body, x, y, z);
				if (got != ref) mismatches++;
				if (got) { total_stands++; col_stands++; }
			}
			if (col_stands >= 2) multi_layer_cols++;
		}
	check(mismatches == 0 && total_stands > 10000 && multi_layer_cols > 3000,
		"Stand parity vs ref_stand (multi-storey)",
		"mismatches=" + std::to_string(mismatches) + " stands=" + std::to_string(total_stands) + " multi_layer_cols=" + std::to_string(multi_layer_cols));

	// Negative control: fault = 2 disables capsule disc clearance
	Graph Gbad;
	Gbad.init({ 0, 0, 0, 128, 96, 128 }, body);
	Gbad.fault = 2;
	Gbad.load(F.g.reader(), Gbad.region());
	Gbad.build_all(1);
	int bad_mismatches = 0;
	for (int z = 0; z < 128; z += 2)
		for (int x = 0; x < 128; x += 2)
			for (int y = 1; y < 80; y += 2)
				if (Gbad.is_stand(x, y, z) != ref_stand(solid_fn, body, x, y, z)) bad_mismatches++;
	check(bad_mismatches > 100,
		"Control [fault=2 broken wall clearance]: ref_stand parity FAILS as expected",
		"mismatches=" + std::to_string(bad_mismatches));
}

void test_cottage_links_validity_and_coverage() {
	CottageFixture F;
	Graph G;
	Body body;
	G.init({ 0, 0, 0, 128, 96, 128 }, body);
	G.load(F.g.reader(), G.region());
	G.build_all(1);
	G.add_door(10, F.front_door, OPEN, 0);
	G.add_door(11, F.side_door, CLOSED, 0);
	G.add_door(12, F.inner_door, LOCKED, 7);
	G.add_stair(20, F.stair_box);

	// 1) Agent WITHOUT key: inner door (12) is LOCKED -> cannot reach upper floor
	Caps no_key;
	no_key.open_doors = true;
	no_key.climb = false;
	const PathResult blocked = G.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.upper_far[0], (float)F.upper_far[1], (float)F.upper_far[2], no_key);
	check(!blocked.ok && blocked.partial,
		"Locked internal door blocks agent without key (returns partial path)",
		"why=" + blocked.why + " partial_pts=" + std::to_string(blocked.cells.size()));

	// 2) Agent WITH key 7: crosses front door (10), inner door (12), climbs stairs (20) to upper_far!
	Caps with_key = no_key;
	with_key.keys = { 7 };
	const PathResult up = G.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.upper_far[0], (float)F.upper_far[1], (float)F.upper_far[2], with_key);
	std::string why;
	const bool up_valid = validate_path(G, up, with_key, why);
	bool has_d10 = false, has_d12 = false, has_s20 = false;
	for (const auto &L : up.links) {
		if (L.kind == LK_DOOR && L.id == 10) has_d10 = true;
		if (L.kind == LK_DOOR && L.id == 12) has_d12 = true;
		if (L.kind == LK_STAIR && L.id == 20) has_s20 = true;
	}
	check(up_valid && has_d10 && has_d12 && has_s20,
		"Multi-storey path validity (front door + keyed inner door + boxed stairs)",
		"raw=" + std::to_string(up.raw.size()) + " smooth=" + std::to_string(up.cells.size()) + " links=" + std::to_string(up.links.size()) + (up_valid ? "" : " err=" + why));

	// 3) Return trip down stairs
	const PathResult down = G.find_path((float)F.upper_far[0], (float)F.upper_far[1], (float)F.upper_far[2],
		(float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2], with_key);
	std::string why_dn;
	const bool dn_valid = validate_path(G, down, with_key, why_dn);
	bool dn_stair = false;
	for (const auto &L : down.links)
		if (L.kind == LK_STAIR && L.id == 20) dn_stair = true;
	check(dn_valid && dn_stair,
		"Multi-storey return path down stairs valid",
		"raw=" + std::to_string(down.raw.size()) + " smooth=" + std::to_string(down.cells.size()) + (dn_valid ? "" : " err=" + why_dn));

	// 4) Dynamic door toggle (no rebuild!): lock front door -> agent detours through side door (11)!
	const uint64_t h_before = G.hash();
	G.set_door_state(10, LOCKED);
	const uint64_t h_after = G.hash();
	const PathResult detour = G.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.hall_center[0], (float)F.hall_center[1], (float)F.hall_center[2], with_key);
	std::string why_det;
	const bool det_valid = validate_path(G, detour, with_key, why_det);
	bool uses_side = false, uses_front = false;
	for (const auto &L : detour.links) {
		if (L.kind == LK_DOOR && L.id == 11) uses_side = true;
		if (L.kind == LK_DOOR && L.id == 10) uses_front = true;
	}
	check(h_before == h_after && det_valid && uses_side && !uses_front,
		"Locked front door toggles dynamically (no rebuild) and forces detour via side door",
		"raw=" + std::to_string(detour.raw.size()) + " cost=" + std::to_string(detour.cost));

	// Agent who cannot open CLOSED doors is blocked from side door (11) too
	Caps cant_open = with_key;
	cant_open.open_doors = false;
	const PathResult closed_block = G.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.hall_center[0], (float)F.hall_center[1], (float)F.hall_center[2], cant_open);
	check(!closed_block.ok, "CLOSED door blocks agent with open_doors=false");

	G.set_door_state(10, OPEN);

	// 5) Ladder link: add valid ladder + test invalid blocked ladder
	G.add_ladder(30, F.ladder_bot[0], F.ladder_bot[1], F.ladder_bot[2], F.ladder_top[0], F.ladder_top[1], F.ladder_top[2]);
	bool lad_valid = false;
	for (const auto &L : G.ladders())
		if (L.alive && L.id == 30) lad_valid = L.valid;
	Caps climber;
	climber.open_doors = true;
	climber.climb = true; // no key for inner door 12, so MUST use ladder 30 to reach upper_far!
	const PathResult via_lad = G.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.upper_far[0], (float)F.upper_far[1], (float)F.upper_far[2], climber);
	std::string why_lad;
	const bool lad_path_ok = validate_path(G, via_lad, climber, why_lad);
	bool used_lad = false;
	for (const auto &L : via_lad.links)
		if (L.kind == LK_LADDER && L.id == 30) used_lad = true;
	check(lad_valid && lad_path_ok && used_lad,
		"Ladder link climbs to upper floor when stair route is locked",
		"raw=" + std::to_string(via_lad.raw.size()) + " smooth=" + std::to_string(via_lad.cells.size()) + (lad_path_ok ? "" : " err=" + why_lad));

	// Invalid ladder (solid floor slab blocks shaft at x=60, z=90)
	G.add_ladder(31, 60, 1, 90, 60, 41, 90);
	bool bad_lad_valid = true;
	std::string bad_lad_why;
	for (const auto &L : G.ladders())
		if (L.alive && L.id == 31) { bad_lad_valid = L.valid; bad_lad_why = L.why; }
	check(!bad_lad_valid && !bad_lad_why.empty(),
		"Blocked ladder shaft rejected with reason",
		"why=" + bad_lad_why);
	G.remove_ladder(31);
	G.remove_ladder(30);

	// 6) Coverage gate: flood from outside_front with key reaches 100% of non-enclosed floor stands (excluding roof top y>=80) and 0% of sealed room
	G.set_door_state(12, OPEN);
	const uint32_t start_n = G.nearest_node((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2]);
	const std::vector<uint32_t> reached = G.flood(start_n, with_key);
	std::vector<uint8_t> is_reached((size_t)G.node_count(), 0);
	for (uint32_t n : reached) is_reached[n] = 1;
	int open_total = 0, open_reached = 0, sealed_total = 0, sealed_reached = 0;
	for (uint32_t n = 0; n < (uint32_t)G.node_count(); n++) {
		int x, y, z;
		G.node_pos(n, x, y, z);
		if (y >= 80) continue; // exterior flat roof top (no access)
		if (F.sealed_room.contains(x, y, z)) {
			sealed_total++;
			if (is_reached[n]) sealed_reached++;
		} else {
			open_total++;
			if (is_reached[n]) open_reached++;
		}
	}
	check(open_total > 10000 && open_reached == open_total && sealed_total > 20 && sealed_reached == 0,
		"Coverage gate (100% non-enclosed walkable stands reachable from door, 0% sealed)",
		"open=" + std::to_string(open_reached) + "/" + std::to_string(open_total) +
		" sealed=" + std::to_string(sealed_reached) + "/" + std::to_string(sealed_total));

	// 7) Negative control [fault=6]: bypass segment_ok in smoother -> path clips pillar!
	Graph Gsmooth;
	Gsmooth.init({ 0, 0, 0, 128, 96, 128 }, body);
	Gsmooth.fault = 6;
	Gsmooth.load(F.g.reader(), Gsmooth.region());
	Gsmooth.build_all(1);
	// Route right past the interior pillar at x=[72,78), z=[82,88)
	const PathResult bad_sm = Gsmooth.find_path(64.0f, 1.0f, 85.0f, 86.0f, 1.0f, 85.0f, Caps{});
	std::string sm_why;
	const bool sm_valid = validate_path(Gsmooth, bad_sm, Caps{}, sm_why);
	check(!sm_valid,
		"Control [fault=6 broken smoother]: path validity FAILS as expected",
		sm_why);
}

void test_corner_cutting_and_slope_controls() {
	// Checkerboard wall corner test: two solid walls meeting diagonally so only a diagonal jump could squeeze through
	Grid g(48, 40, 48);
	g.fill(0, 0, 0, 48, 1, 48, 1);
	// Leave a 1-column diagonal pinch between two blocks (with R=4.5, we place walls leaving two diagonal stands
	// whose orthogonal neighbours are blocked by protruding pillars)
	// NW block: x in [0, 20), z in [0, 20); SE block: x in [29, 48), z in [29, 48)
	// Stands near (24, 1, 24):
	// Let's construct exact blocks so (24,24) and (25,25) are stands, while (25,24) and (24,25) are NOT stands:
	// disc has max |dx| = 4 -> (25, 24) checks x=29, z=24; (24, 25) checks x=20, z=25!
	// Wait: put a solid post at (29, 1..30, 20) -> blocks (25, 24) [dx=4, dz=-4? sqrt(3.5^2+3.5^2)=4.95 >= 4.5, no]
	// Put post at (29, 1..30, 24) -> dx=4, dz=0 (dist=3.5 < 4.5): blocks (25,24) AND (25,25) [dz=-1, ex=3.5, ez=0.5, d=3.53 < 4.5].
	// Instead, use a smaller body (radius=0.4, step=4, height=4) to construct a crisp 2-wall corner-cut pinch,
	// AND test a human-scale R=4.5 pinch!
	{
		Body small;
		small.radius = 0.4f;
		small.height = 6;
		small.step = 4;
		small.max_drop = 4;
		Grid gc(32, 16, 32);
		gc.fill(0, 0, 0, 32, 1, 32, 1);
		// Wall dividing x<16 and x>=16, except a diagonal slit between (15,15) and (16,16)
		gc.fill(15, 1, 0, 16, 10, 15, 1);   // x=15, z<15
		gc.fill(16, 1, 17, 17, 10, 32, 1);  // x=16, z>16
		gc.fill(16, 1, 15, 17, 10, 16, 1);  // (16,15) solid -> orthogonal blocker 1
		gc.fill(15, 1, 16, 16, 10, 17, 1);  // (15,16) solid -> orthogonal blocker 2
		// Also seal x=15,z>16 and x=16,z<15 so the ONLY way across is the diagonal (15,15) <-> (16,16)
		gc.fill(15, 1, 17, 16, 10, 32, 1);
		gc.fill(16, 1, 0, 17, 10, 15, 1);

		Graph Ggood, Gbad;
		Ggood.init({ 0, 0, 0, 32, 16, 32 }, small);
		Ggood.load(gc.reader(), Ggood.region());
		Ggood.build_all(1);
		const PathResult p_good = Ggood.find_path(8.0f, 1.0f, 8.0f, 24.0f, 1.0f, 24.0f, Caps{});

		Gbad.init({ 0, 0, 0, 32, 16, 32 }, small);
		Gbad.fault = 1; // allow diagonal corner cutting
		Gbad.load(gc.reader(), Gbad.region());
		Gbad.build_all(1);
		const PathResult p_bad = Gbad.find_path(8.0f, 1.0f, 8.0f, 24.0f, 1.0f, 24.0f, Caps{});
		std::string why;
		const bool bad_valid = validate_path(Gbad, p_bad, Caps{}, why);
		check(!p_good.ok && p_bad.ok && !bad_valid,
			"No diagonal corner-cutting + Control [fault=1] caught by validator",
			"good_ok=" + std::to_string(p_good.ok) + " bad_ok=" + std::to_string(p_bad.ok) + " err=" + why);
	}

	// Slope / Scarp test (SCALE.md §8 G2):
	// 1) Default human body (R=4.5): 1:1 ramp climbs cleanly, 4-in-2 scarp is blocked.
	// 2) Narrow body (R=1.5) where 4-in-2 scarp has stands everywhere: going rule blocks it, Control [fault=3] climbs it!
	{
		Grid gs(96, 80, 48);
		gs.fill(0, 0, 0, 96, 1, 48, 1);
		// Gentle ramp along x=20..44 (z in [0, 22)): rise 1 every 1 voxel -> y rises from 1 to 25
		for (int x = 20; x < 96; x++) {
			const int h = std::min(24, x - 19);
			gs.fill(x, 1, 0, x + 1, 1 + h, 22, 1);
		}
		// Steep scarp along x=20..32 (z in [26, 48)): rise 4 every 2 voxels -> y rises from 1 to 25
		for (int x = 20; x < 96; x++) {
			const int h = std::min(24, ((x - 20) / 2 + 1) * 4);
			gs.fill(x, 1, 26, x + 1, 1 + h, 48, 1);
		}
		// Dividing wall between ramp and scarp at z=22..26
		gs.fill(0, 1, 22, 96, 60, 26, 1);

		Graph Ghum;
		Body human;
		Ghum.init({ 0, 0, 0, 96, 80, 48 }, human);
		Ghum.load(gs.reader(), Ghum.region());
		Ghum.build_all(1);

		const PathResult p_ramp = Ghum.find_path(10.0f, 1.0f, 11.0f, 70.0f, 25.0f, 11.0f, Caps{});
		std::string why_r;
		const bool ramp_valid = validate_path(Ghum, p_ramp, Caps{}, why_r);
		const PathResult p_scarp_hum = Ghum.find_path(10.0f, 1.0f, 36.0f, 70.0f, 25.0f, 36.0f, Caps{});

		// Narrow body (R=1.5) isolates the uphill going rule from disc clearance on the 4-in-2 scarp
		Body narrow;
		narrow.radius = 1.5f;
		Graph Gn_ok, Gn_bad;
		Gn_ok.init({ 0, 0, 0, 96, 80, 48 }, narrow);
		Gn_ok.load(gs.reader(), Gn_ok.region());
		Gn_ok.build_all(1);
		const PathResult p_scarp_narrow = Gn_ok.find_path(10.0f, 1.0f, 36.0f, 70.0f, 25.0f, 36.0f, Caps{});

		Gn_bad.init({ 0, 0, 0, 96, 80, 48 }, narrow);
		Gn_bad.fault = 3; // disable walk_rule going check
		Gn_bad.load(gs.reader(), Gn_bad.region());
		Gn_bad.build_all(1);
		const PathResult p_scarp_bad = Gn_bad.find_path(10.0f, 1.0f, 36.0f, 70.0f, 25.0f, 36.0f, Caps{});

		check(ramp_valid && !p_scarp_hum.ok && !p_scarp_narrow.ok && p_scarp_bad.ok,
			"Slope going rule: 1:1 ramp climbs, 4-in-2 scarp blocked; Control [fault=3] climbs scarp",
			"ramp_ok=" + std::to_string(ramp_valid) + " scarp_hum=" + std::to_string(p_scarp_hum.ok) +
			" scarp_narrow=" + std::to_string(p_scarp_narrow.ok) + " fault3=" + std::to_string(p_scarp_bad.ok));
	}
}

void test_incremental_rebuild_and_controls() {
	// Scenario 1: Burned door opening a new shortcut route
	CottageFixture F;
	// Board up the front door with solid wood (NOT a registered Door, so it is solid voxel barrier)
	F.g.fill(F.front_door.x0, F.front_door.y0, F.front_door.z0, F.front_door.x1, F.front_door.y1, F.front_door.z1, 1);

	Graph Ginc;
	Body body;
	Ginc.init({ 0, 0, 0, 128, 96, 128 }, body);
	Ginc.load(F.g.reader(), Ginc.region());
	Ginc.build_all(1);
	Ginc.add_door(11, F.side_door, OPEN, 0);
	Ginc.add_door(12, F.inner_door, OPEN, 0);
	Ginc.add_stair(20, F.stair_box);

	const PathResult before_burn = Ginc.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.hall_center[0], (float)F.hall_center[1], (float)F.hall_center[2], Caps{});

	// Burn the front doorway voxels to air!
	F.g.fill(F.front_door.x0, F.front_door.y0, F.front_door.z0, F.front_door.x1, F.front_door.y1, F.front_door.z1, 0);

	// Control: load voxels WITHOUT calling rebuild_box -> stale graph still takes long detour!
	Ginc.load(F.g.reader(), F.front_door);
	const PathResult stale_burn = Ginc.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.hall_center[0], (float)F.hall_center[1], (float)F.hall_center[2], Caps{});
	const uint64_t stale_hash = Ginc.hash();

	// Now run incremental dirty-box rebuild!
	Ginc.rebuild_box(F.front_door, 1);
	const PathResult after_burn = Ginc.find_path((float)F.outside_front[0], (float)F.outside_front[1], (float)F.outside_front[2],
		(float)F.hall_center[0], (float)F.hall_center[1], (float)F.hall_center[2], Caps{});

	// Build a fresh full graph from scratch on the post-burn voxels
	Graph Gfull;
	Gfull.init({ 0, 0, 0, 128, 96, 128 }, body);
	Gfull.load(F.g.reader(), Gfull.region());
	Gfull.build_all(1);
	Gfull.add_door(11, F.side_door, OPEN, 0);
	Gfull.add_door(12, F.inner_door, OPEN, 0);
	Gfull.add_stair(20, F.stair_box);

	const bool burn_bytes_eq = (Ginc.serialize() == Gfull.serialize()) && (Ginc.hash() == Gfull.hash());
	check(before_burn.ok && after_burn.ok && after_burn.cost < before_burn.cost / 2 && burn_bytes_eq,
		"Burned door: incremental rebuild opens shortcut & is byte-identical to full rebuild",
		"before_cost=" + std::to_string(before_burn.cost) + " after_cost=" + std::to_string(after_burn.cost) +
		" hash_match=" + std::to_string(Ginc.hash() == Gfull.hash()));
	check(stale_burn.cost == before_burn.cost && stale_hash != Gfull.hash(),
		"Control [skip rebuild_box]: stale graph fails parity & misses burned shortcut",
		"stale_cost=" + std::to_string(stale_burn.cost) + " full_cost=" + std::to_string(after_burn.cost));

	// Scenario 2: Collapsed upper floor cuts straight path across upper storey -> forces detour & matches full rebuild
	const Box collapse{ 56, 40, 62, 76, 41, 86 };
	const PathResult before_col = Ginc.find_path(46.0f, 41.0f, 74.0f, 88.0f, 41.0f, 74.0f, Caps{});
	F.g.fill(collapse.x0, collapse.y0, collapse.z0, collapse.x1, collapse.y1, collapse.z1, 0);
	Ginc.update_from(F.g.reader(), collapse, 1);
	const PathResult after_col = Ginc.find_path(46.0f, 41.0f, 74.0f, 88.0f, 41.0f, 74.0f, Caps{});

	Graph Gfull2;
	Gfull2.init({ 0, 0, 0, 128, 96, 128 }, body);
	Gfull2.load(F.g.reader(), Gfull2.region());
	Gfull2.build_all(1);
	Gfull2.add_door(11, F.side_door, OPEN, 0);
	Gfull2.add_door(12, F.inner_door, OPEN, 0);
	Gfull2.add_stair(20, F.stair_box);

	std::string why_col;
	const bool col_valid = validate_path(Ginc, after_col, Caps{}, why_col);
	const bool col_bytes_eq = (Ginc.serialize() == Gfull2.serialize());
	check(before_col.ok && col_valid && after_col.cost > before_col.cost && col_bytes_eq,
		"Collapsed floor: incremental rebuild detours around hole & is byte-identical to full rebuild",
		"before_cost=" + std::to_string(before_col.cost) + " after_cost=" + std::to_string(after_col.cost));

	// Scenario 3: Tile-boundary slope edit tests look-ahead halo (and fault=4 negative control!)
	// Step at x=31->32 (y=1->5) crosses from tile 1 (x=16..31) into tile 2 (x=32..47).
	// With slope=0.3, k=6 threshold is 4.5 + 0.3*5 = 6.0.
	// Before edit: x=32..63 at y=5 (ra(31)=5.0, rk(37)=5.0, diff=0 <= 6.0 -> edge x=31->32 EXISTS).
	// Dirty edit at x=[37, 48): x=37 raised to y=9, x=38..47 raised to y=13 (rk(37)=13.0, diff=8.0 > 6.0 -> edge x=31->32 MUST BE REMOVED!).
	// Note reach=5 -> sx0 = 37 - 5 = 32 (strictly inside tile 2!), so tile 1 edges ONLY update via er = look + 1!
	Body slope_body = body;
	slope_body.slope = 0.3f;
	Grid gt(64, 64, 48);
	gt.fill(0, 0, 0, 64, 1, 48, 1);
	gt.fill(32, 1, 0, 64, 5, 48, 1);
	Graph Gtile_inc, Gtile_bad, Gtile_full;
	Gtile_inc.init({ 0, 0, 0, 64, 64, 48 }, slope_body);
	Gtile_inc.load(gt.reader(), Gtile_inc.region());
	Gtile_inc.build_all(1);

	Gtile_bad.init({ 0, 0, 0, 64, 64, 48 }, slope_body);
	Gtile_bad.fault = 4; // zero edge-halo beyond stand-dirty box
	Gtile_bad.load(gt.reader(), Gtile_bad.region());
	Gtile_bad.build_all(1);

	const Box scarp_edit{ 37, 5, 8, 48, 13, 40 };
	gt.fill(37, 5, 8, 38, 9, 40, 1);
	gt.fill(38, 5, 8, 48, 13, 40, 1);
	Gtile_inc.update_from(gt.reader(), scarp_edit, 1);
	Gtile_bad.update_from(gt.reader(), scarp_edit, 1);

	Gtile_full.init({ 0, 0, 0, 64, 64, 48 }, slope_body);
	Gtile_full.load(gt.reader(), Gtile_full.region());
	Gtile_full.build_all(1);

	check(Gtile_inc.serialize() == Gtile_full.serialize(),
		"Tile-boundary look-ahead dirty edit == full rebuild (byte-identical)");
	check(Gtile_bad.serialize() != Gtile_full.serialize(),
		"Control [fault=4 missing edge halo]: tile-boundary dirty edit FAILS parity as expected");
}

void test_determinism_and_multithread_safety() {
	CottageFixture F;
	Body body;
	Graph G1, G4;
	G1.init({ 0, 0, 0, 128, 96, 128 }, body);
	G1.load(F.g.reader(), G1.region());
	G1.build_all(1);
	G1.add_door(10, F.front_door, OPEN, 0);
	G1.add_door(11, F.side_door, CLOSED, 0);
	G1.add_door(12, F.inner_door, LOCKED, 7);
	G1.add_stair(20, F.stair_box);

	G4.init({ 0, 0, 0, 128, 96, 128 }, body);
	G4.load(F.g.reader(), G4.region());
	G4.build_all(4);
	G4.add_door(10, F.front_door, OPEN, 0);
	G4.add_door(11, F.side_door, CLOSED, 0);
	G4.add_door(12, F.inner_door, LOCKED, 7);
	G4.add_stair(20, F.stair_box);

	check(G1.serialize() == G4.serialize() && G1.hash() == G4.hash(),
		"Build determinism: 1 thread == 4 threads (byte-identical)",
		"hash=" + std::to_string(G1.hash()));

	// 64 multi-agent queries (alternating capabilities) run serially vs on 4 concurrent threads
	struct Q { float fx, fy, fz, tx, ty, tz; Caps c; };
	std::vector<Q> qs;
	Caps c_key; c_key.keys = { 7 };
	Caps c_nokey;
	for (int i = 0; i < 64; i++) {
		const float ox = 46.0f + (float)(i % 10);
		const float oz = 116.0f + (float)((i / 10) % 6);
		const float tx = 24.0f + (float)((i * 7) % 70);
		const float tz = 44.0f + (float)((i * 11) % 60);
		const float ty = (i % 3 == 0) ? 41.0f : 1.0f;
		qs.push_back({ ox, 1.0f, oz, tx, ty, tz, (i % 2 == 0) ? c_key : c_nokey });
	}
	auto run_batch = [&](const Graph &G, int threads) {
		std::vector<PathResult> out(qs.size());
		if (threads == 1) {
			for (size_t i = 0; i < qs.size(); i++)
				out[i] = G.find_path(qs[i].fx, qs[i].fy, qs[i].fz, qs[i].tx, qs[i].ty, qs[i].tz, qs[i].c);
		} else {
			std::atomic<size_t> next{ 0 };
			std::atomic<int> ready{ 0 };
			std::vector<std::thread> th;
			for (int t = 0; t < threads; t++)
				th.emplace_back([&]() {
					ready.fetch_add(1, std::memory_order_acq_rel);
					while (ready.load(std::memory_order_acquire) < threads) std::this_thread::yield();
					for (;;) {
						const size_t i = next.fetch_add(1);
						if (i >= qs.size()) break;
						out[i] = G.find_path(qs[i].fx, qs[i].fy, qs[i].fz, qs[i].tx, qs[i].ty, qs[i].tz, qs[i].c);
					}
				});
			for (auto &t : th) t.join();
		}
		return out;
	};

	const auto r_serial_1 = run_batch(G1, 1);
	const auto r_serial_2 = run_batch(G1, 1);
	const auto r_mt4 = run_batch(G4, 4);

	auto eq_res = [](const PathResult &a, const PathResult &b) {
		if (a.ok != b.ok || a.partial != b.partial || a.cost != b.cost || a.expanded != b.expanded) return false;
		if (a.raw != b.raw || a.cells != b.cells || a.links.size() != b.links.size()) return false;
		for (size_t i = 0; i < a.links.size(); i++)
			if (a.links[i].kind != b.links[i].kind || a.links[i].id != b.links[i].id ||
			    a.links[i].from != b.links[i].from || a.links[i].to != b.links[i].to) return false;
		return true;
	};
	int diff_repeat = 0, diff_mt = 0;
	for (size_t i = 0; i < qs.size(); i++) {
		if (!eq_res(r_serial_1[i], r_serial_2[i])) diff_repeat++;
		if (!eq_res(r_serial_1[i], r_mt4[i])) diff_mt++;
	}
	check(diff_repeat == 0 && diff_mt == 0,
		"Query determinism & multi-agent thread safety (64 queries, 1 vs 4 threads)",
		"diff_repeat=" + std::to_string(diff_repeat) + " diff_mt4=" + std::to_string(diff_mt));

	// Negative control [fault=5]: shared global scratch corrupted under concurrent queries
	Graph Gbad;
	Gbad.init({ 0, 0, 0, 128, 96, 128 }, body);
	Gbad.fault = 5;
	Gbad.load(F.g.reader(), Gbad.region());
	Gbad.build_all(1);
	Gbad.add_door(10, F.front_door, OPEN, 0);
	Gbad.add_door(11, F.side_door, CLOSED, 0);
	Gbad.add_door(12, F.inner_door, LOCKED, 7);
	Gbad.add_stair(20, F.stair_box);

	int bad_diffs = 0;
	for (int round = 0; round < 6 && bad_diffs == 0; round++) {
		const auto r_bad = run_batch(Gbad, 4);
		for (size_t i = 0; i < qs.size(); i++)
			if (!eq_res(r_serial_1[i], r_bad[i])) bad_diffs++;
	}
	check(bad_diffs > 0,
		"Control [fault=5 shared singleton scratch]: concurrent queries diverge/corrupt as expected",
		"divergences=" + std::to_string(bad_diffs));
}

void test_fix_pass_gates() {
	Body body;
	// ------------------------------------------------------------------ Fix-pass adversarial & parity gates
	// (every finding from Verifier 1 & Verifier 2 gated with before/after or negative control)

	// 1) Ladder hardening (V1 #2 / V2 F3): 1x1 pinhole, solid wall teleport, half-beam, locked door at top landing
	{
		Grid gl(64, 96, 64);
		gl.fill(0, 0, 0, 64, 1, 64, 1);
		gl.fill(0, 40, 0, 64, 41, 64, 1); // solid upper floor slab
		// 1A: 1x1 pinhole at (16, 40, 16)
		gl.set(16, 40, 16, 0);
		// 1B: 14x14 open hatch at x=[32..46), z=[10..24), PLUS 1-vox solid wall at z=25, y=[41..79)
		// Bottom stand at z=19 (inside hatch), top stand at z=31 (5 vox clear of wall at z=25 -> valid stand!), dz=12<=12
		gl.fill(32, 40, 10, 46, 41, 24, 0);
		gl.fill(24, 41, 25, 56, 79, 26, 1);
		// 1C: 14x14 open hatch at x=[32..46), z=[38..52), PLUS mid-shaft half-blocking beam at x=[40..46), y=[30..36)
		// (above bottom stand's height 1+26=27 and below top landing y=41 -> both ends are valid stands, shaft is blocked!)
		gl.fill(32, 40, 38, 46, 41, 52, 0);
		gl.fill(40, 30, 38, 46, 36, 52, 1);
		// 1D: valid 14x14 open hatch at x=[8..22), z=[38..52), with a LOCKED door covering the top landing
		gl.fill(8, 40, 38, 22, 41, 52, 0);

		Graph Gl;
		Gl.init({ 0, 0, 0, 64, 96, 64 }, body);
		Gl.load(gl.reader(), Gl.region());
		Gl.build_all(1);
		Gl.add_door(77, { 10, 41, 52, 22, 74, 58 }, LOCKED, 777);

		Gl.add_ladder(1, 16, 1, 16, 16, 41, 22); // pinhole
		Gl.add_ladder(2, 39, 1, 19, 39, 41, 31); // wall at z=25 strictly between z=19 and z=31
		Gl.add_ladder(3, 39, 1, 45, 39, 41, 55); // mid-shaft half-beam at x=40..45, y=30..36 inside disc of x=39
		Gl.add_ladder(4, 15, 1, 45, 15, 41, 55); // valid shaft, landing inside LOCKED door 77

		Ladder l1, l2, l3, l4;
		Gl.get_ladder(1, l1);
		Gl.get_ladder(2, l2);
		Gl.get_ladder(3, l3);
		Gl.get_ladder(4, l4);

		Caps nokey; nokey.climb = true;
		Caps key777 = nokey; key777.keys = { 777 };
		const PathResult p_pin = Gl.find_path(16.5f, 1.0f, 16.5f, 16.5f, 41.0f, 22.5f, nokey);
		const PathResult p_lk_no = Gl.find_path(15.5f, 1.0f, 45.5f, 15.5f, 41.0f, 55.5f, nokey);
		const PathResult p_lk_yes = Gl.find_path(15.5f, 1.0f, 45.5f, 15.5f, 41.0f, 55.5f, key777);

		check(!l1.valid && l1.why == "shaft blocked" &&
		      !l2.valid && l2.why == "top landing blocked" &&
		      !l3.valid && l3.why == "shaft blocked" &&
		      l4.valid && !p_pin.ok && !p_lk_no.ok && p_lk_yes.ok,
			"Ladder hardening: pinhole, wall-teleport, mid-shaft half-beam rejected with exact reasons; locked landing gated by key",
			"pin=" + std::to_string(l1.valid) + "(" + l1.why + ") wall=" + std::to_string(l2.valid) + "(" + l2.why +
			") beam=" + std::to_string(l3.valid) + "(" + l3.why + ") locked_no=" + std::to_string(p_lk_no.ok) +
			" locked_yes=" + std::to_string(p_lk_yes.ok));
	}

	// 2) 3D Hill vertical fidelity + Ditch non-cutting (V1 #3 / V2 F8)
	{
		Grid gh(144, 64, 48);
		gh.fill(0, 0, 0, 144, 1, 48, 1);
		// Gentle 1:3 hill from x=16..112 peaking at y=17 (x=64)
		for (int x = 16; x <= 112; x++) {
			const int d = std::abs(x - 64);
			const int h = std::max(0, 16 - d / 3);
			if (h > 0) gh.fill(x, 1, 0, x + 1, 1 + h, 48, 1);
		}
		Graph Gh, Gh_bad;
		Gh.init({ 0, 0, 0, 144, 64, 48 }, body);
		Gh.load(gh.reader(), Gh.region());
		Gh.build_all(1);
		const PathResult p_hill = Gh.find_path(10.5f, 1.0f, 24.5f, 124.5f, 1.0f, 24.5f, Caps{});
		int smooth_peak = 0;
		for (const auto &c : p_hill.cells) smooth_peak = std::max(smooth_peak, c[1]);
		std::string why_h;
		const bool hill_valid = validate_path(Gh, p_hill, Caps{}, why_h);

		Gh_bad.init({ 0, 0, 0, 144, 64, 48 }, body);
		Gh_bad.fault = 6;
		Gh_bad.load(gh.reader(), Gh_bad.region());
		Gh_bad.build_all(1);
		const PathResult p_hill_bad = Gh_bad.find_path(10.5f, 1.0f, 24.5f, 124.5f, 1.0f, 24.5f, Caps{});
		std::string why_hb;
		const bool hill_bad_valid = validate_path(Gh_bad, p_hill_bad, Caps{}, why_hb);

		check(hill_valid && smooth_peak >= 16 && !hill_bad_valid,
			"3D smoother hill fidelity: preserves crest (no underground tunneling); Control [fault=6] fails",
			"smooth_pts=" + std::to_string(p_hill.cells.size()) + " peak_y=" + std::to_string(smooth_peak) +
			(hill_valid ? "" : " err=" + why_h) + " bad_err=" + why_hb);

		// Ditch non-cutting: flat floor at y=8 with a narrow 4-vox-deep ditch at x=[24..40), z=[20..25) (5 wide).
		// Going flat around z=19 or z=25 is cheaper than dropping 4 + climbing 4, so A* avoids the ditch; smoother MUST NOT cut across it!
		Grid gd(64, 48, 48);
		gd.fill(0, 0, 0, 64, 8, 48, 1);
		gd.fill(24, 4, 20, 40, 8, 25, 0); // 4-vox-deep ditch (floor drops from y=8 to y=4)
		Graph Gd, Gd_bad;
		Gd.init({ 0, 0, 0, 64, 48, 48 }, body);
		Gd.load(gd.reader(), Gd.region());
		Gd.build_all(1);
		const PathResult p_ditch = Gd.find_path(12.5f, 8.0f, 22.5f, 52.5f, 8.0f, 22.5f, Caps{});
		int raw_in_ditch = 0, smooth_over_ditch = 0;
		for (const auto &c : p_ditch.raw)
			if (c[0] >= 24 && c[0] < 40 && c[2] >= 20 && c[2] < 25) raw_in_ditch++;
		for (size_t i = 0; i + 1 < p_ditch.cells.size(); i++) {
			const auto &a = p_ditch.cells[i], &b = p_ditch.cells[i + 1];
			const int steps = std::max(1, (int)std::ceil(std::hypot(b[0] - a[0], b[2] - a[2]) * 2.0f));
			for (int s = 0; s <= steps; s++) {
				const float t = (float)s / (float)steps;
				const int cx = (int)std::floor(a[0] + 0.5f + t * (b[0] - a[0]));
				const int cz = (int)std::floor(a[2] + 0.5f + t * (b[2] - a[2]));
				if (cx >= 24 && cx < 40 && cz >= 20 && cz < 25) smooth_over_ditch++;
			}
		}
		Gd_bad.init({ 0, 0, 0, 64, 48, 48 }, body);
		Gd_bad.fault = 6;
		Gd_bad.load(gd.reader(), Gd_bad.region());
		Gd_bad.build_all(1);
		const PathResult p_ditch_bad = Gd_bad.find_path(12.5f, 8.0f, 22.5f, 52.5f, 8.0f, 22.5f, Caps{});
		int bad_over_ditch = 0;
		for (size_t i = 0; i + 1 < p_ditch_bad.cells.size(); i++) {
			const auto &a = p_ditch_bad.cells[i], &b = p_ditch_bad.cells[i + 1];
			const int steps = std::max(1, (int)std::ceil(std::hypot(b[0] - a[0], b[2] - a[2]) * 2.0f));
			for (int s = 0; s <= steps; s++) {
				const float t = (float)s / (float)steps;
				const int cx = (int)std::floor(a[0] + 0.5f + t * (b[0] - a[0]));
				const int cz = (int)std::floor(a[2] + 0.5f + t * (b[2] - a[2]));
				if (cx >= 24 && cx < 40 && cz >= 20 && cz < 25) bad_over_ditch++;
			}
		}
		std::string why_d;
		const bool ditch_valid = validate_path(Gd, p_ditch, Caps{}, why_d);
		check(ditch_valid && raw_in_ditch == 0 && smooth_over_ditch == 0 && bad_over_ditch > 0,
			"Smoother ditch non-cutting: smoothed path preserves A* flat detour around 4-vox ditch; Control [fault=6] cuts across",
			"raw_ditch=" + std::to_string(raw_in_ditch) + " smooth_ditch=" + std::to_string(smooth_over_ditch) +
			" bad_ditch=" + std::to_string(bad_over_ditch) + " pts=" + std::to_string(p_ditch.cells.size()) + (ditch_valid ? "" : " err=" + why_d));
	}

	// 3) Narrow 9-wide doorway rejected (RigActor safe_margin) vs 10-wide & 12-wide accepted (V2 F4)
	{
		auto test_door_w = [&](int w, float margin) -> bool {
			Grid gw(64, 48, 64);
			gw.fill(0, 0, 0, 64, 1, 64, 1);
			gw.fill(0, 1, 30, 64, 40, 32, 1);
			const int x0 = 32 - w / 2;
			gw.fill(x0, 1, 30, x0 + w, 36, 32, 0);
			Body b = body;
			b.margin = margin;
			Graph Gw;
			Gw.init({ 0, 0, 0, 64, 48, 64 }, b);
			Gw.load(gw.reader(), Gw.region());
			Gw.build_all(1);
			return Gw.find_path(32.5f, 1.0f, 14.5f, 32.5f, 1.0f, 48.5f, Caps{}).ok;
		};
		const bool w9 = test_door_w(9, 0.16f);
		const bool w9_nomargin = test_door_w(9, 0.0f); // negative control (before fix)
		const bool w10 = test_door_w(10, 0.16f);
		const bool w12 = test_door_w(12, 0.16f);
		check(!w9 && w9_nomargin && w10 && w12,
			"Doorway width parity (SCALE.md + RigActor safe_margin): w=9 rejected, w=10 & w=12 accepted; Control [margin=0] passes w=9",
			"w9=" + std::to_string(w9) + " w9_ctrl=" + std::to_string(w9_nomargin) + " w10=" + std::to_string(w10) + " w12=" + std::to_string(w12));
	}

	// 4) H1 step-up headroom over trailing disc edge (V2 F5): headroom 27, 28, 29 rejected; 30 accepted
	{
		auto test_ceil = [&](int ceil_y) -> bool {
			Grid gc(64, 48, 48);
			gc.fill(0, 0, 0, 64, 1, 48, 1);
			gc.fill(32, 1, 0, 64, 5, 48, 1);      // +4 step at x=32 (stand y=1 -> y=5)
			gc.fill(0, ceil_y, 0, 28, ceil_y + 2, 48, 1); // ceiling at x<=27 (trailing edge of x=31's disc)
			Graph Gc;
			Gc.init({ 0, 0, 0, 64, 48, 48 }, body);
			Gc.load(gc.reader(), Gc.region());
			Gc.build_all(1);
			return Gc.find_path(16.5f, 1.0f, 24.5f, 48.5f, 5.0f, 24.5f, Caps{}).ok;
		};
		const bool h27 = test_ceil(28);
		const bool h28 = test_ceil(29);
		const bool h29 = test_ceil(30);
		const bool h30 = test_ceil(31);
		check(!h27 && !h28 && !h29 && h30,
			"H1 step-up headroom: ceiling 27/28/29 (<30) blocked, headroom 30 passes",
			"h27=" + std::to_string(h27) + " h28=" + std::to_string(h28) + " h29=" + std::to_string(h29) + " h30=" + std::to_string(h30));
	}

	// 5) Sloped terrain parity: 3/4 diag, 1/1 diag, 4/4 diag, 4/3 grid, 3/2 grid pass up+down; 4/2 scarp blocked BOTH up AND down! (V2 F7)
	{
		auto test_ramp = [&](int rise, int run, bool diag, Body b, int flt) -> std::pair<bool, bool> {
			const int nx = 112, nz = diag ? 112 : 40, ny = 10 * rise + 56;
			Grid gr(nx, ny, nz);
			for (int z = 0; z < nz; z++)
				for (int x = 0; x < nx; x++) {
					int t = diag ? (int)std::floor((double)(x + z - 52) / 1.4142) : (x - 36);
					t = std::clamp(t, 0, 10 * run);
					const int h = 10 + (t / run) * rise;
					gr.fill(x, 0, z, x + 1, h + 1, z + 1, 1);
				}
			Graph Gr;
			Gr.init({ 0, 0, 0, nx, ny, nz }, b);
			Gr.fault = flt;
			Gr.load(gr.reader(), Gr.region());
			Gr.build_all(1);
			const float ax = diag ? 14.5f : 16.5f, az = diag ? 14.5f : 20.5f;
			const float bx = diag ? 96.5f : 96.5f, bz = diag ? 96.5f : 20.5f;
			const float top_y = (float)(11 + 10 * rise);
			const bool up = Gr.find_path(ax, 11.0f, az, bx, top_y, bz, Caps{}).ok;
			const bool dn = Gr.find_path(bx, top_y, bz, ax, 11.0f, az, Caps{}).ok;
			return { up, dn };
		};
		const auto r_34d = test_ramp(3, 4, true, body, 0);
		const auto r_11d = test_ramp(1, 1, true, body, 0);
		const auto r_44d = test_ramp(4, 4, true, body, 0);
		const auto r_43g = test_ramp(4, 3, false, body, 0);
		const auto r_32g = test_ramp(3, 2, false, body, 0);
		const auto r_32d = test_ramp(3, 2, true, body, 0);
		Body narrow = body; narrow.radius = 1.5f;
		const auto r_42g_hum = test_ramp(4, 2, false, body, 0);
		const auto r_42g_nar = test_ramp(4, 2, false, narrow, 0);
		const auto r_42g_f3  = test_ramp(4, 2, false, narrow, 3);
		check(r_34d.first && r_34d.second && r_11d.first && r_11d.second &&
		      r_44d.first && r_44d.second && r_43g.first && r_43g.second &&
		      r_32g.first && r_32g.second && r_32d.first && r_32d.second &&
		      !r_42g_hum.first && !r_42g_hum.second &&
		      !r_42g_nar.first && !r_42g_nar.second &&
		      r_42g_f3.first && r_42g_f3.second,
			"Sloped terrain parity: 3/4d, 1/1d, 4/4d, 4/3g, 3/2g, 3/2d pass up+dn; 4/2 scarp blocked up+dn (incl R=1.5); Control [fault=3] climbs & drops",
			"3/2g=" + std::to_string(r_32g.first) + "/" + std::to_string(r_32g.second) +
			" 1/1d=" + std::to_string(r_11d.first) + "/" + std::to_string(r_11d.second) +
			" 4/2n=" + std::to_string(r_42g_nar.first) + "/" + std::to_string(r_42g_nar.second) +
			" f3=" + std::to_string(r_42g_f3.first) + "/" + std::to_string(r_42g_f3.second));
	}

	// 6) Clearance centering & 4-going stair smoothing (V2 F2)
	{
		Grid g4(96, 80, 64);
		g4.fill(0, 0, 0, 96, 1, 64, 1);
		g4.fill(0, 40, 0, 96, 41, 64, 1);
		// Boxed 16-wide 4-going, 4-rise stair along +X: z in [24, 40), x=24..64 (10 risers of 4x4)
		g4.fill(22, 40, 24, 64, 41, 40, 0);
		g4.fill(24, 1, 23, 64, 41, 24, 1);
		g4.fill(24, 1, 40, 64, 41, 41, 1);
		for (int k = 1; k <= 10; k++) {
			const int tx0 = 24 + (k - 1) * 4;
			g4.fill(tx0, 1, 24, tx0 + 4, k * 4 + 1, 40, 1);
		}
		Graph G4;
		G4.init({ 0, 0, 0, 96, 80, 64 }, body);
		G4.load(g4.reader(), G4.region());
		G4.build_all(1);
		G4.add_stair(1, { 24, 2, 24, 64, 41, 40 });
		// Start deliberately off-centre near the south wall (z=28.5, st_off=-3.5) to test centering!
		const PathResult up4 = G4.find_path(12.5f, 1.0f, 28.5f, 76.5f, 41.0f, 28.5f, Caps{});
		const PathResult dn4 = G4.find_path(76.5f, 41.0f, 28.5f, 12.5f, 1.0f, 28.5f, Caps{});
		double avg_off = 0.0;
		int st_cnt = 0;
		for (const auto &c : dn4.raw) {
			if (c[0] >= 30 && c[0] <= 56 && c[1] > 5 && c[1] < 40) {
				avg_off += std::fabs((c[2] + 0.5) - 32.0);
				st_cnt++;
			}
		}
		if (st_cnt > 0) avg_off /= st_cnt;
		int dn_stair_wps = 0;
		for (const auto &L : dn4.links)
			if (L.kind == LK_STAIR) dn_stair_wps = L.to - L.from + 1;
		check(up4.ok && dn4.ok && st_cnt > 10 && avg_off <= 1.2 && dn_stair_wps <= 4,
			"4-going boxed stair: clearance centres route (|st_off|<=1.2) and smooths descent cleanly (no 20-tread chop)",
			"avg_off=" + std::to_string(avg_off) + " dn_stair_wps=" + std::to_string(dn_stair_wps) + " dn_total_wps=" + std::to_string(dn4.cells.size()));
	}

	// 7) Non-walkable straw pallet (VOX_NOSTAND) blocks walk-over stands (V2 F9)
	{
		Grid gp(48, 40, 48);
		gp.fill(0, 0, 0, 48, 1, 48, 1);
		// 12x24x2 pallet at x=[18..30), z=[12..36), y=[1..3)
		gp.fill(18, 1, 12, 30, 3, 36, 1);
		auto reader_ns = [&](const Box &b, std::vector<uint8_t> &out) {
			const int bx = b.x1 - b.x0, bz = b.z1 - b.z0;
			for (int y = b.y0; y < b.y1; y++)
				for (int z = b.z0; z < b.z1; z++)
					for (int x = b.x0; x < b.x1; x++) {
						uint8_t fl = gp.get(x, y, z) ? VOX_SOLID : 0;
						if (fl && y >= 1 && y < 3 && x >= 18 && x < 30 && z >= 12 && z < 36) fl |= VOX_NOSTAND;
						out[(size_t)(x - b.x0) + (size_t)bx * ((size_t)(z - b.z0) + (size_t)bz * (size_t)(y - b.y0))] = fl;
					}
		};
		Graph Gns, Graw;
		Gns.init({ 0, 0, 0, 48, 40, 48 }, body);
		Gns.load(reader_ns, Gns.region());
		Gns.build_all(1);
		Graw.init({ 0, 0, 0, 48, 40, 48 }, body);
		Graw.load(gp.reader(), Graw.region());
		Graw.build_all(1);
		int on_pallet_ns = 0, on_pallet_raw = 0;
		for (int z = 12; z < 36; z++)
			for (int x = 18; x < 30; x++) {
				if (Gns.is_stand(x, 3, z)) on_pallet_ns++;
				if (Graw.is_stand(x, 3, z)) on_pallet_raw++;
			}
		const PathResult p_around = Gns.find_path(8.5f, 1.0f, 24.5f, 39.5f, 1.0f, 24.5f, Caps{});
		check(on_pallet_ns == 0 && on_pallet_raw > 100 && p_around.ok,
			"Non-walkable surface (VOX_NOSTAND): 0 stands on straw pallet (vs >100 without flag) & routes cleanly around",
			"ns=" + std::to_string(on_pallet_ns) + " raw=" + std::to_string(on_pallet_raw));
	}

	// 8) Sealed-room wall-snap rejection (V2 F6) & padded LOCKED door bypass rejection (V1 #8)
	{
		Grid gw(64, 48, 64);
		gw.fill(0, 0, 0, 64, 1, 64, 1);
		// Sealed 8-wide closet at x=[31..39), z=[20..44), surrounded by solid walls at x=30, x=39, z=19, z=44
		gw.fill(30, 1, 19, 31, 40, 45, 1);
		gw.fill(39, 1, 19, 40, 40, 45, 1);
		gw.fill(30, 1, 19, 40, 40, 20, 1);
		gw.fill(30, 1, 44, 40, 40, 45, 1);
		Graph Gseal;
		Gseal.init({ 0, 0, 0, 64, 48, 64 }, body);
		Gseal.load(gw.reader(), Gseal.region());
		Gseal.build_all(1);
		const uint32_t snap_in_closet = Gseal.nearest_node(31.5f, 1.0f, 30.5f);
		const PathResult p_closet = Gseal.find_path(16.5f, 1.0f, 30.5f, 31.5f, 1.0f, 30.5f, Caps{});
		check(snap_in_closet == NONE32 && !p_closet.ok,
			"Wall-snap rejection: nearest_node & find_path never snap through solid wall into sealed closet",
			"snap_none=" + std::to_string(snap_in_closet == NONE32) + " ok=" + std::to_string(p_closet.ok));

		// Padded LOCKED door: dividing wall at z=31, door opening x=[24..38), padded door box z=[30..33)
		Grid gpad(64, 48, 64);
		gpad.fill(0, 0, 0, 64, 1, 64, 1);
		gpad.fill(0, 1, 31, 64, 40, 32, 1);
		gpad.fill(24, 1, 31, 38, 36, 32, 0);
		Graph Gpad;
		Gpad.init({ 0, 0, 0, 64, 48, 64 }, body);
		Gpad.load(gpad.reader(), Gpad.region());
		Gpad.build_all(1);
		Gpad.add_door(1, { 24, 1, 30, 38, 36, 33 }, LOCKED, 77);
		// Unkeyed agent starting ON the padded outside edge z=32.5 MUST NOT bypass the LOCKED door to z=15.5!
		const PathResult p_bypass = Gpad.find_path(31.5f, 1.0f, 32.5f, 31.5f, 1.0f, 15.5f, Caps{});
		// Unkeyed agent on z=32.5 CAN still step back away to z=45.5!
		const PathResult p_retreat = Gpad.find_path(31.5f, 1.0f, 32.5f, 31.5f, 1.0f, 45.5f, Caps{});
		// Keyed agent CAN pass straight through to z=15.5!
		Caps c77; c77.keys = { 77 };
		const PathResult p_keyed = Gpad.find_path(31.5f, 1.0f, 32.5f, 31.5f, 1.0f, 15.5f, c77);
		check(!p_bypass.ok && p_retreat.ok && p_keyed.ok,
			"Padded LOCKED door: unkeyed agent on threshold cannot bypass lock, can step away; keyholder passes",
			"bypass=" + std::to_string(p_bypass.ok) + " retreat=" + std::to_string(p_retreat.ok) + " keyed=" + std::to_string(p_keyed.ok));
	}

	// 9) Tombstone slot reuse (>65536 door replacements) + boundary door/stair parity + id==-1 hash + remove_doors_in_box + input validation (V1 #5, #6, #7, #9, V2 F10)
	{
		// 66,000 alternating add_door + remove_door cycles on a 1-tile region (exercises real slot reuse & rebuilds quickly!)
		Body small_t = body; small_t.radius = 0.4f; small_t.height = 6; small_t.step = 2; small_t.margin = 0.0f;
		Grid gtomb(16, 12, 16);
		gtomb.fill(0, 0, 0, 16, 1, 16, 1);
		gtomb.fill(0, 1, 7, 16, 10, 9, 1);
		gtomb.fill(6, 1, 7, 10, 8, 9, 0);
		Graph Gtomb;
		Gtomb.init({ 0, 0, 0, 16, 12, 16 }, small_t);
		Gtomb.load(gtomb.reader(), Gtomb.region());
		Gtomb.build_all(1);
		for (int i = 0; i < 66000; i++) {
			Gtomb.add_door(1 + (i & 3), { 6, 1, 7, 10, 8, 9 }, OPEN, 0);
			Gtomb.remove_door(1 + (i & 3));
		}
		Gtomb.add_door(99, { 6, 1, 7, 10, 8, 9 }, LOCKED, 55);
		const bool lock_ok = !Gtomb.find_path(8.5f, 1.0f, 3.5f, 8.5f, 1.0f, 12.5f, Caps{}).ok;
		const size_t dv_sz = Gtomb.doors().size();
		const int rem_cnt = Gtomb.remove_doors_in_box({ 7, 1, 7, 9, 5, 9 }, 1);
		const bool open_after_rem = Gtomb.find_path(8.5f, 1.0f, 3.5f, 8.5f, 1.0f, 12.5f, Caps{}).ok;
		check(lock_ok && dv_sz <= 4 && rem_cnt == 1 && open_after_rem,
			"Door tombstone reuse (>66k add/remove cycles) + remove_doors_in_box",
			"doors_sz=" + std::to_string(dv_sz) + " lock_ok=" + std::to_string(lock_ok) + " rem=" + std::to_string(rem_cnt));

		// Boundary door y0 == reg.y1 + stair half-open [from, to) + id == -1 hash non-collision
		Grid gb(48, 32, 48);
		gb.fill(0, 0, 0, 48, 29, 48, 1); // floor top at y=29 (within step=4 of reg.y1=32)
		Graph Gb_inc, Gb_full;
		Gb_inc.init({ 0, 0, 0, 48, 32, 48 }, body);
		Gb_inc.load(gb.reader(), Gb_inc.region());
		Gb_inc.build_all(1);
		const uint64_t h_nodoor = Gb_inc.hash();
		Gb_inc.add_door(10, { 10, 32, 10, 24, 40, 24 }, OPEN, 0);
		Gb_full.init({ 0, 0, 0, 48, 32, 48 }, body);
		Gb_full.load(gb.reader(), Gb_full.region());
		Gb_full.add_door(10, { 10, 32, 10, 24, 40, 24 }, OPEN, 0);
		Gb_full.build_all(1);
		const bool bnd_door_eq = (Gb_inc.serialize() == Gb_full.serialize());
		Gb_inc.remove_door(10);
		const bool bnd_rem_eq = (Gb_inc.hash() == h_nodoor);

		// Door id == -1 must NOT collide with no-door hash
		Gb_inc.add_door(-1, { 10, 29, 10, 24, 32, 24 }, OPEN, 0);
		const uint64_t h_neg1 = Gb_inc.hash();
		Gb_inc.remove_door(-1);

		// Stair half-open: [29, 30) tags y=29, [25, 29) does NOT tag y=29, empty [29, 29) matches full
		Gb_inc.add_stair(5, { 10, 25, 10, 24, 29, 24 });
		const uint32_t n29 = Gb_inc.node_at(16, 29, 16);
		const bool halfopen_ok = (n29 != NONE32 && Gb_inc.node_stair(n29) == NONE16);
		Gb_inc.add_stair(6, { 10, 29, 10, 24, 29, 24 });
		Graph Gb_st_full;
		Gb_st_full.init({ 0, 0, 0, 48, 32, 48 }, body);
		Gb_st_full.load(gb.reader(), Gb_st_full.region());
		Gb_st_full.add_stair(5, { 10, 25, 10, 24, 29, 24 });
		Gb_st_full.add_stair(6, { 10, 29, 10, 24, 29, 24 });
		Gb_st_full.build_all(1);
		const bool stair_bnd_eq = (Gb_inc.serialize() == Gb_st_full.serialize());

		check(bnd_door_eq && bnd_rem_eq && h_neg1 != h_nodoor && halfopen_ok && stair_bnd_eq,
			"Boundary door/stair incremental parity, stair half-open [from,to), & id==-1 hash uniqueness",
			"bnd=" + std::to_string(bnd_door_eq) + " rem=" + std::to_string(bnd_rem_eq) +
			" neg1_diff=" + std::to_string(h_neg1 != h_nodoor) + " ho=" + std::to_string(halfopen_ok) + " st=" + std::to_string(stair_bnd_eq));

		// Input validation: NaN/Inf/1e20f, underground capsule_clear, negative door_cost, max_expand=0 start==goal, invalid DoorState, clamped Body/threads
		const float qnan = std::numeric_limits<float>::quiet_NaN();
		const float pinf = std::numeric_limits<float>::infinity();
		const PathResult p_nan = Gb_inc.find_path(qnan, 29.0f, 16.0f, 20.0f, 29.0f, 20.0f, Caps{});
		const PathResult p_inf = Gb_inc.find_path(pinf, 29.0f, 16.0f, 20.0f, 29.0f, 20.0f, Caps{});
		const PathResult p_big = Gb_inc.find_path(1e20f, 29.0f, 16.0f, 20.0f, 29.0f, 20.0f, Caps{});
		const bool ug_clear = Gb_inc.capsule_clear(16.5f, -30.0f, 16.5f);
		const bool nan_clear = Gb_inc.capsule_clear(qnan, 29.0f, 16.5f);
		Caps c_neg; c_neg.door_cost = -500;
		Gb_inc.add_door(9, { 14, 29, 14, 22, 32, 22 }, CLOSED, 0);
		const PathResult p_negdc = Gb_inc.find_path(10.5f, 29.0f, 18.5f, 26.5f, 29.0f, 18.5f, c_neg);
		Caps c_zero; c_zero.max_expand = 0;
		const PathResult p_self0 = Gb_inc.find_path(16.5f, 29.0f, 16.5f, 16.5f, 29.0f, 16.5f, c_zero);
		const bool bad_state_ok = !Gb_inc.set_door_state(9, 99) && Gb_inc.door_state(9) == CLOSED;
		Body weird; weird.radius = -3.0f; weird.height = 0; weird.step = 100; weird.slope = qnan; weird.look = 0;
		Graph Gw; Gw.init({ 0, 0, 0, 16, 40000, 16 }, weird); Gw.build_all(999);
		check(!p_nan.ok && !p_inf.ok && !p_big.ok && !ug_clear && !nan_clear &&
		      p_negdc.ok && p_negdc.cost >= 0 && p_self0.ok && bad_state_ok && Gw.region().y1 == 32767,
			"Input validation: NaN/Inf/huge, underground capsule_clear, negative door_cost, max_expand=0 self, bad DoorState, Body/threads clamping",
			"ug=" + std::to_string(ug_clear) + " negdc_cost=" + std::to_string(p_negdc.cost) + " self0=" + std::to_string(p_self0.ok));
	}

	// 10) Atomic update_from (0 torn states), TSan-safe public query API, & zero writer starvation (V1 #4a, #4b, #4c)
	{
		Grid gc(64, 48, 64);
		gc.fill(0, 0, 0, 64, 1, 64, 1);
		Graph Gc;
		Gc.init({ 0, 0, 0, 64, 48, 64 }, body);
		Gc.load(gc.reader(), Gc.region());
		Gc.build_all(1);

		std::atomic<bool> stop{ false };
		std::atomic<int64_t> torn{ 0 }, checks{ 0 };
		std::vector<std::thread> readers;
		// Reader 1: exercises ALL public query APIs under concurrent writes (TSan-safe) + torn-state detector!
		// With a full-width wall across z=[0..64), a consistent snapshot is EITHER ok=false (wall UP) OR ok=true && cells.size()==2 (wall DOWN).
		// A torn snapshot (new wall in eff, stale stands in tiles) yields ok=true && cells.size()>2 (smoother hits new wall!).
		readers.emplace_back([&]() {
			while (!stop.load(std::memory_order_relaxed)) {
				const uint32_t n = Gc.node_at(16, 1, 16);
				if (n != NONE32) {
					int x, y, z;
					Gc.node_pos(n, x, y, z);
					(void)Gc.node_clearance(n);
					(void)Gc.neighbour(n, 0);
				}
				const PathResult pr = Gc.find_path(12.5f, 1.0f, 32.5f, 52.5f, 1.0f, 32.5f, Caps{});
				if (pr.ok && pr.cells.size() != 2) torn.fetch_add(1);
				checks.fetch_add(1, std::memory_order_relaxed);
			}
		});
		// Readers 2 & 3: tight-loop find_path stress to test writer non-starvation under glibc shared_mutex!
		for (int r = 0; r < 2; r++) {
			readers.emplace_back([&]() {
				while (!stop.load(std::memory_order_relaxed)) {
					const PathResult pr = Gc.find_path(12.5f, 1.0f, 32.5f, 52.5f, 1.0f, 32.5f, Caps{});
					if (pr.ok && pr.cells.size() != 2) torn.fetch_add(1);
					checks.fetch_add(1, std::memory_order_relaxed);
				}
			});
		}

		// Let tight-loop readers warm up so they are actively contending before the writer starts
		while (checks.load(std::memory_order_relaxed) < 200) std::this_thread::yield();

		// Writer toggles a full-width solid wall at x=[30..35), y=[1..30), z=[0..64) via atomic update_from 60 times!
		auto tw0 = std::chrono::steady_clock::now();
		for (int iter = 0; iter < 60; iter++) {
			const uint8_t s = (iter & 1) ? 1 : 0;
			const Box wb{ 30, 1, 0, 35, 30, 64 };
			Gc.update_from([s](const Box &b, std::vector<uint8_t> &out) {
				std::fill(out.begin(), out.end(), s ? VOX_SOLID : 0);
				(void)b;
			}, wb, 1);
			if (Gc.solid(32, 10, 32) == Gc.is_stand(32, 1, 32)) torn.fetch_add(1);
		}
		const double write_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - tw0).count();
		stop.store(true, std::memory_order_release);
		for (auto &t : readers) t.join();
		check(torn.load() == 0 && write_ms < 5000.0 && checks.load() > 200,
			"Concurrent atomic update_from: 0 torn states, TSan-safe queries, zero writer starvation under 3 tight readers",
			"torn=" + std::to_string(torn.load()) + " write60_ms=" + std::to_string(write_ms) + " reader_ops=" + std::to_string(checks.load()));
	}
}

void test_voxel_world_integration() {
	vw::World W;
	W.bounded = false;
	W.height_sections = 2;
	vw::Material grass{ 0.3f, 0.6f, 0.2f, 1.0f, 0.0f, false, 0.0f };
	vw::Material dirt{ 0.4f, 0.3f, 0.2f, 1.0f, 0.0f, false, 0.0f };
	vw::Material stone{ 0.5f, 0.5f, 0.5f, 1.0f, 0.0f, false, 0.0f };
	vw::Material tuft{ 0.4f, 0.7f, 0.2f, 1.0f, 0.5f, false, 0.0f }; // sway > 0 -> non-solid!
	W.set_material(1, grass);
	W.set_material(2, dirt);
	W.set_material(3, stone);
	W.set_material(4, tuft);

	auto terr = std::make_shared<vw::HeightfieldTerrain>();
	terr->seed = 42;
	terr->base = 24.0f;
	terr->amp = 10.0f;
	terr->period = 128.0f;
	terr->grass = 1; terr->dirt = 2; terr->stone = 3; terr->tuft = 4;
	terr->tuft_rate = 0.20f; // dense swaying grass
	W.terrain = terr;
	for (int sz = 0; sz < 2; sz++)
		for (int sx = 0; sx < 2; sx++)
			W.gen_column_now(sx, sz);

	Graph G;
	Body body;
	G.init({ 0, 0, 0, 128, 96, 128 }, body);
	G.load([&](const Box &c, std::vector<uint8_t> &out) {
		vw::Padded P;
		{
			vw::World::ReadGuard rg(W);
			W.fill_padded(c.x0, c.y0, c.z0, c.x1 - c.x0, c.y1 - c.y0, c.z1 - c.z0, P);
		}
		const int bx = c.x1 - c.x0, bz = c.z1 - c.z0;
		for (int y = c.y0; y < c.y1; y++)
			for (int z = c.z0; z < c.z1; z++)
				for (int x = c.x0; x < c.x1; x++)
					out[(size_t)(x - c.x0) + (size_t)bx * ((size_t)(z - c.z0) + (size_t)bz * (size_t)(y - c.y0))] = W.solid_tab[P.at(x, y, z)];
	}, G.region());
	G.build_all(4);

	int h_start = 0, tuft_s = 0, h_goal = 0, tuft_g = 0;
	terr->column(16, 16, h_start, tuft_s);
	terr->column(110, 110, h_goal, tuft_g);
	const PathResult pr = G.find_path(16.0f, (float)(h_start + 1), 16.0f, 110.0f, (float)(h_goal + 1), 110.0f, Caps{});
	std::string why;
	const bool ok = validate_path(G, pr, Caps{}, why);
	check(ok && G.node_count() > 10000,
		"VoxelWorld HeightfieldTerrain integration (swaying grass non-solid, sloped path valid)",
		"nodes=" + std::to_string(G.node_count()) + " raw=" + std::to_string(pr.raw.size()) + " smooth=" + std::to_string(pr.cells.size()) + (ok ? "" : " err=" + why));
}

void bench_perf() {
	Body body;
	// 1) 64^3 section build perf (p50 / p95 over 25 runs, 1t and 4t)
	Grid sec(64, 64, 64);
	for (int z = 0; z < 64; z++)
		for (int x = 0; x < 64; x++) {
			const int h = 8 + (int)std::round(4.0 * std::sin(x * 0.12) * std::cos(z * 0.12));
			sec.fill(x, 0, z, x + 1, h, z + 1, 1);
		}
	// Add a small two-storey structure inside the 64^3 section
	sec.fill(16, 8, 16, 48, 36, 18, 1);
	sec.fill(16, 8, 46, 48, 36, 48, 1);
	sec.fill(16, 36, 16, 48, 37, 48, 1);
	sec.fill(26, 8, 46, 40, 36, 48, 0); // doorway

	Graph Gs;
	Gs.init({ 0, 0, 0, 64, 64, 64 }, body);
	Gs.load(sec.reader(), Gs.region());
	std::vector<double> t_1t, t_4t;
	for (int r = 0; r < 25; r++) {
		auto a = std::chrono::steady_clock::now();
		Gs.build_all(1);
		auto b = std::chrono::steady_clock::now();
		t_1t.push_back(std::chrono::duration<double, std::milli>(b - a).count());
	}
	for (int r = 0; r < 25; r++) {
		auto a = std::chrono::steady_clock::now();
		Gs.build_all(4);
		auto b = std::chrono::steady_clock::now();
		t_4t.push_back(std::chrono::duration<double, std::milli>(b - a).count());
	}
	const double sec_p50_1t = percentile(t_1t, 0.50), sec_p95_1t = percentile(t_1t, 0.95);
	const double sec_p50_4t = percentile(t_4t, 0.50), sec_p95_4t = percentile(t_4t, 0.95);
	std::printf("[PERF] 64^3 section build (1t): p50=%.3f ms  p95=%.3f ms  nodes=%lld\n",
		sec_p50_1t, sec_p95_1t, (long long)Gs.node_count());
	std::printf("[PERF] 64^3 section build (4t): p50=%.3f ms  p95=%.3f ms\n",
		sec_p50_4t, sec_p95_4t);
	check(sec_p50_1t < 25.0 && sec_p50_4t < 25.0, "Perf gate: 64^3 section build p50 < 25 ms",
		"1t_p50=" + std::to_string(sec_p50_1t) + "ms 1t_p95=" + std::to_string(sec_p95_1t) +
		"ms 4t_p50=" + std::to_string(sec_p50_4t) + "ms 4t_p95=" + std::to_string(sec_p95_4t) + "ms");

	// 2) Dirty-box incremental rebuild perf (burned door 14x34x2 inside 128x96x128 cottage)
	CottageFixture F;
	Graph Gc;
	Gc.init({ 0, 0, 0, 128, 96, 128 }, body);
	Gc.load(F.g.reader(), Gc.region());
	Gc.build_all(1);
	std::vector<double> t_dirty;
	for (int r = 0; r < 25; r++) {
		const uint8_t v = (r & 1) ? 1 : 0;
		F.g.fill(F.front_door.x0, F.front_door.y0, F.front_door.z0, F.front_door.x1, F.front_door.y1, F.front_door.z1, v);
		auto a = std::chrono::steady_clock::now();
		Gc.update_from(F.g.reader(), F.front_door, 1);
		auto b = std::chrono::steady_clock::now();
		t_dirty.push_back(std::chrono::duration<double, std::milli>(b - a).count());
	}
	const double dirty_p50 = percentile(t_dirty, 0.50), dirty_p95 = percentile(t_dirty, 0.95);
	std::printf("[PERF] Dirty-box rebuild (14x34x2 doorway in 128x96x128): p50=%.3f ms  p95=%.3f ms\n", dirty_p50, dirty_p95);
	check(dirty_p50 < 10.0, "Perf gate: dirty-box rebuild p50 < 10 ms",
		"p50=" + std::to_string(dirty_p50) + "ms p95=" + std::to_string(dirty_p95) + "ms");

	// 3) 100 m path query perf (100 m = 1600 voxels) on realistic sloped terrain + obstacle walls!
	// Region: 1664 x 64 x 192 (~319k columns)
	const int LX = 1664, LY = 64, LZ = 192;
	Graph Glong;
	Glong.init({ 0, 0, 0, LX, LY, LZ }, body);
	// Build undulating outdoor valley with alternating staggered walls/gates every 160 voxels
	Glong.load([&](const Box &c, std::vector<uint8_t> &out) {
		const int bx = c.x1 - c.x0, bz = c.z1 - c.z0;
		for (int z = c.z0; z < c.z1; z++)
			for (int x = c.x0; x < c.x1; x++) {
				const int h = 6 + (int)std::round(4.0 * std::sin(x * 0.015) + 3.0 * std::cos(z * 0.04));
				bool wall = false;
				if ((x % 160) >= 80 && (x % 160) < 83) {
					const int idx = x / 160;
					const int gate_z = (idx & 1) ? 48 : 144;
					if (std::abs(z - gate_z) > 14) wall = true;
				}
				const int top = wall ? std::min(LY, h + 30) : h;
				for (int y = c.y0; y < std::min(c.y1, top); y++)
					out[(size_t)(x - c.x0) + (size_t)bx * ((size_t)(z - c.z0) + (size_t)bz * (size_t)(y - c.y0))] = 1;
			}
	}, Glong.region());
	auto tb0 = std::chrono::steady_clock::now();
	Glong.build_all(4);
	const double long_build_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - tb0).count();

	std::vector<double> t_q;
	int q_ok = 0;
	int64_t total_raw = 0, total_smooth = 0;
	for (int i = 0; i < 40; i++) {
		const float z0 = 24.0f + (float)((i * 19) % 144);
		const float z1 = 24.0f + (float)(((i * 37) + 72) % 144);
		const float x0 = 16.0f + (float)(i % 16);
		const float x1 = 1624.0f + (float)(i % 16); // >= 1600 voxels = 100 m!
		const float y0 = 6.0f + (float)std::round(4.0 * std::sin(x0 * 0.015) + 3.0 * std::cos(z0 * 0.04));
		const float y1 = 6.0f + (float)std::round(4.0 * std::sin(x1 * 0.015) + 3.0 * std::cos(z1 * 0.04));
		auto a = std::chrono::steady_clock::now();
		const PathResult pr = Glong.find_path(x0, y0, z0, x1, y1, z1, Caps{});
		auto b = std::chrono::steady_clock::now();
		t_q.push_back(std::chrono::duration<double, std::milli>(b - a).count());
		if (pr.ok) { q_ok++; total_raw += (int64_t)pr.raw.size(); total_smooth += (int64_t)pr.cells.size(); }
	}
	const double q_p50 = percentile(t_q, 0.50), q_p95 = percentile(t_q, 0.95);
	std::printf("[PERF] 100m (1600-vox) query (%d/40 ok, avg raw=%lld smooth=%lld, map build 4t=%.1fms): p50=%.2f ms  p95=%.2f ms\n",
		q_ok, (long long)(q_ok ? total_raw / q_ok : 0), (long long)(q_ok ? total_smooth / q_ok : 0), long_build_ms, q_p50, q_p95);
	check(q_ok == 40 && q_p50 < 160.0,
		"Perf gate: 100m (1600-vox) path query 40/40 ok & p50 < 160 ms (shared-host budget)",
		"ok=" + std::to_string(q_ok) + "/40 p50=" + std::to_string(q_p50) + "ms p95=" + std::to_string(q_p95) + "ms");
}

}  // namespace

int main() {
	std::setvbuf(stdout, nullptr, _IONBF, 0);
	std::printf("=== Track NAV Native C++ Gate Suite ===\n");
	test_ref_stand_parity_and_control();
	test_cottage_links_validity_and_coverage();
	test_corner_cutting_and_slope_controls();
	test_incremental_rebuild_and_controls();
	test_determinism_and_multithread_safety();
	test_fix_pass_gates();
	test_voxel_world_integration();
	bench_perf();
	std::printf("=== Summary: %d passed, %d failed ===\n", g_pass, g_fail);
	return g_fail == 0 ? 0 : 1;
}
