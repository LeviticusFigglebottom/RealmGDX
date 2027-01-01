# Result 0101_093433_quests-after3_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-quests-after @ 9ce996d1; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 4 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1630; leak or orphan lines: 0

**Taken by GT10, 09:39 UTC: test_first_evening_hall, test_orientation_never_sticks, test_your_place, test_hamlet_board, test_own_life, test_kin_greets_refused, test_kin_greets_servant.** What is not named here is free.
**The commit does not compile, and no suite on it says anything else. Two faults of the join, both in the game's code:**
1. game/scenes/valley/valley_homes.gd:843: the function `give` stands twice in the file. With it ValleyHomes does not load, nor anything that uses it.
2. game/ui/models/skill_tree_model.gd:186 and :211: `_perk_row()` is called with two arguments and wants three.
GT5 mended only the second in a copy and it was still red; both have to go. The rest of my seven are stopped and not run.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_hall | 9ce996d1 | **FAIL** rc=1 | 44 | 3.9 | 536 |
| test_own_life | 9ce996d1 | **FAIL** rc=1 | 2 | 0.0 | 3 |
| test_kin_greets_refused | 9ce996d1 | **FAIL** rc=99 | 38 | 3.8 | 543 |
| test_kin_greets_servant | 9ce996d1 | **FAIL** rc=1 | 42 | 3.8 | 548 |

**test_first_evening_hall** @ 9ce996d1 (rc=1, 44 s)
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

**test_own_life** @ 9ce996d1 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "ValleyHomes", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "homes" variable because the value doesn't have a set type.
```

**test_kin_greets_refused** @ 9ce996d1 (rc=99, 38 s)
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

**test_kin_greets_servant** @ 9ce996d1 (rc=1, 42 s)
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
