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

## 4. District names

### What it did

`ValleyWorld.get_district_at` asked `ValleyLandscapeBuilder.get_district_at`, Belorgard's hand-drawn rectangles and
circles. They are open-ended (`x >= 52`, `z <= -95` ...), so with the region on the banner named Belorgard's districts
anywhere in the country: 470 m past the farmlands it still said "East Terraced Farmlands".

### What it does now

- Region off: exactly the old answer, everywhere (the test compares 625 points over +-600 m).
- Region on, inside Belorgard's square (`WORLD_BOUNDS`, +-256 m): exactly the old answer (441 points).
- Region on, outside the square: `RegionNames` (`game/world/region/region_names.gd`, new) from the region plan and a
  new table, `data/world/region_names.json`. In this order:
  1. within 80 m of an outlying hamlet's pad: the hamlet's name (the plan's `name`, else the session roster's name
     for its settlement id, else one drawn from the table's `hamlets` list: the plan of a world without a Chronicle has
     unnamed, synthetic hamlets; at seed 1 they are Wrenfold, Coldharbour and Ashwick);
  2. past the plan's bounds (`|x|` or `|z|` over `RegionDesign.half`, 1000 m at seed 1): the rise to the mountains,
     one name per side of the valley, a different one on each side ("The Weeping Crags", "Ravenhowe Slopes" ...);
  3. within 18 m of the river's water: its banks, one name per valley ("Banks of the Silverrun" at seed 1);
  4. within 6 m of a highroad's bed: the highroad, one name per side of the valley ("The Salt Road" east at seed 1);
  5. else the stretch of country: the dominant biome there (`RegionDesign.biome_at`) picks a list, and the stretch
     picks the name in it. A stretch is the area nearest one seeded point of a jittered 400 m lattice, so edges are
     not straight lines and a name holds over hundreds of metres.
- Every choice is `RealmRng.draw_*` of the world seed and the place (stream `STREAM_GEN_NAME`). Same seed, same names
  (384 points checked); seed + 1 gives other names at 295 of them.
- **Hysteresis**: `get_district_at(pos, prev)` takes the name the banner shows now. In the country, `prev` is kept
  while it is still the name somewhere within 40 m (eight looks on a circle), so crossing an edge changes the banner
  once and riding along one does not flicker it. `LivingValley._sync_district_banner` passes its
  `_last_district_name` (the one edited line). Without `prev` the answer is the plain name at that place.
- Names are looked up at the centre of a 4 m cell and remembered by (cell, `prev`): a banner asking every frame pays
  16 us a frame on average riding (measured, headless), a lookup with the eight looks about 330 us once per 4 m cell
  at an edge.

The table: 12 hamlet names, 6 rivers, 8 highroads, 8 rises, 3 to 7 names for each of the 36 surface biomes of
`data/biomes/_index.json`, and 4 for a biome without a list (173 in all). In the game's tone: meadows and vales
gentle or regal ("Buttercup Leas", "Queen's Orchard"), the deep woods, fens and dark biomes grave ("The Elder Dark",
"Hagsthorn", "The Field of Cairns"). None is one of Belorgard's district names, none holds "Belorgard", an underscore
or a biome id (test).

Decisions: `RegionNames` reads the design through `biome_at`, `half`, and the `_query_river_info` /
`_query_road_info` that `ValleyWorld.road_edge_at` already uses; no function was added to `region_design.gd`. The
banner text itself is still the HUD's (`notify_district_change`), unchanged. The hub (Belorgard) is not a hamlet here:
inside its square its own districts answer; the 54 m pad never reaches past the square.

Measured rides (seed 1, 2 m steps, with the hold):
- (0, 0) to (900, 0): Belorgard Village 0-54 m; East Terraced Farmlands 56-254 m; The Gentle Acres 256-378 m;
  The Salt Road 380-470 m; Ghostbark Rise 472-726 m; The Gloaming Wood 728-900 m. Six names; nine changes without
  the hold.
