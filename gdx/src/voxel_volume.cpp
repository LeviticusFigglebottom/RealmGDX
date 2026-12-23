#include "voxel_volume.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>
#include <cstring>
#include <thread>
#include "thread_start.h"
#include <atomic>
#include <memory>
#include <functional>
#ifdef _WIN32
#include <windows.h>
#else
#define __cdecl
#endif

// The reference links Microsoft's UCRT; its atan2f can differ from other libms in the last bit.
// Call the very same implementation (ucrtbase.dll) for bit-exact cone edges; fall back to std::atan2.
static float crt_atan2f(float y, float x) {
#ifdef _WIN32
	typedef float(__cdecl * fn_t)(float, float);
	static fn_t fn = []() -> fn_t {
		HMODULE m = LoadLibraryA("ucrtbase.dll");
		return m ? (fn_t)GetProcAddress(m, "atan2f") : nullptr;
	}();
	if (fn) return fn(y, x);
#endif
	return std::atan2(y, x);
}

// Same idea for the one-argument functions the reference calls (sinf, cosf, asinf).
typedef float(__cdecl * crt_f1_t)(float);
static crt_f1_t crt_f1(const char *name) {
#ifdef _WIN32
	HMODULE m = LoadLibraryA("ucrtbase.dll");
	return m ? (crt_f1_t)GetProcAddress(m, name) : nullptr;
#else
	return nullptr;
#endif
}
static float crt_sinf(float x) { static crt_f1_t f = crt_f1("sinf"); return f ? f(x) : std::sin(x); }
static float crt_cosf(float x) { static crt_f1_t f = crt_f1("cosf"); return f ? f(x) : std::cos(x); }
static float crt_asinf(float x) { static crt_f1_t f = crt_f1("asinf"); return f ? f(x) : std::asin(x); }

using namespace godot;

void VoxelVolume::create(const Vector3i &p_size) {
	size = Vector3i(MAX(p_size.x, 0), MAX(p_size.y, 0), MAX(p_size.z, 0));
	vox.assign((size_t)size.x * size.y * size.z, 0);
}

void VoxelVolume::set_voxel(int x, int y, int z, int id) {
	if (inside(x, y, z)) vox[idx(x, y, z)] = (uint8_t)id;
}

int VoxelVolume::get_voxel(int x, int y, int z) const {
	return inside(x, y, z) ? vox[idx(x, y, z)] : 0;
}

void VoxelVolume::fill_box(const Vector3i &from, const Vector3i &to, int id) {
	int x0 = MAX(MIN(from.x, to.x), 0), x1 = MIN(MAX(from.x, to.x), size.x - 1);
	int y0 = MAX(MIN(from.y, to.y), 0), y1 = MIN(MAX(from.y, to.y), size.y - 1);
	int z0 = MAX(MIN(from.z, to.z), 0), z1 = MIN(MAX(from.z, to.z), size.z - 1);
	for (int y = y0; y <= y1; y++)
		for (int z = z0; z <= z1; z++)
			for (int x = x0; x <= x1; x++) vox[idx(x, y, z)] = (uint8_t)id;
}

void VoxelVolume::fill_column(int x, int z, int y_from, int y_to, int id) {
	if (x < 0 || z < 0 || x >= size.x || z >= size.z) return;
	int y0 = MAX(MIN(y_from, y_to), 0), y1 = MIN(MAX(y_from, y_to), size.y - 1);
	for (int y = y0; y <= y1; y++) vox[idx(x, y, z)] = (uint8_t)id;
}

int VoxelVolume::get_column_top(int x, int z) const {
	if (x < 0 || z < 0 || x >= size.x || z >= size.z) return -1;
	for (int y = size.y - 1; y >= 0; y--)
		if (vox[idx(x, y, z)] != 0) return y;
	return -1;
}

void VoxelVolume::set_palette_entry(int id, const Color &color, float sway, bool glow) {
	if (id < 0 || id > 255) return;
	palette[id].color = color; palette[id].sway = sway; palette[id].glow = glow;
}

void VoxelVolume::set_palette_surface(int id, int surface) {
	if (id < 0 || id > 255) return;
	palette[id].surface = (float)surface;
}

PackedByteArray VoxelVolume::get_data() const {
	PackedByteArray out;
	out.resize((int64_t)vox.size());
	if (!vox.empty()) memcpy(out.ptrw(), vox.data(), vox.size());
	return out;
}

void VoxelVolume::set_data(const PackedByteArray &data) {
	size_t n = MIN((size_t)data.size(), vox.size());
	if (n) memcpy(vox.data(), data.ptr(), n);
}

// ---- noise: bit-exact with the reference fork (docs/SPEC.md) ----
float VoxelVolume::hash3(int x, int y, int z) {
	uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u;
	h = (h ^ (h >> 13)) * 1274126177u;
	h = h ^ (h >> 16);
	return (float)h / 4294967296.0f;
}

float VoxelVolume::value_noise(float x, float z, int seed) {
	float fx = std::floor(x), fz = std::floor(z);
	int ix = (int)fx, iz = (int)fz;
	float tx = x - fx, tz = z - fz;
	float u = tx * tx * (3.0f - 2.0f * tx);
	float v = tz * tz * (3.0f - 2.0f * tz);
	float a = hash3(ix, seed, iz), b = hash3(ix + 1, seed, iz);
	float c = hash3(ix, seed, iz + 1), d = hash3(ix + 1, seed, iz + 1);
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}

float VoxelVolume::fbm(float x, float z, int seed, int octaves) {
	float amp = 0.5f, fr = 1.0f, tot = 0.0f;
	for (int o = 0; o < octaves; o++) {
		tot += amp * value_noise(x * fr, z * fr, seed + 17 * o);
		amp *= 0.5f;
		fr *= 2.0f;
	}
	return tot;
}

// ---- shape fills (ported from the reference fork's decompiled code; docs/SPEC.md) ----
static inline int pick_id(const PackedInt32Array &ids, float t) {
	int n = (int)ids.size();
	int i = (int)((float)n * t);       // truncation toward zero, as the reference
	if (i < 0) i = 0;
	else if (i > n - 1) i = n - 1;
	int id = ids[i];
	return id < 0 ? 0 : (id > 255 ? 255 : id);
}

void VoxelVolume::fill_blob(const Vector3 &c, const Vector3 &r, const PackedInt32Array &ids, float roughness, int seed, bool only_air) {
	ERR_FAIL_COND(ids.is_empty() || r.x <= 0.0f || r.y <= 0.0f || r.z <= 0.0f);
	int x0 = MAX((int)std::floor(c.x - r.x), 0), y0 = MAX((int)std::floor(c.y - r.y), 0), z0 = MAX((int)std::floor(c.z - r.z), 0);
	int x1 = MIN((int)std::ceil(c.x + r.x), size.x - 1), y1 = MIN((int)std::ceil(c.y + r.y), size.y - 1), z1 = MIN((int)std::ceil(c.z + r.z), size.z - 1);
	for (int y = y0; y <= y1; y++) {
		float dy = (((float)y + 0.5f) - c.y) / r.y;
		float yb = (float)y / 5.0f;
		for (int z = z0; z <= z1; z++) {
			float dz = (((float)z + 0.5f) - c.z) / r.z;
			for (int x = x0; x <= x1; x++) {
				float dx = (((float)x + 0.5f) - c.x) / r.x;
				float n = value_noise((float)x / 4.0f + yb, (float)z / 4.0f, seed);
				if (dx * dx + dy * dy + dz * dz < 1.0f - n * roughness) {
					float h = hash3(x, y, z);
					float n2 = value_noise((float)x / 6.0f + (float)y * 0.13f, (float)z / 6.0f, seed + 3);
					int64_t i = idx(x, y, z);
					if (only_air && vox[i] != 0) continue;
					vox[i] = (uint8_t)pick_id(ids, n2 * 0.5f + 0.12f + h * 0.22f + dy * 0.3f);
				}
			}
		}
	}
}

