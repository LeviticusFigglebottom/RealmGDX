// Native tests and benches for the VoxelWorld core (gdx/src/world). Built by gdx/tests/build_tests.sh with the
// MinGW cross compiler (same -O2 as the extension) and run on Windows:
//   vw_tests.exe unit
//   vw_tests.exe invariance
//   vw_tests.exe race          (sky bake / edit interleavings, edits to evicted columns, cross-border builder content)
//   vw_tests.exe bench <vol.bin> <sx> <sy> <sz> <palette.txt> [reps]
//   vw_tests.exe walk [km] [speed_m_s] [mesh_radius] [threads]
//   vw_tests.exe memory [km_side_sections]
#include "../src/world/vw_core.h"
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <random>
#include <set>
#include <tuple>
#include <string>
#ifdef _WIN32
#include <windows.h>
#include <psapi.h>
#endif

using namespace vw;
static int64_t now_us() { return std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static int fails = 0;
#define CHECK(c, ...) do { if (!(c)) { fails++; printf("  FAIL %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

static double pct(std::vector<double> v, double p) {
	if (v.empty()) return 0;
	std::sort(v.begin(), v.end());
	size_t k = (size_t)std::ceil(p / 100.0 * v.size());  // nearest rank
	if (k < 1) k = 1;
	return v[std::min(k, v.size()) - 1];
}
static size_t private_bytes() {
#ifdef _WIN32
	PROCESS_MEMORY_COUNTERS_EX pmc;
	GetProcessMemoryInfo(GetCurrentProcess(), (PROCESS_MEMORY_COUNTERS *)&pmc, sizeof(pmc));
	return pmc.PrivateUsage;
#else
	return 0;
#endif
}

static void setup_mats(World &w) {
	Material g; g.r = 0.35f; g.g = 0.6f; g.b = 0.25f; w.set_material(1, g);
	Material d; d.r = 0.45f; d.g = 0.32f; d.b = 0.2f; w.set_material(2, d);
	Material s; s.r = 0.5f; s.g = 0.5f; s.b = 0.52f; s.surface = 1; w.set_material(3, s);
	Material t; t.r = 0.4f; t.g = 0.7f; t.b = 0.3f; t.sway = 1.0f; w.set_material(4, t);
	Material l; l.r = 1.0f; l.g = 0.8f; l.b = 0.4f; l.glow = true; w.set_material(5, l);
}
static std::shared_ptr<HeightfieldTerrain> terrain() {
	auto t = std::make_shared<HeightfieldTerrain>();
	t->seed = 7; t->base = 110; t->amp = 70; t->period = 300;
	return t;
}

// ---------------------------------------------------------------- unit
static void test_unit() {
	printf("[unit] bricks\n");
	std::mt19937 rng(1);
	for (int trial = 0; trial < 40; trial++) {
		int nd = (int[]){ 1, 2, 16, 17, 256, 300 }[trial % 6];
		std::vector<uint16_t> src(Brick::N);
		for (auto &v : src) v = (uint16_t)(rng() % nd * 97);
		Brick b;
		b.from_dense(src.data());
		std::vector<uint16_t> out(Brick::N);
		b.to_dense(out.data());
		CHECK(out == src, "roundtrip nd=%d", nd);
		int want = nd == 1 ? Brick::UNIFORM : nd <= 16 ? Brick::PAL4 : nd <= 256 ? Brick::PAL8 : Brick::DENSE;
		CHECK(b.kind == want, "kind nd=%d got %d", nd, b.kind);
		// incremental edits keep content
		for (int e = 0; e < 3000; e++) {
			int i = rng() % Brick::N;
			uint16_t v = (uint16_t)(rng() % 400);
			b.set(i, v);
			src[i] = v;
		}
		for (int i = 0; i < Brick::N; i++)
			if (b.get(i) != src[i]) { CHECK(false, "edit mismatch"); break; }
		Brick c;
		c.from_dense(src.data());
		std::vector<uint8_t> s1, s2;
		b.canonicalize();
		b.serialize(s1);
		c.serialize(s2);
		CHECK(s1 == s2, "canonical bytes");
	}
}

// ---------------------------------------------------------------- invariance
struct Result {
	std::vector<uint8_t> bytes, sky;
	SectionMesh mesh;
	bool have_mesh = false;
};
static void settle(World &w, std::map<int64_t, SectionMesh> *meshes) {
	for (int it = 0; it < 100000; it++) {
		w.update();
		Output o;
		while (w.drain(o))
			if (meshes && o.op == Output::MESH) (*meshes)[skey(o.sx, o.sy, o.sz)] = *o.mesh;
		while (w.sky_busy()) w.process_sky(1000000);
		if (w.jobs_inflight() == 0 && w.outputs_pending() == 0) {
			w.update();
			bool more = w.jobs_inflight() != 0 || w.outputs_pending() != 0 || w.sky_busy();
			while (w.drain(o))
				if (meshes && o.op == Output::MESH) (*meshes)[skey(o.sx, o.sy, o.sz)] = *o.mesh;
			if (!more) return;
		}
		std::this_thread::sleep_for(std::chrono::microseconds(200));
	}
	printf("  settle: gave up\n");
}
static Result grab(World &w, std::map<int64_t, SectionMesh> &meshes, int sx, int sy, int sz) {
	Result r;
	Section *s = w.find(sx, sy, sz);
	if (!s) return r;
	s->serialize(r.bytes);
	r.sky.assign(512, 255);
	if (s->sky) memcpy(r.sky.data(), s->sky.get(), 512);
	auto it = meshes.find(skey(sx, sy, sz));
	if (it != meshes.end()) { r.mesh = it->second; r.have_mesh = true; }
	return r;
}
static bool same(const Result &a, const Result &b, const char *what) {
	bool ok = a.bytes == b.bytes && a.sky == b.sky && a.have_mesh == b.have_mesh;
	for (int k = 0; k < 3 && ok; k++) ok = a.mesh.s[k] == b.mesh.s[k];
	size_t qa = 0;
	for (int k = 0; k < 3; k++) qa += a.mesh.s[k].idx.size() / 6;
	printf("  %-46s %s  (bytes %zu, quads %zu, mesh %d/%d)\n", what, ok ? "IDENTICAL" : "DIFFERENT", a.bytes.size(), qa, a.have_mesh, b.have_mesh);
	CHECK(ok, "%s", what);
	return ok;
}

static void dig(World &w, int cx, int cy, int cz, int r, uint16_t v) {
	for (int y = cy - r; y <= cy + r; y++)
		for (int z = cz - r; z <= cz + r; z++)
			for (int x = cx - r; x <= cx + r; x++)
				if ((x - cx) * (x - cx) + (y - cy) * (y - cy) + (z - cz) * (z - cz) <= r * r) w.set_voxel(x, y, z, v);
}

static void test_invariance() {
	printf("[invariance] heightfield TerrainFn, section T = (5, 1, -3)\n");
	const int TX = 5, TY = 1, TZ = -3;
	std::vector<std::array<int, 3>> targets = { { TX, TY, TZ }, { TX, 0, TZ }, { TX + 1, TY, TZ }, { TX, 2, TZ + 1 } };
	auto mk = [&](int R) {
		auto w = std::make_unique<World>();
		setup_mats(*w);
		w->terrain = terrain();
		w->mesh_radius = R;
		w->collision_radius = 1;
		w->start_streaming(8);
		return w;
	};
	// A: alone (mesh radius 0 around T)
	std::map<int64_t, SectionMesh> mA, mB, mC, mE;
	auto A = mk(0);
	A->set_focus(TX * 64 + 10, 80, TZ * 64 + 40);
	settle(*A, &mA);
	auto B = mk(1);
	B->set_focus(TX * 64 + 30, 80, TZ * 64 + 3);
	settle(*B, &mB);
	auto C = mk(4);
	C->set_focus((TX + 3) * 64, 80, (TZ - 2) * 64 + 63);
	settle(*C, &mC);
	Result rA = grab(*A, mA, TX, TY, TZ);
	CHECK(rA.have_mesh && !rA.bytes.empty(), "A produced T");
	same(rA, grab(*B, mB, TX, TY, TZ), "alone vs 3x3");
	same(rA, grab(*C, mC, TX, TY, TZ), "alone vs 9x9 (off-centre)");
	for (auto &t : targets) {
		if (t[0] == TX && t[1] == TY && t[2] == TZ) continue;
		char buf[96];
		snprintf(buf, sizeof buf, "3x3 vs 9x9 section (%d,%d,%d)", t[0], t[1], t[2]);
		same(grab(*B, mB, t[0], t[1], t[2]), grab(*C, mC, t[0], t[1], t[2]), buf);
	}
	// D: random load order, synchronous building blocks, extra random columns
	for (int seed = 1; seed <= 3; seed++) {
		World D;
		setup_mats(D);
		D.terrain = terrain();
		D.bounded = false;
		std::mt19937 rng(seed);
		std::vector<std::pair<int, int>> colsv;
		for (int dz = -4; dz <= 4; dz++)
			for (int dx = -4; dx <= 4; dx++) colsv.push_back({ TX + dx, TZ + dz });
		for (int k = 0; k < 10; k++) colsv.push_back({ TX + (int)(rng() % 15) - 7, TZ + (int)(rng() % 15) - 7 });
		std::shuffle(colsv.begin(), colsv.end(), rng);
		for (auto &c : colsv) D.gen_column_now(c.first, c.second);
		std::vector<std::pair<int, int>> sk;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++) sk.push_back({ TX + dx, TZ + dz });
		std::shuffle(sk.begin(), sk.end(), rng);
		for (auto &c : sk) CHECK(D.bake_column_sky_now(c.first, c.second), "sky deps");
		Result rD;
		Section *s = D.find(TX, TY, TZ);
		s->serialize(rD.bytes);
		rD.sky.assign(512, 255);
		if (s->sky) memcpy(rD.sky.data(), s->sky.get(), 512);
		D.mesh_section(TX, TY, TZ, rD.mesh);
		rD.have_mesh = true;
		char buf[64];
		snprintf(buf, sizeof buf, "alone vs random load order (seed %d)", seed);
		same(rA, rD, buf);
	}
	// E: walk away 40 sections (T evicted), come back
	auto E = mk(2);
	E->set_focus(TX * 64, 80, TZ * 64);
	settle(*E, &mE);
	Result e1 = grab(*E, mE, TX, TY, TZ);
	E->set_focus((TX + 40) * 64, 80, TZ * 64);
	settle(*E, nullptr);
	CHECK(E->find(TX, TY, TZ) == nullptr, "T evicted");
	mE.clear();
	E->set_focus(TX * 64, 80, TZ * 64);
	settle(*E, &mE);
	same(e1, grab(*E, mE, TX, TY, TZ), "before eviction vs regenerated");
	same(rA, e1, "alone vs radius-2 world");

	// F: edits. F1 edits after load (incremental sky on change); F2 = fresh world from F1's saved deltas;
	// F3 = same edits, half before load (deltas applied at generation), other half after, shuffled.
	printf("[invariance] edits, deltas and sky-on-change\n");
	int hx = TX * 64 + 62, hz = TZ * 64 + 1;  // crosses x and z section borders
	int top = 0;
	{
		auto T = terrain();
		int h, th;
		T->column(hx, hz, h, th);
		top = h;
	}
	struct Edit { int x, y, z, r; uint16_t v; };
	std::vector<Edit> edits = {
		{ hx, top - 3, hz, 9, 0 },          // crater across 4 sections
		{ hx - 20, top + 6, hz + 10, 4, 3 },  // floating stone blob (shadows the sky below)
		{ hx + 3, top + 2, hz - 6, 2, 5 },    // glow
		{ TX * 64 + 32, TY * 64 + 63, TZ * 64 + 32, 3, 0 },  // at a y border
	};
	std::map<int64_t, SectionMesh> m1, m2, m3;
	auto F1 = mk(1);
	F1->set_focus(TX * 64 + 32, 80, TZ * 64 + 32);
	settle(*F1, &m1);
	for (auto &e : edits) dig(*F1, e.x, e.y, e.z, e.r, e.v);
	int64_t t0 = now_us();
	int cells = 0;
	while (F1->sky_busy()) cells += F1->process_sky(2000);
	printf("  sky on change: %d cells recomputed in %.1f ms (2 ms slices)\n", cells, (now_us() - t0) / 1000.0);
	settle(*F1, &m1);
	std::vector<uint8_t> saved = F1->save_deltas();
	printf("  deltas: %zu bytes for %lld entries\n", saved.size(), (long long)F1->stats().delta_entries);
	auto F2 = mk(1);
	CHECK(F2->load_deltas(saved.data(), saved.size()), "load_deltas");
	F2->set_focus(TX * 64 + 32, 80, TZ * 64 + 32);
	settle(*F2, &m2);
	auto F3 = mk(1);
	std::vector<int> order = { 3, 1, 0, 2 };
	dig(*F3, edits[order[0]].x, edits[order[0]].y, edits[order[0]].z, edits[order[0]].r, edits[order[0]].v);
	dig(*F3, edits[order[1]].x, edits[order[1]].y, edits[order[1]].z, edits[order[1]].r, edits[order[1]].v);
	F3->set_focus(TX * 64 + 32, 80, TZ * 64 + 32);
	settle(*F3, &m3);
	// re-apply the first two in canonical order so the final value of overlapping voxels matches F1
	for (auto &e : edits) dig(*F3, e.x, e.y, e.z, e.r, e.v);
	settle(*F3, &m3);
	for (int sx = TX - 1; sx <= TX + 1; sx++)
		for (int sz = TZ - 1; sz <= TZ + 1; sz++)
			for (int sy = 0; sy < 4; sy++) {
				char buf[96];
				snprintf(buf, sizeof buf, "edited (%d,%d,%d): live vs from deltas", sx, sy, sz);
				Result a = grab(*F1, m1, sx, sy, sz), b = grab(*F2, m2, sx, sy, sz), c = grab(*F3, m3, sx, sy, sz);
				bool quiet = a.bytes == b.bytes && a.sky == b.sky && a.mesh.s[0] == b.mesh.s[0] && a.mesh.s[1] == b.mesh.s[1] && a.mesh.s[2] == b.mesh.s[2] &&
						a.bytes == c.bytes && a.sky == c.sky && a.mesh.s[0] == c.mesh.s[0] && a.mesh.s[1] == c.mesh.s[1] && a.mesh.s[2] == c.mesh.s[2];
				if (!quiet || (sx == TX && sz == TZ && sy == 1)) {
					same(a, b, buf);
					snprintf(buf, sizeof buf, "edited (%d,%d,%d): live vs mixed order", sx, sy, sz);
					same(a, c, buf);
				}
			}
	// sky on change == full bake from final occupancy, every loaded section of F1
	{
		int diff = 0, n = 0;
		for (auto &kv : F1->secs) {
			Section &s = *kv.second;
			if (!s.sky_valid) continue;
			uint8_t keep[512];
			for (int c = 0; c < 512; c++) keep[c] = s.sky_at(c);
			Section tmp;
			tmp.sx = s.sx; tmp.sy = s.sy; tmp.sz = s.sz;
			F1->bake_section_sky(s);
			for (int c = 0; c < 512; c++) diff += keep[c] != s.sky_at(c);
			n++;
		}
		printf("  incremental sky vs full re-bake over %d sections: %d differing cells\n", n, diff);
		CHECK(diff == 0, "incremental sky");
	}
}

