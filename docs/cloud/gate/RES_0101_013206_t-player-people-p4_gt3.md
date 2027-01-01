# Result 0101_013206_t-player-people-p4_gt3 (part, 8 to come, 02:04 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 3260f0880; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_fix_companions, test_life_bond, test_life_companions, test_life_lines, test_magic_on_the_fallen, test_struck_people.before, test_taken_by_the_watch, test_town_dead.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**All nine of this part are GT3's.** Every red suite is played again with REALM_TEST_AS_BEFORE=1; both verdicts and every failing line stand below.

**test_struck_people: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL SP8 and in three seconds beside the guard no second page comes  [[]]
FAIL SP9 fifty blows at a foe among four of the town: the foe is hit, nobody else, no crime  [[0, [], 0]]
FAIL SP2b caught up with and struck again, they give up  [["Wendel Marsh", <null>, <null>, "Put it down! Down, I said!"]]
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dead_teachers | PASS | 116 | 4.7 | 2 |
| test_struck_people | **red** | 152 | 4.8 | 1 |

test_struck_people:
```
FAIL SP8 and in three seconds beside the guard no second page comes  [[]]
FAIL SP9 fifty blows at a foe among four of the town: the foe is hit, nobody else, no crime  [[0, [], 0]]
FAIL SP2b caught up with and struck again, they give up  [["Wendel Marsh", <null>, <null>, "Put it down! Down, I said!"]]
```
