# Result 0101_090918_quests-after2_gt8 (FINAL, 09:33 UTC, by GT8)
- branch: claude/prod-quests-after@bbfeca0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_bed_at_the_bar | PASS | 0 | 125 | 0 | 0 |
| test_every_script_loads | **FAIL** | 1 | 138 | 2 | 0 |
| test_first_evening_hall | PASS | 0 | 374 | 0 | 1 |
| test_one_truth_mended | **FAIL** | 1 | 165 | 0 | 1 |
| test_orientation_line_mended | **FAIL** | 1 | 51 | 0 | 0 |
| test_orientation_live | PASS | 0 | 335 | 0 | 0 |
| test_room_upstairs | PASS | 0 | 149 | 0 | 0 |

**test_bed_at_the_bar** (rc=0, 125 s)
```
BED AT THE BAR: 5/5 passed
```

**test_every_script_loads** (rc=1, 138 s)
```
SCRIPT ERROR: Parse Error: There is already a variable named "at_once" declared in this scope.
SCRIPT ERROR: Parse Error: There is already a variable named "began" declared in this scope.
FAIL ES0 4043 scripts load  [res://tests/prod_quest/test_one_truth.gd, res://quests/tests/test_orientation_line.gd]
```

**test_first_evening_hall** (rc=0, 374 s)
```
EVENING IN THE HALL: 15/15 passed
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

**test_orientation_line_mended** (rc=1, 51 s)
```
CHECK FAIL WL11 untouched for a week it steps back; one word with Marta and it is there again [[false, true], true]
TEST orientation_line FAIL (23 checks, 1 failed)
(tail)
CHECK ok   WL06 no great line and no errand comes to him until this one is ended, refused or let go; planted, they all would [[true, true, true], [false, false]]
CHECK ok   WL07 the yard teaches each discipline its own, moves the line nowhere and gives its keepsake once [4, 4, 8]
CHECK ok   WL08 the same deeds give the same state { "03d532a85de321d6e1633b0ad3b00a5af7198d9dfa36606e60ebbb18780945dc": true }
CHECK ok   WL09 the open world asks nothing of him 
CHECK ok   WL09 and the wagon begins it all the same ["active", ["tally_first"]]
CHECK FAIL WL11 untouched for a week it steps back; one word with Marta and it is there again [[false, true], true]
CHECK ok   WL10 the evening he brought Wilkin home is his still, for three hours [[0, true], [179, true], [180, false]]
TEST orientation_line FAIL (23 checks, 1 failed)
```

**test_orientation_live** (rc=0, 335 s)
```
```

**test_room_upstairs** (rc=0, 149 s)
```
  [PASS] RU2 paid, the key is his, and no night has passed
```

**GT8 is through with bbfeca0c. Green: room_upstairs, bed_at_the_bar, orientation_live, first_evening_hall. Red: one_truth OT13 (its plant only), orientation_line WL11 (a rule to decide, two code lines named below), and every_script_loads by the two names declared twice. GT3 has compass_goal, fix_companions and task_card_live.**

**GT8 plays them in this order: every_script_loads, room_upstairs, one_truth, bed_at_the_bar, orientation_live, first_evening_hall, task_card_live, fix_companions, compass_goal.**

**The last three may be taken by whoever has room (09:10 UTC): test_compass_goal, test_fix_companions, test_task_card_live. Please name them in your page; GT8 looks before it begins one.**

**test_every_script_loads: two of 4043 do not load on bbfeca0c, a name declared twice in one function each:**
- tests/prod_quest/test_one_truth.gd:321 `var at_once` (first in line 139);
- quests/tests/test_orientation_line.gd:215 `var began` (first in line 147).
GT8 plays both as copies with the second name changed (`at_once_now`, `began_slot`) and nothing else: the rows `_mended`. It is the third time in a day that this stops a list: `godot --headless --path game --check-only --script res://<the test>` tells it in seconds before the push.

**test_room_upstairs: 15 of 15.** A man who slept upstairs wakes beside his bed on the boards at first light, in the new rooms and in the older ones; the room is sold once and has no price the second time.

**test_one_truth (the mended copy): 35 green, OT13 red by its plant alone.** What the game does is right in that row: step "home", below ground, the aim visible, "Go back to Marta at the Sunken Flagon." With `ValleyFirstHour.planted_no_way_home` set, a second later the aim still stands, and the row wants it gone. So the plant does not reach what shows the aim any more; "the aim follows his step at once" in this commit may set it on a second way past the planted one (read, not probed).

**test_orientation_line (the mended copy): 22 of 23, WL11 is red and it is the game's rule, not the renamed variable** (the loop above it measures right: [false, true]). "Untouched for a week it steps back; one word with Marta and it is there again": it steps back, and after `spoke` it stays back. The cause by reading: `OrientationLine.rests()` (orientation_line.gd:479) says in its comment "and never spoke to Marta" and asks `WilkinLine.begun()`, which looks at `heard`, `tally` and `met` only (wilkin_line.gd:70), never at `spoke`. So a man who let it lie for a week and then only greets her does not get the line back on screen and compass until he hears of the boy. If a greeting is meant to be enough, `rests()` wants `spoke` (or `taken_up`) in it; if not, the test and the comment want "heard". Yours to say.

test_bed_at_the_bar is green. GT3 has compass_goal (green), fix_companions and task_card_live.

