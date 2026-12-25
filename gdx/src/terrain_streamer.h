#pragma once
// TerrainStreamer (M3): map-driven streaming over a VoxelWorld, with a 1/4 m LOD ring, a far heightfield and the
// collision fence. Owns the rendering and physics server objects for everything it streams (no nodes), so the
// visibility swaps (full-res column <-> LOD tile <-> LOD chunk) happen in the same frame and are crack-free.
// Multiplayer-ready: a SET of focus points (every player) and any number of actors (collision is built around each).
// Docs: docs/STREAMING.md, gdx/docs/STREAMING_API.md. Core: src/stream/sm_core.*.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/rid.hpp>
#include <godot_cpp/variant/aabb.hpp>
#include "voxel_world.h"
#include "voxel_volume.h"
#include "stream/sm_core.h"
#include "thread_start.h"
#include <deque>
#include <memory>
#include <mutex>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace godot {

class TerrainStreamer : public RefCounted {
	GDCLASS(TerrainStreamer, RefCounted)
protected:
	static void _bind_methods();

public:
	TerrainStreamer();
	~TerrainStreamer();

	// ---- setup
	// biomes: Array of Dictionary (see STREAMING_API.md): id, placement + terrain numbers, material ids for roles,
	// strata depths, cover [{mat, n, density, max_h}], flora [{op, density, slope_max, scale_lo, scale_hi, trunk, trunk_n, leaf, leaf_n}]
	bool set_map(int seed, const Array &biomes, const Dictionary &params);
	void setup(const Ref<VoxelWorld> &world, const RID &scenario, const RID &space, const Dictionary &materials);
	// radii: mesh_radius (sections), collision_radius (sections, per actor), near_extra (columns of per-column LOD
	// tiles beyond the mesh ring), lod_chunks (LOD ring radius in 16 m chunks), far_tiles (radius in 128 m tiles)
	void configure(int height_voxels, const Dictionary &radii, int world_threads, int lod_threads);
	void set_option(const String &key, const Variant &value);  // skirts, lod, far, hold_fullres, shadows_lod
	void clear();

	// ---- per frame (main thread)
	void set_focus_points(const PackedVector3Array &voxel_positions);
	// voxel_vel (voxels per second): the collision ring is swept along it (collision_lookahead_ms, default 1000)
	void set_actor(int id, const Vector3 &voxel_pos, const Vector3 &voxel_vel);
	void remove_actor(int id);
	int update(int upload_budget_usec);  // returns items uploaded

	// ---- queries
	bool collision_ready(const Vector3 &voxel_pos, int radius_sections) const;
	// How far (voxels, along voxel_dir) the fence would let an actor go: the largest d <= max_voxels such that
	// collision_ready holds at every half-section step up to d. -1 when the current position is not ready.
	float collision_reach(const Vector3 &voxel_pos, const Vector3 &voxel_dir, float max_voxels, int radius_sections) const;
	int ground_height(int x, int z) const;   // pure: top ground voxel (no flora)
	String biome_at(int x, int z) const;
	int biome_index_at(int x, int z) const;
	PackedInt32Array biome_counts(const Vector3i &from, const Vector3i &to, int step) const;
	bool is_settled() const;                 // no jobs, no backlog, no holes in the near/LOD zone
	Dictionary get_state() const;
	Dictionary get_metrics(bool reset);
	Dictionary get_last_frame_profile() const;
	Dictionary check_seams();                // live audit of the displayed boundaries (numeric, rebuilds tiles)
	bool start_seam_audit();                 // non-blocking seam audit (snapshots boundary on main thread, runs off-thread)
	Dictionary poll_seam_audit();            // {done: false} while running, else full check_seams() result + timing
	String map_hash() const;

	// ---- prefabs (cache stub path): stamped by the TerrainFn; the area must not be streamed yet
	bool place_prefab(const String &key, const Vector3i &origin, const Vector3i &size, const PackedByteArray &u16_voxels);
	bool place_prefab_volume(const String &key, const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &id_map);
	int prefab_count() const;

	// Pre-packed binary RenderingServer surface buffers (built purely on worker threads; zero worker RS calls).
	struct PackedSurf {
		PackedByteArray vdata, adata, idata;
		int vertex_count = 0, index_count = 0;
		uint64_t format = 0;
		AABB aabb;
		int mat_slot = 0;  // 0=voxel, 1=sway, 2=glow, 3=lod, 4=far
	};
	struct PackedMesh {
		std::vector<PackedSurf> surfs;
		size_t total_verts = 0;
		int quads = 0;
	};

private:
	Ref<VoxelWorld> vworld;
	vw::World *W = nullptr;
	std::shared_ptr<sm::WorldMap> map;
	std::shared_ptr<sm::MapTerrain> terrain;
	RID scenario, space, mat_voxel, mat_sway, mat_glow, mat_lod, mat_far;
	int Rm = 10, Rcoll = 2, near_extra = 4, lod_chunks = 8, far_tiles = 8, H = 8;
	bool opt_skirts = true, opt_lod = true, opt_far = true, opt_hold = true, opt_shadows_lod = true;
	sm::FarParams fp;
	vw::MeshParams mp;
	std::vector<std::array<int, 3>> focus;
	std::unordered_map<int, std::array<int, 3>> actors;

