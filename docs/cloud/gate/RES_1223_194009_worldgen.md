# Result 1223_194009_worldgen (part, 2 to come, 19:49 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 3229fadb9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_planner on 3229fadb: 15 of 20, four rows red by measure and one by time:**

- seed 5, settlement_hamlet_1 has only 3 buildings (1 fault in 24 settlements)
- no landmark: seed 5 settlement_hamlet_2, seed 7 settlement_hamlet_1
- 3 of 4 fisheries stand farther from the river than their settlement's centre (seed 1: 122 m against 107, seed 3: 230 against 224, seed 7: 113 against 98)
- rural_spread 2 moves the mean distance from the centre only from 36.3 to 37.3 m (the nearest neighbour does move, 16.2 to 23.0 m)
- 417.4 ms a settlement (gate 400), with three jobs beside it: a number, no verdict

The suite was green when it last stood in an answer, on older commits. To see where the rows came in it runs on cf221e33 (the lands before the slopes join), 48a763c1 (the trunk 5db69a54 with nature, without the lands) and 5ab9c11b (the playtest).

3229fadb is 200a955b and one viewing tool more; what is green on 200a955b (1223_181215, 1223_181347: home_land, z_belorgard_fit, kept_ground, every_script_loads, biome_looks, region_plan) holds for it. test_region_pages runs.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_planner | **red** | 119 | 2.2 | 3 |
| test_settlement_planner.on_48a763c1 | PASS | 79 | 2.1 | 3 |
| test_settlement_planner.on_5ab9c11b | PASS | 80 | 2.2 | 3 |

test_settlement_planner:
```
FAIL 24 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 1 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 4 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.3 m (default 36.3 m), mean nearest neighbour 23.0 m (default 16.2 m)
FAIL the planner costs 417.4 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 5 FAILED
```
