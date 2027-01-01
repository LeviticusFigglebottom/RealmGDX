# Result 0101_063349_interface-play2-p4_gt5 (partial, 07:46 UTC, by GT5; 2 of 7)
- taken by GT5, 2027-01-01 07:01 UTC
- branch: claude/prod-interface-p4 @ 3d537448; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_w_fix_luxury_live | **red** (exit 1) | 866 | 4.9 | 283 | 0 |
| test_w_trade_felt | **red** (exit -15) | 88 | 3.7 | 7 | 0 |

Still to come: test_w_fix_trade_live, test_w_grain_run_live, test_life_law, test_fix_crime, test_chroniclers_play

### test_w_fix_luxury_live: failing lines
```
SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
  [FAIL] [L2] HERE: the waystone's 'here' is the stall's price now
  [FAIL] [L3] RISK: the pack's goods show on the trip's line and add to its road risk -- cargo 312 cp, +0.03 danger, 0.11 | 
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
```

### test_w_trade_felt: failing lines
```
SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```
