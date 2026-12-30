# Result 1230_162503_worldgen_gt11 (final, 17:25 UTC, by GT11)
- branch: claude/prod-worldgen-four-try4 @ 93897a24; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **13 pass, 8 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 16:28 UTC: test_every_script_loads, test_settlement_placement, test_settlement_voice, test_settlement_looks, test_settlement_animals, test_settlement_services, test_settlement_dress, test_quarter_edge_places, test_quarters, test_hamlets_whole, test_biome_looks, test_roadside, test_region_pages, test_wide_journey, test_post_rail, test_wall_grain, test_db_mouths, test_we_water_unit, test_hamlet_book, tests/ui/test_place_signs.gd, test_we_settlement_sky.** What is not named here is free.

**In short, against 3d268baf:** cured by the game alone: we_settlement_sky; green with a mended test as well: hamlet_book, post_rail, we_water_unit (its plants bite again), db_mouths. Better: quarter_edge_places from 19 faults to 10 and its QP3 gone; hamlet pads from 12,694 cells off their height to 8 (but the row now looks at 24,694 cells, not at 236,732, so part of that is the measure); settlement_dress from 3 red rows to 1; quarters from 5 to 3. **Untouched:** hamlets_whole (a field 1.06 m off its land; pens with a trough for a middle), roadside (36 of 38 milestones), and in region_pages 19 wet cells over a dry neighbour, the rise at the bounds and the two highroads out. The shipped field cache and "the rise is a slope" in region_pages are red on 62c9a3d8 as well.
- test_place_signs is the one of game/tests/ui, as asked; this morning's (1230_015542) was the one of game/tests/wild.
- Newly faulty in test_quarters: seed 3 hamlet_5, its middle is a bench, not its market_cross (on 3d268baf the row there was "is one quarter"). Of the borders in test_biome_looks the narrowest are 13 and 15 m now (6, 10, 11 before).
- test_settlement_placement, the settlements with faults, uncut (they stand above an "ok" line and are not in the extract below):
```
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122)
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 595, "taken": 3247, "relief": 26, "outline": 151, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
```

**Then (3d268baf, 1230_150412) and now (93897a24), red rows:**

| suite | then | now | |
|---|---|---|---|
| test_every_script_loads | - | 0 | not run then |
| test_settlement_voice | - | 0 | not run then |
| test_settlement_placement | - | 2 | not run then |
| test_settlement_animals | - | 0 | not run then |
| test_settlement_services | - | 0 | not run then |
| test_settlement_looks | - | 0 | not run then |
| test_settlement_dress | 3 | 1 | 1 row(s) gone; others as they were or nearly |
| test_quarters | 5 | 3 | 1 row(s) gone; **1 new**; others as they were or nearly |
| test_biome_looks | 2 | 2 | others as they were or nearly |
| test_hamlets_whole | 1 | 1 | the same to the digit |
| test_quarter_edge_places | 2 | 1 | 1 row(s) gone; others as they were or nearly |
| test_roadside | 1 | 1 | the same to the digit |
| test_post_rail | 1 | 0 | **cured** |
| test_wall_grain | - | 0 | not run then |
| test_we_water_unit | 1 | 0 | **cured** |
| test_hamlet_book | 1 | 0 | **cured** |
| test_place_signs | - | 0 | not run then |
| test_we_settlement_sky | 2 | 0 | **cured** |
| test_region_pages | 6 | 6 | others as they were or nearly |
| test_db_mouths | 1 | 0 | **cured** |
| test_wide_journey | - | 0 | not run then |

**Every red row uncut, with the indented lines straight before it:**

test_settlement_placement
```
FAIL nothing loose, nothing askew: 4 faults { "hamlet_2": 1, "hamlet_1": 2, "hamlet_3": 1 }
FAIL a well in the middle of the way is caught
```

