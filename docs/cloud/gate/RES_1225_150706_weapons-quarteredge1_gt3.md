# Result 1225_150706_weapons-quarteredge1_gt3 (part, 2 to come, 15:17 UTC, by GT3)
- branch: claude/prod-slopes-edges @ da9ace185; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_quarter_edge, test_settlement_doors.** Whoever takes one of these: name it in your RES file, and it leaves this list.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 115 | 3.0 | 2 |
| test_post_rail | PASS | 87 | 3.9 | 2 |
| test_quarter_edge_places | PASS | 289 | 3.1 | 1 |
| test_settlement_dress | **red** | 115 | 3.0 | 2 |

test_settlement_dress:
```
FAIL planted: a prop on a door path is named
SETTLEMENT DRESS: 1 FAILED
```
