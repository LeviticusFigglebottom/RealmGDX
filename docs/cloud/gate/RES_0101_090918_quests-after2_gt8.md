# Result 0101_090918_quests-after2_gt8 (part, 7 to come, 09:18 UTC, by GT8)
- branch: claude/prod-quests-after@bbfeca0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | **FAIL** | 1 | 138 | 2 | 0 |
| test_one_truth_mended | **FAIL** | 1 | 165 | 0 | 1 |
| test_room_upstairs | PASS | 0 | 149 | 0 | 0 |

**test_every_script_loads** (rc=1, 138 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "at_once" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "began" declared in this scope.
FAIL ES0 4043 scripts load  [res://tests/prod_quest/test_one_truth.gd, res://quests/tests/test_orientation_line.gd]
```

**test_one_truth_mended** (rc=1, 165 s)
```
  [FAIL] OT13 the boy has run: the way home stands on his screen below ground too; planted, it is empty -- [["home", true, true, "Go back to Marta at the Sunken Flagon."], false]
TEST one_truth FAIL (1)
(tail)
  [PASS] OT10 the Howe's aim says which way, and the compass leads there
  [PASS] OT14 in the Flagon after her thanks: no aim, no caller, nobody's matter
  [PASS] OT14 out of the house there is something to do again, and still no caller
  [PASS] OT14 three hours on one asks for him: the aim names the same, and the town waits
  [PASS] OT14 the next day the town speaks as ever
TEST one_truth FAIL (1)
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_room_upstairs** (rc=0, 149 s)
```
  [PASS] RU2 paid, the key is his, and no night has passed
```

**GT8 plays them in this order: every_script_loads, room_upstairs, one_truth, bed_at_the_bar, orientation_live, first_evening_hall, task_card_live, fix_companions, compass_goal.**

**The last three may be taken by whoever has room (09:10 UTC): test_compass_goal, test_fix_companions, test_task_card_live. Please name them in your page; GT8 looks before it begins one.**

**test_every_script_loads: two of 4043 do not load on bbfeca0c, a name declared twice in one function each:**
- tests/prod_quest/test_one_truth.gd:321 `var at_once` (first in line 139);
- quests/tests/test_orientation_line.gd:215 `var began` (first in line 147).
GT8 plays both as copies with the second name changed (`at_once_now`, `began_slot`) and nothing else: the rows `_mended`. It is the third time in a day that this stops a list: `godot --headless --path game --check-only --script res://<the test>` tells it in seconds before the push.

