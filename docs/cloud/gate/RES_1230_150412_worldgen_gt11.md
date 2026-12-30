# Result 1230_150412_worldgen_gt11 (part, 11 to come, 15:42 UTC, by GT11)
- branch: claude/prod-worldgen-four-try1 @ 3d268baf; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 5 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 15:12 UTC: test_map_rim, test_wide_country, test_region_sites, test_roadside, test_quarter_edge_places, test_settlement_dress, test_hamlets_whole, test_hamlet_book, test_quarters, test_dress_countries, test_biome_looks, test_post_rail, test_we_settlement_sky, test_db_mouths, test_region_pages, test_we_water_unit, test_walk_smooth.** What is not named here is free.

Still to come: test_biome_looks, test_db_mouths, test_dress_countries, test_hamlet_book, test_post_rail, test_quarter_edge_places, test_quarters, test_region_pages, test_walk_smooth, test_we_settlement_sky, test_we_water_unit

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_map_rim | 3d268baf | **FAIL** rc=1 | 71 | 3.3 | 0 | 0 | 0 |
| test_wide_country | 3d268baf | pass | 182 | 3.1 | 0 | 0 | 1 |
| test_region_sites | 3d268baf | **FAIL** rc=1 | 258 | 4.1 | 0 | 0 | 2 |
| test_roadside | 3d268baf | **FAIL** rc=1 | 194 | 3.9 | 0 | 0 | 2 |
| test_settlement_dress | 3d268baf | **FAIL** rc=1 | 319 | 3.2 | 0 | 0 | 2 |
| test_hamlets_whole | 3d268baf | **FAIL** rc=1 | 418 | 3.2 | 0 | 0 | 2 |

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
