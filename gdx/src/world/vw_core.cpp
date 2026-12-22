#include "../thread_start.h"
#include "vw_core.h"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <set>
#include <climits>
#ifdef _WIN32
#include <windows.h>
#else
#define __cdecl
#endif

namespace vw {

static inline int64_t now_us() {
	return std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}

// ================================================================ bricks

namespace {
struct UniqueScratch {  // per-thread stamp table for fast distinct-value scans
	std::vector<uint32_t> stamp = std::vector<uint32_t>(65536, 0);
	std::vector<uint16_t> slot = std::vector<uint16_t>(65536, 0);
	uint32_t gen = 0;
};
// thread_local holds only a raw pointer (leaked once per thread): a thread_local object with a destructor in a
// MinGW DLL registers a TLS destructor that runs after Godot has unloaded the extension -> crash at exit.
UniqueScratch &scratch() {
	static thread_local UniqueScratch *s = nullptr;
	if (!s) s = new UniqueScratch();
	return *s;
}
}  // namespace

void Brick::from_dense(const uint16_t *src) {
	pal.clear(); packed.clear(); dense.clear();
	uint16_t v0 = src[0];
	int i = 1;
	while (i < N && src[i] == v0) i++;
	if (i == N) {
		kind = UNIFORM; value = v0;
		pal.shrink_to_fit(); packed.shrink_to_fit(); dense.shrink_to_fit();
		return;
	}
	UniqueScratch &S = scratch();
	if (++S.gen == 0) { std::fill(S.stamp.begin(), S.stamp.end(), 0); S.gen = 1; }
	std::vector<uint16_t> uniq;
	uniq.reserve(64);
	for (int k = 0; k < N; k++) {
		uint16_t v = src[k];
		if (S.stamp[v] != S.gen) {
			S.stamp[v] = S.gen;
			uniq.push_back(v);
			if (uniq.size() > 256) break;
		}
	}
	value = 0;
	if (uniq.size() > 256) {
		kind = DENSE;
		dense.assign(src, src + N);
		pal.shrink_to_fit(); packed.shrink_to_fit();
		return;
	}
	std::sort(uniq.begin(), uniq.end());
	for (size_t k = 0; k < uniq.size(); k++) S.slot[uniq[k]] = (uint16_t)k;
	pal = uniq;
	pal.shrink_to_fit();
	if (pal.size() <= 16) {
		kind = PAL4;
		packed.assign(N / 2, 0);
		for (int k = 0; k < N; k += 2) packed[k >> 1] = (uint8_t)(S.slot[src[k]] | (S.slot[src[k + 1]] << 4));
	} else {
		kind = PAL8;
		packed.resize(N);
		for (int k = 0; k < N; k++) packed[k] = (uint8_t)S.slot[src[k]];
	}
	dense.shrink_to_fit();
}

void Brick::to_dense(uint16_t *dst) const {
	switch (kind) {
		case UNIFORM: std::fill(dst, dst + N, value); break;
		case PAL4:
			for (int k = 0; k < N; k += 2) {
				uint8_t b = packed[k >> 1];
				dst[k] = pal[b & 15];
				dst[k + 1] = pal[b >> 4];
			}
			break;
		case PAL8: for (int k = 0; k < N; k++) dst[k] = pal[packed[k]]; break;
		default: memcpy(dst, dense.data(), N * 2); break;
	}
}

void Brick::row(int y, int z, uint16_t *dst) const {
	int base = BRICK * (z + BRICK * y);
	switch (kind) {
		case UNIFORM: for (int x = 0; x < BRICK; x++) dst[x] = value; break;
		case PAL4:
			for (int x = 0; x < BRICK; x += 2) {
				uint8_t b = packed[(base + x) >> 1];
				dst[x] = pal[b & 15];
				dst[x + 1] = pal[b >> 4];
			}
			break;
		case PAL8: for (int x = 0; x < BRICK; x++) dst[x] = pal[packed[base + x]]; break;
		default: memcpy(dst, dense.data() + base, BRICK * 2); break;
	}
}

void Brick::set(int i, uint16_t v) {
	switch (kind) {
		case UNIFORM: {
			if (v == value) return;
			pal = { value, v };
			packed.assign(N / 2, 0);
			kind = PAL4;
			packed[i >> 1] |= (uint8_t)(1 << ((i & 1) * 4));
			return;
		}
		case PAL4: {
			int k = -1;
			for (size_t j = 0; j < pal.size(); j++)
				if (pal[j] == v) { k = (int)j; break; }
			if (k < 0) {
				if (pal.size() < 16) {
					pal.push_back(v);
					k = (int)pal.size() - 1;
				} else {
					std::vector<uint8_t> p8(N);
					for (int j = 0; j < N; j++) p8[j] = (packed[j >> 1] >> ((j & 1) * 4)) & 15;
					packed.swap(p8);
					kind = PAL8;
					pal.push_back(v);
					packed[i] = 16;
					return;
				}
			}
			uint8_t &b = packed[i >> 1];
			int sh = (i & 1) * 4;
			b = (uint8_t)((b & ~(15 << sh)) | (k << sh));
			return;
		}
		case PAL8: {
			int k = -1;
			for (size_t j = 0; j < pal.size(); j++)
				if (pal[j] == v) { k = (int)j; break; }
			if (k < 0) {
				if (pal.size() < 256) {
					pal.push_back(v);
					k = (int)pal.size() - 1;
				} else {
					dense.resize(N);
					for (int j = 0; j < N; j++) dense[j] = pal[packed[j]];
					packed.clear(); packed.shrink_to_fit();
					pal.clear(); pal.shrink_to_fit();
					kind = DENSE;
					dense[i] = v;
					return;
				}
			}
			packed[i] = (uint8_t)k;
			return;
		}
		default: dense[i] = v; return;
	}
}

void Brick::canonicalize() {
	if (kind == UNIFORM) return;
	std::vector<uint16_t> tmp(N);
	to_dense(tmp.data());
	from_dense(tmp.data());
}

void Brick::serialize(std::vector<uint8_t> &out) const {
	auto put16 = [&](uint16_t v) { out.push_back((uint8_t)v); out.push_back((uint8_t)(v >> 8)); };
	out.push_back((uint8_t)kind);
	switch (kind) {
		case UNIFORM: put16(value); break;
		case PAL4:
		case PAL8:
			put16((uint16_t)pal.size());
			for (uint16_t p : pal) put16(p);
			out.insert(out.end(), packed.begin(), packed.end());
			break;
		default:
			for (uint16_t d : dense) put16(d);
			break;
	}
}

// ================================================================ sections

void Section::from_dense(const uint16_t *src) {
	std::vector<uint16_t> tmp(Brick::N);
	for (int by = 0; by < 2; by++)
		for (int bz = 0; bz < 2; bz++)
			for (int bx = 0; bx < 2; bx++) {
				for (int y = 0; y < BRICK; y++)
					for (int z = 0; z < BRICK; z++)
						memcpy(&tmp[Brick::index(0, y, z)], &src[(bx * BRICK) + SEC * ((bz * BRICK + z) + SEC * (by * BRICK + y))], BRICK * 2);
				b[bx + 2 * (bz + 2 * by)].from_dense(tmp.data());
			}
}

void Section::to_dense(uint16_t *dst) const {
	for (int by = 0; by < 2; by++)
		for (int bz = 0; bz < 2; bz++)
			for (int bx = 0; bx < 2; bx++) {
				const Brick &k = b[bx + 2 * (bz + 2 * by)];
				for (int y = 0; y < BRICK; y++)
					for (int z = 0; z < BRICK; z++)
						k.row(y, z, &dst[(bx * BRICK) + SEC * ((bz * BRICK + z) + SEC * (by * BRICK + y))]);
			}
}

uint8_t Section::count_cell_occ(int cx, int cy, int cz) const {
	const Brick &k = b[(cx >> 2) + 2 * ((cz >> 2) + 2 * (cy >> 2))];
	int n = 0;
	if (k.kind == Brick::UNIFORM) {
		n = k.value ? 512 : 0;
	} else {
		uint16_t row[BRICK];
		int x0 = (cx & 3) * CELL;
		for (int y = 0; y < CELL; y++)
			for (int z = 0; z < CELL; z++) {
				k.row(((cy & 3) * CELL) + y, ((cz & 3) * CELL) + z, row);
				for (int x = 0; x < CELL; x++) n += row[x0 + x] != 0;
			}
	}
	return (uint8_t)((n * 255) / 512);
}

void Section::compute_occ() {
	bool any = false;
	uint8_t tmp[512];
	for (int cy = 0; cy < SC; cy++)
		for (int cz = 0; cz < SC; cz++)
			for (int cx = 0; cx < SC; cx++) {
				uint8_t o = count_cell_occ(cx, cy, cz);
				tmp[cell(cx, cy, cz)] = o;
				any |= o != 0;
			}
	if (!any) { occ.reset(); return; }
	if (!occ) occ.reset(new uint8_t[512]);
	memcpy(occ.get(), tmp, 512);
}

size_t Section::heap_bytes() const {
	size_t n = sizeof(Section);
	for (const Brick &k : b) n += k.heap_bytes();
	if (occ) n += 512;
	if (sky) n += 512;
	return n;
}

void Section::serialize(std::vector<uint8_t> &out) {
	for (Brick &k : b) {
		k.canonicalize();
		k.serialize(out);
	}
}

// ================================================================ noise (same as VoxelVolume)

float hash3(int x, int y, int z) {
	uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u;
	h = (h ^ (h >> 13)) * 1274126177u;
	h = h ^ (h >> 16);
	return (float)h / 4294967296.0f;
}
float value_noise(float x, float z, int seed) {
	float fx = std::floor(x), fz = std::floor(z);
	int ix = (int)fx, iz = (int)fz;
	float tx = x - fx, tz = z - fz;
	float u = tx * tx * (3.0f - 2.0f * tx);
	float v = tz * tz * (3.0f - 2.0f * tz);
	float a = hash3(ix, seed, iz), b = hash3(ix + 1, seed, iz);
	float c = hash3(ix, seed, iz + 1), d = hash3(ix + 1, seed, iz + 1);
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
float fbm(float x, float z, int seed, int octaves) {
	float amp = 0.5f, fr = 1.0f, tot = 0.0f;
	for (int o = 0; o < octaves; o++) {
		tot += amp * value_noise(x * fr, z * fr, seed + 17 * o);
		amp *= 0.5f;
		fr *= 2.0f;
	}
	return tot;
}

void HeightfieldTerrain::column(int gx, int gz, int &h, int &tuft_h) const {
	float n = fbm((float)gx / period, (float)gz / period, seed, 5);
	float d = value_noise((float)gx / 23.0f, (float)gz / 23.0f, seed + 101);  // small bumps
	h = (int)(base + (n - 0.5f) * 2.0f * amp + d * 3.0f);
	float t = hash3(gx, seed, gz);
	tuft_h = t < tuft_rate ? 1 + (int)(hash3(gz, gx, seed) * 4.0f) : 0;
}

void HeightfieldTerrain::generate(int sx, int sy, int sz, uint16_t *out) const {
	int y0 = sy * SEC;
	for (int z = 0; z < SEC; z++)
		for (int x = 0; x < SEC; x++) {
			int h, th;
			column(sx * SEC + x, sz * SEC + z, h, th);
			for (int y = 0; y < SEC; y++) {
				int gy = y0 + y;
				uint16_t v = 0;
				auto shade = [&](uint16_t base, uint16_t n) -> uint16_t {
					return n <= 1 ? base : (uint16_t)(base + (uint16_t)(hash3(sx * SEC + x, gy, sz * SEC + z) * (float)n) % n);
				};
				if (gy < h - 4) v = shade(stone, stone_n);
				else if (gy < h) v = shade(dirt, dirt_n);
				else if (gy == h) v = shade(grass, grass_n);
				else if (gy <= h + th) v = shade(tuft, tuft_n);
				out[x + SEC * (z + SEC * y)] = v;
			}
		}
	if (wall_rate <= 0.0f) return;
	const int X0 = sx * SEC, Y0 = sy * SEC, Z0 = sz * SEC;
	for (int az = floordiv(Z0 - 64, 48); az <= floordiv(Z0 + SEC, 48); az++)
		for (int ax = floordiv(X0 - 64, 48); ax <= floordiv(X0 + SEC, 48); ax++) {
			WallBox b;
			if (!wall_at(ax, az, b)) continue;
			for (int y = std::max(b.y0, Y0); y < std::min(b.y1, Y0 + SEC); y++)
				for (int z = std::max(b.z0, Z0); z < std::min(b.z1, Z0 + SEC); z++)
					for (int x = std::max(b.x0, X0); x < std::min(b.x1, X0 + SEC); x++) {
						int along = b.along_x ? x - b.x0 : z - b.z0;
						bool door = along >= b.door_lo && along < b.door_hi && y < b.y0 + 12;
						out[(x - X0) + SEC * ((z - Z0) + SEC * (y - Y0))] = door ? 0 : (y == b.y1 - 1 && (along & 7) == 0) ? wall_glow : wall;
					}
		}
}

bool HeightfieldTerrain::wall_at(int ax, int az, WallBox &b) const {
	if (hash3(ax, 17 + seed, az) >= wall_rate) return false;
	int x = ax * 48 + (int)(hash3(ax, 1, az) * 16.0f), z = az * 48 + (int)(hash3(ax, 2, az) * 16.0f);
	int h, th;
	column(x, z, h, th);
	int len = 24 + (int)(hash3(ax, 3, az) * 20.0f);
	b.along_x = hash3(ax, 4, az) < 0.5f;
	b.y0 = h - 2; b.y1 = h + 20;
	if (b.along_x) { b.x0 = x; b.x1 = x + len; b.z0 = z; b.z1 = z + 3; }
	else { b.x0 = x; b.x1 = x + 3; b.z0 = z; b.z1 = z + len; }
	b.door_lo = len / 2 - 3; b.door_hi = len / 2 + 3;
	return true;
}

// ================================================================ sky directions (bit-exact with VoxelVolume)

typedef float(__cdecl *crt_f1_t)(float);
static crt_f1_t crt_f1(const char *name) {
#ifdef _WIN32
	HMODULE m = LoadLibraryA("ucrtbase.dll");
	return m ? (crt_f1_t)GetProcAddress(m, name) : nullptr;
#else
	(void)name;
	return nullptr;
#endif
}
static float crt_sinf(float x) { static crt_f1_t f = crt_f1("sinf"); return f ? f(x) : std::sin(x); }
static float crt_cosf(float x) { static crt_f1_t f = crt_f1("cosf"); return f ? f(x) : std::cos(x); }
static float crt_asinf(float x) { static crt_f1_t f = crt_f1("asinf"); return f ? f(x) : std::asin(x); }

namespace {
struct SkyDirs {
	float d[16][3];
	SkyDirs() {
		for (int i = 0; i < 16; i++) {
			float s = std::sqrt(1.0f - ((float)i + 0.5f) / 16.0f);
			float phi = s < -1.0f ? (-3.14159265f / 2.0f) : (s > 1.0f ? (3.14159265f / 2.0f) : crt_asinf(s));
			float th = (float)i * 2.39996314f;
			float st = crt_sinf(th);
			float z = crt_cosf(phi) * st;
			float y = crt_sinf(phi);
			float x = crt_cosf(th) * crt_cosf(phi);
			d[i][0] = x; d[i][1] = y; d[i][2] = z;
		}
	}
};
const SkyDirs &sky_dirs() {
	static SkyDirs s;
	return s;
}
// One sky cell from an occupancy window (global cell coords). Exactly VoxelVolume::sky_cell.
struct OccWindow {
	int ox, oy, oz, nx, ny, nz;
	std::vector<uint8_t> v;
	inline uint8_t at(int x, int y, int z) const {
		x -= ox; y -= oy; z -= oz;
		if ((unsigned)x >= (unsigned)nx || (unsigned)y >= (unsigned)ny || (unsigned)z >= (unsigned)nz) return 0;
		return v[((size_t)y * nz + z) * nx + x];
	}
};
inline uint8_t sky_ray_cell(const OccWindow &W, int cx, int cy, int cz, int gy_hi) {
	const SkyDirs &D = sky_dirs();
	float c[3] = { (float)cx, (float)cy, (float)cz };
	float tot = 0.0f;
	for (int r = 0; r < 16; r++) {
		const float *d = D.d[r];
		float vis = 1.0f;
		for (int i = 1; i < 25; i++) {
			if (vis <= 0.02f) break;
			float fi = (float)i;
			int py = (int)std::floor(fi * d[1] + c[1] + 0.5f);
			int px = (int)std::floor(fi * d[0] + c[0] + 0.5f);
			int pz = (int)std::floor(fi * d[2] + c[2] + 0.5f);
			if (py >= gy_hi) break;
			uint8_t o = W.at(px, py, pz);
			if (o) vis = vis * (1.0f - ((float)o * 0.92f) / 255.0f);
		}
		tot = tot + vis;
	}
	float v = (tot / 16.0f) * 255.0f + 0.5f;
	float o = 0.0f;
	if (v >= 0.0f) o = v <= 255.0f ? v : 255.0f;
	return (uint8_t)(int)o;
}
}  // namespace

// ================================================================ mesher (VoxelVolume::mesh_region semantics)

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

static inline float sample_sky(const SkyWindow &S, float px, float py, float pz) {
	if (!S.enabled) return 1.0f;
	float fx = px / 8.0f - 0.5f, fz = pz / 8.0f - 0.5f, fy = py / 8.0f - 0.5f;
	int ix = (int)std::floor(fx), iy = (int)std::floor(fy), iz = (int)std::floor(fz);
	fz = fz - (float)iz; fy = fy - (float)iy; fx = fx - (float)ix;
	float sum = 0.0f;
	for (int k = 0; k < 8; k++) {
		int bx = k & 1, by = (k >> 1) & 1, bz = (k >> 2) & 1;
		float wx = bx ? fx : 1.0f - fx, wy = by ? fy : 1.0f - fy, wz = bz ? fz : 1.0f - fz;
		sum = sum + (float)S.at(ix + bx, iy + by, iz + bz) * wy * wx * wz;
	}
	return sum / 255.0f;
}

static void mesh_box_impl(const Padded &P, const SkyWindow &S, const Material *mats, const MeshParams &mp, int x0, int x1, int y0, int y1, int z0, int z1, SectionMesh &out);

// Mesh into a per-thread scratch with generous capacity (no regrowth while meshing), then copy out exact-size.
void mesh_box(const Padded &P, const SkyWindow &S, const Material *mats, const MeshParams &mp, int x0, int x1, int y0, int y1, int z0, int z1, SectionMesh &out) {
	static thread_local SectionMesh *scr = nullptr;  // raw pointer: see scratch()
	if (!scr) {
		scr = new SectionMesh();
		scr->s[0].reserve_quads(16384);
		scr->s[1].reserve_quads(4096);
		scr->s[2].reserve_quads(1024);
	}
	for (auto &b : scr->s) b.clear();
	mesh_box_impl(P, S, mats, mp, x0, x1, y0, y1, z0, z1, *scr);
	for (int k = 0; k < 3; k++) {
		MeshBuf &d = out.s[k], &s = scr->s[k];
		d.pos.insert(d.pos.end(), s.pos.begin(), s.pos.end());
		d.nrm.insert(d.nrm.end(), s.nrm.begin(), s.nrm.end());
		d.col.insert(d.col.end(), s.col.begin(), s.col.end());
		d.uv.insert(d.uv.end(), s.uv.begin(), s.uv.end());
		d.uv2.insert(d.uv2.end(), s.uv2.begin(), s.uv2.end());
		size_t base = d.idx.size() ? (d.pos.size() - s.pos.size()) / 3 : 0;
		if (base == 0) d.idx.insert(d.idx.end(), s.idx.begin(), s.idx.end());
		else for (int32_t i : s.idx) d.idx.push_back((int32_t)(i + base));
	}
}

static void mesh_box_impl(const Padded &P, const SkyWindow &S, const Material *mats, const MeshParams &mp, int x0, int x1, int y0, int y1, int z0, int z1, SectionMesh &out) {
	const float scale = mp.scale;
	const float offx = mp.off[0], offy = mp.off[1], offz = mp.off[2];
	auto at = [&](int x, int y, int z) -> uint16_t { return P.at(x, y, z); };
	auto solid_ao = [&](int x, int y, int z) -> int { return y < 0 || at(x, y, z) != 0; };
	for (int y = y0; y < y1; y++)
		for (int z = z0; z < z1; z++)
			for (int x = x0; x < x1; x++) {
				uint16_t id = at(x, y, z);
				if (!id) continue;
				const Material &M = mats[id];
				MeshBuf &B = out.s[M.glow ? 2 : (M.sway > 0.0f ? 1 : 0)];
				float swayv = M.sway;
				if (0.9f <= swayv) {
					int k = 0;
					for (;;) {
						int yy = y - k - 1;
						if (yy < 0) break;
						uint16_t b = at(x, yy, z);
						if (b == 0 || mats[b].sway <= 0.0f) break;
						k++;
						if (k > 5) break;
					}
					float t = (float)(k + 1) / 4.0f;
					swayv = (t <= 1.0f ? t : 1.0f) * M.sway;
				}
				for (int f = 0; f < 6; f++) {
					const FaceDef &F = FACES[f];
					int nx = x + F.n[0], ny = y + F.n[1], nz = z + F.n[2];
					if (ny < 0) continue;
					uint16_t nb = at(nx, ny, nz);
					if (nb != 0 && !(M.sway <= 0.0f && mats[nb].sway > 0.0f)) continue;
					int ua = -1, va = -1;
					if (F.n[0] == 0) ua = 0;
					if (F.n[1] == 0) { if (ua >= 0) va = 1; else ua = 1; }
					if (F.n[2] == 0) { if (ua >= 0) va = 2; else ua = 2; }
					int ao[4];
					for (int k = 0; k < 4; k++) {
						int s1[3] = { 0, 0, 0 }, s2[3] = { 0, 0, 0 };
						s1[ua] = F.c[k][ua] ? 1 : -1;
						s2[va] = F.c[k][va] ? 1 : -1;
						int a1 = solid_ao(nx + s1[0], ny + s1[1], nz + s1[2]);
						int a2 = solid_ao(nx + s2[0], ny + s2[1], nz + s2[2]);
						int ac = solid_ao(nx + s1[0] + s2[0], ny + s1[1] + s2[1], nz + s1[2] + s2[2]);
						ao[k] = (a1 && a2) ? 0 : 3 - a2 - a1 - ac;
					}
					int base = (int)B.verts();
					float u2x = ((float)x + 0.5f + offx) * scale, u2z = ((float)z + 0.5f + offz) * scale;
					float skyv = 1.0f;
					if (!M.glow) {
						float h = 8.0f * 0.5f + 0.5f;
						skyv = sample_sky(S, (float)F.n[0] * h + (float)x + 0.5f, (float)F.n[1] * h + (float)y + 0.5f, (float)F.n[2] * h + (float)z + 0.5f);
					}
					float nf[3] = { (float)F.n[0], (float)F.n[1], (float)F.n[2] };
					for (int k = 0; k < 4; k++) {
						float m = M.glow ? 1.0f : AO_LEVEL[ao[k]];
						B.pos.push_back(((float)(F.c[k][0] + x) + offx) * scale);
						B.pos.push_back(((float)(F.c[k][1] + y) + offy) * scale);
						B.pos.push_back(((float)(F.c[k][2] + z) + offz) * scale);
						B.nrm.insert(B.nrm.end(), nf, nf + 3);
						B.col.push_back(m * M.r);
						B.col.push_back(m * M.g);
						B.col.push_back(m * M.b);
						B.col.push_back(skyv);
						B.uv.push_back(swayv);
						B.uv.push_back(M.surface);
						B.uv2.push_back(u2x);
						B.uv2.push_back(u2z);
					}
					static const int QA[6] = { 0, 2, 1, 0, 3, 2 }, QB[6] = { 1, 3, 2, 1, 0, 3 };
					const int *q = (ao[1] + ao[3] < ao[2] + ao[0]) ? QA : QB;
					for (int k = 0; k < 6; k++) B.idx.push_back(base + q[k]);
				}
			}
}

// ================================================================ collision: 64-bit row masks + greedy merge

static inline int ctz64(uint64_t v) { return __builtin_ctzll(v); }

void collide_section(const Padded &P, const uint8_t *solid, const MeshParams &mp, int sx, int sy, int sz, bool ccw_outside, std::vector<float> &out) {
	const int gx0 = sx * SEC, gy0 = sy * SEC, gz0 = sz * SEC;
	// X[(y+1)*66 + (z+1)]: bits x 0..63, y,z in -1..64. Z[(x+1)*64 + y]: bits z 0..63, x in -1..64, y in 0..63.
	static thread_local uint64_t *XZ = nullptr;  // raw pointer: see scratch()
	if (!XZ) XZ = new uint64_t[66 * 66 + 66 * 64];
	uint64_t *X = XZ, *Z = XZ + 66 * 66;
	memset(XZ, 0, sizeof(uint64_t) * (66 * 66 + 66 * 64));
	for (int y = -1; y <= SEC; y++)
		for (int z = -1; z <= SEC; z++) {
			const uint16_t *row = &P.v[((size_t)(gy0 + y - P.oy) * P.nz + (gz0 + z - P.oz)) * P.nx + (gx0 - 1 - P.ox)];
			uint64_t m = 0;
			for (int x = 0; x < SEC; x++)
				if (solid[row[x + 1]]) m |= 1ull << x;
			X[(y + 1) * 66 + (z + 1)] = m;
			if (y >= 0 && y < SEC && z >= 0 && z < SEC) {
				for (int x = -1; x <= SEC; x++)
					if (solid[row[x + 1]]) Z[(x + 1) * 64 + y] |= 1ull << z;
			}
		}
	const float sc = mp.scale;
	auto vtx = [&](float x, float y, float z) {
		out.push_back((x + mp.off[0]) * sc);
		out.push_back((y + mp.off[1]) * sc);
		out.push_back((z + mp.off[2]) * sc);
	};
	// d = normal axis; plane = global plane coordinate on d; bit axis a and row axis b with global ranges.
	auto quad = [&](int d, int dir, float plane, int a, float a0, float a1, int b, float b0, float b1) {
		// Corners in the legacy (u, v) = ((d+1)%3, (d+2)%3) frame so the legacy winding is reproduced exactly.
		int u = (d + 1) % 3;
		float u0, u1, v0, v1;
		if (a == u) { u0 = a0; u1 = a1; v0 = b0; v1 = b1; }
		else { u0 = b0; u1 = b1; v0 = a0; v1 = a1; }
		(void)b;
		auto P3 = [&](float uu, float vv, float *o) {
			o[d] = plane; o[u] = uu; o[(d + 2) % 3] = vv;
		};
		float p0[3], p1[3], p2[3], p3[3];
		P3(u0, v0, p0); P3(u1, v0, p1); P3(u1, v1, p2); P3(u0, v1, p3);
		bool legacy_a = dir < 1;  // legacy: dir<1 -> (p0,p2,p1)(p0,p3,p2); else (p0,p1,p2)(p0,p2,p3)
		bool flip = ccw_outside ? legacy_a : !legacy_a;
		if (flip) {
			vtx(p0[0], p0[1], p0[2]); vtx(p2[0], p2[1], p2[2]); vtx(p1[0], p1[1], p1[2]);
			vtx(p0[0], p0[1], p0[2]); vtx(p3[0], p3[1], p3[2]); vtx(p2[0], p2[1], p2[2]);
		} else {
			vtx(p0[0], p0[1], p0[2]); vtx(p1[0], p1[1], p1[2]); vtx(p2[0], p2[1], p2[2]);
			vtx(p0[0], p0[1], p0[2]); vtx(p2[0], p2[1], p2[2]); vtx(p3[0], p3[1], p3[2]);
		}
	};
	uint64_t F[64];
	auto greedy = [&](int d, int dir, float plane, int a, int ga0, int b, int gb0) {
		for (int j = 0; j < 64; j++) {
			while (F[j]) {
				uint64_t m = F[j];
				int i = ctz64(m);
				uint64_t sh = m >> i;
				int w = (~sh == 0) ? 64 - i : ctz64(~sh);
				uint64_t run = (w >= 64 ? ~0ull : ((1ull << w) - 1)) << i;
				int h = 1;
				while (j + h < 64 && (F[j + h] & run) == run) { F[j + h] &= ~run; h++; }
				F[j] &= ~run;
				quad(d, dir, plane, a, (float)(ga0 + i), (float)(ga0 + i + w), b, (float)(gb0 + j), (float)(gb0 + j + h));
			}
		}
	};
	// y faces: rows z, bits x
	for (int y = 0; y < SEC; y++)
		for (int dir = -1; dir <= 1; dir += 2) {
			bool any = false;
			for (int z = 0; z < SEC; z++) {
				F[z] = X[(y + 1) * 66 + (z + 1)] & ~X[(y + 1 + dir) * 66 + (z + 1)];
				any |= F[z] != 0;
			}
			if (any) greedy(1, dir, (float)(dir < 1 ? gy0 + y : gy0 + y + 1), 0, gx0, 2, gz0);
		}
	// z faces: rows y, bits x
	for (int z = 0; z < SEC; z++)
		for (int dir = -1; dir <= 1; dir += 2) {
			bool any = false;
			for (int y = 0; y < SEC; y++) {
				F[y] = X[(y + 1) * 66 + (z + 1)] & ~X[(y + 1) * 66 + (z + 1 + dir)];
				any |= F[y] != 0;
			}
			if (any) greedy(2, dir, (float)(dir < 1 ? gz0 + z : gz0 + z + 1), 0, gx0, 1, gy0);
		}
	// x faces: rows y, bits z
	for (int x = 0; x < SEC; x++)
		for (int dir = -1; dir <= 1; dir += 2) {
			bool any = false;
			for (int y = 0; y < SEC; y++) {
				F[y] = Z[(x + 1) * 64 + y] & ~Z[(x + 1 + dir) * 64 + y];
				any |= F[y] != 0;
			}
			if (any) greedy(0, dir, (float)(dir < 1 ? gx0 + x : gx0 + x + 1), 2, gz0, 1, gy0);
		}
}

// ================================================================ pool

Pool::Pool(int n) {
		realm::start_workers(th, n, [this]() {
			for (;;) {
				std::function<void()> fn;
				{
					std::unique_lock<std::mutex> lk(m);
					cv.wait(lk, [&]() { return stop || !q.empty(); });
					if (stop) return;
					std::pop_heap(q.begin(), q.end(), [](const Job &a, const Job &b) { return a.prio != b.prio ? a.prio > b.prio : a.seq > b.seq; });
					fn = std::move(q.back().fn);
					q.pop_back();
				}
				fn();
			}
		});
}
Pool::~Pool() {
	{
		std::lock_guard<std::mutex> lk(m);
		stop = true;
	}
	cv.notify_all();
	for (auto &t : th) t.join();
}
void Pool::push(int64_t prio, std::function<void()> fn) {
	if (th.empty()) {      // the machine gave the pool no thread: the one that asks does the job
		fn();
		return;
	}
	{
		std::lock_guard<std::mutex> lk(m);
		q.push_back(Job{ prio, seq++, std::move(fn) });
		std::push_heap(q.begin(), q.end(), [](const Job &a, const Job &b) { return a.prio != b.prio ? a.prio > b.prio : a.seq > b.seq; });
	}
	cv.notify_one();
}
size_t Pool::pending() {
	std::lock_guard<std::mutex> lk(m);
	return q.size();
}

// ================================================================ world: storage

World::World() : mats(65536), solid_tab(65536, 0), mat_pinned(65536, 0) {}
World::~World() { pool.reset(); }

void World::set_material(int id, const Material &m) {
	if (id <= 0 || id > 65535) return;
	mats[id] = m;
	solid_tab[id] = m.sway <= 0.0f ? 1 : 0;
	if (id >= next_mat) next_mat = id + 1;
}

int World::register_material(const Material &m, bool dedupe) {
	const uint8_t solid = m.sway <= 0.0f ? 1 : 0;
	if (dedupe)
		for (int i = 1; i < next_mat; i++)
			if (mats[i] == m && solid_tab[i] == solid) {
				mat_pinned[i] = 1;
				return i;
			}
	if (next_mat > 65535) return 0;
	int id = next_mat;
	set_material(id, m);
	mat_pinned[id] = 1;
	return id;
}

Section *World::ensure(int sx, int sy, int sz) {
	std::unique_lock<std::shared_mutex> mk(map_mtx);
	auto &p = secs[skey(sx, sy, sz)];
	if (!p) {
		p = std::make_shared<Section>();
		p->sx = sx; p->sy = sy; p->sz = sz;
	}
	return p.get();
}

uint16_t World::get_voxel(int x, int y, int z) const {
	const Section *s = find(floordiv(x, SEC), floordiv(y, SEC), floordiv(z, SEC));
	if (!s) return 0;
	return s->get(x - s->sx * SEC, y - s->sy * SEC, z - s->sz * SEC);
}

void World::fill_padded(int ox, int oy, int oz, int nx, int ny, int nz, Padded &P) const {
	P.ox = ox; P.oy = oy; P.oz = oz; P.nx = nx; P.ny = ny; P.nz = nz;
	P.v.assign((size_t)nx * ny * nz, 0);
	int sx0 = floordiv(ox, SEC), sx1 = floordiv(ox + nx - 1, SEC);
	int sy0 = floordiv(oy, SEC), sy1 = floordiv(oy + ny - 1, SEC);
	int sz0 = floordiv(oz, SEC), sz1 = floordiv(oz + nz - 1, SEC);
	uint16_t row[BRICK];
	for (int sy = sy0; sy <= sy1; sy++)
		for (int sz = sz0; sz <= sz1; sz++)
			for (int sx = sx0; sx <= sx1; sx++) {
				const Section *s = find(sx, sy, sz);
				if (!s) continue;
				for (int bi = 0; bi < 8; bi++) {
					const Brick &k = s->b[bi];
					if (k.kind == Brick::UNIFORM && k.value == 0) continue;
					int bx0 = sx * SEC + (bi & 1) * BRICK, bz0 = sz * SEC + ((bi >> 1) & 1) * BRICK, by0 = sy * SEC + (bi >> 2) * BRICK;
					int xa = std::max(bx0, ox), xb = std::min(bx0 + BRICK, ox + nx);
					int ya = std::max(by0, oy), yb = std::min(by0 + BRICK, oy + ny);
					int za = std::max(bz0, oz), zb = std::min(bz0 + BRICK, oz + nz);
					if (xa >= xb || ya >= yb || za >= zb) continue;
					for (int y = ya; y < yb; y++)
						for (int z = za; z < zb; z++) {
							uint16_t *dst = &P.v[((size_t)(y - oy) * nz + (z - oz)) * nx + (xa - ox)];
							if (k.kind == Brick::UNIFORM) {
								std::fill(dst, dst + (xb - xa), k.value);
							} else {
								k.row(y - by0, z - bz0, row);
								memcpy(dst, row + (xa - bx0), (size_t)(xb - xa) * 2);
							}
						}
				}
			}
}

void World::import_dense_u8(const uint8_t *vox, int vx, int vy, int vz, const int org[3], const int *map) {
	std::unique_lock<std::shared_mutex> lk(mtx);
	bool first = bmax[0] <= bmin[0];
	for (int a = 0; a < 3; a++) {
		int sz = a == 0 ? vx : (a == 1 ? vy : vz);
		int lo = org[a], hi = org[a] + sz;
		if (first) { bmin[a] = lo; bmax[a] = hi; }
		else { bmin[a] = std::min(bmin[a], lo); bmax[a] = std::max(bmax[a], hi); }
	}
	bounded = true;
	std::vector<uint16_t> buf((size_t)SEC * SEC * SEC);
	int sx0 = floordiv(org[0], SEC), sx1 = floordiv(org[0] + vx - 1, SEC);
	int sy0 = floordiv(org[1], SEC), sy1 = floordiv(org[1] + vy - 1, SEC);
	int sz0 = floordiv(org[2], SEC), sz1 = floordiv(org[2] + vz - 1, SEC);
	for (int sy = sy0; sy <= sy1; sy++)
		for (int sz = sz0; sz <= sz1; sz++)
			for (int sx = sx0; sx <= sx1; sx++) {
				Section *s = ensure(sx, sy, sz);
				s->to_dense(buf.data());
				for (int y = 0; y < SEC; y++) {
					int ly = sy * SEC + y - org[1];
					if (ly < 0 || ly >= vy) continue;
					for (int z = 0; z < SEC; z++) {
						int lz = sz * SEC + z - org[2];
						if (lz < 0 || lz >= vz) continue;
						for (int x = 0; x < SEC; x++) {
							int lx = sx * SEC + x - org[0];
							if (lx < 0 || lx >= vx) continue;
							uint8_t id = vox[(size_t)lx + (size_t)vx * ((size_t)lz + (size_t)vz * ly)];
							buf[x + SEC * (z + SEC * y)] = (uint16_t)(map ? map[id] : id);
						}
					}
				}
				s->from_dense(buf.data());
				s->compute_occ();
				s->sky_valid = false;
				cols[ckey(sx, sz)].state = 2;
			}
}

// ================================================================ world: sky

int World::sky_gy() const { return bounded ? (bmax[1] + CELL - 1) / CELL : height_sections * SC; }

void World::sky_clamp(int &cx, int &cy, int &cz) const {
	if (bounded) {
		int lo[3] = { floordiv(bmin[0], CELL), floordiv(bmin[1], CELL), floordiv(bmin[2], CELL) };
		int hi[3] = { (bmax[0] + CELL - 1) / CELL - 1, (bmax[1] + CELL - 1) / CELL - 1, (bmax[2] + CELL - 1) / CELL - 1 };
		cx = std::min(std::max(cx, lo[0]), hi[0]);
		cy = std::min(std::max(cy, lo[1]), hi[1]);
		cz = std::min(std::max(cz, lo[2]), hi[2]);
	} else {
		cy = std::min(std::max(cy, 0), sky_gy() - 1);
	}
}

static void fill_occ_window(const World &w, int ox, int oy, int oz, int nx, int ny, int nz, OccWindow &W) {
	W.ox = ox; W.oy = oy; W.oz = oz; W.nx = nx; W.ny = ny; W.nz = nz;
	W.v.assign((size_t)nx * ny * nz, 0);
	if (ny <= 0) return;
	int sx0 = floordiv(ox, SC), sx1 = floordiv(ox + nx - 1, SC);
	int sy0 = floordiv(oy, SC), sy1 = floordiv(oy + ny - 1, SC);
	int sz0 = floordiv(oz, SC), sz1 = floordiv(oz + nz - 1, SC);
	for (int sy = sy0; sy <= sy1; sy++)
		for (int sz = sz0; sz <= sz1; sz++)
			for (int sx = sx0; sx <= sx1; sx++) {
				const Section *s = w.find(sx, sy, sz);
				if (!s || !s->occ) continue;
				for (int cy = 0; cy < SC; cy++) {
					int gy = sy * SC + cy - oy;
					if (gy < 0 || gy >= ny) continue;
					for (int cz = 0; cz < SC; cz++) {
						int gz = sz * SC + cz - oz;
						if (gz < 0 || gz >= nz) continue;
						for (int cx = 0; cx < SC; cx++) {
							int gx = sx * SC + cx - ox;
							if (gx < 0 || gx >= nx) continue;
							W.v[((size_t)gy * nz + gz) * nx + gx] = s->occ[Section::cell(cx, cy, cz)];
						}
					}
				}
			}
}

void World::bake_section_sky(Section &s) const {
	int gy = sky_gy();
	int cx0 = s.sx * SC, cy0 = s.sy * SC, cz0 = s.sz * SC;
	OccWindow W;
	int y_hi = std::min(cy0 + SC - 1 + SKY_REACH, gy - 1);
	fill_occ_window(*this, cx0 - SKY_REACH, cy0, cz0 - SKY_REACH, SC + 2 * SKY_REACH, y_hi - cy0 + 1, SC + 2 * SKY_REACH, W);
	uint8_t tmp[512];
	bool all = true;
	for (int cy = 0; cy < SC; cy++)
		for (int cz = 0; cz < SC; cz++)
			for (int cx = 0; cx < SC; cx++) {
				uint8_t v = 255;
				if (cy0 + cy < gy) v = sky_ray_cell(W, cx0 + cx, cy0 + cy, cz0 + cz, gy);
				tmp[Section::cell(cx, cy, cz)] = v;
				all &= v == 255;
			}
	if (all) { s.sky.reset(); return; }
	if (!s.sky) s.sky.reset(new uint8_t[512]);
	memcpy(s.sky.get(), tmp, 512);
}

uint8_t World::sky_cell_value(int cx, int cy, int cz) const {
	int gy = sky_gy();
	if (cy >= gy) return 255;
	OccWindow W;
	fill_occ_window(*this, cx - SKY_REACH, cy, cz - SKY_REACH, 2 * SKY_REACH + 1, std::min(SKY_REACH + 1, gy - cy), 2 * SKY_REACH + 1, W);
	return sky_ray_cell(W, cx, cy, cz, gy);
}

void World::fill_sky_window(int cx0, int cy0, int cz0, int n0, int n1, int n2, SkyWindow &W) const {
	W.ox = cx0; W.oy = cy0; W.oz = cz0; W.nx = n0; W.ny = n1; W.nz = n2;
	W.v.assign((size_t)n0 * n1 * n2, 255);
	for (int y = 0; y < n1; y++)
		for (int z = 0; z < n2; z++)
			for (int x = 0; x < n0; x++) {
				int cx = cx0 + x, cy = cy0 + y, cz = cz0 + z;
				sky_clamp(cx, cy, cz);
				const Section *s = find(floordiv(cx, SC), floordiv(cy, SC), floordiv(cz, SC));
				W.v[((size_t)y * n2 + z) * n0 + x] = s ? s->sky_at(Section::cell(cx - s->sx * SC, cy - s->sy * SC, cz - s->sz * SC)) : 255;
			}
}

void World::bake_all_sky(int threads) {
	std::vector<Section *> list;
	{
		std::shared_lock<std::shared_mutex> lk(mtx);
		for (auto &kv : secs) list.push_back(kv.second.get());
		std::atomic<size_t> next(0);
		auto work = [&]() {
			for (;;) {
				size_t i = next.fetch_add(1);
				if (i >= list.size()) break;
				bake_section_sky(*list[i]);
			}
		};
		std::vector<std::thread> th;
		realm::start_workers(th, threads - 1, work);
		work();
		for (auto &t : th) t.join();
	}
	for (Section *s : list) s->sky_valid = true;
	for (auto &kv : cols) kv.second.sky_ok = true;
}

// ================================================================ world: meshing

void World::mesh_section(int sx, int sy, int sz, SectionMesh &out) const {
	Padded P;
	SkyWindow W;
	{
		std::shared_lock<std::shared_mutex> lk(mtx);
		fill_padded(sx * SEC - 1, sy * SEC - PAD_LO_Y, sz * SEC - 1, PX, PY, PZ, P);
		fill_sky_window(sx * SC - 1, sy * SC - 1, sz * SC - 1, SC + 3, SC + 3, SC + 3, W);
	}
	for (auto &b : out.s) b.clear();
	mesh_box(P, W, mats.data(), mp, sx * SEC, sx * SEC + SEC, sy * SEC, sy * SEC + SEC, sz * SEC, sz * SEC + SEC, out);
}

void World::mesh_columns_like_volume(int x0, int x1, int z0, int z1, SectionMesh &out) const {
	int ylo = bounded ? bmin[1] : 0, yhi = bounded ? bmax[1] : height_sections * SEC;
	Padded P;
	SkyWindow W;
	{
		std::shared_lock<std::shared_mutex> lk(mtx);
		fill_padded(x0 - 1, ylo - PAD_LO_Y, z0 - 1, x1 - x0 + 2, yhi - ylo + PAD_LO_Y + 1, z1 - z0 + 2, P);
		int cx0 = floordiv(x0, CELL) - 2, cz0 = floordiv(z0, CELL) - 2, cy0 = floordiv(ylo, CELL) - 2;
		fill_sky_window(cx0, cy0, cz0, (x1 - x0) / CELL + 7, (yhi - ylo) / CELL + 7, (z1 - z0) / CELL + 7, W);
	}
	for (auto &b : out.s) b.clear();
	mesh_box(P, W, mats.data(), mp, x0, x1, ylo, yhi, z0, z1, out);
}

void World::collision_section(int sx, int sy, int sz, std::vector<float> &out) const {
	Padded P;
	{
		std::shared_lock<std::shared_mutex> lk(mtx);
		fill_padded(sx * SEC - 1, sy * SEC - PAD_LO_Y, sz * SEC - 1, PX, PY, PZ, P);
	}
	out.clear();
	collide_section(P, solid_tab.data(), mp, sx, sy, sz, legacy_winding, out);
}

// ================================================================ world: edits, sky on change, deltas

void World::set_voxel(int x, int y, int z, uint16_t v, bool record) {
	if (bounded && (x < bmin[0] || y < bmin[1] || z < bmin[2] || x >= bmax[0] || y >= bmax[1] || z >= bmax[2])) return;
	if (!bounded && (y < 0 || y >= height_sections * SEC)) return;
	int sx = floordiv(x, SEC), sy = floordiv(y, SEC), sz = floordiv(z, SEC);
	int lx = x - sx * SEC, ly = y - sy * SEC, lz = z - sz * SEC;
	if (record) deltas[skey(sx, sy, sz)][(uint32_t)(lx + SEC * (lz + SEC * ly))] = v;
	std::unique_lock<std::shared_mutex> lk(mtx);
	Section *s = find(sx, sy, sz);
	if (!s) {
		if (!bounded) return;  // streaming: applied when the section is generated
		s = ensure(sx, sy, sz);
	}
	if (s->get(lx, ly, lz) == v) return;
	s->set(lx, ly, lz, v);
	s->edit_serial++;
	int c = Section::cell(lx / CELL, ly / CELL, lz / CELL);
	uint8_t o = s->count_cell_occ(lx / CELL, ly / CELL, lz / CELL);
	if (o != s->occ_at(c)) {
		if (!s->occ) { s->occ.reset(new uint8_t[512]); memset(s->occ.get(), 0, 512); }
		s->occ[c] = o;
		lk.unlock();
		occ_changed(floordiv(x, CELL), floordiv(y, CELL), floordiv(z, CELL));
	} else
		lk.unlock();
	// meshes that read this voxel: faces/AO (+-1) and sway stacking of the 6 voxels above
	for (int ty = floordiv(y - 1, SEC); ty <= floordiv(y + 6, SEC); ty++)
		for (int tz = floordiv(z - 1, SEC); tz <= floordiv(z + 1, SEC); tz++)
			for (int tx = floordiv(x - 1, SEC); tx <= floordiv(x + 1, SEC); tx++) mark_dirty(tx, ty, tz);
}

void World::mark_dirty(int sx, int sy, int sz) {
	auto it = sst.find(skey(sx, sy, sz));
	if (it == sst.end()) {
		if (!bounded) return;
		it = sst.emplace(skey(sx, sy, sz), SecState()).first;
	}
	it->second.serial++;
	it->second.mesh = 0;
	it->second.coll = 0;
	auto cit = cols.find(ckey(sx, sz));
	if (cit != cols.end()) cit->second.mesh_all_done = false;
}

// Every (dx, dy, dz) a sky ray can sample from its origin cell, widened by one where float rounding of
// (i * d + c + 0.5) could land on either side of an integer (valid for |c| < 2^16 cells).
static const std::vector<std::array<int, 3>> &ray_footprint() {
	static std::vector<std::array<int, 3>> fp = []() {
		const SkyDirs &D = sky_dirs();
		std::set<std::array<int, 3>> set;
		for (int r = 0; r < 16; r++)
			for (int i = 1; i < 25; i++) {
				int lo[3], hi[3];
				for (int a = 0; a < 3; a++) {
					float v = (float)i * D.d[r][a] + 0.5f;
					lo[a] = (int)std::floor(v - 0.02f);
					hi[a] = (int)std::floor(v + 0.02f);
				}
				for (int y = lo[1]; y <= hi[1]; y++)
					for (int z = lo[2]; z <= hi[2]; z++)
						for (int x = lo[0]; x <= hi[0]; x++) set.insert({ x, y, z });
			}
		return std::vector<std::array<int, 3>>(set.begin(), set.end());
	}();
	return fp;
}

void World::queue_sky_from(int cx, int cy, int cz) {
	int gy = sky_gy(), ylo = bounded ? floordiv(bmin[1], CELL) : 0;
	for (auto &o : ray_footprint()) {
		int x = cx - o[0], y = cy - o[1], z = cz - o[2];
		if (y < ylo || y >= gy) continue;
		int64_t k = skey(x, y, z);
		if (sky_queued.insert(k).second) sky_queue.push_back({ x, y, z });
	}
}

void World::occ_changed(int cx, int cy, int cz) {
	queue_sky_from(cx, cy, cz);
	if (bounded) return;  // imports bake synchronously (bake_all_sky); no sky jobs in flight
	// Cells of sections that are not sky_valid yet are skipped by process_sky (their column's bake reads the current
	// occupancy). A bake that already read the old occupancy must not be integrated: re-stamp every column in reach.
	for (int sz = floordiv(cz - SKY_REACH, SC); sz <= floordiv(cz + SKY_REACH, SC); sz++)
		for (int sx = floordiv(cx - SKY_REACH, SC); sx <= floordiv(cx + SKY_REACH, SC); sx++) {
			auto it = cols.find(ckey(sx, sz));
			if (it != cols.end()) it->second.occ_serial = ++occ_ctr;
		}
}

int World::process_sky(int64_t budget_usec) {
	int64_t t0 = now_us();
	int done = 0;
	std::set<int64_t> touched;
	int gy = sky_gy();
	while (!sky_queue.empty()) {
		// a batch of queued cells and one occupancy window over their bounding box + ray reach
		size_t lim = std::min<size_t>(sky_queue.size(), 2048), n = 0;
		int lo[3] = { INT32_MAX, INT32_MAX, INT32_MAX }, hi[3] = { INT32_MIN, INT32_MIN, INT32_MIN };
		for (; n < lim; n++) {  // keep the batch compact (distant edits go to a later batch)
			int l2[3], h2[3];
			bool ok = true;
			for (int a = 0; a < 3; a++) {
				l2[a] = std::min(lo[a], sky_queue[n][a]);
				h2[a] = std::max(hi[a], sky_queue[n][a]);
				ok &= h2[a] - l2[a] < 96;
			}
			if (!ok && n > 0) break;
			for (int a = 0; a < 3; a++) { lo[a] = l2[a]; hi[a] = h2[a]; }
		}
		OccWindow W;
		std::unique_lock<std::shared_mutex> lk(mtx);
		fill_occ_window(*this, lo[0] - SKY_REACH, lo[1], lo[2] - SKY_REACH, hi[0] - lo[0] + 1 + 2 * SKY_REACH, std::min(hi[1] + SKY_REACH, gy - 1) - lo[1] + 1,
				hi[2] - lo[2] + 1 + 2 * SKY_REACH, W);
		size_t k = 0;
		for (; k < n; k++) {
			auto c = sky_queue[k];
			int cx = c[0], cy = c[1], cz = c[2];
			Section *s = find(floordiv(cx, SC), floordiv(cy, SC), floordiv(cz, SC));
			if (!s || !s->sky_valid) continue;
			int ci = Section::cell(cx - s->sx * SC, cy - s->sy * SC, cz - s->sz * SC);
			uint8_t nv = sky_ray_cell(W, cx, cy, cz, gy);
			done++;
			if (nv != s->sky_at(ci)) {
				if (!s->sky) { s->sky.reset(new uint8_t[512]); memset(s->sky.get(), 255, 512); }
				s->sky[ci] = nv;
				for (int dy = -1; dy <= 1; dy++)
					for (int dz = -1; dz <= 1; dz++)
						for (int dx = -1; dx <= 1; dx++) touched.insert(skey(floordiv(cx + dx, SC), floordiv(cy + dy, SC), floordiv(cz + dz, SC)));
			}
			if ((k & 63) == 63 && now_us() - t0 > budget_usec) { k++; break; }
		}
		lk.unlock();
		for (size_t i = 0; i < k; i++) {
			auto &c = sky_queue.front();
			sky_queued.erase(skey(c[0], c[1], c[2]));
			sky_queue.pop_front();
		}
		if (now_us() - t0 > budget_usec) break;
	}
	for (int64_t key : touched) {
		int sy = (int)(key & 0x1FFFFF), sz = (int)((key >> 21) & 0x1FFFFF), sx = (int)((key >> 42) & 0x1FFFFF);
		if (sy & 0x100000) sy -= 0x200000;
		if (sz & 0x100000) sz -= 0x200000;
		if (sx & 0x100000) sx -= 0x200000;
		mark_dirty(sx, sy, sz);
	}
	return done;
}

std::vector<uint8_t> World::save_deltas() const {
	std::vector<uint8_t> out;
	auto p32 = [&](uint32_t v) { for (int i = 0; i < 4; i++) out.push_back((uint8_t)(v >> (8 * i))); };
	auto p16 = [&](uint16_t v) { out.push_back((uint8_t)v); out.push_back((uint8_t)(v >> 8)); };
	p32(1);  // VOXD payload version
	std::vector<std::pair<std::array<int, 3>, const std::map<uint32_t, uint16_t> *>> list;
	for (auto &kv : deltas) {
		int64_t k = kv.first;
		int sy = (int)(k & 0x1FFFFF), sz = (int)((k >> 21) & 0x1FFFFF), sx = (int)((k >> 42) & 0x1FFFFF);
		if (sy & 0x100000) sy -= 0x200000;
		if (sz & 0x100000) sz -= 0x200000;
		if (sx & 0x100000) sx -= 0x200000;
		if (!kv.second.empty()) list.push_back({ { sx, sy, sz }, &kv.second });
	}
	std::sort(list.begin(), list.end(), [](auto &a, auto &b) { return a.first < b.first; });
	p32((uint32_t)list.size());
	for (auto &e : list) {
		p32((uint32_t)e.first[0]); p32((uint32_t)e.first[1]); p32((uint32_t)e.first[2]);
		p32(0);  // plan overlap list (owner id, plan_rev, archetype_version): none yet (SIM_CONTRACT 15.3)
		p32((uint32_t)e.second->size());
		for (auto &d : *e.second) { p32(d.first); p16(d.second); }
	}
	return out;
}

bool World::load_deltas(const uint8_t *p, size_t n) {
	size_t o = 0;
	auto g32 = [&](uint32_t &v) { if (o + 4 > n) return false; v = p[o] | (p[o + 1] << 8) | (p[o + 2] << 16) | ((uint32_t)p[o + 3] << 24); o += 4; return true; };
	auto g16 = [&](uint16_t &v) { if (o + 2 > n) return false; v = (uint16_t)(p[o] | (p[o + 1] << 8)); o += 2; return true; };
	// Parse and validate everything first, then apply: a malformed payload changes nothing.
	struct E { int sx, sy, sz; uint32_t idx; uint16_t m; };
	std::vector<E> list;
	uint32_t ver, ns;
	if (!g32(ver) || ver != 1 || !g32(ns)) return false;
	for (uint32_t i = 0; i < ns; i++) {
		uint32_t a, b, c, np, nr;
		if (!g32(a) || !g32(b) || !g32(c) || !g32(np)) return false;
		if ((uint64_t)np * 12 > n - o) return false;
		o += (size_t)np * 12;  // plan overlap triples (reserved)
		if (!g32(nr) || (uint64_t)nr * 6 > n - o) return false;
		for (uint32_t j = 0; j < nr; j++) {
			uint32_t idx; uint16_t m;
			if (!g32(idx) || !g16(m)) return false;
			if (idx >= (uint32_t)(SEC * SEC * SEC)) return false;
			list.push_back({ (int)a, (int)b, (int)c, idx, m });
		}
	}
	if (o != n) return false;  // trailing bytes: not a VOXD v1 payload
	for (const E &e : list) {
		int lx = e.idx % SEC, lz = (e.idx / SEC) % SEC, ly = e.idx / (SEC * SEC);
		set_voxel(e.sx * SEC + lx, e.sy * SEC + ly, e.sz * SEC + lz, e.m, true);
	}
	return true;
}

void World::apply_deltas(Section &s, std::vector<std::array<int, 3>> *changed) const {
	auto it = deltas.find(skey(s.sx, s.sy, s.sz));
	if (it == deltas.end() || it->second.empty()) return;
	bool cells[512] = {};
	for (auto &d : it->second) {
		int lx = d.first % SEC, lz = (d.first / SEC) % SEC, ly = d.first / (SEC * SEC);
		s.set(lx, ly, lz, d.second);
		cells[Section::cell(lx / CELL, ly / CELL, lz / CELL)] = true;
	}
	for (int c = 0; c < 512; c++) {
		if (!cells[c]) continue;
		uint8_t o = s.count_cell_occ(c % SC, c / (SC * SC), (c / SC) % SC);
		if (o != s.occ_at(c)) {
			if (!s.occ) { s.occ.reset(new uint8_t[512]); memset(s.occ.get(), 0, 512); }
			s.occ[c] = o;
			if (changed) changed->push_back({ s.sx * SC + c % SC, s.sy * SC + c / (SC * SC), s.sz * SC + (c / SC) % SC });
		}
	}
}

// ================================================================ world: streaming

void World::start_streaming(int threads) {
	bounded = false;
	pool.reset(new Pool(std::max(1, threads)));
}

void World::set_actor(int id, int vx, int vy, int vz) { actors[id] = { vx, vy, vz }; }
void World::set_actor_velocity(int id, float vx, float vy, float vz) { actor_vel[id] = { vx, vy, vz }; }
void World::remove_actor(int id) { actors.erase(id); actor_vel.erase(id); }

// Collision rings for this update. Lookahead off: want = the (2r+1)^2 box round each actor (round 1). On: the box is
// swept along the actor's velocity for collision_lookahead_s seconds (samples every half column), priority = the
// Chebyshev distance from the actor's column (nearest first); keep = want + a one-column margin round the actor.
void World::build_collision_rings() {
	coll_want.clear();
	coll_keep.clear();
	const int R = collision_radius;
	for (auto &a : actors) {
		int ax = floordiv(a.second[0], SEC), az = floordiv(a.second[2], SEC);
		float vx = 0, vz = 0;
		auto v = actor_vel.find(a.first);
		if (v != actor_vel.end() && collision_lookahead_s > 0.0f) { vx = v->second[0]; vz = v->second[2]; }
		float len = std::sqrt(vx * vx + vz * vz) * collision_lookahead_s;  // voxels
		int steps = (int)std::ceil(len / (SEC * 0.5f));
		steps = std::min(steps, 64);
		for (int k = 0; k <= steps; k++) {
			float t = steps ? (float)k / steps : 0.0f;
			int cx = floordiv((int)std::floor(a.second[0] + vx * collision_lookahead_s * t), SEC);
			int cz = floordiv((int)std::floor(a.second[2] + vz * collision_lookahead_s * t), SEC);
			for (int dz = -R; dz <= R; dz++)
				for (int dx = -R; dx <= R; dx++) {
					int64_t key = ckey(cx + dx, cz + dz);
					int d = std::max(std::abs(cx + dx - ax), std::abs(cz + dz - az));
					auto it = coll_want.find(key);
					if (it == coll_want.end()) coll_want.emplace(key, d);
					else it->second = std::min(it->second, d);
					coll_keep.insert(key);
				}
		}
		for (int dz = -R - 1; dz <= R + 1; dz++)
			for (int dx = -R - 1; dx <= R + 1; dx++) coll_keep.insert(ckey(ax + dx, az + dz));
	}
}

bool World::want_collision(int sx, int sz) const { return coll_want.count(ckey(sx, sz)) != 0; }
// Lookahead off: keep == want (round-1 behaviour exactly).
bool World::keep_collision(int sx, int sz) const {
	return collision_lookahead_s > 0.0f ? coll_keep.count(ckey(sx, sz)) != 0 : want_collision(sx, sz);
}

// Evicted sections are freed when no job that started before their eviction can still be reading them: they wait in
// grave_new; when grave_old is empty the epoch flips (new readers register in the other generation) and grave_new
// becomes grave_old, which is freed once the old generation's reader count is 0. Freeing runs on the pool.
void World::reclaim() {
	if (!grave_old.empty() && rc(rgen.load() ^ 1).load() == 0) {
		auto bag = std::make_shared<std::vector<std::shared_ptr<Section>>>(std::move(grave_old));
		grave_old.clear();
		if (pool) pool->push(-1, [bag]() mutable { bag.reset(); });
	}
	if (grave_old.empty() && !grave_new.empty()) {
		grave_old.swap(grave_new);
		rgen.store(rgen.load() ^ 1);
	}
}

void World::evict_column(int sx, int sz) {
	{
		int64_t lw = now_us();
		std::unique_lock<std::shared_mutex> mk(map_mtx);
		prof_us[5] += now_us() - lw;
		for (int sy = 0; sy < height_sections; sy++) {
			auto it = secs.find(skey(sx, sy, sz));
			if (it == secs.end()) continue;
			grave_new.push_back(std::move(it->second));
			secs.erase(it);
		}
	}
	for (int sy = 0; sy < height_sections; sy++) {
		auto it = sst.find(skey(sx, sy, sz));
		if (it == sst.end()) continue;
		if (it->second.mesh == 2 || it->second.has_coll) out_q.push_back(Output{ Output::EVICT, sx, sy, sz, nullptr, nullptr });
		sst.erase(it);
	}
	cols.erase(ckey(sx, sz));
}

bool World::drain(Output &o) {
	if (out_q.empty()) return false;
	o = std::move(out_q.front());
	out_q.pop_front();
	return true;
}
size_t World::outputs_pending() { return out_q.size(); }
bool World::idle() const { return inflight.load() == 0 && out_q.empty(); }

void World::update() {
	const int64_t pu0 = now_us();
	prof_us[4] = prof_us[5] = 0;
	// ---- 1. integrate finished jobs
	std::vector<GenRes> g;
	std::vector<SkyRes> k;
	std::vector<MeshRes> m;
	{
		std::lock_guard<std::mutex> lk(res_m);
		g.swap(gen_res);
		k.swap(sky_res);
		m.swap(mesh_res);
	}
	if (!g.empty()) {
		std::vector<std::array<int, 3>> changed;
		{
			for (auto &r : g) {
				auto it = cols.find(ckey(r.sx, r.sz));
				if (it == cols.end() || it->second.state != 1) continue;  // evicted meanwhile
				for (auto &s : r.secs) apply_deltas(*s, &changed);  // edits made since the job was queued are in the log too
			}
			int64_t lw = now_us();
			std::unique_lock<std::shared_mutex> mk(map_mtx);
			prof_us[4] += now_us() - lw;
			for (auto &r : g) {
				auto it = cols.find(ckey(r.sx, r.sz));
				if (it == cols.end() || it->second.state != 1) continue;
				for (auto &s : r.secs) {
					auto &slot = secs[skey(s->sx, s->sy, s->sz)];
					if (slot) grave_new.push_back(std::move(slot));  // a job may still read the old one
					slot = s;
				}
				it->second.state = 2;
			}
		}
		// Edits made while this column was absent: neighbours that kept their sky (sky_ok) never saw them.
		for (auto &c : changed) occ_changed(c[0], c[1], c[2]);
	}
	for (auto &r : k) {
		auto it = cols.find(ckey(r.sx, r.sz));
		if (it == cols.end() || it->second.sky_job != r.job) continue;  // evicted, or an older incarnation's bake
		it->second.sky_q = false;
		// An occupancy change within reach after the bake was queued may have been read before it landed (and
		// process_sky skipped these cells because they were not sky_valid yet): discard and re-bake.
		if (!r.ok || r.occ_serial != it->second.occ_serial) continue;
		it->second.sky_ok = true;
		for (int sy = 0; sy < height_sections; sy++) {
			Section *s = find(r.sx, sy, r.sz);
			if (s) s->sky_valid.store(true, std::memory_order_release);
		}
	}
	for (auto &r : m) {
		auto it = sst.find(skey(r.sx, r.sy, r.sz));
		if (it == sst.end()) continue;
		SecState &st = it->second;
		if (r.serial != st.serial) continue;  // stale: an edit re-requested this section
		if (!r.ok) { if (st.mesh == 1) st.mesh = 0; if (st.coll == 1) st.coll = 0; continue; }
		if (r.mesh) {
			st.mesh = 2;
			out_q.push_back(Output{ Output::MESH, r.sx, r.sy, r.sz, r.mesh, nullptr });
		}
		if (r.coll) {
			st.coll = 2;
			st.has_coll = true;
			out_q.push_back(Output{ Output::COLLISION, r.sx, r.sy, r.sz, nullptr, r.faces });
		}
	}
	const int64_t pu1 = now_us();
	prof_us[0] = pu1 - pu0; prof_us[1] = prof_us[2] = 0; prof_us[3] = prof_us[0];
	if (!pool) return;

	// ---- 2. evict far columns
	// focus columns: the focus first, then the extra points (a set; distances are to the nearest point)
	std::vector<std::pair<int, int>> F;
	F.push_back({ floordiv(focus[0], SEC), floordiv(focus[2], SEC) });
	for (auto &p : extra_focus) {
		std::pair<int, int> c{ floordiv(p[0], SEC), floordiv(p[2], SEC) };
		if (std::find(F.begin(), F.end(), c) == F.end()) F.push_back(c);
	}
	auto cheb_to = [&](int sx, int sz) {
		int d = INT32_MAX;
		for (auto &f : F) d = std::min(d, std::max(std::abs(sx - f.first), std::abs(sz - f.second)));
		return d;
	};
	auto d2_to = [&](int sx, int sz) {
		int64_t d = INT64_MAX;
		for (auto &f : F) d = std::min(d, (int64_t)(sx - f.first) * (sx - f.first) + (int64_t)(sz - f.second) * (sz - f.second));
		return d;
	};
	const int Rm = mesh_radius, Rs = Rm + 1, Rg = Rm + 1 + SKY_REACH_SEC;
	// Lookahead on: the actors' collision rings are built first, and what they need is exempt from eviction (fix
	// pass 2, verification findings 8 and 9). Before, a wanted column farther than Rg + evict_margin from every focus
	// point (an actor that is not a focus point) was evicted on the next update and pass 3a generated it again,
	// forever; a swept ring past Rm + evict_margin (> ~40 m/s) lost its section states (EVICT) and 3a rebuilt the
	// collision every frame. Protected: the keep set (want + one column round each actor) keeps its section states,
	// and it plus its 3x3 neighbours (a collision job reads them) keep their generated content. Lookahead off: the
	// round-1 eviction exactly.
	build_collision_rings();
	const bool protect = collision_lookahead_s > 0.0f && !coll_keep.empty();
	std::unordered_set<int64_t> coll_gen;  // coll_keep dilated by one column
	if (protect)
		for (int64_t k : coll_keep) {
			int x = ckey_x(k), z = ckey_z(k);
			for (int dz = -1; dz <= 1; dz++)
				for (int dx = -1; dx <= 1; dx++) coll_gen.insert(ckey(x + dx, z + dz));
		}
	std::vector<std::pair<int, int>> far_cols;
	for (auto &kv : cols) {
		int sx = ckey_x(kv.first), sz = ckey_z(kv.first);
		int d = cheb_to(sx, sz);
		if (d > Rm + evict_margin && protect && coll_gen.count(kv.first)) {
			if (!coll_keep.count(kv.first) && kv.second.has_sst) {  // a generated neighbour only: no section states
				kv.second.has_sst = false;
				kv.second.mesh_all_done = false;
				kv.second.any_coll = false;
				for (int sy = 0; sy < height_sections; sy++) {
					auto it = sst.find(skey(sx, sy, sz));
					if (it == sst.end()) continue;
					if (it->second.mesh == 2 || it->second.has_coll) out_q.push_back(Output{ Output::EVICT, sx, sy, sz, nullptr, nullptr });
					sst.erase(it);
				}
			}
			continue;
		}
		if (d > Rg + evict_margin) far_cols.push_back({ sx, sz });
		else if (d > Rm + evict_margin && kv.second.has_sst) {
			kv.second.has_sst = false;
			kv.second.mesh_all_done = false;
			kv.second.any_coll = false;
			for (int sy = 0; sy < height_sections; sy++) {
				auto it = sst.find(skey(sx, sy, sz));
				if (it == sst.end()) continue;
				if (it->second.mesh == 2 || it->second.has_coll) out_q.push_back(Output{ Output::EVICT, sx, sy, sz, nullptr, nullptr });
				sst.erase(it);
			}
		}
	}
	for (auto &c : far_cols) evict_column(c.first, c.second);
	reclaim();
	const int64_t pu2 = now_us();
	prof_us[1] = pu2 - pu1;
	struct ProfEnd { World *w; int64_t a, b; ~ProfEnd() { int64_t e = now_us(); w->prof_us[2] = e - b; w->prof_us[3] = e - a; } } prof_end{ this, pu0, pu2 };

	// ---- 3. schedule (the collision rings were built before the evict pass)
	auto ready = [&](int sx, int sz) { auto it = cols.find(ckey(sx, sz)); return it != cols.end() && it->second.state == 2; };
	auto sky_ok = [&](int sx, int sz) { auto it = cols.find(ckey(sx, sz)); return it != cols.end() && it->second.sky_ok; };
	// 3a. collision first (lookahead on): the swept actor rings, nearest to the actor first, ahead of everything
	// else in the pool and outside the in-flight cap (the set is small). A collision job needs only the 3x3
	// neighbour columns generated, not sky.
	if (collision_lookahead_s > 0.0f && !coll_want.empty()) {
		std::vector<std::pair<int, int64_t>> order;
		order.reserve(coll_want.size());
		for (auto &kv : coll_want) order.push_back({ kv.second, kv.first });
		std::sort(order.begin(), order.end());
		const int64_t BASE = -(int64_t(1) << 40);
		for (auto &e : order) {
			int sx = ckey_x(e.second), sz = ckey_z(e.second);
			int64_t prio = BASE + (int64_t)e.first * 16;
			bool nb = true;
			for (int dz = -1; dz <= 1; dz++)
				for (int dx = -1; dx <= 1; dx++) {
					ColState &c = cols[ckey(sx + dx, sz + dz)];
					// not generated, or queued behind the focus rings: (re)push at collision priority
					if (c.state == 0 || (c.state == 1 && c.gen_prio > prio + 1)) push_gen(sx + dx, sz + dz, prio + 1);
					nb &= c.state == 2;
				}
			if (!nb) continue;
			ColState &ccs = cols[ckey(sx, sz)];
			ccs.has_sst = true;
			ccs.any_coll = true;
			for (int sy = 0; sy < height_sections; sy++) {
				SecState &st = sst[skey(sx, sy, sz)];
				if (st.coll != 0) continue;
				Section *sec = find(sx, sy, sz);
				if (sec && sec->all_air()) { st.coll = 2; continue; }
				st.coll = 1;
				push_sec(sx, sy, sz, prio + 2 + sy, false, true);
			}
		}
	}
	// 3b. the focus rings, nearest first
	if (ring_r != Rg) {
		ring.clear();
		for (int dz = -Rg; dz <= Rg; dz++)
			for (int dx = -Rg; dx <= Rg; dx++) ring.push_back({ dx, dz, dx * dx + dz * dz });
		std::stable_sort(ring.begin(), ring.end(), [](auto &a, auto &b) { return a[2] < b[2]; });
		ring_r = Rg;
	}
	visited_cols.clear();
	if (F.size() > 1 && visited_cols.bucket_count() < ring.size() * F.size()) visited_cols.reserve(ring.size() * F.size());
	for (size_t oi = 0, fi = 0; oi < ring.size();) {
		if (inflight.load() >= max_inflight) break;
		const auto &o = ring[oi];
		int sx = F[fi].first + o[0], sz = F[fi].second + o[1];
		if (++fi == F.size()) { fi = 0; oi++; }
		int cheb = std::max(std::abs(o[0]), std::abs(o[1]));
		int64_t prio = o[2];
		if (F.size() > 1) {
			if (!visited_cols.insert(ckey(sx, sz)).second) continue;
			cheb = cheb_to(sx, sz);
			prio = d2_to(sx, sz);
		}
		ColState &cs = cols[ckey(sx, sz)];
		if (cs.state == 0) {  // generate the column
			push_gen(sx, sz, prio * 4 + 2);
			continue;
		}
		if (cs.state != 2 || cheb > Rs) continue;
		if (!cs.sky_ok && !cs.sky_q) {  // bake sky once everything within reach exists
			bool ok = true;
			for (int dz = -SKY_REACH_SEC; dz <= SKY_REACH_SEC && ok; dz++)
				for (int dx = -SKY_REACH_SEC; dx <= SKY_REACH_SEC && ok; dx++) ok = ready(sx + dx, sz + dz);
			if (ok) {
				cs.sky_q = true;
				cs.sky_job = ++occ_ctr;
				inflight++;
				int H = height_sections;
				uint32_t job = cs.sky_job, oser = cs.occ_serial;
				pool->push(prio * 4 + 1, [this, H, sx, sz, job, oser]() {
					int64_t t0 = now_us();
					SkyRes r{ sx, sz, true, job, oser };
					{
						ReadGuard lk(*this);
						for (int dz = -SKY_REACH_SEC; dz <= SKY_REACH_SEC && r.ok; dz++)
							for (int dx = -SKY_REACH_SEC; dx <= SKY_REACH_SEC && r.ok; dx++) r.ok = find(sx + dx, 0, sz + dz) != nullptr;
						if (r.ok)
							for (int sy = 0; sy < H; sy++) {
								Section *s = find(sx, sy, sz);
								if (s) bake_section_sky(*s);
							}
					}
					t_sky_us += now_us() - t0;
					c_sky++;
					{
						std::lock_guard<std::mutex> lk(res_m);
						sky_res.push_back(r);
					}
					inflight--;
				});
			}
			continue;
		}
		if (cheb > Rm || !cs.sky_ok) continue;
		bool wc = want_collision(sx, sz), kc = keep_collision(sx, sz);
		if (cs.mesh_all_done && !wc && !cs.any_coll) continue;
		bool nb_ok = true;
		for (int dz = -1; dz <= 1 && nb_ok; dz++)
			for (int dx = -1; dx <= 1 && nb_ok; dx++) nb_ok = sky_ok(sx + dx, sz + dz);
		if (!nb_ok) continue;
		cs.has_sst = true;
		bool all_m2 = true, any_c = false;
		for (int sy = 0; sy < height_sections; sy++) {
			int64_t key = skey(sx, sy, sz);
			SecState &st = sst[key];
			bool do_mesh = st.mesh == 0;
			bool do_coll = wc && st.coll == 0;
			if (!kc && st.has_coll) {
				out_q.push_back(Output{ Output::COLLISION_OFF, sx, sy, sz, nullptr, nullptr });
				st.has_coll = false;
			}
			if (!kc) st.coll = 0;
			if (!do_mesh && !do_coll) {
				all_m2 &= (st.mesh == 2);
				any_c |= (st.has_coll || st.coll != 0);
				continue;
			}
			Section *s = find(sx, sy, sz);
			if (s && s->all_air()) {  // nothing to mesh or collide; neighbours never draw into it
				if (do_mesh) {
					if (st.mesh == 0 && st.serial > 0) out_q.push_back(Output{ Output::MESH, sx, sy, sz, std::make_shared<SectionMesh>(), nullptr });
					st.mesh = 2;
				}
				if (do_coll) st.coll = 2;
				all_m2 &= (st.mesh == 2);
				any_c |= (st.has_coll || st.coll != 0);
				continue;
			}
			if (do_mesh) st.mesh = 1;
			if (do_coll) st.coll = 1;
			all_m2 &= (st.mesh == 2);
			any_c |= (st.has_coll || st.coll != 0);
			push_sec(sx, sy, sz, prio * 4 + (do_mesh ? 0 : 3), do_mesh, do_coll);
		}
		cs.mesh_all_done = all_m2;
		cs.any_coll = any_c;
	}
}

void World::push_gen(int sx, int sz, int64_t prio) {
	ColState &cs = cols[ckey(sx, sz)];
	if (cs.state != 1) {  // a new generation (state 1 = a boost: same claim, the first copy to start does the work)
		cs.state = 1;
		cs.occ_serial = ++occ_ctr;
		cs.gen_claim = std::make_shared<std::atomic<bool>>(false);
	}
	cs.gen_prio = prio;
	inflight++;
	std::shared_ptr<TerrainFn> T = terrain;
	std::shared_ptr<std::atomic<bool>> claim = cs.gen_claim;
	int H = height_sections;
	pool->push(prio, [this, T, H, sx, sz, claim]() {
		if (claim->exchange(true)) {
			inflight--;
			return;
		}
		int64_t t0 = now_us();
		GenRes r{ sx, sz, {} };
		std::vector<uint16_t> buf((size_t)SEC * SEC * SEC);
		for (int sy = 0; sy < H; sy++) {
			auto s = std::make_shared<Section>();
			s->sx = sx; s->sy = sy; s->sz = sz;
			if (T) T->generate(sx, sy, sz, buf.data());
			else std::fill(buf.begin(), buf.end(), 0);
			s->from_dense(buf.data());
			s->compute_occ();
			r.secs.push_back(s);
		}
		t_gen_us += now_us() - t0;
		c_gen++;
		{
			std::lock_guard<std::mutex> lk(res_m);
			gen_res.push_back(std::move(r));
		}
		inflight--;
	});
}

void World::push_sec(int sx, int sy, int sz, int64_t prio, bool do_mesh, bool do_coll) {
	inflight++;
	uint32_t serial = sst[skey(sx, sy, sz)].serial;
	pool->push(prio, [this, sx, sy, sz, serial, do_mesh, do_coll]() {
		int64_t t0 = now_us();
		MeshRes r{ sx, sy, sz, serial, true, do_coll, nullptr, nullptr };
		Padded P;
		SkyWindow W;
		{
			ReadGuard lk(*this);
			for (int dz = -1; dz <= 1 && r.ok; dz++)
				for (int dx = -1; dx <= 1 && r.ok; dx++) r.ok = find(sx + dx, sy, sz + dz) != nullptr;
			if (r.ok) {
				fill_padded(sx * SEC - 1, sy * SEC - PAD_LO_Y, sz * SEC - 1, PX, PY, PZ, P);
				if (do_mesh) fill_sky_window(sx * SC - 1, sy * SC - 1, sz * SC - 1, SC + 3, SC + 3, SC + 3, W);
			}
		}
		if (r.ok && do_mesh) {
			r.mesh = std::make_shared<SectionMesh>();
			mesh_box(P, W, mats.data(), mp, sx * SEC, sx * SEC + SEC, sy * SEC, sy * SEC + SEC, sz * SEC, sz * SEC + SEC, *r.mesh);
		}
		int64_t t1 = now_us();
		if (r.ok && do_coll) {
			r.faces = std::make_shared<std::vector<float>>();
			collide_section(P, solid_tab.data(), mp, sx, sy, sz, legacy_winding, *r.faces);
			t_coll_us += now_us() - t1;
			c_coll++;
		}
		if (do_mesh) {
			t_mesh_us += t1 - t0;
			c_mesh++;
			std::lock_guard<std::mutex> lk(mesh_ms_m);
			mesh_ms.push_back((float)(t1 - t0) / 1000.0f);
		}
		{
			std::lock_guard<std::mutex> lk(res_m);
			mesh_res.push_back(std::move(r));
		}
		inflight--;
	});
}

void World::gen_column_now(int sx, int sz) {
	std::vector<uint16_t> buf((size_t)SEC * SEC * SEC);
	std::vector<std::shared_ptr<Section>> list;
	for (int sy = 0; sy < height_sections; sy++) {
		auto s = std::make_shared<Section>();
		s->sx = sx; s->sy = sy; s->sz = sz;
		if (terrain) terrain->generate(sx, sy, sz, buf.data());
		else std::fill(buf.begin(), buf.end(), 0);
		s->from_dense(buf.data());
		s->compute_occ();
		list.push_back(s);
	}
	std::vector<std::array<int, 3>> changed;
	{
		std::unique_lock<std::shared_mutex> lk(mtx);
		std::unique_lock<std::shared_mutex> mk(map_mtx);
		for (auto &s : list) {
			apply_deltas(*s, &changed);
			secs[skey(s->sx, s->sy, s->sz)] = s;
		}
	}
	ColState &cs = cols[ckey(sx, sz)];
	cs.state = 2;
	cs.occ_serial = ++occ_ctr;
	for (auto &c : changed) occ_changed(c[0], c[1], c[2]);
}

bool World::bake_column_sky_now(int sx, int sz) {
	{
		std::shared_lock<std::shared_mutex> lk(mtx);
		for (int dz = -SKY_REACH_SEC; dz <= SKY_REACH_SEC; dz++)
			for (int dx = -SKY_REACH_SEC; dx <= SKY_REACH_SEC; dx++)
				if (!find(sx + dx, 0, sz + dz)) return false;
		for (int sy = 0; sy < height_sections; sy++) {
			Section *s = find(sx, sy, sz);
			if (s) bake_section_sky(*s);
		}
	}
	for (int sy = 0; sy < height_sections; sy++) {
		Section *s = find(sx, sy, sz);
		if (s) s->sky_valid = true;
	}
	cols[ckey(sx, sz)].sky_ok = true;
	return true;
}

Stats World::stats() const {
	Stats s;
	std::shared_lock<std::shared_mutex> lk(mtx);
	s.sections = (int64_t)secs.size();
	s.columns = (int64_t)cols.size();
	for (auto &kv : secs) {
		const Section &x = *kv.second;
		for (const Brick &b : x.b) {
			s.bricks[b.kind]++;
			s.voxel_bytes += (int64_t)b.heap_bytes();
		}
		s.sky_arrays += x.sky ? 1 : 0;
		s.occ_arrays += x.occ ? 1 : 0;
		s.section_bytes += (int64_t)x.heap_bytes();
	}
	for (auto &kv : deltas) s.delta_entries += (int64_t)kv.second.size();
	return s;
}

}  // namespace vw
