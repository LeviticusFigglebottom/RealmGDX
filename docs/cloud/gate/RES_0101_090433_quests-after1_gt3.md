# Result 0101_090433_quests-after1_gt3 (part, 1 to come, 09:31 UTC, by GT3)
- branch: claude/prod-quests-after @ bbfeca0cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_orientation_never_sticks.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_orientation_line does not load on 29e14d1d3b:** `Parse Error: There is already a variable named "began" declared in this scope`, res://quests/tests/test_orientation_line.gd:215. The lines are the same on bbfeca0cb4.

test_quests_integrated green on 29e14d1d3b, test_takeover_anyone green there. **The others play on bbfeca0cb4**, QUESTS' next commit (test_free_goal and test_lost_people green): test_free_goal, test_lost_people, test_your_place, test_orientation_never_sticks. test_compass_goal and test_one_truth: superseded by 0101_090918_quests-after2, other runners have them there.

5 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: test_free_goal

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_free_goal | PASS | 310 | 6.4 | 1 |
| test_lost_people | PASS | 40 | 3.5 | 1 |
| test_orientation_line | **red** | 2 | 0 | 2 |
| test_quests_integrated | PASS | 66 | 3.5 | 2 |
| test_takeover_anyone | PASS | 79 | 3.5 | 1 |
| test_your_place | PASS | 231 | 5.3 | 1 |

test_orientation_line:
```
SCRIPT ERROR: Parse Error: There is already a variable named "began" declared in this scope.
```
