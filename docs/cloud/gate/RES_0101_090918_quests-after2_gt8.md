# Result 0101_090918_quests-after2_gt8 (part, 8 to come, 09:13 UTC, by GT8)
- branch: claude/prod-quests-after@bbfeca0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | **FAIL** | 1 | 138 | 2 | 0 |

**test_every_script_loads** (rc=1, 138 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "at_once" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "began" declared in this scope.
FAIL ES0 4043 scripts load  [res://tests/prod_quest/test_one_truth.gd, res://quests/tests/test_orientation_line.gd]
```

**GT8 plays them in this order: every_script_loads, room_upstairs, one_truth, bed_at_the_bar, orientation_live, first_evening_hall, task_card_live, fix_companions, compass_goal.**

**The last three may be taken by whoever has room (09:10 UTC): test_compass_goal, test_fix_companions, test_task_card_live. Please name them in your page; GT8 looks before it begins one.**

