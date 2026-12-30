# Result 1230_165518_worldgen_gt13 (finished, 17:22 UTC, by GT13)
- branch: claude/prod-worldgen-four-try6 @ 2a0f84a22a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 16:58 UTC: test_quarters, test_settlement_placement, test_we_settlement_sky, test_settlement_services.** What is not named here is free.
- **1 pass, 3 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 1


- **test_we_settlement_sky, SS1 and SS2 on seed 4: back again.** 3 of 12 people are out at 11:00 where more than 3 are asked for. GT11 had the very same rows with the same numbers on 580f8a80 (twice, green on its base) and called them cured on the commit of 1230_162503. So they came back with something after it; the newest is 2a0f84a22a, "New journeys get country number 4", and that would fit: 580f8a80 may have been the new layout too. All else is green, SS3, SS7 and SS11 among it, and the storm itself: 0 of the 3 are out at 12:59.
- **test_settlement_placement: 4 faults.** They stand further up in the log, above an "ok" line. All 39 indented lines, whole, the faulty ones first by themselves:
```
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122)
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 595, "taken": 3247, "relief": 26, "outline": 151, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
```
and all of them:
```
       seed 1 hamlet_1 hearthfolk town: 95 buildings, misses { "taken": 2490, "street": 742, "outline": 211, "row": 9, "wet": 7, "relief": 42 }, 0 faults
       seed 1 hamlet_2 imperial city: 172 buildings, misses { "compound_castle": 1, "compound_palace_court": 1, "taken": 3923, "street": 907, "relief": 120, "outline": 308 }, 0 faults
       seed 1 hamlet_3 fjordfolk village: 23 buildings, misses { "street": 214, "taken": 9234, "wet": 15, "acre": 709 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 hearthfolk city: 144 buildings, misses { "taken": 3522, "street": 739, "outline": 165, "wet": 19, "row": 11, "relief": 23, "wall_wet": 3 }, 0 faults
       seed 1 hamlet_2 steppe_riders town: 86 buildings, misses { "compound_castle": 1, "street": 180, "taken": 2207, "relief": 39, "outline": 51 }, 0 faults
       seed 1 hamlet_3 hedgefolk village: 23 buildings, misses { "street": 273, "taken": 8935, "wet": 22, "acre": 669 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 fjordfolk town: 81 buildings, misses { "compound_castle": 1, "taken": 2951, "street": 241, "outline": 140, "wet": 15, "relief": 20 }, 0 faults
       seed 1 hamlet_2 hearthfolk capital: 265 buildings, misses { "compound_palace_court": 1, "street": 1728, "taken": 5065, "relief": 68, "outline": 36, "row": 26 }, 0 faults
       seed 1 hamlet_3 clanfolk village: 23 buildings, misses { "street": 159, "taken": 9905, "wet": 26, "acre": 654 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 1 hamlet_1 fenfolk city: 173 buildings, misses { "taken": 5200, "street": 738, "relief": 72, "outline": 222, "wet": 34, "row": 30, "wall_wet": 3 }, 0 faults
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122)
       seed 1 hamlet_3 hedgefolk town: 96 buildings, misses { "compound_castle": 1, "street": 443, "taken": 3316, "outline": 104, "wet": 1, "row": 1 }, 0 faults
       seed 1 hamlet_4 hedgefolk hamlet: 5 buildings, misses { "street": 60, "taken": 505 }, 0 faults
       seed 1 hamlet_5 hedgefolk hamlet: 5 buildings, misses { "taken": 303, "street": 1 }, 0 faults
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 fenfolk town: 98 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "taken": 2378, "street": 367, "outline": 46, "relief": 11, "row": 12, "wet": 5 }, 0 faults
       seed 2 hamlet_3 wellfolk town: 99 buildings, misses { "compound_castle": 1, "street": 423, "taken": 2486, "row": 4, "wall_road": 2 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_2 canopy_kin town: 87 buildings, misses { "compound_castle": 1, "compound_temple_close": 1, "street": 216, "taken": 2127, "relief": 3, "outline": 75, "wet": 6 }, 0 faults
       seed 2 hamlet_3 imperial village: 23 buildings, misses { "street": 773, "taken": 10099, "relief": 54, "acre": 248 }, 0 faults
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
       seed 2 hamlet_1 hearthfolk hamlet: 8 buildings, misses { "street": 34, "taken": 1033 }, 0 faults
       seed 2 hamlet_2 fenfolk hamlet: 8 buildings, misses { "street": 72, "taken": 1114, "relief": 4, "acre": 97 }, 0 faults
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 595, "taken": 3247, "relief": 26, "outline": 151, "wall_road": 2 }, 1 faults
         hamlet_3 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_4 clanfolk hamlet: 7 buildings, misses { "acre": 36, "street": 8, "taken": 994 }, 0 faults
       seed 2 hamlet_5 clanfolk hamlet: 6 buildings, misses { "street": 61, "taken": 760, "door": 7 }, 0 faults
```
- **test_quarters: one fault in all:** seed 3, hamlet_5, quarter q0 market_green: its middle is a bench and not its market_cross. The same one GT11 found new on 93897a24 (1230_162503).

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_we_settlement_sky | 2a0f84a22a | **red** | 138 | 3.2 | 2 | 0 |
| test_quarters | 2a0f84a22a | **red** | 296 | 3.3 | 1 | 0 |
| test_settlement_placement | 2a0f84a22a | **red** | 302 | 3.2 | 2 | 0 |
| test_settlement_services | 2a0f84a22a | PASS | 154 | 3.2 | 1 | 0 |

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
