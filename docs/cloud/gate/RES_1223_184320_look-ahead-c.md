# Result 1223_184320_look-ahead-c (final, 19:55 UTC, by GT5; 16 of 16)
- taken by GT5, 2026-12-23 18:46 UTC
- branch: claude/prod-ui-build-ahead @ 44153ba5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_pages_ahead | PASS | 75 | 3.0 | 0 | 1 |
| test_every_script_loads | PASS | 114 | 2.2 | 0 | 0 |
| test_map_old_save | PASS | 88 | 3.2 | 0 | 1 |
| test_ten_screens_host | PASS | 44 | 2.0 | 0 | 0 |
| test_player_screens | PASS | 35 | 2.0 | 0 | 0 |
| test_map_truth | PASS | 178 | 3.5 | 0 | 1 |
| test_atlas_sheet | PASS | 42 | 2.2 | 0 | 0 |
| test_overhaul_p1_ui_detox | PASS | 35 | 2.2 | 0 | 1 |
| test_compass_goal | PASS | 84 | 3.2 | 0 | 1 |
| test_z_first_hour | PASS | 171 | 3.0 | 0 | 1 |
| test_mouse_capture_modals | PASS | 79 | 3.0 | 0 | 1 |
| test_playable_wave4_wiring | PASS | 106 | 3.2 | 0 | 4 |
| test_playable_wave5_integrated | PASS | 196 | 4.0 | 0 | 4 |
| test_m_deeds_live | **red** (exit 1) | 87 | 3.1 | 0 | 2 |
| test_journey_card | PASS | 190 | 3.4 | 0 | 1 |
| test_continue_there | PASS | 196 | 3.5 | 0 | 1 |



### test_m_deeds_live: failing lines
```
CHECK FAIL WORLDLINE (F8): the arson with the price before, after and today Nothing you have done has reached beyond its moment yet. The valley's story is still its own.
CHECK FAIL WORLDLINE (F8): the arson links to the shortage and the map's badges 
TEST m_deeds_live FAIL (28 checks, 2 failed)
```

## Notes
- test_m_deeds_live: the two WORLDLINE rows are the trunk's (818bd4e4, RES_1223_155503_look-trunk-b), not this branch's. All else so far is green.
