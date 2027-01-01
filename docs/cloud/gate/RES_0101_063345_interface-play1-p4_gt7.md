# RES 0101_063345_interface-play1-p4_gt7
- **in work, 3 to go**, GT7, 2027-01-01 07:50 UTC. claude/prod-interface-p4 3d5374487. **Taken by GT7, 06:40 UTC: test_stall_window, test_trade_window, test_map_stall, test_w_haggle_live, test_life_wanted, test_valley_matters, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 3 red.** SCRIPT ERROR lines: 2805. Orphan or leak lines: 0 suites.

**test_stall_window on 3d5374487: SW11 red,** the last line of the list, framed, reaches below it (277 + 82 over 146 + 209); then a SCRIPT ERROR, `_their_rows` asked of a freed window, and the test stood still; I ended it. On b5a531f56 (stall7) it was green whole.
**test_map_stall, test_w_haggle_live (3d5374487): a test helper's fault, not the game's:** tests/life/stall_hand.gd:11 names the type `StallTrade`, which no file declares (items/stall_trade.gd has no class_name); it wants `const StallTrade := preload("res://items/stall_trade.gd")`; everything that depends on them fails to compile (2753 and 51 SCRIPT ERRORs).

## Red
- `test_stall_window` rc -15, 517 s, 1 SCRIPT ERROR, peak 4792 MB, 0 beside at start
    - FAIL: SW11 the last line, framed, stands whole in the list: [P: (82.0, 277.0), S: (362.0, 82.0)] in [P: (82.0, 146.0), S: (372.0, 209.0)]
    - SCRIPT ERROR: Invalid access to property or key '_their_rows' on a base object of type 'previously freed'.
- `test_map_stall` rc 1, 279 s, 2753 SCRIPT ERROR, peak 4783 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
- `test_w_haggle_live` rc 1, 213 s, 51 SCRIPT ERROR, peak 4962 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
    - SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_trade_window | 3d5374487 | pass | 40 | 3.4 | 0 |