test_settlement_dress
```
settlement_hamlet_1  (trade, scatter): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 12 props, 13 trees, 15 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_2  (iron, street): 6 buildings, 3 homes, 2 ringed yards, 0 paddocks, 2 rings built, 15 props, 13 trees, 13 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_3  (grain, green): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 14 props, 22 trees, 17 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_4  (timber, green): 5 buildings, 3 homes, 0 ringed yards, 1 paddocks, 1 rings built, 10 props, 42 trees, 23 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_5  (grain, cross): 5 buildings, 2 homes, 0 ringed yards, 0 paddocks, 0 rings built, 10 props, 44 trees, 31 pads, rails 1, stalls 0, model repeats 0; rings {  }
     q0: open at (-500.7, 440.2)
     settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     q0: open at (-627.7, -766.7)
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
```

test_quarters
```
FAIL seed 1 hamlet_9: no fault ["hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
```

test_biome_looks
```
FAIL the map builds on workers in 34044 ms
FAIL every border changes colour over >= 20 m ([13, 13, 13, 15, 15, 21, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

test_hamlets_whole
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
```

test_quarter_edge_places
```
seed 2 q0: open at (-500.7, 440.2)
     seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     seed 2 q0: open at (-627.7, -766.7)
     seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1)
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
     seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6)
     seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3)
     seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
FAIL QP1 50 quarters, 33 with a line, 4868 m of it, 79 ways in, 25 open on a side; 10 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in; seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3); seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
```

