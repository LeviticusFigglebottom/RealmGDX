# Landforms: the ground's own shapes per biome (cloud L, lane "landforms")

Branch `claude/cloud-l-landforms`. The paged country round Belorgard used to differ by biome only in colour, woods and
roughness. Now each biome carries landforms in its design height: mesas and canyons in the badlands, dune fields in the
desert, crags and aretes in the alpine, tors and boggy hollows on the moor, hummocks and pools in the fen, cones with
craters and lava-rock fields in the ashlands, scarps on the chalk, field terraces on olive hills, terraced river
valleys, lakes. Falls and cave mouths are emitted as records for other lanes to dress.

## Where

| Piece | File |
|---|---|
| Data: kinds, per-biome [amplitude, scale], fades, pools, lakes, falls, caves, shape constants | `data/themes/fantasy/lands/landforms.json` |
| GDScript design (the reference) | `game/world/region/region_design.gd`: `_landform_params`, `_lf_shape`, `_country` (blend), `_height` (fade, river terraces, field benches), `_basins` (lakes, pools), `_pool_centre`, `_setup_lakes`, `_setup_falls`, `cave_mouths`, `water_at`, `_query_river_info` |
| C++ mirror, bit for bit | `gdx/src/region/region_design_kernel.cpp/.h`: `lf_shape`, `basins`, `pool_centre`, `country`, `height`, `node`, `node_values` (29 numbers now) |
| ABI | `RegionKernel::abi()` 2 -> 3 (`gdx/src/region/region_kernel.h`), `RegionPageField.KERNEL_ABI` 2 -> 3; `RegionDesign.VERSION` 2 -> 3 |
| Gates | `game/world/region/tests/test_region_landforms.gd` (new); `test_region_pages.gd` unchanged and passing |
| Pictures | `game/world/region/tools/landform_pictures.gd` (top-down, sections), `landform_frames.gd` (real frames), `landform_probe.gd` (forced-biome plans) |

**The Windows DLL must be rebuilt.** With an old DLL `abi()` is 2, `kernel_ok()` is false and the GDScript design and
cells run (the fallback: same ground, about 40x slower per page).

## How

`bparam` grew from 9 to 35 numbers per biome: the 9 country numbers, then [amplitude, scale] for 13 kinds
(`mesa canyon dune crag tor hollow hummock pool cone lava terrace cliff bench`). In `_country`, inside the existing loop
over the plan's biomes (the same wander, so landforms change exactly where woods and rock do), each biome with a
weight adds `w * shape(kind, x, z, amplitude, its own scale)`. Shapes are evaluated at each biome's own scale and
blended by weight, so a mesa field of 170 m tables fades into the steppe beside it (or into a redrock field of 260 m
tables) without stretching its noise. Pools, river terraces and field benches blend [strength, strength x scale] and
use the amplitude-weighted mean scale.

In `_height` the landform relief is added after the seeded detail and faded by
`ss(6, 30, road edge) * ss(14, 40, river edge) * (1 - hamlet pad) * t (skirt)`. Road beds are laid in setup with
landforms off (`_lfk[K_LF_ON] = 0` during `_setup_roads`), so the ground within 6 m of every road is exactly the
ground without landforms (gated), and roads never cross a cliff. Belorgard's square and the skirt are untouched
(t = 0 at the border). The far ring samples the same design (cones and mesas show on the horizon; lakes colour it
because their shore distance is folded into `O_EDGE`).

