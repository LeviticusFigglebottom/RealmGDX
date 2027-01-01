# Result 0101_134817_interface-pz1-p4_gt9 (part, 2 to come, by GT9)
- branch: claude/prod-interface-p4 @ 5d29774c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 13:50 UTC: test_map_country, test_map_quarters, test_map_truth.** What is not named here is free.

**test_map_quarters is green** (it broke off on 2136619e). **test_map_truth: one row, MT9, by the clock:** the map page opens in 54 ms and the slowest of the others in 41. On a232f8c0 the map took 47 and the market 79, so it is mostly the others that were quicker this time; a library was being built beside it. The suite runs once more.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 5d29774c | **FAIL** rc=1 | 341 | 5.6 | 0 |
| test_map_quarters | 5d29774c | pass | 58 | 3.7 | 0 |
| test_map_truth | 5d29774c | **FAIL** rc=1 | 325 | 5.6 | 0 |

**test_map_country** @ 5d29774c (rc=1, 341 s)
```
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
CHECK FAIL CM13: the column stands at the beginning of the chosen place, at both text sizes and written anew [[false, 350], [true, 500], [true, 461], [true, 461]]
TEST map_country FAIL (79 checks, 2 failed)
```

**test_map_truth** @ 5d29774c (rc=1, 325 s)
```
CHECK FAIL MT9: the drawn page opens as quickly as the others: 54.4 ms { &"journal": 11.11, &"inventory": 26.222, &"market": 36.066, &"crafting": 40.878 }
TEST map_truth FAIL (43 checks, 1 failed)
```
