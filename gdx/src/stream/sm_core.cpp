// M3 streaming core: map, map-driven TerrainFn, flora, LOD tiles and far tiles. See sm_core.h and docs/STREAMING.md.
#include "sm_core.h"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>

namespace sm {

using vw::floordiv;
using vw::fbm;
using vw::hash3;
using vw::value_noise;

uint64_t fnv(const void *p, size_t n, uint64_t h) {
	const uint8_t *b = (const uint8_t *)p;
	for (size_t i = 0; i < n; i++) { h ^= b[i]; h *= 1099511628211ull; }
	return h;
}
uint32_t mix32(uint32_t a, uint32_t b, uint32_t c) {
	uint32_t h = a * 0x9E3779B1u ^ (b + 0x7F4A7C15u) * 0x85EBCA77u ^ (c + 0x165667B1u) * 0xC2B2AE3Du;
	h ^= h >> 15; h *= 0x2C1B3C6Du; h ^= h >> 12; h *= 0x297A2D39u; h ^= h >> 15;
	return h;
}
static inline float u01(uint32_t h) { return (float)(h >> 8) * (1.0f / 16777216.0f); }

int thread_index() {
	static std::atomic<int> next{ 0 };
	static thread_local int idx = -1;  // trivially destructible (MinGW DLL thread_local rule, see M1_TRACK_V section 4)
	if (idx < 0) idx = next++;
	return idx;
}

// ================================================================ map

static inline float outside(float v, float lo, float hi) { return v < lo ? lo - v : (v > hi ? v - hi : 0.0f); }

void WorldMap::build() {
	nb = (int)biomes.size();
	const int N = p.size;
	org_x = org_z = -(N * p.cell) / 2;
	bseed.resize(nb);
	for (int b = 0; b < nb; b++) bseed[b] = (int)(mix32(p.seed, (uint32_t)b + 1u, 0x51EDu) & 0x3FFFFFFF);
	temp.assign((size_t)N * N, 0); rain.assign((size_t)N * N, 0); elev.assign((size_t)N * N, 0);
	pick.assign((size_t)N * N, 0);
	const int s = (int)(p.seed & 0x3FFFFFFF);
	const float cm = (float)p.cell / 16.0f;  // metres per cell
	for (int cz = 0; cz < N; cz++)
		for (int cx = 0; cx < N; cx++) {
			float xm = ((float)cx + 0.5f) * cm, zm = ((float)cz + 0.5f) * cm;
			float e = fbm(xm / 900.0f, zm / 900.0f, s + 11, 5) / 0.96875f;
			float e01 = std::min(1.0f, std::max(0.0f, (e - 0.25f) / 0.5f));
			float em = e01 * e01 * 650.0f;  // more lowland than upland
			float t = 5.0f + 12.0f * fbm(xm / 1500.0f, zm / 1500.0f, s + 23, 3) / 0.875f - em * 0.0065f;
			float r = fbm(xm / 1100.0f, zm / 1100.0f, s + 37, 3) / 0.875f;
			size_t i = (size_t)cz * N + cx;
			temp[i] = t; rain[i] = r; elev[i] = em;
			int best = 0;
			float bs = 1e30f;
			for (int b = 0; b < nb; b++) {
				const BiomeProfile &B = biomes[b];
				float sc = outside(t, B.temp_lo, B.temp_hi) / 5.0f + outside(r, B.rain_lo, B.rain_hi) / 0.2f +
						outside(em, B.elev_lo, B.elev_hi) / 150.0f - 0.02f * B.weight;
				if (sc < bs) { bs = sc; best = b; }
			}
			pick[i] = (uint8_t)best;
		}
	// blurred one-hot weights (separable box blur, clamped at the edges)
	wts.assign((size_t)N * N * std::max(1, nb), 0.0f);
	if (nb == 0) return;
	std::vector<float> tmp((size_t)N * N * nb, 0.0f);
	const int R = std::max(0, p.blur);
	for (int cz = 0; cz < N; cz++)
		for (int cx = 0; cx < N; cx++)
			for (int k = -R; k <= R; k++) {
				int x = clampi(cx + k, 0, N - 1);
				tmp[((size_t)cz * N + cx) * nb + pick[(size_t)cz * N + x]] += 1.0f;
			}
	for (int cz = 0; cz < N; cz++)
		for (int cx = 0; cx < N; cx++)
			for (int k = -R; k <= R; k++) {
				int z = clampi(cz + k, 0, N - 1);
				for (int b = 0; b < nb; b++) wts[((size_t)cz * N + cx) * nb + b] += tmp[((size_t)z * N + cx) * nb + b];
			}
	const float inv = 1.0f / (float)((2 * R + 1) * (2 * R + 1));
	for (float &v : wts) v *= inv;
}

uint64_t WorldMap::hash() const {
	uint64_t h = fnv(&p, sizeof(p));
	h = fnv(temp.data(), temp.size() * 4, h);
	h = fnv(rain.data(), rain.size() * 4, h);
	h = fnv(elev.data(), elev.size() * 4, h);
	h = fnv(pick.data(), pick.size(), h);
	h = fnv(wts.data(), wts.size() * 4, h);
	return h;
}

void WorldMap::weights_at(float vx, float vz, float *w) const {
	const int N = p.size;
	float fx = (vx - (float)org_x) / (float)p.cell - 0.5f, fz = (vz - (float)org_z) / (float)p.cell - 0.5f;
	int ix = (int)std::floor(fx), iz = (int)std::floor(fz);
	float tx = fx - (float)ix, tz = fz - (float)iz;
	int x0 = clampi(ix, 0, N - 1), x1 = clampi(ix + 1, 0, N - 1), z0 = clampi(iz, 0, N - 1), z1 = clampi(iz + 1, 0, N - 1);
	const float *a = &wts[((size_t)z0 * N + x0) * nb], *b = &wts[((size_t)z0 * N + x1) * nb];
	const float *c = &wts[((size_t)z1 * N + x0) * nb], *d = &wts[((size_t)z1 * N + x1) * nb];
	for (int k = 0; k < nb; k++) {
		float top = a[k] + (b[k] - a[k]) * tx, bot = c[k] + (d[k] - c[k]) * tx;
		w[k] = top + (bot - top) * tz;
	}
}

float WorldMap::shape(int b, float xm, float zm) const {
	const BiomeProfile &B = biomes[b];
	const int s = bseed[b];
	float period = 700.0f - 560.0f * std::min(1.0f, std::max(0.0f, B.roughness));
	if (B.warp > 0.0f) {
		float dx = (fbm(xm / period * 2.0f, zm / period * 2.0f, s + 5, 2) / 0.75f - 0.5f) * B.warp * period;
		float dz = (fbm(xm / period * 2.0f + 7.31f, zm / period * 2.0f - 3.17f, s + 9, 2) / 0.75f - 0.5f) * B.warp * period;
		xm += dx; zm += dz;
	}
	int oc = std::max(1, std::min(6, B.octaves));
	float norm = 1.0f - std::ldexp(1.0f, -oc);
	float n = fbm(xm / period, zm / period, s, oc) / norm;
	if (B.ridge > 0.0f) {
		float r = 1.0f - std::fabs(2.0f * n - 1.0f);
		n = n + (r - n) * B.ridge;
	}
	return n;
}

float WorldMap::height_f(float vx, float vz) const {
	float w[64];
	weights_at(vx, vz, w);
	float xm = vx / 16.0f, zm = vz / 16.0f;
	float hm = 0.0f;
	for (int b = 0; b < nb; b++) {
		if (w[b] <= 1e-4f) continue;
		const BiomeProfile &B = biomes[b];
		hm += w[b] * (B.base_m + B.relief_m * shape(b, xm, zm));
	}
	return (float)p.y0 + hm * p.vscale;
}

int WorldMap::biome_at(int vx, int vz) const {
	float w[64];
	weights_at((float)vx + 0.5f, (float)vz + 0.5f, w);
	int best = 0;
	for (int b = 1; b < nb; b++)
		if (w[b] > w[best]) best = b;
	return best;
}

// ================================================================ terrain

static std::atomic<uint64_t> g_uid{ 1 };
MapTerrain::MapTerrain(std::shared_ptr<const WorldMap> m) : map(std::move(m)), prefabs(std::make_shared<std::vector<PrefabStamp>>()), uid(g_uid++) {}

static inline float bil(float a, float b, float c, float d, float fx, float fz) {
	float top = a + (b - a) * fx, bot = c + (d - c) * fx;
	return top + (bot - top) * fz;
}
static inline int finish_h(float h, int gx, int gz, int seed, int H) {
	float bump = value_noise((float)gx / 23.0f, (float)gz / 23.0f, seed + 101) * 2.0f;
	int g = (int)std::floor(h + bump);
	return g < 2 ? 2 : (g > H - 4 ? H - 4 : g);
}
static inline bool is_cliff(float a, float b, float c, float d) {
	float s = std::max(std::max(std::fabs(b - a), std::fabs(c - a)), std::fabs(d - a)) / (float)LAT;
	return s > 1.0f;
}

int MapTerrain::ground(int gx, int gz) const {
	int lx = floordiv(gx, LAT), lz = floordiv(gz, LAT);
	float fx = (float)(gx - lx * LAT) * (1.0f / LAT), fz = (float)(gz - lz * LAT) * (1.0f / LAT);
	float a = lattice(lx, lz), b = lattice(lx + 1, lz), c = lattice(lx, lz + 1), d = lattice(lx + 1, lz + 1);
	return finish_h(bil(a, b, c, d, fx, fz), gx, gz, (int)(map->p.seed & 0x3FFFFFFF), map->p.height);
}

int MapTerrain::column_biome(int gx, int gz) const {
	float w[64];
	map->weights_at((float)gx + 0.5f, (float)gz + 0.5f, w);
	float r = hash3(gx, (int)(map->p.seed & 0xFFFFF) * 7 + 3, gz);
	float acc = 0.0f;
	for (int b = 0; b < map->nb; b++) {
		acc += w[b];
		if (r < acc) return b;
	}
	return map->nb - 1;
}

void MapTerrain::block(int x0, int z0, int nx, int nz, Block &B, bool mats) const {
	B.x0 = x0; B.z0 = z0; B.nx = nx; B.nz = nz;
	B.h.resize((size_t)nx * nz);
	if (mats) { B.b.resize((size_t)nx * nz); B.cliff.resize((size_t)nx * nz); }
	int lx0 = floordiv(x0, LAT), lz0 = floordiv(z0, LAT);
	int lx1 = floordiv(x0 + nx - 1, LAT) + 1, lz1 = floordiv(z0 + nz - 1, LAT) + 1;
	int ln = lx1 - lx0 + 1;
	std::vector<float> L((size_t)ln * (lz1 - lz0 + 1));
	for (int lz = lz0; lz <= lz1; lz++)
		for (int lx = lx0; lx <= lx1; lx++) L[(size_t)(lz - lz0) * ln + (lx - lx0)] = lattice(lx, lz);
	const int seed = (int)(map->p.seed & 0x3FFFFFFF), H = map->p.height;
	B.hmin = INT32_MAX; B.hmax = INT32_MIN;
	for (int z = 0; z < nz; z++)
		for (int x = 0; x < nx; x++) {
			int gx = x0 + x, gz = z0 + z;
			int lx = floordiv(gx, LAT), lz = floordiv(gz, LAT);
			float fx = (float)(gx - lx * LAT) * (1.0f / LAT), fz = (float)(gz - lz * LAT) * (1.0f / LAT);
			const float *r0 = &L[(size_t)(lz - lz0) * ln + (lx - lx0)], *r1 = r0 + ln;
			int h = finish_h(bil(r0[0], r0[1], r1[0], r1[1], fx, fz), gx, gz, seed, H);
			size_t i = (size_t)z * nx + x;
			B.h[i] = (int16_t)h;
			B.hmin = std::min(B.hmin, h);
			B.hmax = std::max(B.hmax, h);
			if (mats) {
				B.cliff[i] = is_cliff(r0[0], r0[1], r1[0], r1[1]);
				B.b[i] = (uint8_t)column_biome(gx, gz);
			}
		}
}

// ---------------------------------------------------------------- flora

bool MapTerrain::plant_at(int ax, int az, Plant &P) const {
	const WorldMap &M = *map;
	uint32_t hh = mix32(M.p.seed, (uint32_t)ax, (uint32_t)az);
	int px = ax * ANCHOR + (int)(hh & 63u), pz = az * ANCHOR + (int)((hh >> 6) & 63u);
	int b = column_biome(px, pz);
	const BiomeProfile &B = M.biomes[b];
	if (B.flora.empty()) return false;
	const float area = (float)(ANCHOR * ANCHOR) / 256.0f / 10000.0f;  // hectares per anchor cell
	float r = u01(mix32(hh, 7u, 11u)), acc = 0.0f;
	const FloraDef *F = nullptr;
	for (const FloraDef &f : B.flora) {
		acc += f.density_per_ha * M.p.flora_mult * area;
		if (r < acc) { F = &f; break; }
	}
	if (!F || F->op == FloraDef::NONE) return false;
	int lx = floordiv(px, LAT), lz = floordiv(pz, LAT);
	float a = lattice(lx, lz), bb = lattice(lx + 1, lz), c = lattice(lx, lz + 1), d = lattice(lx + 1, lz + 1);
	float slope = std::max(std::fabs(bb - a), std::fabs(c - a)) / (float)LAT;
	if (slope > F->slope_max || slope > 1.0f) return false;
	P.op = F->op;
	P.x = px; P.z = pz;
	P.y = ground(px, pz) + 1;
	P.s = F->scale_lo + (F->scale_hi - F->scale_lo) * u01(mix32(hh, 13u, 17u));
	P.trunk = F->trunk; P.trunk_n = std::max<uint16_t>(1, F->trunk_n);
	P.leaf = F->leaf; P.leaf_n = std::max<uint16_t>(1, F->leaf_n);
	P.h = mix32(hh, 19u, 23u);
	const float s = P.s;
	int rx = 0, top = P.y;
	switch (P.op) {
		case FloraDef::OAK: rx = (int)(30 * s); top = P.y + (int)(56 * s) + (int)(10 * s) + (int)(22 * s) + 1; break;
		case FloraDef::BIRCH: rx = (int)(18 * s); top = P.y + (int)(70 * s) + (int)(30 * s) + 1; break;
		case FloraDef::PINE: rx = (int)(38 * s); top = P.y + (int)(120 * s) + 9; break;
		case FloraDef::BUSH: rx = (int)(14 * s); top = P.y + 2 * (int)(10 * s); break;
		case FloraDef::FERN: rx = (int)(6 * s) + 1; top = P.y + (int)(8 * s) + 1; break;
		case FloraDef::BOULDER: rx = (int)(16 * s); top = P.y - 3 + (int)(11 * s) + 1; break;
		case FloraDef::STUMP: rx = 4; top = P.y + (int)(10 * s); break;
		default: return false;
	}
	rx = std::min(rx, FLORA_REACH - 4);
	top = std::min(top, M.p.height - 2);
	P.bx0 = P.x - rx - 1; P.bx1 = P.x + rx + 2;
	P.bz0 = P.z - rx - 1; P.bz1 = P.z + rx + 2;
	P.by0 = P.y - 20; P.by1 = top;  // boulders sink, trunks root
	return P.by1 > P.by0;
}

static inline uint16_t shade(uint16_t base, uint16_t n, int x, int y, int z) {
	return n <= 1 ? base : (uint16_t)(base + (uint16_t)((int)(hash3(x, y, z) * (float)n) % n));
}

uint16_t MapTerrain::plant_voxel(const Plant &P, int x, int y, int z, bool *hard) const {
	if (hard) *hard = false;
	if (y < P.by0 || y >= P.by1) return 0;
	const float s = P.s;
	int dx = x - P.x, dz = z - P.z, dy = y - P.y;
	int d2 = dx * dx + dz * dz;
	auto trunk = [&](int r, int H) -> bool {
		bool t = d2 <= r * r + r && dy >= -3 && dy < H;
		if (t && hard) *hard = true;
		return t;
	};
	// leaves: gaps only in the outer shell (e > 0.6), so the crown interior makes no hidden faces
	auto leaf = [&](float e) -> uint16_t { return (e > 0.6f && hash3(x, y + 7919, z) < 0.1f) ? (uint16_t)0 : shade(P.leaf, P.leaf_n, x, y, z); };
	switch (P.op) {
		case FloraDef::OAK: {
			int H = (int)(56 * s);
			if (trunk(3, H)) return shade(P.trunk, P.trunk_n, x, y, z);
			int cy = P.y + H + (int)(10 * s);
			float rx = (float)(int)(30 * s), ry = (float)(int)(22 * s);
			float e = (float)d2 / (rx * rx) + (float)((y - cy) * (y - cy)) / (ry * ry);
			return e <= 1.0f ? leaf(e) : 0;
		}
		case FloraDef::BIRCH: {
			int H = (int)(70 * s);
			if (trunk(2, H)) return shade(P.trunk, P.trunk_n, x, y, z);
			int cy = P.y + H;
			float rx = (float)(int)(18 * s), ry = (float)(int)(30 * s);
			float e = (float)d2 / (rx * rx) + (float)((y - cy) * (y - cy)) / (ry * ry);
			return e <= 1.0f ? leaf(e) : 0;
		}
		case FloraDef::PINE: {
			int H = (int)(120 * s);
			if (trunk(3, H)) return shade(P.trunk, P.trunk_n, x, y, z);
			int base = P.y + (int)(20 * s), top = P.y + H + 8;
			if (y < base || y >= top) return 0;
			float R0 = (float)(int)(38 * s);
			float R = R0 * (float)(top - y) / (float)(top - base);
			if (((y - base) % 12) >= 8) R *= 0.8f;
			return (float)d2 <= R * R ? leaf((float)d2 / (R * R)) : 0;
		}
		case FloraDef::BUSH: {
			float rx = (float)(int)(14 * s), ry = (float)(int)(10 * s);
			int cy = P.y + (int)ry - 2;
			float e = (float)d2 / (rx * rx) + (float)((y - cy) * (y - cy)) / (ry * ry);
			return (e <= 1.0f && y >= P.y) ? leaf(e) : 0;
		}
		case FloraDef::FERN: {
			int r = (int)(6 * s) + 1, H = (int)(8 * s) + 1;
			if (dy < 0 || dy >= H || d2 > r * r) return 0;
			// fronds: radial spokes that droop with distance
			if (hash3(x, y + 31, z) < 0.45f) return 0;
			return (float)dy <= (float)H * (1.0f - std::sqrt((float)d2) / (float)(r + 1)) + 1.0f ? shade(P.leaf, P.leaf_n, x, y, z) : 0;
		}
		case FloraDef::BOULDER: {
			float rx = (float)(int)(16 * s), ry = (float)(int)(11 * s);
			int cy = P.y - 3;
			float jit = 0.85f + 0.15f * hash3(x >> 2, (y >> 2) + 3, z >> 2);
			float e = (float)d2 / (rx * rx) + (float)((y - cy) * (y - cy)) / (ry * ry);
			if (e > jit) return 0;
			if (hard) *hard = true;
			return shade(P.trunk, P.trunk_n, x, y, z);
		}
		case FloraDef::STUMP:
			return trunk(4, (int)(10 * s)) ? shade(P.trunk, P.trunk_n, x, y, z) : 0;
		default: return 0;
	}
}

void MapTerrain::stamp_flora(int ox, int oy, int oz, int s, int off, int nx, int ny, int nz, uint16_t *out) const {
	const int X1 = ox + nx * s, Y1 = oy + ny * s, Z1 = oz + nz * s;
	if (flora)
	for (int az = floordiv(oz - FLORA_REACH, ANCHOR); az <= floordiv(Z1 - 1 + FLORA_REACH, ANCHOR); az++)
		for (int ax = floordiv(ox - FLORA_REACH, ANCHOR); ax <= floordiv(X1 - 1 + FLORA_REACH, ANCHOR); ax++) {
			Plant P;
			if (!plant_at(ax, az, P)) continue;
			if (P.bx1 <= ox || P.bx0 >= X1 || P.bz1 <= oz || P.bz0 >= Z1 || P.by1 <= oy || P.by0 >= Y1) continue;
			// cell ranges whose sample voxel lies in the plant box
			auto lo = [&](int b0, int o) { int i = (b0 - o - off + s - 1); return std::max(0, floordiv(i, s)); };
			auto hi = [&](int b1, int o, int n) { int i = (b1 - 1 - o - off); return std::min(n - 1, floordiv(i, s)); };
			int i0 = lo(P.bx0, ox), i1 = hi(P.bx1, ox, nx), k0 = lo(P.bz0, oz), k1 = hi(P.bz1, oz, nz), j0 = lo(P.by0, oy), j1 = hi(P.by1, oy, ny);
			for (int j = j0; j <= j1; j++)
				for (int k = k0; k <= k1; k++)
					for (int i = i0; i <= i1; i++) {
						int x = ox + i * s + off, y = oy + j * s + off, z = oz + k * s + off;
						bool hard;
						uint16_t v = plant_voxel(P, x, y, z, &hard);
						if (!v) continue;
						uint16_t &o = out[(size_t)i + (size_t)nx * ((size_t)k + (size_t)nz * j)];
						if (hard || o == 0) o = v;  // trunks, stumps and boulders replace anything; leaves only fill air
					}
		}
	stamp_prefabs(ox, oy, oz, s, off, nx, ny, nz, out);
}

void MapTerrain::stamp_prefabs(int ox, int oy, int oz, int s, int off, int nx, int ny, int nz, uint16_t *out) const {
	auto pf = std::atomic_load(&prefabs);  // the list is replaced wholesale (atomic_store), never mutated
	if (!pf || pf->empty()) return;
	const int X1 = ox + nx * s, Y1 = oy + ny * s, Z1 = oz + nz * s;
	for (const PrefabStamp &P : *pf) {
		if (P.ox + P.nx <= ox || P.ox >= X1 || P.oz + P.nz <= oz || P.oz >= Z1 || P.oy + P.ny <= oy || P.oy >= Y1) continue;
		for (int j = 0; j < ny; j++) {
			int y = oy + j * s + off - P.oy;
			if (y < 0 || y >= P.ny) continue;
			for (int k = 0; k < nz; k++) {
				int z = oz + k * s + off - P.oz;
				if (z < 0 || z >= P.nz) continue;
				for (int i = 0; i < nx; i++) {
					int x = ox + i * s + off - P.ox;
					if (x < 0 || x >= P.nx) continue;
					uint16_t v = P.v[(size_t)x + (size_t)P.nx * ((size_t)z + (size_t)P.nz * y)];
					if (v) out[(size_t)i + (size_t)nx * ((size_t)k + (size_t)nz * j)] = v;
				}
			}
		}
	}
}

// ---------------------------------------------------------------- generate

namespace {
struct ColCache {
	uint64_t uid = 0;
	int sx = INT32_MIN, sz = INT32_MIN;
	MapTerrain::Block B;
	std::vector<uint32_t> cover;  // per column: cover entry + 1 (0 = none) | height << 8
};
// raw pointer, leaked once per thread (thread_local objects with destructors crash a MinGW DLL at exit)
static thread_local ColCache *tl_cache = nullptr;
}  // namespace

void MapTerrain::generate(int sx, int sy, int sz, uint16_t *out) const {
	auto t0 = std::chrono::steady_clock::now();
	if (!tl_cache) tl_cache = new ColCache();
	ColCache &C = *tl_cache;
	const WorldMap &M = *map;
	const int X0 = sx * SEC, Y0 = sy * SEC, Z0 = sz * SEC;
	if (C.uid != uid || C.sx != sx || C.sz != sz) {
		block(X0, Z0, SEC, SEC, C.B, true);
		C.cover.assign((size_t)SEC * SEC, 0);
		const int cs = (int)(M.p.seed & 0xFFFFF) + 7;
		for (int z = 0; z < SEC; z++)
			for (int x = 0; x < SEC; x++) {
				size_t i = (size_t)z * SEC + x;
				if (C.B.cliff[i]) continue;
				const BiomeProfile &B = M.biomes[C.B.b[i]];
				float r = hash3(X0 + x, cs, Z0 + z), acc = 0.0f;
				for (size_t c = 0; c < B.cover.size(); c++) {
					acc += B.cover[c].density * M.p.cover_mult;
					if (r < acc) {
						int hgt = 1 + (int)(hash3(Z0 + z, X0 + x, cs) * (float)B.cover[c].max_h);
						if (hgt > B.cover[c].max_h) hgt = B.cover[c].max_h;
						C.cover[i] = (uint32_t)(c + 1) | ((uint32_t)hgt << 8);
						break;
					}
				}
			}
		C.uid = uid; C.sx = sx; C.sz = sz;
	}
	const size_t N3 = (size_t)SEC * SEC * SEC;
	std::memset(out, 0, N3 * sizeof(uint16_t));
	if (Y0 <= C.B.hmax + 8) {
		for (int z = 0; z < SEC; z++)
			for (int x = 0; x < SEC; x++) {
				size_t i = (size_t)z * SEC + x;
				const int h = C.B.h[i], gx = X0 + x, gz = Z0 + z;
				const BiomeProfile &B = M.biomes[C.B.b[i]];
				const bool cl = C.B.cliff[i] != 0;
				int ytop = std::min(Y0 + SEC - 1, h);
				for (int gy = Y0; gy <= ytop; gy++) {
					int depth = h - gy;
					uint16_t v;
					if (depth >= B.deep_depth) v = B.stone;
					else if (depth == 0) v = cl ? shade(B.cliff, B.cliff_n, gx, gy, gz) : shade(B.top, B.top_n, gx, gy, gz);
					else if (depth < B.sub_depth) v = cl ? shade(B.cliff, B.cliff_n, gx, gy, gz) : shade(B.sub, B.sub_n, gx, gy, gz);
					else v = shade(B.deep, B.deep_n, gx, gy, gz);
					out[(size_t)x + SEC * ((size_t)z + SEC * (size_t)(gy - Y0))] = v;
				}
				uint32_t cv = C.cover[i];
				if (cv) {
					const CoverDef &cd = B.cover[(cv & 0xFF) - 1];
					int ch = (int)(cv >> 8);
					for (int gy = std::max(Y0, h + 1); gy <= std::min(Y0 + SEC - 1, h + ch); gy++)
						out[(size_t)x + SEC * ((size_t)z + SEC * (size_t)(gy - Y0))] = shade(cd.mat, cd.n, gx, gy, gz);
				}
			}
	}
	stamp_flora(X0, Y0, Z0, 1, 0, SEC, SEC, SEC, out);
	if (record_times) {
		float ms = (float)std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
		std::lock_guard<std::mutex> lk(tm);
		if (gen_times.size() < 4000000) gen_times.push_back({ ms, thread_index() });
	}
}

// ================================================================ LOD tiles

struct FaceDef { int n[3]; int c[4][3]; };
static const FaceDef FACES[6] = {
	{ { 1, 0, 0 }, { { 1, 0, 0 }, { 1, 1, 0 }, { 1, 1, 1 }, { 1, 0, 1 } } },
	{ { -1, 0, 0 }, { { 0, 0, 1 }, { 0, 1, 1 }, { 0, 1, 0 }, { 0, 0, 0 } } },
	{ { 0, 1, 0 }, { { 0, 1, 0 }, { 0, 1, 1 }, { 1, 1, 1 }, { 1, 1, 0 } } },
	{ { 0, -1, 0 }, { { 0, 0, 0 }, { 1, 0, 0 }, { 1, 0, 1 }, { 0, 0, 1 } } },
	{ { 0, 0, 1 }, { { 1, 0, 1 }, { 1, 1, 1 }, { 0, 1, 1 }, { 0, 0, 1 } } },
	{ { 0, 0, -1 }, { { 0, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 }, { 1, 0, 0 } } },
};
static const float AO_LEVEL[4] = { 0.5f, 0.68f, 0.84f, 1.0f };

static inline int ceil4(int v) { return floordiv(v + LODS - 1, LODS) * LODS; }

int lod_top(const MapTerrain &T, int gx, int gz) {
	int m = INT32_MIN;
	for (int z = gz - 1; z < gz + LODS + 1; z++)
		for (int x = gx - 1; x < gx + LODS + 1; x++) m = std::max(m, T.ground(x, z) + 1);
	return ceil4(m);
}

void build_lod_tile(const MapTerrain &T, const vw::Material *mats, const vw::MeshParams &mp, int sx, int sz, int ncol, bool skirts, LodMesh &out) {
	const WorldMap &M = *T.map;
	const int X0 = sx * SEC, Z0 = sz * SEC, W = ncol * SEC, NC = W / LODS, NP = NC + 2, HY = M.p.height / LODS;
	out = LodMesh();
	out.cx0 = X0 / LODS; out.cz0 = Z0 / LODS; out.ncx = NC; out.ncz = NC;
	// ground heights for every padded cell footprint: columns [X0 - 4 - 1, X0 + W + 4 + 1)
	MapTerrain::Block B;
	const int bx0 = X0 - LODS - 1, bz0 = Z0 - LODS - 1, bn = W + 2 * LODS + 2;
	T.block(bx0, bz0, bn, bn, B, false);
	std::vector<int> top((size_t)NP * NP);
	for (int k = 0; k < NP; k++)
		for (int i = 0; i < NP; i++) {
			int gx = X0 + (i - 1) * LODS, gz = Z0 + (k - 1) * LODS, m = INT32_MIN;
			for (int z = gz - 1; z < gz + LODS + 1; z++)
				for (int x = gx - 1; x < gx + LODS + 1; x++) m = std::max(m, B.at(x, z) + 1);
			top[(size_t)k * NP + i] = ceil4(m);
		}
	// occupancy grid (padded by one cell in x/z)
	std::vector<uint16_t> G((size_t)NP * NP * HY, 0);
	auto g = [&](int i, int j, int k) -> uint16_t & { return G[(size_t)i + (size_t)NP * ((size_t)k + (size_t)NP * j)]; };
	for (int k = 0; k < NP; k++)
		for (int i = 0; i < NP; i++) {
			int gx = X0 + (i - 1) * LODS + 2, gz = Z0 + (k - 1) * LODS + 2;  // centre column
			const BiomeProfile &P = M.biomes[T.column_biome(gx, gz)];
			int lx = floordiv(gx, LAT), lz = floordiv(gz, LAT);
			bool cl = is_cliff(T.lattice(lx, lz), T.lattice(lx + 1, lz), T.lattice(lx, lz + 1), T.lattice(lx + 1, lz + 1));
			int tj = std::min(HY, top[(size_t)k * NP + i] / LODS);
			for (int j = 0; j < tj; j++) {
				int depth = (tj - 1 - j) * LODS;
				uint16_t v = depth >= P.deep_depth ? P.stone : (depth == 0 ? (cl ? P.cliff : P.top) : (depth < P.sub_depth ? (cl ? P.cliff : P.sub) : P.deep));
				g(i, j, k) = v;
			}
		}
	T.stamp_flora(X0 - LODS, 0, Z0 - LODS, LODS, LODS / 2, NP, HY, NP, G.data());
	// mesh
	vw::MeshBuf &Bf = out.m;
	const float scale = mp.scale, ox = mp.off[0], oy = mp.off[1], oz = mp.off[2];
	auto solid = [&](int i, int j, int k) -> int { return j < 0 || (j < HY && i >= 0 && i < NP && k >= 0 && k < NP && g(i, j, k) != 0); };
	auto sway = [&](uint16_t id) { return mats[id].sway > 0.0f; };
	for (int j = 0; j < HY; j++)
		for (int k = 1; k <= NC; k++)
			for (int i = 1; i <= NC; i++) {
				uint16_t id = g(i, j, k);
				if (!id) continue;
				out.cells_solid++;
				const vw::Material &Mt = mats[id];
				for (int f = 0; f < 6; f++) {
					const FaceDef &F = FACES[f];
					int ni = i + F.n[0], nj = j + F.n[1], nk = k + F.n[2];
					if (nj < 0) continue;
					uint16_t nbv = (nj < HY) ? g(ni, nj, nk) : 0;
					// A padding cell (outside the tile) culls an outward face only up to the neighbour's ground top. Flora
					// stamped into padding must not: the neighbour may be drawn at full res instead, and a culled face
					// above min(own top, neighbour top) (the skirt top) left a crack (verification F1, 2026-12-11).
					// Next to a drawn LOD neighbour the extra face lies inside that neighbour's solid cell (hidden). Only
					// the tile's own ground band needs it (flora-on-flora faces stay culled: the full-res side draws them).
					if (nbv && (ni < 1 || ni > NC || nk < 1 || nk > NC) && nj * LODS >= top[(size_t)nk * NP + ni] &&
							j * LODS < top[(size_t)k * NP + i]) nbv = 0;
					if (nbv != 0 && !(!sway(id) && sway(nbv))) continue;
					int ua = -1, va = -1;
					if (F.n[0] == 0) ua = 0;
					if (F.n[1] == 0) { if (ua >= 0) va = 1; else ua = 1; }
					if (F.n[2] == 0) { if (ua >= 0) va = 2; else ua = 2; }
					int ao[4];
					for (int q = 0; q < 4; q++) {
						int s1[3] = { 0, 0, 0 }, s2[3] = { 0, 0, 0 };
						s1[ua] = F.c[q][ua] ? 1 : -1;
						s2[va] = F.c[q][va] ? 1 : -1;
						int a1 = solid(ni + s1[0], nj + s1[1], nk + s1[2]);
						int a2 = solid(ni + s2[0], nj + s2[1], nk + s2[2]);
						int ac = solid(ni + s1[0] + s2[0], nj + s1[1] + s2[1], nk + s1[2] + s2[2]);
						ao[q] = (a1 && a2) ? 0 : 3 - a2 - a1 - ac;
					}
					// openness: cover above the face cell (canopy), a cheap stand-in for the baked sky
					int cover = 0;
					for (int u = nj + 1; u < std::min(HY, nj + 9); u++) cover += g(ni, u, nk) != 0;
					float skyv = std::max(0.35f, 1.0f - 0.12f * (float)cover) * (F.n[1] == 0 ? 0.92f : 1.0f);
					if (Mt.glow) skyv = 1.0f;
					int vx = X0 + (i - 1) * LODS, vy = j * LODS, vz = Z0 + (k - 1) * LODS;
					int base = (int)Bf.verts();
					float u2x = ((float)vx + 2.0f + ox) * scale, u2z = ((float)vz + 2.0f + oz) * scale;
					float nf[3] = { (float)F.n[0], (float)F.n[1], (float)F.n[2] };
					for (int q = 0; q < 4; q++) {
						float m = Mt.glow ? 1.0f : AO_LEVEL[ao[q]];
						Bf.pos.push_back(((float)(vx + F.c[q][0] * LODS) + ox) * scale);
						Bf.pos.push_back(((float)(vy + F.c[q][1] * LODS) + oy) * scale);
						Bf.pos.push_back(((float)(vz + F.c[q][2] * LODS) + oz) * scale);
						Bf.nrm.insert(Bf.nrm.end(), nf, nf + 3);
						Bf.col.push_back(m * Mt.r); Bf.col.push_back(m * Mt.g); Bf.col.push_back(m * Mt.b); Bf.col.push_back(skyv);
						Bf.uv.push_back(0.0f); Bf.uv.push_back(Mt.surface);
						Bf.uv2.push_back(u2x); Bf.uv2.push_back(u2z);
					}
					static const int QA[6] = { 0, 2, 1, 0, 3, 2 }, QB[6] = { 1, 3, 2, 1, 0, 3 };
					const int *qq = (ao[1] + ao[3] < ao[2] + ao[0]) ? QA : QB;
					for (int q = 0; q < 6; q++) Bf.idx.push_back(base + qq[q]);
				}
			}
	if (!skirts) return;
	// Downward skirts on every tile edge: from min(own top, pure neighbour top) down to below the lowest ground of
	// the two voxel columns either side of the edge. Hidden inside a present neighbour; covers the step to a lower
	// neighbour that is not drawn (full-res columns, which are never higher than this cell, or the far field).
	for (int e = 0; e < 4; e++) {
		// e: 0 = +x, 1 = -x, 2 = +z, 3 = -z
		for (int c = 1; c <= NC; c++) {
			int i = e == 0 ? NC : (e == 1 ? 1 : c), k = e == 2 ? NC : (e == 3 ? 1 : c);
			int ni = i + (e == 0 ? 1 : (e == 1 ? -1 : 0)), nk = k + (e == 2 ? 1 : (e == 3 ? -1 : 0));
			int t_own = top[(size_t)k * NP + i], t_nb = top[(size_t)nk * NP + ni];
			int ytop = std::min(t_own, t_nb);
			// voxel rows along the edge, both sides of the plane
			int lo = INT32_MAX;
			for (int r = 0; r < LODS; r++) {
				int ax, az, bx, bz;
				if (e < 2) {
					int plane = e == 0 ? X0 + W : X0;
					az = bz = Z0 + (c - 1) * LODS + r;
					ax = plane - 1; bx = plane;
				} else {
					int plane = e == 2 ? Z0 + W : Z0;
					ax = bx = X0 + (c - 1) * LODS + r;
					az = plane - 1; bz = plane;
				}
				lo = std::min(lo, std::min(B.at(ax, az), B.at(bx, bz)));
			}
			int ybot = lo - 2;
			if (ytop <= ybot) continue;
			out.skirt.push_back((float)e); out.skirt.push_back((float)c); out.skirt.push_back((float)ytop); out.skirt.push_back((float)ybot);
			const BiomeProfile &P = M.biomes[T.column_biome(X0 + (i - 1) * LODS + 2, Z0 + (k - 1) * LODS + 2)];
			const vw::Material &Mt = mats[P.sub];
			float x0, x1, z0, z1;
			int fi = e == 0 ? 0 : (e == 1 ? 1 : (e == 2 ? 4 : 5));
			if (e < 2) { x0 = x1 = (float)(e == 0 ? X0 + W : X0); z0 = (float)(Z0 + (c - 1) * LODS); z1 = z0 + LODS; }
			else { z0 = z1 = (float)(e == 2 ? Z0 + W : Z0); x0 = (float)(X0 + (c - 1) * LODS); x1 = x0 + LODS; }
			const FaceDef &F = FACES[fi];
			int base = (int)Bf.verts();
			float nf[3] = { (float)F.n[0], (float)F.n[1], (float)F.n[2] };
			for (int q = 0; q < 4; q++) {
				float px = F.c[q][0] ? x1 : x0, pz = F.c[q][2] ? z1 : z0;
				if (e < 2) pz = (F.c[q][2] ? z1 : z0);
				else px = (F.c[q][0] ? x1 : x0);
				float py = (float)(F.c[q][1] ? ytop : ybot);
				Bf.pos.push_back((px + ox) * scale); Bf.pos.push_back((py + oy) * scale); Bf.pos.push_back((pz + oz) * scale);
				Bf.nrm.insert(Bf.nrm.end(), nf, nf + 3);
				Bf.col.push_back(0.6f * Mt.r); Bf.col.push_back(0.6f * Mt.g); Bf.col.push_back(0.6f * Mt.b); Bf.col.push_back(0.8f);
				Bf.uv.push_back(0.0f); Bf.uv.push_back(Mt.surface);
				Bf.uv2.push_back((px + ox) * scale); Bf.uv2.push_back((pz + oz) * scale);
			}
			static const int QB[6] = { 1, 3, 2, 1, 0, 3 };
			for (int q = 0; q < 6; q++) Bf.idx.push_back(base + QB[q]);
		}
	}
}

// ================================================================ far tiles

void build_far_tile(const MapTerrain &T, const FarParams &fp, const vw::MeshParams &mp, int tx, int tz, FarMesh &out) {
	const WorldMap &M = *T.map;
	const int X0 = tx * fp.tile, Z0 = tz * fp.tile, n = fp.tile / fp.cell;
	out = FarMesh();
	out.tx = tx; out.tz = tz; out.n = n;
	// samples of the smooth height on a global grid (step fp.sample) over the tile grown by two cells
	const int gx0 = X0 - 2 * fp.cell, gz0 = Z0 - 2 * fp.cell, ns = (fp.tile + 4 * fp.cell) / fp.sample + 1;
	std::vector<float> S((size_t)ns * ns);
	for (int k = 0; k < ns; k++)
		for (int i = 0; i < ns; i++) S[(size_t)k * ns + i] = M.height_f((float)(gx0 + i * fp.sample), (float)(gz0 + k * fp.sample));
	// vertex heights for (n + 3)^2 vertices (one border ring for normals): min over the samples within +-cell
	const int nv = n + 3, w = fp.cell / fp.sample;
	std::vector<float> Hv((size_t)nv * nv);
	for (int k = 0; k < nv; k++)
		for (int i = 0; i < nv; i++) {
			int ci = (i - 1) * fp.cell + 2 * fp.cell, ck = (k - 1) * fp.cell + 2 * fp.cell;  // offset into the sample grid (voxels)
			int si = ci / fp.sample, sk = ck / fp.sample;
			float m = 1e30f;
			for (int b = std::max(0, sk - w); b <= std::min(ns - 1, sk + w); b++)
				for (int a = std::max(0, si - w); a <= std::min(ns - 1, si + w); a++) m = std::min(m, S[(size_t)b * ns + a]);
			Hv[(size_t)k * nv + i] = std::floor(m) - (float)fp.margin;
		}
	out.h.resize((size_t)(n + 1) * (n + 1));
	for (int k = 0; k <= n; k++)
		for (int i = 0; i <= n; i++) out.h[(size_t)k * (n + 1) + i] = Hv[(size_t)(k + 1) * nv + (i + 1)];
	vw::MeshBuf &Bf = out.m;
	Bf.reserve_quads((size_t)n * n);
	const float scale = mp.scale, ox = mp.off[0], oy = mp.off[1], oz = mp.off[2];
	float wv[64];
	for (int k = 0; k <= n; k++)
		for (int i = 0; i <= n; i++) {
			float x = (float)(X0 + i * fp.cell), z = (float)(Z0 + k * fp.cell);
			float y = Hv[(size_t)(k + 1) * nv + (i + 1)];
			float dx = Hv[(size_t)(k + 1) * nv + (i + 2)] - Hv[(size_t)(k + 1) * nv + i];
			float dz = Hv[(size_t)(k + 2) * nv + (i + 1)] - Hv[(size_t)k * nv + (i + 1)];
			float nx = -dx, ny = 2.0f * (float)fp.cell, nz = -dz;
			float l = std::sqrt(nx * nx + ny * ny + nz * nz);
			Bf.pos.push_back((x + ox) * scale); Bf.pos.push_back((y + oy) * scale); Bf.pos.push_back((z + oz) * scale);
			Bf.nrm.push_back(nx / l); Bf.nrm.push_back(ny / l); Bf.nrm.push_back(nz / l);
			M.weights_at(x, z, wv);
			float c[3] = { 0, 0, 0 };
			for (int b = 0; b < M.nb; b++)
				for (int q = 0; q < 3; q++) c[q] += wv[b] * M.biomes[b].far_rgb[q];
			Bf.col.push_back(c[0]); Bf.col.push_back(c[1]); Bf.col.push_back(c[2]); Bf.col.push_back(1.0f);
			Bf.uv.push_back(0.0f); Bf.uv.push_back(6.0f);
			Bf.uv2.push_back((x + ox) * scale); Bf.uv2.push_back((z + oz) * scale);
		}
	for (int k = 0; k < n; k++)
		for (int i = 0; i < n; i++) {
			int a = k * (n + 1) + i, b = a + 1, c = a + (n + 1), d = c + 1;
			// clockwise seen from above (Godot front face)
			Bf.idx.push_back(a); Bf.idx.push_back(b); Bf.idx.push_back(d);
			Bf.idx.push_back(a); Bf.idx.push_back(d); Bf.idx.push_back(c);
		}
}

// ================================================================ seam check (numeric, on mesh buffers)

int64_t seam_check_tile(const MapTerrain &T, const vw::Material *mats, int sx, int sz, int edge_mask, bool skirts, int64_t &rows, int64_t &gap_vox) {
	vw::MeshParams mp;  // unit params: positions in voxels / 16
	LodMesh L;
	build_lod_tile(T, mats, mp, sx, sz, 1, skirts, L);
	const float s = mp.scale;
	int64_t bad = 0;
	for (int e = 0; e < 4; e++) {
		if (!(edge_mask & (1 << e))) continue;
		std::vector<std::vector<std::pair<int, int>>> cov(SEC);
		int plane = e == 0 ? (sx + 1) * SEC : (e == 1 ? sx * SEC : (e == 2 ? (sz + 1) * SEC : sz * SEC));
		float nwant[3] = { e == 0 ? 1.f : (e == 1 ? -1.f : 0.f), 0, e == 2 ? 1.f : (e == 3 ? -1.f : 0.f) };
		for (size_t q = 0; q + 3 < L.m.verts(); q += 4) {
			const float *n = &L.m.nrm[q * 3];
			if (n[0] != nwant[0] || n[2] != nwant[2] || n[1] != 0) continue;
			float a = 1e9f, b = -1e9f, y0 = 1e9f, y1 = -1e9f, pl = 0;
			for (int k = 0; k < 4; k++) {
				const float *p = &L.m.pos[(q + k) * 3];
				float u = e < 2 ? p[2] : p[0];
				pl = e < 2 ? p[0] : p[2];
				a = std::min(a, u); b = std::max(b, u); y0 = std::min(y0, p[1]); y1 = std::max(y1, p[1]);
			}
			if (std::fabs(pl - (float)plane * s) > 1e-4f) continue;
			int base = e < 2 ? sz * SEC : sx * SEC;
			for (int r = (int)std::lround(a / s) - base; r < (int)std::lround(b / s) - base; r++)
				if (r >= 0 && r < SEC) cov[r].push_back({ (int)std::lround(y0 / s), (int)std::lround(y1 / s) });
		}
		for (int r = 0; r < SEC; r++) {
			int gx, gz, tx, tz;  // the full-res column just across the plane, the LOD tile's column just inside
			if (e < 2) { gz = tz = sz * SEC + r; gx = e == 0 ? plane : plane - 1; tx = e == 0 ? plane - 1 : plane; }
			else { gx = tx = sx * SEC + r; gz = e == 2 ? plane : plane - 1; tz = e == 2 ? plane - 1 : plane; }
			int hN = T.ground(gx, gz) + 1;
			int b = lod_top(T, floordiv(tx, LODS) * LODS, floordiv(tz, LODS) * LODS);
			rows++;
			if (b < hN) { bad++; gap_vox += hN - b; continue; }
			auto &v = cov[r];
			std::sort(v.begin(), v.end());
			int reach = hN;
			for (auto &iv : v)
				if (iv.first <= reach) reach = std::max(reach, iv.second);
			if (reach < b) { bad++; gap_vox += b - reach; }
		}
	}
	return bad;
}

void set_cover_collision(const WorldMap &map, const vw::Material *mats, uint8_t *solid_tab, bool cover_collides,
		const uint8_t *pinned) {
	std::vector<uint8_t> keep(65536, 0);
	auto mark = [&](int a, int n) {
		for (int i = 0; i < n; i++)
			if (a + i > 0 && a + i < 65536) keep[a + i] = 1;
	};
	for (auto &b : map.biomes) {
		mark(b.top, b.top_n); mark(b.sub, b.sub_n); mark(b.deep, b.deep_n); mark(b.stone, 1); mark(b.cliff, b.cliff_n);
		for (auto &f : b.flora) { mark(f.trunk, f.trunk_n); mark(f.leaf, f.leaf_n); }
	}
	for (auto &b : map.biomes)
		for (auto &c : b.cover)
			for (int i = 0; i < c.n; i++) {
				int id = c.mat + i;
				if (id <= 0 || id >= 65536 || keep[id]) continue;
				const uint8_t def = mats[id].sway <= 0.0f ? 1 : 0;
				solid_tab[id] = (cover_collides || (pinned && pinned[id])) ? def : 0;
			}
}

}  // namespace sm
