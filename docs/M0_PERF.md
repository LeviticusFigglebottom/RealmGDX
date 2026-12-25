# M0 perf spikes (a)(b)(c): results on this PC

GAME_PLAN §6 M0 asks for three perf spikes, run on this PC: (a) meshing, collision and sky per 64³ section; (b) the GDScript content builders; (c) MatterSim fire, flood and shock with 20 actors. Spike (d), the Chronicle prototype, is not covered here. All numbers below are raw measurements unless a line says *estimate*. Date: 2026-12-10.

## TL;DR (exit criteria)

| Exit question | Measured | Verdict |
|---|---|---|
| Section gen p95 ≤ 15 ms/worker? | Current extension, one P-core, 64³ padded section: **mesh p95 20.7 ms**, mesh + collision **p95 37.0 ms**, sky with neighbour occupancy **p95 86.7 ms**. Plain-C++ mesher (std::vector buffers, same algorithm): **mesh p95 4.8 ms**, but greedy collision is still **p95 17.8 ms**. | **Fails as built.** The streaming design changes: (1) the mesher writes into native buffers; (2) sky is computed only for the new section's own cells at load (≈0.6 ms, *estimate* from measured cost per sky cell); the ±24-cell neighbourhood is updated only on change, deferred and time-sliced; (3) collision is built only inside the physics ring, with a faster (bitmask) greedy pass. Bigger bricks are *not* needed for mesh cost. |
| Does one cottage take seconds? | **CottageBuilder ≈ 80 ms** on a P-core (≈165 ms if Windows puts the thread on an E-core). | **No.** Porting the rasteriser to C++ is **not** forced into M3. A 24-cottage contact sheet takes ≈2 s and a 30-house hamlet ≈2.4 s, so builders must run on a worker thread or behind the prefab cache. |
| MatterSim budget at 30 Hz (33.3 ms tick)? | 128×96×128 cells at 1/16 m around the cottage: sim step **5.1 ms** median (light fire), **19.4 ms median / 22.2 p95** (fully involved house), **18 ms** settle after import. 256×128×256: **35.9 / 40.7 ms**, settle 93 ms. Whole region at 1/4 m (192×64×176): **5.1 / 5.7 ms**. | **The sim fits on its own thread for one house. A street does not fit single-threaded.** The port steps bricks serially; the reference runs each checkerboard pass on WorkerThreadPool, so threading it is the first fix. The bigger per-tick costs are **dirty-chunk remeshing (35 ms/tick median in a house fire)** and **20 CharacterBody3D on one trimesh (8–10 ms)**. Both need throttling and redesign (below). |
| Why streaming? | Dense 640×256×700 dungeon volume: **109.6 MiB** private bytes. Its meshes (14.2 M vertices): **≈550 MiB** CPU-side. MatterSim: **16 B/cell**. | A 2×2 km world at 1/16 m and 256 high would be ≈244 GiB dense (corrected in the M0 review; an earlier draft said TiB). Streaming plus sparse/paletted bricks and LOD is mandatory. |

**Big finding along the way: Windows 10 E-core scheduling.** This PC (i9-12900K, Windows 10 19045, no Thread Director) often moves Godot's main thread onto an E-core after thread-pool bursts. All single-thread GDScript and C++ work then runs **~2× slower**:
- region build: 3.6 s → 6.8 s;
- cottage: 80 → 165 ms;
- dungeon: 5.5 s → 12.9 s;
- house-fire tick: 76 → 133 ms.

Every primary number below was taken with the process **pinned at creation to the 8 P-cores (affinity mask FFFF)**; the unpinned numbers are kept for comparison. The game needs a mitigation on Windows 10: keep the main thread and sim thread off E-cores, or disable power throttling for them. Record this as an M3 gate.

**Determinism bug found (pre-existing, `ours/game`, not fixed here since that tree is read-only for this work):** `RegionBuilder` does not give the same voxels twice. `region_builder.gd` `_forest()` runs fern rows on WorkerThreadPool. `flora.fern()` writes voxels into neighbouring rows while other rows test `volume.get_voxel(x, h + 1, z) != 0`, so the result depends on thread timing. Two builds in one process hash differently (`region_build_repeatable: false`). This breaks §3.4 / Invariant 1 ("voxels are a pure function of …") and must be fixed before M1 Track V goldens. Either do two passes (decide, then write) or partition rows so that fern footprints never cross rows.

