# Result 0101_013206_t-player-people-p4_gt3 (part, 1 to come, 02:53 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ 3260f0880; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_lines.before.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**All nine of this part are GT3's.** Every red suite is played again with REALM_TEST_AS_BEFORE=1; both verdicts and every failing line stand below.

**test_town_dead, read while its second run waits (02:12 UTC):** seven of its nine reds are one: TD10 wants to strike the one grown person who is in no book yet, the baker Berta Lowe, and waits up to 40 hours of the game until she is about (at work or on her way). In this run she never was: "the save is made with baker at phase indoors, minute 420". Indoors no blow reaches her, and every TD10 row after it falls. **WITHDRAWN (02:23 UTC): I wrote here and in STATUS that the new beginning keeps the baker at home. It does not.** A copy that follows her for thirty hours in a town where nobody was hurt shows the same day both ways: at her stall from about eleven to fifteen hours, home, out again in the evening, home for the night. So the new beginning as such does nothing to her. In the red run she stayed in for forty hours AFTER this test had killed and wounded people, and the fights went otherwise there than in the green one: when Marta goes down two residents turn on him with the new beginning (more people are in the hall, 23 about the town instead of 19), none with the old. Whether that is what keeps her in, and whether the red comes again, the unchanged suite was asked once more (on eb1142ca4): **red again, the same nine rows and the same two residents against him. So with the new beginning this red comes every time (two of two), with the old one it did not (one of one).** A copy that prints her state hour by hour and the two attackers' names runs now.
For comparison, the same suite on PEOPLE's branch of yesterday evening (RES_1231_204319_people-dead-p4_gt3, old beginning): "the save is made with baker at phase at, minute 660", at (-5.5, 3.25, -10.75), and all nine TD10 rows green. Here she is at (-17.0, 3.0, 17.6), indoors, and forty hours later still.

**test_struck_people swings, and the new beginning is not shown to be the cause:** red once and green once as a player begins (the second by a copy with one print more), green once with REALM_TEST_AS_BEFORE=1. In the red run something opened a talk while he stood beside the guard with his arrest paid (`input false, keys ["talk panel"]`); no second page of the arrest came. All three reds are that one thing: with the talk open his fifty blows do nothing. Who spoke to him the run does not say, and the second run did not repeat it. Other pages have SP9 red now and then from long before the new hall.

**From 02:28 UTC on, what had not begun runs on eb1142ca4, as T asked: test_life_bond, test_fix_companions, test_life_lines and the second run of test_town_dead.**

**test_magic_on_the_fallen: MF3 "somebody grown is left" red as a player begins, green with REALM_TEST_AS_BEFORE=1, one run each.** Its two SCRIPT ERRORs are a fault of the game from long before (15 December): valley_combat_encounters.gd:1556 does `target.get("actor", null) as EncounterActor` and only then asks `is_instance_valid(body)`; a cast of a body already freed is the error. The question wants to come before the cast. It shows when fire goes on hurting somebody whose body is gone.

test_life_bond: the test broke off at its own line 351 (index 0 of an empty list) after LB1 to LB3 and hung; stopped by GT3. Its approval figures are -999, so Alden was never taken into his company in this run.

**test_town_dead, what the copy says (02:40 UTC), and it corrects me once more: she does NOT stay indoors those forty hours.** She is at a table in the Flagon that very evening (`zone=inn_tables activity=seated_drinking phase=at`). The test takes her only when she is about AND free (`not res.external_hold.has(eid)`), so something has hold of her all the time and does not let go; the "indoors, minute 420" is only the hour at which the forty were over. The two who turn on him over Marta are `pip` and `torwald_reed`, the guard, who sit in the new hall that evening. What holds the baker, and whether it lets go with the old beginning, two more runs are asked now.
In that copy's own run (the third as a player begins) she was free at eleven the next morning, as with the old beginning. So of three runs with the new beginning two had the TD10 reds and one had not.

**What is firm by now about test_town_dead:** TD1 is red in all three runs as a player begins and green with the old beginning. Cause: Pip and the guard Torwald Reed sit in the new hall and come at him when he strikes Marta down; with two at him the key rightly offers no helping hand. That is the game behaving well, and the test wants the hall empty of fighters, or the fight over, before it asks for the key. TD10 is red in two of three; in the third the killing of TD4 had not come off, so it may hang on that death.
With REALM_TEST_AS_BEFORE=1 test_life_bond is red in LB1 in the same way (approval -999), seen before GT3 broke that run off for the trade window's list; so Alden does not join with the old beginning either, and the hall is not the cause. The whole second run follows.

**What holds her (02:53 UTC): the town's alarm, `{"town_fight": true}` (TownFighters), and not her alone.** People of the town held by it after the killings of this test, hour by hour, each way once:

```
hour of the day          15 16 17 18 19 20 21 22 23  0  1 ...  6  7 ... 11 ... 13 ... 20 ... 22 ...  6
as a player begins        2  3  7 12 15 15 15 15 13 13 13 ... 13 13 ... 13 ... 12 ... 12 ... 11 ... 11     the baker held from 19 h to the end
REALM_TEST_AS_BEFORE=1    0  0  3  9 11 11 11  8  7  3  3 ...  3  3 ... free at 11, the test goes on
```

With the old beginning the alarm dies down to three by midnight; with the new one it does not. So TD10 finds nobody free, and that is the seven reds. Two things to weigh: the test lets only GAME time pass there (`pass_minutes(60)` and sixty ticks, about a second of play to each hour), so this is some forty seconds of play and not forty hours on a player's clock; and the new beginning starts with two at him (Pip and the guard) whom nobody has settled. Whether the alarm also fails to end for a player who walks away is not tried. For PEOPLE (town_fighters.gd), with T.

test_fix_companions: FC9 red as a player begins, green with the old beginning, one run each. In the red one the companions' card had no row to talk (`comp_maren said nothing: button { }`). FC9 stands red on older pages from before the hall as well, so one run each proves nothing; not followed further.

test_life_bond, the second run: LB1 and LB2 are red in the same words with the old beginning (approval -999 each time). So that red is not the new beginning's. GT3 broke the run off there for T's third round, where the suite runs again (0101_025801_t-player3-town-p4).

**test_fix_companions: red (exit 1, SCRIPT ERROR 0) as a player begins; PASS (exit 0, SCRIPT ERROR 0) with REALM_TEST_AS_BEFORE=1.**

