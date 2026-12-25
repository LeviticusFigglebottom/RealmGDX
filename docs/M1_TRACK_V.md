# M1 Track V: sparse world, same pixels

Date: 2026-12-10 (revision 2, after the independent verification). Code: `gdx/src/world/vw_core.{h,cpp}`
(engine-independent core, namespace `vw`), `gdx/src/voxel_world.{h,cpp}` (Godot class `VoxelWorld`),
`gdx/src/realm_threads.{h,cpp}` (V11), `gdx/tests/vw_tests.cpp` (native MinGW tests, `gdx/tests/build_tests.sh`).
Test project: `spikes/world/` (a copy of `ours/game`). Captures: `captures/world_parity_v2/` (revision 2) and
`captures/world_parity/` (revision 1, superseded). Results: `spikes/world/results/`. `VoxelVolume` was not modified
and is the parity oracle.

Revision 2 changes, in short: a stale-sky race fixed (with tests that fail on the old code), the dungeon lighting
difference traced to Godot's shadow-caster culling and removed, all 84 views captured (dungeon also against the fork),
threaded MatterSim evidence that actually runs the threaded path, V8/V10/V11 prototypes, a walk that presents frames
(D3D12) over content that crosses section borders, and the doc's numbers re-checked. Section 6 maps every verifier
finding to what was done.

## 1. What was built

- **Bricks** are 32^3 voxels with 16-bit global material ids. There are four encodings, always canonical (the
  palette is kept in ascending order): UNIFORM (a single id), PAL4 (up to 16 ids, nibbles, 16 KiB), PAL8 (up to
  256 ids, 32 KiB), DENSE (u16, 64 KiB). Index order is `x + 32*(z + 32*y)`.
- **Material registry.** It holds 65,536 entries (colour, sway, glow, solid). `register_volume_palette(vol,
  dedupe)` maps a 256-entry `VoxelPalette` into global ids and returns the id map. `set_material` registers ids
  directly.
- **Sections** are 64^3 voxels (2x2x2 bricks). The mesher reads a padded 66x72x66 u16 copy: one voxel of AO
  margin on each side, and y from -7 to +64 so that sway stacks up to 6 voxels below can be resolved. Making the
  copy costs 0.12 ms p50 and 0.22 ms p95.
- **Mesher.** `mesh_box` is a line-by-line port of `VoxelVolume::mesh_region`: the same AO, sky sampling,
  sway/glow surfaces, face culling, vertex order and float math. It writes into native buffers (a per-thread
  scratch, then an exact-size copy) and only builds an `ArrayMesh` at the Godot boundary.
  `build_mesh_like_volume` reproduces the volume's 64-column chunking for byte comparison.
- **Sky.** Sky is stored on 8^3 cells; occupancy is `(n*255)/512`. It uses the same 16-ray Fibonacci hemisphere,
  evaluated through ucrtbase `sinf/cosf/asinf` so the results are bit-exact, and a reach of 24 cells. Bounded mode
  (imports clamp the window the way `sample_sky` does) and unbounded streaming (above `height_sections` is open sky).
  - Sky is recomputed only on change. An occupancy change (`occ_changed`) queues the cells whose ray footprint can
    see the changed cell (offsets widened by ±0.02 for float rounding; valid for |cell| < 2^16), processed in time
    slices (`process_sky(budget_usec)`).
  - **Revision 2 (race fix).** Each column carries an `occ_serial`, re-stamped from a world counter when the column
    is queued for generation and whenever an occupancy change lands within sky reach; each sky bake carries the
    serial it was queued under and a job stamp. A bake whose serial no longer matches is discarded and re-queued
    (it may have read the occupancy before the edit, and `process_sky` skips cells of sections that are not yet
    `sky_valid`). A result from an evicted or older incarnation of the column is ignored by its job stamp.
  - **Revision 2 (edits to evicted columns).** Such edits are only recorded as deltas. When the column is
    regenerated, `apply_deltas` reports the cells whose occupancy differs from the procedural base and they go
    through `occ_changed`, so neighbours that kept their baked sky are corrected.