static inline float hfin(uint32_t u) {  // xorshift-multiply finish + /2^32 (double), as the reference
	u = (u ^ (u >> 13)) * 1274126177u;
	u = u ^ (u >> 16);
	return (float)((double)u / 4294967296.0);
}

void VoxelVolume::fill_taper(const Vector3 &a, const Vector3 &b, float ra, float rb, const PackedInt32Array &ids, int seed, bool only_air) {
	ERR_FAIL_COND(ids.is_empty());
	float m = MAX(ra, rb) + 1.0f;
	int x0 = MAX((int)std::floor(MIN(a.x, b.x) - m), 0), y0 = MAX((int)std::floor(MIN(a.y, b.y) - m), 0), z0 = MAX((int)std::floor(MIN(a.z, b.z) - m), 0);
	int x1 = MIN((int)std::ceil(MAX(a.x, b.x) + m), size.x - 1), y1 = MIN((int)std::ceil(MAX(a.y, b.y) + m), size.y - 1), z1 = MIN((int)std::ceil(MAX(a.z, b.z) + m), size.z - 1);
	float dy = b.y - a.y, dx = b.x - a.x, dz = b.z - a.z;
	float len2 = dy * dy + dx * dx + dz * dz;
	if (len2 <= 1e-4f) len2 = 1e-4f;
	float len = std::sqrt(len2);
	for (int y = y0; y <= y1; y++) {
		for (int z = z0; z <= z1; z++) {
			for (int x = x0; x <= x1; x++) {
				float t = (dy * (((float)y + 0.5f) - a.y) + (((float)x + 0.5f) - a.x) * dx + dz * (((float)z + 0.5f) - a.z)) / len2;
				t = t >= 0.0f ? (t <= 1.0f ? t : 1.0f) : 0.0f;
				float qx = (dx * t + a.x) - ((float)x + 0.5f);
				float qy = (dy * t + a.y) - ((float)y + 0.5f);
				float r = (rb - ra) * t + ra;
				float qz = (dz * t + a.z) - ((float)z + 0.5f);
				if (qx * qx + qy * qy + qz * qz <= r * r) {
					int band = (int)((t * len) / -4.0f);
					uint32_t u1 = (uint32_t)(seed + x) * 374761393u + (uint32_t)band * (uint32_t)(-668265263) + (uint32_t)z * 2147483647u;
					uint32_t u2 = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u;
					int64_t i = idx(x, y, z);
					if (only_air && vox[i] != 0) continue;
					vox[i] = (uint8_t)pick_id(ids, hfin(u2) * 0.35f + hfin(u1) * 0.65f);
				}
			}
		}
	}
}

void VoxelVolume::fill_cone(const Vector3 &base, float height, float rb, float rt, const PackedInt32Array &ids, float roughness, int seed, bool only_air) {
	ERR_FAIL_COND(ids.is_empty() || height <= 0.0f);
	float m = MAX(rb, rt) + 1.0f;
	int y0 = MAX((int)std::floor(base.y), 0);
	int yc = (int)std::ceil(height + base.y);
	int y1 = (size.y - 1 < yc - 1) ? size.y - 1 : yc - 1;
	int x0 = MAX((int)std::floor(base.x - m), 0), x1 = MIN((int)std::ceil(m + base.x), size.x - 1);
	int z0 = MAX((int)std::floor(base.z - m), 0), z1 = MIN((int)std::ceil(m + base.z), size.z - 1);
	for (int y = y0; y <= y1; y++) {
		float fy = (((float)y + 0.5f) - base.y) / height;
		float rad = (rt - rb) * fy + rb;
		float ny = (float)y * 0.21f, nx = (float)y * 0.11f;
		for (int z = z0; z <= z1; z++) {
			for (int x = x0; x <= x1; x++) {
				float dz = ((float)z + 0.5f) - base.z;
				float dx = ((float)x + 0.5f) - base.x;
				float dist = std::sqrt(dz * dz + dx * dx);
				float ang = (float)((double)crt_atan2f(dz, dx) + 3.141592653589793);
				float n = value_noise(ang * 2.2f + nx, ny, seed);
				if (dist <= (1.0f - n * roughness) * rad) {
					float rr = rad <= 1.0f ? 1.0f : rad;
					uint32_t u = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u;
					int64_t i = idx(x, y, z);
					if (only_air && vox[i] != 0) continue;
					vox[i] = (uint8_t)pick_id(ids, (dist / rr) * 0.4f + 0.1f + fy * 0.25f + hfin(u) * 0.25f);
				}
			}
		}
	}
}

// ---- sky openness (ported from the reference's bake_sky / sampler; docs/SPEC.md) ----
static const float AO_LEVEL[4] = { 0.5f, 0.68f, 0.84f, 1.0f };

struct SkyDirs {
	Vector3 d[16];
	SkyDirs() {  // 16-ray Fibonacci hemisphere, exactly as the reference's static initialiser
		for (int i = 0; i < 16; i++) {
			float s = std::sqrt(1.0f - ((float)i + 0.5f) / 16.0f);
			float phi = s < -1.0f ? (-3.14159265f / 2.0f) : (s > 1.0f ? (3.14159265f / 2.0f) : crt_asinf(s));
			float th = (float)i * 2.39996314f;
			float st = crt_sinf(th);
			float z = crt_cosf(phi) * st;
			float y = crt_sinf(phi);
			float x = crt_cosf(th) * crt_cosf(phi);
			d[i] = Vector3(x, y, z);
		}
	}
};
static const SkyDirs &sky_dirs() { static SkyDirs s; return s; }

float VoxelVolume::sample_sky(const Vector3 &p) const {
	if (sky.empty()) return 1.0f;
	float fx = p.x / 8.0f - 0.5f, fz = p.z / 8.0f - 0.5f, fy = p.y / 8.0f - 0.5f;
	int ix = (int)std::floor(fx), iy = (int)std::floor(fy), iz = (int)std::floor(fz);
	fz = fz - (float)iz; fy = fy - (float)iy; fx = fx - (float)ix;
	float sum = 0.0f;
	for (int k = 0; k < 8; k++) {
		int bx = k & 1, by = (k >> 1) & 1, bz = (k >> 2) & 1;
		int cx = CLAMP(ix + bx, 0, sky_size.x - 1), cy = CLAMP(iy + by, 0, sky_size.y - 1), cz = CLAMP(iz + bz, 0, sky_size.z - 1);
		float wx = bx ? fx : 1.0f - fx, wy = by ? fy : 1.0f - fy, wz = bz ? fz : 1.0f - fz;
		sum = sum + (float)sky[(size_t)(cy * sky_size.z + cz) * sky_size.x + cx] * wy * wx * wz;
	}
	return sum / 255.0f;
}

