# Result 1223_125532_worldgen (part, 8 to come, 13:00 UTC, by GT3)
- branch: claude/prod-worldgen-land @ 1f092a557; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**A thing beside the tests: 1f092a55 turns all 312 lines of `game/dialogue/dialogue_context.gd` into CRLF and changes no word in them.** Everybody else's edit of that file will conflict with it; better taken back before the merge.

1 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_land_of | PASS | 39 | 2.1 | 2 |
| test_land_of_plant_word | **red** | 40 | 2.1 | 3 |

test_land_of_plant_word:
```
FAIL frozen: every class of land is one that can lie there ["jungle lies 36 degrees off"]
SUMMARY 1 FAILED
```