test_roadside
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
```

test_region_pages
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_af763ab024d38e7446a9214e.bin and user:voxel_field_af763ab024d38e7446a9214e.bin)
FAIL hamlet pads are level (8 of 24694 cells off their pad's height)
FAIL water lies in its bed: 821953 wet cells, 0 with no ground under the water, 19 standing more than 0.5 m over a dry neighbour; along the river's middle the water is 0.55 m deep at least (0 of 4508 places dry or under 0.5 m)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [5.0, 12.3, 6.9, 11.1, 5.7, 4.7] m; shoulders that end sheer are found (20.2 m)
FAIL the bounds are closed by a rise: at 0 of 1726 places round them (134 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 31 m inside the bounds on average and up to 90 m; mean climb from the foot to the wall 73 m; steepest 2 m climbs 9.2 m at (-304.0, 3698.0) in laurel_forest (a slope, not a wall of blocks)
FAIL each of the 2 highroads that leave the valley runs up a pass: the bed climbs at least -0.1 m in its first 120 m past the bounds, never steeper than 8%
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 93897a24 | pass | 137 | 3.0 | 0 | 0 | 2 |
| test_settlement_voice | 93897a24 | pass | 128 | 3.2 | 0 | 0 | 2 |
| test_settlement_placement | 93897a24 | **FAIL** rc=1 | 250 | 3.2 | 0 | 0 | 2 |
| test_settlement_animals | 93897a24 | pass | 135 | 3.2 | 0 | 0 | 2 |
| test_settlement_services | 93897a24 | pass | 155 | 3.2 | 0 | 0 | 2 |
| test_settlement_looks | 93897a24 | pass | 232 | 3.2 | 0 | 0 | 2 |
| test_settlement_dress | 93897a24 | **FAIL** rc=1 | 297 | 3.2 | 0 | 0 | 2 |
| test_quarters | 93897a24 | **FAIL** rc=1 | 312 | 3.3 | 0 | 0 | 2 |
| test_biome_looks | 93897a24 | **FAIL** rc=1 | 242 | 3.2 | 0 | 0 | 2 |
| test_hamlets_whole | 93897a24 | **FAIL** rc=1 | 345 | 3.2 | 0 | 0 | 2 |
| test_quarter_edge_places | 93897a24 | **FAIL** rc=1 | 635 | 3.2 | 0 | 0 | 2 |
| test_roadside | 93897a24 | **FAIL** rc=1 | 208 | 3.9 | 0 | 0 | 2 |
| test_post_rail | 93897a24 | pass | 223 | 4.0 | 0 | 0 | 2 |
| test_wall_grain | 93897a24 | pass | 93 | 3.1 | 0 | 0 | 2 |
| test_we_water_unit | 93897a24 | pass | 140 | 3.9 | 0 | 0 | 2 |
| test_hamlet_book | 93897a24 | pass | 344 | 3.2 | 0 | 0 | 2 |
| test_place_signs | 93897a24 | pass | 47 | 3.0 | 0 | 0 | 2 |
| test_we_settlement_sky | 93897a24 | pass | 109 | 3.2 | 0 | 1 | 2 |
| test_region_pages | 93897a24 | **FAIL** rc=1 | 974 | 5.1 | 0 | 1 | 2 |
| test_db_mouths | 93897a24 | pass | 849 | 3.4 | 0 | 0 | 2 |
| test_wide_journey | 93897a24 | pass | 461 | 5.0 | 0 | 1 | 2 |
| test_biome_looks (again) | 93897a24 | **FAIL** rc=1 | 195 | 3.2 | 0 | 0 | 2 |

**test_settlement_placement** @ 93897a24 (rc=1, 250 s)
```
FAIL nothing loose, nothing askew: 4 faults { "hamlet_2": 1, "hamlet_1": 2, "hamlet_3": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
```

**test_settlement_dress** @ 93897a24 (rc=1, 297 s)
```
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
SETTLEMENT DRESS: 1 FAILED
```

**test_quarters** @ 93897a24 (rc=1, 312 s)
```
FAIL seed 1 hamlet_9: no fault ["hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
QUARTERS: 3 FAILED
```

**test_biome_looks** @ 93897a24 (rc=1, 242 s)
```
FAIL the map builds on workers in 34044 ms
FAIL every border changes colour over >= 20 m ([13, 13, 13, 15, 15, 21, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```

**test_hamlets_whole** @ 93897a24 (rc=1, 345 s)
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
SUMMARY 1 FAILED
```

**test_quarter_edge_places** @ 93897a24 (rc=1, 635 s)
```
FAIL QP1 50 quarters, 33 with a line, 4868 m of it, 79 ways in, 25 open on a side; 10 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in; seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3); seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
```

**test_roadside** @ 93897a24 (rc=1, 208 s)
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
ROADSIDE: 1 FAILED
```

**test_region_pages** @ 93897a24 (rc=1, 974 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (ce2afdbb763b4f6e; shipped -; read this run: on false, off false, user:voxel_field_af763ab024d38e7446a9214e.bin and user:voxel_field_af763ab024d38e7446a9214e.bin)
FAIL hamlet pads are level (8 of 24694 cells off their pad's height)
FAIL water lies in its bed: 821953 wet cells, 0 with no ground under the water, 19 standing more than 0.5 m over a dry neighbour; along the river's middle the water is 0.55 m deep at least (0 of 4508 places dry or under 0.5 m)
FAIL the rise is a slope in the countries of seeds 2, 4, 5, 6, 7 and 8 as well: steepest 2 m climb [5.0, 12.3, 6.9, 11.1, 5.7, 4.7] m; shoulders that end sheer are found (20.2 m)
FAIL the bounds are closed by a rise: at 0 of 1726 places round them (134 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 31 m inside the bounds on average and up to 90 m; mean climb from the foot to the wall 73 m; steepest 2 m climbs 9.2 m at (-304.0, 3698.0) in laurel_forest (a slope, not a wall of blocks)
FAIL each of the 2 highroads that leave the valley runs up a pass: the bed climbs at least -0.1 m in its first 120 m past the bounds, never steeper than 8%
REGION PAGES: 6 FAILED
```

**test_biome_looks (again)** @ 93897a24 (rc=1, 195 s)
```
FAIL the map builds on workers in 26394 ms
FAIL every border changes colour over >= 20 m ([13, 13, 13, 15, 15, 21, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```
