#pragma once
// Voxel navigation core (M3 Track NAV, docs/NAV.md). Engine-independent C++17 (no godot-cpp): the Godot class in
// voxel_nav.cpp wraps it, and gdx/tests/nav_tests.cpp gates it natively.
//
// The graph: a node is a capsule-centre stand (x, y, z) -- walkable floor voxel at y - 1, the agent's capsule clear
// above it (docs/SCALE.md §0, aligned with walkability.gd's 69-column disc + physics safe_margin pinch check +
// walk_rule.gd rounded-bottom continuous-ramp support). A column holds one stand per stacked floor. Edges join
// 8-neighbour columns (step <= agent.step up with H1 step-up headroom, <= max_drop down, no corner cutting, and the
// walk_rule going rule both uphill and downhill). Each stand carries wall-clearance distance (0..3) so A* centres
// routes along stairs, doorways, and halls instead of scraping walls. Explicit links: stairs, validated ladders
// (full capsule shaft + top landing sweep + door gating), and dynamic doors (OPEN / CLOSED / LOCKED, zero rebuild).
//
// Storage: 16 x 16 column tiles over a bounded region; incremental rebuild_box / update_from is atomic under a single
// writer-preferring exclusive lock and produces byte-identical graphs to full builds. All public query methods acquire
// a shared lock and use per-graph pooled scratch: no singletons, no thread_local state, thread-safe and deterministic.
#include <array>
#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <functional>
#include <memory>
#include <mutex>
#include <shared_mutex>
#include <string>
#include <vector>

namespace nav {

constexpr int TS = 16;          // tile edge (columns; power of two)
constexpr uint8_t NONE8 = 0xFF;
constexpr uint16_t NONE16 = 0xFFFF;
constexpr uint32_t NONE32 = 0xFFFFFFFFu;
constexpr int SLOPE_LIFT = 8;   // walk_rule.gd LIFT: max rounded-bottom lift above own column on a slope

// Wall-clearance A* penalty indexed by stand clearance clr in 0..3 (0 = touching wall, 3 = >=3 vox clear).
constexpr int CLR_PEN[4] = { 10, 4, 1, 0 };

// The 8 directions, fixed order (determinism): E W S N, then the diagonals.
constexpr int DX[8] = { 1, -1, 0, 0, 1, 1, -1, -1 };
constexpr int DZ[8] = { 0, 0, 1, -1, 1, -1, 1, -1 };
int dir_of(int dx, int dz);  // -1 if not a unit step

struct Box {  // half-open voxel box [x0, x1) x [y0, y1) x [z0, z1)
	int x0 = 0, y0 = 0, z0 = 0, x1 = 0, y1 = 0, z1 = 0;
	bool empty() const { return x1 <= x0 || y1 <= y0 || z1 <= z0; }
	bool contains(int x, int y, int z) const { return x >= x0 && x < x1 && y >= y0 && y < y1 && z >= z0 && z < z1; }
	bool overlaps(const Box &o) const { return !empty() && !o.empty() && x0 < o.x1 && o.x0 < x1 && y0 < o.y1 && o.y0 < y1 && z0 < o.z1 && o.z0 < z1; }
	Box grown(int h, int v) const { return { x0 - h, y0 - v, z0 - h, x1 + h, y1 + v, z1 + h }; }
	Box clipped(const Box &o) const;
};

// The agent's body (one graph per body size). Defaults: the player's capsule (SCALE.md §0, RigActor, walk_rule.gd).
struct Body {
	float radius = 4.5f;   // capsule radius (voxels)
	int height = 26;       // standing height
	int step = 4;          // step-up without a jump
	int max_drop = 4;      // largest walk-off drop (one-way edge if > step)
	float slope = 1.1f;    // walk_rule SLOPE: sustained rise per voxel of going after a step
	int look = 6;          // walk_rule LOOK: cells checked ahead along an uphill/downhill move
	float margin = 0.16f;  // physics safe_margin (voxels; RigActor safe_margin=0.01 m = 0.16 vox)
};

// What one agent may do on a query (doors, ladders). Cheap to copy; one per agent.
struct Caps {
	bool open_doors = true;
	bool climb = true;
	std::vector<int> keys;       // door keys held (door.key != 0 must be listed to pass a LOCKED door)
	int door_cost = 40;          // extra cost entering a CLOSED/keyed door (clamped >= 0)
	int max_expand = 4000000;    // A* node budget (clamped >= 0)
	bool smooth = true;
};

enum DoorState : uint8_t { OPEN = 0, CLOSED = 1, LOCKED = 2 };
enum LinkKind : uint8_t { LK_STAIR = 1, LK_LADDER = 2, LK_DOOR = 3 };

// SolidFn voxel byte flags:
//   bit 0 (1): collision-solid (blocks capsule)
//   bit 1 (2): non-walkable surface (cannot generate a stand on top of it, e.g. beds/pallets/water/fire)
constexpr uint8_t VOX_SOLID = 1;
constexpr uint8_t VOX_NOSTAND = 2;

struct Door { int id = 0; Box box; uint8_t state = OPEN; int key = 0; bool alive = false; };
struct Stair { int id = 0; Box box; bool alive = false; };
struct Ladder { int id = 0; int bx = 0, by = 0, bz = 0, tx = 0, ty = 0, tz = 0; bool alive = false; bool valid = false; uint32_t nb = NONE32, nt = NONE32; std::string why; };

struct PathLink { uint8_t kind = 0; int id = 0; int from = 0, to = 0; };  // indices into the (smoothed) points
struct PathResult {
	bool ok = false;           // reached the goal
	bool partial = false;      // !ok: the points lead to the reachable stand nearest the goal
	std::string why;           // failure reason
	std::vector<std::array<int, 3>> raw;      // stand cells (x, y, z), start..goal
	std::vector<std::array<int, 3>> cells;    // smoothed waypoints (subset of raw, same ends)
	std::vector<PathLink> links;              // over `cells`
	std::vector<PathLink> raw_links;          // over `raw`
	int64_t cost = 0;
	int expanded = 0;
};

struct Stats { int64_t nodes = 0, edges = 0, tiles = 0, columns = 0, ladders_valid = 0; double build_ms = 0; };

// Voxel source: fill `out` (VOX_SOLID | optional VOX_NOSTAND per voxel) for the box, index x + nx * (z + nz * y).
using SolidFn = std::function<void(const Box &b, std::vector<uint8_t> &out)>;

class Graph {
public:
	Body body;
	std::atomic<int> fault{ 0 };   // fault injection for negative controls (docs/NAV.md); 0 in production

