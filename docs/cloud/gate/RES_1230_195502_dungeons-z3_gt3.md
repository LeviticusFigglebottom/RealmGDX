# Result 1230_195502_dungeons-z3_gt3 (part, 5 to come, 19:58 UTC, by GT3)
- branch: claude/prod-dungeons-r29-z @ 373f2e84e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MENDED_COPY_of_test_site_made, test_db_mouths, test_every_script_loads, test_site_composer, test_site_way_out.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_site_made does not load on 373f2e84e9: no row of it has run.**

```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
          at: GDScript::reload (res://world/dungeons/tests/test_site_made.gd:116)
```

Line 61 and line 116 both say `var bare :=` in one function. A copy of mine with the second one named otherwise runs next (row MENDED_COPY_of_test_site_made). Only the test is hurt, not the game.

0 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_site_made | **red** | 2 | 0 | 2 |

test_site_made:
```
SCRIPT ERROR: Parse Error: There is already a variable named "bare" declared in this scope.
```
