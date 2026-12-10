#include "voxel_liquid.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <vector>

using namespace godot;

namespace {
struct LBuf {
	PackedVector3Array v, n;
	PackedVector2Array uv, uv2;
	PackedColorArray col;
	PackedInt32Array idx;
	void quad(const Vector3 &a, const Vector3 &b, const Vector3 &c, const Vector3 &d, const Vector3 &nrm, const Vector2 &u0, const Vector2 &u1) {
		int base = (int)v.size();
		v.push_back(a); v.push_back(b); v.push_back(c); v.push_back(d);
		for (int k = 0; k < 4; k++) n.push_back(nrm);
		uv.push_back(u0); uv.push_back(Vector2(u0.x, u1.y)); uv.push_back(u1); uv.push_back(Vector2(u1.x, u0.y));
		static const int Q[6] = { 0, 2, 1, 0, 3, 2 };
		for (int k = 0; k < 6; k++) idx.push_back(base + Q[k]);
	}
	void commit(Ref<ArrayMesh> &m, const char *name) const {
		if (v.is_empty()) return;
		Array a;
		a.resize(Mesh::ARRAY_MAX);
		a[Mesh::ARRAY_VERTEX] = v;
		a[Mesh::ARRAY_NORMAL] = n;
		a[Mesh::ARRAY_TEX_UV] = uv;
		if (col.size() == v.size()) a[Mesh::ARRAY_COLOR] = col;
		if (uv2.size() == v.size()) a[Mesh::ARRAY_TEX_UV2] = uv2;
		a[Mesh::ARRAY_INDEX] = idx;
		m->add_surface_from_arrays(Mesh::PRIMITIVE_TRIANGLES, a);
		m->surface_set_name(m->get_surface_count() - 1, name);
	}
};
} // namespace