	// full-res sections
	struct SecObj { RID mesh, inst, body, shape; bool mesh_out = false, coll = false; uint32_t ticket = 0; };
	std::unordered_map<int64_t, SecObj> secs;
	std::unordered_map<int64_t, bool> col_shown;  // section column -> full-res shown
	std::unordered_map<int64_t, bool> col_done;   // cached col_complete (recomputed for touched columns)
	std::unordered_set<int64_t> touched;
	struct CollPending { int sx, sy, sz; std::shared_ptr<std::vector<float>> faces; int64_t since = 0; };
	std::unordered_map<int64_t, CollPending> coll_pending;  // built nearest-to-an-actor first under a time budget
	void build_collision(int64_t key, const CollPending &c);
	int actor_cheb(int sx, int sz) const;  // Chebyshev columns to the nearest actor (INT32_MAX: none)
	float coll_us_per_tri = 0.5f;          // running estimate (EMA) for the budget check
	int coll_lookahead_ms = 1000;
	std::unordered_map<int, std::array<float, 3>> actor_vel;

	// Upload queue:
	// - Budgeted mode (default, Round 3): workers pack binary PackedMesh buffers (zero RS calls on workers) and push
	//   to ready_up_q; main thread commits via mesh_create_from_surfaces under a strict unified time + vertex budget.
	// - Unbudgeted mode (opt_unbudgeted, negative control): old Round-2 worker-RS path (make_rs_mesh on lod_pool).
	struct UpItem { int kind; int64_t key; uint32_t ticket; int64_t prio; std::shared_ptr<vw::SectionMesh> sec; std::shared_ptr<vw::MeshBuf> tile; int quads; float build_ms; size_t verts; };
	std::vector<UpItem> up_q;
	double up_vtx_budget = 60000.0;       // unbudgeted/adaptive legacy vertex budget
	int up_vtx_min = 100000, up_vtx_max = 400000;
	int up_vtx_cap = 260000;              // Round 3 budgeted mode: max GPU vertices dispatched per frame to upload_pool(1)
	int max_pack_inflight = 24;           // cap on concurrent CPU packing jobs on lod_pool
	int max_gpu_inflight = 12;            // cap on queued/in-flight RS mesh_create_from_surfaces jobs on upload_pool(1)
	float up_us_per_kvert = 12.0f;        // running EMA (us per 1000 verts)
	int up_starved_frames = 0;
	float flush_lo_ms = 0.8f, flush_hi_ms = 1.6f;
	bool opt_adaptive = true;
	bool opt_unbudgeted = false;          // negative control: disables Round-3 slicing/pre-packing/prewarm
	bool opt_prewarm = true;
	int prewarm_state = 0;                // 0: pending, 1..4: active frames, 5: done
	std::vector<RID> prewarm_rids;
	RID probe_inst;                        // an empty instance: its visibility call flushes the RS command queue
	void dispatch_uploads();
	void step_prewarm();
	// Ground cover (each biome's `cover` materials, at most 3 voxels tall) is decorative: it does not collide unless
	// cover_collides is set or the same material is also ground or flora. A solid 1-voxel moss carpet multiplied the
	// collision triangles of a section ~7x (round 2 profile); the walker now stands on the ground top under it.
	bool opt_cover_collides = false;
	bool streaming = false;  // configure() ran: cover_collides is fixed from then on
	void apply_cover_collision();
	std::unordered_map<int64_t, int> chunk_ready; // chunk -> ready LOD column tiles (16 = all)
	// LOD column tiles, LOD chunk tiles, far tiles
	struct Tile { uint8_t state = 0; RID mesh, inst; bool vis = false; uint32_t ticket = 0; int quads = 0; };
	std::unordered_map<int64_t, Tile> ctiles, chunks, fars;
	enum Disp : uint8_t { D_NONE = 0, D_NEAR = 1, D_CHUNK = 2 };
	std::unordered_map<int64_t, uint8_t> disp;  // chunk -> display state
	uint32_t ticket_ctr = 0;

	// kind 0 column tile, 1 chunk, 2 far, 3 section.
	// Budgeted mode: packed is set (pre-packed binary buffers); Unbudgeted mode: mesh or buf is set.
	struct Res { int kind; int64_t key; uint32_t ticket; RID mesh; int quads; float ms; std::shared_ptr<vw::MeshBuf> buf; int64_t prio = 0; std::shared_ptr<PackedMesh> packed; };
	std::mutex res_m;
	std::vector<Res> results;
	std::vector<Res> ready_up_q;
	bool ready_up_sorted = true;
	std::mutex gpu_res_m;
	std::vector<Res> gpu_results;         // meshes built on upload_pool(1), ready for cheap main-thread instance_create2
	std::atomic<int> lod_inflight{ 0 };
	std::atomic<int> gpu_inflight{ 0 };
	std::atomic<bool> main_rs_busy{ false };  // hint: upload_pool(1) yields before starting new RS calls during main-thread RS window
	int max_lod_inflight = 24;
	int coll_budget_us = 1000;  // collision shapes built per frame (nearest first, at least one when urgent/starved)

