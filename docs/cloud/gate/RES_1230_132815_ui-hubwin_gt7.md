# RES 1230_132815_ui-hubwin_gt7
- **FINAL**, GT7, 2026-12-30 16:15 UTC. claude/prod-ui-signs 9dd98b1cd. **Taken by GT7, 13:29 UTC: test_every_script_loads, test_hub_window_rule, test_map_country, test_map_truth, test_pad_reach_all_screens, test_ten_screens_host.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 1 suites.

- `test_hub_window_rule`, `test_map_country`, `test_every_script_loads`: green. `test_pad_reach_all_screens`: all its rows pass; its one SCRIPT ERROR is the test's own (`_audit`, test_pad_reach_all_screens.gd:74, takes hold of a control already freed). GT9 had the same line on prod-perf-quality (RES_1230_094908), so it is not this branch's.

## Red
- `test_pad_reach_all_screens` rc 0, 109 s, 1 SCRIPT ERROR, peak 3343 MB, 1 beside at start
    - SCRIPT ERROR: Trying to assign invalid previously freed instance.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 9dd98b1cd | pass | 121 | 3.3 | 0 |
| test_hub_window_rule | 9dd98b1cd | pass | 40 | 3.3 | 0 |
| test_map_country | 9dd98b1cd | pass | 298 | 5.1 | 0 |
| test_map_truth | 9dd98b1cd | pass | 240 | 4.8 | 0 |
| test_ten_screens_host | 9dd98b1cd | pass | 58 | 3.3 | 0 |
