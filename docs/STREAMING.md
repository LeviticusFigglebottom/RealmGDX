# M3 streaming foundation (TerrainFn, rings, LOD, far field, collision fence)

Status 2026-12-11. Code: `gdx/src/stream/sm_core.*` (map, terrain, LOD/far builders, seam check),
`gdx/src/terrain_streamer.*` (TerrainStreamer + PrefabCache, registered classes), API in
`gdx/docs/STREAMING_API.md`. Native tests: `gdx/tests/stream_tests.cpp`. Spike: `spikes/stream/` (own project and
bin). Results: `spikes/stream/results/` (`walk.json`, `walk_*.png`, `seam_skirts{0,1}.json`, `seam_s*.png`,
`fall.json`, `fall_legacy.json`, `adv.json`, `adv_legacy.json`, `seamat.json`, `native_all.txt`; the fall, adv,
seamat and native files are from the 12-11 fix pass). Machine: i9-12900K (16C/24T), RX 9070 XT, D3D12, Godot 4.8-beta5.

**Measurement caveat.** During every windowed run below, the other workflow had 2-3 Godot processes of its own
running on the same machine (game/ test suites). Frame and main-thread numbers are contaminated by that load and
vary run to run (the same 2 km walk gave frame p95 43 ms in one run and 59 ms in the next). Worker-side job times
are more stable. They need a re-run on an idle machine before anyone quotes them as final.

## What is built

* **WorldMap / TerrainFn.** A seeded 256 x 256 map of 16 m cells (4 km square, centred on the origin):
  temperature, rain and elevation fBm, biome chosen by each biome's placement ranges (from `data/biomes/*.json`,
  loaded by `spikes/stream/world/biome_loader.gd`), and blurred one-hot weights (radius 3 cells) so biome
  transitions blend. Height is bilinear over a 4-voxel lattice of the biome-blended height plus a small bump term,
  with vertical scale 0.7 voxels per map metre. Strata are top, sub, deep, then stone. Ground cover is placed per
  column by hash. Flora (oak, birch, pine, bush, fern, boulder, stump) sits on a 64-voxel anchor grid, scanned 60
  voxels out so it is a pure function of the section. Biomes in the spike: temperate_meadow, mixed_forest and
  pine_upland. Seed 7 map: meadow 19,408 cells, forest 16,955, pine 29,173. Data the generator cannot realise yet
  (wheat fields, hawthorn, bluebells, fallen logs, mushrooms) is listed by the loader and skipped.
* **Streaming ring.** This is the existing `vw::World` (64^3 sections, column streaming, focus set) with
  N focus points. The spike runs 2 (a walker and a flyer). Full-res mesh ring radius 10 sections (40 m), collision
  radius 2 round each actor. Mesh conversion and RenderingServer mesh creation now happen on the streamer's pool.
  The main thread only creates instances and flips visibility. Collision shapes are built on the main thread
  nearest-first under a per-frame budget (`collision_budget_usec`, 1.5 ms, at least one per frame).
* **LOD ring, 1/4 m cells.** Column tiles (4 m) cover a 4-section band beyond the full-res ring, and chunk tiles
  (16 m = 4 x 4 columns) reach out to 8 chunks. `lod_top` is ceil4 of the max ground over the footprint grown by
  one voxel, so a LOD tile is never lower than the full-res column next to it. Every tile edge gets a downward skirt
  from min(own top, neighbour top) to 2 voxels below the lower edge ground. Flora is stamped into the tile's
  one-cell padding (for AO and canopy openness), but a padding cell culls the tile's outward side face only up to
  the neighbour's ground top while the face is in the tile's own ground band. Before the 12-11 fix, a boulder,
  trunk or fern in the padding culled the face between the skirt top and the tile's own top. That was a crack
  wherever the neighbour was drawn at full res (verification F1). Display is swapped per chunk
  (NONE/NEAR/CHUNK) in one frame. A full-res column is shown only when all its non-empty sections are uploaded and
  its chunk and the 8 neighbouring chunks are NEAR.
* **Far field + fog.** 128 m tiles of 2 m cells, 8 tiles out. Each vertex is the floor of the minimum sampled
  height within +-1 cell, minus 24 voxels, so the far field is always below the real ground and is drawn under
  everything. Depth fog runs from 160 to 1150 m.
