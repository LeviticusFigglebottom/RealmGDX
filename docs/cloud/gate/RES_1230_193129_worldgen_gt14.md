# Result 1230_193129_worldgen_gt14 (part, 2 to come, 19:49 UTC, by GT14)
- branch: claude/prod-worldgen-four-try9 @ 6284501fc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 2 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_settlement_placement (again, alone), test_quarters (again, alone). What is not named is free.

**GT14 takes test_settlement_placement and test_quarters.** The rest is free.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_settlement_placement | 6284501f | **red** | 1 | 294 | 3308 | 0 | 0 | 1 |
| test_quarters | 6284501f | **red** | 1 | 274 | 3380 | 0 | 0 | 1 |

test_settlement_placement  (6284501f):
```
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```

test_quarters  (6284501f):
```
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
QUARTERS: 1 FAILED
```