	// ---- region and voxels (exclusive lock)
	void init(const Box &region, const Body &b);                 // empty region (all air)
	Box region() const { SharedGuard lk(*this); return reg; }
	void load(const SolidFn &src, const Box &b);                  // copy solidity/nostand of b (no rebuild)
	void set_solid(int x, int y, int z, bool s);                  // raw voxel edit (no rebuild; call rebuild_box)
	void set_nostand(int x, int y, int z, bool ns);               // mark voxel as non-walkable surface (call rebuild_box)
	void add_no_stand_box(const Box &b, int threads = 1);         // mark solid voxels in b non-walkable + rebuild
	bool raw_solid(int x, int y, int z) const;                    // the source voxels (thread-safe)
	bool solid(int x, int y, int z) const;                        // effective (doors open; y < reg.y0 solid; thread-safe)
	bool capsule_clear(float px, float py, float pz) const;       // continuous capsule test (thread-safe)
	// Continuous stand point inside [x, x+1] x [z, z+1]: (x+0.5, z+0.5) if clear, else slight nudge away from corners.
	void stand_point(int x, int y, int z, float &ox, float &oz) const;
	void stand_points(const std::vector<std::array<int, 3>> &cells, std::vector<std::array<float, 3>> &out) const;

	// ---- build (exclusive lock; update_from is atomic across load + rebuild)
	void build_all(int threads = 1);
	void rebuild_box(const Box &dirty, int threads = 1);          // after voxel edits inside `dirty`
	void update_from(const SolidFn &src, const Box &dirty, int threads = 1);

	// ---- links (each rebuilds what it changes atomically under exclusive lock)
	void add_door(int id, const Box &b, uint8_t state, int key);
	bool set_door_state(int id, uint8_t state);                    // no rebuild; returns false if absent or state invalid
	int door_state(int id) const;
	void remove_door(int id);
	int remove_doors_in_box(const Box &b, int threads = 1);        // remove all doors overlapping b + rebuild
	void add_stair(int id, const Box &b);
	void remove_stair(int id);
	void add_ladder(int id, int bx, int by, int bz, int tx, int ty, int tz);
	void remove_ladder(int id);
	bool get_ladder(int id, Ladder &out) const;
	std::vector<Door> doors() const;
	std::vector<Stair> stairs() const;
	std::vector<Ladder> ladders() const;

