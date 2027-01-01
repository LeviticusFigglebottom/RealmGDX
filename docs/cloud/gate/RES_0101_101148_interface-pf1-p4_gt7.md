# RES 0101_101148_interface-pf1-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:47 UTC. claude/prod-interface-p4 1653ab898. **Taken by GT7, 10:14 UTC: test_every_script_loads, test_stall_window, test_trade_window, test_counter_deal, test_told_once, test_hud_layout, test_mouse_business.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 1653ab898 | pass | 125 | 3.6 | 0 |
| test_stall_window | 1653ab898 | pass | 117 | 4.9 | yes |
| test_trade_window | 1653ab898 | pass | 50 | 3.6 | 0 |
| test_counter_deal | 1653ab898 | pass | 48 | 3.5 | 0 |
| test_told_once | 1653ab898 | pass | 469 | 5.7 | yes |
| test_hud_layout | 1653ab898 | pass | 48 | 3.6 | 0 |
| test_mouse_business | 1653ab898 | pass | 134 | 4.9 | yes |