// ---------------------------------------------------------------- races and cross-border content
// Every sky_valid section whose sky reach is fully loaded must equal a full re-bake from the final occupancy.
// (A section at the edge of the loaded set keeps the sky it baked while its neighbours existed; re-baking it
// against the missing ones would read them as air, so those are skipped.)
static int sky_mismatch(World &w, int *nsec = nullptr) {
	int diff = 0, n = 0;
	for (auto &kv : w.secs) {
		Section &s = *kv.second;
		if (!s.sky_valid) continue;
		bool reach = true;
		for (int dz = -SKY_REACH_SEC; dz <= SKY_REACH_SEC && reach; dz++)
			for (int dx = -SKY_REACH_SEC; dx <= SKY_REACH_SEC && reach; dx++) reach = w.find(s.sx + dx, 0, s.sz + dz) != nullptr;
		if (!reach) continue;
		uint8_t keep[512];
		for (int c = 0; c < 512; c++) keep[c] = s.sky_at(c);
		w.bake_section_sky(s);
		for (int c = 0; c < 512; c++) diff += keep[c] != s.sky_at(c);
		if (!s.sky) { s.sky.reset(new uint8_t[512]); }
		memcpy(s.sky.get(), keep, 512);
		n++;
	}
	if (nsec) *nsec = n;
	return diff;
}
static void wait_jobs(World &w) {
	while (w.jobs_inflight() > 0) std::this_thread::sleep_for(std::chrono::milliseconds(1));
}
static void drain_all(World &w) { Output o; while (w.drain(o)) {} }