| Kind | Shape | Used by (data) |
|---|---|---|
| mesa | tables: 3-octave noise through steep smoothsteps: talus apron 0.12 A, cap cliff to 0.65 A, butte tier +0.35 A | badlands, redrock_canyon |
| canyon | flat-floored trench along a noise's mid-line, shallowing out in places (walk-out ramps) | badlands, redrock_canyon |
| dune | asymmetric ridges across the wind (`dune_wind_deg`): 78% gentle back, 22% slip face; crests wander and vary in height | desert_dunes, oasis |
| crag | ridged noise cubed (aretes) with a finer ridged set | alpine, glacier, pine_upland, crystal_barrens, skyshard_reach, coastal_cliffs |
| tor | steep stacks where a noise peaks, second tier on the highest | highland_moor, karst (pinnacles), savanna (kopjes), alpine, birch_hills |
| hollow | shallow bowls | highland_moor, fen, karst (dolines), glacier, deepwood, warscar |
| hummock | small bumps | fen, tundra, taiga, marshes, lakeland |
| pool | standing water in small clumped basins on a 40 m grid, level from the ground at the pool's centre | fen, moor, tundra, taiga, oasis, marshes |
| cone | cinder cones in some cells of a grid, crater in the top | ashlands |
| lava | blocky rough field | ashlands, obsidian_fields |
| terrace | river-valley terraces: flat treads and short risers above the river surface, 6..40 m from the bank | badlands, steppe, savanna, meadow, river_delta, blossom_vale |
| cliff | one long scarp along a noise contour (escarpment, headland) | chalk_downs, coastal_cliffs, alpine, redrock, ashlands, obsidian |
| bench | field terraces: the hillside cut into level benches (1.75 m) with a short bank between | olive_terraces (the registry lane's new biome) |

`rough` in a biome's landforms entry replaces its relief under the lattice (badlands 0.3: flat plains between mesas).

**Lakes** (`_setup_lakes`): candidates from a seeded hash, accepted where the biomes like a lake (`lake` per biome),
clear of Belorgard and its skirt, roads, the river, hamlets and each other, on a rim even enough (`max_rim_relief_m`).
Level = just under the rim's lowest point (0.25 m grid). In `_basins`: a bowl inside a wobbly shore, a rim at
level + 0.3 to 1.3 R, then the ground eases down 1 in 2 for 8 m (never under the water beside it). `O_WATER` = the
level, so the pager's existing water meshes (`region_water.gd`, read from `d_water`) draw lakes and pools with no
change there; `water_at` and `_query_river_info` know lakes (sites keep off them). Pools are the same basin, one at
most per cell of a 40 m grid, with existence, size and level read at the pool's centre so a pool is coherent.
Default seed 1 has no lake (its biomes like lakes little); a lakeland region has one at (325, -525), r 39 m.

**Falls** (`design.falls`): records `{pos, dir, top_y, foot_y, drop}` where the river's level drops more than
`falls.min_drop_m` within `falls.within_m`. The river stays out of the landforms (they fade 14-40 m from it) and its
levels come from the plan in 0.25 m riffles, so seed 1 has none. Not done: drawing page falls. `VoxelOverworld`'s falls
(`_falls_task`, `_build_falls_spray`) are hard-wired to Belorgard's geometry (`FALLS_DROPS`, `FALLS_X0/X1`, fixed
rocks); reusing them needs them parametrised by a record (lip line, drop, width), which is an edit in a file owned
elsewhere. Left for the lane that owns water or VoxelOverworld; the records are ready.

**Caves** (`design.cave_mouths()`, built on first call, ~30-250 ms with the kernel): cliff faces on a 14 m grid
(slope over 1.1 and 5 m of relief across 14 m), the mouth at the cliff's foot, `{pos, y, facing, size, relief, biome}`,
spaced 110 m, at most 24, clear of roads, water, hamlets and site pads, highest cliffs first. Data for the POI lane and
dungeons (cloud K). No mouth is drawn yet.

## Gates (this branch, Linux toolchain)

