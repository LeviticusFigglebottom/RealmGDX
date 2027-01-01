# RES 0101_061601_interface-stall7-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:38 UTC. claude/prod-interface-p4 b5a531f56. **Taken by GT7, 06:18 UTC: test_stall_window, test_trade_window, test_every_script_loads, test_mouse_business.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_mouse_business` rc 1, 115 s, 0 SCRIPT ERROR, peak 4694 MB, 1 beside at start
    - FAIL: MB5 the wheel brings the land nearer (309 m -> 264 m wide)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_stall_window | b5a531f56 | pass | 105 | 4.4 | 0 |
| test_trade_window | b5a531f56 | pass | 40 | 3.4 | 0 |
| test_every_script_loads | b5a531f56 | pass | 96 | 3.2 | 0 |
