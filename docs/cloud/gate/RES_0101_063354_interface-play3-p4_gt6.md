# Result 0101_063354_interface-play3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-interface-p4 @ 3d537448; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 362; leak or orphan lines: 1

taken by GT6: suites test_sk_wits, test_w_ledger_law, test_w_one_ledger_journey, test_taken_by_the_watch, test_w_own_trade_live, 07:07 UTC. **What is not named here is free.**

What is not in the table: superseded by 0101_070938_interface-pa3-p4, where GT6 has the same.

**No verdict of the game on 3d537448: the journeys' new helper tests/life/stall_hand.gd does not compile** (lines 11 and 37, "Could not find type StallTrade": the class has no class_name and the file no preload), so everything that asks it fails ("Nonexistent function is_open"). The game itself loads. Mended in 65c32f75. The same suites run there in 0101_070938.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_wits | 3d537448 | **FAIL** rc=1 | 167 | 5.0 | 362 |

**test_sk_wits** @ 3d537448 (rc=1, 167 s)
```
SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
SCRIPT ERROR: Parse Error: Could not find type "StallTrade" in the current scope.
SCRIPT ERROR: Parse Error: Cannot infer the type of "shop" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "o" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'shut' in base 'GDScript'.
FAIL WITS2 (a) walking into unseen country clears the map and raises scouting; no perk: the map clears 36 m round  [cells 15->15 scouting xp 0.0->8.4 walk_m 36.0]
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
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'GDScript'.
```
