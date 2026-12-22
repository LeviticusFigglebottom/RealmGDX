#pragma once
// VoxelWorld core (M1 Track V): sparse 32^3 bricks in 64^3 sections, 16-bit global material ids, native-buffer mesher
// with VoxelVolume's exact face/AO/sky/sway semantics, sparse sky occupancy, bitmask greedy collision, section
// streaming around a focus point with threaded TerrainFn generation, and save-deltas over a procedural base.
// Engine-independent C++17 (no godot-cpp): the Godot class in ../voxel_world.cpp wraps it, and gdx/tests builds
// native tests and benches against the same code. See docs/M1_TRACK_V.md.
#include <array>
#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <cstring>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <shared_mutex>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>
#include "../thread_start.h"

namespace vw {

constexpr int SEC = 64;         // section edge (voxels)
constexpr int BRICK = 32;       // brick edge (voxels)
constexpr int CELL = 8;         // sky cell edge (voxels)
constexpr int SC = SEC / CELL;  // sky cells per section edge (8)
constexpr int SKY_REACH = 24;   // sky ray steps (cells), as VoxelVolume::sky_cell
constexpr int SKY_REACH_SEC = (SKY_REACH + SC - 1) / SC;  // 3 sections
// Padded mesher input around a section: x/z +-1 (faces, AO), y -7..+1 (sway stacking looks 6 voxels down, AO +-1).
constexpr int PAD_LO_Y = 7;
constexpr int PX = SEC + 2, PY = SEC + PAD_LO_Y + 1, PZ = SEC + 2;

struct Material {
	float r = 0.0f, g = 0.0f, b = 0.0f, a = 1.0f;
	float sway = 0.0f;
	bool glow = false;
	float surface = 0.0f;
	bool operator==(const Material &o) const {
		return r == o.r && g == o.g && b == o.b && a == o.a && sway == o.sway && glow == o.glow && surface == o.surface;
	}
};

// ---------------------------------------------------------------- bricks
struct Brick {
	enum Kind : uint8_t { UNIFORM = 0, PAL4 = 1, PAL8 = 2, DENSE = 3 };
	static constexpr int N = BRICK * BRICK * BRICK;
	Kind kind = UNIFORM;
	uint16_t value = 0;               // UNIFORM
	std::vector<uint16_t> pal;        // PAL4 (<=16), PAL8 (<=256)
	std::vector<uint8_t> packed;      // PAL4: N/2 nibbles (low nibble = even index), PAL8: N bytes
	std::vector<uint16_t> dense;      // DENSE: N
	static inline int index(int x, int y, int z) { return x + BRICK * (z + BRICK * y); }
	uint16_t get(int i) const {
		switch (kind) {
			case UNIFORM: return value;
			case PAL4: return pal[(packed[i >> 1] >> ((i & 1) * 4)) & 15];
			case PAL8: return pal[packed[i]];
			default: return dense[i];
		}
	}
	void set(int i, uint16_t v);
	void from_dense(const uint16_t *src);  // canonical encoding (smallest kind, palette ascending)
	void to_dense(uint16_t *dst) const;
	void canonicalize();
	bool is_uniform(uint16_t v) const { return kind == UNIFORM && value == v; }
	size_t heap_bytes() const { return pal.capacity() * 2 + packed.capacity() + dense.capacity() * 2; }
	void serialize(std::vector<uint8_t> &out) const;  // canonical bytes (call canonicalize first for edited bricks)
	// Decode one x-row (32 voxels) at (y, z) into dst.
	void row(int y, int z, uint16_t *dst) const;
};

// ---------------------------------------------------------------- sections
struct Section {
	int sx = 0, sy = 0, sz = 0;
	Brick b[8];                       // index bx + 2 * (bz + 2 * by)
	std::unique_ptr<uint8_t[]> occ;   // 512 sky-cell occupancies (n*255/512); null = all 0
	std::unique_ptr<uint8_t[]> sky;   // 512 baked openness values; null = all 255
	std::atomic<bool> sky_valid{ false };
	uint32_t edit_serial = 0;         // bumped by every edit (main thread)
	static inline int cell(int cx, int cy, int cz) { return (cy * SC + cz) * SC + cx; }
	uint16_t get(int lx, int ly, int lz) const {
		return b[(lx >> 5) + 2 * ((lz >> 5) + 2 * (ly >> 5))].get(Brick::index(lx & 31, ly & 31, lz & 31));
	}
	void set(int lx, int ly, int lz, uint16_t v) {
		b[(lx >> 5) + 2 * ((lz >> 5) + 2 * (ly >> 5))].set(Brick::index(lx & 31, ly & 31, lz & 31), v);
	}
	bool all_air() const {
		for (const Brick &k : b)
			if (!k.is_uniform(0)) return false;
		return true;
	}
	void from_dense(const uint16_t *src);  // src 64^3, index x + 64 * (z + 64 * y)
	void to_dense(uint16_t *dst) const;
	void compute_occ();
	uint8_t count_cell_occ(int cx, int cy, int cz) const;
	uint8_t occ_at(int c) const { return occ ? occ[c] : 0; }
	uint8_t sky_at(int c) const { return sky ? sky[c] : 255; }
	size_t heap_bytes() const;
	void serialize(std::vector<uint8_t> &out);  // canonical voxel bytes (bricks)
};

inline int64_t skey(int sx, int sy, int sz) {
	return ((int64_t)(sx & 0x1FFFFF) << 42) | ((int64_t)(sz & 0x1FFFFF) << 21) | (int64_t)(sy & 0x1FFFFF);
}
inline int64_t ckey(int sx, int sz) { return (int64_t)(((uint64_t)(uint32_t)sx << 32) | (uint32_t)sz); }
inline int ckey_x(int64_t k) { return (int32_t)(uint32_t)((uint64_t)k >> 32); }
inline int ckey_z(int64_t k) { return (int32_t)(uint32_t)k; }
inline int floordiv(int a, int b) { return (a >= 0) ? a / b : -((-a + b - 1) / b); }

// ---------------------------------------------------------------- native mesh buffers
struct MeshBuf {
	std::vector<float> pos, nrm, col, uv, uv2;  // 3, 3, 4, 2, 2 floats per vertex
	std::vector<int32_t> idx;
	size_t verts() const { return pos.size() / 3; }
	void clear() { pos.clear(); nrm.clear(); col.clear(); uv.clear(); uv2.clear(); idx.clear(); }
	void reserve_quads(size_t q) {
		pos.reserve(q * 12); nrm.reserve(q * 12); col.reserve(q * 16); uv.reserve(q * 8); uv2.reserve(q * 8); idx.reserve(q * 6);
	}
	bool operator==(const MeshBuf &o) const { return pos == o.pos && nrm == o.nrm && col == o.col && uv == o.uv && uv2 == o.uv2 && idx == o.idx; }
};
struct SectionMesh { MeshBuf s[3]; bool empty() const { return s[0].pos.empty() && s[1].pos.empty() && s[2].pos.empty(); } };

// Dense padded copy of a box of the world (voxels outside any section are 0).
struct Padded {
	int ox = 0, oy = 0, oz = 0, nx = 0, ny = 0, nz = 0;
	std::vector<uint16_t> v;
	inline uint16_t at(int x, int y, int z) const { return v[((size_t)(y - oy) * nz + (z - oz)) * nx + (x - ox)]; }
};
// Window of baked sky values in global cell coordinates, already clamped like VoxelVolume::sample_sky.
struct SkyWindow {
	int ox = 0, oy = 0, oz = 0, nx = 0, ny = 0, nz = 0;
	std::vector<uint8_t> v;
	bool enabled = true;
	inline uint8_t at(int x, int y, int z) const { return v[((size_t)(y - oy) * nz + (z - oz)) * nx + (x - ox)]; }
};

struct MeshParams { float scale = 1.0f / 16.0f; float off[3] = { 0, 0, 0 }; };

// The mesher: VoxelVolume::mesh_region's exact semantics over the padded box [x0,x1) x [y0,y1) x [z0,z1) (global).
void mesh_box(const Padded &P, const SkyWindow &S, const Material *mats, const MeshParams &mp, int x0, int x1, int y0, int y1, int z0, int z1, SectionMesh &out);
// Bitmask greedy collision for one section (P must be the section's padded copy). ccw_outside = the legacy
// VoxelVolume winding; false (default) = clockwise seen from outside, i.e. Godot's front-face convention.
void collide_section(const Padded &P, const uint8_t *solid_tab, const MeshParams &mp, int sx, int sy, int sz, bool ccw_outside, std::vector<float> &out);

// ---------------------------------------------------------------- terrain
struct TerrainFn {
	virtual ~TerrainFn() {}
	// Fill one 64^3 section (index x + 64 * (z + 64 * y)) at section coords. Called on worker threads: must be pure.
	virtual void generate(int sx, int sy, int sz, uint16_t *out) const = 0;
};
// Simple heightfield: fbm hills, grass/dirt/stone, sparse sway tufts. Materials are global ids.
struct HeightfieldTerrain : TerrainFn {
	int seed = 1;
	float base = 96.0f, amp = 96.0f, period = 512.0f;
	uint16_t grass = 1, dirt = 2, stone = 3, tuft = 4;
	uint16_t grass_n = 1, dirt_n = 1, stone_n = 1, tuft_n = 1;  // consecutive shade ids per layer (hash-picked)
	float tuft_rate = 0.04f;
	// Builder-like structures that cross section borders: stone walls with a doorway and a glow cap, anchored on a
	// 48-voxel grid (probability wall_rate per anchor), up to 44 voxels long and 22 tall. Each section scans the
	// anchors whose box overlaps it, so generation stays pure (no writes into neighbours).
	float wall_rate = 0.0f;
	uint16_t wall = 3, wall_glow = 3;
	struct WallBox { int x0, y0, z0, x1, y1, z1, door_lo, door_hi; bool along_x; };
	bool wall_at(int ax, int az, WallBox &b) const;
	void column(int gx, int gz, int &h, int &tuft_h) const;
	void generate(int sx, int sy, int sz, uint16_t *out) const override;
};
float hash3(int x, int y, int z);
float value_noise(float x, float z, int seed);
float fbm(float x, float z, int seed, int octaves = 4);

// ---------------------------------------------------------------- thread pool (priority = lower first)
class Pool {
public:
	explicit Pool(int n);
	~Pool();
	void push(int64_t prio, std::function<void()> fn);
	int threads() const { return crew.size(); }
	size_t pending();
private:
	struct Job { int64_t prio; uint64_t seq; std::function<void()> fn; };
	realm::Crew crew;
	std::mutex m;
	std::condition_variable cv;
	std::vector<Job> q;  // heap
	uint64_t seq = 0;
	bool stop = false;
};

// ---------------------------------------------------------------- world
struct Output {  // results for the engine side, drained on the main thread
	enum Op : uint8_t { MESH = 0, COLLISION = 1, EVICT = 2, COLLISION_OFF = 3 };
	Op op;
	int sx, sy, sz;
	std::shared_ptr<SectionMesh> mesh;
	std::shared_ptr<std::vector<float>> faces;
};

struct Stats {
	int64_t sections = 0, columns = 0, bricks[4] = { 0, 0, 0, 0 }, sky_arrays = 0, occ_arrays = 0;
	int64_t voxel_bytes = 0, section_bytes = 0, delta_entries = 0;
};

class World {
public:
	World();
	~World();