static void test_race() {
	auto mk = [](int R, int threads) {
		auto w = std::make_unique<World>();
		setup_mats(*w);
		w->terrain = terrain();
		w->mesh_radius = R;
		w->start_streaming(threads);
		return w;
	};
	auto settle_hard = [](World &w) {
		for (int it = 0; it < 400; it++) {
			w.update();
			drain_all(w);
			while (w.sky_busy()) w.process_sky(1000000);
			wait_jobs(w);
		}
	};
	// R1: an edit lands after a column's sky bake finished on a worker but before update() integrates it.
	printf("[race] R1 edit between sky bake and integration\n");
	for (int variant = 0; variant < 3; variant++) {
		auto w = mk(1, 4);
		w->set_focus(32, 80, 32);
		int it = 0;
		for (; it < 50; it++) {  // run until the first sky jobs have finished but are not integrated
			w->update();
			drain_all(*w);
			wait_jobs(*w);
			if (w->c_sky.load() > 0) break;
		}
		int h, th;
		terrain()->column(32, 32, h, th);
		int edits = 0;
		if (variant != 2) {
			for (int y = h - 12; y <= h + 2; y++)
				for (int z = 20; z <= 44; z++)
					for (int x = 20; x <= 44; x++) { w->set_voxel(x, y, z, 0); edits++; }
			for (int z = 10; z < 54; z++)
				for (int x = 10; x < 54; x++) { w->set_voxel(x, h + 20, z, 3); edits++; }
		}
		if (variant == 1) { w->update(); drain_all(*w); }  // integrate first (the order the tests used before)
		int64_t jobs_at_edit = w->c_sky.load();
		int cells = 0;
		while (w->sky_busy()) cells += w->process_sky(1000000);
		settle_hard(*w);
		int n = 0, d = sky_mismatch(*w, &n);
		const char *names[] = { "edit before integration", "edit, integrate, re-sky", "no edits" };
		printf("  %-26s sky jobs at edit %lld, edits %d, cells recomputed at once %d; vs full re-bake over %d sections: %d differing\n", names[variant],
				(long long)jobs_at_edit, edits, cells, n, d);
		CHECK(d == 0, "R1 %s", names[variant]);
	}
	// R2: an edit to a column that is evicted while a neighbour within sky reach keeps its baked sky.
	// Rm = 1: sky is baked out to 2 columns, columns are evicted beyond Rg + 2 = 7.
	printf("[race] R2 edit to an evicted column, neighbours keep their sky\n");
	{
		auto w = mk(1, 4);
		w->set_focus(32, 80, 32);
		settle_hard(*w);
		w->set_focus(8 * 64 + 32, 80, 32);  // column 0 at distance 8 (evicted), column 2 at 6 (kept, sky_ok)
		settle_hard(*w);
		CHECK(w->find(0, 1, 0) == nullptr, "column 0 evicted");
		CHECK(w->find(2, 1, 0) != nullptr && w->find(2, 1, 0)->sky_valid, "column 2 kept with sky");
		int h, th;
		terrain()->column(48, 32, h, th);
		for (int z = 0; z < 64; z++)
			for (int x = 30; x < 64; x++)
				for (int y = h + 8; y < h + 12; y++) w->set_voxel(x, y, z, 3);  // a roof slab over the edge of column 0
		w->set_focus(32, 80, 32);
		settle_hard(*w);
		int n = 0, d = sky_mismatch(*w, &n);
		printf("  after return: vs full re-bake over %d sections: %d differing\n", n, d);
		CHECK(d == 0, "R2 evicted edit");
	}
	// R3: edits issued every frame while generation, sky and mesh jobs are in flight (walk + dig).
	printf("[race] R3 continuous edits during streaming\n");
	{
		auto w = mk(3, 6);
		std::mt19937 rng(5);
		for (int f = 0; f < 600; f++) {
			int fx = f * 2;
			w->set_focus(fx, 80, 32);
			w->update();
			drain_all(*w);
			for (int k = 0; k < 3; k++) {
				int x = fx + (int)(rng() % 400) - 200, z = 32 + (int)(rng() % 400) - 200, h, th;
				terrain()->column(x, z, h, th);
				dig(*w, x, h + (int)(rng() % 12) - 4, z, 3 + (int)(rng() % 4), (rng() & 1) ? 0 : 3);
			}
			w->process_sky(2000);
		}
		settle_hard(*w);
		int n = 0, d = sky_mismatch(*w, &n);
		printf("  1800 digs over 600 frames: vs full re-bake over %d sections: %d differing\n", n, d);
		CHECK(d == 0, "R3 continuous edits");
	}
	// R4: builder content that crosses section borders; alone vs 3x3 vs random order, voxels, sky, meshes and collision.
	printf("[race] R4 cross-border builder content (HeightfieldTerrain walls)\n");
	{
		auto arch = terrain();  // HeightfieldTerrain + walls (wall_rate): builder-like content across section borders
		arch->wall_rate = 0.55f; arch->wall = 3; arch->wall_glow = 5;
		auto mkA = [&](int R) {
			auto w = std::make_unique<World>();
			setup_mats(*w);
			w->terrain = arch;
			w->mesh_radius = R;
			w->collision_radius = 1;
			w->start_streaming(8);
			return w;
		};
		const int TX = 3, TZ = 2;
		std::map<int64_t, SectionMesh> mA, mC;
		std::map<int64_t, std::vector<float>> cA;
		auto A = mkA(0);
		A->set_actor(1, TX * 64 + 5, 100, TZ * 64 + 5);
		A->set_focus(TX * 64 + 5, 80, TZ * 64 + 5);
		for (int it = 0; it < 400; it++) {
			A->update();
			Output o;
			while (A->drain(o)) {
				if (o.op == Output::MESH) mA[skey(o.sx, o.sy, o.sz)] = *o.mesh;
				if (o.op == Output::COLLISION) cA[skey(o.sx, o.sy, o.sz)] = *o.faces;
			}
			wait_jobs(*A);
		}
		auto C = mkA(4);
		C->set_focus((TX - 2) * 64 + 50, 80, (TZ + 3) * 64 + 7);
		settle(*C, &mC);
		World D;
		setup_mats(D);
		D.terrain = arch;
		D.bounded = false;
		std::mt19937 rng(9);
		std::vector<std::pair<int, int>> colsv;
		for (int dz = -4; dz <= 4; dz++)
			for (int dx = -4; dx <= 4; dx++) colsv.push_back({ TX + dx, TZ + dz });
		std::shuffle(colsv.begin(), colsv.end(), rng);
		for (auto &c : colsv) D.gen_column_now(c.first, c.second);
		std::vector<std::pair<int, int>> sk;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++) sk.push_back({ TX + dx, TZ + dz });
		std::shuffle(sk.begin(), sk.end(), rng);
		for (auto &c : sk) D.bake_column_sky_now(c.first, c.second);
		int arch_vox = 0, diffs = 0, compared = 0, coll_cmp = 0;
		for (int sy = 0; sy < 4; sy++) {
			Result a = grab(*A, mA, TX, sy, TZ), c = grab(*C, mC, TX, sy, TZ);
			Result d;
			Section *s = D.find(TX, sy, TZ);
			s->serialize(d.bytes);
			d.sky.assign(512, 255);
			if (s->sky) memcpy(d.sky.data(), s->sky.get(), 512);
			D.mesh_section(TX, sy, TZ, d.mesh);
			d.have_mesh = a.have_mesh;
			char buf[96];
			snprintf(buf, sizeof buf, "arch (%d,%d,%d) alone vs 9x9", TX, sy, TZ);
			diffs += !same(a, c, buf);
			snprintf(buf, sizeof buf, "arch (%d,%d,%d) alone vs random order", TX, sy, TZ);
			diffs += !same(a, d, buf);
			compared++;
			// collision: streamed faces (A, actor in T) vs synchronous builds in C and D
			std::vector<float> fc, fd;
			C->collision_section(TX, sy, TZ, fc);
			D.collision_section(TX, sy, TZ, fd);
			auto it = cA.find(skey(TX, sy, TZ));
			const std::vector<float> empty;
			const std::vector<float> &fa = it == cA.end() ? empty : it->second;
			bool ok = fa == fc && fa == fd;
			printf("  %-46s %s  (%zu triangles)\n", "collision alone vs 9x9 vs random order", ok ? "IDENTICAL" : "DIFFERENT", fa.size() / 9);
			CHECK(ok, "R4 collision sy=%d", sy);
			coll_cmp++;
		}
		// the content really crosses borders: count arch voxels in T that belong to anchors outside T's x/z range
		for (int az = floordiv(TZ * 64 - 64, 48); az <= floordiv(TZ * 64 + 64, 48); az++)
			for (int ax = floordiv(TX * 64 - 64, 48); ax <= floordiv(TX * 64 + 64, 48); ax++) {
				HeightfieldTerrain::WallBox b;
				if (!arch->wall_at(ax, az, b)) continue;
				bool crosses = floordiv(b.x0, 64) != floordiv(b.x1 - 1, 64) || floordiv(b.z0, 64) != floordiv(b.z1 - 1, 64);
				bool touches = b.x1 > TX * 64 && b.x0 < TX * 64 + 64 && b.z1 > TZ * 64 && b.z0 < TZ * 64 + 64;
				if (crosses && touches) arch_vox++;
			}
		int64_t wall_vox = 0;
		{
			auto plain = terrain();
			std::vector<uint16_t> a((size_t)SEC * SEC * SEC), b(a.size());
			for (int sy = 0; sy < 4; sy++) {
				arch->generate(TX, sy, TZ, a.data());
				plain->generate(TX, sy, TZ, b.data());
				for (size_t i = 0; i < a.size(); i++) wall_vox += a[i] != b[i];
			}
		}
		printf("  walls crossing a section border into T: %d (%lld voxels of T differ from the bare heightfield)\n", arch_vox, (long long)wall_vox);
		CHECK(wall_vox > 0, "R4 walls present in T");
		CHECK(arch_vox > 0, "R4 needs border-crossing content");
		(void)diffs; (void)compared; (void)coll_cmp;
	}
}

