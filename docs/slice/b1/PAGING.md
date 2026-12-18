# B1 S0: how Belorgard becomes a paged 2 x 2 km valley

Spike, 2026-12-16, branch `claude/b1-s0-paging`. One 512 m page stands east of Belorgard in the real game, behind a
switch that is **off by default** (`REALM_REGION=1`, or `opts.region` in `ValleyWorld.build_valley`). It streams in and
out while the player rides, with collision, water, flora and cover.

## 1. Decision

**A hybrid: the GDScript field stays the definition of the world, a small native kernel runs its hot loops, and a pager
written for this terrain streams it. The C++ `TerrainStreamer` is not used.**

- **The look does not change**, because the code that makes it does not change. Pages use Belorgard's own cell rules,
  mesher, flora scatter, cover and water code over another origin. `RegionKernel` (gdx/src/region, 540 lines) is the
  cell pass, the mesher and the collision heights in C++, **bit for bit equal** to the GDScript, Belorgard's meshes
  included. `world/region/tests/test_region_pages.gd` checks it; without the kernel the GDScript runs.
- **Pure GDScript also holds at a gallop on this PC.** With one page open, its streaming frames were as short as the
  kernel's. The kernel is there for headroom: it cuts a page's worker time from about 26 s of CPU to about 4 s (added
  up from the table below). At a page corner up to three pages are wanted at once, and field loading leads block
  loading by 144 m, 13 s at a gallop. Three GDScript pages take about 15 s on this 24-thread machine and more on a smaller one
  (calculated, not measured). It also shortens the wait after a load or fast travel: 1 s against 5 s for the field.
- **The streamer would be a second terrain system for no gain.** It is a 1/16 m world without roads, water bodies or a
  site plan (B1 audit, section 0). The player camera's far plane is 400 m, so there is no far distance where it could
  serve unseen, and the kernel's collision heights already cost only 0.4 ms of worker time per block.

## 2. Numbers

RX 9070 XT, 1920x1080, High, vsync off, debug DLL, editor build of 4.8-beta5, New Journey through the launcher. Six
other lanes were running headless Godot on the same PC, so frame times carry their noise; the control ride shows how much.

### Making a page (512 m, 64 tiles of 64 m)

| | GDScript | native kernel |
|---|---|---|
| cells, one 64 m tile, one thread | 269-295 ms | 4.3-4.9 ms |
| mesh, one 64 m tile, one thread | 88-94 ms | 4.2-5.0 ms |
| the page's field, wall time (low-priority workers) | 5.1-5.3 s | 1.0-1.2 s |
| of that, the design grids (GDScript in both) | 0.8-0.9 s | 0.8-1.0 s |

With the kernel the design pass is what is left: about 6 ms a row, 525 rows, some 3 s of CPU time a page.
One 128 m block on one worker:

| | GDScript | native kernel |
|---|---|---|
| whole job | 484-1030 ms | 124-521 ms |
| of that: ground / collision heights | 280-660 / 88-168 ms | 20-40 / 0.4 ms |
| flora, cover, water (GDScript in both) | 100-300 ms | 100-270 ms |
| from asked for to live | 0.5-1.1 s | 0.15-0.6 s |

### Riding through it

