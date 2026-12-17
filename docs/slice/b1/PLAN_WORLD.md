# B1: how the region plan becomes the world

As it stands on `claude/cloud-d-drawcalls2` (2026-12-17, on `claude/cloud-d-plan` `e4f9847e`), written from the code
and from running the tests and the dump tools, seed 1 and the default plan unless said otherwise. The region is off
by default (`REALM_REGION=1` or `opts.region`). Sections 1 to 5 describe what the plan lane built and this lane only
read; section 6 (the far country) is this lane's work; section 8 lists what is not done and what looks wrong.

## 1. The chain

```
RegionPlanInputs.build(seed, settlements, hub, overrides)      the only reader of data/
  -> RegionPlanner.plan(inputs)                                the plan: a Dictionary (PLAN_FORMAT.md, version 1)
  -> RegionDesign.setup(belorgard, seed, plan)                 pure functions of world position
       -> RegionPageField (one 512 m page)                     the design on a 1 m grid, then 0.25 m cells
            -> RegionPager blocks (128 m)                      meshes, water, flora, collision, streamed
       -> RegionPager far ground (one mesh a page), VoxelOverworld far ring     straight from the design
```

`RegionDesign.plan_for` picks the plan: `opts.region_plan` if given, else one planned from the journey's Chronicle
settlements and New Journey overrides, else (no session, or the planner refused) one from the seed and default
inputs. `ValleyWorld.build_valley` hands it to `RegionPager.prepare`.

## 2. What RegionDesign reads from the plan

| Plan key | What the design makes of it |
|---|---|
| `version` | asserted equal to `RegionPlan.VERSION` |
| `bounds.half_m` | `half` (1000 m by default). The open pages are every page within `half + 200 m`: pages -2..2, `ext` = 1280 m. A tiny valley (1600 m) also opens -2..2; a huge one (2800 m) -3..3 to 1792 m (test_region_pages) |
| `basin.skirt_m` | the width over which a page eases from Belorgard's border to its own ground; widened up to 160 m where the two differ by much, so the join is never steeper than about 1 in 7 |
| `basin.exits` (kind `road`) | the gates; a region road that starts on one tells which road kind is the highroad |
| `basin.biome` | `biome_at` inside Belorgard's square |
| `elevation` (`data`, `n`, `cell_m`, `origin`) | the 20 m lattice, read through a quadratic B-spline (nine samples), clamped at the bounds |
| `biomes` (`data`, `n`, `cell_m`, `origin`, `ids`) | per-biome weights, bilinear, read a little off the point (a 36 m wander that widens past the bounds). Each biome's nine numbers (forest, oak, birch, pine, spruce, rock, dry, moss, rough) come from `data/world/region_country.json`, or are derived from the biome's registry file when it is not listed |
| `river` (`points`, `half_width`, `surface_y`, `depth_m`, `basin_range`) | the channel. Inside `basin_range` Belorgard's own widths are used. Past both ends it runs straight on, 16 m a point, at the grade of its last stretch (0.2 to 2 %), and each end adds a gorge to the mountain ring |
| `hamlets` (not `hub`): `pos`, `radius_m`, `ground_y` | level pads, eased over 26 m; no woods on them. Kept as `hamlets` for later lanes |
| `nodes` (`id`) | ids beginning `edge_` mark where a road leaves the valley |
| `roads` (not `basin`): `id`, `kind`, `from`, `to`, `points`, `half_width` | road segments, a bed height at least every 6 m: the ground under the point, never under water, level over a bridge, smoothed, then held to 1 in 6 (highroad) or 1 in 4 (lane, trail). A road that reaches an `edge_` node runs on up its pass, past the last open page, and adds a gap to the mountain ring. Belorgard's own roads and beds are taken from Belorgard as built |
| `bridges` (not `basin`): `pos`, `dir`, `length_m`, `half_width`, `deck_y`, `water_y`, `road`, `id` | the road is pinned to `deck_y` across the bridge; the pager draws a plank deck on trestles and a box to stand on |