- **Collision.** Built only for sections near registered actors (`set_actor(id, pos)`, `collision_radius` in
  sections), with 64-bit row masks and a greedy merge; the same face area as the legacy greedy pass.
  - **Winding.** By default clockwise from outside (Godot's front face). `set_legacy_collision_winding(true)`
    reproduces `VoxelVolume::build_collision`'s inward orientation; see section 3.
- **Streaming.** `configure_streaming(height_voxels, mesh_radius, collision_radius, threads)`, `set_focus`,
  `update()`, `poll(budget_usec, max_items)`. Whole columns (every y section).
  - Columns are generated out to radius Rm+4 by a threaded `TerrainFn`. `set_terrain_heightfield` gives a 5-octave
    fbm heightfield (grass/dirt/stone/tuft, shade counts); revision 2 adds `set_terrain_structures(rate, wall,
    glow)`: stone walls with doorways on a 48-voxel anchor grid, up to 44 voxels long, that cross section borders.
    Each section scans the anchors whose box overlaps it, so a `TerrainFn` stays pure. This is the contract for
    streamed builders: no post-generation writes into neighbours.
  - A column's sky is baked once its ±3 neighbouring columns exist; a column is meshed once its ±1 neighbours have
    sky. Jobs run in a priority pool (std::thread, nearest first, at most 64 in flight). Columns are evicted beyond
    Rg+2, meshes are dropped beyond Rm+2. Serial counters discard stale results.
  - Output ops: MESH, COLLISION, COLLISION_OFF, EVICT, uploaded under a per-frame µs budget.
  - Revision 2: the schedule ring is a per-`World` member (it was a function static shared by all worlds).
- **Save deltas.** Each section keeps an edit log (`index -> material`) over the procedural base; it survives
  eviction and regeneration and is reapplied when the column is integrated.
  - `save_deltas()` writes `VOXD` v1: u32 version, u32 section count, then per section i32 sx,sy,sz, u32 nplans
    (always 0; reserved for plan overlaps), u32 n, and n x (u32 idx, u16 mat).
  - Revision 2: `load_deltas()` parses and validates the whole payload first (idx < 64^3, sizes, no trailing
    bytes) and applies nothing if it is malformed.
  - The u16 ids are global registry ids, so a save is only valid with the same registration order. A name/version
    table in the save is M2 work (noted, not done).

## 2. Gates

### 2.1 Parity with the VoxelVolume path (exact half)
`spikes/world/tools/world_parity.gd`, `results/world_parity.json`, rerun on the final DLL:

| volume | voxel diff | sky cells (diff) | column meshes byte-identical | section quads = volume quads | after digs/fills |
|---|---|---|---|---|---|
| slice 320x200x320 | 0 | 40,000 (0) | 16/16 | 360,933 = 360,933 | 0 / 0 / 16/16 / match |
| region 768x256x704 | 0 | 270,336 (0) | 90/90 | 5,463,869 = 5,463,869 | 0 / 0 / 90/90 / match |
| dungeon 640x256x700 | 0 | 225,280 (0) | 110/110 | 3,559,934 = 3,559,934 | 0 / 0 / 110/110 / match |

All three still match exactly after scripted digs and fills. Revision 2 fixed the checker itself
(`compare_with_volume`): it no longer stops hashing a chunk at its first mismatching surface (which undercounted
`volume_quads` and left the oracle's quad multiset incomplete when a chunk differed), and the quad hash now includes
the surface (solid / sway / glow). A mutation (one recoloured voxel) still fails it.

### 2.2 Pixel parity

**Cause of the revision-1 dungeon residue: Godot's shadow-caster culling, not the mesh data.** The verifier
measured a systematic +11 % brightness on room1's right wall (x 1380-1600, y 180-560) on the section path and a
non-reproducible lit wedge. Diagnostic captures (`dungeon.gd` flags `aabb=col`, `noshadow`; mean max-channel diff,
whole frame / wall box; the old path's own floor is 0.30 / 0.10):

| room1 | o vs this (4 pairs, box) | box mean |
|---|---|---|
| old path (o) | - | 11.52 |
| VoxelWorld sections (w) | 2.47 - 2.60 | 12.78 |
| sections with `custom_aabb` = whole 64-column | 0.04 - 0.25 | 11.49 |
| shadows off on both paths (on vs wn) | 0.31 - 0.61 (floor 0.10 - 0.76) | 40.45 / 40.39 |
| `lights_and_shadows/tighter_shadow_caster_culling=false`, both paths | 0.06 - 0.22 (floor 0.17 - 0.24) | 11.49 / 11.49 |

So the omni-light shadow maps lose casters when the geometry is split into 64^3 instances: Godot's tighter
shadow-caster culling (on by default) culls section-sized AABBs that do shadow visible receivers, which lets light
through (the brighter wall and the sharp lit wedge). With 64x256x64 column instances it practically never fires. The
fix is the project setting `rendering/lights_and_shadows/tighter_shadow_caster_culling=false`, now in
`spikes/world/project.godot`. It does not change the old path (box mean 11.52 vs 11.49). **The game project (`game/`,
owned by the other track) needs the same line before it switches to `VoxelWorld`.** Cost: more shadow-caster draws
for omni lights; not measured separately here.

**Full coverage** (`spikes/world/tools/capture_parity_all.py`, all 84 views of `harness/views.txt`: 27 slice + 57
dungeon). Per view: o1/o2 (old path), w1/w2 (VoxelWorld sections), and for the dungeon f1/f2 (the fork engine on a
scratch copy of `reference/game`, so `reference/` is never written). Metric as `parity_batch.py` plus the maskdiff
idea. **Pre-declared verdict:** PASS if cross / floor <= 1.25 or cross - floor <= 0.10. Table:
`captures/world_parity_v2/parity_all.tsv`.

| | views | PASS (pre-declared) | ratio min / median / max | mean cross | mean floor |
|---|---|---|---|---|---|
| slice, old vs VoxelWorld | 27 | **27** | 0.81 / 0.99 / 1.06 | 1.132 | 1.162 |
| dungeon, old vs VoxelWorld | 57 | **50** | 0.69 / 0.95 / 1.63 | 1.557 | 1.558 |
| dungeon, fork vs VoxelWorld | 57 | **51** | 0.69 / 0.96 / 3.53 | 1.360 | 1.458 (fork floor) |
| dungeon, fork vs old path (reference) | 57 | - | - | 1.520 | - |

The flagged views were checked tile by tile (100 px tiles; "excess" = the smallest of the 4 cross-pair diffs minus
the worse of the two floors in that tile, so only differences every pair shows count;
`spikes/world/tools/tile_excess.py`):
- **Old vs VoxelWorld, 7 flags:** room1 (cross 0.33 vs floor 0.20), hatchtop (0.35 vs 0.22), chapelside (0.53 vs
  0.36), guard (0.95 vs 0.59): no tile exceeds its floor by more than 0.7 and the tile luma is equal (e.g. room1
  24.7 vs 24.5). These fail only because their floors are tiny (ratio test) while the absolute excess is 0.1 to 0.4.
  dice (4.77 vs 3.61), hoard (1.18 vs 0.84) and bar (3.63 vs 2.76): high-floor scenes with animated actors. In `bar`
  a drinking figure in the foreground is in a different pose in every capture **on all three paths** (pairwise:
  w1 vs w2 4.56, f1 vs f2 3.89, o1 vs o2 0.95 only by luck), which is the 5 tiles over 1.
- **The revision-1 room1 effect is gone:** the right-wall box that was +11 % brighter now has an equal mean and its
  worst tile excess is 0.33 (was ~2.5 over the whole box).
- **Fork vs VoxelWorld, 6 flags:** room1 (0.52 vs a fork floor of 0.08; the *old path* differs from the fork by
  about as much, 0.37), drain, channel, balcony (excess 0.16 to 0.38), shopdoor (one tile at 1.0, animated) and
  hoard (0.04). Over all 57 dungeon views VoxelWorld is closer to the fork (1.36) than the old path is (1.52), within
  the fork's own floor (1.46).
- **Verdict: pass with the stated residue.** All slice views pass; no dungeon view shows a systematic difference;
  the flags are low-floor ratio failures or animated content, each inspected. The fork comparison has never been
  better than the old path's own fork comparison, and it is not worse here.
- Images looked at: dungeon_gallery f1 / w1 (identical apart from dust motes), slice_villager_w1, the bar o/w/f grid
  (the moving figure), walk_mid_d3d12 (section 2.4).

### 2.3 Chunk invariance and races
`vw_tests invariance` (unchanged): all IDENTICAL. Alone vs 3x3 vs 9x9 off-centre; random generation order (seeds
1 to 3); evict and regenerate; edits live vs from deltas vs mixed order; incremental sky vs a full rebake over 100
sections: 0 differing cells.

What those cases do and do not prove (the verifier's points, agreed):
- "Alone" in a streaming world still generates the ±4-column ring it depends on; the random-order case D builds
  only the minimal dependency set synchronously.
- A pure heightfield cannot depend on load order by construction, so voxel bytes there are weak evidence; meshes and
  sky are the real test.
- The mixed-order case re-applies all edits in canonical order, so it ends in the same state as live editing.

`vw_tests race` (new, revision 2). Every check compares every `sky_valid` section whose reach is loaded with a full
rebake from the final occupancy. Old core = the pre-fix `vw_core.cpp` from the verifier's clean tree, same test file:

| case | old core | revision 2 |
|---|---|---|
| R1 edit after a sky bake finished on a worker, before `update()` integrates it | **358 cells differ** | 0 |
| R1 control: edit, integrate, process_sky / no edits | 0 / 0 | 0 / 0 |
| R2 edit to an evicted column whose neighbour (in sky reach) keeps its baked sky | **114 differ** | 0 |
| R3 1,800 digs over 600 frames while walking (jobs in flight) | **45 differ** | 0 |
| R4 cross-border walls (`HeightfieldTerrain` walls, 3 walls crossing into T, 3,822 voxels): voxels, sky, meshes, and **collision** (streamed faces vs synchronous builds) alone vs 9x9 vs random order | - | all IDENTICAL |

### 2.4 Performance
Native, single thread, pinned to P-cores, 5 reps (unchanged code paths; the verifier reproduced these):

| | region | dungeon | slice |
|---|---|---|---|
| section mesh, non-empty sections: p50 / p95 / max (ms) | 4.39 / **9.02** / 11.9 | 4.56 / **5.72** / 16.1 | 4.51 / 5.74 / 6.5 |
| section collision: p50 / p95 (ms) | 0.43 / 0.87 | 0.46 / 0.77 | |
| sky bake per section, own 512 cells: p50 / p95 (ms) | 0.57 / 1.07 | 0.22 / 0.85 | |
| sky on change, 3x3x3 dig: p50 / p95 (ms) | 0.34 / 0.83 | 0.25 / 0.70 | |

- **Section mesh gate (p95 < 15 ms): pass** (one dungeon outlier at 16.1 ms in 2,200 samples).
- **Whole-volume sky in Godot**, like for like (`world_parity.json`, final DLL):


  | full sky bake (ms) | VoxelVolume.bake_sky (1 thread) | VoxelWorld, 1 thread | VoxelWorld, 8 threads |
  |---|---|---|---|
  | slice | 50.3 | 41.3 | 6.9 |
  | region | 366.7 | 325.6 | 63.9 |
  | dungeon | 253.6 | 219.7 | 31.7 |

  Single thread, the new path is ~12 % faster; the revision-1 "8x" compared 8 threads with 1 (verifier finding 8).
  The real win is that a streamed section bakes only its own cells (p95 ~1 ms, table above) and edits recompute only
  the ray footprint: sky on change after the scripted digs 0.5 to 2.5 ms.

- **Streaming walk** (`spikes/world/scenes/walk/walk.tscn`): D3D12 (presents every frame: 0 "surface
  capabilities" errors; the revision-1 Vulkan run never had a valid swapchain), windowed 1600x900, RX 9070 XT, 60 fps
  cap, vsync off. 2.0 km at 10 m/s, mesh radius 12 sections (48 m), collision radius 1, 6 workers, 3 ms upload
  budget, **`walls=0.3`** (stone walls with doorways crossing section borders). `results/walk_d3d12.json`:
  - **Frame times: p50 16.67, p95 16.70, p99 16.73, max 25.2 ms over 11,987 frames; 0 frames over 33 ms.** The one
    `save_png` frame (255.5 ms) is reported separately and excluded.
  - Main-thread work (update + uploads): p50 4.25, p95 6.12, p99 8.46, max 13.4 ms. `update()` alone p95 0.80 ms.
  - Workers: 39,130 mesh jobs, p50 4.29 / p95 5.19 / max 14.4 ms; 108,160 uploads; peak output backlog 215.
  - Resident at the end: 1,218 columns, 4,872 sections, 405 MiB of voxel bricks.
  - **Shot** `captures/world_parity_v2/walk_mid_d3d12.png`, taken at the half-way point (1 km, far outside the ring
    that existed before walking): terrain and the walls continuous to the fog line, walls cast plausible shadows, no holes or
    seams between sections.
  - The revision-1 Vulkan run (`results/walk.json`, plain heightfield: p95 17.41, p99 20.10, 2 frames over 33 ms) is
    kept for reference; its frame times exclude presentation.

### 2.5 Memory
- **Imported volumes** (voxel heap vs dense u8): region 46.5 MiB vs 132 MiB (2,236 uniform, 1,005 pal4, 983 pal8,
  0 dense bricks); dungeon 32.6 MiB vs 109 MiB; slice 5.8 MiB vs 19.5 MiB.
- **Heightfield, single shade per material** (`vw_tests memory 32`): **6.1 GiB per km^2** (verifier: 6.2), against
  61 GiB dense u8. Nearly all of it is the one PAL4 surface brick layer.
- **With 4-shade stone and dirt** (as in the walk): about **20 GiB per km^2** (underground stone becomes PAL4).
- Only the streaming ring is resident (about 400 MB at radius 12). Not done: PAL1/PAL2 encodings, shade as a shader
  hash instead of voxel ids.

### 2.6 Threaded MatterSim (V10)
Restored: checkerboard brick passes through `WorkerThreadPool::add_native_group_task` when a pass has at least 4
bricks. Per-brick source lists are appended in serial order; awake raises use an atomic max; dirty/fluid flags use
atomic stores. `REALM_MATTER_SERIAL=1` forces the serial path.

- **The `run_matter.ps1` gate does not exercise this** (the verifier is right): its sims are at most 2x2x2 bricks, so
  every pass has at most one brick and the serial path runs. 226/226 there only shows nothing else changed.
- **The real A/B** (`spikes/world/tools/matter_ab.gd`, `results/matter_ab.json`, adapted from the verifier's probe):
  128x32x128 cells, 6x6 tiles of the m3 content, 150 ticks, 128 bricks awake (~16 per pass). Threaded run 1,
  serial run, threaded run 2: **byte-identical** cells, temperature, charge, target volume and summary trace
  (identical md5s). Step time 150 ticks: **318 / 2,092 / 314 ms** (6.6x).
- **Per-tick remesh budget (new):** `MatterSim.take_dirty_chunks_budget(max_chunks, near)` returns at most
  `max_chunks` dirty chunks, half nearest to `near` and the rest in a rotating scan (nothing starves); the others
  stay dirty. `get_dirty_chunk_count()` reports the backlog. It does not touch the simulation. House fire
  (`tools/perf_c.gd cottage128 heavy [budget=N]`, the M0 scenario):


  | 300 scenario ticks, fully involved house | sim step p50 / p95 | voxel remesh p50 / p95 | whole tick p50 / p95 | dirty chunks per tick | backlog max |
  |---|---|---|---|---|---|
  | serial (`REALM_MATTER_SERIAL=1`), remesh all | 33.4 / 38.1 | 47.2 / 90.0 | 127.9 / 169.6 | mean 3.9, max 7 | 0 |
  | threaded, remesh all | **6.7 / 7.4** | 47.0 / 90.2 | 100.0 / 147.7 | mean 3.9, max 7 | 0 |
  | threaded, **budget 2** | 4.6 / 7.2 | **18.8 / 31.0** | **43.9 / 86.4** | max 2 | 5 |

  (`results/perf_c_{serial,threaded,threaded_budget2}.json`.) Threading takes the sim step from 33 to 7 ms; the
  budget halves the tick by capping remesh at 2 chunks (~15 ms each through the old `VoxelVolume.build_mesh` +
  `build_collision`, which is what this scenario still uses), at the cost of up to 5 chunks waiting (at most 3 ticks).
  The tick is still over 33 ms at p95: the rest is the old-path remesh cost per chunk and 20 `CharacterBody3D` actors
  (M0 decision: kinematic voxel mover). Switching the remesh to VoxelWorld sections (~5 ms mesh + ~0.8 ms collision)
  is the next step. Note: `perf_c` itself is not deterministic run to run, even serial vs serial (end census smoke
  64,272 vs 65,352 cells), because its physics actors feed heat and probes back into the sim; determinism is shown by
  `matter_ab` above, not by these runs.

- The revision-1 doc cited `results/matter_*_{threaded,serial}.json`; those were never written (the run did not
  finish). They are replaced by `matter_ab.json` and `perf_c_*.json`.

### 2.7 V8 builders off the main thread, V11 E-cores (prototypes)
`spikes/world/tools/ecore_prefab.gd`, `results/ecore_prefab.json`. One `CottageBuilder` house (the M0 80 ms case);
CPU: i9-12900K, `RealmThreads.cpu_info()` = 16 performance + 8 efficiency logical processors.

| one cottage (8 reps), ms | p50 | p95 |
|---|---|---|
| main thread, default | 85.1 | 86.6 |
| main thread, hard-pinned to E-cores (worst case Windows can choose) | **173.5** | 182.5 |
| main thread, `prefer_performance(true, true)` (EcoQoS off + P-core CPU set) | 83.1 | 84.0 |
| worker thread (`WorkerThreadPool`), default | 97.6 | 98.5 |
| worker thread, `prefer_performance` | 98.7 | 99.7 |
| main-thread 1 ms tick overrun while the worker builds (~790 ticks) | 0.0 | 0.0 (max 0.08) |
| prefab cache hit (zstd 24.6 KB, decompress + `set_data`) | 12.0 | 13.3 |

- The worker build is byte-identical to the main-thread build (`worker_equals_main`), and so is the cache hit.
- The E-core penalty reproduces M0 (2.0x). On an idle machine the scheduler already picks P-cores, so
  `prefer_performance` changes nothing measurable here (83 vs 85 ms); its value is when the game is in the
  background or the machine is loaded, which is when Windows applies EcoQoS. Not measured under that condition;
  the API returns success (`prefer_ok`, `pin_e_ok`).
- A worker build is ~13 % slower than the main thread (GDScript on a pool thread) but costs the main thread nothing.

- **V11.** `RealmThreads` (new class, static): `cpu_info()`, `prefer_performance(no_throttle, p_core_set)` (EcoQoS
  opt-out via `SetThreadInformation(ThreadPowerThrottling)` and a soft preference for the top efficiency class via
  `SetThreadSelectedCpuSets`), `pin_efficiency_cores()` (worst-case measurement), `reset_thread()`,
  `process_no_throttle()`. To use: the main thread and the MatterSim/builder workers call `prefer_performance(true,
  true)` at start. Wiring it into the game is the other track's call (`game/` is not mine).
- **V8.** The GDScript builder runs on a `WorkerThreadPool` task, byte-identical to a main-thread build, while the
  main thread keeps ticking; the prefab cache stores the built volume zstd-compressed under a key of (builder,
  version, inputs) and a hit loads it back byte-identical. The builders themselves live in `game/` (content-lift
  track), so moving the game's builds onto this path is theirs; this shows the mechanism and its numbers.

### 2.8 Regression gates
After the final build (DLL md5 `438955d6…`, also in `spikes/world/bin`): `run_ours.ps1` **239/239 EXACT**;
`run_matter.ps1` **226/226 EXACT**, summary differences 0. Native: `vw_tests unit` 0 failures, `invariance` 0
failures (all IDENTICAL, incremental sky 0 cells), `race` 0 failures.

## 3. Collision winding
`spikes/world/tools/collision_test.gd`, `results/collision.json`. A floor plus a wall, `backface_collision = false`,
a capsule `CharacterBody3D` and rays.

| | ray down onto floor top (y = 0.625) | ray into wall face (x = 4.375) | ray up from inside the floor | capsule on the floor | capsule pushed into the wall | triangles |
|---|---|---|---|---|---|---|
| VoxelVolume legacy | hits 0.0 (the underside) | hits 5.0 (far side) | hits 0.625 | no (rests at 1.086) | stops at x 1.924 | 24 |
| VoxelWorld default | **hits 0.625** | **hits 4.375** | no hit (correct) | **yes** (1.425) | stops at the face (4.115, radius 0.25) | 52 |
| VoxelWorld legacy winding | hits 0.0 | hits 5.0 | hits 0.625 | no (1.086) | stops at x **2.0** | 52 |

- Legacy winding reproduces every ray hit and the resting height, but not the exact push-out point (2.0 vs 1.924):
  the greedy merge makes different rectangles (52 vs 24 triangles; identical face area, 181.42 m^2 test, 10,459.17
  m^2 region), and a capsule sliding against inward faces resolves differently on different triangulations. It is a
  porting aid, not a bit-exact copy.
- The legacy faces point inward: rays only hit back faces and a character stands on the floor's underside.
  VoxelWorld defaults to the correct winding. Section collision: 0.42 ms p50, 0.79 ms p95, 1.0 ms max (region).

## 4. Deviations and notes
- **Streaming is column-based** (all y sections of a column move together), because sky needs the whole column
  above. Generation radius Rm+4 so sky and mesh have their neighbours ready.
- **Sky at the edge of the loaded set.** A section keeps the sky it baked while its neighbours existed after they are
  evicted. Edits to the evicted neighbours are recorded and propagated when they come back (R2). The race tests
  compare only sections whose sky reach is loaded.
- **Exit crash fixed.** `thread_local` objects with destructors in a MinGW DLL crash at exit (0xC0000005); per-thread
  scratch is raw-pointer `thread_local`, leaked once per thread.
- **Plan overlaps** are reserved in `VOXD` (`nplans` = 0) but not implemented.
- **Voxel cache for slice captures.** `slice.gd voxcache=<file>` pins the region voxels between captures; without it
  the `RegionBuilder` fern race in `ours/game` (read-only here; V3) gives run-to-run voxel differences.
- **Vulkan surface errors.** Windowed Vulkan runs on this machine log "Couldn't get Vulkan surface capabilities
  (-13)" every frame and never get a valid swapchain, so they do not present (the fork does the same). Captures read
  the viewport texture and are unaffected; frame-time measurements now use D3D12, which presents (0 such errors).
- **Running the walk:** `godot --rendering-driver d3d12 --path spikes/world res://scenes/walk/walk.tscn --
  out=<json> km=2 speed=10 radius=12 threads=6 budget=3000 walls=0.3 shot=<png>`.

## 5. Not done in Track V
- V3 (fern race) and V7 (content lift) are in `docs/CONTENT_LIFT.md`, owned by the other track; not verified here.
- V8/V11 are prototypes with measurements (2.7), not wired into `game/`.
- Fork comparison of the slice uses M0's `captures/parity` (no voxel cache on the fork; the fern race makes slice
  fork captures differ run to run anyway).

## 6. Verifier findings (revision 1) and what was done
| # | finding | done |
|---|---|---|
| 1 | stale sky: edit between bake and integration | fixed (occ_serial / sky_job); R1 358 -> 0 cells |
| 2 | matter gate never runs the threaded path; A/B files missing | agreed; `matter_ab.json` (bit-identical, 6.6x) + perf_c runs |
| 3 | systematic lighting difference in torch-lit rooms | root cause: tighter shadow-caster culling; setting off; room1 back to floor |
| 4 | 15 of 84 views; dungeon never vs fork | all 84 views, dungeon also vs fork, pre-declared threshold |
| 5 | V8, V10, V11 missing | V10 budget API + measurement; V8 and V11 prototypes with numbers |
| 6 | invariance test weaker than it reads | caveats stated (2.3); R2-R4 added (border-crossing content, collision compared) |
| 7 | walk shot inside the initial ring; trivial content; frames not presented | shot at the half-way point; walls=0.3; D3D12 run that presents; shot frame excluded |
| 8 | sky perf framing (8 vs 1 thread); numbers did not match the json | like-for-like single-thread numbers from the rerun json |
| 9 | checker early `break`; hash without surface | fixed |
| 10 | collision table said "same" | corrected (2.0 vs 1.924, 52 vs 24 triangles) |
| 11 | edits to evicted columns; `load_deltas` unchecked; ids depend on registration order | first two fixed (R2; validate then apply); third documented |
| 12 | `ring` statics shared across worlds | now members |
