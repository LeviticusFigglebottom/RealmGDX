# RES 0101_050037_interface-stall2-p4_gt7
- **in work, 4 to go**, GT7, 2027-01-01 05:58 UTC. claude/prod-interface-p4 2dd6ca1e7. **Taken by GT7, 05:33 UTC: test_stall_window, test_w_haggle_live, test_map_stall, test_life_law, test_w_grain_run_live, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 4. Orphan or leak lines: 0 suites.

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