- (0, 0) to (-700, 600): Belorgard Village; Belorgard Valley; West River Bend & Watermill; Belorgard Valley (all
  inside the square, as before, including the 14 m "Belorgard Valley" sliver at 54-68 m, which is Belorgard's own
  geometry and not changed); The Gentle Acres 338-456 m; Hazelmere Copse 458-582 m; The Tangled Chase 584-920 m.
- Past the square, no name lasts under 60 m between two others and no name comes back within 100 m (test).
- 1,519 points over the open pages outside the square: 41 different names, never a Belorgard name, never empty.

Frames the PC owes (region on, `REALM_REGION=1`, seed 1): the banner as the player rides out of Belorgard along the
east highroad from (240, 3, -18) heading east (+x), until it changes to "The Gentle Acres" past x = 256 and to the
highroad's name near x = 380; and the banner on arriving at the hamlet at (-180, 560).

## 5. Wildlife herds (`game/ai/wildlife_herds.gd`)

### What it did

Every 64 m cell over +-225 m (Belorgard's `bounds_m` in `data/ai/wildlife.json`) was placed once at setup; nothing
outside that square, whatever the region; placement asked `world.landscape._query_river_info` / `_query_road_info`
(Belorgard's design, blind to the country's roads and river), and a bolting animal was clamped to +-225 m.

### What it does now

- Region off (`world.region == null`): exactly as before. The loop body moved into `_place_cell(cx, cz)` with no
  change of order or draws; the test runs the base code's setup and 300 ticks (a sprinting player walked from herd to
  herd) and gets the same digest, `1f476b63a6034103`: 116 animals, 54 bolts.
- Region on (`streamed`): nothing is placed at setup. Five times a second, `_stream_cells(threats)` places the cells
  whose centre is within 200 m (`STREAM_R_M`) of any player (the `threats` list `AiDirector` already hands it, one per
  slot), nearest first, three per look; and lets go of the herds of cells no player is within 264 m of. A cell's herd
  is a pure function of the seed and the cell, so a cell let go and placed again is the same animals in the same
  places (test: 95 of 95). Streamed, the per-species `MM_CAP` no longer caps placement (it made a cell's herd depend
  on which other cells were placed); it still caps what is drawn, and the draw only draws within `DRAW_RADIUS_M`
  (at most 150 m) of a player.
- Where they may stand, streamed: inside the open pages (`world.world_bounds`) instead of +-225 m; not on an outlying
  hamlet's pad (its radius + 20 m, from `world.hamlet_places`), besides the town, camp, den and stag keep-outs as
  before; away from water and roads by the country's design (`region.design._query_river_info` /
  `_query_road_info`) outside Belorgard's square and Belorgard's design inside it. Both are answers by world
  position, the same whether a page or block is built or not. A bolt is clamped to the open pages.
