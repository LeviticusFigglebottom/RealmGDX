# RES 0101_050037_interface-stall2-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:22 UTC. claude/prod-interface-p4 2dd6ca1e7. **Taken by GT7, 05:33 UTC: test_stall_window, test_w_haggle_live, test_map_stall, test_life_law, test_w_grain_run_live, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 4. Orphan or leak lines: 1 suites.

**test_stall_window does not load on 2dd6ca1e7** (finish() wants an await, ScreenWords is not declared); mended by the lane in 3923dc4d5 (0101_055049_interface-stall3-p4), which GT7 runs.
test_every_script_loads was not begun: superseded by 0101_061601_interface-stall7-p4.

## Red
- `test_stall_window` rc 1, 2 s, 4 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Function "finish()" is a coroutine, so it must be called with "await".
    - SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
    - SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
    - SCRIPT ERROR: Parse Error: Function "finish()" is a coroutine, so it must be called with "await".

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_w_haggle_live | 2dd6ca1e7 | pass | 225 | 5.0 | 0 |
| test_map_stall | 2dd6ca1e7 | pass | 185 | 4.8 | 0 |
| test_life_law | 2dd6ca1e7 | pass | 444 | 5.0 | yes |
| test_w_grain_run_live | 2dd6ca1e7 | pass | 301 | 5.2 | 0 |