	// ---- queries (ALL thread-safe; writer-preferring shared lock)
	PathResult find_path(float fx, float fy, float fz, float tx, float ty, float tz, const Caps &caps) const;
	// Nearest stand to a point with wall-separation check: same column within +-snap_y, else nearest unoccluded stand.
	uint32_t nearest_node(float x, float y, float z, int snap_r = 6, int snap_y = 8) const;
	std::vector<uint32_t> flood(uint32_t start, const Caps &caps) const;   // reachable node ids, sorted
	std::vector<std::array<int, 3>> flood_points(float fx, float fy, float fz, const Caps &caps, int snap_r = 6, int snap_y = 8) const;
	bool node_pos(uint32_t n, int &x, int &y, int &z) const;
	uint32_t node_at(int x, int y, int z) const;                 // exact stand or NONE32
	bool is_stand(int x, int y, int z) const { return node_at(x, y, z) != NONE32; }
	uint16_t node_door(uint32_t n) const;                        // door slot or NONE16
	uint16_t node_stair(uint32_t n) const;
	uint8_t node_clearance(uint32_t n) const;                    // 0..3 wall clearance
	uint8_t node_edge(uint32_t n, int dir) const;                // layer in the neighbour column or NONE8
	uint32_t neighbour(uint32_t n, int dir) const;               // node id or NONE32
	void out_edges(uint32_t n, const Caps &caps, std::vector<std::pair<uint32_t, int>> &out) const;  // (node, cost)
	int64_t node_count() const;
	Stats stats() const;
	uint64_t hash() const;                                       // canonical graph bytes (determinism gates)
	std::vector<uint8_t> serialize() const;
	// Exact segment test the smoother uses (DDA run + 3D vertical fidelity + swept capsule clearance).
	bool segment_ok(uint32_t a, uint32_t b, const Caps &caps) const;

	mutable std::shared_mutex mtx;   // guarded by writer-preferring SharedGuard / UniqueGuard

	// Stand disc: (dx, dz) with dx^2 + dz^2 <= radius^2 (69 columns for R=4.5, matching walkability.gd & CottageInterior)
	std::vector<std::array<int, 2>> disc;
	std::vector<float> disc_sag;     // capsule hemisphere sag R - sqrt(R^2 - d^2) per disc offset

	struct Nb { uint32_t n; int cost; int x, y, z; };
	void expand(uint32_t n, int x, int y, int z, const Caps &caps, std::vector<Nb> &out) const;

private:
	// Fair writer-preferring locking around std::shared_mutex: zero reader-reader contention when idle, zero writer starvation.
	mutable std::mutex gate_mtx;
	mutable std::condition_variable gate_cv;
	mutable std::atomic<int> writers_waiting{ 0 };

	struct SharedGuard {
		const Graph &G;
		std::shared_lock<std::shared_mutex> lk;
		explicit SharedGuard(const Graph &g) : G(g) {
			if (G.writers_waiting.load(std::memory_order_acquire) > 0) {
				std::unique_lock<std::mutex> gl(G.gate_mtx);
				G.gate_cv.wait(gl, [&]() { return G.writers_waiting.load(std::memory_order_acquire) == 0; });
			}
			lk = std::shared_lock<std::shared_mutex>(G.mtx);
		}
	};
	struct UniqueGuard {
		const Graph &G;
		std::unique_lock<std::shared_mutex> lk;
		explicit UniqueGuard(const Graph &g) : G(g) {
			{
				std::lock_guard<std::mutex> gl(G.gate_mtx);
				G.writers_waiting.fetch_add(1, std::memory_order_release);
			}
			lk = std::unique_lock<std::shared_mutex>(G.mtx);
		}
		~UniqueGuard() {
			lk.unlock();
			{
				std::lock_guard<std::mutex> gl(G.gate_mtx);
				G.writers_waiting.fetch_sub(1, std::memory_order_release);
			}
			G.gate_cv.notify_all();
		}
	};

	Box reg;
	int nx = 0, ny = 0, nz = 0, wpc = 0, ntx = 0, ntz = 0;
	int pinch_r = 0;                 // > 0 when opposing walls at +-pinch_r violate 2*(R + margin)
	int pinch_y_off = 0;             // analytical lower-hemisphere + step_up clearance height at half-gap (pinch_r - 0.5)
	std::vector<uint64_t> raw, eff, nostand;   // column-major bits: column c = (z * nx + x)
	struct Tile {
		std::vector<uint16_t> cs;      // TS*TS + 1 column starts
		std::vector<int16_t> y;        // per node, region-relative
		std::vector<uint8_t> nb;       // per node x 8
		std::vector<uint16_t> door, stair;
		std::vector<uint8_t> clr;      // per node wall clearance (0..3)
		std::vector<uint8_t> lift;     // per node rounded-bottom rest lift in quarter-voxels (0..255)
	};
	std::vector<Tile> tiles;
	std::vector<uint32_t> base;        // dense id of each tile's first node
	uint32_t total = 0;
	std::vector<Door> door_v;
	std::vector<Stair> stair_v;
	std::vector<Ladder> ladder_v;
	std::vector<std::array<uint32_t, 3>> ladder_edges;  // (from, to, ladder slot), sorted
	uint64_t version = 0;
	double last_build_ms = 0.0;

