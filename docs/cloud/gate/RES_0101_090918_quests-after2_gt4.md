# Result 0101_090918_quests-after2_gt4 (FINAL)
- branch: claude/prod-quests-after; run on bbfeca0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 2

**test_every_script_loads is red on bbfeca0c: two test files do not parse, each has one name twice in one scope.** `at_once` in tests/prod_quest/test_one_truth.gd:321 and `began` in quests/tests/test_orientation_line.gd:215. The game's own scripts all load. GT8 has the same verdict, and green on test_room_upstairs and test_bed_at_the_bar; I do not run those two again.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | RED (exit 1) | 145 | 3.5 | 2 | - | bbfeca0c |
| test_room_upstairs | - | PASS | 176 | 4.9 | 0 | - | bbfeca0c |

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: There is already a variable named "at_once" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "began" declared in this scope.
FAIL ES0 4043 scripts load  [res://tests/prod_quest/test_one_truth.gd, res://quests/tests/test_orientation_line.gd]
```