| Gate | Result |
|---|---|
| `test_region_landforms.gd` | PASS 18/18: kernel = GDScript bit for bit over 6972 points in 14 forced designs (every kind); determinism; badlands tables 13% of open ground, 60% of tops under slope 0.1, cliffs 3.7%; dunes repeat every ~48 m along the wind on 5/6 lines, slip face 0.87 vs back 0.25; alpine 33 m own relief; moor tors 8%, hollows 21%; fen pools 0.9%; ashlands cones 34 m with craters; lake bowl and rim; olive benches (11% on banks vs 28% flat ground); steppe-badlands border 45 m; ground under roads unmoved (default, badlands, alpine); hamlet pads level; caves on cliffs |
| `test_region_pages.gd` (full, every page) | all PASS except "shipped field cache used" (see below): bit parity of design grids/nodes/cells/meshes/collision, seams, pads, river, bounds rise (tors softened for it), live streaming |
| `tools/ci/shipped_cache_check.sh` | FAIL by name only: every file's bytes equal the shipped ones (md5 of all 14 compared), but `ShippedCache.data_key()` hashes every JSON under `data/themes`, and `landforms.json` is new there. The base passes. The lead must rebake (`--write`) after merging the L lanes, or leave `themes/fantasy/lands` out of `DATA_DIRS` |
| `test_region_sites` 21/21, `test_region_far` 15/15, `test_region_readers` 35/35, `test_region_callers` 15/15, `test_settlement_planner` PASS | PASS |
| `test_region_safety` | 83/83 after a small edit: W2 measured a set-down body against the design's smooth height; on a slope over 0.11 the cells step 0.5 m and a body stands up to 0.27 m under it (landforms put the probe at (-600, -150) on such a slope). It now measures against `RegionPager.ground_y` (the page's cells once built) |
| `raw_rng_lint check` | 0 findings (hashes of position and seed only) |
| `game/tools/walkability.gd` | not run: its region mode checks forest trunks, not page terrain |
| Road beds | laid before landforms: unchanged; the design's own beds have stretches over the cart limit at pinned ends on the base too (printed by the test) |
| Page design time (kernel, one thread, 525x525 nodes) | default plan 370 -> 380 ms, badlands 350 -> 360 ms, fen 315 -> 352 ms (pools cost the most) |

## Pictures (`docs/cloud/l/landforms/`)

Top-down hillshade (light NW, 5 m contours, water blue, roads buff, cave mouths red), window x 300..1000,
z -560..140, 1.4 m a pixel, seed 1, the plan's biome lattice forced to one biome (`landform_probe.forced_plan`; the
planner's knobs cannot remove the basin biome, so the lattice is replaced): `badlands.png`, `redrock_canyon.png`,
`desert_dunes.png`, `alpine.png`, `highland_moor.png`, `fen.png`, `ashlands.png`, `obsidian_fields.png`, `karst.png`,
`chalk_downs.png`, `lakeland.png`, `steppe.png`, `olive_terraces.png`. Border: `border_steppe_badlands.png` (split at
x 650). Whole valley, default seed 1, coloured by dominant biome: `default_seed1.png`. Sections (1 m a pixel, 2 px a
metre up, ticks every 50 m): `section_badlands.png` (z -200), `section_dunes_along_wind.png`, `section_ashlands.png`
(z -330). Real frame (llvmpipe/Compatibility renderer under xvfb, colours not the PC's): `frame_badlands.png`, camera (560, 50.5, -120) looking at (650, 38.9, -238): a mesa table's rim in the foreground, the cliff stepped in 0.25-1.5 m cell terraces; the ground is still green turf because colour per biome is another lane's (looks).

Level-designer read: dunes and cones read at once; mesas read as broad tables with cliffs and buttes, canyons as thin
trenches (could be wider); the moor's tors are many small stacks; fen pools are still a scatter of small round pools
rather than a mire (raise density and size, or merge pools, next); alpine crags read as aretes.

## Camera places for the PC

Forced biome (run `landform_frames.gd -- biome=<id> cam=x,h,z at=x,z`; h = metres over the ground there):

| Biome | Camera (x, z, height) | Look at (x, z) |
|---|---|---|
| badlands | 560, -120, +25 | 650, -238 (a table and its cliff) |
| desert_dunes | 600, -300, +12 | 700, -230 (across the ridges, slip faces toward you) |
| ashlands | 470, -110, +30 | 454, -406 (a cone with its crater; another at 419, -182) |
| alpine | 700, 0, +40 | 900, -300 |
| fen | 500, -300, +6 | 560, -360 |
| lakeland | 250, -440, +10 | 325, -525 (the lake) |

Default seed 1 (no forcing): moor tors and pools east of the river, south-east: stand on the east highroad at
(660, 264) looking south-west to (500, 600). Pine upland crags: the north-east corner, (800, -800) looking north.
