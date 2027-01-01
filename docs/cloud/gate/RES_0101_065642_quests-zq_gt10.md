# Result 0101_065642_quests-zq_gt10 (part, 4 to come, by GT10)
- branch: claude/prod-quests-p4 @ 16c88905; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 1 red at the first run, 4 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:58 UTC: test_one_truth, test_task_card_live, test_text_fit_world_cards, test_first_evening_keys, test_own_past.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_one_truth | 16c88905 | **FAIL** rc=1 | 183 | 4.9 | 0 |
| test_task_card_live | 16c88905 | pass | 138 | 4.9 | 0 |

**test_one_truth** @ 16c88905 (rc=1, 183 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```
