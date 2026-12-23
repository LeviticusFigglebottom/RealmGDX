# Result 1223_045829_perf-prompt (partial, 05:45 UTC, by GT5; 12 of 15)
- branch: claude/prod-perf-prompt @ f721f6dd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hud_layout | PASS | 28 | 1.4 | 0 | 0 |
| test_overhaul_p1_ui_detox | PASS | 43 | 1.7 | 0 | 1 |
| test_key_as_told | PASS | 102 | 2.4 | 0 | 0 |
| test_valley_interact_pick | PASS | 94 | 2.4 | 0 | 1 |
| test_barrow_end | PASS | 144 | 2.7 | 0 | 0 |
| test_bout_and_guard | PASS | 160 | 2.4 | 0 | 0 |
| test_barrow_mouth | PASS | 279 | 2.7 | 0 | 0 |
| test_ws8b_valley_barrow | PASS | 206 | 2.7 | 0 | 1 |
| test_flagon_night_counts | PASS | 334 | 3.2 | 0 | 0 |
| test_orientation_live | PASS | 262 | 4.4 | 0 | 1 |
| test_flagon_door | PASS | 99 | 4.4 | 0 | 0 |
| test_throwing | PASS | 97 | 2.7 | 0 | 0 |

Still to come: test_live_play_fixes_a, test_m2_ux_and_knobs, test_items_valley_live