Ref<ArrayMesh> VoxelLiquid::build_mesh(const PackedFloat32Array &levels, const Vector2i &size, float s, const Vector3 &o, int max_run) {
	Ref<ArrayMesh> mesh;
	mesh.instantiate();
	const int W = size.x, H = size.y;
	ERR_FAIL_COND_V_MSG(levels.size() != (int64_t)(W * H), mesh, "levels size must equal size.x * size.y.");
	if (max_run < 1) max_run = 1;
	const float *L = levels.ptr();
	const size_t N = (size_t)W * H;
	auto lv = [&](int x, int z) { return L[(size_t)z * W + x]; };

	// 1. initial flow from the level gradient, wet mask
	std::vector<Vector2> flow(N), tmp(N);
	std::vector<float> wet(N), tw(N);
	for (int z = 0; z < H; z++)
		for (int x = 0; x < W; x++) {
			size_t i = (size_t)z * W + x;
			float c = L[i];
			Vector2 f;
			if (0.0f <= c) {
				float dn = z + 1 < H ? lv(x, z + 1) : -1.0f;
				if (dn < 0.0f) dn = c;
				float up = (z - 1 >= 0 && z - 1 < H) ? lv(x, z - 1) : -1.0f;
				if (up < 0.0f) up = c;
				float rt = x + 1 < W ? lv(x + 1, z) : -1.0f;
				if (rt < 0.0f) rt = c;
				float lf = (x - 1 >= 0 && x - 1 < W) ? lv(x - 1, z) : -1.0f;
				if (lf < 0.0f) lf = c;
				f = Vector2((lf - rt) * 0.5f, (up - dn) * 0.5f);
			}
			flow[i] = f;
			wet[i] = c < 0.0f ? 0.0f : 1.0f;
		}
	// 2. two passes of a separable radius-8 running box blur, normalised by wet count
	for (int it = 0; it < 2; it++) {
		for (int z = 0; z < H; z++) {
			float sx = 0.0f, sz = 0.0f, sw = 0.0f;
			for (int i = -8; i < W; i++) {
				if (i + 8 < W) { size_t k = (size_t)z * W + i + 8; sx = sx + flow[k].x; sz = sz + flow[k].y; sw = sw + wet[k]; }
				if (i - 9 >= 0) { size_t k = (size_t)z * W + i - 9; sx = sx - flow[k].x; sz = sz - flow[k].y; sw = sw - wet[k]; }
				if (i >= 0) { size_t k = (size_t)z * W + i; tmp[k] = Vector2(sx, sz); tw[k] = sw; }
			}
		}
		for (int x = 0; x < W; x++) {
			float sx = 0.0f, sz = 0.0f, sw = 0.0f;
			for (int i = -8; i < H; i++) {
				if (i + 8 < H) { size_t k = (size_t)(i + 8) * W + x; sx = sx + tmp[k].x; sz = sz + tmp[k].y; sw = sw + tw[k]; }
				if (i - 9 >= 0) { size_t k = (size_t)(i - 9) * W + x; sx = sx - tmp[k].x; sz = sz - tmp[k].y; sw = sw - tw[k]; }
				if (i >= 0) {
					size_t k = (size_t)i * W + x;
					bool dry = L[k] < 0.0f;
					flow[k] = (dry || sw <= 0.0f) ? Vector2() : Vector2(sx / sw, sz / sw);
					wet[k] = dry ? 0.0f : 1.0f;
				}
			}
		}
	}
	// 3. chamfer distance to shore (cap 64)
	const float SQ2 = 1.41421f;
	std::vector<float> dist(N);
	for (size_t i = 0; i < N; i++) dist[i] = (0.0f < L[i] || L[i] == 0.0f) ? 64.0f : 0.0f;
	auto relax = [&](size_t i, size_t j, float c) { float t = dist[j] + c; if (t <= dist[i]) dist[i] = t; };
	for (int z = 0; z < H; z++)
		for (int x = 0; x < W; x++) {
			size_t i = (size_t)z * W + x;
			if (x != 0) relax(i, i - 1, 1.0f);
			if (z != 0) {
				size_t u = (size_t)(z - 1) * W + x;
				relax(i, u, 1.0f);
				if (x != 0) relax(i, u - 1, SQ2);
				if (x < W - 1) relax(i, u + 1, SQ2);
			}
		}
	for (int z = H - 1; z >= 0; z--)
		for (int x = W - 1; x >= 0; x--) {
			size_t i = (size_t)z * W + x;
			if (x < W - 1) relax(i, i + 1, 1.0f);
			if (z < H - 1) {
				size_t d = (size_t)(z + 1) * W + x;
				relax(i, d, 1.0f);
				if (x < W - 1) relax(i, d + 1, SQ2);
				if (x != 0) relax(i, d - 1, SQ2);
			}
		}
	auto dget = [&](int x, int z) { return (x < 0 || z < 0 || x >= W || z >= H) ? 0.0f : dist[(size_t)z * W + x]; };
	auto corner_dist = [&](int xa, int xb, int z0) {
		float d = 64.0f;
		for (int zz = z0; zz < z0 + 2; zz++) {
			float v = dget(xa, zz); if (v <= d) d = v;
			v = dget(xb, zz); if (v <= d) d = v;
		}
		if (d <= 0.0f) d = 0.0f;
		return Color(d / 64.0f, 0.0f, 0.0f, 1.0f);
	};
	auto corner_flow = [&](int xa, int xb, int z0) {
		int n = 0;
		float fx = 0.0f, fz = 0.0f;
		for (int zz = z0; zz < z0 + 2; zz++) {
			int xs[2] = { xa, xb };
			for (int q = 0; q < 2; q++) {
				int x = xs[q];
				if (x >= 0 && zz >= 0 && x < W && zz < H && 0.0f <= lv(x, zz)) {
					const Vector2 &f = flow[(size_t)zz * W + x];
					n++; fx = fx + f.x; fz = fz + f.y;
				}
			}
		}
		return n == 0 ? Vector2(fx, fz) : Vector2(fx / (float)n, fz / (float)n);
	};
	auto P = [&](float x, float y, float z) { return Vector3((x + o.x) * s, (y + o.y) * s, (z + o.z) * s); };

	// 4. tops, run-merged along X
	LBuf top, fall;
	for (int z = 0; z < H; z++) {
		int x = 0;
		while (x < W) {
			float c = lv(x, z);
			if (!(0.0f <= c)) { x++; continue; }
			int n = 1;
			while (x + n < W && n < max_run && lv(x + n, z) == c) n++;
			int x1 = x + n;
			top.quad(P((float)x, c, (float)z), P((float)x, c, (float)(z + 1)), P((float)x1, c, (float)(z + 1)), P((float)x1, c, (float)z),
					Vector3(0, 1, 0), Vector2((float)x, (float)z), Vector2((float)x1, (float)(z + 1)));
			top.col.push_back(corner_dist(x - 1, x, z - 1));
			top.col.push_back(corner_dist(x - 1, x, z));
			top.col.push_back(corner_dist(x1 - 1, x1, z));
			top.col.push_back(corner_dist(x1 - 1, x1, z - 1));
			top.uv2.push_back(corner_flow(x - 1, x, z - 1));
			top.uv2.push_back(corner_flow(x - 1, x, z));
			top.uv2.push_back(corner_flow(x1 - 1, x1, z));
			top.uv2.push_back(corner_flow(x1 - 1, x1, z - 1));
			x = x1;
		}
	}
	// 5. falls: walls down to lower wet neighbours
	for (int z = 0; z < H; z++)
		for (int x = 0; x < W; x++) {
			float c = lv(x, z);
			if (!(0.0f <= c)) continue;
			float r = x + 1 < W ? lv(x + 1, z) : -1.0f;
			float l = x - 1 >= 0 ? lv(x - 1, z) : -1.0f;
			float d = z + 1 < H ? lv(x, z + 1) : -1.0f;
			float u = z - 1 >= 0 ? lv(x, z - 1) : -1.0f;
			float fx = (float)x, fz = (float)z, fx1 = (float)(x + 1), fz1 = (float)(z + 1);
			if (0.0f <= r && r < c)
				fall.quad(P(fx1, r, fz), P(fx1, c, fz), P(fx1, c, fz1), P(fx1, r, fz1), Vector3(1, 0, 0), Vector2(fz, r), Vector2(fz1, c));
			if (0.0f <= l && l < c)
				fall.quad(P(fx, l, fz1), P(fx, c, fz1), P(fx, c, fz), P(fx, l, fz), Vector3(-1, 0, 0), Vector2(fz, l), Vector2(fz1, c));
			if (0.0f <= d && d < c)
				fall.quad(P(fx1, d, fz1), P(fx1, c, fz1), P(fx, c, fz1), P(fx, d, fz1), Vector3(0, 0, 1), Vector2(fx, d), Vector2(fx1, c));
			if (0.0f <= u && u < c)
				fall.quad(P(fx, u, fz), P(fx, c, fz), P(fx1, c, fz), P(fx1, u, fz), Vector3(0, 0, -1), Vector2(fx, u), Vector2(fx1, c));
		}
	top.commit(mesh, "top");
	fall.commit(mesh, "fall");
	return mesh;
}

void VoxelLiquid::_bind_methods() {
	ClassDB::bind_static_method("VoxelLiquid", D_METHOD("build_mesh", "levels", "size", "scale", "offset", "max_run"), &VoxelLiquid::build_mesh, DEFVAL(8));
}