void VoxelVolume::sky_cell(int cx, int cy, int cz) {
	const SkyDirs &D = sky_dirs();
	Vector3 c((float)cx, (float)cy, (float)cz);
	float tot = 0.0f;
	for (int r = 0; r < 16; r++) {
		const Vector3 &d = D.d[r];
		float vis = 1.0f;
		for (int i = 1; i < 25; i++) {
			if (vis <= 0.02f) break;
			float fi = (float)i;
			int py = (int)std::floor(fi * d.y + c.y + 0.5f);
			int px = (int)std::floor(fi * d.x + c.x + 0.5f);
			int pz = (int)std::floor(fi * d.z + c.z + 0.5f);
			if (py >= sky_size.y) break;
			if (px >= 0 && pz >= 0 && py >= 0 && px < sky_size.x && pz < sky_size.z)
				vis = vis * (1.0f - ((float)occ[(size_t)(py * sky_size.z + pz) * sky_size.x + px] * 0.92f) / 255.0f);
		}
		tot = tot + vis;
	}
	float v = (tot / 16.0f) * 255.0f + 0.5f;
	float o = 0.0f;
	if (v >= 0.0f) o = v <= 255.0f ? v : 255.0f;
	sky[(size_t)(cy * sky_size.z + cz) * sky_size.x + cx] = (uint8_t)(int)o;
}

void VoxelVolume::bake_sky(const Vector3i &from_v, const Vector3i &to_v) {
	ERR_FAIL_COND(vox.empty());
	Vector3i g((size.x + 7) / 8, (size.y + 7) / 8, (size.z + 7) / 8);
	if (g != sky_size) {
		sky_size = g;
		occ.assign((size_t)g.x * g.y * g.z, 0);
		sky.assign(occ.size(), 255);
	}
	Vector3i f = from_v, t = to_v;
	if (t.x <= f.x || t.y <= f.y || t.z <= f.z) { f = Vector3i(); t = size; }
	int fx = MAX(f.x / 8, 0), fy = MAX(f.y / 8, 0), fz = MAX(f.z / 8, 0);
	int tx = MIN((t.x + 7) / 8, g.x), ty = MIN((t.y + 7) / 8, g.y), tz = MIN((t.z + 7) / 8, g.z);
	for (int cy = fy; cy < ty; cy++)
		for (int cz = fz; cz < tz; cz++)
			for (int cx = fx; cx < tx; cx++) {
				int n = 0;
				for (int y = cy * 8; y < MIN(cy * 8 + 8, size.y); y++)
					for (int z = cz * 8; z < MIN(cz * 8 + 8, size.z); z++)
						for (int x = cx * 8; x < MIN(cx * 8 + 8, size.x); x++) n += vox[idx(x, y, z)] != 0;
				occ[(size_t)(cy * g.z + cz) * g.x + cx] = (uint8_t)((n * 255) / 512);
			}
	int x0 = MAX(fx - 24, 0), y0 = MAX(fy - 24, 0), z0 = MAX(fz - 24, 0);
	int x1 = MIN(tx + 24, g.x), y1 = ty, z1 = MIN(tz + 24, g.z);
	for (int cy = y0; cy < y1; cy++)
		for (int cz = z0; cz < z1; cz++)
			for (int cx = x0; cx < x1; cx++) sky_cell(cx, cy, cz);
}

// ---- mesher (ported from the reference's decompiled build_mesh; docs/SPEC.md) ----
struct FaceDef { int n[3]; int c[4][3]; };
static const FaceDef FACES[6] = {
	{ { 1, 0, 0 }, { { 1, 0, 0 }, { 1, 1, 0 }, { 1, 1, 1 }, { 1, 0, 1 } } },
	{ { -1, 0, 0 }, { { 0, 0, 1 }, { 0, 1, 1 }, { 0, 1, 0 }, { 0, 0, 0 } } },
	{ { 0, 1, 0 }, { { 0, 1, 0 }, { 0, 1, 1 }, { 1, 1, 1 }, { 1, 1, 0 } } },
	{ { 0, -1, 0 }, { { 0, 0, 0 }, { 1, 0, 0 }, { 1, 0, 1 }, { 0, 0, 1 } } },
	{ { 0, 0, 1 }, { { 1, 0, 1 }, { 1, 1, 1 }, { 0, 1, 1 }, { 0, 0, 1 } } },
	{ { 0, 0, -1 }, { { 0, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 }, { 1, 0, 0 } } },
};

template <class P, class T>
static P to_packed(const std::vector<T> &src) {
	P out;
	out.resize((int64_t)src.size());
	if (!src.empty()) memcpy((void *)out.ptrw(), src.data(), src.size() * sizeof(T));
	return out;
}

static const char *NAMES[3] = { "solid", "sway", "glow" };

static Array surface_arrays(const SurfBuf &sb) {
	Array a;
	a.resize(Mesh::ARRAY_MAX);
	a[Mesh::ARRAY_VERTEX] = to_packed<PackedVector3Array>(sb.v);
	a[Mesh::ARRAY_NORMAL] = to_packed<PackedVector3Array>(sb.n);
	a[Mesh::ARRAY_COLOR] = to_packed<PackedColorArray>(sb.col);
	a[Mesh::ARRAY_TEX_UV] = to_packed<PackedVector2Array>(sb.uv);
	a[Mesh::ARRAY_TEX_UV2] = to_packed<PackedVector2Array>(sb.uv2);
	a[Mesh::ARRAY_INDEX] = to_packed<PackedInt32Array>(sb.idx);
	return a;
}

// 8 bits a colour channel, 16 bits each of a normal's two octahedral values, as RenderingServer stores them and
// RegionSites.decode_raw reads them.
static inline float byte_of(float c) {
	return (float)((double)(uint8_t)CLAMP((double)c * 255.0, 0.0, 255.0) / 255.0);
}

static Vector3 normal_read_back(const Vector3 &n) {
	const Vector2 e = n.octahedron_encode();
	const uint16_t ex = (uint16_t)CLAMP((double)e.x * 65535.0, 0.0, 65535.0), ey = (uint16_t)CLAMP((double)e.y * 65535.0, 0.0, 65535.0);
	const double ox = (double)ex / 65535.0 * 2.0 - 1.0, oy = (double)ey / 65535.0 * 2.0 - 1.0;
	Vector3 r((float)ox, (float)oy, (float)(1.0 - Math::abs(ox) - Math::abs(oy)));
	if (r.z < 0.0f) r = Vector3((float)((1.0 - Math::abs(oy)) * SIGN(ox)), (float)((1.0 - Math::abs(ox)) * SIGN(oy)), r.z);
	return r.normalized();
}

Array VoxelVolume::as_read_back(const Array &arrays) {
	Array out = arrays.duplicate();
	if (out.size() < Mesh::ARRAY_MAX) return out;
	if (out[Mesh::ARRAY_NORMAL].get_type() == Variant::PACKED_VECTOR3_ARRAY) {
		PackedVector3Array n = out[Mesh::ARRAY_NORMAL];
		Vector3 *w = n.ptrw();
		Vector3 last, was;                         // a face's corners share one normal
		for (int64_t i = 0, e = n.size(); i < e; i++) {
			if (i == 0 || w[i] != was) { was = w[i]; last = normal_read_back(was); }
			w[i] = last;
		}
		out[Mesh::ARRAY_NORMAL] = n;
	}
	if (out[Mesh::ARRAY_COLOR].get_type() == Variant::PACKED_COLOR_ARRAY) {
		PackedColorArray c = out[Mesh::ARRAY_COLOR];
		Color *w = c.ptrw();
		for (int64_t i = 0, e = c.size(); i < e; i++) w[i] = Color(byte_of(w[i].r), byte_of(w[i].g), byte_of(w[i].b), byte_of(w[i].a));
		out[Mesh::ARRAY_COLOR] = c;
	}
	out[Mesh::ARRAY_TANGENT] = Variant();          // the renderer's own; no merge takes them
	return out;
}

static void commit_surfaces(Ref<ArrayMesh> &mesh, SurfBuf *sb) {
	for (int s = 0; s < 3; s++) {
		if (sb[s].v.empty()) continue;
		mesh->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, surface_arrays(sb[s]));
		mesh->surface_set_name(mesh->get_surface_count() - 1, NAMES[s]);
	}
}

