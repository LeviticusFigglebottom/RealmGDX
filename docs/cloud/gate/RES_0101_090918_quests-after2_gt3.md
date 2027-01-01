# Result 0101_090918_quests-after2_gt3 (part, 1 to come, 09:20 UTC, by GT3)
- branch: claude/prod-quests-after @ bbfeca0cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_task_card_live.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has the three GT8 left open: test_task_card_live, test_compass_goal, test_fix_companions, on bbfeca0cb4.**

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_fix_companions

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_compass_goal | PASS | 145 | 4.7 | 1 |
| test_fix_companions | **red** | 244 | 5.0 | 1 |

test_fix_companions:
```
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
```
