# Result 1230_150412_worldgen_gt11 (part, 8 to come, 15:50 UTC, by GT11)
- branch: claude/prod-worldgen-four-try1 @ 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 9 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 15:12 UTC: test_map_rim, test_wide_country, test_region_sites, test_roadside, test_quarter_edge_places, test_settlement_dress, test_hamlets_whole, test_hamlet_book, test_quarters, test_dress_countries, test_biome_looks, test_post_rail, test_we_settlement_sky, test_db_mouths, test_region_pages, test_we_water_unit, test_walk_smooth.** What is not named here is free.

Still to come: test_biome_looks, test_db_mouths, test_dress_countries, test_quarters (again), test_region_pages, test_walk_smooth, test_we_settlement_sky, test_we_water_unit

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_map_rim | 3d268baf | **FAIL** rc=1 | 71 | 3.3 | 0 | 0 | 0 |
| test_wide_country | 3d268baf | pass | 182 | 3.1 | 0 | 0 | 1 |
| test_region_sites | 3d268baf | **FAIL** rc=1 | 258 | 4.1 | 0 | 0 | 2 |
| test_roadside | 3d268baf | **FAIL** rc=1 | 194 | 3.9 | 0 | 0 | 2 |
| test_settlement_dress | 3d268baf | **FAIL** rc=1 | 319 | 3.2 | 0 | 0 | 2 |
| test_hamlets_whole | 3d268baf | **FAIL** rc=1 | 418 | 3.2 | 0 | 0 | 2 |
| test_quarter_edge_places | 3d268baf | **FAIL** rc=1 | 678 | 3.2 | 0 | 0 | 2 |
| test_hamlet_book | 3d268baf | **FAIL** rc=1 | 401 | 3.2 | 0 | 0 | 2 |
| test_quarters | 3d268baf | **FAIL** rc=1 | 323 | 3.3 | 0 | 0 | 2 |
| test_post_rail | 3d268baf | **FAIL** rc=1 | 113 | 3.8 | 0 | 0 | 2 |

**test_map_rim** @ 3d268baf (rc=1, 71 s)
```
CHECK FAIL RI5: batch 9's rim is laid into the one grid [{ "ok": true, "error": "" }, 21, 17]
TEST map_rim FAIL (11 checks, 1 failed)
```

**test_region_sites** @ 3d268baf (rc=1, 258 s)
```
FAIL the same seed and plan give the same sites (digest 200f5557bcba0a7b; a second design 15104 ms, its site plan 10559.0 ms)
REGION SITES: 1 FAILED
```

**test_roadside** @ 3d268baf (rc=1, 194 s)
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
ROADSIDE: 1 FAILED
```

**test_settlement_dress** @ 3d268baf (rc=1, 319 s)
```
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
FAIL seed 3: the rule holds on 5 settlements (5 breaches)
FAIL the planner's streets and door paths keep their level and ground under the dressing (985 points, 17 changed)
SETTLEMENT DRESS: 3 FAILED
```

**test_hamlets_whole** @ 3d268baf (rc=1, 418 s)
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359)", "4 hot hamlet_4: hamlet_4 quarter q0 pens: its middle is a water_trough, not its great_pens"]
SUMMARY 1 FAILED
```

**test_quarter_edge_places** @ 3d268baf (rc=1, 678 s)
```
FAIL QP1 50 quarters, 33 with a line, 4788 m of it, 76 ways in, 27 open on a side; 19 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-39.4, 602.3) and is no way in; seed 3 settlement_hamlet_1: q0: street 0 crosses its edge at (-41.8, 601.5) and is no way in; seed 3 q0: open at (-41.7, 603.6); seed 3 settlement_hamlet_4: q0: street 0 crosses its edge at (325.5, 1678.2) and is no way in; seed 3 q0: open at (326.2, 1671.1); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 598.0) and is no way in; seed 6 settlement_hamlet_2: q0: street 0 crosses its edge at (-58.8, 602.1) and is no way in; seed 7 settlement_hamle
FAIL QP3 1 breaches of the dressing's rule: seed 5 settlement_hamlet_5: wall cell at (3225.25, -384.25) stands on the door path of settlement_hamlet_5_b5
```

**test_hamlet_book** @ 3d268baf (rc=1, 401 s)
```
FAIL HB3 54 hamlets of 5 seeds have their matter, each its own; every end by word is reached, every step has a goal  [["seed 2: black_rye twice", "seed 2: hung_saw twice", "seed 2: night_hammer twice", "seed 2: eleven_sheep twice", "seed 2: night_hammer twice", "seed 3: no_driver twice", "seed 3: night_hammer twice", "seed 3: black_rye twice", "seed 3: black_rye twice", "seed 3: eleven_sheep twice", "seed 5: eleven_sheep twice", "seed 5: no_driver twice", "seed 5: black_rye twice", "seed 7: no_driver twice", "seed 7: no_driver twice", "seed 7: eleven_sheep twice", "seed 7: night_hammer twice", "seed 11: no_driver twice", "seed 11: night_hammer twice", "seed 11: eleven_sheep twice"]]
HAMLET BOOK: 1 FAILED
```

**test_quarters** @ 3d268baf (rc=1, 323 s)
```
FAIL seed 1 hamlet_5 is one quarter: []
FAIL seed 1 hamlet_9: no fault ["hamlet_9 quarter q0 forge_yard: its middle is a smith_stock, not its forge_yard"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5 is one quarter: []
FAIL seed 4 hamlet_5 is one quarter: []
QUARTERS: 5 FAILED
```

**test_post_rail** @ 3d268baf (rc=1, 113 s)
```
FAIL Y 2 yards and paddocks: 29 posts, 27 bays, 47 m: 0 rails without two posts, 0 pairs of posts nearer than half a bay, 0 bays too long, 0 left out on a steep step, 0 posts alone, 0 places buried, 0 hanging high; 0 of them begin or end elsewhere than their cells
```
