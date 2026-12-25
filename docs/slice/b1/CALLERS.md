# B1: the terrain readers, routed by world position

`PAGING.md` section 4 left three readers of Belorgard's own field (`world.landscape.voxel_field`) marked "next". Outside
Belorgard that field answers from its clamped edge: at (430, 10), on the vale highroad 174 m past the border, it said
"no road"; at (400, -18), 18 m off the highroad, it said "road" (Belorgard's own highroad ends at (254, -18)). This
note says what replaced those reads, what the replacement answers where a page is not built, and why the legacy
ground table stays.

## 1. The queries (`ValleyWorld`, one block after `ground_y_at`)

| Query | Field answer | Answer with no field (page not built, or a closed page) |
|---|---|---|
| `terrain_field_at(x, z)` | the `VoxelTerrainField` holding (x, z) | `null` |
| `terrain_y_at(x, z)` | `height_at`: top of the ground cell | `design.sample_height` |
| `road_edge_at(x, z)` | `road_edge_at`: road edge distance, negative on the bed | `design._query_road_info(x, z).x`, capped at 99 like the field |
| `river_edge_at(x, z)` | `river_edge_at`: open water edge distance | `design._query_river_info(x, z).x`, capped at 60 like the field |
| `height_range_at(x, z, hx, hz)` | `height_range`: lowest and highest cell under the rectangle | min and max of `terrain_y_at` at the centre and four corners |
| `ground_mat_at(x, z)` | `mat_at` (`VoxelTerrainField.Mat`) | coarse: `GRAVEL` within 0.5 m of water, `DIRT` on a road bed, `MEADOW` elsewhere |
| `water_level_at(x, z)` | the field's `water_level` | `RegionDesign.MERE_LEVEL` |

Which field: inside Belorgard (x, z in [-256, 256)) and everywhere with the region off, Belorgard's field, so with the
region off every query is exactly what the readers computed before (past the edge too, clamped as before). Outside
Belorgard with the region on, `region.page_field(x, z)`, the page's field once the pager has built it (it builds a page
field inside 560 m of a camera and drops it beyond 700 m). Otherwise the design. The same rule as `ground_y_at`,
`is_walkable`, `query_water_y` and `out_of_world`.

Every query answers for any position, loaded or not, on an open page, a closed one or far off the map
(simulation reads world positions, never loaded blocks). Blocks never come into it: a page's field exists before any
of its blocks are live and does not depend on them.

## 2. Where the design answer and the field answer differ

The answer at a position depends on whether its page's field is built at that moment. Measured on page (1, 0), seed 1,
4096 points on a 64 x 64 grid off the cell lattice (`test_region_callers.gd` prints these lines):

| Query | Field minus design |
|---|---|
| ground height | mean 0.089 m, median 0.080, p95 0.221, p99 0.255, max 0.784 m |
| road edge, either within 10 m (311 points) | mean 0.004 m, p95 0.006, p99 0.084, max 0.398 m; max over all points 0.398 m |
| on the road (edge <= 0) | the same answer at all 78 points where either says road |
| water edge, either within 20 m (178 points) | mean 0.010 m, p99 0.035, max 0.042 m |
| material | same id at 25.7 % of points; same road / not-road class at 99.6 % |

Why: the field's height is the cell's top, in 0.25 m steps, with road beds graded and bumps smoothed (the max, 0.78 m,
is a road bed cut into a slope); the design's is the smooth surface under it. The field's road and water distances
are the design's sampled on a 1 m grid and interpolated, so they part only at segment joins and bends (0.4 m at most).
The design has no material map: the fallback only tells road, water and grass apart, which is all `HorseTerrain`
and the props ask of it (meadow, lush, dry and forest floor all read as `MEADOW` until the page is built).

So: a horse's "on the road" does not change when a page loads. A prop placed or a height read off an unbuilt page
can move by up to 0.8 m in y when the page builds, and a prop's "is this level ground" (`height_range_at`) answers
from five points instead of every cell. Nothing places props on pages yet; when something does, it should place
them once the page's field is built (or from the design, and keep that answer), not mix the two.

## 3. The readers changed

