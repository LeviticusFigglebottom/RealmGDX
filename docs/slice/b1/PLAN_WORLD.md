# B1: how the region plan becomes the world

As it stands on `claude/cloud-d-drawcalls2` (2026-12-17, on `claude/cloud-d-plan` `e4f9847e`), written from the code
and from running the tests and the dump tools, seed 1 and the default plan unless said otherwise. The region is off
by default (`REALM_REGION=1` or `opts.region`). Sections 1 to 4 describe what the plan lane built and this lane only
read; section 6 (the far country) is this lane's work; section 8 lists what is not done and what looks wrong.
Sections 5 and 8, and the lines of sections 2, 3 and 9 that name the river, the rise, the highroads' grade and the
ground cover round Belorgard, are as they stand on `claude/cloud-d-shape` (the shape lane, on `422cf874`); the
gates of that branch are in section 7's last paragraph.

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
| `elevation` (`data`, `n`, `cell_m`, `origin`) | the 20 m lattice, read through a quadratic B-spline (nine samples), clamped at the bounds. A copy of it is lifted with the river above Belorgard (section 5a); the plan itself is not changed |
| `biomes` (`data`, `n`, `cell_m`, `origin`, `ids`) | per-biome weights, bilinear, read a little off the point (a 36 m wander that widens past the bounds). Each biome's nine numbers (forest, oak, birch, pine, spruce, rock, dry, moss, rough) come from `data/world/region_country.json`, or are derived from the biome's registry file when it is not listed |
| `river` (`points`, `half_width`, `surface_y`, `depth_m`, `basin_range`) | the channel. Inside `basin_range` Belorgard's own widths are used. Past both ends it runs on, 16 m a point, down the middle of a winding gorge, at the grade of its last stretch (0.2 to 2 %). **Above Belorgard `surface_y` is not taken as it stands**: the river comes in at the level that covers Belorgard's own bed at its border (18.95 m at seed 1, where the plan says 10.94) and falls at 1 in 500 at least from there up, so the surfaces the design uses are the plan's or higher (section 5a) |
| `hamlets` (not `hub`): `pos`, `radius_m`, `ground_y` | level pads, eased over 26 m; no woods on them. Kept as `hamlets` for later lanes: **`design.hamlets[i].ground_y` is the pad's level as built**, which is the plan's plus the lift of section 5a where there is one (a copy of the plan's record then) |
| `nodes` (`id`) | ids beginning `edge_` mark where a road leaves the valley |
| `roads` (not `basin`): `id`, `kind`, `from`, `to`, `points`, `half_width` | road segments, a bed height at least every 6 m: the ground under the point, never under water, level over a bridge, smoothed, then held to 14.5 % (highroad: under 1 in 6 once cut into 0.25 m cells, section 5c) or 1 in 4 (lane, trail), level across a hamlet's pad. A road that reaches an `edge_` node runs on up the middle of its winding pass, past the last open page, and adds a gap to the mountain ring. Belorgard's own roads and beds are taken from Belorgard as built |
| `bridges` (not `basin`): `pos`, `dir`, `length_m`, `half_width`, `deck_y`, `water_y`, `road`, `id` | the road is pinned to `deck_y` across the bridge; the pager draws a plank deck on trestles and a box to stand on. A bridge over the lifted river above Belorgard is raised with the water (`design.bridges`; none at seed 1) |

Not read by the design: `sites` (dungeon sites), `stats`, `inputs`, `digest`, and the basin's own roads and bridge
(Belorgard builds those itself). Since `e4f9847e` the pads lane's `RegionSites.plan(design)` adds its own sites and
their level pads to the design (`design.sites`, `design.site_pads`; one seeded farmstead on page (1, 0)): PADS.md is
its document. This lane only made the far country respect them: a quad keeps its far trees off a site exactly as
the block does, and the far ground stays under a pad's level.

Added by the design, not in the plan: detail under the 20 m lattice (rolling ground 140 m and 50 m across, scaled by
the biome's roughness, calmer by the river), the stands and glades of the woods, the mix of tree species per tree,
the water levels (the river comes down in 0.25 m steps to Belorgard's bed at its north border and from its lower
river, so a level is a pure function of the place), the water in Belorgard's own upper channel (section 5a), the
shoulders of the mountains inside the bounds and everything past them (section 5).

Inside Belorgard's square the design is Belorgard's own, frozen: `test_region_pages` checks that its field digest
with the region on equals Belorgard built alone.

## 3. The kernel port and how bit parity is tested

`RegionDesign`'s arithmetic is doubles and + - * /, sqrt, floor and comparisons in a fixed order, and
`ValleyLandscapeBuilder._vnoise` is integer hashing and the same. `RegionDesignKernel`
(`gdx/src/region/region_design_kernel.cpp`, 380 lines) repeats it: `setup(data)` takes every table as one
Dictionary, `height_at`, `heights(xs, zs)`, `node_values(x, z)` (the height and the 22 numbers of `node()`).
`RegionKernel` (674 lines) is the page's design rows, cells, bump scan, mesher and collision heights. Without the
extension, or with a kernel of another ABI (`RegionPageField.KERNEL_ABI` 3 since the shape lane: a library built
before it, the Windows DLLs in `game/bin` among them until they are rebuilt, is left alone), the GDScript runs; it is
the reference.

The shape lane added to the kernel: the lattice reader as one function for any lattice (`lattice`), the mountains'
foot lattice and the gaps' tables in `rise` (section 5), and the ground cover's own blend in `node` (section 5d).
Still only + - * /, sqrt, floor, min, max, abs and comparisons. What is new in `RegionDesign.setup` (the river's
lift, Belorgard's reach, the foot lattice, the gaps' tables, the side valleys) runs in GDScript alone and reaches
the kernel as tables in `data`; it uses the same operations and the seeded hash noise, no trigonometry or powers.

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

## 5. The shape of the land: the rise, the river at Belorgard, the highroads, the ground round Belorgard

Seed 1, default plan; the numbers are from `dump_region_world.gd`, `test_region_pages` and a probe of 16 compass
rays, before (the base `422cf874`) and after.

### The rise

`RegionDesign._rise(x, z)` is added to the ground. It is no longer one function of the distance from the bounds:

- **The foot.** `_foot` is a 40 m lattice over the bounds (made in `_setup_foot`, read through the B-spline): how far
  inside the bounds the climb begins. Seeded shoulders some 600 m across reach up to 300 m into the valley, and
  stop short of everything the plan put there: every road, hamlet, site and the river keeps 110 m of level
  ground and more. Where the lattice is 0 the climb starts along the old line, wandering some 50 m either side of
  the bounds (a square with corners rounded on 260 m).
- **The foothill and the bench.** A foothill of 38 to 70 m over 96 m at the foot. Behind a shoulder the ground
  steps up once more, 30 to 70 m, on the bounds or up to 150 m inside them: a shoulder is a bench before the
  mountain's own front. That keeps a slope too steep to walk between the foot and the unseen wall everywhere.
- **The alpine part** (58 m and ridged noise up to 190 m, over 110 to 720 m behind the foot) is scaled by a slow
  noise, `crest` (0.45 to 1.7 times: high massifs and low saddles), and held back up to 260 m by another, `bay`
  (embayments in the high ground).
- **Gaps** (`_gaps`, 7 numbers each as before, and `_gtab`, 128 entries of 4 a gap, one every 16 m along its ray:
  the middle's offset to the side, inner width, outer width, strength). A pass where a highroad leaves (2), a gorge
  where the river does (2) and up to three blind side valleys, seeded, at least 420 m from every other gap, which
  wind off between the mountains and close 380 to 800 m out. A gap's middle wanders up to 70 m (gorge), 80 m
  (pass) or 110 m (side valley) to either side, never turning more than 1 in 2 off its ray, and its widths run
  from about half to one and a half times 16/96 m (pass), 22/150 m (gorge), 26-50/150-240 m (side valley). The
  highroad and the river follow the middle of their own gap. The wandering begins at the bounds, at nothing.
- Woods thin out and rock takes over as the rise passes 50 to 170 m, as before.

| | Before | After |
|---|---|---|
| Foot (rise reaches 10 m) on 16 rays from the centre | 976 to 1,324 m | 720 to 1,356 m |
| Foot against the bounds, on lines square to the sides away from the corners | 388 m outside to 52 m inside, standard deviation 70 m | 320 m outside to 352 m inside, standard deviation 139 m |
| Crest on the 16 rays (to +-2,048 m) | 193 to 387 m, standard deviation 44 m | 161 to 552 m, standard deviation 115 m |
| Height where the pages end (+-1,280 m) on the 16 rays | 17.9 (a gorge) to 299 m, standard deviation 61 m | 17.9 (a gorge) to 438 m, standard deviation 114 m |
| Highest ground inside +-1,280 m | 299 m | 464 m |
| A pass | straight, 16 to 96 m wide all the way | winds up to 80 m off its ray; its widths may run from 9 to 26 m (inner) and 53 to 158 m (outer) |

The player's ground still ends at an unseen wall 72 m past the bounds (+-1072 m); the open pages run on to
+-1280 m and the far ring carries the same function from 1280 to 2048 m, so the pages' outer edge meets the ring
without a step (it is one function), and no page ends in a flat wall.

The test now measures the closing slope from the mountains' foot (where the rise begins on the way out, up to
412 m inside the bounds) to the wall, not from 80 m inside the bounds, since the foot can stand further in:
at 0 of 352 places round the bounds (148 more lie within 170 m of a gap) the ground never gets too steep to walk
before the wall; away from the corners the foot stands 160 m inside the bounds on average and up to 366 m (where the rise begins at all; it reaches 10 m some 80 m further out); the mean climb from the foot to the wall is 81 m (the old check, from 80 m inside the bounds, found 52 m); the steepest 2 m climbs 5.5 m. Each of
the 2 highroads that leave runs up its pass, the bed never steeper than 15 %.

### 5a. The river at Belorgard

What Belorgard's frozen field has along the river (seed 1, x = -82): its channel above the falls is a **dry bed**.
Belorgard draws its upper water (10.95 m) only where the ground lies under it, which is at the lip of the falls
(z > -177); from there north the bed lies at 11.25 to 11.75 m, and over the last 28 m before the north border the
rim lifts it into a chute, 11.75 m up to 17.75-18.0 m on the border. The plan brings the river to that border at
10.94 m. Before, the region's water (10.95 m) met 17.8 m of ground on the border: the rock step.

Now (`RegionDesign._setup_bel_reach`, `_setup_river`, `_lift_ground`; no Belorgard cell is changed):

- **Belorgard's reach.** From the border to the lip, every 0.5 m along Belorgard's river, the level that covers the
  highest bed from there down to the lip by 0.95 m: 18.95 m on the border, down the chute in 0.25 to 1 m steps to
  12.70 m, then 12.45, 12.20 and 11.95 m at the lip, 1.0 m over Belorgard's own water, which takes over there.
  `RegionWater.reach` makes one water mesh of it (10,712 vertices; a lattice cell is wet within 3 m of the river's
  edge where its ground is under the level) and `RegionPager._start_bel_reach` adds it once, with the valley (some 55 ms of GDScript on the main thread at
  the build, not while playing).
  It is drawn only with the region on.
- **The river above** comes in at that level: `_up_base` and `_s_in` are 18.95 m, and from the border upstream each
  point's surface is the higher of the plan's and 1 in 500 above the next point down. At seed 1 that is all the
  way to the north bound (20.70 m there against the plan's 20.50). The bed eases from 2.25 m under the water to
  Belorgard's border cells over the last 14 m, as before.
- **The valley floor is lifted with it**: a copy of the plan's elevation lattice is raised by what the river's
  surface was raised at the nearest point of its course (7.9 m at the border, 0.2 m at the north bound), in full
  within 120 m of the river and not at all 440 m away, smoothed. Under a hamlet the lift is one number, a whole
  count of 0.25 m cells, so the pad keeps the plan's fit to its ground: at seed 1 the hamlet at (60, -700) stands
  4.25 m higher than the plan says (21.94 m against 17.69) and the one at (-480, -300) 0.5 m higher (12.75 m). A
  bridge over the lifted river is raised with the water (none there at seed 1; at seed 3 the bridge at
  (-80, -460) has its deck at 21.70 m over water at 19.45 m).
- The south end needed nothing: Belorgard's bed there is -4.0 m under its water at -1.6 m, and the region carries
  both on (bed -3.85 m, water -1.60 m).

| | Before | After |
|---|---|---|
| Water on Belorgard's north border, middle of the river | 10.95 m, under 17.8 m of ground | 18.95 m over a bed at 17.75 to 18.0 m |
| Over the skirt north of Belorgard, the river's middle dry or under 0.5 m | not tested (a known fault) | 0 of 70 places |
| Belorgard's upper channel, border to lip (79 m) | dry | 158 stations, 0.95 m deep at least, 0 rises |
| Along the river's middle on the pages | 0.50 m at least | 0.95 m at least (0 of 1,162 places dry or under 0.5 m) |
| The dump's "least depth of water over its bed" | -8.60 m | 0.30 m (see below) |
| Water levels along the course | 20.45 m down to -5.35 m | 21.45 m down to -5.35 m, 0 rises |

The dump tool's figure is not the same measure before and after. It used to take 10.95 m for all of Belorgard north
of the lip and -1.6 m south of it; it now reads Belorgard's water as Belorgard draws it (its falls' ledges among
it) and the reach. The 0.30 m is on Belorgard's own falls; the profile's "steepest stretch 132 %" is the falls too.

### 5b. Belorgard's reach is water to the game (shape lane, second round)

The reach drawn in Belorgard's upper channel is water to every reader, region on only (`RegionPager.reach_water_y`,
`RegionDesign.bel_reach_level`): `ValleyWorld.query_water_y` answers the drawn surface there, `water_level_at` the
reach's level and `is_walkable` treats it as the river. Everything that acts on water reads `query_water_y`: the
session's swimmer (wading, swimming, breath; the HUD and the fire a wet body puts out read its `in_water`),
footfalls and splashes (`ValleyGround.surface_at`: water under the foot) and the horse (`HorseTerrain`).
`test_region_callers` checks the drawn surface against all of them at ten stations from the border to the lip
(18.95, 17.45, 14.95, 12.95, 12.70, 12.70, 12.70, 12.45, 12.20, 11.95 m; 0 differ), and that a foot on the bed is in
water to the swimmer and to footfalls at all ten. Elsewhere in Belorgard's north-west quarter every answer is the
region-off one. With the region off nothing is drawn and nothing answers differently.

### 5c. The highroads' grade

A highroad's bed was held to 16.5 % between its points, then cut into 0.25 m cells: each end of a 10 m stretch can
round 0.125 m the wrong way, so the cells showed 1.75 m in 10 m. The bed is now held to 14.5 %
(`HIGHROAD_GRADE`), and once more after the last easing (which moves points that are not evenly spaced): no 10 m
of bed climbs 1.5 m, so the cells cannot show more than 1.5 m. The tool's measure is unchanged.

| Highroad | Before | After |
|---|---|---|
| road_5 | 10 % | 10 % |
| road_6 | 15 % | 15 % |
| road_7, road_9, road_11, road_13, road_14 | 18 % | 15 % |

Lanes and trails keep 1 in 4.

### 5d. The ground round Belorgard

Belorgard's woodland floors are drawn by hand and end on its border. The region carried them on over the skirt by
the same weight as the heights, a function of the distance from the border alone, so outside they ended along a
line beside the border. The cover now has its own weight (`O_COVER`): Belorgard's floor, turf and woods run on for
36 to 150 m, by a seeded noise some 90 m across, and end in tongues and bays. The flora scatter (`sample_biome`)
eases Belorgard's woods into the region's by the same weight. Inside Belorgard nothing changes: the straight inner
edges of its woods are its own.

### 5e. Terraces as contour lines, broken up (shape lane, second round)

On gentle slopes every 0.5 m terrace was one even band along its contour for hundreds of metres: a turf lip of one
voxel over a course of earth, the dark band. Three things now break it, all on the pages only, eased in from 6 m to
56 m outside Belorgard's border (so nothing changes at the border, and no Belorgard cell changes):

- **The step line wanders** (`RegionPageField._cells_gd`, kernel `cells_padded`): the height that is cut into steps
  carries a noise of 0.11 m per 0.25 m of step, so a step's line meanders a metre or so off the contour.
- **Half steps and ramps**: on slopes gentler than 0.34, in patches some 9 m across, the levels are the odd quarter
  metres (a half step where two patches meet) or the ground is cut in 0.25 m steps (a ramp, whose risers are turf
  alone). Steep ground keeps its 1 m steps (a half step there would be a stair up a slope closed to walkers): no step
  edge of 0.75 m appears.
- **Grass over the lip** (`VoxelTerrainMesher.lip_drape`, kernel `lip_drape`; `RegionPageField.lip`): in patches some
  3 m across the turf hangs 2 voxels down a turf step (a 0.5 m step all grass, no earth band) or 3 (a tuft over a
  taller one); elsewhere it stays Belorgard's one voxel. Belorgard's field has no `lip` and meshes as before.

`region_shape_measure.gd -- terraces=1`, seed 1, kernel, the old cut against the new:

| | page (1, 0) old | page (1, 0) new | page (1, 1) old | page (1, 1) new |
|---|---|---|---|---|
| 0.5 m steps, length | 32.5 km | 22.2 km | 55.6 km | 32.5 km |
| ... on runs over 48 m | 79 % | 17 % | 93 % | 2 % |
| ... the run an average metre lies on | 131 m | 24 m | 404 m | 13 m |
| ... the longest run | 342 m | 150 m | 816 m | 89 m |
| 0.5 m turf step edges showing the earth band | 126,968 (100 %) | 47,772 (55 % of 86,461) | 211,669 (100 %) | 53,646 (44 % of 123,113) |
| step edges of 0.75 m | 0 | 0 | 0 | 0 |

Not done: grass tufts as instances along the lips (the undergrowth scatter is the pager's and the overworld's; the
3-voxel drape stands in for it on the mesh).

### 5f. The flat green plane past the far ground (shape lane, second round)

What it is: the sky. Godot's procedural sky draws its lower half as "ground" (`AtmosphereRig`, clear day: `#7ca866`,
bright green), and every camera ended at 1,900 m (`GraphicsQuality.VIEW_FAR_M`). With the region on the valley is
2.1 km wide and its far ring runs to 2,048 m from the centre, so from high ground the view was cut before the ground
that closes it and the sky's green ground filled the band under the horizon.

