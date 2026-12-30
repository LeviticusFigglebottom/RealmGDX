# Result 1230_200445_worldgen_gt13 (part, 3 to come, 20:21 UTC, by GT13)
- branch: claude/prod-worldgen-four-try11 @ 582d4f1996; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 20:11 UTC: test_settlement_placement, test_quarters, test_hamlets_whole, test_town_inn_bed, test_every_script_loads.** What is not named here is free.
- **1 pass, 1 not, 3 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0

Still to come: test_quarters, test_hamlets_whole, test_town_inn_bed

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_every_script_loads | 582d4f1996 | PASS | 159 | 3.0 | 2 | 0 |
| test_settlement_placement | 582d4f1996 | **red** | 287 | 3.2 | 2 | 0 |

### test_settlement_placement
```
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```
