# RES 1225_182918_perf-frame_gt7
- **FINAL**, GT7, 2026-12-25 19:38 UTC. claude/prod-perf-frame 671610d1d. **Taken by GT7, 18:32 UTC: test_every_script_loads, test_frame_asks, test_grounded_props, test_prop_collision, test_sk_finesse_keys, test_valley_saddle.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 3 red.** SCRIPT ERROR lines: 4. Orphan or leak lines: 3 suites.

- **`test_frame_asks` does not load, and with it `test_every_script_loads` is red (1 of 3,444):** line 59, `_check(said == [true, false, true, false] as Array[bool], ...)`: `as` binds more loosely than `==`, so the whole comparison is cast. Brackets round the list: `said == ([true, false, true, false] as Array[bool])`. The newer request 1225_190119_perf-frame2 may have it already.
- `test_prop_collision`: the four rows that are red on batch 9 and on the switch's trees too (hunters_trailhead, wildlife_tracking_blind; 18 props for 16): not this branch's.
- `test_grounded_props`, `test_sk_finesse_keys`, `test_valley_saddle` green.

## Red
- `test_frame_asks` rc 1, 2 s, 2 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Invalid cast. Cannot convert from "bool" to "Array[bool]".
    - SCRIPT ERROR: Parse Error: Invalid argument for "_check()" function: argument 1 should be "bool" but is "Array[bool]".
- `test_prop_collision` rc 4, 125 s, 0 SCRIPT ERROR, peak 4152 MB, 2 beside at start
    - [FAIL] SHAPE :: 16 grounded props to check (10 placed, the raided cart, 5 waystone stones) — found 18
    - [FAIL] REACH :: hunters_trailhead opens from 1.5 m beyond its use point, a spot 1.38 m clear of every prop box — open=false nearest=hunters_trailhead
    - [FAIL] REACH :: wildlife_tracking_blind opens from 1.5 m beyond its use point, a spot 1.25 m clear of every prop box — open=false nearest=wildlife_tracking_blind
    - [FAIL] REACH :: every mechanic on a grounded prop still opens (17 of them) — 15/17
- `test_every_script_loads` rc 1, 169 s, 2 SCRIPT ERROR, peak 3100 MB, 0 beside at start
    - SCRIPT ERROR: Parse Error: Invalid cast. Cannot convert from "bool" to "Array[bool]".
    - SCRIPT ERROR: Parse Error: Invalid argument for "_check()" function: argument 1 should be "bool" but is "Array[bool]".
    - FAIL ES0 3444 scripts load  [res://scenes/valley/tests/test_frame_asks.gd]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_grounded_props | 671610d1d | pass | 127 | 4.3 | yes |
| test_sk_finesse_keys | 671610d1d | pass | 46 | 3.1 | 0 |
| test_valley_saddle | 671610d1d | pass | 334 | 4.9 | yes |