void VoxelVolume::mesh_region(int x0, int x1, int z0, int z1, float scale, const Vector3 &off, SurfBuf *sb) const {
	mesh_region_y(x0, x1, z0, z1, 0, size.y, scale, off, sb);
}

// Layers [y0, y1) only. Output is in y-major order, so meshing [0, H) equals concatenating per-layer outputs
// (with indices offset by the vertices before them); MatterRemesher's incremental remesh relies on this.
void VoxelVolume::mesh_region_y(int x0, int x1, int z0, int z1, int y0, int y1, float scale, const Vector3 &off, SurfBuf *sb) const {
	for (int y = MAX(y0, 0); y < MIN(y1, size.y); y++)
		for (int z = z0; z < z1; z++)
			for (int x = x0; x < x1; x++) {
				uint8_t id = vox[idx(x, y, z)];
				if (!id) continue;
				const PaletteEntry &P = palette[id];
				SurfBuf &B = sb[P.glow ? 2 : (P.sway > 0.0f ? 1 : 0)];
				float swayv = P.sway;
				if (0.9f <= swayv) {
					int k = 0;
					for (;;) {
						int yy = y - k - 1;
						if (yy < 0) break;
						uint8_t b = vox[idx(x, yy, z)];
						if (b == 0 || palette[b].sway <= 0.0f) break;
						k++;
						if (k > 5) break;
					}
					float t = (float)(k + 1) / 4.0f;
					swayv = (t <= 1.0f ? t : 1.0f) * P.sway;
				}
				for (int f = 0; f < 6; f++) {
					const FaceDef &F = FACES[f];
					int nx = x + F.n[0], ny = y + F.n[1], nz = z + F.n[2];
					if (ny < 0) continue;
					if (inside(nx, ny, nz)) {
						uint8_t nb = vox[idx(nx, ny, nz)];
						if (nb != 0 && !(P.sway <= 0.0f && palette[nb].sway > 0.0f)) continue;
					}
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
					int base = (int)B.v.size();
					float u2x = ((float)x + 0.5f + off.x) * scale, u2z = ((float)z + 0.5f + off.z) * scale;
					float skyv = 1.0f;
					if (!P.glow) {
						float h = 8.0f * 0.5f + 0.5f;
						skyv = sample_sky(Vector3((float)F.n[0] * h + (float)x + 0.5f, (float)F.n[1] * h + (float)y + 0.5f, (float)F.n[2] * h + (float)z + 0.5f));
					}
					for (int k = 0; k < 4; k++) {
						float m = P.glow ? 1.0f : AO_LEVEL[ao[k]];
						B.v.push_back(Vector3(((float)(F.c[k][0] + x) + off.x) * scale, ((float)(F.c[k][1] + y) + off.y) * scale, ((float)(F.c[k][2] + z) + off.z) * scale));
						B.n.push_back(Vector3((float)F.n[0], (float)F.n[1], (float)F.n[2]));
						B.col.push_back(Color(m * P.color.r, m * P.color.g, m * P.color.b, skyv));
						B.uv.push_back(Vector2(swayv, P.surface));
						B.uv2.push_back(Vector2(u2x, u2z));
					}
					static const int QA[6] = { 0, 2, 1, 0, 3, 2 }, QB[6] = { 1, 3, 2, 1, 0, 3 };
					const int *q = (ao[1] + ao[3] < ao[2] + ao[0]) ? QA : QB;
					for (int k = 0; k < 6; k++) B.idx.push_back(base + q[k]);
				}
			}
}

