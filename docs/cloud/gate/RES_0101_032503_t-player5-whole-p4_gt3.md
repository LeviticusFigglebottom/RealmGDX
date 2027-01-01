# Result 0101_032503_t-player5-whole-p4_gt3 (part, 1 to come, 04:14 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ a308bf270; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_town_dead.before.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has test_magic_on_the_fallen (green), test_town_dead (red, TD10), test_first_morning and test_z_first_hour (to come) of this list, on a308bf270b.** GT4 has the other four. Any that is red runs again with REALM_TEST_AS_BEFORE=1.

**test_town_dead, for T: the wait of forty hours ends with the baker never found free and out of doors, and she is then struck at indoors**, where no blow meets her (`baker would not fall: phase indoors`). Every TD row before TD10 is green. The suite's own lines, whole:
```
INFO by the hour: ["16 indoors baking ", "17 indoors at_home ", "18 at seated_drinking ", "19 walk seated_drinking { \"town_fight\": true }", "20 at seated_drinking { \"town_fight\": true }", "21 indoors asleep { \"town_fight\": true }", "22 indoors asleep { \"town_fight\": true }", "23 indoors asleep { \"town_fight\": true }", "0 indoors asleep { \"town_fight\": true }", "1 indoors asleep { \"town_fight\": true }", "2 indoors asleep { \"town_fight\": true }", "3 indoors asleep { \"town_fight\": true }", "4 indoors baking { \"town_fight\": true }", "5 indoors baking { \"town_fight\": true }", "6 indoors baking { \"town_fight\": true }", "7 indoors baking { \"town_fight\": true }", "8 indoors baking { \"town_fight\": true }", "9 indoors baking { \"town_fight\": true }", "10 indoors baking { \"town_fight\": true }", "11 at stall_front { \"town_fight\": true }", "12 at stall_front { \"town_fight\": true }", "13 at browsing { \"town_fight\": true }", "14 at browsing { \"town_fight\": true }", "15 indoors baking { \"town_fight\": true }", "16 indoors baking { \"town_fight\": true }", "17 indoors at_home { \"town_fight\": true }", "18 at seated_drinking { \"town_fight\": true }", "19 at seated_drinking { \"town_fight\": true }", "20 at seated_drinking { \"town_fight\": true }", "21 indoors asleep { \"town_fight\": true }", "22 indoors asleep { \"town_fight\": true }", "23 indoors asleep { \"town_fight\": true }", "0 indoors asleep { \"town_fight\": true }", "1 indoors asleep { \"town_fight\": true }", "2 indoors asleep { \"town_fight\": true }", "3 indoors asleep { \"town_fight\": true }", "4 indoors baking { \"town_fight\": true }", "5 indoors baking { \"town_fight\": true }", "6 indoors baking { \"town_fight\": true }", "7 indoors baking { \"town_fight\": true }"]
INFO the save is made with baker at phase indoors, minute 420
INFO the unmet: baker, phase indoors, at (-17.0, 3.0, 17.6), held elsewhere no, a duellist false, minute 420
INFO baker would not fall: phase indoors, at (-17.0, 3.0, 17.6), he at (-16.99986, 3.009358, 18.5497), held elsewhere no, a row false, weapon arming_sword, keys [], cards [], state 0, the last swing { "hit": false, "skill_reach_add_m": 0.12, "reach_m": 1.92, "arc_deg": 140.0, "lunge_m": 0.3, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "" }
```
Read from it: at 18 h of the first day she is at a table in the Flagon and not held (the new condition passes her over there), from 19 h to the end, 37 hours on end, the town's alarm (`town_fight`) holds her, though he stands 80 m off. She is out at the stalls from 11 to 14 h the next day, but held. So waiting longer does not help here; it wants either the alarm to let go of her, or the hold set aside by the test.

**test_town_dead: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", false]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 struck down, they are one of the town's people  [Goodwife Berta Lowe]
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_magic_on_the_fallen, test_town_dead, test_z_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_first_morning | PASS | 118 | 4.9 | 1 |
| test_magic_on_the_fallen | PASS | 250 | 5.0 | 1 |
| test_town_dead | **red** | 379 | 5.2 | 1 |
| test_z_first_hour | PASS | 183 | 5.1 | 1 |

test_town_dead:
```
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", false]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 struck down, they are one of the town's people  [Goodwife Berta Lowe]
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```