- **The far plane**: with the region on every camera that sees far (`GraphicsQuality.see_far`, the `world_lens`
  group) sees to `RegionDesign.view_far_m()`, 4,231 m: the ring's end from the opposite corner
  (`GraphicsQuality.set_region_far`, set by `ValleyWorld.build_valley`, cleared at `_exit_tree`). With the region off
  nothing is touched (1,900 m as before). `region_ride`'s free camera takes the same.
- **The closing rim**: toward its end the ring's ground is held over 230 m and more (`sample_vista_height`), from
  300 m past the open pages to full at 640 m: a pass or gorge that ran out low to the ring's end left a slot through
  which high ground looked down past the end of the world.

`region_shape_measure.gd -- sky=1`, seed 1: the 24 highest reachable places at least 120 m apart (65.6 to 98.0 m;
eye 2.6 m up), 360 bearings each:

| Far plane | Viewpoints that see nothing under the horizon on some bearing | Bearings at the worst | Deepest band |
|---|---|---|---|
| 1,900 m (before) | 21 of 24 | 70 of 360 | 2.83 degrees, from (785, -619) at eye 90 m, bearing 216 |
| 4,231 m (now) | 0 of 24 | 0 | 0; the lowest skyline stands 2.49 degrees over the eye, the furthest 3,954 m off |

