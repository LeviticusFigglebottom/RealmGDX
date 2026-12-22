# Result 1222_151417_worldgen
- branch: claude/prod-worldgen2 @ 4a13c0750556e51cb00bf6d178ae898668a1f406; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 1500 s guard, 3 jobs on 4 cores; answered by GT3 (all parts done)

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
### set=4: PASS (exit 0, 364s), SCRIPT ERROR 0
```
ok   set 4: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["village:clanfolk", "village:clanfolk", "village:clanfolk"]; 7 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
       4401 m of way felt, three tracks
ok   every track felt was judged (132042 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
```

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
| test_m4_structures_in_game | PASS (=== SUMMARY: 104 passed, 0 failed (181391 ms) -> PASS ===) | 183 |  |
| test_m8_city_structures | NOT FOUND in the tree | - | no test_m8_city_structures.gd under game/; see the note below |
| data_tools | **FAIL** (FAILED: save_audit mapping (--check docs/SAVES.md)) | 454 |  |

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
data_tools red lines:
```
=========================== short test summary info ============================
FAILED tools/save_audit/tests/test_save_audit.py::test_real_repo_mapping_is_complete
--
== summary (68/70 passed, 453 s, reports in /tmp/data_tools_ci.34WSVc)
FAILED: save_audit tests
FAILED: save_audit mapping (--check docs/SAVES.md)
```
- test_house_room: the one red line (2 imperial w3 cottages: way to the bed_double under 0.9 m) is the same as in earlier worldgen answers on this branch and on prod-worldgen-rooms f3419da5: known, not new.
- test_m8_city_structures: no such file; run instead as test_m8_city_structures_integrated (res://world/structures/tests/test_m8_city_structures_integrated.gd, direct): PASS 140/140, 477 s, SCRIPT ERROR 0.
- data_tools 68/70: only save_audit tests + mapping, 2 unmapped tool writes (game/tools/combat_anim/pose_dump.gd::_run line 18, game/tools/perf/title_save_notice.gd::_run line 8); the base bc60d395 has the same 2: not this commit.
- test_region_pages: the same single red line as on bc60d395 and 97a3168d (shipped field cache: game/shipped_cache has field_4fa0e5b5..., the branch's Belorgard field is keyed bf3cdcfd...; rebake with tools/ci/shipped_cache_check.sh --write once the world is final).
- ways set=0 (seed 1): the 5 town places are all at the hearthfolk town square's middle (60, -700), where road_1 and hamlet_1 street 2 meet the village_well (a 2.3-2.4 m lip, SiteCollision_settlement_hamlet_1_): the well stands in the way. Sets 1-4 are green now (set 0 was 47 places and set 4 46 road places on bc60d395).
- all parts done.
