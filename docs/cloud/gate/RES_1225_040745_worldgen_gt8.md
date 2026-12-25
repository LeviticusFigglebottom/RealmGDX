# Result 1225_040745_worldgen_gt8 (final, 05:00 UTC, by GT8)
- branch: claude/prod-worldgen-country@8f9e60ba; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_owned_places | PASS | 0 | 349 | 0 | 1 |
| test_pages_after_load | PASS | 0 | 228 | 0 | 1 |
| test_region_switch | PASS | 0 | 232 | 0 | 1 |
| test_region_switch_released | PASS | 0 | 326 | 0 | 1 |
| test_save_released_formats | PASS | 0 | 66 | 0 | 0 |
| test_wild_country_places | **FAIL** | 1 | 1133 | 0 | 1 |

**test_owned_places** (rc=0, 349 s)
```
SUMMARY PASS
```

**test_pages_after_load** (rc=0, 228 s)
```
```

**test_region_switch** (rc=0, 232 s)
```
```

**test_region_switch_released** (rc=0, 326 s)
```
```

**test_save_released_formats** (rc=0, 66 s)
```
RELEASED_SAVE_FORMATS_SUMMARY: passed=50 failed=0
```

**test_wild_country_places** (rc=1, 1133 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [37 country places { "site": 1, "road": 2, "hamlet": 2, "page": 14, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.10 km2), planned in 1945.8 ms; valley places 13]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 56, "step": 2, "tp": 0, "code": 0 } | FallNet respawns 0]
test_wild_country_places: 7/8 passed, 0 skipped
```

**Taken by GT8, 04:09 UTC: test_region_switch, test_region_switch_released, test_save_released_formats, test_pages_after_load, test_owned_places, test_wild_country_places.** What is not named here is not mine.

**test_wild_country_places, WC0 alone, is the old one:** 2 places along the roads where 3 are wanted (37 places in all), red on the nature, bodies and places branches of 24 December too. WC1 to WC7 are green. Not run again: the plan is the same every time.

