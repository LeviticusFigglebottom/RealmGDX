# Result 0101_063349_interface-play2-p4_gt5 (FINAL, 07:47 UTC, by GT5; 3 of 7)
- taken by GT5, 2027-01-01 07:01 UTC
- branch: claude/prod-interface-p4 @ 3d537448; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_w_fix_luxury_live | **red** (exit 1) | 866 | 4.9 | 283 | 0 |
| test_w_trade_felt | **red** (exit -15) | 88 | 3.7 | 7 | 0 |
| test_w_fix_trade_live | **red** (exit -15) | 239 | 4.6 | 11 | 0 |

Nothing to come here.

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

### test_w_fix_trade_live: failing lines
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
```

## Notes
- **No verdict on 3d537448: its test helper game/tests/life/stall_hand.gd uses StallTrade and does not load it** ('Could not find type StallTrade', lines 11 and 37), so luxury_live's six reds are empty. Mended in 65c32f75. The list runs there (0101_070934_interface-pa2-p4, another runner's); the rest here was dropped, two runs ended by hand (exit -15).
