# Result 1224_015438_worldgen (part, 13 to come, 02:16 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 43c67ffa8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | PASS | 133 | 2.1 | 3 |
| test_settlement_actors | PASS | 122 | 2.1 | 3 |
| test_settlement_looks | PASS | 128 | 2.1 | 3 |
| test_settlement_people | PASS | 121 | 2.1 | 3 |
| test_settlement_placement | **red** | 205 | 2.2 | 3 |
| test_settlement_planner | PASS | 276 | 2.1 | 3 |
| test_settlement_services | PASS | 162 | 2.2 | 3 |
| test_settlement_tiers | PASS | 430 | 2.2 | 3 |

test_settlement_placement:
```
FAIL nothing loose, nothing askew: 6 faults { "gate": 2, "way": 3, "wall": 1 }
FAIL a road that meets a wall and no gate is caught
SUMMARY 2 FAILED
```
