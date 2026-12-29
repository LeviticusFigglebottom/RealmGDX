# Result 1229_224250_weapons-grace_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-weapons-grace-1229 @ 1ca5d13b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 1 to come**; SCRIPT ERROR lines: 7; leak or orphan lines: 0

**Taken by GT9, 23:39 UTC: test_defeat_frame, test_every_script_loads, test_fix_defeat.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 1ca5d13b | **FAIL** rc=1 | 209 | 3.2 | 5 |
| test_fix_defeat | 1ca5d13b | **FAIL** rc=1 | 2 | 0.0 | 2 |

**test_every_script_loads** @ 1ca5d13b (rc=1, 209 s)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
FAIL ES0 3667 scripts load  [res://tests/life/test_fix_defeat.gd, res://tests/life/test_life_captive.gd, res://tests/life/test_life_dungeon_defeat.gd, res://tests/life/test_life_permadeath.gd]
```

**test_fix_defeat** @ 1ca5d13b (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
```
