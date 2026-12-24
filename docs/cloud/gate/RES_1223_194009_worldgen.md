# Result 1223_194009_worldgen (final, 00:41 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 3229fadb9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The last open row is answered: test_region_pages is green on the trunk 5db69a54**, with the steepest 2 m step at 5.8 m (under 6) and Belorgard's shipped cache fresh (7595c7bc274d6567). The trunk has the natural slopes already, so **the step of 7.4 m on 3229fadb comes with the lands' branch, not with the slopes**. On the lands the foot of the rise also lies further in (172 m on average against 145) and the mean climb is higher (110 m against 106). The stale shipped cache there only wants the lead's bake at the join.

Both suites of this request are through; the planner's four red rows are placed in the table further down.

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_pages.on_trunk_5db69a54 | PASS | 388 | 3.5 | 1 |


## The rows of the session before (23 December)

_As the session before left it: part, 1 to come, 19:56 UTC, by GT3_
- branch: claude/prod-worldgen-home @ 3229fadb9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_settlement_planner on 3229fadb: 15 of 20, four rows red by measure and one by time:**

- seed 5, settlement_hamlet_1 has only 3 buildings (1 fault in 24 settlements)
- no landmark: seed 5 settlement_hamlet_2, seed 7 settlement_hamlet_1
- 3 of 4 fisheries stand farther from the river than their settlement's centre (seed 1: 122 m against 107, seed 3: 230 against 224, seed 7: 113 against 98)
- rural_spread 2 moves the mean distance from the centre only from 36.3 to 37.3 m (the nearest neighbour does move, 16.2 to 23.0 m)
- 417.4 ms a settlement (gate 400), with three jobs beside it: a number, no verdict

**They come with the lands' branch, not with the slopes:** 48a763c1 (trunk 5db69a54 with nature) and 5ab9c11b (playtest) are green, 20 of 20; cf221e33 (the lands before the slopes join) has the first three rows to the metre. Narrowed down:

| commit | rows red (without the time) |
|---|---|
| 48a763c1, 5ab9c11b (without the lands) | none, 20 of 20 |
| cc6e5360 (this morning's first of the climate lands), ecc5410d, 6c4a625e | landmark, fishery (3 of 3), rural_spread (32.5 to 37.7 m) |
| **e40c79f5** "Hamlets: a place's trade always has its workplace" | those three, and **the hamlet of 3 buildings is new**; the default mean distance rises from 32.5 to 36.3 m, so rural_spread shows less; a fourth fishery |
| cf221e33, 3229fadb | as e40c79f5 |

So the landmark, the fisheries and rural_spread have been red since the lands go by climate (cc6e5360 or the merge before it, 835f60e6), with the same places named each time; the hamlet of 3 buildings is e40c79f5's, a change in settlement_city.gd of 15 lines.

3229fadb is 200a955b and one viewing tool more; what is green on 200a955b (1223_181215, 1223_181347: home_land, z_belorgard_fit, kept_ground, every_script_loads, biome_looks, region_plan) holds for it.

**test_region_pages, two red rows:**

- **Belorgard's shipped field cache is not this ground's** ("shipped -"): the ground has moved with the lands' home, so the field is made anew at a first start; its cells are right (30121b6d81451869). It wants the lead's bake at the join, nothing from you.
- **"the bounds are closed by a rise": the steepest 2 m step is 7.4 m, under 6 is allowed** (5.8 on prod-worldgen-forms f3d5b9bd this morning, RES_1223_100944). The rest of that row is good: 0 of 352 places stay open. One run on the trunk 5db69a54 follows, to see whether the slopes or the lands bring it.

2 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_pages | **red** | 480 | 3.4 | 3 |
| test_settlement_planner | **red** | 119 | 2.2 | 3 |
| test_settlement_planner.on_48a763c1 | PASS | 79 | 2.1 | 3 |
| test_settlement_planner.on_5ab9c11b | PASS | 80 | 2.2 | 3 |
| test_settlement_planner.on_6c4a625e | **red** | 148 | 1.9 | 3 |
| test_settlement_planner.on_cc6e5360 | **red** | 120 | 1.9 | 3 |
| test_settlement_planner.on_cf221e33 | **red** | 136 | 1.9 | 3 |
| test_settlement_planner.on_e40c79f5 | **red** | 147 | 1.9 | 2 |
| test_settlement_planner.on_ecc5410d | **red** | 129 | 2.0 | 2 |

test_region_pages:
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (30121b6d81451869; shipped -; read this run: on false, off false, user:voxel_field_81b268aaae2051acd60cf524.bin and user:voxel_field_81b268aaae2051acd60cf524.bin)
FAIL the bounds are closed by a rise: at 0 of 352 places round them (148 more lie in a pass, gorge or side valley) the ground never gets too steep to walk between the mountains' foot and the unseen wall; away from the corners the foot stands 172 m inside the bounds on average and up to 366 m; mean climb from the foot to the wall 110 m; steepest 2 m climbs 7.4 m (a slope, not a wall of blocks)
REGION PAGES: 2 FAILED
```

test_settlement_planner:
```
FAIL 24 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 1 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 4 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.3 m (default 36.3 m), mean nearest neighbour 23.0 m (default 16.2 m)
FAIL the planner costs 417.4 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 5 FAILED
```

test_settlement_planner.on_6c4a625e:
```
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 3 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.7 m (default 32.5 m), mean nearest neighbour 23.8 m (default 16.3 m)
SETTLEMENT PLANNER: 3 FAILED
```

test_settlement_planner.on_cc6e5360:
```
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 3 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.7 m (default 32.5 m), mean nearest neighbour 23.8 m (default 16.3 m)
SETTLEMENT PLANNER: 3 FAILED
```

test_settlement_planner.on_cf221e33:
```
FAIL 24 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 1 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 4 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.3 m (default 36.3 m), mean nearest neighbour 23.0 m (default 16.2 m)
SETTLEMENT PLANNER: 4 FAILED
```

test_settlement_planner.on_e40c79f5:
```
FAIL 24 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 1 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 4 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.3 m (default 36.3 m), mean nearest neighbour 23.0 m (default 16.2 m)
SETTLEMENT PLANNER: 4 FAILED
```

test_settlement_planner.on_ecc5410d:
```
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 5 settlement_hamlet_2", "seed 7 settlement_hamlet_1"])
FAIL 3 water works (fishery): 3 stand farther from the river than their settlement's centre; worst 230 m
FAIL rural_spread 2 spreads the plots over 12 settlements of seeds 1 to 4: mean distance from the centre 37.7 m (default 32.5 m), mean nearest neighbour 23.8 m (default 16.3 m)
SETTLEMENT PLANNER: 3 FAILED
```
