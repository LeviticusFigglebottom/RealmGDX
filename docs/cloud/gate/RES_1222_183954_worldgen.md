# Result 1222_183954_worldgen (part, 20:26 UTC)
- branch: claude/prod-worldgen2 @ 531507db; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 18 pass, 3 red; SCRIPT ERROR 0; leaks at exit: none

- `test_m8_city_structures` does not exist; its nearest name, `test_m8_city_structures_integrated`, was run.
- test_house_room is new on this branch (trial-s4b b10a31ee has no such file), so there is no base to compare with.

test_ways_ridden, the lines asked for (9 leading blanks, 'gates gone through', the sums and any FAIL):
```
set=0: 0 lines with 9 leading blanks
set=1: 6 lines with 9 leading blanks
         [0] _signposts (res://world/roadside/region_roadside.gd:630)
         [1] setup (res://world/roadside/region_roadside.gd:68)
         [2] prepare (res://world/region/region_pager.gd:224)
         [3] build_valley (res://scenes/valley/valley_world.gd:306)
         [4] _ride (res://world/region/tests/test_ways_ridden.gd:164)
         [5] _run (res://world/region/tests/test_ways_ridden.gd:149)
set=5: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (0 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 5: 0 places in all
SUMMARY PASS
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| data_tools | PASS | 585 | 0.9 |  |
| test_culture_forms | PASS | 44 | 0.6 |  |
| test_house_room | **FAIL** (exit 1) | 537 | 0.6 |  |
| test_m4_structures_in_game | PASS | 185 | 0.2 |  |
| test_m8_city_structures_integrated | PASS | 489 | 0.3 |  |
| test_region_entrances | PASS | 384 | 3.5 |  |
| test_region_lay | PASS | 55 | 0.6 |  |
| test_region_pages | **FAIL** (exit 1) | 339 | 2.6 |  |
| test_region_sites | PASS | 157 | 2.2 |  |
| test_region_sweep | PASS | 351 | 2.2 |  |
| test_settlement_build | PASS | 245 | 4.5 |  |
| test_settlement_doors | PASS | 411 | 4.0 |  |
| test_settlement_dress | PASS | 62 | 0.6 |  |
| test_settlement_looks | **FAIL** (exit 1) | 42 | 0.6 |  |
| test_settlement_people | PASS | 40 | 0.6 |  |
| test_settlement_placement | PASS | 100 | 0.7 |  |
| test_settlement_planner | PASS | 72 | 0.6 |  |
| test_settlement_services | PASS | 90 | 1.3 |  |
| test_settlement_tiers | PASS | 224 | 0.7 |  |
| test_town_variants | PASS | 14 | 0.9 |  |
| test_ways_ridden:set=5 | PASS | 383 | 2.2 |  |

```
test_house_room
  FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
test_region_pages
  FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (4243cc4979a35d1e; shipped -; read this run: on false, off false, user:voxel_field_10350584c39614bd69d67227.bin and user:voxel_field_10350584c39614bd69d67227.bin)
test_settlement_looks
  FAIL no two settlements of a valley share their set of looks
```

To come: test_ways_ridden:set=0, test_ways_ridden:set=1, test_ways_ridden:set=2, test_ways_ridden:set=3, test_ways_ridden:set=4, test_ways_ridden:set=6