| 4,231 m, a climber (`climb=1.0`: jumps and mantles every 1 m terrace), rim 230 m | 1 of 60 | 21 of 360 | 0.62 degrees, from (-1071, -865) at eye 286 m (the west wall), bearing 172 |
| 4,231 m, any ground inside the wall (`anywhere=1`), rim 230 m | 5 of 60 | 51 of 360 | 1.18 degrees, from (-1071, -501) at eye 301 m, bearing 192 |
| 4,231 m, rim over the highest ground inside the wall (now) | 0 of 24, 0 of 60, 0 of 60 | 0 | 0; the lowest skyline 3.71, 1.01 and 0.69 degrees over the eye |

**The rim over every eye** (third round): the wall walk's 0.42 slope is a walker's; a player jumps 0.65 m and mantles
0.5 m more from the air, so the 1 m terraces (slope 0.42 to 1.0) are a climb, not a wall, and the first rise up to the
unseen wall is his: 284 m at the west wall. The 230 m rim left him the band in the table. `RegionDesign._setup_rim`
takes the highest ground inside the wall (a 16 m lattice outside Belorgard and every 2 m along the wall's line;
20 to 50 ms at setup) and `rim_y` holds the rim `RIM_OVER_M` (12 m) over it: 301.3 m found, the rim 313.3 m and more
at seed 1 (328 m at the lowest as drawn). No ground a player can stand on, climbed or not, sees past the ring's end
under the horizon. `test_region_far` checks the drawn rim against the highest ground plus a rider's eye. The far plane
is enough: from every viewpoint the ground inside 4,231 m already closes the view over the eye (the skyline at the far
corner lies 4,398 m off; cut at 4,231 m the nearer rim stands over the eye). The south's saddle now ends in a rim some
80 m higher than before at the ring's end, 2 km off: for the PC lead to judge (section 9a view 12).