* **Prefab cache stub.** `PrefabCache` (FNV keys, zstd in memory, PFB1 files) and `place_prefab*` (stamps blocks
  into generation through a copy-on-write list). A prefab must be placed before its area streams in.

## Exit criteria vs measured

| criterion | measured | verdict |
|---|---|---|
| scripted 2 km walk/fly, no hitches | 2,000 m walked (physics walker, 10 m/s) + 2,000 m flown (10 m/s), 2 focus points, 221 s, 0 falls, 0 unstuck hops, 3 biomes crossed (pine 0 m, forest 586 m, meadow 1016 m, forest 1732 m). **Frames: p50 21.3, p95 58.8, p99 86.0, max 194 ms; 2,057 of 8,116 frames over 33.3 ms** (earlier run with 2 LOD threads: p95 43.5, 1,056 over 33 ms) | **FAIL** |
| section gen p95 < 15 ms per worker | TerrainFn generate+encode+occupancy p95 **1.60-1.61 ms on each of 6 workers**, max 4.4 ms (282k sections). Native 1 thread: p50 0.65, p95 1.99 ms | PASS |
| (mesh job, existing mesher) | p50 5.6, p95 12.5, max 45 ms (73k jobs) | under 15 ms p95 |
| GPU upload < 4 ms/frame | main-thread `upload_ms` (drain + collision shapes + instance creation) **p50 1.41, p95 20.9, max 116 ms**. Single apply items p95 0.02 ms but p99 6.7 ms, max 104 ms. Worker-side RS mesh creation (`section_upload_job_ms`): p50 7.1, p95 14.0 ms, off the main thread | **FAIL** |
| seam test, numeric | native: skirts on, 400 tiles / 102,400 edge rows, **0 uncovered**; skirts off, 85,701 uncovered (the check sees cracks). **Seed/flora sweep (fix pass 12-11):** seeds 1-12 x flora 1x/2x + seeds 3, 7, 424242 at 3x, 27 configs x 400 tiles = 2,764,800 edge rows: **0 uncovered** (before the fix: 68 rows / 272 voxels in 9 configs). Live `check_seams()` at the F1 repro spot (seed 7, flora 1x, focus columns (40,9..6)): **0 of 5,376-5,632 rows** in all 4 audits (before: 16 rows / 64 voxels in 3 of 4). Live during the 2 km walk (before the fix), 3 audits: 0 uncovered of 11,136-11,392. Seam scene, 3 spots: skirts on 0/5,376; skirts off 4,211-4,779/5,376 | PASS (after the F1 fix) |
| seam test, render | magenta background, no far field, 48 views across the full-res/LOD border at 3 spots, background enclosed by geometry counted as cracks: skirts on 876 px, skirts off 864 px, at the same 22 views. Viewed `seam_s1_0_45_0.png` and `seam_s0_0_0_2.png`: no visible gap at the border. The enclosed pixels are sky between tree canopies at the horizon | **inconclusive.** The render probe does not tell skirts from no skirts at these vantage points; only the numeric check is a real gate |
| chunk-invariance | alone vs 3x3 vs 7x7 (8 threads vs 1, off-centre) vs random load order seeds 1-3: bytes, sky and mesh IDENTICAL; 32/32 sections of 3x3 vs 7x7 identical; flora/prefab stamping vs a brute-force reference: 308,568 plant + 98,280 prefab voxels, 0 differing; LOD tiles serial vs 4 threads shuffled 16/16 identical; chunk tile = union of its column tiles | PASS |
| collision under every walkable surface before reach (fence + nearest-first + safety net) | coverage rays every 4 voxels over the fenced 3x3 columns at 3 spots: **0 missing of 6,912**. Walk: 0 falls, max depth below the ground 0.8 mm, 733 fence-hold frames | PASS |
| fall sweep (`mode=fall`, rerun 12-11 after the F2 fix) | real-time headless: **192 real 15 m drops, 192/192 airborne, 0 falls** (a third on section border lines, an eighth on corners; the gate now requires every drop to be airborne); coverage 0 missing of 6,912 rays; 8 teleports 400-900 m into unloaded ground with **0 falls** (spawn hold 32-37 frames); 25 m/s sprint over 400 m in 25.8 s with **0 falls** (fence held 573 frames); 2 min seeded random walk with **0 falls**. `legacy=1` FAILS: drops 1 fall, teleports 8/8, sprint 1 (then wedged: 9.6 m in 60 s), random walk 5 | PASS |
| adversarial fall sweep (`mode=adv`, seed 7, seeded 120-250 ms stalls on 5% of frames) | real 15 m drops 192/192 airborne, 0 falls; 2 walkers apart at 25 m/s for 20 s (49 stalls) 0 falls; walker B teleported 300-900 m away 7 times while A sprints 0 falls; sprint along a section border line (off the line by at most 0.43 mm) 0 falls; sprint along a corner diagonal 0 falls; run past the map edge to x = 2,150 m 0 falls. **Total 0.** `legacy=1`: 10 falls (B 7/7 teleports, border 1, diagonal 1, edge 1) | PASS |

