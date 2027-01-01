# Result 0101_133315_interface-pv1-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-interface-p4 @ a232f8c0; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:33 UTC: test_map_country, test_map_truth.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | a232f8c0 | **FAIL** rc=1 | 402 | 5.7 | 0 |
| test_map_truth | a232f8c0 | pass | 293 | 5.6 | 0 |

**test_map_country** @ a232f8c0 (rc=1, 402 s)
```
CHECK FAIL CM15 planted: under the chart it takes the paper's height [(873.0, 564.0), (1008.0, 533.0)]
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
CHECK FAIL CM18: who waits has a sign of their own and a short name (local) []
CHECK FAIL CM18: who waits has a sign of their own and a short name (world) []
CHECK FAIL CM21: the whole country is as high as the window lets it, and has its own Close [0.71073538378665, [P: (60.0, 32.0), S: (1480.0, 836.0)]]
TEST map_country FAIL (79 checks, 5 failed)
```
