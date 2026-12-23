# Result 1223_161210_look-map-c (final, 16:30 UTC, by GT8)
- branch: claude/prod-ui-compass-one@518b758f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_compass_goal | 0 | 85 | 0 | 1 |
| test_controls_remap_journey | 0 | 101 | 0 | 1 |
| test_l10n_string_table | 0 | 2 | 0 | 2 |
| test_living_valley_integrated | 0 | 273 | 0 | 1 |
| test_map_truth | 0 | 185 | 0 | 1 |
| test_mouse_capture_modals | 0 | 79 | 0 | 1 |
| test_overhaul_p1_ui_detox | 0 | 41 | 0 | 1 |
| test_pad_first_hour | 0 | 280 | 0 | 1 |
| test_playable_wave4_wiring | 0 | 106 | 0 | 4 |
| test_player_screens | 0 | 41 | 0 | 0 |
| test_region_places | 0 | 288 | 0 | 1 |
| test_ten_screens_host | 0 | 61 | 0 | 0 |
| test_ws7_economy | 0 | 122 | 0 | 2 |
| test_z_first_hour | 0 | 163 | 0 | 1 |
| test_z_one_on_the_way | 0 | 154 | 0 | 1 |

All 2 rows whole: `RES_1223_161210_look-map-c_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**test_compass_goal** (rc=0, 85 s)
```
```

**test_controls_remap_journey** (rc=0, 101 s)
```
CONTROLS_REMAP_JOURNEY_SUMMARY: passed=28 failed=0
```

**test_l10n_string_table** (rc=0, 2 s)
```
L10N_SUMMARY: passed=28 failed=0 keys=385
```

**test_living_valley_integrated** (rc=0, 273 s)
```
LIVING_VALLEY_INTEGRATED ALL_PASS passed=29 failed=0 total=29
```

**test_map_truth** (rc=0, 185 s)
```
```

**test_mouse_capture_modals** (rc=0, 79 s)
```
```

**test_overhaul_p1_ui_detox** (rc=0, 41 s)
```
```

**test_pad_first_hour** (rc=0, 280 s)
```
=== test_pad_first_hour: 48 passed, 0 failed ===
```

**test_playable_wave4_wiring** (rc=0, 106 s)
```
=== Wave 4 Summary: 29 passed, 0 failed (orphan_delta=0) ===
```

**test_player_screens** (rc=0, 41 s)
```
PLAYER SCREENS SUITE: PASS (34/34 passed, failed=0, 8412 ms)
1 rows
```

**test_region_places** (rc=0, 288 s)
```
REGION PLACES: PASS (31 passed, 0 failed)
```

**test_ten_screens_host** (rc=0, 61 s)
```
TEN SCREENS & HUD SUITE: PASS (20/20 passed, failed=0, 21868 ms)
1 rows
```

**test_ws7_economy** (rc=0, 122 s)
```
SUMMARY 57/57
```

**test_z_first_hour** (rc=0, 163 s)
```
FIRST HOUR: 5 passed, 0 failed
```

**test_z_one_on_the_way** (rc=0, 154 s)
```
ONE ON THE WAY: 6/6 passed
```

**15 of 15 green.** Among them what was red on 832dc3fa: the tab row (test_ten_screens_host), the vitals (test_overhaul_p1_ui_detox) and the string table.