	// ---- configuration
	int height_sections = 4;           // vertical extent (sections) in streaming mode
	bool bounded = true;               // true: bounds below (imports); false: infinite x/z, y in [0, height)
	int bmin[3] = { 0, 0, 0 }, bmax[3] = { 0, 0, 0 };  // voxel bounds (bounded mode)
	MeshParams mp;
	bool legacy_winding = false;       // collision winding (see collide_section)

	// ---- materials (16-bit global ids; id 0 = air)
	std::vector<Material> mats;        // 65536
	std::vector<uint8_t> solid_tab;    // 65536: id != 0 && sway <= 0 (collision solidity)
	// 65536: 1 = handed out by register_material (a volume palette, e.g. a building). sm::set_cover_collision never
	// makes a pinned id non-solid, so a building material equal to a cover material keeps colliding in either order.
	std::vector<uint8_t> mat_pinned;
	int next_mat = 1;
	void set_material(int id, const Material &m);
	// Returns the global id. dedupe: reuse an equal material only if its collision solidity is the default one for
	// m (a non-colliding cover id is never reused for a solid material).
	int register_material(const Material &m, bool dedupe);

	// ---- storage. Section CONTENT is guarded by mtx: shared for worker reads, exclusive for main-thread edits.
	// The map STRUCTURE (insert / erase) is guarded by map_mtx, held only for single lookups, so streaming
	// integration and eviction never wait for a running mesh / sky job (round 2: the exclusive mtx wait was most of
	// the main-thread update cost). Evicted sections are freed only after every job that could still hold a pointer
	// to them has finished (ReadGuard epochs, see update()).
	mutable std::shared_mutex mtx;
	mutable std::shared_mutex map_mtx;
	std::unordered_map<int64_t, std::shared_ptr<Section>> secs;
	Section *find(int sx, int sy, int sz) const {
		std::shared_lock<std::shared_mutex> lk(map_mtx);
		auto it = secs.find(skey(sx, sy, sz));
		return it == secs.end() ? nullptr : it->second.get();
	}
	// A worker's read of section content: shared content lock + registration in the current reclaim epoch.
	struct ReadGuard {
		const World &w;
		int g = 0;
		std::shared_lock<std::shared_mutex> lk;
		explicit ReadGuard(const World &w_) : w(w_), lk(w_.mtx) {
			for (;;) {
				g = w.rgen.load();
				w.rc(g).fetch_add(1);
				if (w.rgen.load() == g) break;
				w.rc(g).fetch_sub(1);
			}
		}
		~ReadGuard() { w.rc(g).fetch_sub(1); }
	};
	Section *ensure(int sx, int sy, int sz);  // exclusive lock held by caller
	uint16_t get_voxel(int x, int y, int z) const;  // no lock (main thread)
	void fill_padded(int ox, int oy, int oz, int nx, int ny, int nz, Padded &P) const;  // shared lock held by caller