Ref<ArrayMesh> VoxelVolume::build_mesh(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const {
	Ref<ArrayMesh> mesh;
	if (vox.empty()) return mesh;
	SurfBuf sb[3];
	mesh_region(MAX(from.x, 0), MIN(to.x, size.x), MAX(from.y, 0), MIN(to.y, size.z), scale, offset, sb);
	mesh.instantiate();
	commit_surfaces(mesh, sb);
	return mesh;
}

// ---- merged mesher (P1 perf, round eight) ----
// The same faces as mesh_region_y, but runs of faces that look the same are one quad: same palette entry on the
// "solid" surface (no sway, no glow), the same ambient occlusion at all four corners and the same baked sky. Such a
// face's colour is constant over it, the shader reads no per-voxel attribute for solid faces (UV2 only drives sway),
// and the corners land on the same lattice points, so the picture is the same with far fewer vertices. Faces up and
// down merge over x and z, faces east/west along z, north/south along x, always within one layer (y-major order is
// kept). Every other face is emitted exactly as mesh_region_y emits it.
struct MergeKey { uint8_t id; uint8_t ao; float sky; bool used; };

// Round nine: corner-only borders. A merged face needs a vertex on its border only where another face has a corner
// (a long edge passing a corner is what cracks); the other lattice points on its border are dropped. While the bands
// mesh, the corners of every face of the tile are marked in one bit grid over the tile's lattice; then each band's
// fans keep only marked points, and every point on the tile's own sides (the faces past them are another tile's).
// A fan left with its four corners becomes the plain two-triangle quad.
struct CornerGrid {
	int x0 = 0, x1 = 0, z0 = 0, z1 = 0, W1 = 0, D1 = 0, H1 = 0;
	std::unique_ptr<std::atomic<uint32_t>[]> bits;
	void init(int p_x0, int p_x1, int p_z0, int p_z1, int p_h) {
		x0 = p_x0; x1 = p_x1; z0 = p_z0; z1 = p_z1;
		W1 = x1 - x0 + 1; D1 = z1 - z0 + 1; H1 = p_h + 1;
		size_t n = ((size_t)W1 * D1 * H1 + 31) / 32;
		bits.reset(new std::atomic<uint32_t>[n]());
	}
	inline size_t at(int X, int Y, int Z) const { return ((size_t)Y * D1 + (size_t)(Z - z0)) * W1 + (size_t)(X - x0); }
	inline void mark(int X, int Y, int Z) {
		if (X < x0 || X > x1 || Z < z0 || Z > z1 || Y < 0 || Y >= H1) return;
		size_t i = at(X, Y, Z);
		bits[i >> 5].fetch_or(1u << (i & 31), std::memory_order_relaxed);
	}
	inline bool keep(int X, int Y, int Z) const {
		if (X <= x0 || X >= x1 || Z <= z0 || Z >= z1 || Y < 0 || Y >= H1) return true;
		size_t i = at(X, Y, Z);
		return (bits[i >> 5].load(std::memory_order_relaxed) >> (i & 31)) & 1u;
	}
};
struct FanRec { int vbase; int ibase; int ring; int L[4][3]; };
struct godot::MergeOut {
	CornerGrid *cg = nullptr;
	std::vector<FanRec> fans;
};
static std::atomic<bool> s_merged_all_borders(false);
void VoxelVolume::set_merged_all_borders(bool p_all) { s_merged_all_borders.store(p_all); }
bool VoxelVolume::get_merged_all_borders() { return s_merged_all_borders.load(); }

// The ring's lattice points of a fan, in emission order: side c runs from L[c] up to (not including) L[c + 1].
template <typename Fn>
static inline void fan_ring(const int (*L)[3], Fn fn) {
	int r = 0;
	for (int c = 0; c < 4; c++) {
		const int *a = L[c], *b = L[(c + 1) & 3];
		int sx = (b[0] > a[0]) - (b[0] < a[0]), sy = (b[1] > a[1]) - (b[1] < a[1]), sz = (b[2] > a[2]) - (b[2] < a[2]);
		int n = MAX(MAX(ABS(b[0] - a[0]), ABS(b[1] - a[1])), ABS(b[2] - a[2]));
		for (int t = 0; t < n; t++, r++) fn(r, t, a[0] + sx * t, a[1] + sy * t, a[2] + sz * t);
	}
}

// Drops the unmarked border points of one band's fans (solid surface only) and re-indexes it.
static void compact_fans(SurfBuf &S, const MergeOut &mo) {
	if (mo.fans.empty()) return;
	static const int QB[6] = { 1, 3, 2, 1, 0, 3 };
	const CornerGrid &cg = *mo.cg;
	const size_t nv = S.v.size();
	std::vector<uint8_t> keep(nv, 1);
	std::vector<int> kept(mo.fans.size());
	for (size_t fi = 0; fi < mo.fans.size(); fi++) {
		const FanRec &R = mo.fans[fi];
		int k = 0;
		fan_ring(R.L, [&](int r, int t, int px, int py, int pz) {
			bool kp = t == 0 || cg.keep(px, py, pz);
			keep[(size_t)R.vbase + 1 + r] = kp;
			k += kp;
		});
		if (k == 4) keep[(size_t)R.vbase] = 0;      // the plain quad has no centre
		kept[fi] = k;
	}
	std::vector<int32_t> remap(nv, -1);
	size_t o = 0;
	for (size_t i = 0; i < nv; i++) {
		if (!keep[i]) continue;
		remap[i] = (int32_t)o;
		if (o != i) { S.v[o] = S.v[i]; S.n[o] = S.n[i]; S.col[o] = S.col[i]; S.uv[o] = S.uv[i]; S.uv2[o] = S.uv2[i]; }
		o++;
	}
	S.v.resize(o); S.n.resize(o); S.col.resize(o); S.uv.resize(o); S.uv2.resize(o);
	std::vector<int32_t> idx;
	idx.reserve(S.idx.size());
	size_t cur = 0;
	std::vector<int32_t> kr;
	for (size_t fi = 0; fi < mo.fans.size(); fi++) {
		const FanRec &R = mo.fans[fi];
		for (; cur < (size_t)R.ibase; cur++) idx.push_back(remap[S.idx[cur]]);
		kr.clear();
		for (int r = 0; r < R.ring; r++)
			if (keep[(size_t)R.vbase + 1 + r]) kr.push_back(remap[(size_t)R.vbase + 1 + r]);
		const int k = kept[fi];
		if (k == 4) {
			for (int i = 0; i < 6; i++) idx.push_back(kr[QB[i]]);
		} else {
			const int32_t c = remap[R.vbase];
			for (int r = 0; r < k; r++) { idx.push_back(c); idx.push_back(kr[(r + 1) % k]); idx.push_back(kr[r]); }
		}
		cur = (size_t)R.ibase + (size_t)R.ring * 3;
	}
	for (; cur < S.idx.size(); cur++) idx.push_back(remap[S.idx[cur]]);
	S.idx.swap(idx);
}

// A thread's merge masks. A raw pointer: a thread_local with a destructor in a MinGW DLL is torn down after the DLL is gone and
// closes the game with a fault at exit (sm_core.cpp, vw_core.cpp). build_mesh_merged gives them back when a mesh is done,
// on every thread that meshed it.
static thread_local std::vector<MergeKey> *s_masks = nullptr;
static void free_masks() {
	delete[] s_masks;
	s_masks = nullptr;
}

void VoxelVolume::mesh_region_merged(int x0, int x1, int z0, int z1, int y0, int y1, float scale, const Vector3 &off, SurfBuf *sb, MergeOut *mo) const {
	const int W = x1 - x0, D = z1 - z0;
	if (W <= 0 || D <= 0) return;
	// The masks are kept per thread and reused: the merge pass clears every entry it sets, so they are empty again
	// at the end of each layer (a fresh 19 MB fill per call was most of the time on a 512 x 512 tile).
	if (s_masks == nullptr) s_masks = new std::vector<MergeKey>[6];
	std::vector<MergeKey> *mask = s_masks;
	if (mask[0].size() != (size_t)W * D)
		for (int f = 0; f < 6; f++) mask[f].assign((size_t)W * D, MergeKey{ 0, 0, 0.0f, false });
	std::vector<int> used[6];          // this layer's mask entries in z-then-x order (the merge visits only these)
	static const int QB[6] = { 1, 3, 2, 1, 0, 3 };
	for (int y = MAX(y0, 0); y < MIN(y1, size.y); y++) {
		// (the masks are empty here: the merge pass below clears every entry it uses)
		for (int z = z0; z < z1; z++)
			for (int x = x0; x < x1; x++) {
				uint8_t id = vox[idx(x, y, z)];
				if (!id) continue;
				const PaletteEntry &P = palette[id];
				int target = P.glow ? 2 : (P.sway > 0.0f ? 1 : 0);
				if (target != 0) {
					mesh_region_y(x, x + 1, z, z + 1, y, y + 1, scale, off, sb);   // as before, voxel by voxel
					if (mo)
						for (int c = 0; c < 8; c++) mo->cg->mark(x + (c & 1), y + ((c >> 1) & 1), z + (c >> 2));
					continue;
				}
				SurfBuf &B = sb[0];
				for (int f = 0; f < 6; f++) {
					const FaceDef &F = FACES[f];
					int nx = x + F.n[0], ny = y + F.n[1], nz = z + F.n[2];
					if (ny < 0) continue;
					if (inside(nx, ny, nz)) {
						uint8_t nb = vox[idx(nx, ny, nz)];
						if (nb != 0 && !(P.sway <= 0.0f && palette[nb].sway > 0.0f)) continue;
					}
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
					float h = 8.0f * 0.5f + 0.5f;
					float skyv = sample_sky(Vector3((float)F.n[0] * h + (float)x + 0.5f, (float)F.n[1] * h + (float)y + 0.5f, (float)F.n[2] * h + (float)z + 0.5f));
					if (ao[0] == ao[1] && ao[1] == ao[2] && ao[2] == ao[3]) {
						mask[f][(size_t)(z - z0) * W + (x - x0)] = MergeKey{ id, (uint8_t)ao[0], skyv, true };
						used[f].push_back((z - z0) * W + (x - x0));
						continue;
					}
					// not uniform: the single face, exactly as mesh_region_y makes it
					if (mo)
						for (int k = 0; k < 4; k++) mo->cg->mark(F.c[k][0] + x, F.c[k][1] + y, F.c[k][2] + z);
					int base = (int)B.v.size();
					float u2x = ((float)x + 0.5f + off.x) * scale, u2z = ((float)z + 0.5f + off.z) * scale;
					for (int k = 0; k < 4; k++) {
						float m = AO_LEVEL[ao[k]];
						B.v.push_back(Vector3(((float)(F.c[k][0] + x) + off.x) * scale, ((float)(F.c[k][1] + y) + off.y) * scale, ((float)(F.c[k][2] + z) + off.z) * scale));
						B.n.push_back(Vector3((float)F.n[0], (float)F.n[1], (float)F.n[2]));
						B.col.push_back(Color(m * P.color.r, m * P.color.g, m * P.color.b, skyv));
						B.uv.push_back(Vector2(P.sway, P.surface));
						B.uv2.push_back(Vector2(u2x, u2z));
					}
					static const int QA[6] = { 0, 2, 1, 0, 3, 2 };
					const int *q = (ao[1] + ao[3] < ao[2] + ao[0]) ? QA : QB;
					for (int k = 0; k < 6; k++) B.idx.push_back(base + q[k]);
				}
			}
		// the uniform faces, greedily merged within this layer
		for (int f = 0; f < 6; f++) {
			const FaceDef &F = FACES[f];
			const bool along_x = F.n[0] == 0;            // may grow along x (up/down, north/south faces)
			const bool along_z = F.n[2] == 0;            // may grow along z (up/down, east/west faces)
			std::vector<MergeKey> &M = mask[f];
			for (int pos : used[f]) {
					const int z = pos / W, x = pos % W;
					MergeKey k = M[(size_t)pos];
					if (!k.used) continue;
					auto same = [&](int xx, int zz) {
						const MergeKey &o = M[(size_t)zz * W + xx];
						return o.used && o.id == k.id && o.ao == k.ao && o.sky == k.sky;
					};
					int w = 1;
					if (along_x)
						while (x + w < W && same(x + w, z)) w++;
					int d = 1;
					if (along_z) {
						for (; z + d < D; d++) {
							bool row = true;
							for (int i = 0; i < w && row; i++) row = same(x + i, z + d);
							if (!row) break;
						}
					}
					for (int j = 0; j < d; j++)
						for (int i = 0; i < w; i++) M[(size_t)(z + j) * W + (x + i)].used = false;
					const PaletteEntry &P = palette[k.id];
					SurfBuf &B = sb[0];
					int cx = x + x0, cz = z + z0;
					int base = (int)B.v.size();
					float m = AO_LEVEL[k.ao];
					if (w > 1 || d > 1) {
						// No T-junctions: every lattice point on the merged face's border is a vertex, so each border
						// segment is one voxel long, exactly the edges the neighbouring faces have (a long edge
						// passing a neighbour's corner leaves pixel cracks). The face is a fan round its centre.
						int L[4][3];
						for (int c = 0; c < 4; c++) {
							L[c][0] = cx + (F.c[c][0] ? (along_x ? w : 1) : 0);
							L[c][1] = F.c[c][1] + y;
							L[c][2] = cz + (F.c[c][2] ? (along_z ? d : 1) : 0);
						}
						const Vector3 nrm((float)F.n[0], (float)F.n[1], (float)F.n[2]);
						const Color col(m * P.color.r, m * P.color.g, m * P.color.b, k.sky);
						const Vector2 uv(P.sway, P.surface);
						const Vector2 uv2c(((float)cx + 0.5f + off.x) * scale, ((float)cz + 0.5f + off.z) * scale);
						if (mo) {
							FanRec R;
							R.vbase = base;
							R.ibase = (int)B.idx.size();
							for (int c = 0; c < 4; c++) {
								mo->cg->mark(L[c][0], L[c][1], L[c][2]);
								for (int e = 0; e < 3; e++) R.L[c][e] = L[c][e];
							}
							R.ring = 0;                     // set once the ring is emitted below
							mo->fans.push_back(R);
						}
						float mx = 0.0f, my = 0.0f, mz = 0.0f;
						for (int c = 0; c < 4; c++) { mx += (float)L[c][0]; my += (float)L[c][1]; mz += (float)L[c][2]; }
						B.v.push_back(Vector3((mx * 0.25f + off.x) * scale, (my * 0.25f + off.y) * scale, (mz * 0.25f + off.z) * scale));
						B.n.push_back(nrm); B.col.push_back(col); B.uv.push_back(uv); B.uv2.push_back(uv2c);
						int ring = 0;
						for (int c = 0; c < 4; c++) {
							const int *a = L[c], *b = L[(c + 1) & 3];
							int sx = (b[0] > a[0]) - (b[0] < a[0]), sy = (b[1] > a[1]) - (b[1] < a[1]), sz = (b[2] > a[2]) - (b[2] < a[2]);
							int n = MAX(MAX(ABS(b[0] - a[0]), ABS(b[1] - a[1])), ABS(b[2] - a[2]));
							for (int t = 0; t < n; t++) {
								int px = a[0] + sx * t, py = a[1] + sy * t, pz = a[2] + sz * t;
								B.v.push_back(Vector3(((float)px + off.x) * scale, ((float)py + off.y) * scale, ((float)pz + off.z) * scale));
								B.n.push_back(nrm); B.col.push_back(col); B.uv.push_back(uv);
								B.uv2.push_back(Vector2(((float)MIN(MAX(px, cx), cx + w - 1) + 0.5f + off.x) * scale,
										((float)MIN(MAX(pz, cz), cz + d - 1) + 0.5f + off.z) * scale));
								ring++;
							}
						}
						// the quads' winding (QB: corners 0..3 run against the front face): centre, next, this
						if (mo) mo->fans.back().ring = ring;
						for (int r = 0; r < ring; r++) {
							B.idx.push_back(base);
							B.idx.push_back(base + 1 + (r + 1) % ring);
							B.idx.push_back(base + 1 + r);
						}
						continue;
					}
					for (int c = 0; c < 4; c++) {
						int ex = F.c[c][0] ? (along_x ? w : 1) : 0;
						int ez = F.c[c][2] ? (along_z ? d : 1) : 0;
						if (mo) mo->cg->mark(cx + ex, F.c[c][1] + y, cz + ez);
						B.v.push_back(Vector3(((float)(cx + ex) + off.x) * scale, ((float)(F.c[c][1] + y) + off.y) * scale, ((float)(cz + ez) + off.z) * scale));
						B.n.push_back(Vector3((float)F.n[0], (float)F.n[1], (float)F.n[2]));
						B.col.push_back(Color(m * P.color.r, m * P.color.g, m * P.color.b, k.sky));
						B.uv.push_back(Vector2(P.sway, P.surface));
						int ux = cx + (F.c[c][0] && along_x ? w - 1 : 0), uz = cz + (F.c[c][2] && along_z ? d - 1 : 0);
						B.uv2.push_back(Vector2(((float)ux + 0.5f + off.x) * scale, ((float)uz + 0.5f + off.z) * scale));
					}
					for (int i = 0; i < 6; i++) B.idx.push_back(base + QB[i]);
				}
			used[f].clear();
		}
	}
}

Ref<ArrayMesh> VoxelVolume::build_mesh_merged(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const {
	Ref<ArrayMesh> mesh;
	if (vox.empty()) return mesh;
	SurfBuf sb[3];
	merged_surfaces(from, to, scale, offset, sb);
	mesh.instantiate();
	commit_surfaces(mesh, sb);
	return mesh;
}

Array VoxelVolume::build_arrays_merged(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const {
	Array out;
	if (vox.empty()) return out;
	SurfBuf sb[3];
	merged_surfaces(from, to, scale, offset, sb);
	for (int s = 0; s < 3; s++) {
		if (sb[s].v.empty()) continue;
		Array one;
		one.push_back(as_read_back(surface_arrays(sb[s])));
		one.push_back(String(NAMES[s]));
		out.push_back(one);
	}
	return out;
}

void VoxelVolume::merged_surfaces(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset, SurfBuf *sb) const {
	// Layers are independent (each layer's faces and merges read the volume only), so bands of layers mesh on
	// threads and are joined in layer order: the same arrays, in the same order, as one pass over every layer.
	const int x0 = MAX(from.x, 0), x1 = MIN(to.x, size.x), z0 = MAX(from.y, 0), z1 = MIN(to.y, size.z);
	const int BAND = 8;
	const int nb = (size.y + BAND - 1) / BAND;
	unsigned cpus = std::thread::hardware_concurrency();
#ifdef _WIN32
	if (cpus == 0) { SYSTEM_INFO si; GetSystemInfo(&si); cpus = (unsigned)si.dwNumberOfProcessors; }
#endif
	int nt = (int)MIN(MAX(cpus / 2u, 1u), 8u);
	nt = MIN(nt, nb);
	// Round nine: the bands record their fans and mark every face corner; once all are marked, each band drops the
	// border points no other face has a corner on (corner-only borders), then the bands are joined in order.
	const bool corners = !s_merged_all_borders.load();
	CornerGrid cg;
	if (corners) cg.init(x0, x1, z0, z1, size.y);
	std::vector<MergeOut> outs((size_t)nb);
	for (MergeOut &m : outs) m.cg = &cg;
	std::vector<SurfBuf> bands((size_t)nb * 3);
	auto run = [&](const std::function<void(int)> &job) {
		if (nt <= 1) {
			for (int b = 0; b < nb; b++) job(b);
			free_masks();
			return;
		}
		std::atomic<int> next(0);
		auto loop = [&]() {
			for (int b = next++; b < nb; b = next++) job(b);
			free_masks();
		};
		realm::Crew crew;
		crew.start(nt - 1, loop);
		loop();                                  // this thread meshes too, alone if there are no others
		crew.finish();
	};
	run([&](int b) {
		mesh_region_merged(x0, x1, z0, z1, b * BAND, (b + 1) * BAND, scale, offset, &bands[(size_t)b * 3], corners ? &outs[(size_t)b] : nullptr);
	});
	if (corners)
		run([&](int b) { compact_fans(bands[(size_t)b * 3], outs[(size_t)b]); });
	{
		for (int s = 0; s < 3; s++) {
			SurfBuf &o = sb[s];
			for (int b = 0; b < nb; b++) {
				SurfBuf &p = bands[(size_t)b * 3 + s];
				const int32_t base = (int32_t)o.v.size();
				o.v.insert(o.v.end(), p.v.begin(), p.v.end());
				o.n.insert(o.n.end(), p.n.begin(), p.n.end());
				o.col.insert(o.col.end(), p.col.begin(), p.col.end());
				o.uv.insert(o.uv.end(), p.uv.begin(), p.uv.end());
				o.uv2.insert(o.uv2.end(), p.uv2.begin(), p.uv2.end());
				for (int32_t i : p.idx) o.idx.push_back(base + i);
			}
		}
	}
}

// ---- collision: greedy-merged triangle soup (ported from the reference) ----
// M2 perf: solidity is precomputed once into a padded byte grid (one cell of margin, so neighbours outside the
// region read the real volume and outside-the-volume reads are "not solid"), and faces go to a native vector.
// Loop order, masks and the greedy merge are unchanged, so the triangle soup is byte-identical. The grid is also
// the snapshot that VoxelCollisionJob builds collision from off the main thread.
void VoxelVolume::make_solid_grid(int x0, int x1, int z0, int z1, CollisionGrid &g) const {
	g.ox = x0;
	g.oz = z0;
	g.PX = x1 - x0 + 2;
	g.PY = size.y + 2;
	g.PZ = z1 - z0 + 2;
	g.s.assign((size_t)g.PX * g.PY * g.PZ, 0);
	uint8_t solid_id[256];
	for (int k = 0; k < 256; k++) solid_id[k] = (k != 0 && palette[k].sway <= 0.0f) ? 1 : 0;
	int xa = MAX(x0 - 1, 0), xb = MIN(x1 + 1, size.x);
	for (int y = 0; y < size.y; y++)
		for (int z = z0 - 1; z <= z1; z++) {
			if (z < 0 || z >= size.z) continue;
			const uint8_t *row = &vox[idx(0, y, z)];
			uint8_t *dst = &g.s[((size_t)(y + 1) * g.PZ + (z - z0 + 1)) * g.PX];
			for (int x = xa; x < xb; x++) dst[x - x0 + 1] = solid_id[row[x]];
		}
}

void VoxelVolume::collision_region(int x0, int x1, int z0, int z1, float scale, const Vector3 &off, std::vector<Vector3> &out) const {
	if (x1 <= x0 || z1 <= z0 || size.y <= 0) return;
	CollisionGrid g;
	make_solid_grid(x0, x1, z0, z1, g);
	collision_from_grid(g, x0, x1, z0, z1, scale, off, out);
}

// Greedy pass over a padded solid grid that covers [x0, x1) x [z0, z1) (and may extend beyond it).
void VoxelVolume::collision_from_grid(const CollisionGrid &g, int x0, int x1, int z0, int z1, float scale, const Vector3 &off, std::vector<Vector3> &out) {
	const int sy = g.PY - 2;
	int lo[3] = { x0, 0, z0 }, hi[3] = { x1, sy, z1 };
	if (x1 <= x0 || z1 <= z0 || sy <= 0) return;
	const int PX = g.PX, PZ = g.PZ;
	const uint8_t *sol0 = g.s.data() + (x0 - g.ox) + (int64_t)(z0 - g.oz) * PX;  // grid origin shifted to (x0, z0)
	const int64_t st[3] = { 1, (int64_t)PX * PZ, PX };
	std::vector<uint8_t> mask;
	for (int d = 0; d < 3; d++) {
		int u = (d + 1) % 3, v = (d + 2) % 3;
		int U = hi[u] - lo[u], V = hi[v] - lo[v];
		if (U <= 0 || V <= 0) continue;
		mask.assign((size_t)U * V, 0);
		const int64_t su = st[u], sv = st[v];
		for (int dir = -1; dir <= 1; dir += 2) {
			const int64_t qd = dir * st[d];
			for (int s = lo[d]; s < hi[d]; s++) {
				int cnt = 0;
				const int64_t sbase = (int64_t)(s - lo[d] + 1) * st[d] + su + sv;
				for (int j = 0; j < V; j++) {
					const uint8_t *pp = sol0 + sbase + (int64_t)j * sv;
					uint8_t *mrow = &mask[(size_t)j * U];
					for (int i = 0; i < U; i++) {
						const uint8_t *c = pp + (int64_t)i * su;
						uint8_t m = (uint8_t)(c[0] & (c[qd] ^ 1));
						mrow[i] = m;
						cnt += m;
					}
				}
				if (!cnt) continue;
				float plane = (float)(dir < 1 ? s : s + 1);
				for (int j = 0; j < V; j++) {
					for (int i = 0; i < U;) {
						if (!mask[(size_t)j * U + i]) { i++; continue; }
						int w = 1;
						while (i + w < U && mask[(size_t)j * U + i + w]) w++;
						int hgt = 1;
						for (int jj = j + 1; jj < V; jj++) {
							bool ok = true;
							for (int k = 0; k < w; k++) if (!mask[(size_t)jj * U + i + k]) { ok = false; break; }
							if (!ok) break;
							hgt++;
						}
						for (int jj = 0; jj < hgt; jj++)
							memset(&mask[(size_t)(j + jj) * U + i], 0, (size_t)w);
						auto vert = [&](int a, int b) {
							float f[3];
							f[d] = plane; f[u] = (float)a; f[v] = (float)b;
							return Vector3((f[0] + off.x) * scale, (f[1] + off.y) * scale, (f[2] + off.z) * scale);
						};
						int ua = lo[u] + i, ub = w + lo[u] + i, va = lo[v] + j, vb = lo[v] + hgt + j;
						Vector3 p0 = vert(ua, va), p1 = vert(ub, va), p2 = vert(ub, vb), p3 = vert(ua, vb);
						if (dir < 1) { out.push_back(p0); out.push_back(p2); out.push_back(p1); out.push_back(p0); out.push_back(p3); out.push_back(p2); }
						else { out.push_back(p0); out.push_back(p1); out.push_back(p2); out.push_back(p0); out.push_back(p2); out.push_back(p3); }
						i += w;
					}
				}
			}
		}
	}
}

PackedVector3Array VoxelVolume::build_collision(const Vector2i &from, const Vector2i &to, float scale, const Vector3 &offset) const {
	PackedVector3Array out;
	ERR_FAIL_COND_V(vox.empty(), out);
	std::vector<Vector3> f;
	collision_region(MAX(from.x, 0), MIN(to.x, size.x), MAX(from.y, 0), MIN(to.y, size.z), scale, offset, f);
	return to_packed<PackedVector3Array>(f);
}

PackedVector3Array VoxelVolume::faces_to_packed(const std::vector<Vector3> &f) { return to_packed<PackedVector3Array>(f); }
Ref<ArrayMesh> VoxelVolume::commit_mesh(SurfBuf *sb) {
	Ref<ArrayMesh> m;
	m.instantiate();
	commit_surfaces(m, sb);
	return m;
}

Ref<Image> VoxelVolume::build_height_image(const Vector2i &from, const Vector2i &sz, const PackedFloat32Array &water, const Vector2i &wsz) const {
	ERR_FAIL_COND_V(sz.x < 1 || sz.y < 1, Ref<Image>());
	PackedByteArray data;
	data.resize((int64_t)sz.x * sz.y * 2 * 4);
	float *o = (float *)data.ptrw();
	bool have_water = (int64_t)wsz.x * wsz.y <= water.size();
	const float *w = water.ptr();
	for (int r = 0; r < sz.y; r++)
		for (int c = 0; c < sz.x; c++) {
			int x = from.x + c, z = from.y + r;
			float hgt = (float)(get_column_top(x, z) + 1), g = 0.0f;
			if (have_water && x >= 0 && z >= 0 && x < wsz.x && z < wsz.y) {
				float wl = w[(size_t)wsz.x * z + x];
				if (0.0f <= wl && hgt < wl) { hgt = wl; g = 1.0f; }
			}
			o[(size_t)(r * sz.x + c) * 2] = hgt;
			o[(size_t)(r * sz.x + c) * 2 + 1] = g;
		}
	return Image::create_from_data(sz.x, sz.y, false, Image::FORMAT_RGF, data);
}

Array VoxelVolume::build_chunks(int chunk, float scale, const Vector3 &offset, bool collision) const {
	Array out;
	ERR_FAIL_COND_V(vox.empty(), out);
	ERR_FAIL_COND_V(chunk < 1, out);
	int nx = (size.x - 1 + chunk) / chunk, nz = (size.z - 1 + chunk) / chunk;
	int n = nx * nz;
	std::vector<SurfBuf> bufs((size_t)n * 3);
	std::vector<std::vector<Vector3>> faces(collision ? n : 0);
	std::atomic<int> next(0);
	auto work = [&]() {
		for (;;) {
			int i = next.fetch_add(1);
			if (i >= n) break;
			int x0 = (i % nx) * chunk, z0 = (i / nx) * chunk;
			mesh_region(MAX(x0, 0), MIN(x0 + chunk, size.x), MAX(z0, 0), MIN(z0 + chunk, size.z), scale, offset, &bufs[(size_t)i * 3]);
			if (collision) collision_region(MAX(x0, 0), MIN(x0 + chunk, size.x), MAX(z0, 0), MIN(z0 + chunk, size.z), scale, offset, faces[i]);
		}
	};
	int nt = (int)MIN((unsigned)MAX(std::thread::hardware_concurrency(), 1u), (unsigned)n);
	realm::Crew crew;
	crew.start(nt - 1, work);
	work();
	crew.finish();
	for (int i = 0; i < n; i++) {
		Ref<ArrayMesh> m;
		m.instantiate();
		commit_surfaces(m, &bufs[(size_t)i * 3]);
		if (m->get_surface_count() == 0) continue;
		Dictionary d;
		d["mesh"] = m;
		d["origin"] = Vector2i((i % nx) * chunk, (i / nx) * chunk);
		if (collision) d["faces"] = to_packed<PackedVector3Array>(faces[i]);
		out.push_back(d);
	}
	return out;
}

void VoxelVolume::refuse_threads_after(int n) { realm::refuse_threads_after(n); }

void VoxelVolume::_bind_methods() {
	ClassDB::bind_method(D_METHOD("create", "size"), &VoxelVolume::create);
	ClassDB::bind_method(D_METHOD("get_size"), &VoxelVolume::get_size);
	ClassDB::bind_method(D_METHOD("set_voxel", "x", "y", "z", "id"), &VoxelVolume::set_voxel);
	ClassDB::bind_method(D_METHOD("get_voxel", "x", "y", "z"), &VoxelVolume::get_voxel);
	ClassDB::bind_method(D_METHOD("fill_box", "from", "to", "id"), &VoxelVolume::fill_box);
	ClassDB::bind_method(D_METHOD("fill_column", "x", "z", "y_from", "y_to", "id"), &VoxelVolume::fill_column);
	ClassDB::bind_method(D_METHOD("get_column_top", "x", "z"), &VoxelVolume::get_column_top);
	ClassDB::bind_method(D_METHOD("set_palette_entry", "id", "color", "sway", "glow"), &VoxelVolume::set_palette_entry);
	ClassDB::bind_method(D_METHOD("set_palette_surface", "id", "surface"), &VoxelVolume::set_palette_surface);
	ClassDB::bind_method(D_METHOD("get_data"), &VoxelVolume::get_data);
	ClassDB::bind_method(D_METHOD("set_data", "data"), &VoxelVolume::set_data);
	ClassDB::bind_method(D_METHOD("fill_blob", "centre", "radii", "ids", "roughness", "seed", "only_air"), &VoxelVolume::fill_blob, DEFVAL(0.25), DEFVAL(0), DEFVAL(false));
	ClassDB::bind_method(D_METHOD("fill_taper", "a", "b", "radius_a", "radius_b", "ids", "seed", "only_air"), &VoxelVolume::fill_taper, DEFVAL(0), DEFVAL(false));
	ClassDB::bind_method(D_METHOD("fill_cone", "base", "height", "radius_base", "radius_top", "ids", "roughness", "seed", "only_air"), &VoxelVolume::fill_cone, DEFVAL(0.2), DEFVAL(0), DEFVAL(false));
	ClassDB::bind_method(D_METHOD("build_mesh", "from", "to", "scale", "offset"), &VoxelVolume::build_mesh);
	ClassDB::bind_method(D_METHOD("build_mesh_merged", "from", "to", "scale", "offset"), &VoxelVolume::build_mesh_merged);
	ClassDB::bind_method(D_METHOD("build_arrays_merged", "from", "to", "scale", "offset"), &VoxelVolume::build_arrays_merged);
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("as_read_back", "arrays"), &VoxelVolume::as_read_back);
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("set_merged_all_borders", "all"), &VoxelVolume::set_merged_all_borders);
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("get_merged_all_borders"), &VoxelVolume::get_merged_all_borders);
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("refuse_threads_after", "n"), &VoxelVolume::refuse_threads_after);
	ClassDB::bind_method(D_METHOD("bake_sky", "from", "to"), &VoxelVolume::bake_sky, DEFVAL(Vector3i()), DEFVAL(Vector3i()));
	ClassDB::bind_method(D_METHOD("build_collision", "from", "to", "scale", "offset"), &VoxelVolume::build_collision);
	ClassDB::bind_method(D_METHOD("build_height_image", "from", "size", "water", "water_size"), &VoxelVolume::build_height_image);
	ClassDB::bind_method(D_METHOD("build_chunks", "chunk", "scale", "offset", "collision"), &VoxelVolume::build_chunks, DEFVAL(true));
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("hash3", "x", "y", "z"), &VoxelVolume::hash3);
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("value_noise", "x", "z", "seed"), &VoxelVolume::value_noise);
	ClassDB::bind_static_method("VoxelVolume", D_METHOD("fbm", "x", "z", "seed", "octaves"), &VoxelVolume::fbm, DEFVAL(4));
}
