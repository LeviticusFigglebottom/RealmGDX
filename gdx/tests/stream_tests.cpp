// Native tests and benches for the M3 streaming core (gdx/src/stream) on top of the VoxelWorld core.
// Built by gdx/tests/build_stream_tests.sh (MinGW, -O2 like the extension), run on Windows:
//   stream_tests.exe map         map determinism (hash per seed), biome coverage
//   stream_tests.exe invariance  section alone / 3x3 / random order / thread count: bytes, sky, mesh identical;
//                                flora across section borders vs a brute-force reference
//   stream_tests.exe lod         LOD tiles: order/thread invariance, chunk tile == its 16 column tiles (top faces)
//   stream_tests.exe seam        numeric edge check, full-res vs LOD (and with skirts off: must find cracks)
//   stream_tests.exe seam_sweep  the same check over 27 seed / flora configs (part of seam and all)
//   stream_tests.exe far        far field is a lower bound of the ground (dense sample)
//   stream_tests.exe perf [km]   per-section gen time (generate + encode + occ), LOD / far tile build times
//   stream_tests.exe stream [km] [threads]   streamed 2-focus run: gen per worker, mesh times
//   stream_tests.exe fence [lookahead_s] [speed m/s] [seconds]   two actors running apart with the collision fence
//                                (an actor only moves while the 3x3 columns round it have collision): held frames
//   stream_tests.exe fence_gate  fence at 25 m/s: lookahead 1 s must hold < 5% of frames, lookahead 0 must hold more
//   stream_tests.exe cover       ground cover does not collide (round 2): a solid 1-voxel moss carpet in the forest,
//                                collision triangles with cover solid vs not, and every ground top still has an
//                                upward collision face over it
//   stream_tests.exe stream_gate World::update p95 and main-thread lock waits in a 0.3 km streamed run
//   stream_tests.exe churn_gate  lookahead churn: an actor far from every focus point must not regenerate its columns
//                                over and over and must get collision; at 25-60 m/s every section's collision is built
//                                about once (<= 1.25 outputs per section); held < 5% at 25 m/s; 100 m/s reported
//   stream_tests.exe matdedupe   register_material(dedupe) never maps a solid material onto a non-colliding cover id
//   stream_tests.exe all         map invariance lod seam far cover matdedupe
#include "../src/stream/sm_core.h"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <map>
#include <random>
#include <set>
#include <string>
#include <thread>

