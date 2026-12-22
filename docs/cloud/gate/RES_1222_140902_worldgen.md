# Result 1222_140902_worldgen
- branch: claude/prod-worldgen2 @ bc60d3950f8e982d5eae1e3c1110affe7171d688; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 1500 s guard, 3 jobs on 4 cores; answered by GT3 (all parts done)

## test_ways_ridden (direct), one run per set
### set=0: FAIL (exit 1, 395s), SCRIPT ERROR 0
```
ok   set 0: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["town:hearthfolk", "town:fjordfolk", "village:clanfolk"]; 8 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         town: @StaticBody3D@976 BoxShape3D (41.7, 90.0, 39.5), 24.4 m off in the way at (24.8, -690.7), hearthfolk town, road_1 [near: lamp_post 7.5 m off]
         road: @StaticBody3D@8748 BoxShape3D (6.5, 1.7, 6.0), 4.2 m off in the way at (-769.2, -126.9), road_4 [near: ]
         road: @StaticBody3D@8755 BoxShape3D (6.6, 1.7, 6.1), 4.7 m off in the way at (-750.1, -103.3), road_4 [near: ]
         road: @StaticBody3D@15409 BoxShape3D (6.5, 1.7, 6.0), 5.0 m off in the way at (-293.5, 364.1), road_9 [near: ]
         road: no ground (planned at 31.3, found at 33.7) at (-787.4, 145.3), road_10
         road: no ground (planned at 31.5, found at 34.1) at (-788.9, 146.6), road_10
         road: no ground (planned at 31.7, found at 34.4) at (-790.5, 147.9), road_10
         road: no ground (planned at 32.0, found at 34.7) at (-792.0, 149.1), road_10
         road: no ground (planned at 32.2, found at 35.1) at (-793.6, 150.4), road_10
         road: no ground (planned at 32.5, found at 35.4) at (-795.1, 151.7), road_10
         road: no ground (planned at 32.8, found at 35.7) at (-796.7, 152.9), road_10
         road: no ground (planned at 33.1, found at 36.0) at (-798.2, 154.2), road_10
         road: no ground (planned at 33.3, found at 36.4) at (-799.8, 155.5), road_10
       4495 m of way felt, three tracks
ok   every track felt was judged (132213 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
FAIL town: 1 places a cart would stop at
FAIL road: 46 places a cart would stop at
       set 0: 47 places in all
SUMMARY 2 FAILED
```
### set=1: FAIL (exit 1, 275s), SCRIPT ERROR 0
```
ok   set 1: a country opened, seed 2
ok   its seed is the one asked for, 3 towns
       ["town:fenfolk", "city:imperial", "village:hedgefolk"]; 9 gates, 0 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         gate: a lip of 0.15 m at (-320.0, 609.2), imperial city hamlet_2 [near: ]
         gate: a lip of 0.10 m at (-217.5, 500.0), imperial city hamlet_2 [near: lamp_imperial 6.5 m off]
       3769 m of way felt, three tracks
ok   every track felt was judged (113073 heights)
ok   the ground was there under every step (0 places it was not)
FAIL gate: 2 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 1: 2 places in all
SUMMARY 1 FAILED
```
### set=2: FAIL (exit 1, 339s), SCRIPT ERROR 0
```
ok   set 2: a country opened, seed 3
ok   its seed is the one asked for, 3 towns
       ["town:wellfolk", "town:steppe_riders", "village:hearthfolk"]; 11 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         road: @StaticBody3D@7016 BoxShape3D (6.6, 1.7, 6.1), 4.8 m off in the way at (297.1, -384.7), road_3 [near: ]
         town: @StaticBody3D@7681 BoxShape3D (71.8, 90.0, 71.4), 42.3 m off in the way at (462.5, -240.9), hearthfolk village, road_3 [near: croft 8.9 m off]
       5006 m of way felt, three tracks
ok   every track felt was judged (150192 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
FAIL town: 1 places a cart would stop at
FAIL road: 1 places a cart would stop at
       set 2: 2 places in all
SUMMARY 2 FAILED
```
### set=3: FAIL (exit 1, 290s), SCRIPT ERROR 0
```
ok   set 3: a country opened, seed 4
ok   its seed is the one asked for, 3 towns
       ["town:forgefolk", "town:canopy_kin", "village:imperial"]; 9 gates, 2 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         town: a lip of 0.50 m at (-95.8, -538.9), forgefolk town, road_4
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 759.7 m off in the way at (93.9, 753.9), imperial village, road_17 [near: herm 1.2 m off]
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 761.6 m off in the way at (95.6, 755.6), imperial village, road_17 [near: herm 1.3 m off]
         town: a lip of 0.12 m at (94.7, 754.7), imperial village, road_17
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 544.0 m off in the way at (-99.5, -534.8), forgefolk town, hamlet_1 street 2 [near: water_trough 1.0 m off]
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 542.0 m off in the way at (-99.3, -532.8), forgefolk town, hamlet_1 street 2 [near: water_trough 1.3 m off]
         town: a lip of 0.62 m at (-99.5, -534.3), forgefolk town, hamlet_1 street 2
       5604 m of way felt, three tracks
ok   every track felt was judged (168120 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
FAIL town: 7 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 3: 7 places in all
SUMMARY 1 FAILED
```
### set=4: FAIL (exit 1, 300s), SCRIPT ERROR 0
```
ok   set 4: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["village:clanfolk", "village:clanfolk", "village:clanfolk"]; 7 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         road: @StaticBody3D@8771 BoxShape3D (6.5, 1.7, 6.0), 4.2 m off in the way at (-769.2, -126.9), road_4 [near: ]
         road: @StaticBody3D@8778 BoxShape3D (6.6, 1.7, 6.1), 4.7 m off in the way at (-750.1, -103.3), road_4 [near: ]
         road: @StaticBody3D@16062 BoxShape3D (6.5, 1.7, 6.0), 5.0 m off in the way at (-293.5, 364.1), road_9 [near: ]
         road: no ground (planned at 31.3, found at 33.7) at (-787.4, 145.3), road_10
         road: no ground (planned at 31.5, found at 34.1) at (-788.9, 146.6), road_10
         road: no ground (planned at 31.7, found at 34.4) at (-790.5, 147.9), road_10
         road: no ground (planned at 32.0, found at 34.7) at (-792.0, 149.1), road_10
         road: no ground (planned at 32.2, found at 35.1) at (-793.6, 150.4), road_10
         road: no ground (planned at 32.5, found at 35.4) at (-795.1, 151.7), road_10
         road: no ground (planned at 32.8, found at 35.7) at (-796.7, 152.9), road_10
         road: no ground (planned at 33.1, found at 36.0) at (-798.2, 154.2), road_10
         road: no ground (planned at 33.3, found at 36.4) at (-799.8, 155.5), road_10
       4401 m of way felt, three tracks
ok   every track felt was judged (129411 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
FAIL road: 46 places a cart would stop at
       set 4: 46 places in all
SUMMARY 1 FAILED
```

