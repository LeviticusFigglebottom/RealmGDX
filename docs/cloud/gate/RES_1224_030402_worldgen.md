# Result 1224_030402_worldgen (part, 13 to come, 17:37 UTC, by GT3)
- branch: claude/prod-worldgen-shapes @ 9715e9a1b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_looks | PASS | 110 | 2.1 | 1 |
| test_settlement_placement | **red** | 219 | 2.1 | 3 |
| test_settlement_planner | PASS | 260 | 2.1 | 0 |
| test_settlement_tiers | PASS | 354 | 2.2 | 2 |

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 1, "way": 3, "wall": 2 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```
