# Result 1230_165518_worldgen_gt13 (part, 1 to come, 17:19 UTC, by GT13)
- branch: claude/prod-worldgen-four-try6 @ 2a0f84a22a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 16:58 UTC: test_quarters, test_settlement_placement, test_we_settlement_sky, test_settlement_services.** What is not named here is free.
- **0 pass, 3 not, 1 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_we_settlement_sky, SS1 and SS2 on seed 4: back again.** 3 of 12 people are out at 11:00 where more than 3 are asked for. GT11 had the very same rows with the same numbers on 580f8a80 (twice, green on its base) and called them cured on the commit of 1230_162503. So they came back with something after it; the newest is 2a0f84a22a, "New journeys get country number 4", and that would fit: 580f8a80 may have been the new layout too. All else is green, SS3, SS7 and SS11 among it, and the storm itself: 0 of the 3 are out at 12:59.
- **test_settlement_placement: 4 faults. Every indented line before the FAIL, whole:**
```
FAIL nothing loose, nothing askew: 4 faults { "hamlet_2": 1, "hamlet_1": 2, "hamlet_3": 1 }
```
- **test_quarters: one fault in all:** seed 3, hamlet_5, quarter q0 market_green: its middle is a bench and not its market_cross.

Still to come: test_settlement_services

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_we_settlement_sky | 2a0f84a22a | **red** | 138 | 3.2 | 2 | 0 |
| test_quarters | 2a0f84a22a | **red** | 296 | 3.3 | 1 | 0 |
| test_settlement_placement | 2a0f84a22a | **red** | 302 | 3.2 | 2 | 0 |

### test_we_settlement_sky
```
FAIL SS1 seed 4: fair: everybody by their own day  [12 people, 3 out at 11:00]
FAIL SS2 seed 4: a storm: they leave one by one, and within two hours all are under a roof  [3 out as it breaks, 0 at 12:59]
```

### test_quarters
```
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
QUARTERS: 1 FAILED
```

### test_settlement_placement
```
FAIL nothing loose, nothing askew: 4 faults { "hamlet_2": 1, "hamlet_1": 2, "hamlet_3": 1 }
SUMMARY 1 FAILED
```
