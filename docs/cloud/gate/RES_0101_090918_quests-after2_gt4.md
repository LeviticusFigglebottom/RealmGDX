# Result 0101_090918_quests-after2_gt4 (part, 09:30 UTC, 2 to come)
- branch: claude/prod-quests-after; run on bbfeca0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 2

taken by GT4 besides: test_room_upstairs, test_bed_at_the_bar. What is not named here is free.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | RED (exit 1) | 145 | 3.5 | 2 | - | bbfeca0c |

test_every_script_loads, the failing lines:
```
SCRIPT ERROR: Parse Error: There is already a variable named "at_once" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "began" declared in this scope.
FAIL ES0 4043 scripts load  [res://tests/prod_quest/test_one_truth.gd, res://quests/tests/test_orientation_line.gd]
```

To come: test_room_upstairs, test_bed_at_the_bar
