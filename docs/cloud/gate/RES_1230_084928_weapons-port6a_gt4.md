# Result 1230_084928_weapons-port6a_gt4 (final)
- branch: claude/prod-weapons-port-1229; run on 185da893, a5859c32, a5859nok; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 8 pass, 10 not green; SCRIPT ERROR 2

**FINAL. All eleven answered: 7 green, 4 red. Only one of the four comes from the merge.**
- test_net_flask: NF5 and NF6 are the merge's, and look like the test's (his own weapon comes back to hand after the last throw); NF12 is the port's older one.
- test_shut_door: the port's; six of its seven rows are cured by ONE condition in dungeon_bestiary.gd:515 (tried: 28 of 29, and test_db_by_the_door stays green with it, 4 of 4). SD7 is another matter.
- test_place_fight: the port's, before the merge too; the bandit stops 1.66 m off and never strikes. Cause not found.
- test_tree_felling: TF4 alone, older in the port.

**Red: test_place_fight PF12 and PF13**, three rows that belong together: "he sees the hero before the drop, and that is told", "his boot is meant to put him over", "driven over, he is hurt by the height" (nothing happened in the 420 steps). The bandit stops at (-47.23, 11.5, 137.09), 1.7 m from the hero, still in `chase`, and never comes near enough to strike. **My first suspect is withdrawn:** without d0a61c7775's four new lines in place_danger.keeps the same three rows are red, the bandit stopping at the very same spot, and "he does not walk off it" goes red too: those lines do what they should. **Nor is it the merge's: on 185da893, before it, the same three are red, the bandit at the same coordinates to the centimetre**, and "does not walk off it" besides, which d0a61c7775 has cured. He comes round so that the hero stands between him and the drop, 1.66 m off, and never strikes in seven seconds; a look at what holds back his blow there (distance, breath, temper) is the next step. Not traced further by me.

**Red: test_net_flask NF5, NF6, NF12.**
- **NF5 "and it is his again" (new against 3800ebd5, where GT12 had only NF12 red): by the code it is the test's old expectation, not a lost net.** The join brings a rule to valley_gear (`_after_the_last`, 6b0d694877, 29 December: "After the last throw his own weapon comes back to hand"): when the last thrown thing has left him, the weapon he held before comes back into his hand. So when he takes the net up his hand is no longer empty, and the test asks whether the net is IN HIS HAND. It should ask whether it is in his pack, or take it in hand first. On 185da893, before the merge, NF5 and NF6 are green and only NF12 is red, which fits.
- **NF6 "a miss lies where it came down"** and the SCRIPT ERROR at line 275 look to follow from it: with no net in hand no net is thrown, so no heap lies there.
- **NF12 "and it is hot there"** is the port's own older red (GT12 on 3800ebd5, twice): twenty looks, none warm, though the flask struck (731 cells).

