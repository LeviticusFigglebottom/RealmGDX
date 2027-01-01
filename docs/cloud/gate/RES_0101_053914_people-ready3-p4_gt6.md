# Result 0101_053914_people-ready3-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-join @ cdab76d3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_talk_stays, test_one_truth, 05:41 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_stays | cdab76d3 | pass | 299 | 5.9 | 0 |
| test_one_truth | cdab76d3 | **FAIL** rc=1 | 161 | 4.7 | 0 |

**test_one_truth** @ cdab76d3 (rc=1, 161 s)
```
  [FAIL] OT8 in Hollowbone the mark is where the boy is heard, and the aim stands -- ["barrow", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (8205.781, 2.51875, 4.03125), "person": false, "tall": 0.0, "way": "" }, (8205.781, 2.51875, 4.03125), "Find Wilkin in Hollowbone Barrow.", true]
TEST one_truth FAIL (1)
```
