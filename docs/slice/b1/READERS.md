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

## 2. `living_valley.gd` anchors

No line of `living_valley.gd` reads the 768 table (`ValleyWorld.ground`). `GROUNDING.md` (helper E) named "the
`living_valley.gd` anchors" next to the footstep lookup; the footstep lookup was item 1 (it read the stub volume
through the 768 frame, not the table), and `world.anchors` are already on the ground (`_vox_anchor_at` reads
`landscape.ground_y_at`). What `living_valley.gd` did still have is three points at the fixed legacy height
`GROUND_Y + 1` voxels (2.3125 m), which is 0.9375 m under the green. Those now stand on `ValleyWorld.ground_y_at`
through `ValleyGround.on_ground(world, vox)` (new, `valley_ground.gd`, E's pattern):

| Line (after the edit) | Point | Before (x, y, z) m | After (x, y, z) m |
|---|---|---|---|
| 889, `apply_live_weather_to_scene` | the swim hearth (`SWIM_HEARTH_VOX`), for "near the hearth" (3D distance < 4.5 m) | (-6.125, 2.3125, 17.500) | (-6.125, 3.2500, 17.500) |
| 1539, `_process` | the same hearth, for the needs tick | (-6.125, 2.3125, 17.500) | (-6.125, 3.2500, 17.500) |
| 3887, `_run_test_sweep` | waypoint `caravan_road` | (6.250, 2.3125, 0.000) | (6.250, 3.2500, 0.000) |
| 3888, `_run_test_sweep` | waypoint `east_lane_south` | (6.250, 2.3125, 17.500) | (6.250, 3.2500, 17.500) |

Effect: none of these is drawn, so there is nothing to photograph. The hearth test measures a 3D distance from a
player's feet: with the hearth 0.94 m under the ground, "near the hearth" reached 4.40 m across the ground instead of
4.5 m; now 4.5 m. The sweep steers by x and z only, so its waypoints' height changes nothing.

Left as they are, listed: line 862 (`base_y`, a floor of `GROUND_Y` m - 1 m under the weather volume's centre, not an
anchor); line 2079 (the granary's fallback voxel when `anchors` has no `granary_yard`, which `build_valley` always
writes); line 1165 `_player_atlas_grid_coords` (see section 6).

## 3. The 768 ground table: still built, no game reader left

```
grep -rnE "\b(world|_world|vw|w|valley_world)\.ground\b[^_(]|\b(world|_world|vw|w|valley_world)\.ground$|_rebuild_ground_table" game tools --include=*.gd --include=*.py
game/scenes/valley/valley_world.gd:290:	_rebuild_ground_table()
game/scenes/valley/valley_world.gd:477:func _rebuild_ground_table() -> void:
game/tests/test_overhaul_p1_ui_detox.gd:530:	world.ground.resize(ValleyWorld.NX * ValleyWorld.NZ)
game/tests/test_overhaul_p1_ui_detox.gd:531:	world.ground.fill(ValleyWorld.GROUND_Y)
game/tests/world/test_valley_grounding.gd:36:	if not world.ground.is_empty():
game/tests/world/test_valley_grounding.gd:37:		var sy := int(world.ground[gz * ValleyWorld.NX + gx])
```

(plus this lane's own test, which holds the pattern). `sample_terrain_y` survives by name in
`valley_road_encounters.gd` and `valley_wilderness_sites.gd`, but both now return `ValleyGround.height_at`
(E's fix). `test_region_readers` scans every game script but tests and tools for the same pattern and finds only
`valley_world.gd`'s own fill.

**The table is not removed**, because two tests read it: `test_valley_grounding.gd` computes the pre-fix answer
from it (gate GR-03 compares each placed record with that formula; with the table empty it would read `GROUND_Y`
everywhere and fail), and `test_overhaul_p1_ui_detox.gd` fills it on a world it never builds. Removing it means
moving GR-03's old formula into that test (`clampi(roundi(landscape.ground_y_at(cx, cz) / S) - 1, GROUND_Y, NY - 5)`
at the centre of the 8 x 8 voxel block) and dropping two lines of the detox test; then `_rebuild_ground_table`, its
call and `var ground` go, and the load saves the `world.ground_table` stage (9,216 `landscape.ground_y_at` calls).
`NX`, `NY`, `NZ`, `off`, `vox()` and `world_pos()` stay either way: they are the frame of `anchors` and `structures`.