As a player begins:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{  }]
```
With REALM_TEST_AS_BEFORE=1:
```
(no failing line)
```

**test_life_bond: red (exit -15, SCRIPT ERROR 1) as a player begins; red (exit -15, SCRIPT ERROR 0) with REALM_TEST_AS_BEFORE=1.**

As a player begins:
```
FAIL LB1 a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told  [approval -999 -> -999 -> -999 | ]
FAIL LB2 a gift the next day makes him loyal; his card says the bond is felt and what it gives  [approval -999 | {  }]
FAIL LB3 quick load keeps the bond, the day's kindness and the true words  [{  } | ]
SCRIPT ERROR: Invalid access of index '0' on a base object of type: 'Array'.   at: _run (res://tests/life/test_life_bond.gd:351)
```
With REALM_TEST_AS_BEFORE=1:
```
FAIL LB1 a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told  [approval -999 -> -999 -> -999 | ]
FAIL LB2 a gift the next day makes him loyal; his card says the bond is felt and what it gives  [approval -999 | {  }]
```

**test_life_lines: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 636]
```

**test_magic_on_the_fallen: red (exit 1, SCRIPT ERROR 2) as a player begins; PASS (exit 0, SCRIPT ERROR 0) with REALM_TEST_AS_BEFORE=1.**

As a player begins:
```
SCRIPT ERROR: Trying to cast a freed object.   at: ValleyCombatEncounters._apply_damage_to_target (res://scenes/valley/valley_combat_encounters.gd:1556)
SCRIPT ERROR: Trying to cast a freed object.   at: _fire_goes_on (res://tests/playtest3/test_magic_on_the_fallen.gd:170)
FAIL MF3 somebody grown is left  []
```
With REALM_TEST_AS_BEFORE=1:
```
(no failing line)
```

**test_struck_people: red (exit 1, SCRIPT ERROR 0) as a player begins; PASS (exit 0, SCRIPT ERROR 0) with REALM_TEST_AS_BEFORE=1.**

As a player begins:
```
FAIL SP8 and in three seconds beside the guard no second page comes  [[]]
FAIL SP9 fifty blows at a foe among four of the town: the foe is hit, nobody else, no crime  [[0, [], 0]]
FAIL SP2b caught up with and struck again, they give up  [["Wendel Marsh", <null>, <null>, "Put it down! Down, I said!"]]
```
With REALM_TEST_AS_BEFORE=1:
```
(no failing line)
```

**test_town_dead: red (exit 1, SCRIPT ERROR 0) as a player begins; PASS (exit 0, SCRIPT ERROR 0) with REALM_TEST_AS_BEFORE=1.**

As a player begins:
```
FAIL TD1 the key offers her a hand  []
FAIL TD1 a hand, and she is up  []
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", false]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 struck down, they are one of the town's people  [Goodwife Berta Lowe]
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```
With REALM_TEST_AS_BEFORE=1:
```
(no failing line)
```

11 pass, 10 not; SCRIPT ERROR lines 3; leaks at exit: MY_COPY_dead.new, MY_COPY_hold.new, MY_COPY_hold.old, MY_COPY_struck.new, test_fix_companions.before, test_life_companions, test_magic_on_the_fallen, test_magic_on_the_fallen.before, test_struck_people.before, test_taken_by_the_watch, test_town_dead, test_town_dead.again, test_town_dead.before

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_baker.new | PASS | 139 | 4.7 | 1 |
| MY_COPY_baker.old | PASS | 140 | 4.7 | 1 |
| MY_COPY_dead.new | **red** | 246 | 5.1 | 1 |
| MY_COPY_hold.new | **red** | 383 | 5.2 | 1 |
| MY_COPY_hold.old | PASS | 307 | 5.0 | 1 |
| MY_COPY_struck.new | PASS | 195 | 5.0 | 1 |
| test_dead_teachers | PASS | 116 | 4.7 | 2 |
| test_fix_companions | **red** | 253 | 4.9 | 1 |
| test_fix_companions.before | PASS | 260 | 4.8 | 1 |
| test_life_bond | **red** | 334 | 5.0 | 1 |
| test_life_bond.before | **red** | 280 | 5.2 | 1 |
| test_life_companions | PASS | 256 | 4.9 | 1 |
| test_life_lines | **red** | 174 | 5.0 | 1 |
| test_magic_on_the_fallen | **red** | 230 | 5.1 | 1 |
| test_magic_on_the_fallen.before | PASS | 249 | 5.0 | 1 |
| test_struck_people | **red** | 152 | 4.8 | 1 |
| test_struck_people.before | PASS | 182 | 4.9 | 1 |
| test_taken_by_the_watch | PASS | 698 | 5.3 | 1 |
| test_town_dead | **red** | 395 | 5.3 | 1 |
| test_town_dead.again | **red** | 366 | 5.2 | 1 |
| test_town_dead.before | PASS | 292 | 5.1 | 1 |

MY_COPY_dead.new:
```
FAIL TD1 the key offers her a hand  []
FAIL TD1 a hand, and she is up  []
FAIL TD4 struck again where they lie, they are dead  [[4, 0]]
FAIL TD5 this part was reached (a script error ends a part without a word)  []
FAIL TD6 this part was reached (a script error ends a part without a word)  []
FAIL TD7 this part was reached (a script error ends a part without a word)  []
FAIL TD8 this part was reached (a script error ends a part without a word)  []
```

MY_COPY_hold.new:
```
FAIL TD1 the key offers her a hand  []
FAIL TD1 a hand, and she is up  []
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", false]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 struck down, they are one of the town's people  [Goodwife Berta Lowe]
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```

test_fix_companions:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{  }]
```

test_life_bond:
```
FAIL LB1 a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told  [approval -999 -> -999 -> -999 | ]
FAIL LB2 a gift the next day makes him loyal; his card says the bond is felt and what it gives  [approval -999 | {  }]
FAIL LB3 quick load keeps the bond, the day's kindness and the true words  [{  } | ]
SCRIPT ERROR: Invalid access of index '0' on a base object of type: 'Array'.
```

test_life_bond.before:
```
FAIL LB1 a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told  [approval -999 -> -999 -> -999 | ]
FAIL LB2 a gift the next day makes him loyal; his card says the bond is felt and what it gives  [approval -999 | {  }]
```

test_life_lines:
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 636]
```

test_magic_on_the_fallen:
```
SCRIPT ERROR: Trying to cast a freed object.
SCRIPT ERROR: Trying to cast a freed object.
FAIL MF3 somebody grown is left  []
```

test_struck_people:
```
FAIL SP8 and in three seconds beside the guard no second page comes  [[]]
FAIL SP9 fifty blows at a foe among four of the town: the foe is hit, nobody else, no crime  [[0, [], 0]]
FAIL SP2b caught up with and struck again, they give up  [["Wendel Marsh", <null>, <null>, "Put it down! Down, I said!"]]
```

test_town_dead:
```
FAIL TD1 the key offers her a hand  []
FAIL TD1 a hand, and she is up  []
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", false]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 struck down, they are one of the town's people  [Goodwife Berta Lowe]
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```

test_town_dead.again:
```
FAIL TD1 the key offers her a hand  []
FAIL TD1 a hand, and she is up  []
FAIL TD10 struck down unmet and in no book, they are dead  [["baker", false]]
FAIL TD10 PLANTED: in no book they still lie there the day after, and nobody buries them  []
FAIL TD10 a save made so is put right: they are entered, taken up and buried  []
FAIL TD10 struck down, they are one of the town's people  [Goodwife Berta Lowe]
FAIL TD10 dead, and the deed names them  [2]
FAIL TD10 the morning has taken them up; there is a burial, and somebody goes to it  [[]]
FAIL TD10 somebody has their post  [Goodwife Berta Lowe]
```
