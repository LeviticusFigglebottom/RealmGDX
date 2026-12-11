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
#include "voxel_world.h"
#include "voxel_volume.h"
#include "stream/sm_core.h"
#include <memory>
#include <mutex>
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
	Dictionary check_seams();                // live audit of the displayed boundaries (numeric, rebuilds tiles)
	String map_hash() const;

	// ---- prefabs (cache stub path): stamped by the TerrainFn; the area must not be streamed yet
	bool place_prefab(const String &key, const Vector3i &origin, const Vector3i &size, const PackedByteArray &u16_voxels);
	bool place_prefab_volume(const String &key, const Ref<VoxelVolume> &vol, const Vector3i &origin, const PackedInt32Array &id_map);
	int prefab_count() const;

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

	// Upload queue (round 2): finished section meshes and LOD / far tile buffers wait here; RS mesh creation is
	// dispatched to the pool nearest first while the frame's vertex budget lasts. The budget adapts to the measured
	// RenderingServer flush (worker-made meshes are committed on the main thread by the next RS call), so the GPU
	// upload cost per frame stays bounded.
	struct UpItem { int kind; int64_t key; uint32_t ticket; int64_t prio; std::shared_ptr<vw::SectionMesh> sec; std::shared_ptr<vw::MeshBuf> tile; int quads; float build_ms; size_t verts; };
	std::vector<UpItem> up_q;
	double up_vtx_budget = 60000.0;       // vertices dispatched per frame (adaptive)
	int up_vtx_min = 100000, up_vtx_max = 400000;
	float flush_lo_ms = 0.8f, flush_hi_ms = 1.6f;
	bool opt_adaptive = true;
	RID probe_inst;                        // an empty instance: its visibility call flushes the RS command queue
	void dispatch_uploads();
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

	// kind 0 column tile, 1 chunk, 2 far, 3 section. buf set: a built tile waiting for the budgeted upload
	struct Res { int kind; int64_t key; uint32_t ticket; RID mesh; int quads; float ms; std::shared_ptr<vw::MeshBuf> buf; int64_t prio = 0; };
	std::mutex res_m;
	std::vector<Res> results;
	std::atomic<int> lod_inflight{ 0 };
	int max_lod_inflight = 24;
	int coll_budget_us = 1500;  // collision shapes built per frame (nearest first, at least one)

	// metrics
	std::vector<float> m_upload_ms, m_update_ms, m_world_ms, m_lod_ms[4], m_mesh_ms, m_item_ms, m_sched_ms, m_vis_ms, m_coll_ms;
	std::vector<float> m_flush_ms, m_drain_ms, m_collf_ms, m_apply_ms, m_evict_ms, m_coll_tris, m_up_vtx, m_up_budget;
	int64_t m_coll_urgent = 0, m_coll_deferred_frames = 0, m_up_queue_max = 0;
	int64_t m_up_n[4] = { 0, 0, 0, 0 }, m_up_v[4] = { 0, 0, 0, 0 }, m_up_dropped = 0;  // dispatched items / vertices per kind
	bool up_sorted = true;
	int64_t m_sec_inflight_max = 0;
	std::atomic<int> sec_inflight{ 0 };
	int64_t m_frames = 0, m_hole_frames = 0, m_max_holes = 0, m_overlap = 0, m_uploads = 0, m_backlog_max = 0;
	int64_t m_rid_backlog_max = 0;  // largest rid_free_q seen (hidden, not yet freed RS instances / meshes)
	int last_holes = 0;
	size_t gen_seen = 0;

	void free_sec(SecObj &o);
	void free_tile(Tile &t);
	// Evictions hide at once and queue their RenderingServer RIDs; at most rid_free_per_frame are freed a frame
	// (round 2: batched tile evictions were a 5-7 ms p99 spike).
	std::vector<RID> rid_free_q;
	int rid_free_per_frame = 64;
	void free_tile_later(Tile &t);
	void free_sec_later(SecObj &o);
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

	std::unique_ptr<vw::Pool> lod_pool;  // last: destroyed first (its jobs touch the members above)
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