Not read by the design: `sites` (dungeon sites), `stats`, `inputs`, `digest`, and the basin's own roads and bridge
(Belorgard builds those itself). Since `e4f9847e` the pads lane's `RegionSites.plan(design)` adds its own sites and
their level pads to the design (`design.sites`, `design.site_pads`; one seeded farmstead on page (1, 0)): PADS.md is
its document. This lane only made the far country respect them: a quad keeps its far trees off a site exactly as
the block does, and the far ground stays under a pad's level.

Added by the design, not in the plan: detail under the 20 m lattice (rolling ground 140 m and 50 m across, scaled by
the biome's roughness, calmer by the river), the stands and glades of the woods, the mix of tree species per tree,
the water levels (the river comes down in 0.25 m steps from Belorgard's upper and lower river, so a level is a pure
function of the place), and everything past the bounds (section 5).

Inside Belorgard's square the design is Belorgard's own, frozen: `test_region_pages` checks that its field digest
with the region on equals Belorgard built alone.

## 3. The kernel port and how bit parity is tested

`RegionDesign`'s arithmetic is doubles and + - * /, sqrt, floor and comparisons in a fixed order, and
`ValleyLandscapeBuilder._vnoise` is integer hashing and the same. `RegionDesignKernel`
(`gdx/src/region/region_design_kernel.cpp`, 336 lines) repeats it: `setup(data)` takes every table as one
Dictionary, `height_at`, `heights(xs, zs)`, `node_values(x, z)` (the height and the 21 numbers of `node()`).
`RegionKernel` (674 lines) is the page's design rows, cells, bump scan, mesher and collision heights. Without the
extension, or with a kernel of another ABI (`RegionPageField.KERNEL_ABI` 2), the GDScript runs; it is the reference.

`test_region_pages` (39 checks on the final base, all pass; the numbers below are from the run on `643f7514`, 33 checks):

- native design grids equal GDScript's in every bit: 7 pages, 11 float grids and 2 byte grids, 1,929,375 nodes
  (545 ms a page native, 4,813 ms GDScript);
- native design nodes equal GDScript's as doubles at 3,923 points out to 1,980 m, every one of the 22 numbers.
  (The same check also compares `heights()` with `sample_height()`; with the kernel present both sides of that are
  the kernel, so it proves only that the batch call equals the single one.)
- native cells equal GDScript's (7 tiles of the river page: 5.6 ms against 340 ms a tile); the native bump scan
  leaves the page the GDScript's does; native meshes equal GDScript's, Belorgard's included; native collision
  heights equal GDScript's.

This lane added one more: `test_region_far` builds a page's far ground from the GDScript design and from the kernel
and compares the arrays byte for byte.

Not tested anywhere: Windows against Linux. The parity is native against GDScript on one machine; that the two
operating systems give the same bits rests on the arithmetic being IEEE doubles without library calls other than
sqrt. A plan digest and a page digest taken on both would settle it.

## 4. Pages and their corners

- A page's cells are a pure function of world position and seed. It samples its design 6 m past its border and
  holds its eight neighbours' strips (8 cells, 2 m) in `field.border`; a strip is computed without building the
  neighbour. Next to Belorgard the strip is Belorgard's own edge cells.
- On the outermost pages a corner can have no page beyond it while a side has; `RegionPager.close_corners` then
  repeats the side strip's end cells, which is what the page on that side sees when it clamps at its closed border.
- The test: 0 of 192 strips differ (4 sides and 4 corners of 24 pages); Belorgard holds the strips of all eight
  neighbours; collision floors meet exactly over 40 pairs of pages; the design on a border line is the same from
  both pages; 15 road and river crossings of page borders, tallest step 0.25 m on a road, 0 on the river bed.
- Streaming is PAGING.md's: a field within 560 m, blocks within 416 m, two block jobs at a time, the fence until a
  block's floor is live. `test_region_sweep` rides the focus across the whole valley (10 checks, pass).

## 5. The outer pages' rise

`RegionDesign._rise(x, z)` is added to the ground from about 80 m inside the plan's bounds outward:

- the climb starts along a line that wanders some 50 m either side of the bounds (a square with corners rounded on
  260 m), in spurs and re-entrants;
- first a foothill of 38 to 70 m over 96 m, then from 110 m on an alpine part (58 m and ridged noise up to 190 m)
  that reaches full height 720 m out;
- a pass where a highroad leaves and a gorge where the river does stay low (`_gaps`: 16 to 96 m wide for a road,
  22 to 150 m for the river);
- woods thin out and rock takes over as the rise passes 50 to 170 m.

The player's ground ends at an unseen wall 72 m past the bounds (+-1072 m), in the first rise; the open pages run on
to +-1280 m, so there are 208 m of real, live mountainside behind the wall, and the far ring carries the same
function from 1280 to 2048 m. **No page ends in a flat wall any more**: what the spike showed at x = 768 is now the
middle of page (1, 0) with page (2, 0) and the rise behind it.

Numbers: the dump has ground from -7.5 to 299 m inside +-1280 m; the far ring stands up to 404 m. The test finds the
mean climb from the bounds to the wall 52 m, the steepest 2 m of it climbing 3.6 m, and at 11 of 415 places round
the bounds (outside the passes and gorges) the ground never gets too steep to walk before the wall: there the wall
alone stops the player. Each of the 2 highroads that leave runs up its pass, never steeper than 17 %.

## 6. The far country (this lane)

What a player sees beyond the live blocks, from 400 m to the horizon, in three layers that meet without a gap:

| Where | What draws it | Draw calls |
|---|---|---|
| The open pages, +-1280 m, wherever no block is live | **far ground**: one mesh a page (`RegionPager.far_ground_arrays`) | 1 a page in view |
| The same pages within 416 m of a player | the live blocks; the far ground stays drawn underneath | (the blocks') |
| A page's trees beyond 150 m, within 416 to 480 m | **far trees per 256 m quad** | up to 5 a quad far off, up to 5 a block at the middle distance |
| 1280 to 2048 m | **far ring** `MountainHorizonVista2km` (`VoxelOverworld._build_far_ring`), 16 m cells | 1 |

**Far ground and ring together: 3 to 6 draw calls at today's 400 m far plane, 9 to 13 from the town with a long
view, 21 at most** (all of the valley seen from one edge; DRAW_CALLS.md section 6).

### The far ground

- Made from the design alone, so it exists for every page whether or not its field was ever built: 8 m cells in 2 m
  terraces, a side down each step, the far ring's own height bands for colour, darkened toward `FAR_WOOD` by the
  woods (`O_FOREST`), blue where the river covers the cell, tan where a road crosses it (a highroad stronger than a
  lane). The three colours are constants at the top of `region_pager.gd`; **nobody has seen them on a screen**.
- **It lies under the live ground and is always drawn.** A cell's top is 1.5 m under the lowest design ground it
  covers (nine samples, and 2 m under a road's bed within 12 m, because the field cuts roads into slopes), rounded
  down to a terrace. So a live block and the far ground under it can be drawn together: nothing is shown or
  hidden when blocks come and go, there is no main-thread step at all after the mesh enters the tree, and it is
  right for any number of cameras. `test_region_far -- all=1` checks all 24 pages against their built fields, cell
  for cell (1,024 field cells under each far cell): the nearest a far cell comes to the live ground above it is
  1.00 m; on average it lies 2.5 m under. The cost of the trick: where live ground ends, the ground beyond
  continues some 2.5 m lower, and a far tree over ground that is not live stands that much above it.
- Belorgard's square is left out (always live), and so is everything past +-1280 m (the ring's). Pages meet: a
  side that drops across a page border ends on the neighbour's own cell (87 such sides over four borders checked).
- Built once, after the valley, by 24 low-priority worker jobs (nearest pages first), each of which also wraps its
  arrays in a mesh; the main thread adds one node a frame. 43 to 65 ms a page with the kernel, 330 to 400 ms from
  GDScript; all 24 in the tree about a second after the build here. 727,964 vertices in all, about 37 MB
  (calculated). The same from GDScript and kernel, and the same made twice.
- It replaces the per-block stand-ins of the first pager (and their 16 steps a page), which existed only for pages
  within 560 m, so that further out there was no ground at all between the live blocks and the ring.
- The river is drawn at its bed, not its surface (a cell must stay under the live river bed): from far off it is a
  blue strip sunk 2 to 5 m between its banks.

### Haze

- The pages' own ground, live or far, carries **no baked haze**: a player can stand anywhere on it, so its haze
  has to come from the viewer. That is the engine's fog, which `AtmosphereRig` sets by weather and hour
  (exponential; at its thinnest setting, density 0.00055, that is about 20 % at 400 m, 42 % at 1 km and 67 % at
  2 km, calculated from the density, not seen). It is measured from each camera.
- The ring keeps its baked haze (the look Belorgard's ring has), now measured from **its own inner edge** at
  +-1280 m: 0 where it meets the pages, 0.62 at most, by 768 m out. Before, it was measured from the plan's bounds
  and began at 0.25, a visible step in tone against the unhazed ground next to it. Before that (the spike) from the
  origin. With the region off nothing changed: Belorgard's ring is byte-identical to the base (section 7).
- Not done: haze that follows the viewer on the ring itself. A viewer at the east wall is 208 m from the east
  ring and 2,350 m from the west one, and the baked tone is the same for both; the fog corrects most of it.

### Far trees per 256 m

- A quad (2 x 2 blocks) is built by its own worker job from the page's field, one job at a time, when a player is
  within 416 m of it, and let go beyond 480 m. It runs the page's flora scatter with the very calls its four blocks
  make, so it holds the same trees, tree for tree (22,857 against 22,857 round (300, 0) in the test).
- Per species it makes one MultiMesh for the quad and one per block. The block's are drawn from 150 m (where the
  block's near trees stop) to `150 + 2 * reach + 4` m; the quad's from `150 + reach + 2` m on, where `reach` is the
  furthest a block's box centre lies from the quad's (some 90 m). Inside the overlap both draw the same mesh in
  the same place. So no tree is ever undrawn and none is ever drawn as two different meshes, from any distance,
  for any camera: `test_region_far` checks it on every species of every live quad.
- Blocks no longer make far trees. `RegionPager.far_trees_256 = false` gives the old way back.
- Belorgard's own far trees can be regrouped the same way (`VoxelOverworld._group_far_trees`), behind
  `far_trees_256` / `REALM_FAR_TREES_256=1`, off. DRAW_CALLS.md section 6 has the numbers both ways.

## 7. Gates on this branch

| Gate | Result |
|---|---|
| `world/region/tests/test_region_pages` | 39 of 39 pass (107 s). After PASS the engine prints one error at exit, "Pages in use exist at exit in PagedAllocator: WorkerThreadPool::Group"; not looked into, and not known whether the base prints it too |
| `world/region/tests/test_region_sweep` | 10 of 10 pass (180 s) |
| `world/region/tests/test_region_valley_build` | 8 of 8 pass (78 s) |
| `world/region/tests/test_region_far` (new) | 35 of 35 pass with `-- all=1` (15 without) |
| `tools/perf/tests/test_draw_call_count` | 32 of 32 pass (0 MultiMeshes without a box) |
| Belorgard, region off, `tools/perf/load_digest_probe.gd` headless, base `e4f9847e` against this branch | all 11 lines equal, `tree` included (`ALL 62c23bf084b1b2a2`) |
| Belorgard, region off, `tools/perf/visual_digest_probe.gd` (the ring's arrays byte for byte; 570 meshes and MultiMeshes by name, place, sizes, ranges) | all 7 lines equal (`ring 9a18c27863f3db16`, 435,208 vertices; `ALL ea9920d850cdb097`) |
| `tools/ci/shipped_cache_check.sh` | PASS: 13 files, 5,817,699 bytes, rebaked bytes equal the shipped ones |

`world/region/tests/test_region_sites` (the pads lane's) also passes here, 18 of 18. `test_region_safety`,
`test_region_callers` and `test_region_readers` were not run (the first two known broken on the base, all another
lane's). The draw-call tables of DRAW_CALLS.md were calculated on `643f7514`, before the farmstead came: views that
hold page (1, 0)'s farmstead will count a few more calls for its craft.

## 8. What is not done, and what looks wrong

From the dump tools (`world/region/tools/dump_region_world.gd`, seed 1: the whole valley at 4 m a pixel with
profiles; `dump_region_plan.gd` draws the plan itself and was not run again here, its six dumps are in
`docs/slice/region/`). The dump reports heights -7.5 to 299 m, 193,551 trees (oak 73,810, birch 87,693, pine
32,048) and 8,557 undergrowth; ground forest floor 31 %, dry turf 16 %, meadow 14 %, rock 13 %, moss 11 %, lush 7 %.

- **The mountains are a picture frame.** In the relief map the rise is a square with rounded corners, of nearly
  even width on all four sides. From inside it will read as a wall of the same height all round, at the same
  distance in each compass direction. The spurs break the line but not the shape.
- **The passes and gorges are straight slots.** Each is a corridor of constant width cut straight out through the
  rise to the page's edge (dark bands in the relief map, west at z about 240, east at z about 460, and the river
  north and south). Looking along one from the valley the eye runs down a ruler-straight trench to the far ring.
- **The river meets a rock step at Belorgard's north rim.** In the river's profile the ground stands 8.6 m over
  the incoming water at the border (the tool's "least depth of water over its bed -8.60 m"), and Belorgard's own
  upper reach begins beyond it. `RegionDesign._height` says so in a comment (the stream ends at a rock step rather
  than in sixty metres of dry gully), so it is a choice, but a river that runs into a cliff and comes out higher
  up is the first thing a player walking north along it will see. The profile's "steepest stretch 125 %" is
  Belorgard's own falls.
- **Belorgard shows as a square in the ground map**: its hand-drawn woodland floors end on its border lines, and its
  old rim (PAGING.md section 5) is still there.
- Highroads reach 18 % over 10 m in five of seven stretches (the limit is 1 in 6, 16.5 %, between bed points; the
  10 m window catches the cells' steps). Steep for a cart, by the tool's own measure.
- Not done here: buildings, people or animals on the pages; hamlet site plans, craft and boundaries per page (the
  pads lane); dungeon `sites`; district names from the plan; a plan or page digest compared across Windows and
  Linux; far trees beyond 480 m (the far ground's woods tint stands in for them); sharing the flora scatter
  between a quad and its blocks (it runs twice); a far ground for the ring's own distance that follows the viewer.
- Not measured, because it needs a GPU: every colour and the whole look of the far ground, the step where live
  ground meets it, the tone where the ring begins, far trees over ground that is not live, and all frame times.

## 9. Views for the PC lead to photograph (far ground)

Region on (`REALM_REGION=1`), seed 1, clear weather, the camera's far plane at 3,200 m or as far as it now goes
(with 400 m none of this is in view). Positions are world x, z; stand on the ground there. Headings: north = -z,
east = +x.

| # | Where | Position | Look | Hour | What to judge |
|---|---|---|---|---|---|
| 1 | Belorgard's crossroads | (0, 0) | east, then south, west, north | 12:00 | the whole far country from the town: where live ground ends (416 m), the far ground to 1280 m, the ring behind; whether any view ends flat |
| 2 | East highroad, one page out | (512, 113) | east along the road | 12:00 | the far ground rising into the east pass; the pass as a straight slot |
| 3 | The same place | (512, 113) | west, back at the town | 17:00 | Belorgard from outside against the west mountains, low sun behind them; the ring's baked haze against the fog |
| 4 | Top of the east highroad, by the wall | (1000, 460) | west-north-west (heading 290) | 12:00 | the longest view in the valley: 2 km of far ground, the river as a sunk blue strip, roads as tan lines, woods as dark patches |
| 5 | The same place | (1000, 460) | east | 12:00 | the join at +-1280 m, 280 m ahead: live mountainside, then the ring's 16 m cells and its haze starting from clear |
| 6 | On the river, south | the bank near (-300, 600) | north, up the river to the town | 09:00 | the river in the far ground and where it turns into live water; the rock step at Belorgard's rim is beyond the town |
| 7 | North of the town on the river | the bank near (40, -420) | south | 12:00 | the rock step where the river meets Belorgard's rim (section 8), 160 m ahead |
| 8 | Open ground south-east | near (600, 300) | turn slowly through a full circle | 12:00 | the ring of mountains as a square frame; far trees coming in at 416 to 480 m and the 2.5 m step where live ground ends |
| 9 | View 1 again | (0, 0) | east | 06:30 and 20:00 | the terraces' sides at a low sun (the ring's lean-lit sides were tuned for this; the far ground uses the same shading) |

Positions 2 to 5 are on the highroad as the report found it; 6 to 8 were read off the relief map and not stood on.
