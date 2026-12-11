# TerrainStreamer / PrefabCache API (M3 streaming foundation)

Design and measured numbers: `docs/STREAMING.md`. Code: `gdx/src/terrain_streamer.*`, `gdx/src/stream/sm_core.*`.
Native tests: `gdx/tests/stream_tests.cpp` (`build_stream_tests.sh`, then `stream_tests.exe all`).
Spike: `spikes/stream/` (own project and bin; never `game/`).

Units: voxel = 1/16 m. Section = 64^3 voxels (4 m), column = a stack of sections, LOD chunk = 4 x 4 columns
(16 m), far tile = 2048 voxels (128 m). Everything is owned as RenderingServer instances / PhysicsServer3D bodies
(no nodes), so the streamer works in any scenario/space and with any number of viewers.

## TerrainStreamer (RefCounted)

| method | notes |
|---|---|
| `set_map(seed, biomes: Array[Dictionary], params: Dictionary)` | builds the WorldMap (256 x 256 cells of 16 m round the origin) and a MapTerrain (vw::TerrainFn). params: `height` (voxels, default 512), `vscale` (0.7 voxels per map metre), `y0` (40), `flora_mult`, `cover_mult`, `blur` (3). Biome dict keys below. Call before `setup`/`configure` or call `clear()` first. |
| `setup(world: VoxelWorld, scenario: RID, space: RID, materials: Dictionary)` | materials: `voxel`, `sway`, `glow` (full-res surfaces), `lod`, `far`. The world's palette (materials) must already be registered (spikes/stream/world/biome_loader.gd). |
| `configure(height_voxels, radii: Dictionary, world_threads, lod_threads)` | radii in sections/chunks/tiles: `mesh` (full-res ring, 10), `collision` (2), `near_extra` (column-tile LOD band beyond the mesh ring, 4), `lod_chunks` (8), `far_tiles` (8). |
| `set_option(name, bool/int)` | `skirts`, `lod`, `far`, `hold_fullres` (show a full-res column only when all its non-empty sections are uploaded), `shadows_lod`, `max_lod_inflight`, `collision_budget_usec` (1500). Round 2: `collision_lookahead_ms` (1000; 0 = round-1 rings), `cover_collides` (false: biome ground cover is not collision; set it before `configure()`, later calls are ignored with an error), `upload_vertices` (fixed vertex budget per frame; turns the adaptive budget off), `upload_adaptive`, `upload_flush_ms` (1.6). |
| `set_focus_points(PackedVector3Array voxels)` | any number of viewers (no player singleton). |
| `set_actor(id, voxel_pos, voxel_vel = Vector3())` / `remove_actor(id)` | actors get collision within `collision` sections. Round 2: pass the actor's (wished) velocity in voxels/s; the collision ring is swept along it for `collision_lookahead_ms` and scheduled ahead of every other job. Fix pass 2: with the lookahead on, an actor's collision columns (and their 3x3 generated neighbours) are kept even outside every focus ring, so an actor that is not a focus point (an NPC) gets collision; with lookahead 0 they are still evicted with the focus rings (round-1 behaviour). |
| `update(upload_budget_usec) -> int` | call once per frame on the main thread. Drains world outputs into the upload queue; builds collision shapes urgent-first (within radius 1 of an actor), then nearest an actor, within `collision_budget_usec` by a running us-per-triangle estimate (an urgent shape may exceed it when it is the first of the frame; a shape waiting > 30 frames gets the first slot); dispatches RS mesh creation for queued sections and LOD/far tiles nearest first under the per-frame vertex budget (stale items are dropped before any RS work); applies finished meshes within `upload_budget_usec`; schedules LOD/far tiles; resolves display states; frees evicted RIDs (at most 64 a frame). |
| `collision_ready(voxel_pos, radius_sections=1) -> bool` | the fence: true when every section in the (2r+1)^2 columns round the point has its collision built. Movement code must not advance an actor into an area where this is false. |
| `collision_reach(voxel_pos, voxel_dir, max_voxels, radius_sections=1) -> float` | how far along `voxel_dir` the fence holds (half-section steps, conservative), up to `max_voxels`; -1 when the current position is not ready. Movement code caps its speed to this (see `spikes/stream/actors/walker.gd`: speed <= reach / 0.4 s, smooth recovery) so the fence is a last resort. |
| `ground_height(gx, gz) -> int`, `biome_at(gx, gz) -> String`, `biome_index_at`, `biome_counts()` | pure functions of the map (thread-safe, deterministic). |
| `is_settled()`, `get_state()`, `get_metrics(reset)` | see docs/STREAMING.md for metric names. |
| `check_seams() -> Dictionary` | live numeric audit of every full-res/LOD boundary edge currently displayed: `boundary_tiles`, `edge_rows`, `uncovered_rows`, `gap_voxels`, `holes`, `overlaps`. |
| `map_hash() -> String` | 64-bit FNV of the map (determinism check). |
| `place_prefab(key, origin_voxel, size, PackedByteArray u16)` / `place_prefab_volume(key, VoxelVolume, origin, id_map)` / `prefab_count()` | stub: stamps a voxel block into generation (copy-on-write list read by workers). The area must not be streamed yet (no re-generation of loaded sections). |

Biome dictionary keys: `id`, `weight`, `temp`/`rain`/`elev` `[lo, hi]`, `base_m`, `relief_m`, `roughness`, `octaves`,
`warp`, `ridge`, `top`/`top_n`, `sub`/`sub_n`, `deep`/`deep_n`, `cliff`/`cliff_n`, `stone`, `sub_depth`, `deep_depth`,
`far_rgb` (Color), `cover` `[{mat, n, density, max_h}]`, `flora` `[{op: oak|birch|pine|bush|fern|boulder|stump,
density, slope_max, scale: [lo, hi], trunk, trunk_n, leaf, leaf_n}]`.

## PrefabCache (RefCounted)

`make_key(builder, version, inputs) -> String` (static, FNV hex), `set_dir(path)`, `put(key, bytes)`,
`fetch(key) -> PackedByteArray`, `has_key(key)`, `get_stats()`, `clear()`. Entries are zstd-compressed in memory
and written as `PFB1` files when a dir is set. A stub: nothing in the streamer consumes it yet.