// ---------------------------------------------------------------- bench on an imported volume
static void load_palette(World &w, const char *path, std::vector<int> &map) {
	FILE *f = fopen(path, "r");
	map.assign(256, 0);
	if (!f) { printf("no palette %s\n", path); return; }
	int id, glow;
	float r, g, b, a, sway, surf;
	while (fscanf(f, "%d %f %f %f %f %f %d %f", &id, &r, &g, &b, &a, &sway, &glow, &surf) == 8) {
		Material m; m.r = r; m.g = g; m.b = b; m.a = a; m.sway = sway; m.glow = glow != 0; m.surface = surf;
		if (id > 0 && id < 256) { w.set_material(id, m); map[id] = id; }
	}
	fclose(f);
}

static void bench(const char *bin, int vx, int vy, int vz, const char *pal, int reps) {
	std::vector<uint8_t> vox((size_t)vx * vy * vz);
	FILE *f = fopen(bin, "rb");
	if (!f) { printf("cannot open %s\n", bin); return; }
	size_t got = fread(vox.data(), 1, vox.size(), f);
	fclose(f);
	printf("[bench] %s %dx%dx%d (%zu bytes)\n", bin, vx, vy, vz, got);
	size_t m0 = private_bytes();
	World w;
	std::vector<int> map;
	load_palette(w, pal, map);
	int org[3] = { 0, 0, 0 };
	int64_t t0 = now_us();
	w.import_dense_u8(vox.data(), vx, vy, vz, org, nullptr);
	int64_t t1 = now_us();
	size_t m1 = private_bytes();
	Stats st = w.stats();
	printf("  import %.1f ms; sections %lld; bricks uniform %lld pal4 %lld pal8 %lld dense %lld; voxel heap %.2f MiB (dense u8 %.2f MiB); occ arrays %lld\n",
			(t1 - t0) / 1000.0, (long long)st.sections, (long long)st.bricks[0], (long long)st.bricks[1], (long long)st.bricks[2], (long long)st.bricks[3],
			st.voxel_bytes / 1048576.0, vox.size() / 1048576.0, (long long)st.occ_arrays);
	printf("  private bytes delta for import %.2f MiB\n", ((double)m1 - (double)m0) / 1048576.0);
	// sky: own cells per section, single thread
	std::vector<double> sky_ms;
	std::vector<Section *> list;
	for (auto &kv : w.secs) list.push_back(kv.second.get());
	std::sort(list.begin(), list.end(), [](Section *a, Section *b) { return std::make_tuple(a->sy, a->sz, a->sx) < std::make_tuple(b->sy, b->sz, b->sx); });
	for (int r = 0; r < reps; r++)
		for (Section *s : list) {
			int64_t a = now_us();
			w.bake_section_sky(*s);
			sky_ms.push_back((now_us() - a) / 1000.0);
		}
	for (Section *s : list) s->sky_valid = true;
	for (auto &kv : w.secs) (void)kv;
	printf("  sky bake per section (own 512 cells, neighbours' occupancy): n %zu p50 %.3f p95 %.3f max %.3f ms\n", sky_ms.size(), pct(sky_ms, 50), pct(sky_ms, 95), pct(sky_ms, 100));
	// padded copy alone (part of every mesh job)
	{
		std::vector<double> cp;
		for (Section *s : list) {
			Padded P;
			int64_t a = now_us();
			w.fill_padded(s->sx * SEC - 1, s->sy * SEC - PAD_LO_Y, s->sz * SEC - 1, PX, PY, PZ, P);
			cp.push_back((now_us() - a) / 1000.0);
		}
		printf("  padded copy 66x72x66 u16: p50 %.3f p95 %.3f ms\n", pct(cp, 50), pct(cp, 95));
	}
	// mesh and collision per section, single thread
	std::vector<double> mesh_ms, mesh_ne, coll_ms, both_ms;
	size_t quads = 0;
	for (int r = 0; r < reps; r++)
		for (Section *s : list) {
			SectionMesh m;
			std::vector<float> faces;
			int64_t a = now_us();
			w.mesh_section(s->sx, s->sy, s->sz, m);
			int64_t b = now_us();
			w.collision_section(s->sx, s->sy, s->sz, faces);
			int64_t c = now_us();
			mesh_ms.push_back((b - a) / 1000.0);
			coll_ms.push_back((c - b) / 1000.0);
			both_ms.push_back((c - a) / 1000.0);
			if (!m.empty()) mesh_ne.push_back((b - a) / 1000.0);
			if (r == 0) for (int k = 0; k < 3; k++) quads += m.s[k].idx.size() / 6;
		}
	printf("  section mesh (66x72x66 padded copy + native buffers), all sections: n %zu p50 %.3f p95 %.3f p99 %.3f max %.3f ms\n", mesh_ms.size(), pct(mesh_ms, 50), pct(mesh_ms, 95), pct(mesh_ms, 99), pct(mesh_ms, 100));
	printf("  section mesh, non-empty sections:  n %zu p50 %.3f p95 %.3f max %.3f ms; quads %zu\n", mesh_ne.size(), pct(mesh_ne, 50), pct(mesh_ne, 95), pct(mesh_ne, 100), quads);
	printf("  section collision (bitmask greedy):  p50 %.3f p95 %.3f max %.3f ms\n", pct(coll_ms, 50), pct(coll_ms, 95), pct(coll_ms, 100));
	printf("  mesh + collision: p50 %.3f p95 %.3f max %.3f ms\n", pct(both_ms, 50), pct(both_ms, 95), pct(both_ms, 100));
	// sky on change: dig single voxels at surface spots, recompute affected neighbourhood
	std::vector<double> one_ms, cells_v;
	std::mt19937 rng(5);
	for (int i = 0; i < 20; i++) {
		int x = 32 + rng() % (vx - 64), z = 32 + rng() % (vz - 64);
		int y = vy - 1;
		while (y > 0 && w.get_voxel(x, y, z) == 0) y--;
		// dig a 3x3x3 so the 8^3 cell occupancy byte changes
		for (int dy = -1; dy <= 1; dy++) for (int dz = -1; dz <= 1; dz++) for (int dx = -1; dx <= 1; dx++) w.set_voxel(x + dx, y + dy, z + dz, 0, false);
		int64_t a = now_us();
		int n = 0;
		while (w.sky_busy()) n += w.process_sky(1000000000);
		one_ms.push_back((now_us() - a) / 1000.0);
		cells_v.push_back(n);
	}
	printf("  sky on change (3x3x3 dig at the surface, whole +-24-cell neighbourhood): p50 %.2f p95 %.2f max %.2f ms, cells p50 %.0f\n", pct(one_ms, 50), pct(one_ms, 95), pct(one_ms, 100), pct(cells_v, 50));
	// whole-volume threaded mesh (all sections), 8 threads
	{
		std::atomic<size_t> next(0);
		int64_t a = now_us();
		auto work = [&]() { for (;;) { size_t i = next.fetch_add(1); if (i >= list.size()) break; SectionMesh m; w.mesh_section(list[i]->sx, list[i]->sy, list[i]->sz, m); } };
		std::vector<std::thread> th;
		for (int t = 1; t < 8; t++) th.emplace_back(work);
		work();
		for (auto &t : th) t.join();
		printf("  whole volume mesh, 8 threads: %.1f ms (%zu sections)\n", (now_us() - a) / 1000.0, list.size());
	}
}

