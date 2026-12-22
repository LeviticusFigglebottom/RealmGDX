# Result 1222_151417_worldgen
- branch: claude/prod-worldgen2 @ 4a13c0750556e51cb00bf6d178ae898668a1f406; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 1500 s guard, 3 jobs on 4 cores; answered by GT3 (parts as they finish)

## test_ways_ridden (direct), one run per set
### set=0: FAIL (exit 1, 536s), SCRIPT ERROR 0
```
ok   set 0: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["town:hearthfolk", "town:fjordfolk", "village:clanfolk"]; 8 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         town: no way round the middle of the square at (60.0, -700.0), hearthfolk town, road_1
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 702.3 m off in the way at (59.2, -699.8), hearthfolk town, road_1 [near: village_well 0.8 m off]
         town: a lip of 2.38 m at (59.2, -699.8), hearthfolk town, road_1
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 704.4 m off in the way at (59.4, -701.9), hearthfolk town, hamlet_1 street 2 [near: village_well 2.0 m off]
         town: a lip of 2.31 m at (59.5, -701.6), hearthfolk town, hamlet_1 street 2
       4511 m of way felt, three tracks
ok   every track felt was judged (135342 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
FAIL town: 5 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 5 places in all
SUMMARY 1 FAILED
```
### set=1: PASS (exit 0, 352s), SCRIPT ERROR 0
```
ok   set 1: a country opened, seed 2
ok   its seed is the one asked for, 3 towns
       ["town:fenfolk", "city:imperial", "village:hedgefolk"]; 9 gates, 0 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       3773 m of way felt, three tracks
ok   every track felt was judged (113190 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 1: 0 places in all
SUMMARY PASS
```
### set=2: PASS (exit 0, 393s), SCRIPT ERROR 0
```
ok   set 2: a country opened, seed 3
ok   its seed is the one asked for, 3 towns
       ["town:wellfolk", "town:steppe_riders", "village:hearthfolk"]; 11 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       5005 m of way felt, three tracks
ok   every track felt was judged (150156 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 0 places in all
SUMMARY PASS
```
### set=3: PASS (exit 0, 342s), SCRIPT ERROR 0
```
ok   set 3: a country opened, seed 4
ok   its seed is the one asked for, 3 towns
       ["town:forgefolk", "town:canopy_kin", "village:imperial"]; 9 gates, 2 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       5598 m of way felt, three tracks
ok   every track felt was judged (167937 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 3: 0 places in all
SUMMARY PASS
```
### set=4: not finished yet

## Suites (all direct runs; none is a row in run_godot_headless_ci.ps1)
| suite | verdict | seconds | notes |
|---|---|---|---|
| test_culture_forms | PASS (SUMMARY PASS) | 41 |  |
| test_settlement_dress | PASS () | 54 |  |
| test_settlement_placement | PASS (SUMMARY PASS) | 126 |  |
| test_settlement_tiers | PASS (SUMMARY 21/21 (209234 ms)) | 218 |  |
| test_settlement_doors | PASS (SUMMARY 30/30) | 322 |  |
| test_settlement_services | PASS (SUMMARY 106/106) | 76 |  |
| test_settlement_people | PASS (SUMMARY 19/19) | 34 |  |
| test_settlement_looks | PASS (SUMMARY 10/10) | 39 |  |
| test_settlement_build | PASS (SUMMARY 8/8) | 154 |  |
| test_house_room | **FAIL** (SUMMARY 1 FAILED (120 homes)) | 585 |  |
| test_region_sites | PASS () | 161 |  |
| test_region_pages | **FAIL** (REGION PAGES: 1 FAILED) | 308 |  |
| test_region_lay | PASS (SUMMARY PASS) | 67 |  |
| test_town_variants | PASS () | 15 |  |
| test_m4_structures_in_game | running or queued | - | |
| test_m8_city_structures | running or queued | - | |
| data_tools | running or queued | - | |

test_house_room red lines:
```
ok   croft: 0 of 20 without the room (least open floor 3.0 m) 
FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
```
test_region_pages red lines:
```
ok   Belorgard's field digest with the region on equals Belorgard built alone (f37e314f55ec0a2d)
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (f37e314f55ec0a2d; shipped -; read this run: on false, off false, user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin and user:voxel_field_bf3cdcfd3d6d463abd1b24de.bin)
```
- test_house_room: the one red line (2 imperial w3 cottages: way to the bed_double under 0.9 m) is the same as in earlier worldgen answers on this branch and on prod-worldgen-rooms f3419da5: known, not new.
