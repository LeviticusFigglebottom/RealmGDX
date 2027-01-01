# Result 0101_132722_creatures-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-creatures-doors-p4 @ 762ec728; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:28 UTC: test_every_script_loads, test_foe_doors, test_foe_doors_life.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 762ec728 | pass | 150 | 3.7 | 0 |
| test_foe_doors [--fixed-fps 60] | 762ec728 | pass | 293 | 5.0 | 0 |
| test_foe_doors_life [--fixed-fps 60] | 762ec728 | **FAIL** rc=1 | 279 | 5.1 | 0 |

**test_foe_doors_life [--fixed-fps 60]** @ 762ec728 (rc=1, 279 s)
```
  [FAIL] FL4 planted (one had come in: true): 0 still inside, 0 steps through a wall
SUMMARY: 5/6 PASS, 1 FAIL
```
