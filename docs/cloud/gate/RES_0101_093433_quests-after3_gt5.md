# Result 0101_093433_quests-after3_gt5 (FINAL, 09:57 UTC, by GT5; 9 of 5)
- taken by GT5, 2027-01-01 09:42 UTC
- branch: claude/prod-quests-after @ 9ce996d1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_orientation_line | **red** (exit 1) | 52 | 3.4 | 516 | 0 |
| test_kin_greets | **red** (exit 1) | 61 | 3.7 | 537 | 0 |
| test_fix_companions | **red** (exit 1) | 56 | 3.4 | 585 | 1 |
| test_every_script_loads | **red** (exit 1) | 175 | 3.5 | 787 | 0 |
| test_one_truth | **red** (exit -15) | 358 | 3.3 | 18917 | 0 |
| test_orientation_line_skill_tree_patched | **red** (exit -15) | 23 | 2.6 | 7 | 0 |
| test_every_script_loads_skill_tree_patched | **red** (exit -15) | 26 | 2.8 | 28 | 0 |
| test_every_script_loads_both_patched | PASS | 192 | 3.6 | 0 | 0 |
| test_orientation_line_both_patched | PASS | 69 | 3.7 | 0 | 0 |



### test_orientation_line: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "clear" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "owner" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "hs" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "d" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
```

### test_kin_greets: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "clear" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "owner" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "hs" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "d" variable because the value doesn't have a set type.
```

### test_fix_companions: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "clear" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "owner" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "hs" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "d" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "left" variable because the value doesn't have a set type.
```

### test_every_script_loads: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "clear" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "owner" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "step" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
```

### test_one_truth: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "clear" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "owner" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "hs" variable because the value doesn't have a set type.
```

### test_orientation_line_skill_tree_patched: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
```

### test_every_script_loads_skill_tree_patched: failing lines
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "row" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not parse global class "ValleyHomes" from "res://scenes/valley/valley_homes.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Cannot infer the type of "h" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "clear" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "owner" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
```

## Notes
- 9ce996d1 does not compile: every suite would be red for that alone
- **9ce996d1 does not compile, so every red here is that and nothing else.** Sure: game/ui/models/skill_tree_model.gd, `_perk_row(b, pid, open)` has three arguments since the join of cloud-sk-after 1ae5459f7c (cd2a7e3e30), and the calls on lines 186 and 211 still give two. 7b60a205ca, before that join, has the old two-argument form throughout. 1ae5459f7c by itself already has the fault, as has its parent b7c68ba714. Whether the many `ValleyHomes` errors (valley_homes.gd, valley_homes_life.gd) only follow from it, I am trying on a patched copy. What is asked anew on a mended sha is worth running; the rest of this request is not.
- **The second fault, apart from the first: game/scenes/valley/valley_homes.gd has two functions named `give(slot, bid)`,** line 577 (lane X: the house was his before the journey began; called by valley_own_life.gd:162) and line 843 (lane N: the house comes with an estate; called by valley_manor.gd:332). All `ValleyHomes` errors come from that. 1ae5459f7c has both already, f90bc48910 only X's. One of the two needs another name. I run the loads suite and orientation_line on a copy with both patched (give_with_estate; _perk_row with true at 186 and false at 211), to see whether anything else is broken.
- **Both faults are already mended on claude/cloud-sk-after 6417480562** (SK, independently: X's function is `hand_down` now, _perk_row has its third value): QUESTS only needs to join that.
- With both faults patched every script loads (test_every_script_loads green) and test_orientation_line is green: **there are no other faults of this kind in 9ce996d1.**