---

## Machine and method

- **CPU:** i9-12900K (8 P-cores with HT = logical 0–15, 8 E-cores = logical 16–23; 24 logical). 32 GB RAM.
- **GPU:** RX 9070 XT. It was not used: everything ran `--headless` with the dummy renderer.
- **OS:** Windows 10 19045.
- **Engine:** stock `Godot_v4.8-beta5_win64_console.exe`, with `realm_voxel.windows.template_debug.x86_64.dll` copied from `game_bin/` (08:58 build, which has MatterSim).
  - godot-cpp `template_debug` builds with `-O2` (optimize=speed_trace). A `template_release` build was not measured.
- **Project:** `spikes/perf/`, a robocopy of `ours/game` plus tools:
  - `tools/perf_common.gd`: stats and process memory;
  - `tools/perf_a.gd`: spike (a);
  - `tools/perf_a2.gd`: build_chunks thread scaling with user/kernel CPU time;
  - `tools/perf_b.gd`: spike (b);
  - `tools/perf_c.gd`: spike (c);
  - `tools/diag_slowdown.gd`: the E-core diagnosis;
  - `tools/dump_palette.gd`;
  - `cpp/mesh_bench.cpp`: the native mesher/collision comparison, cross-compiled with `x86_64-w64-mingw32-g++ -O2`, run natively on Windows.
- **Runner:** `run_spike.ps1 <tool> <tag> [args]`.
  - `$env:PERF_AFFINITY=<hex>` pins the process **at creation** through `cmd start /affinity`. Setting `ProcessorAffinity` after launch does not work, because `_console.exe` is a wrapper that spawns the real exe as a child. The first affinity sweep fell into this trap and was discarded.
  - Raw JSON and logs: `spikes/perf/results/`. CPU load samples: `results/load.log`.
- **Timing:** `Time.get_ticks_usec()` around each call (C++: `steady_clock`). p95 is nearest-rank, so p95 of 5 samples is the max.
- **Repeats:**
  - ≥5 repetitions of every timed call;
  - per-section and per-chunk stats pool all sections × 5 reps;
  - spike (c) runs 300 scenario ticks per process, with 5 processes (cottage), 3 (street, region_q) or 1 (unpinned).
- **Background load:** before and after each run, `Get-Counter '\Processor(_Total)\% Processor Time'` took 3 × 2 s samples. Total CPU was **2.7–13.7 %** (≈0.7–3.3 of 24 threads busy with other agents and the OS).
  - The highest readings were perf_b pinned (12.0 % before, 3.2 % after) and perf_a pinned (10.3 % / 9.1 %). These are light, but they add noise to the threaded results.
- **Threads:** `build_chunks` always starts `hardware_concurrency()` = 24 threads. That is the code under test, and it ran in short bursts.
- **Not measured:** real GPU upload. In headless mode, `add_surface_from_arrays` does the CPU packing into the dummy renderer, which gives a lower bound for the main-thread commit. The M3 "upload < 4 ms/frame" gate needs a windowed run.

---

## (a) VoxelVolume: mesh, collision and sky per 64³ section

Input: the real region from `RegionBuilder.build()`, 768 × 256 × 704 voxels at 1/16 m.
- 5.46 M faces in total.
- Sections (12 × 4 × 11 = 528): 164 empty, 12 full, 352 mixed.
- Faces per non-empty section: median 14,578, max 56,504.

`VoxelVolume.build_mesh/build_collision` mesh columns (x/z range, full height), so two views were measured:
- **A1, column regions:** 64 × 64 columns × the full 256 height (= 4 stacked sections), exactly as `build_chunks(64)` slices the volume.
- **A2, isolated sections:** each non-empty 64³ section copied with a 1-voxel neighbour border into a 66³ volume (the M1 "66³ padded copy"), then meshed over columns 1..65.
  - The y-border rows are meshed too, so this slightly over-counts: up to 4,096 extra top faces on full sections.

Results: ms, single call on one thread, **pinned to P-cores** (unpinned run in brackets). The max column is from the pinned run (`perf_a_pcore.json`); an earlier draft took it from the unpinned `perf_a_r5.json` by mistake (M0 review N1).