**Red: test_shut_door, 22 of 29**, six of the seven rows of one kind: what stands before a door shut by hand does nothing with it. SD2 the man never opens it and never comes on, SD9 not back at his post, and nobody is roused, SD7 is another thing: with the door OPEN the key offers the door and not the snare 1.3 m off just behind it (with it shut the row is as wanted), SD4 the great beast never beats it down. The hero's own key works (SD1 all green), and so do SD3, SD5, SD6 and SD8. The same kind of picture was seen on bd29cdc5 on 23 December, before the lane's cures of that day; later shas of that day are green. **Not the merge's: the very same seven rows are red on 185da893, the port's tip before the join was taken in**, which also has none of the four new lines in place_danger.keeps. So the port itself lost it, somewhere between the green runs of 23 December and 185da893.
**Cause of the six, tried: one condition cures them, 28 of 29 then** (SD2 opens after 2.0 s and comes on, SD9 at his post after 2.4 s and the other roused, SD4 down after 5.1 s; only SD7 stays). It is dungeon_bestiary.gd:515, the block "it waits a few steps back" (a5a94a2537, 24 December, the cloud's dungeon lane). It returns true before `_along` and `_work_door` are reached whenever the hero is within 3.8 m behind the shut door, also for one whose very way is to that door to open it or beat it down. The line that cured it, in a copy of mine, nothing pushed:
`if stands_back and walled and not w.has("door") and not bool(w.get("later", false)) and ...`
test_db_by_the_door, which guards that waiting back, is green with the same line, 4 of 4: whoever cannot work the door still waits 2.3 m off.
**test_site_break is green, 32 of 32** (SB9, red on 9bdfbfcab7, is cured). It takes 1162 s and 7.3 GB here; on 23 December it was 4 GB. Best run with little beside it.
SD7, by reading only, not tried: valley_site_dungeons.nearest_use weighs each thing by where he looks (KeyChoice.eyed), and that row does not turn him to the snare; so the test probably wants him to look at it first.
Doors shut by hand are not in the batch 11 join (8622dc8d has no `_work_door`): the six rows touch the port alone.

**Red: test_tree_felling TF4, 20 of 21; old in the port** (GT12 has the same row on earlier shas). The walls do what they should (no lane, the tree stands, it is not hewn), but he is not told "no room": the words still shown are those of the tree before. By the code that means the blow of that one swing never came to the tree at all (TreeFelling.blow would either have said it or counted the blow). So the single swing met nothing there, or the ring of walls; a second swing, or a look at what stops it, would tell the two apart.

(Rows on `a5859nok` are a5859c32 with a small change of GT4 for the trial, nothing of it pushed: first without the four lines in place_danger.keeps, then with the one condition in dungeon_bestiary. The count above holds those trials and the runs on 185da893 too.)

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_vault_warden | - | PASS | 143 | 4.7 | 0 | - | a5859c32 |
| test_every_script_loads | - | PASS | 202 | 3.3 | 0 | - | a5859c32 |
| test_vault_warden_answers | - | PASS | 112 | 4.5 | 0 | - | a5859c32 |
| test_vault_fight | - | PASS | 103 | 5.0 | 0 | - | a5859c32 |
| test_combat_brains | - | PASS | 97 | 3.2 | 0 | - | a5859c32 |
| test_foe_temper | - | PASS | 202 | 3.3 | 0 | - | a5859c32 |
| test_place_fight | --fixed-fps 60 | RED (exit 1) | 358 | 4.4 | 0 | - | a5859c32 |
| test_net_flask | --fixed-fps 60 | RED (exit 1) | 461 | 4.8 | 1 | - | a5859c32 |
| test_shut_door | - | RED (exit 1) | 375 | 4.3 | 0 | - | a5859c32 |
| test_place_fight without the four new lines of place_danger.keeps | --fixed-fps 60 | RED (exit 1) | 284 | 4.4 | 0 | - | a5859nok |
| test_shut_door on 185da893, before the merge | - | RED (exit 1) | 285 | 4.6 | 0 | - | 185da893 |
| test_place_fight on 185da893, before the merge | --fixed-fps 60 | RED (exit 1) | 238 | 4.4 | 0 | - | 185da893 |
| test_site_break | - | PASS | 1162 | 7.3 | 0 | - | a5859c32 |
| test_shut_door with one condition more in dungeon_bestiary (trial) | - | RED (exit 1) | 276 | 4.5 | 0 | - | a5859nok |
| test_tree_felling | - | RED (exit 1) | 257 | 6.2 | 0 | - | a5859c32 |
| test_db_by_the_door with the same one condition (trial) | - | PASS | 293 | 4.4 | 0 | - | a5859nok |
| test_net_flask on 185da893, before the merge | --fixed-fps 60 | RED (exit 1) | 311 | 4.8 | 0 | - | 185da893 |
| test_net_flask, once more | --fixed-fps 60 | RED (exit 1) | 305 | 4.7 | 1 | - | a5859c32 |

test_place_fight, the failing lines:
```
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
```

test_net_flask, the failing lines:
```
CHECK FAIL NF5 and it is his again 
CHECK FAIL NF6 a miss lies where it came down []
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
CHECK FAIL NF12 and it is hot there [[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], { &"actor": 1001, &"spell": "wpn.thrown.flask", &"point": (0.90625, 0.007812, 2.03125), &"hit": 0, &"slot": 1, &"cells": 731, &"tick": 0 }]
```

test_shut_door, the failing lines:
```
  [FAIL] [SD2] he opens it after -1.0 s
  [FAIL] [SD2] and comes on (-1.0 s)
  [FAIL] [SD9] he looks about and is at his post again after -1.0 s
  [FAIL] [SD9] and one he passed is roused: notices from 9.0 m, before 9.0 m
  [FAIL] [SD7] a snare 1.3 m off, the door open: d|lock:lock0; shut: d|lock:lock0
  [FAIL] [SD4] a great beast has it down after -1.0 s, and one saw the planks go (2754 of 2754)
  [FAIL] [SD4] a broken door has no leaf to shut
SUMMARY: 22/29 PASS, 7 FAIL
```

test_place_fight without the four new lines of place_danger.keeps, the failing lines:
```
CHECK FAIL PF12 he does not walk off it [(-47.23384, 11.25, 135.2521), (-51.05878, 5.737162, 133.4563)]
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
```

test_shut_door on 185da893, before the merge, the failing lines:
```
  [FAIL] [SD2] he opens it after -1.0 s
  [FAIL] [SD2] and comes on (-1.0 s)
  [FAIL] [SD9] he looks about and is at his post again after -1.0 s
  [FAIL] [SD9] and one he passed is roused: notices from 9.0 m, before 9.0 m
  [FAIL] [SD7] a snare 1.3 m off, the door open: d|lock:lock0; shut: d|lock:lock0
  [FAIL] [SD4] a great beast has it down after -1.0 s, and one saw the planks go (2754 of 2754)
  [FAIL] [SD4] a broken door has no leaf to shut
SUMMARY: 22/29 PASS, 7 FAIL
```

test_place_fight on 185da893, before the merge, the failing lines:
```
CHECK FAIL PF12 he does not walk off it [(-47.23384, 11.25, 135.2521), (-51.05878, 5.737162, 133.4563)]
CHECK FAIL PF12 he sees the hero before the drop, and that is told 
CHECK FAIL PF12 his boot is meant to put him over 
CHECK FAIL PF13 driven over, he is hurt by the height [5.50359487533569, 0.0, {  }]
```

test_shut_door with one condition more in dungeon_bestiary (trial), the failing lines:
```
  [FAIL] [SD7] a snare 1.3 m off, the door open: d|lock:lock0; shut: d|lock:lock0
SUMMARY: 28/29 PASS, 1 FAIL
```

test_tree_felling, the failing lines:
```
  [FAIL] [TF4] walls on every side: "The last length of it. Only the stump is left." (lane (inf, inf, inf), stands true, hewn false)
SUMMARY: 20/21 PASS, 1 FAIL
```

test_net_flask on 185da893, before the merge, the failing lines:
```
CHECK FAIL NF12 and it is hot there 0
```

test_net_flask, once more, the failing lines:
```
CHECK FAIL NF5 and it is his again 
CHECK FAIL NF6 a miss lies where it came down []
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
CHECK FAIL NF12 and it is hot there [[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], { &"actor": 1001, &"spell": "wpn.thrown.flask", &"point": (0.90625, 0.007812, 2.03125), &"hit": 0, &"slot": 1, &"cells": 1427, &"tick": 0 }]
```
