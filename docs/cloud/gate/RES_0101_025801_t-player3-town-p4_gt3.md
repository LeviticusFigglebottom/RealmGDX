# Result 0101_025801_t-player3-town-p4_gt3 (part, 1 to come, 03:16 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 8e61c48b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_magic_on_the_fallen.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3's here: test_struck_people (green), test_town_dead (red, TD10 only), test_magic_on_the_fallen (to come), on 8e61c48b3c.** test_life_bond and test_fix_companions: superseded by 0101_030100_t-player4-sorted-p4, same game and newer tests, GT3 plays them there.

**test_town_dead: TD1 is cured (the key offers her a hand again), TD10's six rows are red as before.** For these see RES_0101_013206_t-player-people-p4_gt3: in the runs measured there the baker was held by the town's alarm (`external_hold` `town_fight`, TownFighters) from the killings of TD4 on, and with the new beginning that hold did not end in the game hours the test lets pass (some forty seconds of play), so the test found nobody free. This run did not print the hold itself; `["baker", true]` is the same picture.

**test_town_dead: red (exit 1, SCRIPT ERROR 0).** 

Every failing line:
```
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", true]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_town_dead

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_struck_people | PASS | 180 | 5.0 | 1 |
| test_town_dead | **red** | 298 | 5.1 | 1 |

test_town_dead:
```
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", true]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```