Static frame cost (settled view at the start, uncapped fps): flora 2x with LOD shadows gives 9.9 ms p50 and 51M
primitives. Flora 1x without LOD shadows gives 6.7 ms. Sun shadows off gives 4.3 ms. Shadows on the full-res
foliage are most of the GPU cost. The spike defaults to flora 1x.

## Where the hitches come from (main thread, 2 km walk)

| part | p50 | p95 | max (ms) |
|---|---|---|---|
| `update_ms` total | 6.6 | 35.0 | 150 |
| `vw::World::update` (existing scheduler) | 1.0 | 10.8 | 110 |
| upload (drain + collision + apply) | 1.4 | 20.9 | 116 |
| collision shape build (each) | 0.01 | 5.9 | 11.8 |
| visibility resolve | 1.4 | 7.6 | 63 |
| LOD/far scheduling | 0.3 | 0.7 | 3.5 |

The native run (no rendering, `stream_tests.exe stream 1 6`, 1 km, 2 focus points) is already over budget on its
own: update+drain p95 10.7 ms in the verifier's run and 12.1 ms in the fix pass's run (both with other Godot
processes on the machine). An earlier draft of this section said "about 7 ms"; that was wrong. So the scheduler is
over budget before any upload or visibility work, and contention explains only part of the windowed numbers. The
windowed run is much worse again, and single
RenderingServer calls (instance create/free) take up to 100 ms. That points to contention between the pool
threads creating meshes, the render thread and the main thread (on top of the other workflow's Godot processes).
Moving mesh creation to workers cut the upload p95 from 15.7 to 5.3 ms on a 0.3 km run. The full 2 km is still
over budget.

Next steps (not done):
1. Re-measure on an idle machine.
2. Cap worker-side RS mesh creation per frame, or create meshes on the render thread with `call_on_render_thread`.
3. Make `vw::World::update` incremental. Its p95 is 11 ms with 2 focus points; changing it needs the
   run_ours/run_matter gates.
4. Make the visibility resolve incremental (dirty chunks only).
5. Turn off shadows on cover and flora beyond about 20 m.

## Fix pass 2026-12-11 (independent verification findings)

| finding | status | fix | gate (before -> after) |
|---|---|---|---|
| F1 seam cracks with skirts on: other seeds and the default flora 1x (the seed-7 flora-3x test hid them) | CONFIRMED, fixed | `build_lod_tile`: a padding cell culls an outward face only below the neighbour's ground top, while the face is in the tile's own ground band. Flora-on-flora faces stay culled, and the seed-7 chunk tile keeps 9,059 quads | `stream_tests.exe seam_sweep` (also in `seam` / `all`): 27 configs, 68 -> **0** uncovered rows; named tile (40,20) -z seed 7 1x 8 -> 0. Live `mode=seamat` (fx=40 fz=9): 16 -> **0** rows in each audit. The builder's single "transient 4 rows" audit was very likely this bug |
| F2 "15 m drops" never dropped (teleported() re-spawns and the fenced spawn snaps to the ground) | CONFIRMED, fixed | `StreamWalker.lift(h)` raises a live body. The drops spawn on the ground first, then lift. Points on section borders and corners | `mode=fall` now counts drops that were really airborne (>= 14 m up, >= 30 frames off the floor) and fails unless all of them were. After: 192/192 airborne, 0 falls; legacy 1 drop fall (the old drops gave legacy 0, so they had no teeth). Before: airborne would be 0/192 with the fence (by code: `_spawn` sets y to the hit), not re-run |
| F3 adversarial falls | CONFIRMED PASS; the verifier's scenarios are adopted as `mode=adv` | — | fence 0 falls, legacy 10 (table above) |
| F3b fence cost in movement | PLAUSIBLE, **needs a design call (not changed)** | — | `mode=adv` apart run: walkers held 556 and 579 of 1,200 frames; 504 m planned, 265 m / 259 m covered. Border sprint: 300 m in 19.2 s instead of 12 s. `mode=fall` sprint: 400 m in 25.8 s (573 held frames). At 25 m/s the fence freezes the player about half the time, because collision streaming cannot keep up with that speed. Options for the lead: cap player speed while collision lags (slow down, do not freeze), widen the collision ring ahead of the motion direction, or make collision shapes cheaper (fewer, merged boxes). The fence stays as the safety rule whichever is picked |
| F4, F5 invariance / native / regression | CONFIRMED PASS, rerun on the fixed DLL | — | `stream_tests.exe all` 0 failures; run_ours **239/239 exact**, run_matter **226/226 exact**, 0 summary differences |
| F6 2 km walk / upload budget | CONFIRMED FAIL, not fixed (not a cheap fix) | — | see the table above. Native scheduler p95 corrected in "Where the hitches come from" |
| F7 DLL placement | noted | The fix-pass DLL (1,873,920 bytes) was built in a private WSL directory (`~/sfix`, its own godot-cpp copy, so `~/realm` was not touched). It was copied only to `spikes/stream/bin`. `game_bin/`, `game/bin` and `analysis/probe_ours/bin` were **not** updated; the regression gates ran on a scratch copy of probe_ours | — |

Still open: LOD-to-LOD edges and diagonal tile corners have no numeric check yet. Both tiles take their tops from
the same pure functions, and a culled face there lies between two solid cells, so they are structurally
consistent (PLAUSIBLE OK). The render seam probe is still inconclusive. No idle-machine measurement was made: a
`test_fall.gd` Godot run from the other workflow was going during this pass.

## Fall sweep detail (`spikes/stream/results/fall*.json`)

Run with `--headless --path spikes/stream -- mode=fall minutes=2`. Do not pass `--fixed-fps`: headless frames then
run about 13x faster than real time, so streaming falls behind simulated time. That makes the fence hold forever
and is a test artifact. With legacy=0 every part passed, as in the table. legacy=1 (fence, safety net and fall
guard off) FAILS (12-11 rerun): teleports 8/8 fall through (no collision yet), the sprint falls once (and then
wedges, 9.6 m in 60 s), random walk 5 falls, real drops 1 fall. `mode=adv` (same command with `mode=adv`, about
7 min) adds the verifier's adversarial cases. Coverage rays at settled spots are 0 missing either way, so the failures come
from reaching ground before it has collision. The fence is the fix, and this is the gate.

## Known gaps / what still fails

* **No-hitch walk and upload < 4 ms/frame both fail** (numbers above).
* The render seam probe is inconclusive (see the table). Diagonal tile corners are not separately proven. The
  numeric check covers the 4 edges of each tile.
* Ground cover and flora exist only at full res. The LOD band shows bare tops in the biome top colour. In the
  meadow shot (`walk_1.png`) the full-res/LOD border shows as a line where the grass cover stops. Trees are cut at
  the full-res border, and the far-field step-down at the LOD edge is up to about 1.6 m.
* Prefabs must be placed before their area streams (no re-generation of loaded sections).
* Vertical scale is compressed (0.7 voxels per map metre). The 4 km map ends at +-2 km and is clamped beyond.
* The 12-11 fix-pass DLL is only in `spikes/stream/bin`, so `game_bin` still holds the pre-fix build. The lead
  should rebuild with `gdx/build.sh` when deploying.
* The fence freezes a 25 m/s player about half the time (F3b above). This needs a design call.
* The first spike DLL (built by `gdx/build.sh` into `game_bin`, copied only to `spikes/stream/bin`) is 1.85 MB against
  2.48 MB for older builds. The cause is unexplained (probably build flags). The run_ours/run_matter gates were
  run on it.