| What | n | median | p95 | max |
|---|---|---|---|---|
| A2 section `build_mesh` | 1820 | **7.24** (14.07) | **20.67** (37.45) | 31.7 |
| A2 section `build_collision` | 1820 | **15.25** (23.73) | **18.01** (27.81) | 19.2 |
| A2 section mesh + collision | 1820 | **23.68** (39.48) | **36.98** (62.69) | 48.1 |
| A2 section `bake_sky()` isolated 66³ (no neighbours; 729 sky cells) | 1820 | 0.63 (1.05) | 0.73 (1.27) | 0.8 |
| A3 `bake_sky(section)` on the full region (with neighbour occupancy; recomputes sky ±24 cells = ±12 m) | 255 (51 sections × 5) | **41.1** (64.2) | **86.7** (137.3) | 123 |
| `bake_sky` for a single dug voxel (one 8³ cell + ±24-cell neighbourhood) | 20 | 10.3 (16.3) | 45.8 (71.7) | 46.8 |
| `bake_sky()` whole region (96 × 32 × 88 = 270 k sky cells) | 5 | 374 (595) | 375 (596) | — |
| A1 column (4 sections) `build_mesh` | 660 | 21.4 (38.5) | 44.2 (78.2) | 69.8 |
| A1 column (4 sections) `build_collision` | 660 | 92.8 (140.6) | 106.1 (147.3) | 173 |
| A1 column: ArrayMesh commit only (re-adding the same arrays; serial, main thread, dummy renderer) | 132 | 3.94 (6.16) | 8.21 (13.32) | 11.3 |

**Threaded whole-region `build_chunks(64)`** (132 chunks = 528 sections; ms; 5 reps):

| Affinity (cores) | no collision: median / p95 | with collision: median / p95 |
|---|---|---|
| 1 logical CPU | 3049 / 3064 | 16510 / 16534 |
| 4 P-cores (8 threads) | 2993 / 3012 | 6508 / 9263 |
| **8 P-cores (16 threads)** | **1572 / 1588** (perf_a pinned: 1684 / 1825) | **2388 / 2411** (perf_a pinned: 2554 / 2669) |
| 8 E-cores | 2500 / 2508 | 5936 / 5943 |
| all 24, unpinned | 1628 / 2528 | 5830 / 6000 (the first call is 2416; later calls ~5.8 s) |

Serial reference, same process, P-cores: build_mesh over all columns takes 3.0 s; build_collision takes 11.7–12.1 s.

- **Throughput on 8 P-cores:** 528 / 2.39 s ≈ **220 sections/s** with collision, or ≈**336 sections/s** mesh-only.
  - Per mixed section: 352 / 2.39 s ≈ 147/s.
- **Scaling:** mesh-only scaling is poor: 1 CPU → 16 threads is only 1.9×.
  - User CPU is about 2.6 s, against 3.0 s wall on 1 CPU. Kernel time is 0.5–2.8 s per call and grows with thread count.
  - This fits a serial `commit_surfaces` phase (≈0.5 s) plus allocator contention from growing Packed*Arrays one element at a time through GDExtension. The worst unpinned calls (e.g. 2.4 → 5.8 s with collision) also show E-core tails.

**Native comparison** (`cpp/mesh_bench.exe`: same algorithms with reserved std::vector buffers; pinned; 5 reps; ms):

| What | median | p95 |
|---|---|---|
| section mesh (66³ padded, same as A2) | **2.84** | **4.82** |
| section greedy collision | 15.10 | 17.84 |
| section mesh + collision | 17.81 | 21.94 |
| whole region, mesh + collision, 1 / 4 / 8 / 16 / 24 threads | 12970 / 3284 / 1751 / **1088** / 1125 | — |

The native mesher is 2.5–4.3× faster than the extension mesher, which is dominated by per-element `Packed*Array::push_back` calls through the engine. The native version scales 12× to 16 threads.

The greedy collision pass is algorithmically slow (≈15 ms/section even native). It builds a byte mask for 6 directions × 64 slices, reads voxels through bounds-checked, cache-hostile strides, and runs on every section.

