# Result 0101_053914_people-ready3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ cdab76d3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_talk_stays, test_one_truth, 05:41 UTC. **What is not named here is free.**

**test_talk_stays: 7 of 7 on cdab76d3**, ST5 with no move of the lens at all. The slow frame was it.

**test_one_truth: 18 of 19, only the first OT8, still the test's.** The new `_aim_is_read` takes the pop-up as good if it tells the same aim. It does not: what stands there is the card of the step BEFORE ("Gorm Ironhand is dead ... Look into the wagon.", seen in GT6's probe on c624268b), since the test sets the wagon's fact and goes below within the card's 12 seconds. **The second OT8, after `task_card.forget()`, is green: then the line says "Find Wilkin in Hollowbone Barrow."** So mark, aim and line are right and the head need not wait. Cure: `forget()` once more before `action_toggle_dungeon()`, or ask only the second row.
(A small thing for later, if QUESTS likes: a pop-up whose aim is already done could make room for the next one.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_stays | cdab76d3 | pass | 299 | 5.9 | 0 |
| test_one_truth | cdab76d3 | **FAIL** rc=1 | 161 | 4.7 | 0 |

**test_one_truth** @ cdab76d3 (rc=1, 161 s)
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
TEST one_truth FAIL (1)
```
