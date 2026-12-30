# Result 1230_022305_perf-clock_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-perf-r29c @ 7c2fe4a9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 05:34 UTC: test_we_sickness_journey, test_we_country_e2e, test_villains_journey, test_we_snow_seen, test_life_law_country.** What is not named here is free. **GT11b: these are from the END of your list of 05:20 UTC (you took it whole, ten had not begun). Please leave them out;** if one runs already, both rows count.
- test_we_country_e2e CW4, one row red: after F9 the weather is "rain" at once, while the turn to it (tick 2875420) is still to come. Green on 6cde8006 by GT3 (197 s). Once more here and on 6cde8006 in this box, next.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_we_sickness_journey | 7c2fe4a9 | pass | 381 | 4.8 | 0 |
| test_we_country_e2e | 7c2fe4a9 | **FAIL** rc=1 | 225 | 4.9 | 0 |
| test_villains_journey | 7c2fe4a9 | pass | 305 | 5.0 | 0 |
| test_we_country_e2e (again) | 7c2fe4a9 | **FAIL** rc=1 | 265 | 4.9 | 0 |

**test_we_country_e2e** @ 7c2fe4a9 (rc=1, 225 s)
```
FAIL CW4 F9 gives back the land, its ground and the turn to come  [["fen", "clear", 9555, 0, 749, 2875420] -> ["fen", "rain", 9555, 0, 749, 2875420]]
```

**test_we_country_e2e (again)** @ 7c2fe4a9 (rc=1, 265 s)
```
FAIL CW4 F9 gives back the land, its ground and the turn to come  [["fen", "clear", 9555, 0, 749, 2875420] -> ["fen", "rain", 9555, 0, 749, 2875420]]
```