So yes: before, a player on a hilltop could see the plane. A camera that is not a player's (the PC's free camera at
170 m) can still look past the ring's end; the ring is designed to be seen from reachable ground.

### 5g. The scarp before the wall and the river against its banks

- **Scarp**: all round, 18 m past the bounds (give or take 7 m) the ground climbs 22 to 28 m in 46 m, too steeply to
  walk, and ends before the unseen wall; a pass or gorge opens it. `test_region_pages` walks from Belorgard over every
  place with slope at most 0.42 on a 2 m grid: 0 m of the wall is reached outside a pass or gorge.
- **Perched river**: ground within 150 m of the river lies at least 1.25 m over the river's surface at the nearest
  place of its course (`_floor_ground`). `dump_region_world.gd -- river_only=1` checks every 4 m along the river
  outside Belorgard: least depth over the bed 1.19 m; ground under the river's level beside it at 2 of 19,600 places,
  the lowest 0.12 m under, at (106.7, -318.2), 62 m off Belorgard's north border, where the ground eases to Belorgard's
  frozen cells under the lifted river (before the floor: 2 m under at (24, -328)). The check prints FAIL for these two;
  they are left, since lifting them would move ground in Belorgard's blend.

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

On `claude/cloud-d-shape` (the shape lane, Linux, kernel built from this source): `test_region_pages` 41 of 41
(two new checks: the river wet to Belorgard's border, and the river through Belorgard's upper channel; the
closing-rise check measures from the mountains' foot, section 5), `test_region_sweep` 10 of 10,
`test_region_valley_build` 8 of 8, `test_region_far -- all=1` 35 of 35, `test_region_sites` 21 of 21 (the farmstead
where it was, (695.5, 218.0), digest `feed55dc29d40111`), `test_region_plan` 71 of 71, `test_region_safety` 83 of
83, `test_region_callers` 15 of 15, `test_region_readers` 35 of 35, `shipped_cache_check.sh` PASS (13 files,
5,817,699 bytes), and `load_digest_probe` with the region off equal to the base in all 11 lines. No script errors;
the engine's own complaints at exit (the PagedAllocator line after `test_region_pages` and `test_region_sites`,
leaked physics RIDs after `test_region_safety`) are there as before.