**Implications for streaming (M1/M3):**
1. **15 ms p95/worker is reachable for mesh** with native buffers (4.8 ms p95 measured). It is **not reachable with collision for every section** or **sky with neighbour recompute per section**. Collision only within the physics radius (one or two sections around actors), built with a bitmask greedy pass, is a design requirement. A 64-bit column-mask greedy pass would be typically ~1 ms (*estimate, not measured*).
2. **Sky:** the measured cost per sky cell is ≈1.4 µs (whole region: 374 ms / 270 k cells; isolated 66³: 0.63 ms / 729 cells ≈ 0.9 µs).
   - A new section's own 8 × 8 × 8 = 512 sky cells cost ≈**0.5–0.7 ms** (*estimate*).
   - The expensive part is the ±24-cell neighbourhood (≈100 k cells, p95 87 ms), which is only needed when occupancy *changes*.
   - Design: "sky only on change", deferred and time-sliced over frames, and capped to the visible ring. Plan §6's "sky only on change" fallback is the one we take.
   - Bigger bricks don't help sky, because sky cost scales with the ±24-cell reach and not with brick size.
3. **Commit/upload:** ArrayMesh commit is ≈1–2 ms per section, serial on the main thread, even with the dummy renderer.
   - At a 4 ms/frame upload budget, that is ~2–3 sections per frame. A run at 6 m/s with a 48 m full-detail radius needs ≈150 new sections/s (25 × 4 sections per 4 m of travel, *estimate*), which is about 2.5 sections per frame at 60 fps.
   - That is tight. Pre-pack the surface buffers on workers (`RenderingServer.mesh_add_surface` with packed formats), cull empty sections, and keep the full-detail radius ≤ ~48 m with the 1/4 m LOD ring beyond it, as the plan says.
4. Region builder terrain (GDScript, threaded rows) is 1.41 s for the region, ≈2.7 ms wall per section-equivalent. TerrainFn in C++ (M1) will be far cheaper, but it is not measured here.

## (b) GDScript content builders

Pinned to P-cores, ms. Repetitions are 7 for the cottage, 5 for slice/region/dungeon, 20 for characters. Unpinned numbers are in brackets from earlier runs, where the main thread migrated to E-cores.

| Builder | median | p95 |
|---|---|---|
| **CottageBuilder.new(vol, pal, HOUSE, 41).build()** (one 65 × 49-voxel timber-and-thatch house) | **80.0** (≈79 in a fresh process; 165–180 after E-core migration) | 81.2 |
| same house, into the 768 × 256 × 704 region volume | 79.0 | 80.3 |
| SliceBuilder.build() (320 × 200 × 320 tile, incl. cottage) | 471 | 493 |
| **RegionBuilder.build()** (768 × 256 × 704) | **3607** (6784 unpinned, reps 2–5; the first build was 3446) | 3637 |
| **DungeonBuilder.build()** (640 × 256 × 700) | **5521** (12931) | 5543 |
| Dungeon `bake_sky()` whole / `build_chunks(80)` with collision | 160 / 2001 (255 / 6815) | — |

GDScript call costs:
- `VoxelVolume.set_voxel` from GDScript: **28.7 ns/call**.
- `VoxelPalette.pick`: **219 ns/call**. Palette picking, not voxel writes, dominates builder time.

**RegionBuilder breakdown** (median ms, 5 reps; replicated step by step):

| Step | median ms |
|---|---|
| stream trace | 64 |
| create + palette | 23 |
| **terrain** | **1412** |
| cottage | 79 |
| tile trees and rocks | 203 |
| fence, camp, dressing | 58 |
| structures | 32 |
| **forest** | **1668** |
| shore | 4 |
| water levels | 41 |

The replicated build's voxels do not hash-match a normal build, but two normal builds don't match each other either: that is the `_forest` race described above.

