# Result 1225_150706_weapons-quarteredge1_gt8 (final, 15:26 UTC, by GT8)
- branch: claude/prod-slopes-edges@da9ace18; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 105 | 0 | 0 |
| test_post_rail | PASS | 0 | 68 | 0 | 0 |
| test_quarter_edge | no verdict (killed) | 143 | 379 | 3 | 0 |
| test_quarter_edge_places | PASS | 0 | 279 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 194 | 0 | 0 |
| test_settlement_dress | **FAIL** | 1 | 128 | 0 | 0 |

**test_every_script_loads** (rc=0, 105 s)
```
```

**test_post_rail** (rc=0, 68 s)
```
SUMMARY test_post_rail: 14 checks, 0 failed
```

**test_quarter_edge** (rc=143, 379 s)
```
SCRIPT ERROR: Trying to assign an array of type "Array" to a variable of type "Array[int]".
SCRIPT ERROR: Invalid access to property or key 'along' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'open' on a base object of type 'Dictionary'.
```

**test_quarter_edge_places** (rc=0, 279 s)
```
SUMMARY test_quarter_edge_places: 0 failed
```

**test_settlement_doors** (rc=1, 194 s)
```
FAIL seed 1: 52 of 53 have a clear way at knee height from the step before the door to the street
SUMMARY 29/30
(tail)
ok   seed 2: 240 of 240 home and inn spots are the door's threshold (not the planner's door in the yard)
ok   seed 2: 128 of 128 walks home or to the inn pass the step before the door last
ok   seed 2: at 03:00 all 66 are indoors
-- region off
ok   region off: no doors
ok   region off: no settlement crowd
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
```

**test_settlement_dress** (rc=1, 128 s)
```
FAIL planted: a prop on a door path is named
(tail)
ok   planted: a board with another name is named
ok   the wattle hurdle stands 1.12 m, a rail fence post 1.12 m
ok   planted: a plot stripped of its dressing is named
ok   planted: a settlement without its name board is named
ok   planted: an inn without its rail is named
ok   the planner's streets and door paths keep their level and ground under the dressing (526 points, 0 changed)
     design setup with the dressing 3038 ms
SETTLEMENT DRESS: 1 FAILED
```

**Taken by GT8, 15:10 UTC: test_every_script_loads, test_quarter_edge_places, test_quarter_edge, test_settlement_dress, test_post_rail, test_settlement_doors, test_square_ground.** What is not named here is not mine.

**test_square_ground does not exist on da9ace18 either.** SPRAY_REV is gone from the tree.

**test_quarter_edge was stopped by me: d780be36 (1225_152208) replaces this commit** and GT8 runs it there. test_quarter_edge_places is green here. test_settlement_dress is red only at its own plant (a prop on a door path); 1040f7e6 means to mend it and does not (1225_151833, GT8).