using namespace vw;
using namespace sm;
static int64_t now_us() { return std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
static int fails = 0;
static double g_upd_p95 = 0, g_wait_p99 = 0;  // last stream() run: World::update p95, worst main-thread lock wait p99
#define CHECK(c, ...) do { if (!(c)) { fails++; printf("  FAIL %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

static double pct(std::vector<double> v, double p) {
	if (v.empty()) return 0;
	std::sort(v.begin(), v.end());
	size_t k = (size_t)std::ceil(p / 100.0 * v.size());
	if (k < 1) k = 1;
	return v[std::min(k, v.size()) - 1];
}

// ---------------------------------------------------------------- fixture: 3 biomes like data/biomes (v1)
enum { M_GRASS = 1, M_DIRT = 5, M_SOIL = 9, M_STRATA = 13, M_STONE = 17, M_GRANITE = 21, M_LITTER = 25, M_NEEDLE = 29,
	M_TUFT = 33, M_FLOWER = 37, M_OAK = 41, M_OAKLEAF = 45, M_PINEBARK = 49, M_PINE = 53, M_BIRCH = 57, M_BIRCHLEAF = 61,
	M_FERN = 65, M_BUSH = 69, M_COUNT = 73 };
static void setup_mats(World &w) {
	struct D { int id; float r, g, b, sway, surf; };
	D d[] = { { M_GRASS, .3f, .5f, .15f, 0, 10 }, { M_DIRT, .4f, .28f, .16f, 0, 6 }, { M_SOIL, .3f, .22f, .14f, 0, 6 },
		{ M_STRATA, .45f, .42f, .38f, 0, 2 }, { M_STONE, .45f, .44f, .42f, 0, 2 }, { M_GRANITE, .55f, .54f, .5f, 0, 2 },
		{ M_LITTER, .42f, .32f, .18f, 0, 6 }, { M_NEEDLE, .35f, .25f, .15f, 0, 6 }, { M_TUFT, .35f, .6f, .2f, 1, 10 },
		{ M_FLOWER, .9f, .8f, .2f, 1, 1 }, { M_OAK, .35f, .25f, .14f, 0, 3 }, { M_OAKLEAF, .2f, .4f, .12f, .35f, 1 },
		{ M_PINEBARK, .3f, .2f, .12f, 0, 3 }, { M_PINE, .1f, .28f, .14f, .2f, 1 }, { M_BIRCH, .85f, .85f, .8f, 0, 3 },
		{ M_BIRCHLEAF, .45f, .6f, .2f, .35f, 1 }, { M_FERN, .25f, .5f, .18f, 1, 1 }, { M_BUSH, .18f, .32f, .12f, .35f, 1 } };
	for (auto &e : d)
		for (int k = 0; k < 4; k++) {
			Material m;
			float f = 1.0f - 0.06f * k;
			m.r = e.r * f; m.g = e.g * f; m.b = e.b * f; m.sway = e.sway; m.surface = e.surf;
			w.set_material(e.id + k, m);
		}
}
static FloraDef flora(FloraDef::Op op, float dens, float slope, float lo, float hi, uint16_t trunk, uint16_t leaf) {
	FloraDef f; f.op = op; f.density_per_ha = dens; f.slope_max = slope; f.scale_lo = lo; f.scale_hi = hi;
	f.trunk = trunk; f.trunk_n = 4; f.leaf = leaf; f.leaf_n = 4;
	return f;
}
static std::vector<BiomeProfile> biomes() {
	std::vector<BiomeProfile> v(3);
	BiomeProfile &m = v[0];
	m.id = "temperate_meadow"; m.temp_lo = 7; m.temp_hi = 15; m.rain_lo = .45f; m.rain_hi = .75f; m.elev_lo = 2; m.elev_hi = 120; m.weight = 3;
	m.base_m = 20; m.relief_m = 18; m.roughness = .35f; m.octaves = 4; m.warp = .25f;
	m.top = M_GRASS; m.top_n = 4; m.sub = M_DIRT; m.sub_n = 4; m.deep = M_STRATA; m.deep_n = 4; m.stone = M_STONE; m.cliff = M_STONE; m.cliff_n = 4;
	m.sub_depth = 13; m.deep_depth = 133;
	m.cover = { { M_TUFT, 4, .35f, 3 }, { M_FLOWER, 4, .04f, 2 } };
	m.flora = { flora(FloraDef::OAK, 1.2f, .3f, .9f, 1.3f, M_OAK, M_OAKLEAF), flora(FloraDef::BUSH, 40, .4f, .8f, 1.4f, M_BUSH, M_BUSH) };
	BiomeProfile &f = v[1];
	f.id = "mixed_forest"; f.temp_lo = 5; f.temp_hi = 13; f.rain_lo = .5f; f.rain_hi = .85f; f.elev_lo = 10; f.elev_hi = 300; f.weight = 3;
	f.base_m = 40; f.relief_m = 35; f.roughness = .5f; f.octaves = 4; f.warp = .35f; f.ridge = .1f;
	f.top = M_LITTER; f.top_n = 4; f.sub = M_SOIL; f.sub_n = 4; f.deep = M_STRATA; f.deep_n = 4; f.stone = M_STONE; f.cliff = M_STONE; f.cliff_n = 4;
	f.sub_depth = 24; f.deep_depth = 120;
	f.cover = { { M_TUFT, 4, .15f, 3 } };
	f.flora = { flora(FloraDef::OAK, 18, .5f, .9f, 1.3f, M_OAK, M_OAKLEAF), flora(FloraDef::BIRCH, 14, .5f, .9f, 1.2f, M_BIRCH, M_BIRCHLEAF),
		flora(FloraDef::FERN, 120, .6f, .8f, 1.2f, M_FERN, M_FERN), flora(FloraDef::STUMP, 4, .5f, .8f, 1.2f, M_OAK, M_OAK) };
	BiomeProfile &p = v[2];
	p.id = "pine_upland"; p.temp_lo = 1; p.temp_hi = 9; p.rain_lo = .4f; p.rain_hi = .8f; p.elev_lo = 200; p.elev_hi = 900; p.weight = 2;
	p.base_m = 300; p.relief_m = 160; p.roughness = .6f; p.octaves = 5; p.warp = .3f; p.ridge = .35f;
	p.top = M_NEEDLE; p.top_n = 4; p.sub = M_DIRT; p.sub_n = 4; p.deep = M_GRANITE; p.deep_n = 4; p.stone = M_GRANITE; p.cliff = M_GRANITE; p.cliff_n = 4;
	p.sub_depth = 13; p.deep_depth = 61;
	p.cover = { { M_TUFT, 4, .08f, 3 } };
	p.flora = { flora(FloraDef::PINE, 45, .7f, .8f, 1.2f, M_PINEBARK, M_PINE), flora(FloraDef::BOULDER, 8, 1, .8f, 1.3f, M_GRANITE, M_GRANITE) };
	return v;
}
static std::shared_ptr<WorldMap> make_map(uint32_t seed, float flora_mult = 1.0f) {
	auto m = std::make_shared<WorldMap>();
	m->p.seed = seed;
	m->p.flora_mult = flora_mult;
	m->biomes = biomes();
	m->build();
	return m;
}
static std::shared_ptr<MapTerrain> make_terrain(uint32_t seed, float flora_mult = 3.0f) {
	auto t = std::make_shared<MapTerrain>(make_map(seed, flora_mult));
	t->record_times = false;
	return t;
}

// ---------------------------------------------------------------- map
static void test_map() {
	printf("[map] determinism and biome coverage\n");
	auto a = make_map(7), b = make_map(7), c = make_map(8);
	printf("  seed 7 hash %016llx, again %016llx, seed 8 %016llx\n", (unsigned long long)a->hash(), (unsigned long long)b->hash(), (unsigned long long)c->hash());
	CHECK(a->hash() == b->hash(), "same seed, same map");
	CHECK(a->hash() != c->hash(), "different seed, different map");
	int cnt[3] = { 0, 0, 0 };
	for (int i = 0; i < a->p.size * a->p.size; i++) cnt[a->pick[i]]++;
	printf("  cells per biome (4 km map): meadow %d, forest %d, pine %d\n", cnt[0], cnt[1], cnt[2]);
	CHECK(cnt[0] > 0 && cnt[1] > 0 && cnt[2] > 0, "all 3 biomes on the map");
	// ground range
	MapTerrain T(a);
	int lo = 1 << 30, hi = -(1 << 30);
	for (int z = -16000; z < 16000; z += 97)
		for (int x = -16000; x < 16000; x += 97) { int g = T.ground(x, z); lo = std::min(lo, g); hi = std::max(hi, g); }
	printf("  ground range over 2 km x 2 km: %d .. %d voxels (%.1f .. %.1f m)\n", lo, hi, lo / 16.0, hi / 16.0);
	CHECK(hi + 140 < a->p.height, "ground + tallest plant fits the streamed height");
}

// ---------------------------------------------------------------- invariance
struct Result { std::vector<uint8_t> bytes; std::vector<uint8_t> sky; SectionMesh mesh; bool have_mesh = false; };
static void settle(World &w, std::map<int64_t, SectionMesh> *meshes) {
	for (int it = 0; it < 200000; it++) {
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
static bool same(const Result &a, const Result &b, const char *what, bool quiet = false) {
	bool ok = a.bytes == b.bytes && a.sky == b.sky && a.have_mesh == b.have_mesh;
	for (int k = 0; k < 3 && ok; k++) ok = a.mesh.s[k] == b.mesh.s[k];
	size_t qa = 0;
	for (int k = 0; k < 3; k++) qa += a.mesh.s[k].idx.size() / 6;
	if (!quiet || !ok) printf("  %-52s %s  (bytes %zu, quads %zu, mesh %d/%d)\n", what, ok ? "IDENTICAL" : "DIFFERENT", a.bytes.size(), qa, a.have_mesh, b.have_mesh);
	CHECK(ok, "%s", what);
	return ok;
}
static const int H_SECTIONS = 8;
static std::unique_ptr<World> mk_world(std::shared_ptr<MapTerrain> T, int R, int threads) {
	auto w = std::make_unique<World>();
	setup_mats(*w);
	w->terrain = T;
	w->height_sections = H_SECTIONS;
	w->mesh_radius = R;
	w->collision_radius = 1;
	w->start_streaming(threads);
	return w;
}
// a section column with a tree crossing its +x / +z border, near a biome edge if possible
static void find_target(const MapTerrain &T, int &TX, int &TZ, int &TY) {
	for (int r = 0; r < 4000; r++) {
		int ax = (r % 63) - 31, az = (r / 63) - 31;
		MapTerrain::Plant P;
		if (!T.plant_at(ax, az, P) || (P.op != FloraDef::OAK && P.op != FloraDef::PINE)) continue;
		int sx = floordiv(P.x, SEC), sz = floordiv(P.z, SEC);
		if (P.bx1 > (sx + 1) * SEC && P.bz1 > (sz + 1) * SEC) {
			TX = sx; TZ = sz; TY = floordiv(P.y + 40, SEC);
			printf("  target section (%d,%d,%d): op %d at (%d,%d,%d) crosses the +x and +z borders, biome %s\n", TX, TY, TZ, (int)P.op, P.x, P.y, P.z,
					T.map->biomes[T.column_biome(P.x, P.z)].id.c_str());
			return;
		}
	}
	TX = 3; TZ = -2; TY = 1;
}

static void test_invariance() {
	printf("[invariance] MapTerrain sections\n");
	auto T = make_terrain(7);
	int TX, TY, TZ;
	find_target(*T, TX, TZ, TY);
	std::map<int64_t, SectionMesh> mA, mB, mC;
	auto A = mk_world(T, 0, 8);
	A->set_focus(TX * 64 + 10, 80, TZ * 64 + 40);
	settle(*A, &mA);
	auto B = mk_world(T, 1, 8);
	B->set_focus(TX * 64 + 30, 80, TZ * 64 + 3);
	settle(*B, &mB);
	auto C = mk_world(T, 3, 1);  // one worker thread, off-centre
	C->set_focus((TX + 2) * 64, 80, (TZ - 1) * 64 + 63);
	settle(*C, &mC);
	Result rA = grab(*A, mA, TX, TY, TZ);
	CHECK(rA.have_mesh && !rA.bytes.empty(), "A produced T");
	same(rA, grab(*B, mB, TX, TY, TZ), "alone vs 3x3");
	same(rA, grab(*C, mC, TX, TY, TZ), "alone (8 threads) vs 7x7 (1 thread, off-centre)");
	int quiet_ok = 0, n = 0;
	for (int dz = 0; dz <= 1; dz++)
		for (int dx = 0; dx <= 1; dx++)
			for (int sy = 0; sy < H_SECTIONS; sy++) {
				char buf[96];
				snprintf(buf, sizeof buf, "3x3 vs 7x7 section (%d,%d,%d)", TX + dx, sy, TZ + dz);
				quiet_ok += same(grab(*B, mB, TX + dx, sy, TZ + dz), grab(*C, mC, TX + dx, sy, TZ + dz), buf, true);
				n++;
			}
	printf("  3x3 vs 7x7, 4 columns x %d sections: %d/%d IDENTICAL\n", H_SECTIONS, quiet_ok, n);
	for (int seed = 1; seed <= 3; seed++) {
		World D;
		setup_mats(D);
		D.terrain = T;
		D.height_sections = H_SECTIONS;
		D.bounded = false;
		std::mt19937 rng(seed);
		std::vector<std::pair<int, int>> colsv;
		for (int dz = -4; dz <= 4; dz++)
			for (int dx = -4; dx <= 4; dx++) colsv.push_back({ TX + dx, TZ + dz });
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
	// flora across borders: per-section generate == a brute-force reference (every plant of every anchor in the
	// 3x3 area, evaluated voxel by voxel, same precedence) over the ground-only generation
	printf("[invariance] flora and prefab stamping vs brute-force reference, 3x3 columns x %d sections\n", H_SECTIONS);
	{
		auto T2 = std::make_shared<MapTerrain>(T->map);
		T2->record_times = false;
		// a prefab that crosses section borders (a 70 x 30 x 50 stone block with an air door)
		PrefabStamp ps;
		ps.ox = TX * 64 + 40; ps.oz = TZ * 64 + 50; ps.oy = T2->ground(ps.ox, ps.oz) - 2; ps.nx = 70; ps.ny = 30; ps.nz = 50; ps.key = "test";
		ps.v.assign((size_t)ps.nx * ps.ny * ps.nz, M_STONE);
		for (int y = 2; y < 14; y++) for (int z = 20; z < 28; z++) for (int x = 0; x < ps.nx; x++) ps.v[(size_t)x + ps.nx * (z + ps.nz * y)] = 0;
		auto list = std::make_shared<std::vector<PrefabStamp>>();
		list->push_back(ps);
		T2->prefabs = list;
		auto G = std::make_shared<MapTerrain>(T->map);  // ground only
		G->record_times = false;
		G->flora = false;
		std::vector<uint16_t> buf((size_t)SEC * SEC * SEC), ref((size_t)SEC * SEC * SEC);
		int64_t diff = 0, plant_vox = 0, pref_vox = 0;
		for (int sz = TZ - 1; sz <= TZ + 1; sz++)
			for (int sx = TX - 1; sx <= TX + 1; sx++)
				for (int sy = 0; sy < H_SECTIONS; sy++) {
					T2->generate(sx, sy, sz, buf.data());
					G->generate(sx, sy, sz, ref.data());
					int X0 = sx * 64, Y0 = sy * 64, Z0 = sz * 64;
					for (int az = floordiv(Z0 - 200, ANCHOR); az <= floordiv(Z0 + 263, ANCHOR); az++)
						for (int ax = floordiv(X0 - 200, ANCHOR); ax <= floordiv(X0 + 263, ANCHOR); ax++) {
							MapTerrain::Plant P;
							if (!T2->plant_at(ax, az, P)) continue;
							for (int y = 0; y < 64; y++)
								for (int z = 0; z < 64; z++)
									for (int x = 0; x < 64; x++) {
										bool hard;
										uint16_t v = T2->plant_voxel(P, X0 + x, Y0 + y, Z0 + z, &hard);
										if (!v) continue;
										uint16_t &o = ref[(size_t)x + 64 * (z + 64 * y)];
										if (hard || o == 0) { o = v; plant_vox++; }
									}
						}
					for (int y = 0; y < 64; y++)
						for (int z = 0; z < 64; z++)
							for (int x = 0; x < 64; x++) {
								int px = X0 + x - ps.ox, py = Y0 + y - ps.oy, pz = Z0 + z - ps.oz;
								if (px < 0 || py < 0 || pz < 0 || px >= ps.nx || py >= ps.ny || pz >= ps.nz) continue;
								uint16_t v = ps.v[(size_t)px + ps.nx * (pz + ps.nz * py)];
								if (v) { ref[(size_t)x + 64 * (z + 64 * y)] = v; pref_vox++; }
							}
					for (size_t i = 0; i < buf.size(); i++) diff += buf[i] != ref[i];
				}
		printf("  plant voxels %lld, prefab voxels %lld, differing voxels %lld\n", (long long)plant_vox, (long long)pref_vox, (long long)diff);
		CHECK(plant_vox > 1000 && pref_vox > 1000, "reference actually stamps something");
		CHECK(diff == 0, "flora/prefab stamping is chunk-invariant");
	}
}

// ---------------------------------------------------------------- LOD
static std::vector<std::array<float, 3>> top_quads(const LodMesh &L) {
	std::vector<std::array<float, 3>> v;
	const MeshBuf &m = L.m;
	for (size_t q = 0; q + 3 < m.verts(); q += 4)
		if (m.nrm[q * 3 + 1] > 0.5f) {
			float x = 1e9f, z = 1e9f;
			for (int k = 0; k < 4; k++) { x = std::min(x, m.pos[(q + k) * 3]); z = std::min(z, m.pos[(q + k) * 3 + 2]); }
			v.push_back({ x, m.pos[q * 3 + 1], z });
		}
	std::sort(v.begin(), v.end());
	return v;
}
static void test_lod() {
	printf("[lod] LOD tiles\n");
	auto T = make_terrain(7);
	World w;
	setup_mats(w);
	MeshParams mp;
	// order / thread invariance
	const int X = 2, Z = -3;
	std::map<std::pair<int, int>, LodMesh> serial, par;
	for (int dz = 0; dz < 4; dz++)
		for (int dx = 0; dx < 4; dx++) build_lod_tile(*T, w.mats.data(), mp, X + dx, Z + dz, 1, true, serial[{ dx, dz }]);
	{
		std::vector<std::thread> th;
		std::mutex m;
		std::vector<std::pair<int, int>> order;
		for (int dz = 3; dz >= 0; dz--)
			for (int dx = 3; dx >= 0; dx--) order.push_back({ dx, dz });
		std::shuffle(order.begin(), order.end(), std::mt19937(5));
		for (int t = 0; t < 4; t++)
			th.emplace_back([&, t]() {
				for (size_t i = t; i < order.size(); i += 4) {
					LodMesh L;
					build_lod_tile(*T, w.mats.data(), mp, X + order[i].first, Z + order[i].second, 1, true, L);
					std::lock_guard<std::mutex> lk(m);
					par[order[i]] = std::move(L);
				}
			});
		for (auto &t : th) t.join();
	}
	int same_n = 0;
	for (auto &kv : serial) same_n += kv.second.m == par[kv.first].m;
	printf("  16 column tiles, serial vs 4 threads shuffled: %d/16 IDENTICAL\n", same_n);
	CHECK(same_n == 16, "LOD column tiles order/thread invariant");
	LodMesh chunk;
	build_lod_tile(*T, w.mats.data(), mp, X, Z, 4, true, chunk);
	auto ct = top_quads(chunk);
	std::vector<std::array<float, 3>> un;
	for (auto &kv : serial) { auto t = top_quads(kv.second); un.insert(un.end(), t.begin(), t.end()); }
	std::sort(un.begin(), un.end());
	printf("  chunk tile top faces %zu, union of its 16 column tiles %zu: %s\n", ct.size(), un.size(), ct == un ? "IDENTICAL" : "DIFFERENT");
	CHECK(ct == un, "chunk tile == column tiles (top faces)");
	// LOD top never below a full-res column it touches
	int bad = 0, n = 0;
	for (int cz = -200; cz < 200; cz += 3)
		for (int cx = -200; cx < 200; cx += 3) {
			int gx = cx * 4, gz = cz * 4, t = lod_top(*T, gx, gz);
			for (int z = gz - 1; z < gz + 5; z++)
				for (int x = gx - 1; x < gx + 5; x++) { n++; bad += t < T->ground(x, z) + 1; }
		}
	printf("  LOD top >= ground + 1 over the grown footprint: %d violations in %d columns\n", bad, n);
	CHECK(bad == 0, "lod_top bound");
	int64_t t0 = now_us();
	for (int k = 0; k < 20; k++) { LodMesh L; build_lod_tile(*T, w.mats.data(), mp, X + k, Z, 1, true, L); }
	int64_t t1 = now_us();
	for (int k = 0; k < 5; k++) { LodMesh L; build_lod_tile(*T, w.mats.data(), mp, X + 4 * k, Z + 8, 4, true, L); }
	int64_t t2 = now_us();
	printf("  build time: column tile %.2f ms, chunk tile %.2f ms; chunk quads %zu\n", (t1 - t0) / 20000.0, (t2 - t1) / 5000.0, chunk.m.idx.size() / 6);
}

// ---------------------------------------------------------------- seam
// Numeric edge check. For an LOD tile T next to a full-res column N, every voxel row along the shared plane needs
// faces (facing out of T) that cover [hN, b): hN = the full-res ground top just across the plane, b = T's LOD top.
// Coverage comes from T's own mesh (main faces + skirts). The full-res side (N's faces facing T) covers nothing
// needed because b >= hN (lod_top bound). Checked on the actual mesh buffers.
static void test_seam() {
	printf("[seam] full-res / LOD edge coverage (numeric, mesh buffers)\n");
	auto T = make_terrain(7);
	World w;
	setup_mats(w);
	int64_t rows = 0, gaps = 0, bad = 0, rows0 = 0, gaps0 = 0, bad0 = 0;
	std::mt19937 rng(3);
	int tiles = 0;
	for (int k = 0; k < 400; k++) {
		// along a 2 km line plus random tiles (all three biomes, steep pine ground included)
		int sx = k < 250 ? (k * 2) - 250 : (int)(rng() % 500) - 250, sz = k < 250 ? k - 125 : (int)(rng() % 500) - 250;
		bad += seam_check_tile(*T, w.mats.data(), sx, sz, 15, true, rows, gaps);
		bad0 += seam_check_tile(*T, w.mats.data(), sx, sz, 15, false, rows0, gaps0);
		tiles++;
	}
	printf("  skirts on : %d tiles, %lld edge rows, %lld uncovered rows (%lld voxels)\n", tiles, (long long)rows, (long long)bad, (long long)gaps);
	printf("  skirts off: %d tiles, %lld edge rows, %lld uncovered rows (%lld voxels)  <- the check sees cracks\n", tiles, (long long)rows0, (long long)bad0, (long long)gaps0);
	CHECK(bad == 0, "no cracks with skirts");
	CHECK(bad0 > 0, "the check detects cracks without skirts");
}

// Seed / flora sweep (verification finding F1, 2026-12-11): the single seed-7 flora-3x run above hid cracks that
// other seeds and the spike's default flora 1x show. Cause: flora stamped into the LOD tile's padding cells culled
// the tile's outward side faces above the skirt top min(own, neighbour). Every config must give 0 uncovered rows;
// the known bad tile (seed 7, flora 1x, column (40,20), edge -z, boulder at (2591,324,1276)) is checked by name.
static void test_seam_sweep() {
	printf("[seam_sweep] numeric edge check over seeds 1-12 x flora 1x/2x + seeds 3, 7, 424242 at flora 3x\n");
	World w;
	setup_mats(w);
	struct Cfg { uint32_t seed; float flora; };
	std::vector<Cfg> cfgs;
	for (uint32_t s = 1; s <= 12; s++) { cfgs.push_back({ s, 1.0f }); cfgs.push_back({ s, 2.0f }); }
	cfgs.push_back({ 3, 3.0f }); cfgs.push_back({ 7, 3.0f }); cfgs.push_back({ 424242, 3.0f });
	int64_t tot_rows = 0, tot_bad = 0, tot_gap = 0;
	int bad_cfgs = 0;
	struct Res { int64_t rows = 0, gaps = 0, bad = 0; };
	std::vector<Res> res(cfgs.size());
	std::atomic<size_t> next{ 0 };
	std::vector<std::thread> th;
	for (int t = 0; t < 6; t++)  // configs are independent and the check is pure
		th.emplace_back([&]() {
			for (size_t ci; (ci = next.fetch_add(1)) < cfgs.size();) {
				auto T = make_terrain(cfgs[ci].seed, cfgs[ci].flora);
				Res &r = res[ci];
				std::mt19937 rng(3);
				for (int k = 0; k < 400; k++) {
					int sx = k < 250 ? (k * 2) - 250 : (int)(rng() % 500) - 250, sz = k < 250 ? k - 125 : (int)(rng() % 500) - 250;
					r.bad += seam_check_tile(*T, w.mats.data(), sx, sz, 15, true, r.rows, r.gaps);
				}
			}
		});
	for (auto &t : th) t.join();
	for (size_t ci = 0; ci < cfgs.size(); ci++) {
		const Res &r = res[ci];
		tot_rows += r.rows; tot_bad += r.bad; tot_gap += r.gaps;
		if (r.bad) { bad_cfgs++; printf("  seed %u flora %.0fx: %lld uncovered rows (%lld voxels) of %lld\n", cfgs[ci].seed, cfgs[ci].flora, (long long)r.bad, (long long)r.gaps, (long long)r.rows); }
	}
	printf("  %zu configs x 400 tiles: %lld edge rows, %lld uncovered rows (%lld voxels), %d configs with cracks\n", cfgs.size(),
			(long long)tot_rows, (long long)tot_bad, (long long)tot_gap, bad_cfgs);
	CHECK(tot_bad == 0, "no cracks with skirts over the seed / flora sweep");
	// the named repro from the verification report
	{
		auto T = make_terrain(7, 1.0f);
		int64_t rows = 0, gaps = 0;
		int64_t bad = seam_check_tile(*T, w.mats.data(), 40, 20, 8, true, rows, gaps);
		printf("  seed 7 flora 1x tile (40,20) edge -z: %lld uncovered rows (%lld voxels) of %lld\n", (long long)bad, (long long)gaps, (long long)rows);
		CHECK(bad == 0, "F1 repro tile (40,20) -z");
	}
}

// ---------------------------------------------------------------- far
static void test_far() {
	printf("[far] far field is below the ground\n");
	auto T = make_terrain(7);
	FarParams fp;
	MeshParams mp;
	int64_t n = 0, viol = 0;
	double worst = 0, mean_gap = 0;
	int64_t t0 = now_us();
	int tiles = 0;
	for (int tz = -3; tz <= 2; tz += 1)
		for (int tx = -3; tx <= 2; tx += 1) {
			if ((tx + tz) & 1) continue;
			FarMesh F;
			build_far_tile(*T, fp, mp, tx, tz, F);
			tiles++;
			const int N = F.n;
			for (int gz = 0; gz < fp.tile; gz += 3)
				for (int gx = 0; gx < fp.tile; gx += 3) {
					int i = gx / fp.cell, k = gz / fp.cell;
					float fx = (float)(gx - i * fp.cell) / fp.cell, fz = (float)(gz - k * fp.cell) / fp.cell;
					float a = F.h[k * (N + 1) + i], b = F.h[k * (N + 1) + i + 1], c = F.h[(k + 1) * (N + 1) + i], d = F.h[(k + 1) * (N + 1) + i + 1];
					// triangles (a,b,d) and (a,d,c): split on the diagonal
					float h = fx >= fz ? a + (b - a) * fx + (d - b) * fz : a + (d - c) * fx + (c - a) * fz;
					int g = T->ground(tx * fp.tile + gx, tz * fp.tile + gz);
					n++;
					double over = h - g;  // > 0: far surface above the ground voxel's base
					if (over > 0) { viol++; worst = std::max(worst, over); }
					mean_gap += g - h;
				}
		}
	printf("  %d tiles, %lld samples: %lld above the ground (worst %.2f voxels), mean depth below %.1f voxels; %.1f ms per tile\n", tiles, (long long)n,
			(long long)viol, worst, mean_gap / n, (now_us() - t0) / 1000.0 / tiles);
	CHECK(viol == 0, "far field below ground everywhere sampled");
}

// ---------------------------------------------------------------- perf
static void perf(double km) {
	printf("[perf] per-section generation along %.1f km (1 thread): generate + brick encode + occupancy\n", km);
	auto T = make_terrain(7);
	std::vector<double> ms, ms_gen;
	std::vector<uint16_t> buf((size_t)SEC * SEC * SEC);
	int cols = (int)(km * 1000.0 * 16.0 / SEC);
	std::map<std::string, std::vector<double>> by_biome;
	for (int c = 0; c < cols; c++)
		for (int dz = -1; dz <= 1; dz++) {
			int sx = c - cols / 2, sz = (c - cols / 2) / 3 + dz;
			std::string b = T->map->biomes[T->map->biome_at(sx * 64 + 32, sz * 64 + 32)].id;
			for (int sy = 0; sy < H_SECTIONS; sy++) {
				int64_t t0 = now_us();
				T->generate(sx, sy, sz, buf.data());
				int64_t t1 = now_us();
				Section s;
				s.from_dense(buf.data());
				s.compute_occ();
				int64_t t2 = now_us();
				ms.push_back((t2 - t0) / 1000.0);
				ms_gen.push_back((t1 - t0) / 1000.0);
				by_biome[b].push_back((t2 - t0) / 1000.0);
			}
		}
	printf("  %zu sections: section gen p50 %.2f / p95 %.2f / max %.2f ms (TerrainFn alone p95 %.2f ms)\n", ms.size(), pct(ms, 50), pct(ms, 95), pct(ms, 100), pct(ms_gen, 95));
	for (auto &kv : by_biome) printf("    %-18s n %5zu  p50 %.2f  p95 %.2f  max %.2f\n", kv.first.c_str(), kv.second.size(), pct(kv.second, 50), pct(kv.second, 95), pct(kv.second, 100));
}

// ---------------------------------------------------------------- streamed, two focus points
static void stream(double km, int threads) {
	printf("[stream] %.1f km, 2 focus points, %d threads, mesh radius 10, height %d sections\n", km, threads, H_SECTIONS);
	auto T = make_terrain(7);
	T->record_times = true;
	auto w = mk_world(T, 10, threads);
	double d = 0;
	int64_t t0 = now_us();
	int frames = 0;
	std::vector<double> upd, ph[6];
	std::vector<double> tris;
	while (d < km * 1000.0) {
		int64_t f0 = now_us();
		d += 10.0 / 60.0;
		int ax = (int)(d * 16), az = (int)(d * 16 * 0.3);
		int bx = (int)(-d * 16 * 0.5), bz = (int)(d * 16);
		w->set_focus_points({ { ax, 200, az }, { bx, 200, bz } });
		w->set_actor(1, ax, 200, az);
		w->set_actor(2, bx, 200, bz);
		w->update();
		for (int k = 0; k < 6; k++) ph[k].push_back(w->prof_us[k] / 1000.0);
		Output o;
		while (w->drain(o))
			if (o.op == Output::COLLISION && o.faces && !o.faces->empty()) tris.push_back((double)(o.faces->size() / 9));
		w->process_sky(1000);
		upd.push_back((now_us() - f0) / 1000.0);
		frames++;
		int64_t el = now_us() - t0, want = (int64_t)frames * 16667;
		if (want > el) std::this_thread::sleep_for(std::chrono::microseconds(want - el));
	}
	std::map<int, std::vector<double>> per;
	std::vector<double> all;
	{
		std::lock_guard<std::mutex> lk(T->tm);
		for (auto &s : T->gen_times) { per[s.thread].push_back(s.ms); all.push_back(s.ms); }
	}
	std::vector<double> mesh(w->mesh_ms.begin(), w->mesh_ms.end());
	printf("  %d frames in %.1f s; update+drain p50 %.2f p95 %.2f p99 %.2f max %.2f ms\n", frames, (now_us() - t0) / 1e6, pct(upd, 50), pct(upd, 95), pct(upd, 99), pct(upd, 100));
	g_upd_p95 = pct(ph[3], 95);
	g_wait_p99 = std::max(pct(ph[4], 99), pct(ph[5], 99));
	const char *phn[6] = { "integrate", "evict", "schedule", "update total", "lockwait int", "lockwait evict" };
	for (int k = 0; k < 6; k++) printf("    %-13s p50 %.2f p95 %.2f p99 %.2f max %.2f ms\n", phn[k], pct(ph[k], 50), pct(ph[k], 95), pct(ph[k], 99), pct(ph[k], 100));
	printf("  collision shapes (non-empty): n %zu, triangles p50 %.0f p95 %.0f max %.0f\n", tris.size(), pct(tris, 50), pct(tris, 95), pct(tris, 100));
	printf("  section gen (TerrainFn): n %zu p50 %.2f p95 %.2f max %.2f ms\n", all.size(), pct(all, 50), pct(all, 95), pct(all, 100));
	for (auto &kv : per) printf("    worker %2d: n %6zu p50 %.2f p95 %.2f max %.2f\n", kv.first, kv.second.size(), pct(kv.second, 50), pct(kv.second, 95), pct(kv.second, 100));
	printf("  mesh jobs: n %zu p50 %.2f p95 %.2f max %.2f ms; columns generated %lld\n", mesh.size(), pct(mesh, 50), pct(mesh, 95), pct(mesh, 100), (long long)w->c_gen.load());
}

// ---------------------------------------------------------------- ground cover collision (round 2)
static void test_cover() {
	printf("[cover] ground cover is not collision (solid moss carpet, density 0.2, in the forest)\n");
	const int M_MOSS = M_COUNT;  // 4 shades, sway 0 (solid by the default rule)
	auto bl = biomes();
	bl[1].cover.push_back({ (uint16_t)M_MOSS, 4, 0.2f, 1 });
	auto map = std::make_shared<WorldMap>();
	map->p.seed = 7;
	map->biomes = bl;
	map->build();
	auto T = std::make_shared<MapTerrain>(map);
	T->record_times = false;
	World w;
	setup_mats(w);
	for (int k = 0; k < 4; k++) {
		Material m;
		m.r = .25f; m.g = .4f; m.b = .15f;
		w.set_material(M_MOSS + k, m);
	}
	w.terrain = T;
	w.height_sections = H_SECTIONS;
	w.bounded = false;
	std::vector<uint8_t> solid_on(w.solid_tab), solid_off(w.solid_tab);
	set_cover_collision(*map, w.mats.data(), solid_off.data(), false);
	std::vector<uint8_t> solid_back(w.solid_tab);
	set_cover_collision(*map, w.mats.data(), solid_back.data(), true);
	CHECK(solid_on[M_MOSS] == 1 && solid_off[M_MOSS] == 0 && solid_back[M_MOSS] == 1, "moss: solid by default, off, back on");
	CHECK(solid_off[M_LITTER] == 1 && solid_off[M_OAK] == 1 && solid_off[M_GRANITE] == 1, "ground and flora keep their solidity");
	// forest columns along a line
	int64_t tri_on = 0, tri_off = 0, cols = 0, uncovered = 0, dropped = 0, n_sec = 0;
	int found = 0;
	for (int k = 0; k < 4000 && found < 24; k++) {
		int sx = (k * 37) % 500 - 250, sz = (k * 53) % 499 - 250;
		if (map->biomes[map->biome_at(sx * SEC + 32, sz * SEC + 32)].id != "mixed_forest") continue;
		found++;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++)
				if (!w.find(sx + dx, 0, sz + dz)) w.gen_column_now(sx + dx, sz + dz);
		int g = T->ground(sx * SEC + 32, sz * SEC + 32), sy = floordiv(g, SEC);
		for (int yy = sy; yy <= std::min(sy + 1, H_SECTIONS - 1); yy++) {
			Padded P;
			w.fill_padded(sx * SEC - 1, yy * SEC - PAD_LO_Y, sz * SEC - 1, PX, PY, PZ, P);
			std::vector<float> fon, foff;
			MeshParams mp;
			collide_section(P, solid_on.data(), mp, sx, yy, sz, false, fon);
			collide_section(P, solid_off.data(), mp, sx, yy, sz, false, foff);
			tri_on += fon.size() / 9;
			tri_off += foff.size() / 9;
			n_sec++;
			// highest upward face over every column (cell centres), in voxels
			auto tops = [&](const std::vector<float> &f) {
				std::vector<float> t(SEC * SEC, -1e9f);
				for (size_t i = 0; i + 8 < f.size(); i += 9) {
					float ax = f[i] / mp.scale, ay = f[i + 1] / mp.scale, az = f[i + 2] / mp.scale;
					float bx = f[i + 3] / mp.scale, by = f[i + 4] / mp.scale, bz = f[i + 5] / mp.scale;
					float cx = f[i + 6] / mp.scale, cy = f[i + 7] / mp.scale, cz = f[i + 8] / mp.scale;
					if (std::fabs(ay - by) > 1e-3f || std::fabs(ay - cy) > 1e-3f) continue;  // not horizontal
					float nx = (bz - az) * (cx - ax) - (bx - ax) * (cz - az);  // y of (b-a) x (c-a), sign = winding
					(void)nx;
					float x0 = std::min(ax, std::min(bx, cx)), x1 = std::max(ax, std::max(bx, cx));
					float z0 = std::min(az, std::min(bz, cz)), z1 = std::max(az, std::max(bz, cz));
					for (int z = (int)std::ceil(z0 - 0.5f); z + 0.5f < z1; z++)
						for (int x = (int)std::ceil(x0 - 0.5f); x + 0.5f < x1; x++) {
							int lx = x - sx * SEC, lz = z - sz * SEC;
							if (lx < 0 || lz < 0 || lx >= SEC || lz >= SEC) continue;
							// inside the triangle (cell centre)
							float px = x + 0.5f, pz = z + 0.5f;
							float d1 = (px - bx) * (az - bz) - (ax - bx) * (pz - bz);
							float d2 = (px - cx) * (bz - cz) - (bx - cx) * (pz - cz);
							float d3 = (px - ax) * (cz - az) - (cx - ax) * (pz - az);
							bool neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0;
							if (neg && pos) continue;
							t[lz * SEC + lx] = std::max(t[lz * SEC + lx], ay);
						}
				}
				return t;
			};
			auto ton = tops(fon), toff = tops(foff);
			for (int lz = 0; lz < SEC; lz++)
				for (int lx = 0; lx < SEC; lx++) {
					int gy = T->ground(sx * SEC + lx, sz * SEC + lz) + 1;  // walk surface of the bare ground
					if (gy - 1 < yy * SEC || gy - 1 >= yy * SEC + SEC) continue;  // the top ground voxel is in another section
					// exposed ground top (nothing solid right above it with cover off): it needs an upward face
					// exactly there; covered tops (trunks, boulders) carry their own surface higher up
					int wx = sx * SEC + lx, wz = sz * SEC + lz;
					if (solid_off[P.at(wx, gy, wz)]) continue;  // P holds one row above the section
					cols++;
					if (toff[lz * SEC + lx] < gy - 0.01f) uncovered++;
					if (toff[lz * SEC + lx] < ton[lz * SEC + lx] - 0.01f) dropped++;
				}
		}
	}
	printf("  %lld forest sections: collision triangles cover solid %lld, cover not solid %lld (%.1fx fewer)\n", (long long)n_sec,
			(long long)tri_on, (long long)tri_off, tri_off ? (double)tri_on / tri_off : 0.0);
	printf("  %lld exposed ground tops: %lld without an upward collision face at the top; %lld stand lower now (moss: 1 voxel)\n",
			(long long)cols, (long long)uncovered, (long long)dropped);
	CHECK(n_sec > 20 && cols > 40000, "enough forest sampled");
	CHECK(tri_on >= 2 * tri_off, "solid cover at least doubles the collision triangles (it must be gone now)");
	CHECK(uncovered == 0, "every ground top keeps an upward collision face");
}

// ---------------------------------------------------------------- scheduler gate (round 2)
// World::update in a 0.3 km two-focus run: p95 under 3 ms and no main-thread wait on the content lock (p99 of the
// integrate / evict lock waits under 1 ms). Before round 2 both phases took the exclusive content lock and waited
// for running mesh / sky jobs: World::update p95 7-9 ms, integrate lock wait p95 ~5.5 ms.
static void test_stream_gate() {
	printf("[stream_gate] World::update cost and main-thread lock waits\n");
	stream(0.3, 6);
	printf("  World::update p95 %.2f ms (gate < 3), lock wait p99 %.2f ms (gate < 1)\n", g_upd_p95, g_wait_p99);
	CHECK(g_upd_p95 < 3.0, "World::update p95 %.2f ms", g_upd_p95);
	CHECK(g_wait_p99 < 1.0, "lock wait p99 %.2f ms", g_wait_p99);
}

// ---------------------------------------------------------------- collision fence (round 2)
// Two actors start 2 m apart and run in opposite directions at `speed`, both focus points, real-time 60 Hz frames.
// An actor advances only while every non-air section of the 3x3 columns round it has its collision output (the
// TerrainStreamer fence, without the main-thread shape build). Returns the worse actor's held-frame fraction.
struct FenceStats {
	int64_t coll_out = 0, coll_distinct = 0, gens = 0;  // measured frames only: COLLISION outputs, distinct sections
};
static double fence(double look, double speed, double secs, bool quiet = false, FenceStats *st = nullptr) {
	auto T = make_terrain(7, 1.0f);
	auto w = mk_world(T, 10, 6);
	w->collision_radius = 2;
	w->collision_lookahead_s = (float)look;
	std::set<int64_t> coll;
	std::map<int64_t, int> coll_n;  // COLLISION outputs per section (measured frames)
	bool counting = false;
	double pos[2][2] = { { 8 * 16.0, 8 * 16.0 }, { 10 * 16.0, 8 * 16.0 } };
	const double dir[2][2] = { { 0.993, 0.119 }, { -0.981, -0.196 } };  // as mode=adv: (25, 3) and (-25, -5)
	auto ready = [&](double x, double z) {
		int cx = floordiv((int)std::floor(x), SEC), cz = floordiv((int)std::floor(z), SEC);
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++)
				for (int sy = 0; sy < H_SECTIONS; sy++) {
					Section *s = w->find(cx + dx, sy, cz + dz);
					if (!s) return false;
					if (s->all_air()) continue;
					if (!coll.count(skey(cx + dx, sy, cz + dz))) return false;
				}
		return true;
	};
	auto step = [&]() {
		std::vector<std::array<int, 3>> pts;
		for (int a = 0; a < 2; a++) {
			pts.push_back({ (int)pos[a][0], 200, (int)pos[a][1] });
			w->set_actor(a + 1, (int)pos[a][0], 200, (int)pos[a][1]);
			w->set_actor_velocity(a + 1, (float)(dir[a][0] * speed * 16), 0, (float)(dir[a][1] * speed * 16));
		}
		w->set_focus_points(pts);
		w->update();
		Output o;
		while (w->drain(o)) {
			int64_t k = skey(o.sx, o.sy, o.sz);
			if (o.op == Output::COLLISION) {
				coll.insert(k);
				if (counting) coll_n[k]++;
			} else if (o.op == Output::COLLISION_OFF || o.op == Output::EVICT) coll.erase(k);
		}
	};
	// settle the start
	for (int i = 0; i < 6000; i++) {
		step();
		if (ready(pos[0][0], pos[0][1]) && ready(pos[1][0], pos[1][1]) && w->jobs_inflight() == 0) break;
		std::this_thread::sleep_for(std::chrono::milliseconds(2));
	}
	int frames = (int)(secs * 60), held[2] = { 0, 0 };
	double moved[2] = { 0, 0 };
	counting = true;
	const int64_t gen0 = w->c_gen.load();
	int64_t t0 = now_us();
	std::vector<double> upd;
	for (int f = 0; f < frames; f++) {
		int64_t f0 = now_us();
		step();
		upd.push_back((now_us() - f0) / 1000.0);
		for (int a = 0; a < 2; a++) {
			if (!ready(pos[a][0], pos[a][1])) { held[a]++; continue; }
			pos[a][0] += dir[a][0] * speed * 16 / 60.0;
			pos[a][1] += dir[a][1] * speed * 16 / 60.0;
			moved[a] += speed / 60.0;
		}
		int64_t want = (int64_t)(f + 1) * 16667, el = now_us() - t0;
		if (want > el) std::this_thread::sleep_for(std::chrono::microseconds(want - el));
	}
	double worst = std::max(held[0], held[1]) / (double)frames;
	if (st) {
		st->coll_out = st->coll_distinct = 0;
		for (auto &kv : coll_n) { st->coll_out += kv.second; st->coll_distinct++; }
		st->gens = w->c_gen.load() - gen0;
	}
	if (!quiet)
		printf("  lookahead %.2f s, %.0f m/s, %.0f s: held A %d / B %d of %d frames (%.1f%% / %.1f%%), moved %.0f / %.0f m of %.0f planned; update p95 %.2f max %.2f ms\n",
				look, speed, secs, held[0], held[1], frames, 100.0 * held[0] / frames, 100.0 * held[1] / frames, moved[0], moved[1], speed * secs,
				pct(upd, 95), pct(upd, 100));
	return worst;
}

static void test_fence_gate() {
	printf("[fence_gate] two actors apart at 25 m/s for 20 s, collision radius 2, fence radius 1\n");
	double off = fence(0.0, 25.0, 20.0);
	double on = fence(1.0, 25.0, 20.0);
	CHECK(on < 0.05, "lookahead 1 s: held frames %.1f%% must be < 5%%", on * 100);
	CHECK(off > on, "lookahead 0 (round 1) must hold more than lookahead 1 s (%.1f%% vs %.1f%%)", off * 100, on * 100);
}

// ---------------------------------------------------------------- lookahead churn (verification round 2, 8 + 9)
// 8: an actor outside every focus ring (an NPC, or any actor that is not also a focus point). Before the fix, pass
// 3a generated its collision columns and the evict pass (distance to the focus > Rg + evict_margin) dropped them on
// the next update, over and over (6.8x the generations of lookahead 0) and the actor never got collision.
// 9: fast actors (> ~40 m/s): the swept ring reached past Rm + evict_margin, where the section states were dropped
// (EVICT) and 3a rebuilt the collision on every frame. Gate: every section's collision is built about once.
static void far_actor(double look, int dist_cols, double secs, int64_t &gens, bool &ready_end, double &upd95) {
	auto T = make_terrain(7, 1.0f);
	auto w = mk_world(T, 10, 6);
	w->collision_radius = 2;
	w->collision_lookahead_s = (float)look;
	const int ax = (8 + dist_cols) * SEC + 32, az = 8 * SEC + 32;
	std::set<int64_t> coll;
	const int64_t g0 = w->c_gen.load();
	std::vector<double> upd;
	int frames = (int)(secs * 60);
	for (int f = 0; f < frames; f++) {
		int64_t f0 = now_us();
		w->set_focus(8 * SEC, 200, 8 * SEC);
		w->set_actor(1, ax, 200, az);
		w->set_actor_velocity(1, 0, 0, 0);
		w->update();
		Output o;
		while (w->drain(o)) {
			int64_t k = skey(o.sx, o.sy, o.sz);
			if (o.op == Output::COLLISION) coll.insert(k);
			else if (o.op == Output::COLLISION_OFF || o.op == Output::EVICT) coll.erase(k);
		}
		upd.push_back((now_us() - f0) / 1000.0);
		int64_t el = now_us() - f0;
		if (el < 16667) std::this_thread::sleep_for(std::chrono::microseconds(16667 - el));
	}
	gens = w->c_gen.load() - g0;
	upd95 = pct(upd, 95);
	// the 3x3 columns round the actor: generated, and every non-air section has its collision
	int cx = floordiv(ax, SEC), cz = floordiv(az, SEC);
	ready_end = true;
	for (int dz = -1; dz <= 1; dz++)
		for (int dx = -1; dx <= 1; dx++)
			for (int sy = 0; sy < H_SECTIONS; sy++) {
				Section *s = w->find(cx + dx, sy, cz + dz);
				if (!s) { ready_end = false; continue; }
				if (!s->all_air() && !coll.count(skey(cx + dx, sy, cz + dz))) ready_end = false;
			}
	printf("  far actor %d columns from the focus, lookahead %.1f s, %.0f s: %lld generations, collision round the actor %s; update p95 %.2f ms\n",
			dist_cols, look, secs, (long long)gens, ready_end ? "READY" : "MISSING", upd95);
}

static void test_churn_gate() {
	printf("[churn_gate] lookahead churn: an actor far from every focus point; fast actors near the mesh ring edge\n");
	int64_t g0 = 0, g1 = 0;
	bool r0 = false, r1 = false;
	double u0 = 0, u1 = 0;
	far_actor(0.0, 20, 8.0, g0, r0, u0);
	far_actor(1.0, 20, 8.0, g1, r1, u1);
	CHECK(g1 <= g0 + g0 / 2 + 50, "far actor: lookahead generations %lld must stay within 1.5x lookahead 0 (%lld)", (long long)g1, (long long)g0);
	CHECK(r1, "far actor: its 3x3 columns have collision with the lookahead on");
	CHECK(u1 < 3.0, "far actor: World::update p95 %.2f ms < 3", u1);
	const double speeds[4] = { 25, 45, 60, 100 };
	for (double sp : speeds) {
		FenceStats st;
		double held = fence(1.0, sp, 10.0, false, &st);
		double ratio = st.coll_distinct ? (double)st.coll_out / st.coll_distinct : 0.0;
		printf("    %.0f m/s: %lld collision outputs for %lld distinct sections (%.2f per section), %lld generations, held %.1f%%\n", sp,
				(long long)st.coll_out, (long long)st.coll_distinct, ratio, (long long)st.gens, held * 100);
		// churn (finding 9) is gated at every speed up to 60 m/s; holding is gated only at the design speed (25 m/s):
		// above ~40 m/s the moving focus rings alone need more generations per second than the pool delivers
		if (sp <= 60) CHECK(ratio <= 1.25, "%.0f m/s: collision built %.2f times per section (gate <= 1.25)", sp, ratio);
		if (sp <= 25) CHECK(held < 0.05, "%.0f m/s: held %.1f%% (gate < 5%%)", sp, held * 100);
	}
}

// ---------------------------------------------------------------- material dedupe vs cover (verification round 2, 11)
// register_material(dedupe) must not map a building material onto a non-colliding cover id, in either order
// (palette registered after or before set_cover_collision).
static void apply_cover(World &w, const WorldMap &map, bool cc) {
#ifdef PRE_FIX
	set_cover_collision(map, w.mats.data(), w.solid_tab.data(), cc);
#else
	set_cover_collision(map, w.mats.data(), w.solid_tab.data(), cc, w.mat_pinned.data());
#endif
}
static void test_matdedupe() {
	printf("[matdedupe] a building material equal to a cover material stays solid\n");
	const int M_MOSS = M_COUNT;
	auto bl = biomes();
	bl[1].cover.push_back({ (uint16_t)M_MOSS, 4, 0.2f, 1 });
	auto map = std::make_shared<WorldMap>();
	map->p.seed = 7;
	map->biomes = bl;
	map->build();
	Material moss;
	moss.r = .25f; moss.g = .4f; moss.b = .15f;
	int ok = 0;
	for (int order = 0; order < 2; order++) {
		World w;
		setup_mats(w);
		for (int k = 0; k < 4; k++) w.set_material(M_MOSS + k, moss);
		int id;
		if (order == 0) { apply_cover(w, *map, false); id = w.register_material(moss, true); }
		else { id = w.register_material(moss, true); apply_cover(w, *map, false); }
		bool solid = id > 0 && w.solid_tab[id] == 1;
		printf("  order %s: building moss -> id %d (cover ids %d..%d), solid %d; cover moss solid %d\n",
				order == 0 ? "cover first" : "palette first", id, M_MOSS, M_MOSS + 3, (int)w.solid_tab[id], (int)w.solid_tab[M_MOSS + 1]);
		CHECK(solid, "order %d: the building material must stay solid", order);
		ok += solid;
		// a plain ground material still dedupes onto the existing id (no regression for imports)
		Material g = w.mats[M_STONE];
		CHECK(w.register_material(g, true) == M_STONE, "order %d: solid materials still dedupe", order);
	}
}

int main(int argc, char **argv) {
	std::string mode = argc > 1 ? argv[1] : "all";
	int64_t t0 = now_us();
	if (mode == "map" || mode == "all") test_map();
	if (mode == "invariance" || mode == "all") test_invariance();
	if (mode == "lod" || mode == "all") test_lod();
	if (mode == "seam" || mode == "all") test_seam();
	if (mode == "seam" || mode == "seam_sweep" || mode == "all") test_seam_sweep();
	if (mode == "far" || mode == "all") test_far();
	if (mode == "cover" || mode == "all") test_cover();
	if (mode == "matdedupe" || mode == "all") test_matdedupe();
	if (mode == "stream_gate") test_stream_gate();
	if (mode == "perf") perf(argc > 2 ? atof(argv[2]) : 2.0);
	if (mode == "stream") stream(argc > 2 ? atof(argv[2]) : 2.0, argc > 3 ? atoi(argv[3]) : 6);
	if (mode == "fence") {
		printf("[fence]\n");
		fence(argc > 2 ? atof(argv[2]) : 1.0, argc > 3 ? atof(argv[3]) : 25.0, argc > 4 ? atof(argv[4]) : 20.0);
	}
	if (mode == "fence_gate") test_fence_gate();
	if (mode == "churn_gate") test_churn_gate();
	printf("%s: %d failures (%.1f s)\n", mode.c_str(), fails, (now_us() - t0) / 1e6);
	return fails ? 1 : 0;
}
