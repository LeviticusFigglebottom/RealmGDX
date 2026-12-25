# Result 1225_150706_weapons-quarteredge1_gt8 (part, 3 to come, 15:19 UTC, by GT8)
- branch: claude/prod-slopes-edges@da9ace18; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 105 | 0 | 0 |
| test_post_rail | PASS | 0 | 68 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 194 | 0 | 0 |

**test_every_script_loads** (rc=0, 105 s)
```
```

**test_post_rail** (rc=0, 68 s)
```
SUMMARY test_post_rail: 14 checks, 0 failed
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

**Taken by GT8, 15:10 UTC: test_every_script_loads, test_quarter_edge_places, test_quarter_edge, test_settlement_dress, test_post_rail, test_settlement_doors, test_square_ground.** What is not named here is not mine.

**test_square_ground does not exist on da9ace18 either.** SPRAY_REV is gone from the tree.

