// M0 perf spike (a3): the same face mesher (AO, culling, sway stacking, sky sample) and greedy collision
// as gdx/src/voxel_volume.cpp, but writing into reserved std::vector buffers instead of godot Packed*Array
// push_back (one GDExtension call per element). Answers: is the 15 ms/section budget an algorithmic
// problem or an implementation one? Not bit-parity code; timing only.
//   mesh_bench.exe <region.bin> <palette.txt> [reps=5]
// region.bin: 768 x 256 x 704 bytes, index x + W*(z + D*y). palette.txt: "id sway glow" per line.
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <algorithm>
#include <thread>
#include <vector>

struct V3 { float x, y, z; };
struct V2 { float x, y; };
struct C4 { float r, g, b, a; };
struct Buf {
	std::vector<V3> v, n; std::vector<C4> col; std::vector<V2> uv, uv2; std::vector<int> idx;
	void clear() { v.clear(); n.clear(); col.clear(); uv.clear(); uv2.clear(); idx.clear(); }
};
struct Pal { float sway = 0; bool glow = false; float r = .5f, g = .5f, b = .5f, surface = 0; };

struct Vol {
	int W, H, D;
	std::vector<uint8_t> vox;
	std::vector<uint8_t> sky; int gx, gy, gz;
	Pal pal[256];
	inline int idx(int x, int y, int z) const { return x + W * (z + D * y); }
	inline bool inside(int x, int y, int z) const { return x >= 0 && y >= 0 && z >= 0 && x < W && y < H && z < D; }
	inline int solid_ao(int x, int y, int z) const {
		if (y < 0) return 1;
		if (!inside(x, y, z)) return 0;
		uint8_t b = vox[idx(x, y, z)];
		return b != 0 && pal[b].sway <= 0.0f;
	}
	float sample_sky(float px, float py, float pz) const {
		if (sky.empty()) return 1.0f;
		float fx = px / 8 - .5f, fy = py / 8 - .5f, fz = pz / 8 - .5f;
		int x0 = (int)std::floor(fx), y0 = (int)std::floor(fy), z0 = (int)std::floor(fz);
		float tx = fx - x0, ty = fy - y0, tz = fz - z0;
		auto at = [&](int x, int y, int z) {
			x = std::clamp(x, 0, gx - 1); y = std::clamp(y, 0, gy - 1); z = std::clamp(z, 0, gz - 1);
			return (float)sky[(size_t)(y * gz + z) * gx + x];
		};
		float c00 = at(x0, y0, z0) * (1 - tx) + at(x0 + 1, y0, z0) * tx, c10 = at(x0, y0 + 1, z0) * (1 - tx) + at(x0 + 1, y0 + 1, z0) * tx;
		float c01 = at(x0, y0, z0 + 1) * (1 - tx) + at(x0 + 1, y0, z0 + 1) * tx, c11 = at(x0, y0 + 1, z0 + 1) * (1 - tx) + at(x0 + 1, y0 + 1, z0 + 1) * tx;
		float c0 = c00 * (1 - ty) + c10 * ty, c1 = c01 * (1 - ty) + c11 * ty;
		return (c0 * (1 - tz) + c1 * tz) / 255.0f;
	}
};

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

