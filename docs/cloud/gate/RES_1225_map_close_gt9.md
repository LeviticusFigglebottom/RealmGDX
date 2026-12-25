# Result 1225_map_close_gt9 (part, 3 to come, by GT9)
- branch: claude/cloud-gt9-mapjoin @ 94cd7a95; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**ANSWER: being run (begun 20:42 UTC, GT9).** Join: 94cd7a958 = 267183680 + interface's map d4e02e4da, merged without a conflict (claude/cloud-gt9-mapjoin, WIP, only for this test). test_map_country three times and test_map_truth once on it, test_map_country twice on plain 267183680. A game that is still there long after its PASS line is a hang.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country (join1) | 94cd7a95 | pass | 333 | 4.9 | 0 |
| test_map_country (join2) | 94cd7a95 | pass | 327 | 5.1 | 0 |
| test_map_country (plain1) | 26718368 | pass | 335 | 5.1 | 0 |