**DungeonBuilder breakdown** (median ms; the replicated build's voxels hash-match the normal build):

| Step | median ms |
|---|---|
| create + fill | 68 |
| carve + dress | 809 |
| stalactites + pillars | 92 |
| tunnel frames | 22 |
| gallery, door, cave-in, hall | 617 |
| **chapel** | **1170** |
| shop | 308 |
| inn | 783 |
| prison | 786 |
| undercroft | 837 |
| grates + floor hole | 0.4 |
| life | 59 |

**Character and prop builders** (median / p95 ms, 20 reps each):

| Builder | median | p95 |
|---|---|---|
| VillagerBuilder (13 × 26 × 8) | 1.25 | 1.32 |
| Villager `build_mesh` | 0.33 | 0.43 |
| TraderBuilder | 5.83 | 5.99 |
| InnkeeperBuilder | 6.36 | 6.46 |
| PrisonerBuilder | 3.19 | 3.29 |
| GoblinPriestBuilder | 4.55 | 4.63 |
| PatronBuilder: 12 inn recipes | 6.97–19.84 (typical ≈11.5) | up to 20.3 |
| SkeletonBuilder: slumped / hung | 2.82 / 2.58 | 2.89 / 2.73 |
| DoorBuilder: all 18 dungeon doors | 16.2 (≈0.9 per door) | 16.5 |

**Implications:**
- A cottage is ≈80 ms, i.e. tenths of a second, not seconds, so the rasteriser port stays where the plan put it ("once builders prove slow"). It is **not** pulled into M3.
- These costs still rule out main-thread building during play:
  - a 30-house hamlet ≈ 2.4 s;
  - a 48-villager contact sheet at patron cost ≈ 0.55 s;
  - the dungeon 5.5 s.
- M3 needs builders on WorkerThreadPool, consuming frozen plans (fine under §3.3 — plans carry their own seed), plus the prefab cache.
- If a hamlet must appear within a streaming ring at run speed, budget ≈80 ms × houses per worker. That is where a C++ rasteriser would pay off (M4+).

## (c) MatterSim: fire, flood and shock with 20 actors

**Cell semantics:** `create(size, voxel_size)`. One sim cell is one voxel of the target `VoxelVolume`; `set_target` requires the same size. `voxel_size` is stored but has no other effect. Each cell costs 16 B (ten u8 arrays, one f32 temperature, one u16 life), plus 1 B for the target volume. Bricks are 16³.

At the game's 1/16 m, the whole region would be 138 M cells ≈ **2.2 GiB**. So MatterSim is a **local bubble**, or runs at coarser cells.

**Scenarios** (`tools/perf_c.gd`; real region voxels; palette groups mapped to materials):
- Material mapping: wood/plank/oak/trunk… → wood; thatch/straw/hay/canvas → thatch; leaf/grass/tuft/moss… → foliage; dirt/path/sand → dirt; plast → plaster; iron; glass; everything else → stone. Material 0 is "air", an oxidizer gas.
- Every scenario: 60 settle ticks, then 300 scenario ticks (10 s at 30 Hz).
- **Events:**
  - three roof ignitions at tick 0;
  - two torch-bearing actors add heat every 0.5 s from 1 s;
  - a flood slab is dropped at 3 s;
  - bucket-chain water lands on the roof every 0.2 s from 4 s;
  - lightning `discharge(150, 0.3 s)` at 5, 6.7 and 8.3 s.
- **Actors:** 20 `CharacterBody3D` (capsule 0.25 × 1.6 m) walk at 1.4 m/s with `move_and_slide()` on a `ConcavePolygonShape3D` built from the bubble's `build_collision`. Each tick, each actor does `sample(pos, 0.5 m)` + `probe()`.
- **Per tick:** `step_once()`, then `take_dirty_chunks()` → `build_mesh` + `build_collision` per dirty 32 × 32 column chunk; then `take_fluid_chunks()` → `build_liquid_mesh` + `build_gas_mesh`; then `get_lights(8)` and `get_arcs()`.
- **Intensity:**
  - "light" uses the ignitions above with normal fuels;
  - "heavy" additionally heats the whole roof (r = 36 cells, 700 °C) and four corner posts, with fuels burning 3× faster. That is a fully involved house: the end census is ≈6 k fire cells, ≈65 k smoke, ≈750 ash.
- Physics engine: project default (`DEFAULT` = Godot Physics 3D).

Pinned to P-cores; ms per tick; median of per-run medians/p95s, with the range across runs in brackets:

| Scenario | cells | sim `step_once` median | sim p95 | settle sim median / p95 | dirty voxel remesh / tick median / p95 | fluid+gas remesh / tick median / p95 | actors move (20) median / p95 | actors sample | **tick total median / p95** |
|---|---|---|---|---|---|---|---|---|---|
| cottage128 light (128×96×128 @1/16 m, 384 bricks; 5 runs) | 1.57 M | **5.15** [5.13–5.25] | 5.65 | 18.1 / 20.4 | 0.003 / 0.004 (≈2.8 dirty chunks per run) | 2.92 / 6.05 | 8.39 / 8.70 | 0.40 | **17.2 / 20.5** |
| cottage128 heavy (5 runs) | 1.57 M | **19.40** [19.19–19.42] | **22.19** | 18.1 / 20.5 | **35.2 / 51.9** (4.0 chunks/tick, max 7) | 10.3 / 12.0 (14 chunks/tick) | 10.26 / 12.26 | 0.46 | **76.0 / 95.3** |
| cottage128 heavy **unpinned** (1 run) | 1.57 M | 33.77 | 37.50 | 17.8 / 20.3 | 57.0 / 90.2 | 19.9 / 23.9 | 22.6 / 25.5 | 0.73 | 132.5 / 171.4 |
| street256 heavy (256×128×256 @1/16 m, 2048 bricks; 3 runs) | 8.39 M | **35.86** [35.69–36.24] | **40.66** | **93.5 / 109.4** | 47.8 / 68.6 | 21.6 / 24.8 | 13.9 / 24.1 | 0.74 | **121.7 / 149.9** |
| region_q heavy (whole region downsampled 192×64×176 @1/4 m, 528 bricks; 3 runs) | 2.16 M | **5.09** [4.96–5.10] | 5.68 | 32.9 / 34.6 | 0.002 / 1.68 | 1.53 / 3.06 | 3.51 / 4.46 | 0.12 | **10.4 / 13.0** |

Per-chunk costs:

| Scenario | dirty voxel chunk (32 × 32 columns × full height, mesh + collision) median / p95 | fluid chunk (liquid + gas mesh) median / p95 |
|---|---|---|
| cottage128 | 8.9 / 10.0 | 0.47 / 1.5 |
| street256 | 11.4 / 12.9 | 0.61 / 2.5 |
| region_q (16-column chunks) | 1.65 / 2.3 | 0.10 / 0.37 |

Other measurements:
- **Sim-step curve** (cottage128 heavy, median per second of the scenario, ms): 11.5, 12.3, 13.5, 16.8, 18.9, 19.6, 20.6, 21.0, 21.4, 22.2. The cost grows with smoke volume; there are 166 awake bricks on average, max 198 of 384.
- **Per-brick cost:** ≈0.12 ms per awake brick when busy (19.4 ms / 166). Settling bricks cost ≈0.05 ms (18 ms / 384).
- **Setup** (cottage128): `import_volume` 2.1 ms, `set_target` 2.2 ms, actor trimesh 110 ms (17,156 triangles), initial `build_chunks` 31 ms.
  - street256: import 10.4 ms, set_target 11.6 ms, trimesh 748 ms.
- **Memory:** `MatterSim.create` added **24.1 MiB** for 1.57 M cells and **128.4 MiB** for 8.39 M cells (= 16 B/cell, as computed). region_q: 33.1 MiB.

**MatterSim budget against the 30 Hz exit question:**
- **The sim alone fits one house at 1/16 m on one core:** 5 ms for an ordinary fire, 19–22 ms for a fully involved house. That is under the 33.3 ms tick if it runs on its own thread (`start_step`/`finish_step` already has that shape), but not on the main thread alongside a 16.6 ms render frame.
- **A burning street (256×128×256) does not fit single-threaded:** 36–41 ms, and the import settle is 93 ms/tick for 2 s.
- **Fixes:**
  - Restore the reference's parallel passes: bricks within a pass are disjoint, so WorkerThreadPool gives roughly ×5–6 on 8 P-cores (*estimate*).
  - Don't wake every brick on import (awake = 60 for all bricks today → the 18–93 ms settle), or seed bricks asleep unless they hold non-static material.
  - Use the focus radius so that only bricks near actors and events step.
- **The biggest per-tick cost is not the sim but the remesh of changed terrain voxels.** In a house fire that is 35 ms/tick median, 52 ms p95 (9 ms per dirty chunk, ≈⅔ of it greedy collision). Fluid/gas meshing adds 10 ms. The budget design:
  - remesh dirty voxel chunks at ≤10 Hz, on workers, capped at N per frame;
  - rebuild collision only for chunks inside the actor ring, and only for structural changes (solid ↔ non-solid);
  - rebuild gas meshes at 10–15 Hz, interpolated in the shader;
  - with the native mesher from (a), voxel remesh drops ≈3× before any of this (*estimate*).
- **Actors:** 20 `CharacterBody3D.move_and_slide()` against one large trimesh cost **8–10 ms/tick** (≈0.45 ms each) on Godot Physics, or 14–24 ms with the street's bigger mesh.
  - That will not scale to the Bubble tier's 50–150 agents.
  - Options: per-chunk shapes (or Jolt) for the player and Focus actors, plus a voxel-grid kinematic mover (direct `get_voxel` / column-top queries) for Bubble NPCs.
  - Actor sim queries (`sample` + `probe`) are cheap: 0.4–0.7 ms for 20.
- **Coarse world sim (1/4 m) works as a separate layer:** a whole-region fire, flood and shock costs 5 ms/tick of sim and 10 ms/tick in total. A two-level MatterSim fits the owner's "fire can burn towns, with visible remediation" decision: a coarse region field for spread and smoke, plus a 1/16 m bubble around the player for detail. *(M0 review: SIM_CONTRACT §1.3 keeps MatterSim inside the Bubble and fire abstract outside it; this coarse layer is recorded as a candidate Bubble-ring LOD for M4+, not adopted.)*

## Memory: why streaming is required

Dense 640 × 256 × 700 dungeon volume (114.7 M voxels, 89.2 M solid). Process memory in MiB (private bytes; Godot static in brackets):

| Stage | Private MiB | Godot static MiB |
|---|---|---|
| process before | 78.7 | 48.8 |
| after `VoxelVolume.create` | **188.3 (+109.6)** | 48.8 |
| after `DungeonBuilder.build()` | 189.1 | 49.1 |
| after `get_data()` copy | 298.9 (+110) | 158.5 |
| after `build_chunks(80, collision)` of the whole dungeon (72 chunks, 14.24 M vertices, 21.36 M indices, 2.36 M collision vertices) | **849.5** | 706.4 |

The volume's storage is a `std::vector` on the CRT heap, which `OS.get_static_memory_usage()` does not see; hence the private-bytes column. The meshes are ≈550 MiB in Godot memory with the dummy renderer. Estimated uncompressed (56 B/vertex + 4 B/index): 842 MiB; collision ≈27 MiB.

Extrapolation at 1 B/voxel dense (*estimate*):

| Volume | Size |
|---|---|
| region 768 × 256 × 704 | 132 MiB |
| 300 m × 16 m × 300 m bubble at 1/16 m | ≈5.5 GiB |
| 2 × 2 km × 16 m world | ≈244 GiB (32,000² × 256 B) |

Section-level sparsity in the real region is modest (31 % of sections empty, 2 % full), because hilly terrain in a 256-high volume fills most 64³ sections. That argues for 32³ bricks (uniform / paletted / dense) and the 1/4 m LOD ring beyond ~48 m, exactly as M1 Track V specifies.

Mesh memory is the larger problem: 14 M vertices for one dungeon. Streaming must also evict meshes, and the LOD ring must cut vertex counts, not only voxels.

## Raw files

`spikes/perf/results/`:

| Spike | Files |
|---|---|
| (a) | `perf_a_pcore.json` (primary), `perf_a_r5.json` (unpinned) |
| thread scaling | `perf_a2_aff2_{1,4P,8P,8E,all}.json`, `perf_a2_cpu.json` |
| (b) | `perf_b_pcore.json` (primary), `perf_b_r5.json` / `perf_b_region_r5{b,c}.json` (unpinned, E-core-affected) |
| (c) | `perf_c_{cottage128_light,cottage128_heavy,street256_heavy,regionq_heavy}_N.json`, `perf_c_cottage128_heavy_unpinned.json` |
| native mesher | `mesh_bench_pcore.json` |
| E-core diagnosis | `diag_slowdown_{1,pcore}.json` |
| CPU load per run | `load.log` |

The `perf_a2_aff_*.json` files (first sweep) are **invalid**: the affinity was not applied (wrapper process).