## Suites (direct: none is a row in run_godot_headless_ci.ps1)
| suite | verdict | seconds | notes |
|---|---|---|---|
| test_settlement_dress | **FAIL** (SETTLEMENT DRESS: 2 FAILED) | 45 |  |
| test_settlement_placement | PASS (SUMMARY PASS) | 74 |  |
| test_settlement_tiers | PASS (SUMMARY 21/21 (154164 ms)) | 159 |  |
| test_settlement_doors | PASS (SUMMARY 30/30) | 333 |  |
| test_settlement_services | PASS (SUMMARY 106/106) | 99 |  |
| test_settlement_people | PASS (SUMMARY 19/19) | 37 |  |
| test_settlement_looks | PASS (SUMMARY 10/10) | 43 |  |
| test_region_pages | **FAIL** (REGION PAGES: 1 FAILED) | 255 |  |
| test_region_sites | PASS () | 174 |  |
| test_region_sweep | PASS () | 328 |  |
| test_region_callers | PASS (15 checks, 0 failed) | 55 |  |
| test_region_far | PASS () | 206 |  |
| test_town_variants | PASS () | 13 |  |

test_settlement_dress red lines:
```
     settlement_hamlet_3: the plot of settlement_hamlet_3_b2 is bare (0 pieces)
FAIL seed 1: the rule holds on 3 settlements (1 breaches)
--
     settlement_hamlet_1: the plot of settlement_hamlet_1_b2 is bare (0 pieces)
FAIL seed 3: the rule holds on 3 settlements (1 breaches)
```
test_region_pages red lines:
```
ok   Belorgard's field digest with the region on equals Belorgard built alone (f37e314f55ec0a2d)
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (f37e314f55ec0a2d; shipped -; read this run: on false, off false, user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin and user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin)
```
- test_settlement_dress: the base 97a3168d fails the same two lines (seed 1: 3 breaches there, 1 here; seed 3: 1 breach, the bare plot settlement_hamlet_1_b2, both): so not new, and better by two plots.
- test_region_pages: the one red line is the same on the base 97a3168d (200 s there). Cause: game/shipped_cache holds field_4fa0e5b5424c790442638d48.bin, but this branch's Belorgard field is keyed bf3cdcfd3d6d463abd1b24de (the user cache this run wrote), so `shipped_cache.find("field", ...)` finds nothing ("shipped -"). The shipped caches are stale for worldgen2's field: rebake with `tools/ci/shipped_cache_check.sh --write` (and bump CONTENT_VERSION if wanted) once the world is final.
- test_ways_ridden exited by itself in all five sets (275-395 s each): the hang at the end GT saw earlier did not happen on bc60d395.
- all parts done.