	// ---- import (parity path): copy bytes from a dense volume (u8 ids remapped through map[256])
	void import_dense_u8(const uint8_t *vox, int sx, int sy, int sz, const int org[3], const int *map);

	// ---- sky
	int sky_gy() const;                 // sky grid height (cells)
	void sky_clamp(int &cx, int &cy, int &cz) const;
	void bake_section_sky(Section &s) const;  // own 512 cells from the occ of everything within reach (shared lock)
	void fill_sky_window(int cx0, int cy0, int cz0, int n0, int n1, int n2, SkyWindow &W) const;
	uint8_t sky_cell_value(int cx, int cy, int cz) const;  // recompute one cell from current occ
	void bake_all_sky(int threads);     // bounded/imported worlds: every section

	// ---- meshing
	void mesh_section(int sx, int sy, int sz, SectionMesh &out) const;  // takes the shared lock
	void mesh_columns_like_volume(int x0, int x1, int z0, int z1, SectionMesh &out) const;  // VoxelVolume::build_mesh order
	void collision_section(int sx, int sy, int sz, std::vector<float> &out) const;

	// ---- edits and deltas (main thread)
	std::map<int64_t, std::map<uint32_t, uint16_t>> deltas;  // per section key: section index -> material
	// Sky on change: when a cell's occupancy byte changes, only cells whose 16 rays can step through it are
	// queued (the ray footprint, ~0.4k cells instead of the 49x49x25 box), then recomputed time-sliced.
	std::deque<std::array<int, 3>> sky_queue;
	std::unordered_set<int64_t> sky_queued;
	bool sky_busy() const { return !sky_queue.empty(); }
	void queue_sky_from(int cx, int cy, int cz);
	void set_voxel(int x, int y, int z, uint16_t v, bool record = true);
	int process_sky(int64_t budget_usec);  // returns cells recomputed; remeshes sections whose sky changed
	std::vector<uint8_t> save_deltas() const;
	bool load_deltas(const uint8_t *p, size_t n);
	// Apply a section's edit log; cells whose occupancy changed vs the base are appended to changed (if given).
	void apply_deltas(Section &s, std::vector<std::array<int, 3>> *changed = nullptr) const;
	// An occupancy byte changed at global sky cell (cx, cy, cz): queue the cells whose rays can see it and
	// invalidate in-flight sky bakes of every column within ray reach (their result may predate the change).
	void occ_changed(int cx, int cy, int cz);

