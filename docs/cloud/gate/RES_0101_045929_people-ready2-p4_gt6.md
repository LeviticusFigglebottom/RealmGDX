# Result 0101_045929_people-ready2-p4_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-people-p4-join @ c624268b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_talk_named, test_look_choices, test_one_truth, 05:00 UTC. **What is not named here is free.**

**test_look_choices: green. test_one_truth on c624268b: 17 of 18; OT8 (new since e148fcedf8):** in Hollowbone the mark stands where the boy is heard (0 m off) and the aim has its words, "Find Wilkin in Hollowbone Barrow."; red is only that the line is not on the screen at that moment (`_goal_on_card` true, 90 frames after he is below). Something tells the same in its place; a copy that says what, and for how long, runs now.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_look_choices | c624268b | pass | 132 | 5.0 | 0 |
| test_one_truth | c624268b | **FAIL** rc=1 | 169 | 4.8 | 0 |

**test_one_truth** @ c624268b (rc=1, 169 s)
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
TEST one_truth FAIL (1)
```
