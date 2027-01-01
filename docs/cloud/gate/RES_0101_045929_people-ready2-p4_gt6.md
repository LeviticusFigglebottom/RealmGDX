# Result 0101_045929_people-ready2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ c624268b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_talk_named, test_look_choices, test_one_truth, 05:00 UTC. **What is not named here is free.**

**test_look_choices: green. test_one_truth on c624268b: 17 of 18; OT8 (new since e148fcedf8):** in Hollowbone the mark stands where the boy is heard (0 m off) and the aim has its words, "Find Wilkin in Hollowbone Barrow."; red is only that the line is not on the screen at that moment (`_goal_on_card` true, 90 frames after he is below). Something tells the same in its place; a copy that says what, and for how long, runs now.

**05:27 UTC, OT8 is the test's haste, no fault of the game.** What stands in place of the aim is the journal's pop-up of the step before ("Gorm Ironhand is dead ... Look into the wagon."): it stays SHOW_S = 12 s (ui/hud/task_card.gd), and `_task_is_told` keeps the aim away as long. The test sets the wagon's fact and goes below at once; a player walks for minutes between the two. Cure: before OT8, `v.hud_orchestrator.task_card.forget()`, or wait until `current()` is empty. Mark and aim themselves are right.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_named | c624268b | pass | 347 | 5.9 | 0 |
| test_look_choices | c624268b | pass | 132 | 5.0 | 0 |
| test_one_truth | c624268b | **FAIL** rc=1 | 169 | 4.8 | 0 |
| test_one_truth_gt6copy (what_hides_the_aim) | c624268b | **FAIL** rc=1 | 152 | 4.8 | 0 |

**test_one_truth** @ c624268b (rc=1, 169 s)
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
TEST one_truth FAIL (1)
```

**test_one_truth_gt6copy (what_hides_the_aim)** @ c624268b (rc=1, 152 s)
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
TEST one_truth FAIL (1)
```

test_one_truth_gt6copy (what_hides_the_aim) @ c624268b, lines asked for:
```
PROBE after 90 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 150 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 210 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 270 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 330 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 390 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 450 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 510 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 570 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 630 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 690 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 750 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 810 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
PROBE after 870 frames: on the card true | the card tells false, a task is told true { "title": "Wilkin\'s Wagon", "paragraph": "Gorm Ironhand is dead. There is a wagon at the back of the camp.", "aim": "Look into the wagon.", "kind": &"moved" }, above false | goal 'Find Wilkin in Hollowbone Barrow.'
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
```