// ---------------------------------------------------------------- native streaming walk (no renderer)
static void walk(double km, double speed, int R, int threads) {
	World w;
	setup_mats(w);
	w.terrain = terrain();
	w.mesh_radius = R;
	w.start_streaming(threads);
	w.set_actor(1, 0, 120, 0);
	double fps = 60.0, dt = 1.0 / fps, dist = 0, vox_per_s = speed * 16.0;
	std::vector<double> upd;
	int64_t meshes = 0;
	// warm up at the start until the ring is complete
	int64_t t0 = now_us();
	w.set_focus(0, 120, 0);
	for (;;) {
		w.update();
		Output o;
		while (w.drain(o)) meshes += o.op == Output::MESH;
		if (w.jobs_inflight() == 0 && w.outputs_pending() == 0) { w.update(); if (w.jobs_inflight() == 0) break; }
		std::this_thread::sleep_for(std::chrono::milliseconds(1));
	}
	printf("[walk] initial ring (R=%d) ready in %.0f ms, %lld meshes\n", R, (now_us() - t0) / 1000.0, (long long)meshes);
	int frames = (int)(km * 1000.0 / speed * fps);
	int behind_max = 0;
	int64_t wall0 = now_us();
	for (int f = 0; f < frames; f++) {
		int64_t fs = now_us();
		dist += vox_per_s * dt;
		int x = (int)dist, z = (int)(dist * 0.3);
		w.set_focus(x, 120, z);
		w.set_actor(1, x, 120, z);
		int64_t a = now_us();
		w.update();
		Output o;
		while (w.drain(o)) meshes += o.op == Output::MESH;
		upd.push_back((now_us() - a) / 1000.0);
		behind_max = std::max(behind_max, w.jobs_inflight());
		int64_t spent = now_us() - fs;
		int64_t sleep = (int64_t)(dt * 1e6) - spent;
		if (sleep > 0) std::this_thread::sleep_for(std::chrono::microseconds(sleep));
	}
	double wall = (now_us() - wall0) / 1e6;
	Stats st = w.stats();
	printf("  walked %.2f km at %.1f m/s in %.1f s wall; main-thread update(): p50 %.3f p95 %.3f p99 %.3f max %.3f ms\n", km, speed, wall, pct(upd, 50), pct(upd, 95), pct(upd, 99), pct(upd, 100));
	printf("  jobs: gen %lld (%.2f ms avg), sky %lld (%.2f ms avg per column), mesh %lld (%.3f ms avg), collision %lld (%.3f ms avg); max in flight %d\n",
			(long long)w.c_gen.load(), w.c_gen ? w.t_gen_us / 1000.0 / w.c_gen : 0, (long long)w.c_sky.load(), w.c_sky ? w.t_sky_us / 1000.0 / w.c_sky : 0,
			(long long)w.c_mesh.load(), w.c_mesh ? w.t_mesh_us / 1000.0 / w.c_mesh : 0, (long long)w.c_coll.load(), w.c_coll ? w.t_coll_us / 1000.0 / w.c_coll : 0, behind_max);
	std::vector<double> mm(w.mesh_ms.begin(), w.mesh_ms.end());
	printf("  mesh job (worker, incl. padded copy): p50 %.3f p95 %.3f max %.3f ms\n", pct(mm, 50), pct(mm, 95), pct(mm, 100));
	printf("  resident: %lld columns, %lld sections, voxel heap %.2f MiB, bricks uniform %lld pal4 %lld pal8 %lld dense %lld\n", (long long)st.columns, (long long)st.sections,
			st.voxel_bytes / 1048576.0, (long long)st.bricks[0], (long long)st.bricks[1], (long long)st.bricks[2], (long long)st.bricks[3]);
}