	// ---- streaming
	std::shared_ptr<TerrainFn> terrain;
	int mesh_radius = 8;                // sections (columns) around focus that get meshes
	int collision_radius = 1;           // sections (columns) around each actor that get collision
	int evict_margin = 2;
	int max_inflight = 64;
	void start_streaming(int threads);
	void set_focus(int vx, int vy, int vz) { focus[0] = vx; focus[1] = vy; focus[2] = vz; extra_focus.clear(); }
	// Focus SET (MULTIPLAYER_READY rule 5): the first point is the focus, the rest are extra. A column's distance is
	// its distance to the nearest point; scheduling walks the rings of all points nearest-first. One point is the
	// single-focus behaviour exactly.
	void set_focus_points(const std::vector<std::array<int, 3>> &pts) {
		if (pts.empty()) return;
		focus[0] = pts[0][0]; focus[1] = pts[0][1]; focus[2] = pts[0][2];
		extra_focus.assign(pts.begin() + 1, pts.end());
	}
	size_t focus_count() const { return 1 + extra_focus.size(); }
	void set_actor(int id, int vx, int vy, int vz);
	// Actor velocity in voxels per second (default 0). With collision_lookahead_s > 0 every actor's collision ring
	// is swept along its velocity for that many seconds, and that ring is scheduled FIRST (ahead of every mesh,
	// sky and ring-generation job, without the sky dependency a mesh needs): collision for the ground ahead of the
	// motion exists before the actor gets there (round 2, fence movement cost). 0 = round-1 behaviour exactly.
	void set_actor_velocity(int id, float vx, float vy, float vz);
	float collision_lookahead_s = 0.0f;
	void remove_actor(int id);
	void update();                      // main thread: integrate results, schedule jobs, evict
	bool drain(Output &o);              // main thread: next output (meshes ready for upload, evictions...)
	size_t outputs_pending();
	int jobs_inflight() const { return inflight.load(); }
	bool idle() const;
	void mark_dirty(int sx, int sy, int sz);  // remesh request
	// synchronous building blocks (tests, tools): same code paths as the jobs
	void gen_column_now(int sx, int sz);
	bool bake_column_sky_now(int sx, int sz);
	Stats stats() const;