	struct HeapE {
		uint64_t fh;          // (min(f, UINT32_MAX) << 32) | min(h, UINT32_MAX) for branchless (f, h) compare
		uint32_t n;
		int x, y, z;
	};
	struct NodeState {
		uint32_t stamp = 0;   // bits 1..31 = search id (cur), bit 0 = closed
		uint32_t par = NONE32;
		int64_t g = 0;
	};
	struct Scratch {
		std::vector<NodeState> ns;
		std::vector<HeapE> heap;
		uint32_t cur = 0;
		void prep(uint32_t n) {
			if (ns.size() < n) { ns.assign(n, NodeState{}); cur = 0; }
			heap.clear();
			cur += 2;
			if (cur == 0 || cur >= 0xFFFFFFFEu) {
				std::fill(ns.begin(), ns.end(), NodeState{});
				cur = 2;
			}
		}
	};
	mutable std::mutex scratch_mtx;
	mutable std::vector<std::unique_ptr<Scratch>> scratch_pool;
	mutable Scratch fault5_scratch; // fault 5 only: shared scratch race caught by MT gate

	inline bool in_xz(int x, int z) const { return x >= 0 && z >= 0 && x < nx && z < nz; }
	inline int col(int x, int z) const { return z * nx + x; }
	bool any_eff(int c, int ylo, int yhi) const;   // region-relative; y < 0 counts solid, y >= ny air
	bool bit_eff(int c, int y) const;
	bool bit_nostand(int c, int y) const;
	void refresh_eff(const Box &rb);               // region-relative box
	void load_locked(const SolidFn &src, const Box &b);
	void build_tile_stands(int t);
	void build_tile_edges(int t);
	void finish();                                  // bases, ladders
	void run_tiles(const std::vector<int> &ts, int threads, bool stands);
	uint32_t find_layer(int x, int z, int y_lo, int y_hi, int y_pref, uint8_t &layer) const;
	uint32_t id_of(int x, int z, int layer) const;
	void locate(uint32_t n, int &t, int &local) const;
	bool raw_solid_locked(int x, int y, int z) const;
	bool solid_locked(int x, int y, int z) const;
	bool capsule_clear_locked(float px, float py, float pz) const;
	bool node_pos_locked(uint32_t n, int &x, int &y, int &z) const;
	uint32_t node_at_locked(int x, int y, int z) const;
	uint16_t node_door_locked(uint32_t n) const;
	uint16_t node_stair_locked(uint32_t n) const;
	uint8_t node_clr_locked(uint32_t n) const;
	uint32_t neighbour_locked(uint32_t n, int d) const;
	void expand_locked(uint32_t n, int x, int y, int z, const Caps &caps, std::vector<Nb> &out) const;
	void out_edges_locked(uint32_t n, const Caps &caps, std::vector<std::pair<uint32_t, int>> &out) const;
	std::vector<uint8_t> serialize_locked() const;
	bool passable_tags(uint16_t from_door, uint16_t to_door, const Caps &caps, int &extra) const;
	bool door_passable(uint16_t dt, const Caps &caps) const;
	bool snap_los_clear(int x0, int z0, int y0, int x1, int z1, int y1) const;
	uint32_t nearest_node_locked(float x, float y, float z, int snap_r, int snap_y, const Caps *caps = nullptr) const;
	bool segment_ok_locked(uint32_t a, uint32_t b, const Caps &caps, int64_t max_cost = -1, uint8_t min_req_clr = 0) const;
	bool ladder_disc_clear(int rx, int rz, int y_lo, int y_hi) const;
	bool ramp_col_ok(int x, int z, int y, int qx, int qz, int &out_top) const;
	void rebuild_box_locked(const Box &dirty, int threads);
};

// Reference (slow, independent) stand test from raw voxels, used by the gates: matches the exact stand rule
// (walkable floor at y - 1, centre clear for height, 69-col disc + margin pinch + continuous-ramp sag).
bool ref_stand(const std::function<bool(int, int, int)> &solid, const Body &b, int x, int y, int z);

}  // namespace nav