**Shape lane, second round** (Linux, seed 1, kernel built from this source, ABI 3, one Godot at a time):
`test_region_pages` 42 of 42 (native meshes equal GDScript's with the lips), `test_region_sweep` 10 of 10,
`test_region_valley_build` 8 of 8, `test_region_far -- all=1` 35 of 35, `test_region_callers` 18 of 18 (three new:
the reach's water to the swimmer, footfalls and splashes), `test_region_sites` 21 of 21, `test_region_safety` 83 of 83,
`test_region_readers` 35 of 35, `test_region_plan` 71 of 71, `test_draw_call_count` 32 of 32; 0 SCRIPT ERROR in any
of them. The first five ran on this branch just before the merge of integration `07954815` (which touches no region
file); the rest, the digests and the cache check on the merged tree.
`region_parity_digest`: plan 336fd4d0c403c3c8, design_gd a29b4b9923ad9e71, design_native a29b4b9923ad9e71, sites
3be4578c3ef28603, bel f37e314f55ec0a2d, page 1,0 dc1c5a2dc4c7a826, page -1,1 2f4aea22363739fb, page 2,2
4441d392c9f88902, page -2,-1 a26329a8409579e8, ALL ad4273b81a6d91d4 (bel unchanged; the rest change with the shape).
Region off, `load_digest_probe` cold: all 11 lines equal integration `abe8c832` (ALL 3e95bf4336ff5bad).
`shipped_cache_check.sh`: PASS (14 files, 30,772,094 bytes); CONTENT_VERSION not raised (no shipped byte changes).

Two faults of integration fixed here, since they broke region-on sites (files of the site lane, function-scoped):
`RegionSites.prefab` gave its one-site craft job no `keys` (integration's `_grow` reads `keys[i]`: SCRIPT ERROR and no
prefab), and a prefab found in the user cache comes as `surfaces` without a `mesh` (the farmstead drew 3 of 6 meshes).

Shared functions edited this round: `VoxelTerrainMesher.build_tile`, `_emit_riser` (a `drape` argument, 1 by
default), new `lip_drape`; `GraphicsQuality.see_far`, `apply` (the view distance line), new `region_far_m`,
`view_far_m`, `set_region_far`; `ValleyWorld.build_valley` (one call after the region is prepared) and
`ValleyWorld._exit_tree` (one call); `RegionPager._field_dict` (the `lip` key); `RegionSites.prefab`. Kernel:
`gdx/src/region/region_kernel.cpp` (`Tables.lip`, `lip_drape`, `emit_riser`, `build_tile`, `mesh_tiles`); no new
operation, ABI 3.

The paragraph below is the far-country lane's, as it stood before:
`world/region/tests/test_region_sites` (the pads lane's) also passes here, 18 of 18. `test_region_safety`,
`test_region_callers` and `test_region_readers` were not run (the first two known broken on the base, all another
lane's). The draw-call tables of DRAW_CALLS.md were calculated on `643f7514`, before the farmstead came: views that
hold page (1, 0)'s farmstead will count a few more calls for its craft.

## 8. What is not done, and what looks wrong

From the dump tools (`world/region/tools/dump_region_world.gd`, seed 1: the whole valley at 4 m a pixel with
profiles; `dump_region_plan.gd` draws the plan itself and was not run again here, its six dumps are in
`docs/slice/region/`). The dump reports heights -7.5 to 299 m, 193,551 trees (oak 73,810, birch 87,693, pine
32,048) and 8,557 undergrowth; ground forest floor 31 %, dry turf 16 %, meadow 14 %, rock 13 %, moss 11 %, lush 7 %.

- **The plan brings the river to Belorgard 8 m too low.** The design lifts the river and the valley floor north of
  Belorgard to meet Belorgard's bed (section 5a). It reads as a river, but the lift is the design's, not the
  plan's: the plan's own heights there (its hamlets' `ground_y`, its river `surface_y`) are no longer the world's.
  The request for the plan lane is in section 8a.
- **The river was perched in places** (2 m under at (24, -328)); the floor beside it (section 5g) leaves 2 of 19,600
  places checked, 0.12 m under at worst, in Belorgard's blend north of its border.
- **Belorgard's upper river is shallow and stepped.** The water in its own channel is 0.95 to 1.2 m deep over a bed
  that was never cut for water, in a chute that falls 6.25 m in 28 m as a stair of 0.25 to 1 m steps, and it meets
  Belorgard's own water at the lip with a 1 m step. Nobody has seen it on a screen. It is water to the game now
  (section 5b).
- **A far plane of 4,231 m** with the region on (section 5f): more of the far ground and ring falls in the view.
  The draw-call count is per page and ring (each one draw) and was not recounted at that distance; depth precision
  at 4.2 km was not seen on a GPU.
- **Tufts as instances along the terrace lips** were not added (section 5e).
- **Shoulders take ground from the valley.** The foot stands 160 m inside the bounds on average (not measured before; the old line wandered some 50 m either side of them); the plan's roads,
  hamlets, sites and river keep their level ground, but open country between them near the bounds is now
  hillside. Sites placed by `RegionSites` did not move at seed 1 or 2.
- **Behind a shoulder the unseen wall crosses a bench.** A slope too steep to walk lies between the foot and the
  wall everywhere (0 of 352 places), but a player who climbs round it onto a bench meets the wall on ground that
  can be walked. Passes, gorges and side valleys are closed by the wall alone, as passes were before.
- **Belorgard still shows in the relief map**: its old rim (PAGING.md section 5) is in its frozen cells, and the
  inner edges of its hand-drawn woods are straight. Only what lies outside its border was eased (section 5d).
- The mountains reach 464 m inside the open pages (299 before) and about 550 m on the far ring; the far ground
  and the ring's colours and haze were tuned by nobody for that height.
- `RegionDesign.setup` takes longer: 76 to 84 ms in the dump tool against 24 ms, 140 to 360 ms inside a valley
  build against 134 ms (the foot lattice, the lift and the heavier rise under the road beds; once, at prepare).
- Not done here: buildings, people or animals on the pages; hamlet site plans, craft and boundaries per page (the
  pads lane); dungeon `sites`; district names from the plan; a plan or page digest compared across Windows and
  Linux; far trees beyond 480 m (the far ground's woods tint stands in for them); sharing the flora scatter
  between a quad and its blocks (it runs twice); a far ground for the ring's own distance that follows the viewer.
- Not measured, because it needs a GPU: every colour and the whole look of the far ground, the step where live
  ground meets it, the tone where the ring begins, far trees over ground that is not live, and all frame times.

### 8a. Requests for the plan lane

1. **The river's surface at the basin's north exit.** `river.surface_y` at `basin_range[0]` should be the level
   that covers Belorgard's bed at its border, not Belorgard's upper water level: 18.95 m at seed 1
   (`RegionDesign.bel_reach.top`: the highest cell within 1.5 m of the river's middle on the border, 18.0 m,
   plus 0.95 m), where the plan has 10.94 m. With that the planner's own elevation, hamlet `ground_y`, bridges and
   river grade north of Belorgard would be right from the start and the design's lift would do nothing (it only
   acts when Belorgard's bed stands more than 0.3 m over the plan's level).
2. **Ground beside the river should not lie under the river's surface** within some 150 m of it (the perched
   stretches above).
3. If the planner wants a say in where the mountains' shoulders stand: today the design keeps them 110 m and more
   off every road, hamlet, site and the river, and takes the rest of the outer 300 m as it likes.

## 9. Views for the PC lead to photograph

### 9a. The shape lane, second round: the eleven views, renewed

Region on (`REALM_REGION=1`), seed 1, clear weather, kernel built from this branch (ABI 3). The camera's far plane is
now 4,231 m with the region on by itself (`GraphicsQuality.set_region_far`); check it reads 4231 in each picture's
notes. Positions are world x, z; stand on the ground there (eye height a rider's unless said). Facing: north = -z,
east = +x; a bearing is degrees clockwise from north.

| # | Was | Where | Position | Facing | Hour | What to judge |
|---|---|---|---|---|---|---|
| 1 | 10 | Belorgard's north border on the river | east bank (-74, -262) | south (+z), down the chute | 12:00 | the region's water at 18.95 m entering Belorgard's square, the stair of water down its chute; no step or seam at the border line z = -256 |
| 2 | 11 | Above Belorgard's falls | east bank (-74, -200) | north, then south to the lip | 12:00 | the upper channel's water (0.95 m over a bed never cut for it) and the 1 m step where it meets Belorgard's own water at the lip (z = -177) |
| 3 | 12 | The falls' pool | (-70, -150) | north | 12:00 | the falls with a river behind them |
| 4 | new | In the reach, on foot | walk from (-74, -230) west into the river to (-82, -230) | west | 12:00 | wading: splash and wet footfalls, the swimmer's state (HUD), the horse's gait if ridden in; the same as in Belorgard's own river below the falls |
| 5 | d | South over the border | (256, 10) | south | 12:00 | terraces on the slopes outside: the step line wandering, half steps and ramps, grass over the lips (no long dark band); none of it inside Belorgard (x < 256) |
| 6 | f | Back toward the town, diagonally | (300, 60) | bearing 301 (west-north-west: (-1, -0.6)) | 12:00 | the terraces fading in from 6 m to 56 m outside the border: the border itself should not read |
| 7 | i | The hill lane | (470, -140) | east, slightly north ((1, -0.2)) | 12:00, 17:00 | a hillside of 0.5 m terraces at low sun: do the hills still read as contour lines |
| 8 | l | From inside Belorgard | (110, -60) | east ((1, 0.1)) | 12:00 | Belorgard's own terraces against the country's: where the change begins |
| 9 | y, z | The highest reachable ground | (-635, -893), 98 m | a full circle, slowly | 12:00 | the far ring closing every bearing; no flat bright green plane under the horizon (it was the sky's ground, past a 1.9 km far plane) |
| 10 | y, z | Where the plane showed most | (785, -619), 90 m | bearing 216 (south-south-west) | 12:00 | the band that was 2.83 degrees of sky's ground under the horizon at 1.9 km: now ground to the ring's rim, 2.5 degrees over the eye at the least |
| 11 | new | The scarp before the wall, and the river's banks | (-560, -560), then (24, -328) | north-west; then toward the river (east-north-east) | 12:00 | the last scarp: a slope too steep to walk rising before the unseen wall; then ground beside the upper river lying over its water, not under it (it was 2 m under there) |
| 12 | new | A climber at the west wall | (-1071, -865), 284 m (up the 1 m terraces from the west pass) | bearing 172 (south), then a full circle | 12:00 | the ring's rim (313 m and more) closing the south under the horizon: no green band; whether the higher rim reads as mountains or as a wall |

The free camera of `region_ride` (y_above_seam, z_above_page) now sees as far as a player; the flat green plane
should be gone from those too, except past the ring's end from a height no player reaches.

**Gates, shape lane third round** (Linux, seed 1, kernel ABI 3 built from this source, one Godot at a time; the
branch with integration `eaaf71f4` merged, which holds `4881c47a`; the hamlet pads over the river's floor and the
terrace breakup, `593070ff`, and the rim over every eye, section 5f): `test_region_pages` 42 of 42 (hamlet pads level:
0 of 241,356 cells off; the integration merge had left 10), again 42 of 42 after the rim; `test_region_sites` 21 of 21;
`test_region_places` 31 of 31; `test_region_plan` 71 of 71; `test_region_callers` 18 of 18; `test_region_readers` 35 of
35; `test_region_safety` 83 of 83 twice; `test_region_far -- all=1` 36 of 36 (one new: the rim); `test_draw_call_count`
32 of 32; 0 SCRIPT ERROR in any. Region off, `load_digest_probe` cold (`REALM_NO_FIELD_CACHE=1`): all 11 lines equal
bare integration `4881c47a` (ALL bbd4f0bee05c005c). `shipped_cache_check.sh`: PASS (14 files, 30,772,094 bytes);
CONTENT_VERSION not raised.
`region_parity_digest -- gd=1` (each page also built with every native step off), seed 1, kernel true, 24 open pages:
plan 336fd4d0c403c3c8, design_gd 433ca67de54c5388, design_native 433ca67de54c5388, sites 1e048a671b67f17b, bel
f37e314f55ec0a2d, page 1,0 dc1c5a2dc4c7a826 (page_gd the same), page -1,1 2f4aea22363739fb (same), page 2,2
4441d392c9f88902 (same), page -2,-1 a26329a8409579e8 (same), ALL 9b70a54f6b3d31cf; without `gd=1` ALL
e11a04a4c057b547. Against the second round design_gd/design_native and sites changed (the hamlet pads); the four
pages and bel did not. The ring is not in the digest.

### 9b. Far ground (the far-country lane's views, as before)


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
| 6 | On the river, south | the bank near (-300, 600) | north, up the river to the town | 09:00 | the river in the far ground and where it turns into live water |
| 7 | North of the town on the river | the bank near (40, -420) | south | 12:00 | the river running into Belorgard's notch, 160 m ahead (section 5a) |
| 8 | Open ground south-east | near (600, 300) | turn slowly through a full circle | 12:00 | whether the mountains still read as a frame: the high north-west against the low south; far trees coming in at 416 to 480 m and the 2.5 m step where live ground ends |
| 10 | Belorgard's north border on the river | the east bank at (-74, -262) | south, down the chute | 12:00 | the river entering Belorgard: the region's water at 18.95 m, the stair of water down Belorgard's chute |
| 11 | Above Belorgard's falls | the east bank at (-74, -200) | north, then south to the lip | 12:00 | the water in Belorgard's upper channel (0.95 m over a bed never cut for it), and the 1 m step where it meets Belorgard's own water at the lip (z = -177) |
| 12 | The same reach from below | the falls' pool, (-70, -150) | north | 12:00 | the falls with a river behind them |
| 13 | The north-west shoulder | (-560, -560) | north-west | 12:00, 17:00 | a shoulder inside the bounds, the bench behind it, the high massif beyond (464 m at the pages' corner) |
| 14 | The east highroad in its pass | (1040, 462) | east | 12:00 | the pass winding and changing width; the highroad following its middle |
| 15 | The west pass | (-1040, 226) | west | 12:00 | the same on the other side |
| 16 | The north gorge | the bank near (215, -960) | north | 12:00 | the river coming down its winding gorge |
| 17 | The south side | (200, 760) | south | 12:00 | the low south: a saddle where the north has peaks |
| 18 | South-east of Belorgard, outside its border | (330, 330) | north-west, at the town | 12:00 | Belorgard's wood running out into the country: whether the border still reads (section 5d) |
| 9 | View 1 again | (0, 0) | east | 06:30 and 20:00 | the terraces' sides at a low sun (the ring's lean-lit sides were tuned for this; the far ground uses the same shading) |

Positions 2 to 5 are on the highroad as the report found it; 6 to 8 were read off the relief map and not stood on.
