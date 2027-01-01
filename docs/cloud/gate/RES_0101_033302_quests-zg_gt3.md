# Result 0101_033302_quests-zg_gt3 (part, 1 to come, 05:30 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 5c5c8a382; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_valley_life.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has the whole of this list.** On 5c5c8a3822: test_compass_goal, test_own_past, test_to_the_crag. The last three, test_overhaul_p6b_live_combat, test_bout_and_guard and test_valley_life, play on the newest 103e811d6b.

**test_compass_goal: CG12 is red, two checks of 44;** the goal's words are right, the line itself is not shown. Red in the second run too (MY_COPY_compass_goal, which prints the HUD's own reasons).

**What hides the line: `_goal_on_card` is true at both checks**, with no page, talk, card or fight open. valley_first_hour.gd:544 sets it from four things. Three are out by the test's own state (no quest beat in the corner, he is above ground again since CG20, no fight), so it is `_task_is_told()`: INTERFACE's task card still tells of the tasks this test has just handed out, and the goal's line steps aside for it, as 04ed94ab26 means it to. That last step is by elimination, the card itself was not printed. If so the row wants to wait until the task card is done; nothing is wrong with the line.
```
CHECK FAIL CG12: the goal line, and no card ["Ask Marta what is wrong.", {  }]
CHECK FAIL CG12: another quest followed: the line tells that one 
```

**test_own_past: OP4 and OP5 are red for drive.vow (the errand of Odile Vane) alone;** the other drives had them green up to here. After "saved and read again" the errand stays at step 1 and no coppers change hands. GT10 had the suite green on 6c633770. **The second run (test_own_past.again) is green, whole: the red swings.**
```
[FAIL] OP4 it is over, and 15 coppers changed hands -- [{ "caller": "Odile Vane", "day": 916, "key": "odile_vane", "kind": "mentor", "op": 35, "own": true, "pid": "0", "quiet": 1319970, "role": "", "sid": "216172782113783809", "start": 916, "state": "taken", "step": 1, "sum": 0, "v": 1, "world": "vast" }, 140, 140]
[FAIL] OP4 the row is gone -- ["scene:keep:past", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:reasons", "topic:town", "hook:accept", "family:court", "friends:ask", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
[FAIL] OP5 an errand is a kindness -- []
```

**test_overhaul_p6b_live_combat (103e811d6b): P6B-03 alone, OLD**, on the lead's list of 29 December; the other nine rows are green.

**test_bout_and_guard (103e811d6b): 18 rows red from one cause, known from GT5's page RES_0101_030042_quests-zc_gt5:** the test still asks for the bout by the interact key, and since 6c633770 that key beside Ser Aldric is his talk. GT5 had the suite all green with the key as before, so the bout is sound and the suite wants the new way in.
```
[FAIL] [BT1] he asks for the bout with the interact key
[FAIL] [BT4] all through the bout no words for the key, and the key does nothing (0 frames with words)
[FAIL] [BT4] planted, the old way: "[@interact] Talk to Ser Aldric" stands there
[FAIL] [BT1] standing still he loses it after 90 s
[FAIL] [BT1] the bout is over with him on the ground (Aldric: idle)
[FAIL] [BT1] no prompt on the screen while he lies there (standing it were: [@interact] Talk to Ser Aldric; 1.7 m off)
[FAIL] [BT1] no new bout can be asked for from the ground, and his blade hangs
[FAIL] [BT1] Aldric steps back from him, 2.3 m to 1.5
[FAIL] [BT1] and up again beside him he reads it ()
[FAIL] [BT4] a foe awake behind a wall is no fight
[FAIL] [BT4] an old journey: with a foe two metres behind him the Flagon's door is no less a door ()
[FAIL] [BT4] a new journey: with the foe at his back he walks in through the open door (1.8 m past it)
[FAIL] [BT4] a foe at him and a boss across the hall silence the key, a foe far off does not, and gone it speaks again ({ "foe 3 m": ["bout", true], "boss 3 m": ["bout", true], "foe 9 m": ["bout", true], "boss 9 m": ["bout", true] })
[FAIL] [BT4] out of a fight the key is anybody's
[FAIL] [BT1] and his blade and shield still hang
[FAIL] [BT2] a cut at him starts no bout and does him no harm (landed)
[FAIL] [BT2] the third is an assault the watch hears of (none)
[FAIL] [BT2] and a watchman takes the warrant after 1440 minutes of the valley's day (nobody)
```