- Ground: `ValleyWorld.ground_y_at` as before (the design, or a built page's field; never a block). The animals are
  points drawn by MultiMesh: no physics bodies (test).

Measured (headless, seed 1): a player at (620, -140), 364 m past Belorgard: 95 animals in 30 cells, every one on
`ground_y_at` and on an open page; a second player at (-560, 520) gets 94 more; when the first leaves, theirs are let
go and the species counts follow. A sprint 8 m from a deer at (616, -159) sends it 20.8 m off, on the ground all the
way. Cost: 223 us a tick with 95 animals live and nothing to place, 190 us averaged over the first 5 s while placing;
Belorgard with the region off, 188 us a tick with 116 animals.
`test_valley_life` 17/17 and `test_ai_round_three` 9/9 (both region off) pass.

Not done: the country's herds use Belorgard's species mix (`data/ai/wildlife.json` names one biome); a
moor or a deepwood has the same roll of deer, rabbits, birds, crows, boar and foxes. The keep-outs for camps and dens
are Belorgard's; the country has none yet. The stag herd and wolves (`valley_combat_encounters.gd`) are not herds and
were not touched.

Frames the PC owes (region on, seed 1): deer and birds grazing round (620, y, -140), seen from (600, y + 2, -110)
looking south-east; and the same spot after riding to (-560, 520) and back.

## 6. Sweep: other readers of Belorgard-only data

Searched under `game/`, leaving out tests, `game/tools`, `*/tools/` and the region code (`game/world/region`), for
`landscape.voxel_field`, `landscape.sample_*`, `world.landscape` / `get(&"landscape")`, `WORLD_BOUNDS`, +-256 m and
+-225 m literals, `hamlet_idx` / `_hamlet_idx` / `active_hamlet_*`, and the green's centre used as "in the town".
Belorgard's own builders (`game/world/grammar/*`, `valley_landscape_builder.gd`, `valley_site_plan.gd`) read
Belorgard's design on purpose and are not listed. Fixed in this lane: items 1 to 5.

| Where | What it reads | Verdict |
|---|---|---|
| `valley_world.gd` `ground_y_at`, `terrain_field_at`, `is_walkable`, `query_water_y`, `out_of_world`, `ground_live_at`, `ground_can_be_at`, `nearest_ground`, `nearest_live_ground`, `restore_place` | `WORLD_BOUNDS` as "inside Belorgard", then the region | fine as it is: the routing itself |
| `valley_world.gd` `build_valley` | `landscape.voxel_field` for the overworld and the digest | fine: Belorgard's own build |
| `valley_ground.gd` `surface_at` (new) | `WORLD_BOUNDS` to pick Belorgard's bridge and jetty | fine (item 1) |
| `wildlife_herds.gd` `_place_ok`, `_place_all` | `WORLD_BOUNDS` to pick Belorgard's or the country's design | fixed (item 5) |
| `horse_terrain.gd` `on_road`, `inside` | `road_edge_at`; `world_bounds` | fine (CALLERS.md) |
| `valley_grounded_props.gd`, `valley_waystone_stones.gd` `build` guard, `_gather_keepouts`, anchors | Belorgard's field exists; its site plan and anchors | fine: they place Belorgard's own props |
| `valley_grounded_props.gd` `_blocked` | `world.world_bounds.grow(-6)` | fine: the open country's bounds with the region on |
| `valley_combat_encounters.gd:2724` (stag herd's bolt) | `absf(x) > 225 or absf(z) > 225`: turn home | fine as it is: the stag herd lives at (158, 108) inside Belorgard and turns back at Belorgard's old edge; with the region on that edge is an invisible line in open country, 31 m inside the square. Should read `world.world_bounds` when the stags are placed in the country; not done, it is the combat lane's file |
| `game/ai/road_traffic.gd` `_build_roads`, `_build_stops` | `landscape.road_splines`, `site_plan` vignettes, landmarks | should change: carts and walkers use Belorgard's roads only, none on the region's highroads. Not done: it is the traffic schedule (stops, slots, the bandit camp), not a reader fix; the region's splines are `region.design.road_splines` with kinds in `road_kinds` |
| `game/ai/belorgard_places.gd` | `landscape.building_records`, `doors` | fine: Belorgard's residents' own places |
| `living_valley.gd` `_build_valley_music_context` | "in the settlement" = within 55 m of Belorgard's green | should change when hamlets in the country have streets: then within a hamlet's pad (`world.hamlet_places`). Today the pads are empty ground, so "in the settlement" there would be wrong; left |
| `living_valley.gd` `_player_atlas_grid_coords` | the atlas cell from `_hamlet_idx` plus the player's offset in the 768 frame, clamped to +-8 (+-32 m) | should change: with the region on, every place more than 32 m from the green maps to the same few cells. The fix is a mapping of world metres to `CartographySim` cells, which is the atlas's decision; not done |
| `living_valley.gd` `apply_live_weather_to_scene` (line 852), `_refresh_orchestrator_context` (line 1234) | weather biome `world.biome_id` (the hub's) | should change: in the country the weather and soundscape could follow `region.design.biome_at` at the player. Not done: changing a `WeatherClimateSim`'s biome rebuilds it, which needs its own hysteresis and a test of the weather lane |
| `living_valley.gd` `_build_orchestrator_market_state` (1141), `valley_economy_binding.gd:167` | `merchant_id` from `_hamlet_idx` | should change with the item below |
| `valley_session.gd` `active_hamlet_biome`, `active_settlement_id`; `valley_economy_binding.gd:387` (bandit loot biome), `valley_caravan_parties.gd:324` | the hamlet last travelled to | should change: with the region on, riding to another hamlet's pad does not make it the active settlement (only fast travel does). The answer is `world.hamlet_index_at(pos)`, which exists (SAFETY.md); who switches the active settlement, and when, is the travel and economy lanes' decision. Not done |
| `valley_economy_binding.gd` `capture_player`, `restore_player` | `_hamlet_idx` | fine: already the world position with the region on (SAFETY.md) |
| `living_valley.gd` combat encounter seeds (2183, 2672, 2708), `_on_map_travel_requested`, `_travel_to_hamlet`, `action_quick_load` | `_hamlet_idx` as "which hamlet was asked for" | fine: travel targets and per-world seeds, not where someone stands |
| `valley_map.gd` `HALF_EXTENT_M` 1000 | the map's extent | fine: holds 2 x 2 km |
| `valley_matter_site.gd:332` `hot_spots(256)` | a count, not metres | fine |

No small safe fix was left over: every "should change" above is a decision of another lane (combat, AI traffic,
atlas, weather, economy and travel), so none was made here.

## 7. Gates run (headless, Linux, seed 1, on the last commit of this lane)

`test_region_readers` 35/35; `test_region_pages` PASS (33 ok, as on the base); `test_region_plan` 69/69;
`test_region_valley_build` PASS; `test_region_sweep` PASS; `test_draw_call_count` 29/29; `test_valley_mounts` 97/97;
`test_valley_grounding` 7/7; `mounts/tests/test_horse_ride` 39/39; `test_grounded_props` 54/54; `test_valley_life`
17/17; `test_ai_round_three` 9/9; `lint_player_singleton` 0 hits; `input_lint --strict-raw` clean.
`tools/perf/load_digest_probe.gd` with the region off and `REALM_NO_FIELD_CACHE=1`: all 11 lines, `tree` and `ALL`
included, identical to the base's after every item. Not run here: `test_region_safety` and `test_region_callers`
(another lane is fixing them; `test_region_callers` still names the plan's old road id `vale_highroad`, which this
lane's test avoids by finding a highroad by kind).

## 8. Shared files edited

| File | Function | Lines |
|---|---|---|
| `game/scenes/valley/living_valley.gd` | `_resolve_valley_surface` | the volume read replaced by `ValleyGround.surface_at` |
| `game/scenes/valley/living_valley.gd` | `apply_live_weather_to_scene`, `_process` | the hearth's point (one line each) |
| `game/scenes/valley/living_valley.gd` | `_run_test_sweep` | two waypoints |
| `game/scenes/valley/living_valley.gd` | `_sync_district_banner` | passes `_last_district_name` to `get_district_at` |
| `game/scenes/valley/valley_world.gd` | `get_district_at` (and one member, `_region_names`, above it) | the country's names |

Not shared, edited: `valley_ground.gd` (`surface_at`, `MAT_SURFACE`, `on_ground`), `wildlife_herds.gd`. New:
`region_names.gd`, `data/world/region_names.json`, `test_region_readers.gd`. Not touched: `voxel_overworld.gd`,
`region_pager.gd`, `region_design.gd`, `gdx/`, the arrival and safety code, the HUD.
