# Result 1222_233014_worldgen (final)
- branch: claude/prod-worldgen2 @ 6743e2e0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 22 pass, 5 red; SCRIPT ERROR 0; leaks at exit: none

- **world_hashes.gd only=country, against 531507db (the commit asked last): 213 of 217 lines the same.** Different are the `boxes` of two blocks, (1, 0) (2, 3) and (-1, 1) (3, 0), and the two quads they lie in, (1, 0) (512, 0) and (-1, 1) (-512, 256): colliders moved, no picture, height or roadside did.
- test_region_pages: the shipped field cache for key 4243cc4979a35d1e is missing, as on 531507db.
- test_ways_ridden set=6 also has a red plant of its own: "and is under a horse's bulk", for the sill 0.14 m high across the way.


test_ways_ridden, the lines asked for (9 leading blanks, the gates line, the sums and any FAIL):
```
set=0: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (8 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS
set=1: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (9 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 1: 0 places in all
SUMMARY PASS
set=2: 1 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (11 gates gone through)
         gate: a slope of 0.33 in a metre at (522.0, -197.2), hearthfolk village hamlet_3 [near: ]
FAIL gate: 1 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 1 places in all
SUMMARY 1 FAILED
set=3: 3 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (7 gates gone through)
         road: Ground_1_0_1_2  HeightMapShape3D , 9.1 m off in the way at (475.6, 40.0), road_9 [near: ]
         road: a slope of 0.41 in a metre at (476.4, 40.0), road_9
         gate: a slope of 0.34 in a metre at (483.7, 40.0), canopy_kin town hamlet_2 [near: ]
FAIL gate: 1 places a cart would stop at
ok   town: 0 places a cart would stop at
FAIL road: 2 places a cart would stop at
       set 3: 3 places in all
SUMMARY 2 FAILED
set=4: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
set=5: 8 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (5 gates gone through)
         gate: a cart strikes @StaticBody3D@16869  BoxShape3D (36.8, 90.0, 31.2), 22.8 m off at (-559.7, 10.9), clanfolk town hamlet_3, gate at (-559.1, 11.1)
         gate: a horse refuses @StaticBody3D@16869  BoxShape3D (36.8, 90.0, 31.2), 23.0 m off, 0.90 m over the ground at (-557.9, 10.9, 12.2) at (-559.1, 11.1), clanfolk town hamlet_3, gate at (-559.1, 11.1)
         gate: a rider's head strikes @StaticBody3D@16869  BoxShape3D (36.8, 90.0, 31.2), 23.7 m off at (-557.5, 11.8), clanfolk town hamlet_3, gate at (-559.1, 11.1)
         gate: a horse refuses @StaticBody3D@16869  BoxShape3D (36.8, 90.0, 31.2), 24.9 m off, 0.90 m over the ground at (-556.6, 10.9, 12.7) at (-554.9, 12.9), clanfolk town hamlet_3, gate at (-559.1, 11.1)
         gate: a cart strikes @StaticBody3D@16869  BoxShape3D (36.8, 90.0, 31.2), 24.7 m off at (-555.3, 12.8), clanfolk town hamlet_3, gate at (-559.1, 11.1)
         gate: a rider's head strikes @StaticBody3D@16869  BoxShape3D (36.8, 90.0, 31.2), 24.2 m off at (-556.4, 12.3), clanfolk town hamlet_3, gate at (-559.1, 11.1)
         gate: a cart strikes @StaticBody3D@17073  BoxShape3D (53.3, 90.0, 15.0), 26.0 m off at (-442.7, 46.1), clanfolk town hamlet_3, gate at (-440.7, 46.5)
         gate: a cart strikes @StaticBody3D@17073  BoxShape3D (53.3, 90.0, 15.0), 28.6 m off at (-445.6, 45.5), clanfolk town hamlet_3, gate at (-440.7, 46.5)
FAIL gate: 8 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 5: 8 places in all
SUMMARY 1 FAILED
set=6: 0 lines with 9 leading blanks
FAIL and is under a horse's bulk
ok   a gate stood clear for the planted beams (0 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 6: 0 places in all
SUMMARY 1 FAILED
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | PASS | 627 | 0.9 |  |
| test_biome_flora | PASS | 326 | 2.0 |  |
| test_region_entrances | PASS | 517 | 3.6 |  |
| test_region_lay | PASS | 78 | 0.6 |  |
| test_region_pages | **FAIL** (exit 1) | 443 | 2.6 |  |
| test_region_sites | PASS | 230 | 2.2 |  |
| test_region_sweep | PASS | 406 | 2.2 |  |
| test_roadside | PASS | 118 | 2.0 |  |
| test_settlement_build | PASS | 216 | 4.5 |  |
| test_settlement_doors | PASS | 402 | 4.0 |  |
| test_settlement_dress | PASS | 70 | 0.6 |  |
| test_settlement_looks | PASS | 58 | 0.6 |  |
| test_settlement_people | PASS | 44 | 0.6 |  |
| test_settlement_placement | PASS | 98 | 0.7 |  |
| test_settlement_planner | PASS | 70 | 0.6 |  |
| test_settlement_services | PASS | 97 | 1.3 |  |
| test_settlement_tiers | PASS | 222 | 0.7 |  |
| test_town_variants | PASS | 14 | 0.9 |  |
| test_ways_ridden:set=0 | PASS | 660 | 3.0 |  |
| test_ways_ridden:set=1 | PASS | 417 | 2.8 |  |
| test_ways_ridden:set=2 | **FAIL** (exit 1) | 363 | 2.7 |  |
| test_ways_ridden:set=3 | **FAIL** (exit 1) | 280 | 2.8 |  |
| test_ways_ridden:set=4 | PASS | 365 | 2.5 |  |
| test_ways_ridden:set=5 | **FAIL** (exit 1) | 383 | 2.7 |  |
| test_ways_ridden:set=6 | **FAIL** (exit 1) | 229 | 2.2 |  |
| world_hashes only=country 531507db | PASS | 236 | 4.3 |  |
| world_hashes only=country 6743e2e0 | PASS | 256 | 4.2 |  |

```
test_region_pages
  FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (4243cc4979a35d1e; shipped -; read this run: on false, off false, user:voxel_field_10350584c39614bd69d67227.bin and user:voxel_field_10350584c39614bd69d67227.bin)
test_ways_ridden:set=2
  FAIL gate: 1 places a cart would stop at
test_ways_ridden:set=3
  FAIL gate: 1 places a cart would stop at
  FAIL road: 2 places a cart would stop at
test_ways_ridden:set=5
  FAIL gate: 8 places a cart would stop at
test_ways_ridden:set=6
  FAIL and is under a horse's bulk
```
