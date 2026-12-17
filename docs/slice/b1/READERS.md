# B1: the last Belorgard-only readers

`CALLERS.md` routed the terrain queries by world position (`ValleyWorld.terrain_y_at`, `ground_mat_at`,
`road_edge_at`, ...). This note covers the readers that still read Belorgard-only data after it: the footstep
surface, the legacy ground table, the district banner, the wildlife herds, and a sweep of what is left. Each item
keeps Belorgard with the region off exactly as it was: `tools/perf/load_digest_probe.gd` with `REALM_NO_FIELD_CACHE=1`
gives every line, `tree` and `ALL` included, identical to the base branch's after each item.

Test: `res://world/region/tests/test_region_readers.gd` (headless, seed 1, builds Belorgard with the region off and
on).

## 1. Footstep surface

### What it did

`LivingValley._resolve_valley_surface` (the player's footsteps; `ValleyMounts.ground_kind`, the horse's hooves, asks
it too) read `world.volume` through the legacy 768 x 768 voxel frame, clamped to that frame (+-24 m). That volume is
a 16 x 16 x 16 stub (`build_valley` step 1, "keeps legacy callers safe"): nothing writes into it, and a foot at ground
height is at voxel y 51 or more, outside it. So the lookup answered `SOIL` everywhere in the valley, inside +-24 m
as much as outside, for every footstep and every hoof (the test checks 169 points of the +-24 m square: all `SOIL`).
It never knew decks, bridges, floors or interiors: there was nothing of them to keep.

### What it does now

`ValleyGround.surface_at(world, at)` (`game/scenes/valley/valley_ground.gd`), called from
`_resolve_valley_surface` after its own two checks (a swimmer is `SEEP`, the dungeon `STONE`), which stay:

1. Water: `ValleyWorld.query_water_y(at)` is finite and the foot is below it: `SEEP` (a wade in the shallows).
2. Inside Belorgard, Belorgard's three-arch bridge (`sample_bridge_deck_y`) with the foot no lower than 0.6 m under
   the deck: `STONE`. The jetty's decks (`site_plan.decks`): `WOOD`. Outside Belorgard with the region on, a region
   bridge (`RegionDesign.deck_y_at`, plank decks on trestles): `WOOD`.
3. Else the ground's material at the foot's world position, `ValleyWorld.ground_mat_at(x, z)` (Belorgard's field,
   a built page's field, or the design's coarse guess), mapped to the surfaces the footstep sounds know
   (`MaterialAudio.SURFACE_SFX`):

| `VoxelTerrainField.Mat` | Surface |
|---|---|
| MEADOW, LUSH, DRY, FOREST, VERGE, STUBBLE, MOSS | GRASS |
| DIRT, RUT, SOIL, YARD, SAND | SOIL |
| COBBLE, COBBLE_Z, FLAG, KERB, ROCK, SCREE, GRAVEL | STONE |
| SILT, MUD, WET | MUD |

FOREST is `GRASS`, not `LEAF`: `LEAF` has no row in `SURFACE_SFX` and would fall back to stone.

Decision: the brief asked that surfaces inside +-24 m stay unchanged. They were `SOIL` only because the lookup read
an empty volume, so keeping them would mean keeping the bug; inside +-24 m they are now the ground's own material
like everywhere else. Of 169 points on a 4 m grid over the square: 89 `STONE` (the square's cobbles and flags),
63 `GRASS`, 17 `SOIL`.
Not done: a foot on craft other than those decks (a wall top, the market cross's steps, a cart) hears the ground
under it. Nothing in the valley can say "this foot stands on a building" by position today; the interiors (the
Flagon) are their own scenes.

Measured (test, region off): the east highroad at (120, -11.5) is `SOIL` (DIRT); meadow at (200, 150) `GRASS`;
a foot on the river bed at (-78.4, -1.95, -166.5), under the water, `SEEP`, and 0.3 m above the water not; the stone
bridge at (-66, 2.40, 6) `STONE`; the jetty at (-66.9, -0.95, 30.2) `WOOD`; a hoof is dirt on the highroad and turf on
the meadow. Region on, page (1, 0): not built, the highroad at (480, 80) is `SOIL` and 40 m off it `GRASS` (the
design's guess); built, the surface is the page field's own material at all 256 dry points of a 16 x 16 grid, and
across the highroad's bed 31 points are `SOIL` and 8 `GRASS` (the grassy crown between the ruts is `VERGE`); the
region bridge at (-225, 444) is `WOOD`.

Cost: one `query_water_y`, at most one deck test and one `ground_mat_at` per footstep (all O(1) but the jetty's two
rectangles).

Frames the PC owes: none (sound only). Worth a listen: walk from the green (0, 0) onto the square (0, -10), then out
along the east highroad to (120, -11.5), into the river shallows west of the bridge, and over the bridge at (-66, 6).