- `HorseTerrain.on_road` (`game/mounts/horse_terrain.gd`): two lines at the top of the function. A world with
  `road_edge_at` (ValleyWorld) answers `world.road_edge_at(x, z) <= 0`; anything else (the tests' made-up ground)
  goes on as before. `HorseTerrain.inside` was already right: it reads `world.world_bounds`, which is the union of
  the open pages when the region is on. It does not refuse country that is not loaded: the fence (a solid box per
  block not live) and `out_of_world` hold that, as for the rider.
- `ValleyGroundedProps` (`game/scenes/valley/valley_grounded_props.gd`): `_blocked`, `_toward_road`, `_fit`,
  `_record`, `_wreck_spot` read `world.road_edge_at`, `world.river_edge_at`, `world.terrain_y_at` and
  `world.water_level_at` instead of `world.landscape.voxel_field`. `build` still requires Belorgard's field to exist
  (it places Belorgard's props).
- `ValleyWaystoneStones` extends `ValleyGroundedProps`; its only field read was the same `build` guard, and its own
  `_fit` already used `world.ground_y_at`. It is routed through the base class with no edit of its own.

Searched and left:
- `valley_world.gd` `is_walkable` reads `landscape.voxel_field.height_range` only inside Belorgard (outside it
  already goes to `region.is_walkable`). Right as it is.
- `game/ai/wildlife_herds.gd:137-140` asks `landscape._query_river_info` / `_query_road_info`: Belorgard's design, not
  its field, unclamped (it is a nearest-segment distance), so it is not wrong past the edge, only blind to the page's
  roads and mere. Not in this lane; it should call `world.road_edge_at` / `river_edge_at` when herds roam the pages.
- `game/tools/*` (digest probe, map dump, bench, captures) read Belorgard's field on purpose.
- No `WORLD_BOUNDS`, `absf(..) > 25` or `256.0` meaning "the edge of the world" in `game/mounts/` or `game/travel/`.
  In `game/scenes/valley/` only `valley_world.gd`'s own uses (`world_bounds` set from the pager, and the
  inside-Belorgard tests of the routed queries) and the landscape builder's (Belorgard's own design).

## 4. The legacy ground table (`NX = NZ = 768`): left, and what holds it

`_rebuild_ground_table` fills `ValleyWorld.ground`, 768 x 768 ints over +-24 m (1/16 m voxels, in 8 x 8 blocks from
`landscape.ground_y_at`), at load. It is not removed, because six functions in four files read it, and one test fills it:

| Reader | Function |
|---|---|
| `game/scenes/valley/valley_pillar_hub.gd:133` | `build_waystones`: the guild waystones' voxel y |
| `game/scenes/valley/valley_activity_stations.gd:441` | `build_stations`: the activity stations' voxel y |
| `game/scenes/valley/valley_road_encounters.gd:493, 502` | `sample_terrain_y`, `_grounded_world_pos_for_voxel` |
| `game/scenes/valley/valley_wilderness_sites.gd:472, 481` | `sample_terrain_y`, `_grounded_world_pos_for_voxel` |
| `game/tests/test_overhaul_p1_ui_detox.gd:530` | fills the table with `GROUND_Y` on a world it never builds |

`NX`, `NY`, `NZ` and `off` stay whatever happens to the table: they define the 1/16 m voxel frame of `anchors`,
`structures` origins, `vox()`, `world_pos()` and `solid_v()`, used by ten game files (hamlet scenes and actors,
`living_valley.gd`'s surface lookup among them) and about twenty tests.

The table can go without changing anything when someone owns those four files: each read equals
`clampi(roundi(landscape.ground_y_at(cx, cz) / S) - 1, GROUND_Y, NY - 5)` at the centre (cx, cz) of the reader's
8 x 8 voxel block, which a `ValleyWorld` function could compute on demand (with `GROUND_Y` when there is no
landscape, which is also what the detox test needs). Note for whoever does it: `sample_terrain_y` in road encounters
and wilderness sites clamps world positions to +-24 m, so anything they ground beyond that stands at the height of
the table's edge. That is a live clamped-edge bug of the same kind as this note's, inside Belorgard; fixing it
changes where things stand, so it is not a no-change removal.

## 5. Shared-file edits

| File | Function | Why |
|---|---|---|
| `game/scenes/valley/valley_world.gd` | new block after `ground_y_at`: `terrain_field_at`, `terrain_y_at`, `road_edge_at`, `river_edge_at`, `height_range_at`, `ground_mat_at`, `water_level_at` | the queries; one contiguous insertion, nothing else moved |
| `game/mounts/horse_terrain.gd` | `on_road` (two lines) | the horse's road test by world position |
| `game/scenes/valley/valley_grounded_props.gd` | `_blocked`, `_toward_road`, `_fit`, `_record`, `_wreck_spot` | props grounded by world position |

## 6. Tests

- `res://world/region/tests/test_region_callers.gd` (new): region off, every query equals Belorgard's field exactly at
  2401 points over [-300, 300] (past the edge included), and `on_road` equals the old reading; region on with page
  (1, 0) not built, every query is the design's answer at 677 points on an open page, a closed page, a page off the
  map and a point 7 km out; inside Belorgard the field's own; with page (1, 0) built, a horse is on the highroad at
  (430, 10) (old: off) and at (604, -27), and off it 30 m beside each, and off it at (400, -18) (old: on); every query is
  the page field's own; the measurements of section 2.
- Run with it (headless, seed 1): `test_region_callers` 14/14, `test_region_pages` 20/20, `test_grounded_props` 54/54,
  `test_waystone_stones` 37/37, `test_prop_collision` 35/35, `test_review_props_travel` 4/4, `test_valley_mounts`
  97/97, `mounts/tests/test_horse_ride` 39/39. `tools/perf/load_digest_probe.gd` with the region off and
  `REALM_NO_FIELD_CACHE=1`: every line, `tree` and `ALL` included, identical to the base branch's.
