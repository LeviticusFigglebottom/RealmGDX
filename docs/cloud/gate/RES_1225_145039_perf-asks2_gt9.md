# Result 1225_145039_perf-asks2_gt9 (complete, by GT9)
- branch: claude/prod-perf-asks @ 51728cf7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

1 name(s) not on the branch, not run.

**Taken by GT9, 14:59 UTC: test_carters, test_key_as_told_country, test_wayside, test_wild_places_journey, test_ws7_economy.** What is not named here is free.

test_wayside is no name of this tree; test_wayside_model and test_wayside_journey are asked for in 1225_145439_perf-asks4.

**test_key_as_told_country, 5 of 6, KC2, a count and no fault:** no spot is bad (0), but the row wants more than 60 spots where the HUD is empty and there are 35 (50 on batch 9, GT4, red as well). The country has more to say at every step now; ask for fewer spots or look at more places. The other suites are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_carters | 51728cf7 | pass | 106 | 4.4 | 0 |
| test_key_as_told_country | 51728cf7 | **FAIL** rc=1 | 227 | 5.3 | 0 |
| test_wayside | 51728cf7 | **NOT RUN** | 0 |  | 0 |
| test_wild_places_journey | 51728cf7 | pass | 317 | 4.8 | 0 |
| test_ws7_economy | 51728cf7 | pass | 147 | 4.5 | 0 |

**test_key_as_told_country** @ 51728cf7 (rc=1, 227 s)
```
  [FAIL] [KC2] where the HUD is empty E changes nothing (35 such spots)  [0 bad: ]
```

**test_wayside** @ 51728cf7 (rc=-2, 0 s)
```
no such suite on this commit
```
