# Result 1223_194009_worldgen (part, 1 to come, 19:47 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 3229fadb9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

3229fadb is 200a955b and one viewing tool more; what is green on 200a955b (1223_181215, 1223_181347: home_land, z_belorgard_fit, kept_ground, every_script_loads, biome_looks, region_plan) holds for it.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_planner | **red** | 119 | 2.2 | 3 |

test_settlement_planner:
```
FAIL 24 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 1 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 4 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.3 m (default 36.3 m), mean nearest neighbour 23.0 m (default 16.2 m)
FAIL the planner costs 417.4 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 5 FAILED
```
