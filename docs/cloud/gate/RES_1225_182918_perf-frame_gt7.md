# RES 1225_182918_perf-frame_gt7
- **in work, 5 to go**, GT7, 2026-12-25 18:49 UTC. claude/prod-perf-frame 671610d1d. **Taken by GT7, 18:32 UTC: test_every_script_loads, test_frame_asks, test_grounded_props, test_prop_collision, test_sk_finesse_keys, test_valley_saddle.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

## Red
- `test_frame_asks` rc 1, 2 s, 2 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Invalid cast. Cannot convert from "bool" to "Array[bool]".
    - SCRIPT ERROR: Parse Error: Invalid argument for "_check()" function: argument 1 should be "bool" but is "Array[bool]".

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