static void mesh_region(const Vol &V, int x0, int x1, int y0, int y1, int z0, int z1, float scale, Buf *sb) {
	for (int y = y0; y < y1; y++)
		for (int z = z0; z < z1; z++)
			for (int x = x0; x < x1; x++) {
				uint8_t id = V.vox[V.idx(x, y, z)];
				if (!id) continue;
				const Pal &P = V.pal[id];
				Buf &B = sb[P.glow ? 2 : (P.sway > 0.0f ? 1 : 0)];
				float swayv = P.sway;
				if (0.9f <= swayv) {
					int k = 0;
					for (;;) {
						int yy = y - k - 1;
						if (yy < 0) break;
						uint8_t b = V.vox[V.idx(x, yy, z)];
						if (b == 0 || V.pal[b].sway <= 0.0f) break;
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
					if (V.inside(nx, ny, nz)) {
						uint8_t nb = V.vox[V.idx(nx, ny, nz)];
						if (nb != 0 && !(P.sway <= 0.0f && V.pal[nb].sway > 0.0f)) continue;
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
						int a1 = V.solid_ao(nx + s1[0], ny + s1[1], nz + s1[2]);
						int a2 = V.solid_ao(nx + s2[0], ny + s2[1], nz + s2[2]);
						int ac = V.solid_ao(nx + s1[0] + s2[0], ny + s1[1] + s2[1], nz + s1[2] + s2[2]);
						ao[k] = (a1 && a2) ? 0 : 3 - a2 - a1 - ac;
					}
					int base = (int)B.v.size();
					float u2x = ((float)x + 0.5f) * scale, u2z = ((float)z + 0.5f) * scale;
					float skyv = 1.0f;
					if (!P.glow) {
						float h = 4.5f;
						skyv = V.sample_sky(F.n[0] * h + x + .5f, F.n[1] * h + y + .5f, F.n[2] * h + z + .5f);
					}
					for (int k = 0; k < 4; k++) {
						float m = P.glow ? 1.0f : AO_LEVEL[ao[k]];
						B.v.push_back({ (float)(F.c[k][0] + x) * scale, (float)(F.c[k][1] + y) * scale, (float)(F.c[k][2] + z) * scale });
						B.n.push_back({ (float)F.n[0], (float)F.n[1], (float)F.n[2] });
						B.col.push_back({ m * P.r, m * P.g, m * P.b, skyv });
						B.uv.push_back({ swayv, P.surface });
						B.uv2.push_back({ u2x, u2z });
					}
					static const int QA[6] = { 0, 2, 1, 0, 3, 2 }, QB[6] = { 1, 3, 2, 1, 0, 3 };
					const int *q = (ao[1] + ao[3] < ao[2] + ao[0]) ? QA : QB;
					for (int k = 0; k < 6; k++) B.idx.push_back(base + q[k]);
				}
			}
}

static void collision_region(const Vol &V, int lo[3], int hi[3], float scale, std::vector<V3> &out, std::vector<uint8_t> &mask) {
	auto solid = [&](const int p[3]) {
		if (!V.inside(p[0], p[1], p[2])) return false;
		uint8_t b = V.vox[V.idx(p[0], p[1], p[2])];
		return b != 0 && V.pal[b].sway <= 0.0f;
	};
	for (int d = 0; d < 3; d++) {
		int u = (d + 1) % 3, v = (d + 2) % 3;
		int U = hi[u] - lo[u], W = hi[v] - lo[v];
		mask.assign((size_t)U * W, 0);
		for (int dir = -1; dir <= 1; dir += 2)
			for (int s = lo[d]; s < hi[d]; s++) {
				int cnt = 0;
				for (int j = 0; j < W; j++)
					for (int i = 0; i < U; i++) {
						int p[3], q[3];
						p[d] = s; p[u] = lo[u] + i; p[v] = lo[v] + j;
						q[0] = p[0]; q[1] = p[1]; q[2] = p[2]; q[d] += dir;
						uint8_t m = (solid(p) && !solid(q)) ? 1 : 0;
						mask[(size_t)j * U + i] = m;
						cnt += m;
					}
				if (!cnt) continue;
				float plane = (float)(dir < 1 ? s : s + 1);
				for (int j = 0; j < W; j++)
					for (int i = 0; i < U;) {
						if (!mask[(size_t)j * U + i]) { i++; continue; }
						int w = 1;
						while (i + w < U && mask[(size_t)j * U + i + w]) w++;
						int hgt = 1;
						for (int jj = j + 1; jj < W; jj++) {
							bool ok = true;
							for (int k = 0; k < w; k++) if (!mask[(size_t)jj * U + i + k]) { ok = false; break; }
							if (!ok) break;
							hgt++;
						}
						for (int jj = 0; jj < hgt; jj++) for (int k = 0; k < w; k++) mask[(size_t)(j + jj) * U + i + k] = 0;
						float pq[4][3];
						int cu[4] = { i, i + w, i + w, i }, cv[4] = { j, j, j + hgt, j + hgt };
						for (int c = 0; c < 4; c++) { pq[c][d] = plane * scale; pq[c][u] = (lo[u] + cu[c]) * scale; pq[c][v] = (lo[v] + cv[c]) * scale; }
						auto P = [&](int c) { return V3{ pq[c][0], pq[c][1], pq[c][2] }; };
						if (dir < 1) { out.push_back(P(0)); out.push_back(P(2)); out.push_back(P(1)); out.push_back(P(0)); out.push_back(P(3)); out.push_back(P(2)); }
						else { out.push_back(P(0)); out.push_back(P(1)); out.push_back(P(2)); out.push_back(P(0)); out.push_back(P(2)); out.push_back(P(3)); }
						i += w;
					}
			}
	}
}

static double now_ms() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static void report(const char *name, std::vector<double> a) {
	std::sort(a.begin(), a.end());
	size_t n = a.size();
	double tot = 0; for (double v : a) tot += v;
	auto q = [&](double p) { size_t k = (size_t)std::max(0.0, std::ceil(p * n) - 1); return a[std::min(k, n - 1)]; };
	printf("\"%s\": {\"n\": %zu, \"min_ms\": %.3f, \"median_ms\": %.3f, \"p95_ms\": %.3f, \"max_ms\": %.3f, \"mean_ms\": %.3f},\n", name, n, a[0], q(.5), q(.95), a[n - 1], tot / n);
}

int main(int argc, char **argv) {
	if (argc < 3) { fprintf(stderr, "usage: mesh_bench region.bin palette.txt [reps]\n"); return 1; }
	int reps = argc > 3 ? atoi(argv[3]) : 5;
	Vol R; R.W = 768; R.H = 256; R.D = 704;
	R.vox.resize((size_t)R.W * R.H * R.D);
	FILE *f = fopen(argv[1], "rb");
	if (!f || fread(R.vox.data(), 1, R.vox.size(), f) != R.vox.size()) { fprintf(stderr, "bad region\n"); return 1; }
	fclose(f);
	f = fopen(argv[2], "r");
	int id; float sway; int glow;
	while (f && fscanf(f, "%d %f %d", &id, &sway, &glow) == 3) if (id > 0 && id < 256) { R.pal[id].sway = sway; R.pal[id].glow = glow != 0; }
	if (f) fclose(f);
	R.gx = (R.W + 7) / 8; R.gy = (R.H + 7) / 8; R.gz = (R.D + 7) / 8;
	R.sky.assign((size_t)R.gx * R.gy * R.gz, 200);
	const float S = 1.0f / 16.0f;
	printf("{\n");
	// 1) isolated padded 66^3 sections, single thread: mesh core columns (all 66 rows, like perf_a), collision.
	std::vector<double> sm, sc, smc;
	Buf sb[3]; std::vector<V3> cf; std::vector<uint8_t> mask;
	for (int i = 0; i < 3; i++) { sb[i].v.reserve(1 << 18); sb[i].n.reserve(1 << 18); sb[i].col.reserve(1 << 18); sb[i].uv.reserve(1 << 18); sb[i].uv2.reserve(1 << 18); sb[i].idx.reserve(3 << 17); }
	Vol P; P.W = P.H = P.D = 66; P.vox.resize(66 * 66 * 66);
	memcpy(P.pal, R.pal, sizeof(R.pal));
	P.gx = P.gy = P.gz = 9; P.sky.assign(9 * 9 * 9, 200);
	long faces_total = 0;
	for (int sy = 0; sy < 4; sy++) for (int sz = 0; sz < 11; sz++) for (int sx = 0; sx < 12; sx++) {
		int core_solid = 0;
		for (int y = 0; y < 66; y++) for (int z = 0; z < 66; z++) for (int x = 0; x < 66; x++) {
			int X = sx * 64 + x - 1, Y = sy * 64 + y - 1, Z = sz * 64 + z - 1;
			uint8_t b = R.inside(X, Y, Z) ? R.vox[R.idx(X, Y, Z)] : 0;
			P.vox[P.idx(x, y, z)] = b;
			if (x && y && z && x < 65 && y < 65 && z < 65 && b) core_solid++;
		}
		if (core_solid == 0) continue;
		for (int r = 0; r < reps; r++) {
			for (auto &b : sb) b.clear();
			cf.clear();
			double t0 = now_ms();
			mesh_region(P, 1, 65, 0, 66, 1, 65, S, sb);
			double t1 = now_ms();
			int lo[3] = { 1, 0, 1 }, hi[3] = { 65, 66, 65 };
			collision_region(P, lo, hi, S, cf, mask);
			double t2 = now_ms();
			sm.push_back(t1 - t0); sc.push_back(t2 - t1); smc.push_back(t2 - t0);
			if (r == 0) faces_total += (long)(sb[0].idx.size() + sb[1].idx.size() + sb[2].idx.size()) / 6;
		}
	}
	report("section_mesh_std_vector", sm);
	report("section_collision_std_vector", sc);
	report("section_mesh_plus_collision_std_vector", smc);
	printf("\"nonempty_section_faces_total\": %ld,\n", faces_total);
	// 2) whole region, 64-column chunks (full height), N threads with per-thread buffers (build_chunks shape).
	unsigned hc = std::thread::hardware_concurrency();
	for (int nt : { 1, 4, 8, 16, (int)hc }) {
		std::vector<double> tt;
		for (int r = 0; r < reps; r++) {
			std::atomic<int> next(0);
			double t0 = now_ms();
			auto work = [&]() {
				Buf b[3]; std::vector<V3> c; std::vector<uint8_t> m;
				for (;;) {
					int i = next.fetch_add(1);
					if (i >= 132) break;
					int x0 = (i % 12) * 64, z0 = (i / 12) * 64;
					for (auto &q : b) q.clear();
					c.clear();
					mesh_region(R, x0, x0 + 64, 0, 256, z0, z0 + 64, S, b);
					int lo[3] = { x0, 0, z0 }, hi[3] = { x0 + 64, 256, z0 + 64 };
					collision_region(R, lo, hi, S, c, m);
				}
			};
			std::vector<std::thread> th;
			for (int t = 1; t < nt; t++) th.emplace_back(work);
			work();
			for (auto &t : th) t.join();
			tt.push_back(now_ms() - t0);
		}
		char nm[64]; snprintf(nm, sizeof nm, "region_mesh_plus_collision_threads_%d", nt);
		report(nm, tt);
	}
	printf("\"hardware_concurrency\": %u\n}\n", hc);
	return 0;
}
