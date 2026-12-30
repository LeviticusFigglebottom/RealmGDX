# Result 1230_175815_worldgen_gt13 (part, 4 to come, 18:16 UTC, by GT13)
- branch: claude/prod-worldgen-four-try7 @ 4ea6b4d342; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 18:08 UTC: test_quarters, test_settlement_placement, test_quarter_edge_places, test_settlement_dress, test_hamlets_whole.** What is not named here is free.
- **0 pass, 1 not, 4 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0

Still to come: test_quarters, test_quarter_edge_places, test_settlement_dress, test_hamlets_whole

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_settlement_placement | 4ea6b4d342 | **red** | 346 | 3.2 | 2 | 0 |

### test_settlement_placement
```
FAIL nothing loose, nothing askew: 4 faults { "hamlet_2": 1, "hamlet_1": 2, "hamlet_3": 1 }
SUMMARY 1 FAILED
```
