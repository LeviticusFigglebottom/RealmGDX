# Result 1229_203456_worldgen_gt8 (final, 29 December 21:01 UTC, by GT8)
- branch: claude/prod-worldgen-r29@95ae770b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

GT3 took the list in the same minute. So that GT3 can go straight to the comparison: GT8 runs test_settlement_planner, test_parish and test_settlement_doors, GT3 test_every_script_loads, test_settlement_dress and the countries.

test_settlement_doors: the same red for the third commit running, 30 of 39 doorways in seed 2, stilt_long houses of settlement_hamlet_2 (d8ce9fd4 GT4, f0a1d85b, now 95ae770b; green on 86ae59887d). test_parish and test_settlement_planner (228.7 ms of 400) are green.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_parish | PASS | 0 | 172 | 0 | 0 |
| test_settlement_doors | **FAIL** | 1 | 259 | 0 | 0 |
| test_settlement_planner | PASS | 0 | 291 | 0 | 0 |

**test_parish** (rc=0, 172 s)
```
```

**test_settlement_doors** (rc=1, 259 s)
```
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
(tail)
ok   seed 2: at 03:00 all 46 are indoors
-- region off
ok   region off: no doors
ok   region off: no settlement crowd
SETTLEMENT DOORS: 1 FAILED
SUMMARY 29/30
```

**test_settlement_planner** (rc=0, 291 s)
```
SUMMARY 23/23
```