// ---------------------------------------------------------------- memory per km^2 (heightfield, generated, no meshes)
static void memory(int side) {
	World w;
	setup_mats(w);
	w.terrain = terrain();
	w.bounded = false;
	int64_t t0 = now_us();
	for (int sz = 0; sz < side; sz++)
		for (int sx = 0; sx < side; sx++) w.gen_column_now(sx, sz);
	Stats st = w.stats();
	double km2 = (side * 4.0 / 1000.0) * (side * 4.0 / 1000.0);
	printf("[memory] %dx%d columns (%.0f x %.0f m, %d sections tall) generated in %.0f ms\n", side, side, side * 4.0, side * 4.0, w.height_sections, (now_us() - t0) / 1000.0);
	printf("  bricks uniform %lld pal4 %lld pal8 %lld dense %lld; voxel heap %.2f MiB; sections incl. occ/sky %.2f MiB; occ arrays %lld\n", (long long)st.bricks[0], (long long)st.bricks[1],
			(long long)st.bricks[2], (long long)st.bricks[3], st.voxel_bytes / 1048576.0, st.section_bytes / 1048576.0, (long long)st.occ_arrays);
	printf("  => %.1f MiB per km^2 (voxels + section records), vs dense u8 %.1f GiB per km^2\n", st.section_bytes / 1048576.0 / km2, 16000.0 * 16000.0 * 256 / 1073741824.0);
}


