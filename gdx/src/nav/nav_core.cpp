// Voxel navigation core: see nav_core.h and docs/NAV.md.
#include "nav_core.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>
#include <limits>
#include <mutex>
#include <thread>

namespace nav {

int dir_of(int dx, int dz) {
	for (int d = 0; d < 8; d++)
		if (DX[d] == dx && DZ[d] == dz) return d;
	return -1;
}

Box Box::clipped(const Box &o) const {
	Box r{ std::max(x0, o.x0), std::max(y0, o.y0), std::max(z0, o.z0), std::min(x1, o.x1), std::min(y1, o.y1), std::min(z1, o.z1) };
	if (r.empty()) return Box{};
	return r;
}

namespace {

// Circular rings for wall-clearance computation (distances 1, 2, 3 in stand-grid space).
constexpr std::array<int, 2> CLR_R1[8] = {
	{ 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 }
};
constexpr std::array<int, 2> CLR_R2[12] = {
	{ 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 },
	{ 2, 1 }, { 2, -1 }, { -2, 1 }, { -2, -1 },
	{ 1, 2 }, { -1, 2 }, { 1, -2 }, { -1, -2 }
};
constexpr std::array<int, 2> CLR_R3[16] = {
	{ 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 },
	{ 3, 1 }, { 3, -1 }, { -3, 1 }, { -3, -1 },
	{ 1, 3 }, { -1, 3 }, { 1, -3 }, { -1, -3 },
	{ 2, 2 }, { 2, -2 }, { -2, 2 }, { -2, -2 }
};

Body sanitize_body(Body b) {
	if (!std::isfinite(b.radius)) b.radius = 4.5f;
	b.radius = std::clamp(b.radius, 0.0f, 32.0f);
	b.height = std::clamp(b.height, 1, 512);
	b.step = std::clamp(b.step, 0, std::max(0, b.height - 1));
	b.max_drop = std::clamp(b.max_drop, 0, 512);
	if (!std::isfinite(b.slope)) b.slope = 1.1f;
	b.slope = std::clamp(b.slope, 0.0f, 64.0f);
	b.look = std::clamp(b.look, 1, 64);
	if (!std::isfinite(b.margin)) b.margin = 0.16f;
	b.margin = std::clamp(b.margin, 0.0f, 2.0f);
	return b;
}

int compute_pinch_r(const Body &b) {
	if (b.radius < 1.0f || b.margin <= 0.0f) return 0;
	const int pr = (int)std::floor(b.radius) + 1;
	// Opposing walls at -pr and +pr leave clear width (2*pr - 1). Reject when narrower than 2*(R + margin).
	if ((float)(2 * pr - 1) < 2.0f * (b.radius + b.margin) - 1e-4f) return pr;
	return 0;
}

int compute_pinch_y_off(const Body &b, int pr) {
	// Analytical CapsuleShape3D + safe_margin + _step_up clearance height at half-gap (pr - 0.5):
	// During a +step lift, the lower hemisphere clears opposing obstacles up to height
	//   step + R - sqrt(R^2 - (half_gap - margin)^2).
	// For default human (R=4.5, step=4, margin=0.16, pr=5): half_gap=4.5 -> y_off=7,
	// so low benches (h<=7) pass with 0 mantles while h>=8 furniture & full-height w=9 doorways jam.
	if (pr <= 0) return b.step;
	const float half_gap = (float)pr - 0.5f;
	const float avail = std::max(0.0f, half_gap - b.margin);
	if (avail >= b.radius) return b.height;
	const float dy = std::sqrt(std::max(0.0f, b.radius * b.radius - avail * avail));
	const int off = b.step + std::max(0, (int)std::floor(b.radius - dy));
	return std::clamp(off, b.step, std::max(b.step, b.height - 1));
}

// 4-ary min-heap for A* open list (strict (f, h, node_id) tie-breaking).
inline uint64_t pack_fh(int64_t f, int64_t h) {
	const uint64_t uf = (uint64_t)std::clamp<int64_t>(f, 0, 0xFFFFFFFFll);
	const uint64_t uh = (uint64_t)std::clamp<int64_t>(h, 0, 0xFFFFFFFFll);
	return (uf << 32) | uh;
}

template <typename E>
inline bool heap_less(const E &a, const E &b) {
	return (a.fh != b.fh) ? (a.fh < b.fh) : (a.n < b.n);
}

template <typename E>
inline void heap_push(std::vector<E> &h, const E &v) {
	size_t i = h.size();
	h.push_back(v);
	while (i > 0) {
		const size_t p = (i - 1) >> 2;
		if (!heap_less(v, h[p])) break;
		h[i] = h[p];
		i = p;
	}
	h[i] = v;
}

template <typename E>
inline E heap_pop(std::vector<E> &h) {
	const E top = h[0];
	const E last = h.back();
	h.pop_back();
	const size_t n = h.size();
	if (n > 0) {
		size_t i = 0;
		for (;;) {
			const size_t c0 = (i << 2) + 1;
			if (c0 >= n) break;
			size_t best = c0;
			const size_t cend = std::min(n, c0 + 4);
			for (size_t c = c0 + 1; c < cend; c++)
				if (heap_less(h[c], h[best])) best = c;
			if (!heap_less(h[best], last)) break;
			h[i] = h[best];
			i = best;
		}
		h[i] = last;
	}
	return top;
}

}  // namespace

// ---------------------------------------------------------------- voxels

void Graph::init(const Box &region, const Body &b) {
	UniqueGuard lk(*this);
	body = sanitize_body(b);
	reg = region;
	nx = std::max(0, reg.x1 - reg.x0);
	ny = std::clamp(reg.y1 - reg.y0, 0, 32767);
	nz = std::max(0, reg.z1 - reg.z0);
	reg.x1 = reg.x0 + nx;
	reg.y1 = reg.y0 + ny;
	reg.z1 = reg.z0 + nz;
	wpc = (ny + 63) / 64;
	ntx = (nx + TS - 1) / TS;
	ntz = (nz + TS - 1) / TS;
	last_build_ms = 0.0;
	raw.assign((size_t)nx * nz * wpc, 0);
	eff = raw;
	nostand.assign((size_t)nx * nz * wpc, 0);
	tiles.assign((size_t)ntx * ntz, Tile{});
	base.assign(tiles.size() + 1, 0);
	total = 0;
	disc.clear();
	disc_sag.clear();
	const float R = body.radius;
	const float R2 = R * R + 1e-5f;
	const int rr = (int)std::floor(R) + 1;
	for (int dz = -rr; dz <= rr; dz++)
		for (int dx = -rr; dx <= rr; dx++) {
			if (dx == 0 && dz == 0) continue;
			if ((float)(dx * dx + dz * dz) <= R2) {
				const float ex = std::max(std::abs(dx) - 0.5f, 0.0f);
				const float ez = std::max(std::abs(dz) - 0.5f, 0.0f);
				const float d = std::sqrt(ex * ex + ez * ez);
				const float sag = (d < R) ? (R - std::sqrt(std::max(0.0f, R * R - d * d))) : R;
				disc.push_back({ dx, dz });
				disc_sag.push_back(sag);
			}
		}
	pinch_r = compute_pinch_r(body);
	pinch_y_off = compute_pinch_y_off(body, pinch_r);
	door_v.clear();
	stair_v.clear();
	ladder_v.clear();
	ladder_edges.clear();
	for (Tile &t : tiles) t.cs.assign(TS * TS + 1, 0);
	finish();
}

void Graph::load_locked(const SolidFn &src, const Box &b) {
	const Box c = b.clipped(reg);
	if (c.empty()) return;
	std::vector<uint8_t> buf;
	const int bx = c.x1 - c.x0, by = c.y1 - c.y0, bz = c.z1 - c.z0;
	buf.assign((size_t)bx * by * bz, 0);
	src(c, buf);
	for (int z = c.z0; z < c.z1; z++)
		for (int x = c.x0; x < c.x1; x++) {
			const size_t off = (size_t)col(x - reg.x0, z - reg.z0) * wpc;
			uint64_t *w = &raw[off];
			uint64_t *ns = &nostand[off];
			for (int y = c.y0; y < c.y1; y++) {
				const int ry = y - reg.y0;
				const uint8_t v = buf[(size_t)(x - c.x0) + (size_t)bx * ((z - c.z0) + (size_t)bz * (y - c.y0))];
				const uint64_t bit = 1ull << (ry & 63);
				if (v & VOX_SOLID) w[ry >> 6] |= bit;
				else w[ry >> 6] &= ~bit;
				if (v & VOX_NOSTAND) ns[ry >> 6] |= bit;
				else ns[ry >> 6] &= ~bit;
			}
		}
	refresh_eff({ c.x0 - reg.x0, c.y0 - reg.y0, c.z0 - reg.z0, c.x1 - reg.x0, c.y1 - reg.y0, c.z1 - reg.z0 });
}

void Graph::load(const SolidFn &src, const Box &b) {
	UniqueGuard lk(*this);
	load_locked(src, b);
}

void Graph::set_solid(int x, int y, int z, bool s) {
	UniqueGuard lk(*this);
	if (!reg.contains(x, y, z)) return;
	const int rx = x - reg.x0, ry = y - reg.y0, rz = z - reg.z0;
	uint64_t &w = raw[(size_t)col(rx, rz) * wpc + (ry >> 6)];
	if (s) w |= (1ull << (ry & 63));
	else w &= ~(1ull << (ry & 63));
	refresh_eff({ rx, ry, rz, rx + 1, ry + 1, rz + 1 });
}

void Graph::set_nostand(int x, int y, int z, bool ns) {
	UniqueGuard lk(*this);
	if (!reg.contains(x, y, z)) return;
	const int rx = x - reg.x0, ry = y - reg.y0, rz = z - reg.z0;
	uint64_t &w = nostand[(size_t)col(rx, rz) * wpc + (ry >> 6)];
	if (ns) w |= (1ull << (ry & 63));
	else w &= ~(1ull << (ry & 63));
}

void Graph::add_no_stand_box(const Box &b, int threads) {
	UniqueGuard lk(*this);
	const Box c = b.clipped(reg);
	if (c.empty()) return;
	for (int z = c.z0; z < c.z1; z++)
		for (int x = c.x0; x < c.x1; x++) {
			const size_t off = (size_t)col(x - reg.x0, z - reg.z0) * wpc;
			for (int y = c.y0; y < c.y1; y++) {
				const int ry = y - reg.y0;
				nostand[off + (ry >> 6)] |= (1ull << (ry & 63));
			}
		}
	rebuild_box_locked(c, threads);
}

bool Graph::raw_solid_locked(int x, int y, int z) const {
	if (y < reg.y0) return true;
	if (!reg.contains(x, y, z)) return false;
	const int ry = y - reg.y0;
	return (raw[(size_t)col(x - reg.x0, z - reg.z0) * wpc + (ry >> 6)] >> (ry & 63)) & 1;
}

bool Graph::solid_locked(int x, int y, int z) const {
	if (y < reg.y0) return true;
	if (!reg.contains(x, y, z)) return false;
	return bit_eff(col(x - reg.x0, z - reg.z0), y - reg.y0);
}

bool Graph::raw_solid(int x, int y, int z) const {
	SharedGuard lk(*this);
	return raw_solid_locked(x, y, z);
}

bool Graph::solid(int x, int y, int z) const {
	SharedGuard lk(*this);
	return solid_locked(x, y, z);
}

bool Graph::capsule_clear_locked(float px, float py, float pz) const {
	if (!std::isfinite(px) || !std::isfinite(py) || !std::isfinite(pz)) return false;
	if (nx <= 0 || ny <= 0 || nz <= 0) return false;
	if (px < (float)reg.x0 || px >= (float)reg.x1 || pz < (float)reg.z0 || pz >= (float)reg.z1) return false;
	if (py < (float)reg.y0 - 0.01f || py >= (float)reg.y1) return false;
	const int y = (int)std::floor(py + 0.01f);
	if (y < reg.y0 || y >= reg.y1) return false;
	const int cx = (int)std::floor(px), cz = (int)std::floor(pz);
	if (cx < reg.x0 || cx >= reg.x1 || cz < reg.z0 || cz >= reg.z1) return false;
	if (any_eff(col(cx - reg.x0, cz - reg.z0), y - reg.y0, y - reg.y0 + body.height)) return false;
	const float R2 = body.radius * body.radius;
	const int rr = (int)std::ceil(body.radius) + 1;
	for (int dz = -rr; dz <= rr; dz++)
		for (int dx = -rr; dx <= rr; dx++) {
			const int qx = cx + dx, qz = cz + dz;
			const float ex = std::max({ (float)qx - px, 0.0f, px - (float)(qx + 1) });
			const float ez = std::max({ (float)qz - pz, 0.0f, pz - (float)(qz + 1) });
			if (ex * ex + ez * ez >= R2) continue;
			if (qx < reg.x0 || qx >= reg.x1 || qz < reg.z0 || qz >= reg.z1) return false;
			if (any_eff(col(qx - reg.x0, qz - reg.z0), y - reg.y0 + body.step, y - reg.y0 + body.height)) return false;
		}
	return true;
}

bool Graph::capsule_clear(float px, float py, float pz) const {
	SharedGuard lk(*this);
	return capsule_clear_locked(px, py, pz);
}

void Graph::stand_point(int x, int y, int z, float &ox, float &oz) const {
	SharedGuard lk(*this);
	ox = x + 0.5f;
	oz = z + 0.5f;
	if (capsule_clear_locked(ox, (float)y, oz)) return;
	// Deterministic small sub-voxel nudge inside [x+0.15, x+0.85] x [z+0.15, z+0.85] for 69-col corner stands.
	static constexpr float OFF[16][2] = {
		{ 0.25f, 0.0f }, { -0.25f, 0.0f }, { 0.0f, 0.25f }, { 0.0f, -0.25f },
		{ 0.25f, 0.25f }, { 0.25f, -0.25f }, { -0.25f, 0.25f }, { -0.25f, -0.25f },
		{ 0.35f, 0.0f }, { -0.35f, 0.0f }, { 0.0f, 0.35f }, { 0.0f, -0.35f },
		{ 0.35f, 0.35f }, { 0.35f, -0.35f }, { -0.35f, 0.35f }, { -0.35f, -0.35f },
	};
	for (const auto &o : OFF) {
		const float tx = x + 0.5f + o[0], tz = z + 0.5f + o[1];
		if (capsule_clear_locked(tx, (float)y, tz)) {
			ox = tx;
			oz = tz;
			return;
		}
	}
}

void Graph::stand_points(const std::vector<std::array<int, 3>> &cells, std::vector<std::array<float, 3>> &out) const {
	SharedGuard lk(*this);
	out.resize(cells.size());
	static constexpr float OFF[16][2] = {
		{ 0.25f, 0.0f }, { -0.25f, 0.0f }, { 0.0f, 0.25f }, { 0.0f, -0.25f },
		{ 0.25f, 0.25f }, { 0.25f, -0.25f }, { -0.25f, 0.25f }, { -0.25f, -0.25f },
		{ 0.35f, 0.0f }, { -0.35f, 0.0f }, { 0.0f, 0.35f }, { 0.0f, -0.35f },
		{ 0.35f, 0.35f }, { 0.35f, -0.35f }, { -0.35f, 0.35f }, { -0.35f, -0.35f },
	};
	for (size_t i = 0; i < cells.size(); i++) {
		const int x = cells[i][0], y = cells[i][1], z = cells[i][2];
		float ox = x + 0.5f, oz = z + 0.5f;
		if (!capsule_clear_locked(ox, (float)y, oz)) {
			for (const auto &o : OFF) {
				const float tx = x + 0.5f + o[0], tz = z + 0.5f + o[1];
				if (capsule_clear_locked(tx, (float)y, tz)) { ox = tx; oz = tz; break; }
			}
		}
		out[i] = { ox, (float)y, oz };
	}
}

bool Graph::bit_eff(int c, int y) const {
	if (y < 0) return true;
	if (y >= ny) return false;
	return (eff[(size_t)c * wpc + (y >> 6)] >> (y & 63)) & 1;
}

bool Graph::bit_nostand(int c, int y) const {
	if (y < 0 || y >= ny) return false;
	return (nostand[(size_t)c * wpc + (y >> 6)] >> (y & 63)) & 1;
}

bool Graph::any_eff(int c, int lo, int hi) const {
	if (lo < 0) return true;
	if (hi > ny) hi = ny;
	if (hi <= lo) return false;
	const uint64_t *w = &eff[(size_t)c * wpc];
	int y = lo;
	while (y < hi) {
		const int k = y >> 6, b0 = y & 63;
		const int b1 = std::min(64, b0 + (hi - y));
		const uint64_t m = (b1 - b0 == 64) ? ~0ull : (((1ull << (b1 - b0)) - 1) << b0);
		if (w[k] & m) return true;
		y += b1 - b0;
	}
	return false;
}

// Door openings are dynamic space: their voxels never count for the graph (the leaf is the door's state).
void Graph::refresh_eff(const Box &rb) {
	const Box c = rb.clipped({ 0, 0, 0, nx, ny, nz });
	if (c.empty()) return;
	for (int z = c.z0; z < c.z1; z++)
		for (int x = c.x0; x < c.x1; x++) {
			const size_t o = (size_t)col(x, z) * wpc;
			for (int k = 0; k < wpc; k++) eff[o + k] = raw[o + k];
			for (const Door &d : door_v) {
				if (!d.alive || d.box.empty()) continue;
				const int ax = x + reg.x0, az = z + reg.z0;
				if (ax < d.box.x0 || ax >= d.box.x1 || az < d.box.z0 || az >= d.box.z1) continue;
				for (int y = std::max(0, d.box.y0 - reg.y0); y < std::min(ny, d.box.y1 - reg.y0); y++)
					eff[o + (y >> 6)] &= ~(1ull << (y & 63));
			}
		}
}

// ---------------------------------------------------------------- build

// Check whether a solid obstruction in disc column (qx, qz) at [y+S, y+H) is actually a continuous walkable ramp
// (every column step along the line from (x, z) to (qx, qz) rises <= S, clear above top for H, and top <= y+S+LIFT+1).
bool Graph::ramp_col_ok(int x, int z, int y, int qx, int qz, int &out_top) const {
	const int S = body.step, H = body.height;
	const int cq = col(qx, qz);
	const int max_top = y + S + SLOPE_LIFT + 2;
	if (any_eff(cq, max_top, y + H)) return false;   // wall, pillar, tall furniture, or ceiling
	int s_top = max_top - 1;
	while (s_top >= y + S && !bit_eff(cq, s_top)) s_top--;
	if (s_top < y + S) return false;
	const int top = s_top + 1;
	if (any_eff(cq, top, top + H)) return false;     // low overhang/ceiling over the slope
	if (bit_nostand(cq, s_top)) return false;        // non-walkable surface (bed/pallet)

	// Walk discrete line from (x, z) to (qx, qz) ensuring continuous step <= S (rejects 5+ sheer curbs, benches, beds)
	const int adx = std::abs(qx - x), adz = std::abs(qz - z);
	const int sx = (qx > x) ? 1 : -1, sz = (qz > z) ? 1 : -1;
	int px = x, pz = z, ix = 0, iz = 0;
	int cur_top = y;
	while (ix < adx || iz < adz) {
		const int lhs = (1 + 2 * ix) * adz, rhs = (1 + 2 * iz) * adx;
		if (lhs == rhs) { px += sx; pz += sz; ix++; iz++; }
		else if (lhs < rhs) { px += sx; ix++; }
		else { pz += sz; iz++; }
		if (!in_xz(px, pz)) return false;
		const int cp = col(px, pz);
		int ptop = cur_top;
		if (bit_eff(cp, ptop)) {
			int k = 1;
			while (k <= S && bit_eff(cp, cur_top + k)) k++;
			if (k > S) return false;                 // sheer vertical rise > step: obstacle, not ramp
			ptop = cur_top + k;
		} else {
			int d = 0;
			while (d < S && ptop > 0 && !bit_eff(cp, ptop - 1)) { ptop--; d++; }
		}
		if (any_eff(cp, ptop, ptop + H)) return false;
		cur_top = ptop;
	}
	if (cur_top != top) return false;
	out_top = top;
	return true;
}

void Graph::build_tile_stands(int t) {
	Tile &T = tiles[t];
	const int tx = t % ntx, tz = t / ntx;
	T.cs.assign(TS * TS + 1, 0);
	T.y.clear();
	T.door.clear();
	T.stair.clear();
	T.clr.clear();
	T.lift.clear();
	const int H = body.height, S = body.step;
	const int f = fault.load(std::memory_order_relaxed);
	// doors / stairs touching this tile (absolute coords)
	const int ax0 = reg.x0 + tx * TS, az0 = reg.z0 + tz * TS;
	std::vector<int> dl, sl;
	for (int i = 0; i < (int)door_v.size(); i++) {
		const Door &d = door_v[i];
		if (d.alive && !d.box.empty() && d.box.x0 < ax0 + TS && d.box.x1 > ax0 && d.box.z0 < az0 + TS && d.box.z1 > az0) dl.push_back(i);
	}
	for (int i = 0; i < (int)stair_v.size(); i++) {
		const Stair &s = stair_v[i];
		if (s.alive && !s.box.empty() && s.box.x0 < ax0 + TS && s.box.x1 > ax0 && s.box.z0 < az0 + TS && s.box.z1 > az0) sl.push_back(i);
	}
	const size_t n_disc = disc.size();
	std::vector<int> col_top;
	for (int lz = 0; lz < TS; lz++)
		for (int lx = 0; lx < TS; lx++) {
			const int li = lz * TS + lx;
			T.cs[li] = (uint16_t)T.y.size();
			const int x = tx * TS + lx, z = tz * TS + lz;
			if (x >= nx || z >= nz) continue;
			const int c = col(x, z);
			const uint64_t *w = &eff[(size_t)c * wpc];
			const uint64_t *ns = &nostand[(size_t)c * wpc];
			uint64_t prevtop = 0, prevns = 0;
			for (int k = 0; k < wpc; k++) {
				const uint64_t s = w[k];
				const uint64_t nsk = ns[k];
				const uint64_t prev_is_solid = (s << 1) | prevtop;
				const uint64_t prev_is_ns = (nsk << 1) | prevns;
				uint64_t cand = prev_is_solid & ~s & ~prev_is_ns;   // solid(y-1) && !solid(y) && !nostand(y-1)
				prevtop = s >> 63;
				prevns = nsk >> 63;
				if (k == wpc - 1 && (ny & 63)) cand &= (1ull << (ny & 63)) - 1;
				while (cand) {
					const int b = __builtin_ctzll(cand);
					cand &= cand - 1;
					const int y = k * 64 + b;
					if (y < 1) continue;
					if (any_eff(c, y, y + H)) continue;           // centre column: the whole body
					bool ok = true;
					float rest_y = (float)y;
					bool used_ramp = false;
					if (f != 2) {
						for (size_t di = 0; di < n_disc; di++) {
							const int qx = x + disc[di][0], qz = z + disc[di][1];
							if (!in_xz(qx, qz)) { ok = false; break; }
							const int cq = col(qx, qz);
							if (!any_eff(cq, y, y + H)) continue; // fast path: completely air from y to y+H
							if (!any_eff(cq, y + S, y + H)) {
								// Low step/slope inside [y, y + S): compute rounded-bottom lift (walk_rule.gd)
								int st = y + S - 1;
								while (st >= y && !bit_eff(cq, st)) st--;
								if (st >= y) {
									const float ry = (float)(st + 1) - disc_sag[di];
									if (ry > rest_y) rest_y = ry;
								}
								continue;
							}
							// Solid inside [y + S, y + H): allow ONLY if continuous walkable ramp
							int rtop = 0;
							if (!ramp_col_ok(x, z, y, qx, qz, rtop)) { ok = false; break; }
							used_ramp = true;
							const float ry = (float)rtop - disc_sag[di];
							if (ry > rest_y) rest_y = ry;
						}
						if (ok && used_ramp) {
							if (rest_y - (float)y > (float)SLOPE_LIFT) ok = false;
							const int lift_ceil = (int)std::ceil(rest_y);
							if (ok && any_eff(c, y, lift_ceil + H)) ok = false;
							if (ok) {
								for (size_t di = 0; di < n_disc; di++) {
									const int cq = col(x + disc[di][0], z + disc[di][1]);
									if (any_eff(cq, lift_ceil + S + 2, lift_ceil + H)) { ok = false; break; }
								}
							}
						}
						// Opposing-wall pinch check (RigActor safe_margin: rejects w=9 doorways & h>=8 furniture pinches, passes h<=7 benches & w>=10)
						if (ok && pinch_r > 0) {
							const int y_lo = (int)std::ceil(rest_y) + pinch_y_off;
							const int y_hi = (int)std::ceil(rest_y) + H;
							const bool xl = !in_xz(x - pinch_r, z) || any_eff(col(x - pinch_r, z), y_lo, y_hi);
							const bool xr = !in_xz(x + pinch_r, z) || any_eff(col(x + pinch_r, z), y_lo, y_hi);
							if (xl && xr) ok = false;
							if (ok) {
								const bool zl = !in_xz(x, z - pinch_r) || any_eff(col(x, z - pinch_r), y_lo, y_hi);
								const bool zr = !in_xz(x, z + pinch_r) || any_eff(col(x, z + pinch_r), y_lo, y_hi);
								if (zl && zr) ok = false;
							}
						}
					}
					if (!ok) continue;
					if (T.y.size() >= 65534 || (int)T.y.size() - T.cs[li] >= 254) break;
					T.y.push_back((int16_t)y);
					const int lq = std::clamp((int)std::round((rest_y - (float)y) * 4.0f), 0, 255);
					T.lift.push_back((uint8_t)lq);
					const int axx = x + reg.x0, azz = z + reg.z0, ay = y + reg.y0;
					uint16_t dtag = NONE16, stag = NONE16;
					for (int i : dl) {
						const Box &bb = door_v[i].box;
						if (axx >= bb.x0 && axx < bb.x1 && azz >= bb.z0 && azz < bb.z1 && ay >= bb.y0 - S && ay < bb.y1) {
							if (dtag == NONE16 || door_v[i].id < door_v[dtag].id) dtag = (uint16_t)i;
						}
					}
					for (int i : sl) {
						const Box &bb = stair_v[i].box;
						// Strict half-open [from, to) matching Box::contains and rebuild_box_locked
						if (axx >= bb.x0 && axx < bb.x1 && azz >= bb.z0 && azz < bb.z1 && ay >= bb.y0 && ay < bb.y1) {
							if (stag == NONE16 || stair_v[i].id < stair_v[stag].id) stag = (uint16_t)i;
						}
					}
					T.door.push_back(dtag);
					T.stair.push_back(stag);
				}
			}
		}
	T.cs[TS * TS] = (uint16_t)T.y.size();
	T.nb.assign(T.y.size() * 8, NONE8);
	T.clr.assign(T.y.size(), 0);
}

// Stand in column (x, z) (region-relative) with y in [lo, hi], nearest to pref (ties: lower). Returns layer.
uint32_t Graph::find_layer(int x, int z, int lo, int hi, int pref, uint8_t &layer) const {
	layer = NONE8;
	if (!in_xz(x, z)) return NONE32;
	const int t = (z >> 4) * ntx + (x >> 4);
	const Tile &T = tiles[t];
	const int li = ((z & 15) << 4) | (x & 15);
	int best = -1, bd = 1 << 30;
	for (int i = T.cs[li]; i < T.cs[li + 1]; i++) {
		const int y = T.y[i];
		if (y < lo || y > hi) continue;
		const int d = std::abs(y - pref);
		if (d < bd) { bd = d; best = i - T.cs[li]; }
	}
	if (best < 0) return NONE32;
	layer = (uint8_t)best;
	return (uint32_t)(T.cs[li] + best);
}

void Graph::build_tile_edges(int t) {
	Tile &T = tiles[t];
	const int tx = t % ntx, tz = t / ntx;
	const int S = body.step, H = body.height;
	const int f = fault.load(std::memory_order_relaxed);
	for (int lz = 0; lz < TS; lz++)
		for (int lx = 0; lx < TS; lx++) {
			const int li = (lz << 4) | lx;
			const int x = (tx << 4) + lx, z = (tz << 4) + lz;
			for (int i = T.cs[li]; i < T.cs[li + 1]; i++) {
				const int ya = T.y[i];
				const float ra = (float)ya + 0.25f * (float)T.lift[i];

				// Compute stand wall-clearance clr in 0..3 using circular rings of nearby stands.
				uint8_t clr = 3;
				auto ring_ok = [&](const std::array<int, 2> *ring, int n) -> bool {
					for (int k = 0; k < n; k++) {
						uint8_t lb;
						if (find_layer(x + ring[k][0], z + ring[k][1], ya - 12, ya + 12, ya, lb) == NONE32)
							return false;
					}
					return true;
				};
				if (!ring_ok(CLR_R1, 8)) clr = 0;
				else if (!ring_ok(CLR_R2, 12)) clr = 1;
				else if (!ring_ok(CLR_R3, 16)) clr = 2;
				T.clr[i] = clr;

				// Precompute max headroom lift available over (x, z) + disc for H1 step-up headroom check (V2 F5).
				int max_up_clear = -1; // lazily computed only when an uphill neighbour exists

				for (int d = 0; d < 8; d++) {
					T.nb[(size_t)i * 8 + d] = NONE8;
					const int qx = x + DX[d], qz = z + DZ[d];
					uint8_t lb;
					if (find_layer(qx, qz, ya - body.max_drop, ya + S, ya, lb) == NONE32) continue;
					const Tile &Q = tiles[(qz >> 4) * ntx + (qx >> 4)];
					const uint32_t ql = Q.cs[((qz & 15) << 4) | (qx & 15)] + lb;
					const int yb = Q.y[ql];
					const float rb = (float)yb + 0.25f * (float)Q.lift[ql];

					if (d >= 4 && f != 1) {   // no corner cutting: both orthogonal cells are stands within a step
						uint8_t l1, l2;
						const int lo = std::max(ya, yb) - S, hi = std::min(ya, yb) + S;
						if (find_layer(x + DX[d], z, lo, hi, ya, l1) == NONE32) continue;
						if (find_layer(x, z + DZ[d], lo, hi, ya, l2) == NONE32) continue;
					}

					// H1 step-up headroom (SCALE.md §2 H1 / RigActor._step_up): lifting by (yb - ya) over a's disc must clear ceiling
					if (yb > ya && f != 2) {
						if (max_up_clear < 0) {
							max_up_clear = S;
							// Check how many voxels h in [1..S] above ya + H are clear across centre + disc
							for (int h = 1; h <= S; h++) {
								bool h_ok = !bit_eff(col(x, z), ya + H + h - 1);
								if (h_ok) {
									for (const auto &o : disc) {
										const int cx = x + o[0], cz = z + o[1];
										if (!in_xz(cx, cz) || bit_eff(col(cx, cz), ya + H + h - 1)) { h_ok = false; break; }
									}
								}
								if (!h_ok) { max_up_clear = h - 1; break; }
							}
						}
						if (yb - ya > max_up_clear) continue;
					}

					// walk_rule going rule: symmetric for uphill (yb > ya / rb > ra) AND downhill (yb < ya / rb < ra)
					if (f != 3) {
						if (yb > ya || rb > ra + 0.25f) {
							auto going_up_ok = [&](int gx, int gz, float len) -> bool {
								uint8_t l1;
								if (find_layer(x + gx, z + gz, ya - body.max_drop, ya + S, ya, l1) == NONE32) return true;
								const Tile &T1 = tiles[((z + gz) >> 4) * ntx + ((x + gx) >> 4)];
								const uint32_t i1 = T1.cs[(((z + gz) & 15) << 4) | ((x + gx) & 15)] + l1;
								int prev = T1.y[i1];
								const float r1 = (float)prev + 0.25f * (float)T1.lift[i1];
								if (prev <= ya && r1 <= ra + 0.25f) return true;
								if (r1 - ra > (float)S + 0.5f) return false;
								for (int k = 2; k <= body.look; k++) {
									uint8_t lk;
									const int px = x + gx * k, pz = z + gz * k;
									if (find_layer(px, pz, prev - S, prev + S, prev, lk) == NONE32) break;
									const Tile &P = tiles[(pz >> 4) * ntx + (px >> 4)];
									const uint32_t ik = P.cs[((pz & 15) << 4) | (px & 15)] + lk;
									const int yk = P.y[ik];
									const float rk = (float)yk + 0.25f * (float)P.lift[ik];
									if (rk - ra > (float)S + 0.5f + body.slope * (float)(k - 1) * len) return false;
									prev = yk;
								}
								return true;
							};
							bool ok = going_up_ok(DX[d], DZ[d], d >= 4 ? 1.41421f : 1.0f);
							if (ok && d >= 4) {
								if (!going_up_ok(DX[d], 0, 1.0f) || !going_up_ok(0, DZ[d], 1.0f)) ok = false;
							}
							if (!ok) continue;
						}
						if (yb < ya || rb < ra - 0.25f) {
							auto going_dn_ok = [&](int gx, int gz, float len) -> bool {
								uint8_t l1;
								if (find_layer(x + gx, z + gz, ya - body.max_drop, ya + S, ya, l1) == NONE32) return true;
								const Tile &T1 = tiles[((z + gz) >> 4) * ntx + ((x + gx) >> 4)];
								const uint32_t i1 = T1.cs[(((z + gz) & 15) << 4) | ((x + gx) & 15)] + l1;
								int prev = T1.y[i1];
								const float r1 = (float)prev + 0.25f * (float)T1.lift[i1];
								if (prev >= ya && r1 >= ra - 0.25f) return true;
								if (ra - r1 > (float)body.max_drop + 0.5f) return false;
								for (int k = 2; k <= body.look; k++) {
									uint8_t lk;
									const int px = x + gx * k, pz = z + gz * k;
									if (find_layer(px, pz, prev - body.max_drop, prev + S, prev, lk) == NONE32) break;
									const Tile &P = tiles[(pz >> 4) * ntx + (px >> 4)];
									const uint32_t ik = P.cs[((pz & 15) << 4) | (px & 15)] + lk;
									const int yk = P.y[ik];
									const float rk = (float)yk + 0.25f * (float)P.lift[ik];
									if (ra - rk > (float)body.max_drop + 0.5f + body.slope * (float)(k - 1) * len) return false;
									prev = yk;
								}
								return true;
							};
							bool ok = going_dn_ok(DX[d], DZ[d], d >= 4 ? 1.41421f : 1.0f);
							if (ok && d >= 4) {
								if (!going_dn_ok(DX[d], 0, 1.0f) || !going_dn_ok(0, DZ[d], 1.0f)) ok = false;
							}
							if (!ok) continue;
						}
					}
					T.nb[(size_t)i * 8 + d] = lb;
				}
			}
		}
}

void Graph::run_tiles(const std::vector<int> &ts, int threads, bool stands) {
	// Spawning OS threads for tiny tile batches (< 32 tiles, e.g. 64^3 = 16 tiles) costs more
	// than running inline on the calling thread, especially under host contention on Windows.
	const int max_useful = std::max(1, (int)ts.size() / 16);
	threads = std::clamp(threads, 1, std::min(32, max_useful));
	if (threads <= 1 || ts.size() < 32) {
		for (int t : ts) stands ? build_tile_stands(t) : build_tile_edges(t);
		return;
	}
	std::atomic<size_t> next{ 0 };
	auto worker = [&]() {
		for (;;) {
			const size_t i = next.fetch_add(1, std::memory_order_relaxed);
			if (i >= ts.size()) break;
			stands ? build_tile_stands(ts[i]) : build_tile_edges(ts[i]);
		}
	};
	std::vector<std::thread> th;
	th.reserve((size_t)(threads - 1));
	for (int k = 1; k < threads; k++) th.emplace_back(worker);
	worker();
	for (auto &t : th) t.join();
}

bool Graph::ladder_disc_clear(int rx, int rz, int y_lo, int y_hi) const {
	if (!in_xz(rx, rz)) return false;
	if (any_eff(col(rx, rz), y_lo, y_hi)) return false;
	const int y_disc_lo = y_lo + body.step;
	for (const auto &o : disc) {
		const int qx = rx + o[0], qz = rz + o[1];
		if (!in_xz(qx, qz) || any_eff(col(qx, qz), y_disc_lo, y_hi)) return false;
	}
	return true;
}

void Graph::finish() {
	base.assign(tiles.size() + 1, 0);
	uint32_t acc = 0;
	for (size_t t = 0; t < tiles.size(); t++) {
		base[t] = acc;
		acc += (uint32_t)tiles[t].y.size();
	}
	base[tiles.size()] = acc;
	total = acc;
	// ladders: resolve both ends to stands; validate full capsule shaft AND horizontal top-landing sweep
	ladder_edges.clear();
	for (size_t i = 0; i < ladder_v.size(); i++) {
		Ladder &L = ladder_v[i];
		L.valid = false;
		L.nb = L.nt = NONE32;
		L.why.clear();
		if (!L.alive) continue;
		auto snap = [&](int x, int y, int z) -> uint32_t {
			for (int dy : { 0, 1, -1 }) {
				const uint32_t n = node_at_locked(x, y + dy, z);
				if (n != NONE32) return n;
			}
			return NONE32;
		};
		L.nb = snap(L.bx, L.by, L.bz);
		L.nt = snap(L.tx, L.ty, L.tz);
		if (L.nb == NONE32) { L.why = "bottom is not a stand"; continue; }
		if (L.nt == NONE32) { L.why = "top is not a stand"; continue; }
		if (L.nb == L.nt) { L.why = "bottom equals top"; continue; }
		int nbx, nby, nbz, ntx_p, nty, ntz_p;
		node_pos_locked(L.nb, nbx, nby, nbz);
		node_pos_locked(L.nt, ntx_p, nty, ntz_p);
		if (std::max(std::abs(ntx_p - nbx), std::abs(ntz_p - nbz)) > 12) { L.why = "top too far from the shaft"; continue; }
		if (nty <= nby) { L.why = "top not above bottom"; continue; }
		const int rx = nbx - reg.x0, rz = nbz - reg.z0;
		const int rby = nby - reg.y0, rty = nty - reg.y0;
		// 1) Full capsule disc clearance along vertical climb shaft [rby, rty + height)
		if (!ladder_disc_clear(rx, rz, rby, rty + body.height)) { L.why = "shaft blocked"; continue; }
		// 2) Full capsule disc sweep along top landing transition (nbx, nty, nbz) -> (ntx_p, nty, ntz_p)
		bool top_ok = true;
		const int adx = std::abs(ntx_p - nbx), adz = std::abs(ntz_p - nbz);
		const int sx = (ntx_p > nbx) ? 1 : -1, sz = (ntz_p > nbz) ? 1 : -1;
		int px = nbx, pz = nbz, ix = 0, iz = 0;
		while (ix < adx || iz < adz) {
			const int lhs = (1 + 2 * ix) * adz, rhs = (1 + 2 * iz) * adx;
			if (lhs == rhs) { px += sx; pz += sz; ix++; iz++; }
			else if (lhs < rhs) { px += sx; ix++; }
			else { pz += sz; iz++; }
			if (!ladder_disc_clear(px - reg.x0, pz - reg.z0, rty, rty + body.height)) {
				top_ok = false;
				break;
			}
		}
		if (!top_ok) { L.why = "top landing blocked"; continue; }
		L.valid = true;
		ladder_edges.push_back({ L.nb, L.nt, (uint32_t)i });
		ladder_edges.push_back({ L.nt, L.nb, (uint32_t)i });
	}
	std::sort(ladder_edges.begin(), ladder_edges.end(), [&](const auto &a, const auto &b) {
		if (a[0] != b[0]) return a[0] < b[0];
		if (a[1] != b[1]) return a[1] < b[1];
		return ladder_v[a[2]].id < ladder_v[b[2]].id;
	});
	version++;
}

void Graph::build_all(int threads) {
	UniqueGuard lk(*this);
	const auto t0 = std::chrono::steady_clock::now();
	std::vector<int> ts(tiles.size());
	for (size_t i = 0; i < ts.size(); i++) ts[i] = (int)i;
	run_tiles(ts, threads, true);
	run_tiles(ts, threads, false);
	finish();
	last_build_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
}

void Graph::rebuild_box(const Box &dirty, int threads) {
	UniqueGuard lk(*this);
	const auto t0 = std::chrono::steady_clock::now();
	rebuild_box_locked(dirty, threads);
	last_build_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
}

void Graph::update_from(const SolidFn &src, const Box &dirty, int threads) {
	UniqueGuard lk(*this);
	const auto t0 = std::chrono::steady_clock::now();
	load_locked(src, dirty);
	rebuild_box_locked(dirty, threads);
	last_build_ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
}

void Graph::rebuild_box_locked(const Box &dirty, int threads) {
	const Box c = dirty.clipped(reg);
	if (c.empty()) return;
	refresh_eff({ c.x0 - reg.x0, c.y0 - reg.y0, c.z0 - reg.z0, c.x1 - reg.x0, c.y1 - reg.y0, c.z1 - reg.z0 });
	// stands depend on voxels within max(disc, pinch_r) columns of the stand
	int reach = std::max(0, pinch_r);
	for (const auto &o : disc) reach = std::max(reach, std::max(std::abs(o[0]), std::abs(o[1])));
	const int sx0 = std::max(0, c.x0 - reg.x0 - reach), sx1 = std::min(nx - 1, c.x1 - 1 - reg.x0 + reach);
	const int sz0 = std::max(0, c.z0 - reg.z0 - reach), sz1 = std::min(nz - 1, c.z1 - 1 - reg.z0 + reach);
	// edges look up to max(look + 1, 3) columns ahead for going rule & clr (H1 headroom uses disc <= reach)
	const int f = fault.load(std::memory_order_relaxed);
	const int er = (f == 4 ? 0 : std::max(body.look + 1, 3));
	const int ex0 = std::max(0, sx0 - er), ex1 = std::min(nx - 1, sx1 + er);
	const int ez0 = std::max(0, sz0 - er), ez1 = std::min(nz - 1, sz1 + er);
	std::vector<int> st, et;
	for (int tz = sz0 / TS; tz <= sz1 / TS; tz++)
		for (int tx = sx0 / TS; tx <= sx1 / TS; tx++) st.push_back(tz * ntx + tx);
	for (int tz = ez0 / TS; tz <= ez1 / TS; tz++)
		for (int tx = ex0 / TS; tx <= ex1 / TS; tx++) et.push_back(tz * ntx + tx);
	run_tiles(st, threads, true);
	run_tiles(et, threads, false);
	finish();
}

// ---------------------------------------------------------------- links

void Graph::add_door(int id, const Box &b, uint8_t state, int key) {
	UniqueGuard lk(*this);
	if (state > LOCKED) state = LOCKED;
	// Fast path: updating state/key of an existing alive door at the identical box needs no tile rebuild.
	for (Door &d : door_v) {
		if (d.alive && d.id == id &&
		    d.box.x0 == b.x0 && d.box.y0 == b.y0 && d.box.z0 == b.z0 &&
		    d.box.x1 == b.x1 && d.box.y1 == b.y1 && d.box.z1 == b.z1) {
			d.state = state;
			d.key = key;
			return;
		}
	}
	std::vector<Box> old_boxes;
	int reuse_slot = -1;
	for (int i = 0; i < (int)door_v.size(); i++) {
		if (door_v[i].alive && door_v[i].id == id) {
			door_v[i].alive = false;
			old_boxes.push_back(door_v[i].box);
			if (reuse_slot < 0) reuse_slot = i;
		} else if (!door_v[i].alive && reuse_slot < 0) {
			reuse_slot = i;
		}
	}
	if (!b.empty()) {
		if (reuse_slot >= 0) {
			door_v[reuse_slot] = Door{ id, b, state, key, true };
		} else if (door_v.size() < (size_t)NONE16) {
			door_v.push_back(Door{ id, b, state, key, true });
		}
	}
	auto door_dirty = [&](const Box &db) -> Box {
		if (db.empty()) return Box{};
		return { db.x0, db.y0 - body.step, db.z0, db.x1, db.y1, db.z1 };
	};
	for (const Box &ob : old_boxes) rebuild_box_locked(door_dirty(ob), 1);
	if (!b.empty()) rebuild_box_locked(door_dirty(b), 1);
}

bool Graph::set_door_state(int id, uint8_t state) {
	if (state > LOCKED) return false;
	UniqueGuard lk(*this);
	for (Door &d : door_v)
		if (d.alive && d.id == id) { d.state = state; return true; }
	return false;
}

int Graph::door_state(int id) const {
	SharedGuard lk(*this);
	for (const Door &d : door_v)
		if (d.alive && d.id == id) return d.state;
	return -1;
}

void Graph::remove_door(int id) {
	UniqueGuard lk(*this);
	for (Door &d : door_v)
		if (d.alive && d.id == id) {
			d.alive = false;
			const Box db = d.box;
			if (!db.empty()) rebuild_box_locked({ db.x0, db.y0 - body.step, db.z0, db.x1, db.y1, db.z1 }, 1);
		}
}

int Graph::remove_doors_in_box(const Box &b, int threads) {
	UniqueGuard lk(*this);
	if (b.empty()) return 0;
	int removed = 0;
	std::vector<Box> dirty_boxes;
	for (Door &d : door_v) {
		if (d.alive && d.box.overlaps(b)) {
			d.alive = false;
			dirty_boxes.push_back(d.box);
			removed++;
		}
	}
	for (const Box &db : dirty_boxes)
		rebuild_box_locked({ db.x0, db.y0 - body.step, db.z0, db.x1, db.y1, db.z1 }, threads);
	return removed;
}

void Graph::add_stair(int id, const Box &b) {
	UniqueGuard lk(*this);
	std::vector<Box> old_boxes;
	int reuse_slot = -1;
	for (int i = 0; i < (int)stair_v.size(); i++) {
		if (stair_v[i].alive && stair_v[i].id == id) {
			stair_v[i].alive = false;
			old_boxes.push_back(stair_v[i].box);
			if (reuse_slot < 0) reuse_slot = i;
		} else if (!stair_v[i].alive && reuse_slot < 0) {
			reuse_slot = i;
		}
	}
	if (!b.empty()) {
		if (reuse_slot >= 0) {
			stair_v[reuse_slot] = Stair{ id, b, true };
		} else if (stair_v.size() < (size_t)NONE16) {
			stair_v.push_back(Stair{ id, b, true });
		}
	}
	for (const Box &ob : old_boxes) rebuild_box_locked(ob, 1);
	if (!b.empty()) rebuild_box_locked(b, 1);
}

void Graph::remove_stair(int id) {
	UniqueGuard lk(*this);
	for (Stair &s : stair_v)
		if (s.alive && s.id == id) {
			s.alive = false;
			rebuild_box_locked(s.box, 1);
		}
}

void Graph::add_ladder(int id, int bx, int by, int bz, int tx, int ty, int tz) {
	UniqueGuard lk(*this);
	int reuse_slot = -1;
	for (int i = 0; i < (int)ladder_v.size(); i++) {
		if (ladder_v[i].alive && ladder_v[i].id == id) {
			ladder_v[i].alive = false;
			if (reuse_slot < 0) reuse_slot = i;
		} else if (!ladder_v[i].alive && reuse_slot < 0) {
			reuse_slot = i;
		}
	}
	Ladder L;
	L.id = id; L.bx = bx; L.by = by; L.bz = bz; L.tx = tx; L.ty = ty; L.tz = tz; L.alive = true;
	if (reuse_slot >= 0) ladder_v[reuse_slot] = L;
	else ladder_v.push_back(L);
	finish();
}

void Graph::remove_ladder(int id) {
	UniqueGuard lk(*this);
	for (Ladder &l : ladder_v)
		if (l.alive && l.id == id) l.alive = false;
	finish();
}

bool Graph::get_ladder(int id, Ladder &out) const {
	SharedGuard lk(*this);
	for (const Ladder &l : ladder_v)
		if (l.alive && l.id == id) { out = l; return true; }
	return false;
}

std::vector<Door> Graph::doors() const {
	SharedGuard lk(*this);
	return door_v;
}

std::vector<Stair> Graph::stairs() const {
	SharedGuard lk(*this);
	return stair_v;
}

std::vector<Ladder> Graph::ladders() const {
	SharedGuard lk(*this);
	return ladder_v;
}

// ---------------------------------------------------------------- node access

uint32_t Graph::id_of(int x, int z, int layer) const {
	const int t = (z >> 4) * ntx + (x >> 4);
	return base[t] + tiles[t].cs[((z & 15) << 4) | (x & 15)] + layer;
}

void Graph::locate(uint32_t n, int &t, int &local) const {
	t = (int)(std::upper_bound(base.begin(), base.begin() + tiles.size(), n) - base.begin()) - 1;
	while (t + 1 < (int)tiles.size() && base[t + 1] <= n) t++;   // empty tiles share a base
	local = (int)(n - base[t]);
}

bool Graph::node_pos_locked(uint32_t n, int &x, int &y, int &z) const {
	if (n >= total) return false;
	int t, l;
	locate(n, t, l);
	const Tile &T = tiles[t];
	const int li = (int)(std::upper_bound(T.cs.begin(), T.cs.end(), (uint16_t)l) - T.cs.begin()) - 1;
	x = reg.x0 + (t % ntx) * TS + (li & 15);
	z = reg.z0 + (t / ntx) * TS + (li >> 4);
	y = reg.y0 + T.y[l];
	return true;
}

bool Graph::node_pos(uint32_t n, int &x, int &y, int &z) const {
	SharedGuard lk(*this);
	return node_pos_locked(n, x, y, z);
}

uint32_t Graph::node_at_locked(int x, int y, int z) const {
	const int rx = x - reg.x0, rz = z - reg.z0, ry = y - reg.y0;
	if (!in_xz(rx, rz)) return NONE32;
	const int t = (rz >> 4) * ntx + (rx >> 4);
	const Tile &T = tiles[t];
	if (T.cs.empty()) return NONE32;
	const int li = ((rz & 15) << 4) | (rx & 15);
	for (int i = T.cs[li]; i < T.cs[li + 1]; i++)
		if (T.y[i] == ry) return base[t] + i;
	return NONE32;
}

uint32_t Graph::node_at(int x, int y, int z) const {
	SharedGuard lk(*this);
	return node_at_locked(x, y, z);
}

uint16_t Graph::node_door_locked(uint32_t n) const { int t, l; locate(n, t, l); return tiles[t].door[l]; }
uint16_t Graph::node_stair_locked(uint32_t n) const { int t, l; locate(n, t, l); return tiles[t].stair[l]; }
uint8_t Graph::node_clr_locked(uint32_t n) const { int t, l; locate(n, t, l); return tiles[t].clr[l]; }

uint16_t Graph::node_door(uint32_t n) const {
	SharedGuard lk(*this);
	if (n >= total) return NONE16;
	return node_door_locked(n);
}

uint16_t Graph::node_stair(uint32_t n) const {
	SharedGuard lk(*this);
	if (n >= total) return NONE16;
	return node_stair_locked(n);
}

uint8_t Graph::node_clearance(uint32_t n) const {
	SharedGuard lk(*this);
	if (n >= total) return 0;
	return node_clr_locked(n);
}

uint8_t Graph::node_edge(uint32_t n, int d) const {
	SharedGuard lk(*this);
	if (n >= total || d < 0 || d >= 8) return NONE8;
	int t, l;
	locate(n, t, l);
	return tiles[t].nb[(size_t)l * 8 + d];
}

uint32_t Graph::neighbour_locked(uint32_t n, int d) const {
	if (n >= total || d < 0 || d >= 8) return NONE32;
	int t, l;
	locate(n, t, l);
	const uint8_t e = tiles[t].nb[(size_t)l * 8 + d];
	if (e == NONE8) return NONE32;
	int x, y, z;
	node_pos_locked(n, x, y, z);
	return id_of(x - reg.x0 + DX[d], z - reg.z0 + DZ[d], e);
}

uint32_t Graph::neighbour(uint32_t n, int d) const {
	SharedGuard lk(*this);
	return neighbour_locked(n, d);
}

int64_t Graph::node_count() const {
	SharedGuard lk(*this);
	return total;
}

Stats Graph::stats() const {
	SharedGuard lk(*this);
	Stats s;
	s.nodes = total;
	s.tiles = (int64_t)tiles.size();
	s.columns = (int64_t)nx * nz;
	for (const Tile &T : tiles)
		for (uint8_t e : T.nb) s.edges += e != NONE8;
	s.edges += (int64_t)ladder_edges.size();
	for (const Ladder &l : ladder_v) s.ladders_valid += l.alive && l.valid;
	s.build_ms = last_build_ms;
	return s;
}

std::vector<uint8_t> Graph::serialize_locked() const {
	std::vector<uint8_t> o;
	auto put = [&](const void *p, size_t n) { const uint8_t *b = (const uint8_t *)p; o.insert(o.end(), b, b + n); };
	put(&reg, sizeof(reg));
	for (const Tile &T : tiles) {
		const uint32_t n = (uint32_t)T.y.size();
		put(&n, 4);
		put(T.cs.data(), T.cs.size() * 2);
		put(T.y.data(), T.y.size() * 2);
		put(T.nb.data(), T.nb.size());
		put(T.clr.data(), T.clr.size());
		put(T.lift.data(), T.lift.size());
		// Explicit 1-byte presence tag avoids collision between NONE16 and user id == -1
		for (uint16_t dt : T.door) {
			const uint8_t has = (dt != NONE16 && dt < door_v.size() && door_v[dt].alive) ? 1 : 0;
			put(&has, 1);
			if (has) { const int32_t id = door_v[dt].id; put(&id, 4); }
		}
		for (uint16_t st : T.stair) {
			const uint8_t has = (st != NONE16 && st < stair_v.size() && stair_v[st].alive) ? 1 : 0;
			put(&has, 1);
			if (has) { const int32_t id = stair_v[st].id; put(&id, 4); }
		}
	}
	for (const auto &e : ladder_edges) {
		const uint32_t a = e[0], b = e[1];
		const int32_t id = ladder_v[e[2]].id;
		put(&a, 4); put(&b, 4); put(&id, 4);
	}
	return o;
}

std::vector<uint8_t> Graph::serialize() const {
	SharedGuard lk(*this);
	return serialize_locked();
}

uint64_t Graph::hash() const {
	SharedGuard lk(*this);
	const std::vector<uint8_t> b = serialize_locked();
	uint64_t h = 1469598103934665603ull;
	for (uint8_t c : b) { h ^= c; h *= 1099511628211ull; }
	return h;
}

// ---------------------------------------------------------------- queries

bool Graph::door_passable(uint16_t dt, const Caps &caps) const {
	if (dt == NONE16 || dt >= door_v.size()) return true;
	const Door &d = door_v[dt];
	if (!d.alive) return true;
	if (d.state == OPEN) return true;
	if (d.state == CLOSED) return caps.open_doors;
	if (d.state == LOCKED && d.key != 0)
		return std::find(caps.keys.begin(), caps.keys.end(), d.key) != caps.keys.end();
	return false;
}

bool Graph::passable_tags(uint16_t fd, uint16_t dt, const Caps &caps, int &extra) const {
	extra = 0;
	if (dt == NONE16 || dt >= door_v.size()) return true;   // leaving/outside any door is always allowed
	const Door &d = door_v[dt];
	if (!d.alive) return true;
	if (d.state == OPEN) return true;
	const int dc = std::max(0, caps.door_cost);
	if (d.state == CLOSED) {
		if (!caps.open_doors) return false;
		extra = (fd == dt) ? 0 : dc;
		return true;
	}
	if (d.state == LOCKED && d.key != 0 && std::find(caps.keys.begin(), caps.keys.end(), d.key) != caps.keys.end()) {
		extra = (fd == dt) ? 0 : dc;
		return true;
	}
	// Impassable door: blocks BOTH entering (fd != dt) AND stepping across/through it (fd == dt).
	return false;
}

void Graph::expand_locked(uint32_t n, int x, int y, int z, const Caps &caps, std::vector<Nb> &out) const {
	out.clear();
	const int rx = x - reg.x0, rz = z - reg.z0;
	const int t = (rz >> 4) * ntx + (rx >> 4);
	const Tile &T = tiles[t];
	const uint32_t l = n - base[t];
	const uint16_t fd = T.door[l];
	for (int d = 0; d < 8; d++) {
		const uint8_t e = T.nb[(size_t)l * 8 + d];
		if (e == NONE8) continue;
		const int qx = rx + DX[d], qz = rz + DZ[d];
		const int qt = (qz >> 4) * ntx + (qx >> 4);
		const Tile &Q = tiles[qt];
		const uint32_t ql = Q.cs[((qz & 15) << 4) | (qx & 15)] + e;
		int extra;
		if (!passable_tags(fd, Q.door[ql], caps, extra)) continue;
		const int my = Q.y[ql] + reg.y0;
		const int cpen = CLR_PEN[Q.clr[ql] & 3];
		out.push_back({ base[qt] + ql, (d >= 4 ? 14 : 10) + 3 * std::abs(my - y) + cpen + extra, x + DX[d], my, z + DZ[d] });
	}
	if (caps.climb && !ladder_edges.empty()) {
		auto it = std::lower_bound(ladder_edges.begin(), ladder_edges.end(), std::array<uint32_t, 3>{ n, 0, 0 });
		for (; it != ladder_edges.end() && (*it)[0] == n; ++it) {
			const uint32_t target = (*it)[1];
			int extra;
			if (!passable_tags(fd, node_door_locked(target), caps, extra)) continue;
			int mx, my, mz;
			node_pos_locked(target, mx, my, mz);
			const int ax = std::abs(mx - x), az = std::abs(mz - z);
			out.push_back({ target, 10 * std::max(ax, az) + 4 * std::min(ax, az) + 30 * std::abs(my - y) + extra, mx, my, mz });
		}
	}
}

void Graph::expand(uint32_t n, int x, int y, int z, const Caps &caps, std::vector<Nb> &out) const {
	SharedGuard lk(*this);
	if (n >= total) { out.clear(); return; }
	expand_locked(n, x, y, z, caps, out);
}

void Graph::out_edges_locked(uint32_t n, const Caps &caps, std::vector<std::pair<uint32_t, int>> &out) const {
	out.clear();
	int x, y, z;
	if (!node_pos_locked(n, x, y, z)) return;
	std::vector<Nb> v;
	expand_locked(n, x, y, z, caps, v);
	for (const Nb &e : v) out.push_back({ e.n, e.cost });
}

void Graph::out_edges(uint32_t n, const Caps &caps, std::vector<std::pair<uint32_t, int>> &out) const {
	SharedGuard lk(*this);
	out_edges_locked(n, caps, out);
}

// Verify no solid wall or floor slab separates query cell (x0, y0, z0) from candidate stand (x1, y1, z1).
bool Graph::snap_los_clear(int x0, int z0, int y0, int x1, int z1, int y1) const {
	if (x0 == x1 && z0 == z1) {
		if (std::abs(y1 - y0) <= body.step) return true;
		const int rx = x1 - reg.x0, rz = z1 - reg.z0;
		if (!in_xz(rx, rz)) return false;
		return !any_eff(col(rx, rz), std::min(y0, y1) - reg.y0, std::max(y0, y1) - reg.y0);
	}
	const int y_hi = std::max(y0, y1) - reg.y0;
	const int band_lo = y_hi + body.step;
	const int band_hi = y_hi + body.height;
	const int adx = std::abs(x1 - x0), adz = std::abs(z1 - z0);
	const int sx = (x1 > x0) ? 1 : -1, sz = (z1 > z0) ? 1 : -1;
	int px = x0, pz = z0, ix = 0, iz = 0;
	// 4-connected supercover walk so a diagonal line cannot slip through a thin wall corner
	while (ix < adx || iz < adz) {
		const int lhs = (1 + 2 * ix) * adz, rhs = (1 + 2 * iz) * adx;
		if (lhs <= rhs && ix < adx) { px += sx; ix++; }
		else { pz += sz; iz++; }
		if (px == x1 && pz == z1) break;
		const int rx = px - reg.x0, rz = pz - reg.z0;
		if (!in_xz(rx, rz)) return false;
		if (any_eff(col(rx, rz), band_lo, band_hi)) return false;
	}
	return true;
}

uint32_t Graph::nearest_node_locked(float fx, float fy, float fz, int snap_r, int snap_y, const Caps *caps) const {
	if (!std::isfinite(fx) || !std::isfinite(fy) || !std::isfinite(fz) || total == 0) return NONE32;
	snap_r = std::clamp(snap_r, 0, 64);
	snap_y = std::clamp(snap_y, 0, 512);
	if (fx < (double)reg.x0 - snap_r - 2 || fx > (double)reg.x1 + snap_r + 2 ||
	    fy < (double)reg.y0 - snap_y - 2 || fy > (double)reg.y1 + snap_y + 2 ||
	    fz < (double)reg.z0 - snap_r - 2 || fz > (double)reg.z1 + snap_r + 2)
		return NONE32;
	const int x = (int)std::floor(fx), z = (int)std::floor(fz), y = (int)std::floor(fy + 0.5f);
	for (int r = 0; r <= snap_r; r++) {
		uint32_t best = NONE32;
		int64_t bd = std::numeric_limits<int64_t>::max();
		for (int dz = -r; dz <= r; dz++)
			for (int dx = -r; dx <= r; dx++) {
				if (std::max(std::abs(dx), std::abs(dz)) != r) continue;
				const int cx = x + dx, cz = z + dz;
				const int rx = cx - reg.x0, rz = cz - reg.z0;
				uint8_t layer;
				const uint32_t li = find_layer(rx, rz, y - reg.y0 - snap_y, y - reg.y0 + snap_y, y - reg.y0, layer);
				if (li == NONE32) continue;
				const int t = (rz >> 4) * ntx + (rx >> 4);
				const int yy = tiles[t].y[li] + reg.y0;
				if (!snap_los_clear(x, z, y, cx, cz, yy)) continue;
				const uint32_t id = base[t] + li;
				// Never snap from outside an impassable door onto that door's stand
				if (caps && r > 0 && !door_passable(tiles[t].door[li], *caps)) continue;
				const int64_t d = (int64_t)(dx * dx + dz * dz) * 1024 + std::abs(yy - y);
				if (d < bd || (d == bd && id < best)) { bd = d; best = id; }
			}
		if (best != NONE32) return best;
	}
	return NONE32;
}

uint32_t Graph::nearest_node(float fx, float fy, float fz, int snap_r, int snap_y) const {
	SharedGuard lk(*this);
	return nearest_node_locked(fx, fy, fz, snap_r, snap_y, nullptr);
}

PathResult Graph::find_path(float fx, float fy, float fz, float tx, float ty, float tz, const Caps &caps_in) const {
	SharedGuard lk(*this);
	PathResult R;
	Caps caps = caps_in;
	caps.door_cost = std::max(0, caps.door_cost);
	caps.max_expand = std::max(0, caps.max_expand);
	const uint32_t s = nearest_node_locked(fx, fy, fz, 6, 8, &caps);
	const uint32_t g = nearest_node_locked(tx, ty, tz, 6, 8, &caps);
	if (s == NONE32) { R.why = "start has no stand nearby"; return R; }
	if (g == NONE32) { R.why = "goal has no stand nearby"; return R; }
	int gx, gy, gz;
	node_pos_locked(g, gx, gy, gz);
	auto heur = [&](int x, int y, int z) -> int64_t {
		const int ax = std::abs(x - gx), az = std::abs(z - gz);
		return 10 * (int64_t)std::max(ax, az) + 4 * (int64_t)std::min(ax, az) + 3 * (int64_t)std::abs(y - gy);
	};
	const int f = fault.load(std::memory_order_relaxed);
	struct ScratchLease {
		const Graph &G;
		std::unique_ptr<Scratch> owned;
		Scratch *ptr = nullptr;
		ScratchLease(const Graph &g_, uint32_t n, int flt) : G(g_) {
			if (flt == 5) {
				std::lock_guard<std::mutex> alk(G.scratch_mtx);
				if (G.fault5_scratch.ns.size() < n) G.fault5_scratch.prep(n);
				ptr = &G.fault5_scratch;
			} else {
				{
					std::lock_guard<std::mutex> alk(G.scratch_mtx);
					if (!G.scratch_pool.empty()) {
						owned = std::move(G.scratch_pool.back());
						G.scratch_pool.pop_back();
					}
				}
				if (!owned) owned = std::make_unique<Scratch>();
				ptr = owned.get();
			}
		}
		~ScratchLease() {
			if (owned) {
				std::lock_guard<std::mutex> alk(G.scratch_mtx);
				G.scratch_pool.push_back(std::move(owned));
			}
		}
	};
	ScratchLease lease(*this, total, f);
	Scratch &S = *lease.ptr;
	S.prep(total);
	const uint32_t cur = S.cur;
	const uint32_t cur_closed = cur | 1u;
	NodeState *ns = S.ns.data();
	std::vector<HeapE> f5_heap;
	std::vector<HeapE> &heap = (f == 5) ? f5_heap : S.heap;
	if (heap.capacity() < 4096) heap.reserve(4096);
	int sx, sy, sz;
	node_pos_locked(s, sx, sy, sz);
	const int64_t h0 = heur(sx, sy, sz);
	ns[s] = NodeState{ cur, NONE32, 0 };
	heap_push(heap, HeapE{ pack_fh(h0, h0), s, sx, sy, sz });
	uint32_t best = s;
	int64_t best_h = h0, best_g = 0;
	bool found = false;
	const int rx0 = reg.x0, ry0 = reg.y0, rz0 = reg.z0;
	const bool has_ladders = caps.climb && !ladder_edges.empty();
	const bool has_doors = !door_v.empty();
	bool budget_hit = false;

	while (!heap.empty()) {
		const HeapE e = heap_pop(heap);
		NodeState &es = ns[e.n];
		if (es.stamp == cur_closed) continue;
		es.stamp = cur_closed;
		const int64_t eg = es.g;
		const int64_t eh = (int64_t)(e.fh & 0xFFFFFFFFull);
		if (eh < best_h || (eh == best_h && (eg < best_g || (eg == best_g && e.n < best)))) {
			best = e.n; best_h = eh; best_g = eg;
		}
		if (e.n == g) { found = true; break; }
		if (R.expanded >= caps.max_expand) { budget_hit = true; break; }
		R.expanded++;

		// Inlined 8-neighbour expansion using bit shifts and packed NodeState cache lines
		const int rx = e.x - rx0, rz = e.z - rz0;
		const int tx_c = rx >> 4, tz_c = rz >> 4;
		const int t = tz_c * ntx + tx_c;
		const Tile &T = tiles[t];
		const uint32_t l = e.n - base[t];
		const uint16_t fd = has_doors ? T.door[l] : NONE16;
		const uint8_t *nbp = &T.nb[(size_t)l * 8];
		for (int d = 0; d < 8; d++) {
			const uint8_t ed = nbp[d];
			if (ed == NONE8) continue;
			const int qx = rx + DX[d], qz = rz + DZ[d];
			const int qtx = qx >> 4, qtz = qz >> 4;
			const int qt = (qtx == tx_c && qtz == tz_c) ? t : (qtz * ntx + qtx);
			const Tile &Q = tiles[qt];
			const uint32_t ql = Q.cs[((qz & 15) << 4) | (qx & 15)] + ed;
			int extra = 0;
			if (has_doors) {
				const uint16_t qd = Q.door[ql];
				if (qd != NONE16 && !passable_tags(fd, qd, caps, extra)) continue;
			}
			const uint32_t qn = base[qt] + ql;
			NodeState &qs = ns[qn];
			const int my = Q.y[ql] + ry0;
			const int64_t ng = eg + (d >= 4 ? 14 : 10) + 3 * (int64_t)std::abs(my - e.y) + CLR_PEN[Q.clr[ql] & 3] + extra;
			if ((qs.stamp & ~1u) == cur) {
				if (qs.stamp == cur_closed || ng >= qs.g) continue;
			}
			qs.stamp = cur;
			qs.g = ng;
			qs.par = e.n;
			const int mx = e.x + DX[d], mz = e.z + DZ[d];
			const int64_t h = heur(mx, my, mz);
			heap_push(heap, HeapE{ pack_fh(ng + h, h), qn, mx, my, mz });
		}
		if (has_ladders) {
			auto it = std::lower_bound(ladder_edges.begin(), ladder_edges.end(), std::array<uint32_t, 3>{ e.n, 0, 0 });
			for (; it != ladder_edges.end() && (*it)[0] == e.n; ++it) {
				const uint32_t qn = (*it)[1];
				int extra = 0;
				if (has_doors && !passable_tags(fd, node_door_locked(qn), caps, extra)) continue;
				int mx, my, mz;
				node_pos_locked(qn, mx, my, mz);
				const int ax = std::abs(mx - e.x), az = std::abs(mz - e.z);
				const int64_t ng = eg + 10 * (int64_t)std::max(ax, az) + 4 * (int64_t)std::min(ax, az) + 30 * (int64_t)std::abs(my - e.y) + extra;
				NodeState &qs = ns[qn];
				if ((qs.stamp & ~1u) == cur) {
					if (qs.stamp == cur_closed || ng >= qs.g) continue;
				}
				qs.stamp = cur;
				qs.g = ng;
				qs.par = e.n;
				const int64_t h = heur(mx, my, mz);
				heap_push(heap, HeapE{ pack_fh(ng + h, h), qn, mx, my, mz });
			}
		}
	}
	const uint32_t end = found ? g : best;
	R.ok = found;
	R.partial = !found;
	if (!found) R.why = budget_hit ? "search budget exhausted" : "goal not reachable";
	R.cost = ns[end].g;
	std::vector<uint32_t> ids;
	for (uint32_t n = end; n != NONE32; n = ns[n].par) {
		if (n >= total || ids.size() > (size_t)total + 1 || (ns[n].stamp & ~1u) != cur) {
			R.ok = false; R.why = "corrupt search state"; ids.clear(); break;
		}
		ids.push_back(n);
	}
	std::reverse(ids.begin(), ids.end());
	if (ids.empty()) return R;

	// raw cells, per-node cumulative cost & clearance, and links
	std::vector<uint16_t> dtag(ids.size()), stag(ids.size());
	std::vector<uint8_t> raw_clr(ids.size());
	std::vector<int64_t> cum_g(ids.size());
	for (size_t i = 0; i < ids.size(); i++) {
		int x, y, z;
		node_pos_locked(ids[i], x, y, z);
		R.raw.push_back({ x, y, z });
		dtag[i] = node_door_locked(ids[i]);
		stag[i] = node_stair_locked(ids[i]);
		raw_clr[i] = node_clr_locked(ids[i]);
		cum_g[i] = ns[ids[i]].g;
	}
	std::vector<uint8_t> anchor(ids.size(), 0);
	anchor[0] = anchor[ids.size() - 1] = 1;
	auto runs = [&](const std::vector<uint16_t> &tag, uint8_t kind) {
		size_t i = 0;
		while (i < ids.size()) {
			if (tag[i] == NONE16) { i++; continue; }
			size_t j = i;
			while (j + 1 < ids.size() && tag[j + 1] == tag[i]) j++;
			const int id = kind == LK_DOOR ? door_v[tag[i]].id : stair_v[tag[i]].id;
			R.raw_links.push_back({ kind, id, (int)i, (int)j });
			anchor[i] = anchor[j] = 1;
			if (i > 0) anchor[i - 1] = 1;
			if (j + 1 < ids.size()) anchor[j + 1] = 1;
			i = j + 1;
		}
	};
	runs(stag, LK_STAIR);
	runs(dtag, LK_DOOR);
	for (size_t i = 0; i + 1 < ids.size(); i++) {
		const auto &a = R.raw[i], &b = R.raw[i + 1];
		const int d = dir_of(b[0] - a[0], b[2] - a[2]);
		bool grid = d >= 0 && neighbour_locked(ids[i], d) == ids[i + 1];
		if (!grid) {
			auto it = std::lower_bound(ladder_edges.begin(), ladder_edges.end(), std::array<uint32_t, 3>{ ids[i], ids[i + 1], 0 });
			const int lid = (it != ladder_edges.end() && (*it)[0] == ids[i] && (*it)[1] == ids[i + 1]) ? ladder_v[(*it)[2]].id : -1;
			R.raw_links.push_back({ LK_LADDER, lid, (int)i, (int)i + 1 });
			anchor[i] = anchor[i + 1] = 1;
		}
	}
	std::sort(R.raw_links.begin(), R.raw_links.end(), [](const PathLink &a, const PathLink &b) {
		if (a.from != b.from) return a.from < b.from;
		return a.kind < b.kind;
	});

	// smoothing: greedy string pulling between anchors, preserving cost, clearance, 3D vertical fidelity & capsule sweep
	std::vector<int> keep;
	if (!caps.smooth) {
		for (size_t i = 0; i < ids.size(); i++) keep.push_back((int)i);
	} else {
		auto try_seg = [&](int a_idx, int b_idx) -> bool {
			if (f == 6) return true;
			uint8_t min_c = 3;
			for (int m = a_idx; m <= b_idx; m++) min_c = std::min(min_c, raw_clr[m]);
			const uint8_t req_clr = std::min(min_c, (uint8_t)1);
			const int64_t raw_cost = cum_g[b_idx] - cum_g[a_idx];
			return segment_ok_locked(ids[a_idx], ids[b_idx], caps, raw_cost, req_clr);
		};
		int cur_i = 0;
		keep.push_back(0);
		while (cur_i < (int)ids.size() - 1) {
			int lim = cur_i + 1;
			while (!anchor[lim] && lim < (int)ids.size() - 1) lim++;
			int ok = cur_i + 1, step = 2, fail = -1;
			while (true) {
				const int k = std::min(lim, cur_i + step);
				if (k <= ok) break;
				if (try_seg(cur_i, k)) {
					ok = k;
					if (k == lim) break;
					step *= 2;
				} else {
					fail = k;
					break;
				}
			}
			if (fail > 0) {
				int lo = ok, hi = fail;
				while (hi - lo > 1) {
					const int mid = (lo + hi) / 2;
					if (try_seg(cur_i, mid)) lo = mid;
					else hi = mid;
				}
				ok = lo;
			}
			keep.push_back(ok);
			cur_i = ok;
		}
	}
	std::vector<int> remap(ids.size(), -1);
	for (size_t k = 0; k < keep.size(); k++) {
		R.cells.push_back(R.raw[keep[k]]);
		remap[keep[k]] = (int)k;
	}
	for (const PathLink &L : R.raw_links) {
		PathLink M = L;
		M.from = remap[L.from];
		M.to = remap[L.to];
		R.links.push_back(M);
	}
	return R;
}

// Squared distance from segment [p, q] (2D) to the square [cx, cx+1] x [cz, cz+1] (no sqrt).
static float seg_square_dist_sq(float px, float pz, float qx, float qz, float cx, float cz) {
	float t0 = 0.0f, t1 = 1.0f;
	const float dx = qx - px, dz = qz - pz;
	auto clip = [&](float d, float p, float lo, float hi) -> bool {
		if (std::fabs(d) < 1e-9f) return p >= lo && p <= hi;
		float a = (lo - p) / d, b = (hi - p) / d;
		if (a > b) std::swap(a, b);
		t0 = std::max(t0, a);
		t1 = std::min(t1, b);
		return t0 <= t1;
	};
	if (clip(dx, px, cx, cx + 1.0f) && clip(dz, pz, cz, cz + 1.0f)) return 0.0f;
	auto pt_sq2 = [&](float x, float z) {
		const float ex = std::max({ cx - x, 0.0f, x - (cx + 1.0f) }), ez = std::max({ cz - z, 0.0f, z - (cz + 1.0f) });
		return ex * ex + ez * ez;
	};
	const float L2 = dx * dx + dz * dz;
	const float invL2 = L2 > 0.0f ? (1.0f / L2) : 0.0f;
	auto pt_seg2 = [&](float x, float z) {
		float t = ((x - px) * dx + (z - pz) * dz) * invL2;
		t = std::min(1.0f, std::max(0.0f, t));
		const float ex = px + t * dx - x, ez = pz + t * dz - z;
		return ex * ex + ez * ez;
	};
	float d2 = std::min(pt_sq2(px, pz), pt_sq2(qx, qz));
	d2 = std::min({ d2, pt_seg2(cx, cz), pt_seg2(cx + 1.0f, cz), pt_seg2(cx, cz + 1.0f), pt_seg2(cx + 1.0f, cz + 1.0f) });
	return d2;
}

bool Graph::segment_ok_locked(uint32_t a, uint32_t b, const Caps &caps, int64_t max_cost, uint8_t min_req_clr) const {
	int ax, ay, az, bx, by, bz;
	if (!node_pos_locked(a, ax, ay, az) || !node_pos_locked(b, bx, by, bz)) return false;
	int cur_t, cur_l;
	locate(a, cur_t, cur_l);
	const uint16_t sd = tiles[cur_t].door[cur_l], ss = tiles[cur_t].stair[cur_l];
	const int nxs = std::abs(bx - ax), nzs = std::abs(bz - az);
	const int sxs = bx > ax ? 1 : -1, szs = bz > az ? 1 : -1;
	// 1) DDA over columns directly through tile arrays (zero locate/binary-search per step)
	struct SegCell { int x, y, z; uint8_t lift_ceil; };
	std::vector<SegCell> cells;
	cells.reserve((size_t)std::max(nxs, nzs) + 2);
	cells.push_back({ ax, ay, az, (uint8_t)((tiles[cur_t].lift[cur_l] + 3) >> 2) });
	uint32_t cur = a;
	int cur_x = ax, cur_y = ay, cur_z = az;
	int ix = 0, iz = 0;
	// Use octile horizontal cost matching A* (so non-45-degree 4-connected DDA lines don't overcount Manhattan distance)
	// plus vertical/door penalties accumulated per step to preserve ditch detours and door cost monotonicity.
	int64_t dda_cost = 10 * (int64_t)std::max(nxs, nzs) + 4 * (int64_t)std::min(nxs, nzs);
	uint8_t min_clr = tiles[cur_t].clr[cur_l];
	const int64_t cost_lim = (max_cost >= 0) ? (max_cost + std::max<int64_t>(6, max_cost / 50)) : -1;
	while (ix < nxs || iz < nzs) {
		const int64_t lhs = (int64_t)(1 + 2 * ix) * nzs, rhs = (int64_t)(1 + 2 * iz) * nxs;
		int ddx = 0, ddz = 0;
		if (lhs == rhs) { ddx = sxs; ddz = szs; ix++; iz++; }
		else if (lhs < rhs) { ddx = sxs; ix++; }
		else { ddz = szs; iz++; }
		const int dir = dir_of(ddx, ddz);
		const uint8_t ed = tiles[cur_t].nb[(size_t)cur_l * 8 + dir];
		if (ed == NONE8) return false;
		const int nx_a = cur_x + ddx, nz_a = cur_z + ddz;
		const int qrx = nx_a - reg.x0, qrz = nz_a - reg.z0;
		const int qt = (qrz >> 4) * ntx + (qrx >> 4);
		const Tile &Q = tiles[qt];
		const int ql = (int)(Q.cs[((qrz & 15) << 4) | (qrx & 15)] + ed);
		if (Q.door[ql] != sd || Q.stair[ql] != ss) return false;
		int extra = 0;
		if (sd != NONE16 && !passable_tags(sd, sd, caps, extra)) return false;
		const int ny_a = Q.y[ql] + reg.y0;
		// On diagonal DDA steps, ensure neither orthogonal corner drops into a pit (>1 vox below the step)
		if (dir >= 4) {
			const int min_y = std::min(cur_y, ny_a) - reg.y0;
			const int max_y = std::max(cur_y, ny_a) - reg.y0;
			uint8_t l1, l2;
			if (find_layer(cur_x - reg.x0 + ddx, cur_z - reg.z0, min_y - 1, max_y + 1, min_y, l1) == NONE32) return false;
			if (find_layer(cur_x - reg.x0, cur_z - reg.z0 + ddz, min_y - 1, max_y + 1, min_y, l2) == NONE32) return false;
		}
		const uint8_t nc = Q.clr[ql];
		if (nc < min_clr) min_clr = nc;
		if (min_req_clr > 0 && min_clr < min_req_clr) return false;
		dda_cost += 3 * (int64_t)std::abs(ny_a - cur_y) + extra;
		if (cost_lim >= 0 && dda_cost > cost_lim) return false;
		cur = base[qt] + (uint32_t)ql;
		cur_t = qt;
		cur_l = ql;
		cur_x = nx_a; cur_y = ny_a; cur_z = nz_a;
		cells.push_back({ cur_x, cur_y, cur_z, (uint8_t)((Q.lift[ql] + 3) >> 2) });
	}
	if (cur != b) return false;

	// 2) 3D vertical chord fidelity: prevent 3D segments from tunneling under hills/treads, floating over valleys, or cutting ditches
	if (cells.size() > 2) {
		const float dx_tot = (float)(bx - ax), dz_tot = (float)(bz - az);
		const float L2 = dx_tot * dx_tot + dz_tot * dz_tot;
		if (L2 > 1e-6f) {
			const bool flat = (ay == by);
			const bool on_stair = (ss != NONE16);
			const float max_below = flat ? 1.0f : (on_stair ? 2.0f : 1.5f);
			const float max_above = flat ? 1.0f : (on_stair ? ((float)body.step * 0.75f + 0.5f) : 2.0f);
			for (size_t i = 1; i + 1 < cells.size(); i++) {
				const float t_i = std::clamp(((float)(cells[i].x - ax) * dx_tot + (float)(cells[i].z - az) * dz_tot) / L2, 0.0f, 1.0f);
				const float y_line = (float)ay + t_i * (float)(by - ay);
				const float y_cell = (float)cells[i].y;
				if (y_line < y_cell - max_below || y_line > y_cell + max_above) return false;
			}
		}
	}

	// 3) Swept capsule clearance per cell (check fast any_eff bitmask BEFORE seg_square_dist_sq; transition-aware on risers)
	const float px = ax + 0.5f, pz = az + 0.5f, qx = bx + 0.5f, qz = bz + 0.5f;
	const float R = body.radius;
	const float R2 = R * R;
	const int rr = (int)std::ceil(R) + 1;
	const float dx = qx - px, dz = qz - pz;
	auto check_subseg = [&](int cx_i, int cz_i, float sx0, float sz0, float sx1, float sz1, int y_lo, int y_hi) -> bool {
		for (int oz = -rr; oz <= rr; oz++) {
			const int qcz = cz_i + oz;
			const int rz = qcz - reg.z0;
			const bool z_in = (rz >= 0 && rz < nz);
			for (int ox = -rr; ox <= rr; ox++) {
				if (ox == 0 && oz == 0) continue;
				const int qcx = cx_i + ox;
				const int rx = qcx - reg.x0;
				const bool inside = z_in && (rx >= 0 && rx < nx);
				// Fast reject: skip geometry test completely for open air columns inside the region!
				if (inside && !any_eff(col(rx, rz), y_lo, y_hi)) continue;
				if (seg_square_dist_sq(sx0, sz0, sx1, sz1, (float)qcx, (float)qcz) >= R2) continue;
				return false;
			}
		}
		return true;
	};
	for (size_t i = 0; i < cells.size(); i++) {
		const int yi = cells[i].y;
		const int li = cells[i].lift_ceil;
		const float cx = (float)cells[i].x, cz = (float)cells[i].z;
		float t0 = 0.0f, t1 = 1.0f;
		auto clip = [&](float d, float p, float lo, float hi) {
			if (std::fabs(d) < 1e-9f) return;
			float u = (lo - p) / d, v = (hi - p) / d;
			if (u > v) std::swap(u, v);
			t0 = std::max(t0, u);
			t1 = std::min(t1, v);
		};
		clip(dx, px, cx, cx + 1.0f);
		clip(dz, pz, cz, cz + 1.0f);
		if (t1 < t0) { t0 = t1 = std::clamp(t0, 0.0f, 1.0f); }
		const float sx0 = px + t0 * dx, sz0 = pz + t0 * dz;
		const float sx1 = px + t1 * dx, sz1 = pz + t1 * dz;
		const int y_prev = (i > 0) ? cells[i - 1].y : yi;
		const int y_next = (i + 1 < cells.size()) ? cells[i + 1].y : yi;
		if (y_prev == yi && y_next == yi) {
			if (!check_subseg(cells[i].x, cells[i].z, sx0, sz0, sx1, sz1, yi - reg.y0 + body.step + li, yi - reg.y0 + body.height))
				return false;
		} else {
			// Split cell at midpoint: entry half carries feet from max(yi, y_prev); exit half carries feet to max(yi, y_next)
			const float sxm = 0.5f * (sx0 + sx1), szm = 0.5f * (sz0 + sz1);
			const int y_ent = std::max(yi, y_prev) + li;
			const int y_ext = std::max(yi, y_next) + li;
			if (!check_subseg(cells[i].x, cells[i].z, sx0, sz0, sxm, szm, y_ent - reg.y0 + body.step, y_ent - reg.y0 + body.height))
				return false;
			if (!check_subseg(cells[i].x, cells[i].z, sxm, szm, sx1, sz1, y_ext - reg.y0 + body.step, y_ext - reg.y0 + body.height))
				return false;
		}
	}
	return true;
}

bool Graph::segment_ok(uint32_t a, uint32_t b, const Caps &caps) const {
	SharedGuard lk(*this);
	return segment_ok_locked(a, b, caps, -1, 0);
}

std::vector<uint32_t> Graph::flood(uint32_t start, const Caps &caps) const {
	SharedGuard lk(*this);
	std::vector<uint32_t> out;
	if (start >= total) return out;
	std::vector<uint8_t> seen(total, 0);
	std::vector<uint32_t> q{ start };
	seen[start] = 1;
	std::vector<std::pair<uint32_t, int>> nb;
	for (size_t i = 0; i < q.size(); i++) {
		out_edges_locked(q[i], caps, nb);
		for (const auto &e : nb)
			if (!seen[e.first]) { seen[e.first] = 1; q.push_back(e.first); }
	}
	std::sort(q.begin(), q.end());
	return q;
}

std::vector<std::array<int, 3>> Graph::flood_points(float fx, float fy, float fz, const Caps &caps, int snap_r, int snap_y) const {
	SharedGuard lk(*this);
	std::vector<std::array<int, 3>> pts;
	const uint32_t start = nearest_node_locked(fx, fy, fz, snap_r, snap_y, &caps);
	if (start == NONE32 || start >= total) return pts;
	std::vector<uint8_t> seen(total, 0);
	std::vector<uint32_t> q{ start };
	seen[start] = 1;
	std::vector<std::pair<uint32_t, int>> nb;
	for (size_t i = 0; i < q.size(); i++) {
		out_edges_locked(q[i], caps, nb);
		for (const auto &e : nb)
			if (!seen[e.first]) { seen[e.first] = 1; q.push_back(e.first); }
	}
	std::sort(q.begin(), q.end());
	pts.reserve(q.size());
	for (uint32_t n : q) {
		int x, y, z;
		if (node_pos_locked(n, x, y, z)) pts.push_back({ x, y, z });
	}
	return pts;
}

// ---------------------------------------------------------------- reference

bool ref_stand(const std::function<bool(int, int, int)> &solid, const Body &b_in, int x, int y, int z) {
	const Body b = sanitize_body(b_in);
	if (!solid(x, y - 1, z)) return false;
	for (int k = 0; k < b.height; k++)
		if (solid(x, y + k, z)) return false;
	auto any_s = [&](int qx, int qz, int lo, int hi) -> bool {
		for (int yy = lo; yy < hi; yy++)
			if (solid(qx, yy, qz)) return true;
		return false;
	};
	const float R = b.radius;
	const float R2 = R * R + 1e-5f;
	const int rr = (int)std::floor(R) + 1;
	float rest_y = (float)y;
	bool used_ramp = false;
	for (int dz = -rr; dz <= rr; dz++)
		for (int dx = -rr; dx <= rr; dx++) {
			if (dx == 0 && dz == 0) continue;
			if ((float)(dx * dx + dz * dz) > R2) continue;
			const int qx = x + dx, qz = z + dz;
			const float ex = std::max(std::abs(dx) - 0.5f, 0.0f);
			const float ez = std::max(std::abs(dz) - 0.5f, 0.0f);
			const float d = std::sqrt(ex * ex + ez * ez);
			const float sag = (d < R) ? (R - std::sqrt(std::max(0.0f, R * R - d * d))) : R;
			if (!any_s(qx, qz, y, y + b.height)) continue;
			if (!any_s(qx, qz, y + b.step, y + b.height)) {
				int st = y + b.step - 1;
				while (st >= y && !solid(qx, st, qz)) st--;
				if (st >= y) rest_y = std::max(rest_y, (float)(st + 1) - sag);
				continue;
			}
			// Continuous-ramp fallback matching Graph::ramp_col_ok
			const int max_top = y + b.step + SLOPE_LIFT + 2;
			if (any_s(qx, qz, max_top, y + b.height)) return false;
			int s_top = max_top - 1;
			while (s_top >= y + b.step && !solid(qx, s_top, qz)) s_top--;
			if (s_top < y + b.step) return false;
			const int top = s_top + 1;
			if (any_s(qx, qz, top, top + b.height)) return false;
			const int adx = std::abs(dx), adz = std::abs(dz);
			const int sx = (dx > 0) ? 1 : -1, sz = (dz > 0) ? 1 : -1;
			int px = x, pz = z, ix = 0, iz = 0, cur_top = y;
			while (ix < adx || iz < adz) {
				const int lhs = (1 + 2 * ix) * adz, rhs = (1 + 2 * iz) * adx;
				if (lhs == rhs) { px += sx; pz += sz; ix++; iz++; }
				else if (lhs < rhs) { px += sx; ix++; }
				else { pz += sz; iz++; }
				int ptop = cur_top;
				if (solid(px, ptop, pz)) {
					int k = 1;
					while (k <= b.step && solid(px, cur_top + k, pz)) k++;
					if (k > b.step) return false;
					ptop = cur_top + k;
				} else {
					int dn = 0;
					while (dn < b.step && !solid(px, ptop - 1, pz)) { ptop--; dn++; }
				}
				if (any_s(px, pz, ptop, ptop + b.height)) return false;
				cur_top = ptop;
			}
			if (cur_top != top) return false;
			used_ramp = true;
			rest_y = std::max(rest_y, (float)top - sag);
		}
	if (used_ramp) {
		if (rest_y - (float)y > (float)SLOPE_LIFT) return false;
		const int lift_ceil = (int)std::ceil(rest_y);
		if (any_s(x, z, y, lift_ceil + b.height)) return false;
		for (int dz = -rr; dz <= rr; dz++)
			for (int dx = -rr; dx <= rr; dx++) {
				if ((dx == 0 && dz == 0) || (float)(dx * dx + dz * dz) > R2) continue;
				if (any_s(x + dx, z + dz, lift_ceil + b.step + 2, lift_ceil + b.height)) return false;
			}
	}
	const int pr = compute_pinch_r(b);
	if (pr > 0) {
		const int y_lo = (int)std::ceil(rest_y) + compute_pinch_y_off(b, pr);
		const int y_hi = (int)std::ceil(rest_y) + b.height;
		if (any_s(x - pr, z, y_lo, y_hi) && any_s(x + pr, z, y_lo, y_hi)) return false;
		if (any_s(x, z - pr, y_lo, y_hi) && any_s(x, z + pr, y_lo, y_hi)) return false;
	}
	return true;
}

}  // namespace nav
