# Result 0101_055407_people-ready4-p4_gt3 (part, 1 to come, 06:06 UTC, by GT3)
- branch: claude/prod-people-p4-join @ fa30e14ee; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_talk_scenes.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_talk_stays on fa30e14eeb: red in ST5 alone, 7 of 8 (one run, one other game beside it).** test_one_truth and test_talk_scenes follow. Every ST row whole:
```
[PASS] ST5 :: in the hall Marta stays through 10 rows and an hour, and the lens keeps its place -- [true, true, true, 0.0, [], ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:keep:wilkin_asked", "scene:row:who", "scene:row:look", "scene:row:bed", "flagon:room_no", "scene:row:go_late", "flagon:room"]]
[FAIL] ST5 :: one slow frame as she turns to him does not move the lens; planted: it does -- [[0, "0.42 m turned: 0.71 s, slowest frame 73 ms, turned 67 at least 50 degrees, somebody before it false; "], [300, ""], [900, "0.15 m turned: 0.72 s, slowest frame 77 ms, turned 67 at least 54 degrees, somebody before it false; "], [0, ""], [300, "0.08 m turned: 0.71 s, slowest frame 76 ms, turned 60 at least 54 degrees, somebody before it false; 0.09 m turned: 0.71 s, slowest frame 30 ms, turned 62 at least 59 degrees, somebody before it false; "], [900, ""]]
[PASS] ST5 :: blows or a fire end it there, and she says so -- [[true, false, true, "Get back! They mean it."], [true, false, true, "There\'s a house on fire! Come and help, or stand aside."]]
[PASS] ST2 :: taken by a fight she says so, and the talk is over -- [true, false, "Get back! They mean it.", true]
[PASS] ST6 :: a card to read stands aside for a villager's talk as for a townsman's, comes back whole and is answered; one that falls due meanwhile comes after -- [true, true, true]
[PASS] ST1 :: in the country an hour passes, and who is spoken to stands where he stood -- [["walking", true, true, true, 0.0], ["stall", true, true, true, 0.0]]
[PASS] ST3 :: led off by the watch he says so, and the watch keeps him -- [[true, false, "I have to go. Walk with me, if you like.", true], [true, true, "", true]]
[PASS] ST4 :: planted: without the rule the window stands open -- [[true, true, "", true], [[true, false, "I have to go. Walk with me, if you like.", true], [true, true, "", true]]]
TALK STAYS: FAIL (8 checks, 1 failed)
TALK STAYS: PASS
```

**test_one_truth on fa30e14eeb: OT8 alone is red, and it is known:** the test's haste, no fault of the game (GT6, RES_0101_045929_people-ready2-p4_gt6 and RES_0101_053914_people-ready3-p4_gt6): the journal's pop-up of the step before still stands for its 12 seconds when he goes below.
```
[FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands
```

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_talk_stays

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_one_truth | **red** | 158 | 4.6 | 1 |
| test_talk_stays | **red** | 290 | 5.6 | 1 |

test_one_truth:
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
TEST one_truth FAIL (1)
```

test_talk_stays:
```
  [FAIL] ST5 :: one slow frame as she turns to him does not move the lens; planted: it does -- [[0, "0.42 m turned: 0.71 s, slowest frame 73 ms, turned 67 at least 50 degrees, somebody before it false; "], [300, ""], [900, "0.15 m turned: 0.72 s, slowest frame 77 ms, turned 67 at least 54 degrees, somebody before it false; "], [0, ""], [300, "0.08 m turned: 0.71 s, slowest frame 76 ms, turned 60 a
TALK STAYS: FAIL (8 checks, 1 failed)
```
