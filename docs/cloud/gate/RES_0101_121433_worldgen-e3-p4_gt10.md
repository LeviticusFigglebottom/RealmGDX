# Result 0101_121433_worldgen-e3-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-worldgen-five @ 19b49d40; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 12:22 UTC: test_settlement_planner, test_settlement_tiers, test_quarters, test_region_places, test_wide_country, test_ui_review_kit, test_voice_names, test_valley_region_on.** What is not named here is free.
test_region_places P4 (the map page holds them to draw): red on the branch itself.
test_region_places P4 is red twice.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_settlement_planner | 19b49d40 | pass | 500 | 3.8 | 0 |
| test_settlement_tiers | 19b49d40 | pass | 413 | 3.9 | 0 |
| test_quarters | 19b49d40 | pass | 283 | 3.8 | 0 |
| test_region_places | 19b49d40 | **FAIL** rc=1 | 253 | 5.7 | 0 |
| test_wide_country | 19b49d40 | pass | 225 | 3.7 | 0 |
| test_ui_review_kit | 19b49d40 | pass | 103 | 3.7 | 0 |
| test_voice_names | 19b49d40 | pass | 132 | 5.1 | 0 |
| test_valley_region_on | 19b49d40 | pass | 46 | 3.8 | 0 |
| test_region_places (once more) | 19b49d40 | **FAIL** rc=1 | 249 | 5.7 | 0 |

**test_region_places** @ 19b49d40 (rc=1, 253 s)
```
FAIL P4 the map page holds them to draw
REGION PLACES: FAILED (30 passed, 1 failed)
```

**test_region_places (once more)** @ 19b49d40 (rc=1, 249 s)
```
FAIL P4 the map page holds them to draw
REGION PLACES: FAILED (30 passed, 1 failed)
```