2 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: test_bout_and_guard, test_to_the_crag

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_compass_goal | **red** | 139 | 4.6 | 1 |
| test_bout_and_guard | **red** | 278 | 5.2 | 1 |
| test_compass_goal | **red** | 128 | 4.6 | 1 |
| test_overhaul_p6b_live_combat | **red** | 131 | 6.6 | 1 |
| test_own_past | **red** | 608 | 5.1 | 1 |
| test_own_past.again | PASS | 637 | 5.1 | 1 |
| test_to_the_crag | PASS | 248 | 5.4 | 1 |

MY_COPY_compass_goal:
```
CHECK FAIL CG12: the goal line, and no card ["Ask Marta what is wrong.", {  }]
CHECK FAIL CG12: another quest followed: the line tells that one 
TEST compass_goal FAIL (44 checks, 2 failed)
```

test_bout_and_guard:
```
  [FAIL] [BT1] he asks for the bout with the interact key
  [FAIL] [BT4] all through the bout no words for the key, and the key does nothing (0 frames with words)
  [FAIL] [BT4] planted, the old way: "[@interact] Talk to Ser Aldric" stands there
  [FAIL] [BT1] standing still he loses it after 90 s
  [FAIL] [BT1] the bout is over with him on the ground (Aldric: idle)
  [FAIL] [BT1] no prompt on the screen while he lies there (standing it were: [@interact] Talk to Ser Aldric; 1.7 m off)
  [FAIL] [BT1] no new bout can be asked for from the ground, and his blade hangs
  [FAIL] [BT1] Aldric steps back from him, 2.3 m to 1.5
  [FAIL] [BT1] and up again beside him he reads it ()
  [FAIL] [BT4] a foe awake behind a wall is no fight
  [FAIL] [BT4] an old journey: with a foe two metres behind him the Flagon's door is no less a door ()
  [FAIL] [BT4] a new journey: with the foe at his back he walks in through the open door (1.8 m past it)
  [FAIL] [BT4] a foe at him and a boss across the hall silence the key, a foe far off does not, and gone it speaks again ({ "foe 3 m": ["bout", true], "boss 3 m": ["bout", true], "foe 9 m": ["bout", true], "boss 9 m": ["bout", true] })
  [FAIL] [BT4] out of a fight the key is anybody's
  [FAIL] [BT1] and his blade and shield still hang
  [FAIL] [BT2] a cut at him starts no bout and does him no harm (landed)
  [FAIL] [BT2] the third is an assault the watch hears of (none)
  [FAIL] [BT2] and a watchman takes the warrant after 1440 minutes of the valley's day (nobody)
SUMMARY: 24/42 PASS, 18 FAIL
```

test_compass_goal:
```
CHECK FAIL CG12: the goal line, and no card ["Ask Marta what is wrong.", {  }]
CHECK FAIL CG12: another quest followed: the line tells that one 
TEST compass_goal FAIL (44 checks, 2 failed)
```

test_overhaul_p6b_live_combat:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```

test_own_past:
```
  [FAIL] OP4 it is over, and 15 coppers changed hands -- [{ "caller": "Odile Vane", "day": 916, "key": "odile_vane", "kind": "mentor", "op": 35, "own": true, "pid": "0", "quiet": 1319970, "role": "", "sid": "216172782113783809", "start": 916, "state": "taken", "step": 1, "sum": 0, "v": 1, "world": "vast" }, 140, 140]
  [FAIL] OP4 the row is gone -- ["scene:keep:past", "topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:reasons", "topic:town", "hook:accept", "family:court", "friends:ask", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
  [FAIL] OP5 an errand is a kindness -- []
== own past: 3 FAILED ==
```
