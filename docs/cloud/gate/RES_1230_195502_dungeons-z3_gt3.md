# Result 1230_195502_dungeons-z3_gt3 (final, 20:08 UTC, by GT3)
- branch: claude/prod-dungeons-r29-z @ 373f2e84e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_site_made does not load on 373f2e84e9: no row of it has run.**

```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
          at: GDScript::reload (res://world/dungeons/tests/test_site_made.gd:116)
```

Line 61 and line 116 both say `var bare :=` in one function. A copy of mine with the second one named otherwise runs next (row MENDED_COPY_of_test_site_made). Only the test is hurt, not the game.

**test_every_script_loads: red by that one test alone** (ES0, 3909 scripts); every script of the game loads.

**The mended copy of test_site_made: 8 of 8 green.** So what it asks holds; only the name on line 116 is wrong. test_site_composer: green.

**test_list_guard: green** (the Python tool in tools/ci: 1641 rows, 0 findings). **test_site_way_out and test_db_mouths: green.** All six of mine are done.

4 pass, 2 not; SCRIPT ERROR lines 2; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MENDED_COPY_of_test_site_made | PASS | 67 | 3.3 | 2 |
| test_db_mouths | PASS | 317 | 3.5 | 2 |
| test_every_script_loads | **red** | 152 | 3.3 | 2 |
| test_site_composer | PASS | 258 | 3.7 | 2 |
| test_site_made | **red** | 2 | 0 | 2 |
| test_site_way_out | PASS | 180 | 3.6 | 2 |

test_every_script_loads:
```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
FAIL ES0 3909 scripts load  [res://world/dungeons/tests/test_site_made.gd]
```

test_site_made:
```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
```