A real mounted gallop down the highroad, x = 30 to 764 and back (11 m/s on the road; the brief's 9.6 is her pace off it).

| | p50 | p95 | worst frame | 1% low | frames over 33 ms | **longest frame that carried streaming** |
|---|---|---|---|---|---|---|
| region off, Belorgard's road only (x = 30 to 252) | 7.4 ms | 11.7 | 26.5 | 52 fps | 0 | - |
| **streaming, native**, east, run 1 | 10.2 | 14.6 | 108.6 | 45 | 2 | not recorded |
| **streaming, native**, east, run 2 | 9.6 | 14.4 | 60.4 | 39 | 9 | **23.1 ms** |
| streaming, native, back west, run 2 | 10.1 | 15.4 | 61.1 | 41 | 4 | 12.3 |
| streaming, GDScript, east | 9.1 | 14.6 | 61.6 | 34 | 16 | 16.6 |
| streaming, GDScript, back west | 10.1 | 15.2 | 75.1 | 33 | 17 | 13.0 |
| control: every block already live, nothing streams | 10.7 | 19.3 | 41.4 | 32 | 15 | 0 to carry |

- **Budget "no frame over 33 ms from streaming": met.** The pager timed each frame that committed or freed a block, and
  the one after it: 23.1 ms at worst on the rides and cold loads of the two runs that recorded it. The frames over 33 ms came when no block was committing,
  they cluster with the drawing step waiting, and the control ride has as many. I put them down to the six lanes sharing the PC, which
  is an inference: no ride was made on an idle machine.
- **Goal "60 fps 1% lows": not met**, with or without streaming. Riding the page costs about 2-3 ms a frame at the median over
  Belorgard's road alone (different ground, so a rough figure).
- Standing at the crossroads while the page loads cold: worst frame 21, 25, 30, 34 and 50 ms in five runs.

### Draw calls (budget 350)

The same view with the page shown and hidden, from the highroad:

| at x | looking east: with / without | looking west: with / without |
|---|---|---|
| 0 | 350 / 300 | 231 / 231 |
| 80 | 283 / 230 | 359 / 361 |
| 160 | 256 / 175 | 354 / 354 |
| 240 | 239 / 142 | 328 / 328 |
| 320 | 244 / 130 | 324 / 296 |

**Not safely met.** The page adds 50-114 calls to a view that faces it. Views back toward the town reach 354-361 (388 on
the ride) on Belorgard alone. With a page behind the town too, those views would pass 400 (calculated). Each distant block costs about seven calls:
ground, undergrowth and up to five species of far trees. Drawing far trees per 256 m instead of per 128 m is the first thing to try.

### Memory

| | measured |
|---|---|
| video memory, page fully live (16 blocks) | 332 MB a page, 21 MB a block |
| of that, ground (2.94 M vertices) | about 100 MB (calculated from the vertex count) |
| of that, undergrowth as merged meshes (5.0 M vertices) | about 170 MB (calculated) |
| main memory, page fully live | 41 MB (the field is about 33 MB of it) |
| the valley without the page | 2.9 GB video, 1.8 GB static |

**2 x 2 km on a 16 GB machine: yes.** Only blocks within 416 m of a player load (kept to 480 m). A player in open country
has at most about 60 live, 1.2 GB of video memory; a split-screen pair far apart has twice that. Fields are held within
700 m: at most 9 pages, 0.4 GB. These totals are calculated from the per-block figures, not measured with 16 pages.

### What was not worth measuring again
`game/bin` holds the **Round 3** streamer: both DLLs contain Round 3-only symbols (`start_seam_audit`,
`poll_seam_audit`, `get_last_frame_profile`), and `7fbaa73c` is the rebuild that put it there, unified with Nav and R104,
which is why the size differs from `docs/STREAMING.md`. The hitch gate was not run again on it.

### Belorgard with the region off
`tools/perf/load_digest_probe.gd`, windowed, base `3dd7b6eb` against this branch: field, collision, meshes, MultiMeshes, records, dungeon
and world are identical. Only `tree` differs, and it differs between two runs of the same code too: the mill wheel has turned.

## 3. The contract

### Coordinates
- **There is one frame: world metres, Belorgard's crossroads at the origin, y up.** Saves, AI, quests, navigation, the
  map and commands store world positions and nothing else. Pages and blocks are derived, never stored with a position.
  At 1 km a 32-bit float still resolves 0.06 mm, so no floating origin is needed.
- `RegionGrid` (world/region/region_grid.gd) owns the arithmetic. **Page** (px, pz) is 512 m, centred on (512 px, 512 pz);
  Belorgard is (0, 0). **Block** is 128 m, 4 x 4 to a page. **Tile** is 64 m, 2 x 2 to a block. **Cell** is 0.25 m.
- 2 x 2 km is x, z in [-1024, 1024]: pages -2..2 on each axis, where the outer ring of pages is half playable country and
  half the rise to the mountains.
- A hamlet is a place in that frame, not a world of its own: `hamlet_idx` stops meaning "which valley is loaded".

### Pages
- **A cell is a pure function of world position and seed.** The design (`RegionDesign`: heights, roads, water, woods) is
  asked by world position; page cells never read another page.
- A page samples its design 6 m past its border. `border_strip(side)` gives the 8 cells (2 m) next to a border without
  building the page. Each page holds its neighbours' strips in `field.border`; the mesher, the collision nodes and
  `height_range` read through them. That is all that makes a seam, and the gate holds it at 0 differing cells.
- The last 8 cells inside a border are never bump-fixed: that pass is ordered, so it cannot be a pure function.
- **Belorgard is frozen.** Its field digest (`6898d1fead23f9c3` at seed 1) does not change with the region on. Only its edge
  meshes and edge collision nodes do, because they now meet ground instead of a drop. A neighbour eases from
  Belorgard's design to its own over its first 96 m.
- A page with a site plan passes pads to the field as Belorgard does. **The kernel does not do pads, nor Belorgard's
  hand-drawn places (falls, square, quarry, strip fields)**: such a page needs the pad loop ported (about 40 lines) or
  its padded tiles left to GDScript (270-590 ms each, on a worker).

### Streaming
- Focus points are every local player's camera (`ValleyWorld._overworld_focus_points`). No code knows "the" player.
- Page field: built inside 560 m, dropped beyond 700 m. Block: wanted inside 416 m, let go beyond 480 m, nearest first,
  two at a time.
- Workers build everything off the tree, at low priority. The main thread commits in steps, 1.5 ms a frame; a step
  may overrun that (worst seen 5.4 ms windowed). **No step may grow with the size of a block**: flora collision is one body per 32 m
  for that reason.
- **The fence:** a block whose floor is not live is a solid box, and `out_of_world` says so. Nothing can fall through
  ground that is not there. `ValleyWorld.ground_y_at` outside live ground answers from the design.
- Under every page lies its far ground, one mesh from the design, always drawn (PLAN_WORLD.md section 6); it is what
  is seen until a block is live. (The spike drew a stand-in per block.)

### Saves
World positions, plus deltas keyed by (page, block) when terraforming and fire come. Field caches are keyed by page, seed and
design version. **A load or teleport must hold the player until the block under them is live.** `ValleyWorld.arrive` does that now (SAFETY.md).

### AI and navigation
Simulate by world position. Off live ground, use the design (`ground_y_at`) and do not move bodies there with physics.
Roads between hamlets come from the region's splines. `TownNav` stays local to each hamlet.

### Dungeons
`DUNGEON_WORLD_OFFSET` is (1400, 0, 0) and "x >= 1360" means "in a dungeon". The world's playable ground ends at 1024 and its ring
at 1536 when the outer pages are open, so **it must move to x = 8192**, one 512 m slot per dungeon along z, and the test must
become `ValleyWorld.in_dungeon(pos)`. The spike did not move it: a page to x = 768 does not reach it. Moved since (SAFETY.md section 3).

## 4. What each +-256 m assumption becomes

| Where | Was | Now or next |
|---|---|---|
| `VoxelTerrainField` | cells over +-256 | done: `x0, z0`, design origin, `border` |
| `VoxelTerrainMesher` | +-256 | done: the field's origin; reads strips at the edge |
| `VoxelOverworld` cover, water, relief tiles | literals | done: the field's origin |
| `VoxelOverworld` flora | lattice over +-256, keeps off the last 3 m | done: `scatter_flora(rect)` on a world lattice |
| `VoxelOverworld` craft, boundaries (`_cell_key`, `clampi(.., 0, 7)`) | Belorgard only | next: per page, with hamlet site plans |
| Far ring | fixed, hole at +-256 | done: from the open pages' edge (+-1280 m) to +-2048 m, and a far-ground mesh per page inside it (PLAN_WORLD.md section 6) |
| Terrain collision | one 1025 x 1025 height map and four walls | done: Belorgard keeps its map; walls only on closed sides; blocks bring their own |
| FallNet, `out_of_world`, `world_bounds` | +-256 | done: the union of open pages |
| `ground_y_at`, `is_walkable`, `query_water_y` | Belorgard's grid | done: routed to the page outside Belorgard |
| `HorseTerrain.on_road`, `ValleyGroundedProps`, `ValleyWaystoneStones` | read `landscape.voxel_field` | next: `ValleyWorld.road_edge_at` and the like; off Belorgard they read its clamped edge |
| District names (`sample_biome` rectangles) | open-ended rectangles | next: region plan. 470 m outside the farmlands the banner still says "East Terraced Farmlands" |
| River and falls (`z < -176`) | Belorgard | next: water bodies as data in the region plan, a level for each |
| Map screen | +-1000 m | fits 2 x 2 km as it is |
| `NX = NZ = 768` legacy ground table | +-24 m | remove |

## 5. How it looks (frames in `frames/`, all from the running game but `y`, a free camera)

- **The seam is not visible**, standing on it, looking along it, back at Belorgard, or from 90 m above (`a`, `b`, `e`, `y`). The
  highroad, its ruts, the terraces and the grass colour run through.
- **The country beyond reads as the same valley**: pine wood, oak wood, meadow, a wooded hill, a mere with reeds and
  willows (`h`).
- What is wrong:
  - Belorgard's old rim is still there: a ridge of close terraces along x = 224 to 256, nearly bare of trees and
    grass. It is in the frozen design. It reads as a low bank, not a fault, but someone will ask why the valley has a lip.
  - The page's closed sides end in the far ring's 8 m blocks: a flat blue-grey wall where the highroad stops (`k`). Belorgard has the
    same edge today. The outer pages must carry the rise to the mountains.
  - The ring's haze is measured from the origin, so near the page it is too pale for its distance.
  - The page has no buildings, people or animals. It is ground to ride over.
  - Seen in passing, not from this work: the HUD compass reads W when the player looks along +x, down the road the
    game calls the *east* highroad.

## 6. Work left for the full lane

In this order; sizes are guesses.
1. `RegionDesign` from the region plan instead of constants: heights, roads, rivers, water levels, woods and biomes per page. Keep
   its interface. Port its noise to the kernel when the pages multiply: the design pass is the largest cost left. Large.
2. Saves and travel: hold the player until the ground is live, the dungeon offset, `hamlet_idx`. Medium, and it blocks play.
   Done on `claude/cloud-d-safety`: SAFETY.md.
3. Pads in the kernel, then site plans, craft and boundaries per page. Large, shared with the hamlet lane.
4. Draw calls: far trees per 256 m, then Belorgard's own views toward the town. Medium, and needed before a second page opens.
   The far ring from the region's edge. Small.
5. Undergrowth as instances rather than merged meshes, if video memory matters on smaller cards. It is about half of a
   page's video memory, and it is the same few shapes over and over.
6. Flora and cover loops in the kernel if blocks must come faster than a horse. Not needed at a gallop. Small.
7. The callers in section 4 that still read Belorgard's field directly. Small.
8. Build both DLLs with the other lanes' gdx changes. The spike's DLLs are built but not committed; both pass the
   bit-parity gate, and the gate also passes on the old DLL through the GDScript path.