	// incremental visibility tracking
	bool vis_dirty = true;
	bool vis_full_ctiles = true;
	std::vector<std::pair<int, int>> last_focus_cols;
	std::unordered_set<int64_t> dirty_ctiles;

	// async seam audit (non-blocking during walk)
	struct SeamAuditState {
		realm::Crew crew;
		std::atomic<bool> running{ false };
		std::atomic<bool> done{ false };
		int64_t boundary_tiles = 0, edge_rows = 0, uncovered_rows = 0, gap_voxels = 0, overlaps = 0;
		int holes = 0;
		bool skirts = true;
		float main_ms = 0.0f, worker_ms = 0.0f;
	};
	std::unique_ptr<SeamAuditState> seam_audit;
	void join_seam_audit();

	// last-frame fine-grained profile
	struct FrameProf {
		int64_t frame = 0;
		float total_ms = 0, flush1_ms = 0, world_ms = 0, world_int_ms = 0, world_evict_ms = 0, world_sched_ms = 0;
		float world_lock_int_ms = 0, world_lock_evict_ms = 0, drain_ms = 0, coll_ms = 0, apply_ms = 0, apply_item_max_ms = 0;
		float flush2_ms = 0, dispatch_ms = 0, sched_ms = 0, vis_ms = 0, evict_scan_ms = 0, rid_free_ms = 0, upload_ms = 0;
		int drain_n = 0, coll_built = 0, coll_tris = 0, apply_n = 0, rid_freed = 0, ps_freed = 0;
		int frame_verts = 0, ready_up_q = 0, pack_q = 0, rid_q = 0, ps_q = 0;
	} last_prof;

	// metrics
	std::vector<float> m_upload_ms, m_update_ms, m_world_ms, m_lod_ms[4], m_mesh_ms, m_item_ms, m_sched_ms, m_vis_ms, m_coll_ms;
	std::vector<float> m_flush_ms, m_drain_ms, m_collf_ms, m_apply_ms, m_evict_ms, m_coll_tris, m_up_vtx, m_up_budget;
	std::vector<float> m_dispatch_ms, m_evict_scan_ms, m_rid_free_ms;
	int64_t m_coll_urgent = 0, m_coll_deferred_frames = 0, m_up_queue_max = 0, m_ready_up_max = 0;
	int64_t m_up_n[4] = { 0, 0, 0, 0 }, m_up_v[4] = { 0, 0, 0, 0 }, m_up_dropped = 0;  // dispatched items / vertices per kind
	bool up_sorted = true;
	int64_t m_sec_inflight_max = 0;
	std::atomic<int> sec_inflight{ 0 };
	int64_t m_frames = 0, m_hole_frames = 0, m_max_holes = 0, m_overlap = 0, m_uploads = 0, m_backlog_max = 0;
	int64_t m_rid_backlog_max = 0, m_ps_backlog_max = 0;
	int last_holes = 0;
	size_t gen_seen = 0;

	void free_sec(SecObj &o);
	void free_tile(Tile &t);
	// Evictions hide / detach immediately and queue RIDs for time-budgeted freeing (O(1) deque).
	std::deque<RID> rid_free_q;
	std::deque<RID> ps_free_q;
	int rid_free_per_frame = 64;
	int rid_free_budget_us = 450;
	void free_body_later(RID &body, RID &shape);
	void free_tile_later(Tile &t);
	void free_sec_later(SecObj &o);
	bool is_item_live(int kind, int64_t key, uint32_t ticket) const;
	void take_output(vw::Output &o);
	void apply_result(Res &r);
	void schedule_lod();
	void resolve_visibility();
	bool col_complete(int sx, int sz) const;
	int cheb_cols(int sx, int sz) const;     // min Chebyshev distance (columns) to a focus column
	int chunk_dist_cols(int cx, int cz) const;
	int chunk_cheb(int cx, int cz) const;     // in chunks
	int far_cheb(int tx, int tz) const;       // in far tiles
	static Array to_arrays(const vw::MeshBuf &b);

	std::unique_ptr<vw::Pool> lod_pool;     // destroyed before members above
	std::unique_ptr<vw::Pool> upload_pool;  // 1-thread paced RS mesh_create_from_surfaces worker (zero multi-worker RS contention)
};

class PrefabCache : public RefCounted {
	GDCLASS(PrefabCache, RefCounted)
protected:
	static void _bind_methods();

public:
	static String make_key(const String &builder, int version, const PackedByteArray &inputs);
	void set_dir(const String &dir) { cache_dir = dir; }
	bool put(const String &key, const PackedByteArray &data);
	PackedByteArray get(const String &key);
	bool has(const String &key) const;
	Dictionary get_stats() const;
	void clear();

private:
	struct Entry { PackedByteArray z; int64_t raw = 0; };
	std::unordered_map<std::string, Entry> mem;
	String cache_dir;
	int64_t hits = 0, misses = 0, disk_hits = 0, bytes_z = 0, bytes_raw = 0;
};

}  // namespace godot