// Focus set (MULTIPLAYER_READY rule 5): one point via set_focus_points == set_focus; two far-apart points both stream.
static void test_focus() {
	auto mk = [](int R) {
		auto w = std::make_unique<World>();
		setup_mats(*w);
		w->terrain = terrain();
		w->mesh_radius = R;
		w->start_streaming(4);
		return w;
	};
	auto settle = [](World &w, std::set<std::tuple<int, int, int>> &meshed) {
		for (int it = 0; it < 300; it++) {
			w.update();
			Output o;
			while (w.drain(o)) {
				if (o.op == Output::MESH) meshed.insert({ o.sx, o.sy, o.sz });
				if (o.op == Output::EVICT) meshed.erase({ o.sx, o.sy, o.sz });
			}
			while (w.sky_busy()) w.process_sky(1000000);
			wait_jobs(w);
		}
	};
	puts("[focus] one point == set_focus");
	{
		auto a = mk(2), b = mk(2);
		a->set_focus(100, 80, -40);
		b->set_focus_points({ { 100, 80, -40 } });
		std::set<std::tuple<int, int, int>> ma, mb;
		settle(*a, ma);
		settle(*b, mb);
		printf("  meshed sections: %zu vs %zu, columns %zu vs %zu", ma.size(), mb.size(), (size_t)a->stats().columns, (size_t)b->stats().columns);
		puts("");
		CHECK(ma == mb && !ma.empty(), "single point set differs from set_focus");
		CHECK(a->stats().columns == b->stats().columns, "column count differs");
	}
	puts("[focus] two points 20 sections apart");
	{
		auto w = mk(1);
		w->set_focus_points({ { 32, 80, 32 }, { 20 * 64 + 32, 80, 32 } });
		CHECK(w->focus_count() == 2, "focus_count");
		std::set<std::tuple<int, int, int>> m;
		settle(*w, m);
		bool near0 = false, near20 = false, between = false;
		for (auto &t : m) {
			int sx = std::get<0>(t);
			near0 |= std::abs(sx) <= 1;
			near20 |= std::abs(sx - 20) <= 1;
			between |= sx > 3 && sx < 17;
		}
		printf("  meshed %zu sections; around point 0: %d, around point 1: %d, in between: %d", m.size(), near0, near20, between);
		puts("");
		CHECK(near0 && near20 && !between, "both points stream, nothing in between");
		w->set_focus(32, 80, 32);  // drop the second point: its columns are evicted
		settle(*w, m);
		CHECK(w->find(20, 1, 0) == nullptr, "second point's columns evicted after it is removed");
		int n = 0, d = sky_mismatch(*w, &n);
		printf("  after dropping point 1: vs full re-bake over %d sections: %d differing sky cells", n, d);
		puts("");
		CHECK(d == 0, "sky after focus change");
	}
}

int main(int argc, char **argv) {
	setvbuf(stdout, nullptr, _IONBF, 0);
	std::string mode = argc > 1 ? argv[1] : "unit";
	if (mode == "unit") test_unit();
	else if (mode == "invariance") test_invariance();
	else if (mode == "race") test_race();
	else if (mode == "focus") test_focus();
	else if (mode == "bench" && argc >= 7) bench(argv[2], atoi(argv[3]), atoi(argv[4]), atoi(argv[5]), argv[6], argc > 7 ? atoi(argv[7]) : 5);
	else if (mode == "walk") walk(argc > 2 ? atof(argv[2]) : 2.0, argc > 3 ? atof(argv[3]) : 8.0, argc > 4 ? atoi(argv[4]) : 12, argc > 5 ? atoi(argv[5]) : 7);
	else if (mode == "memory") memory(argc > 2 ? atoi(argv[2]) : 64);
	printf("%s: %d failure(s)\n", mode.c_str(), fails);
	return fails ? 1 : 0;
}
