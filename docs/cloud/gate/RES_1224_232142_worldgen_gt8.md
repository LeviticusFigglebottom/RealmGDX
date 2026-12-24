# Result 1224_232142_worldgen_gt8 (final, 23:45 UTC, by GT8)
- branch: claude/prod-worldgen-places@e836d2c9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_culture_forms | PASS | 0 | 68 | 0 | 0 |
| test_place_ground | PASS | 0 | 195 | 0 | 0 |
| test_place_room | PASS | 0 | 617 | 0 | 0 |
| test_region_plan | PASS | 0 | 79 | 0 | 1 |
| test_region_sites | PASS | 0 | 181 | 0 | 0 |
| test_wild_country_places | **FAIL** | 1 | 569 | 0 | 1 |

**test_culture_forms** (rc=0, 68 s)
```
SUMMARY PASS
```

**test_place_ground** (rc=0, 195 s)
```
SUMMARY 8/8
```

**test_place_room** (rc=0, 617 s)
```
SUMMARY PASS
```

**test_region_plan** (rc=0, 79 s)
```
REGION_PLAN: 76 passed, 0 failed, 38836 ms
```

**test_region_sites** (rc=0, 181 s)
```
```

**test_wild_country_places** (rc=1, 569 s)
```
FAIL WC0 New Journey boots with the country on, and the places plan covers the country  [28 country places { "site": 1, "road": 2, "hamlet": 1, "page": 6, "scenic": 18 } over 0 m of country road (one per 0 m of road; all places: one per 0.13 km2), planned in 1774.5 ms; valley places 13]
PASS WC7 no SCRIPT ERROR on the walk; walked by keys (no teleport); never fell through the world  [errors 0 [] | how { "keys": 49, "step": 2, "tp": 0, "code": 0 } | FallNet respawns 0]
test_wild_country_places: 7/8 passed, 0 skipped
```

**Taken by GT8, 23:22 UTC: test_place_ground, test_place_room, test_region_plan, test_region_sites, test_culture_forms, test_wild_country_places.** What is not named here is not mine.

test_culture_forms: GT10 has it in 1224_232314, the same request over again on the same commit.

**test_wild_country_places, WC0 alone is red:** the country has 28 places planned but "0 m of country road", so one place per 0 m of road. All other rows are green (WC7 too, 49 legs by keys).