	// counters (perf)
	std::atomic<int64_t> c_gen{ 0 }, c_mesh{ 0 }, c_sky{ 0 }, c_coll{ 0 };
	std::atomic<int64_t> t_gen_us{ 0 }, t_mesh_us{ 0 }, t_sky_us{ 0 }, t_coll_us{ 0 };
	std::vector<float> mesh_ms;         // per mesh job (worker time incl. copy), main thread only
	int64_t prof_us[6] = { 0, 0, 0, 0, 0, 0 };  // last update(): integrate, evict, schedule, total, lock waits (integrate, evict)
	size_t grave_size() const { return grave_new.size() + grave_old.size(); }
	std::mutex mesh_ms_m;

private:
	int focus[3] = { 0, 0, 0 };
	std::vector<std::array<int, 3>> extra_focus;
	// reclaim epochs for evicted sections (ReadGuard)
	mutable std::atomic<int> rgen{ 0 }, rc0{ 0 }, rc1{ 0 };
	std::atomic<int> &rc(int g) const { return g ? rc1 : rc0; }
	std::vector<std::shared_ptr<Section>> grave_new, grave_old;
	void reclaim();
	std::map<int, std::array<int, 3>> actors;
	std::map<int, std::array<float, 3>> actor_vel;
	// collision rings of this update: want (actor box swept along the velocity) and keep (want + a one-column margin
	// round the current box, so a column does not flip on and off at the edge)
	std::unordered_map<int64_t, int> coll_want;  // column -> priority (Chebyshev columns from the actor, swept)
	std::unordered_set<int64_t> coll_keep;
	void build_collision_rings();
	void push_gen(int sx, int sz, int64_t prio);
	void push_sec(int sx, int sy, int sz, int64_t prio, bool do_mesh, bool do_coll);
	std::unique_ptr<Pool> pool;
	std::atomic<int> inflight{ 0 };
	// state: 0 none, 1 queued, 2 ready. occ_serial: re-stamped (from occ_ctr) when the column is queued for generation
	// and whenever an occupancy change lands within sky reach; sky_job: stamp of the sky bake in flight.
	// gen_claim / gen_prio: a queued generation can be re-pushed at a higher priority (the collision pass); the first
	// copy to start claims it and the others return at once.
	struct ColState {
		uint8_t state = 0; bool sky_q = false, sky_ok = false, has_sst = false, mesh_all_done = false, any_coll = false; uint32_t occ_serial = 0, sky_job = 0;
		int64_t gen_prio = 0; std::shared_ptr<std::atomic<bool>> gen_claim;
	};
	uint32_t occ_ctr = 0;
	std::vector<std::array<int, 3>> ring;  // (dx, dz, d2) sorted, per World (was a function static)
	int ring_r = -1;
	std::unordered_set<int64_t> visited_cols;  // reused per update() to avoid heap churn / rehashes
	std::unordered_map<int64_t, ColState> cols;
	struct SecState { uint8_t mesh = 0; uint8_t coll = 0; bool has_coll = false; uint32_t serial = 0; };  // mesh/coll: 0 needed, 1 queued, 2 done; has_coll: engine holds a shape
	std::unordered_map<int64_t, SecState> sst;
	std::mutex res_m;
	struct GenRes { int sx, sz; std::vector<std::shared_ptr<Section>> secs; };
	struct SkyRes { int sx, sz; bool ok; uint32_t job, occ_serial; };
	struct MeshRes { int sx, sy, sz; uint32_t serial; bool ok; bool coll; std::shared_ptr<SectionMesh> mesh; std::shared_ptr<std::vector<float>> faces; };
	std::vector<GenRes> gen_res;
	std::vector<SkyRes> sky_res;
	std::vector<MeshRes> mesh_res;
	std::deque<Output> out_q;
	bool want_collision(int sx, int sz) const;
	bool keep_collision(int sx, int sz) const;
	void evict_column(int sx, int sz);
};

}  // namespace vw
