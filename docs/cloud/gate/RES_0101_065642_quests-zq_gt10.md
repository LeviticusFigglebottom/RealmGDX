# Result 0101_065642_quests-zq_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-quests-p4 @ 16c88905; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 06:58 UTC: test_one_truth, test_task_card_live, test_text_fit_world_cards, test_first_evening_keys, test_own_past.** What is not named here is free.
test_one_truth OT12: the same row on 44d2a6c8e2 (twice) and b89db85bc7; GT9 has the cause in RES_0101_065518_people-two-p4_gt9.md.
test_first_evening_keys FE3 was red once here; the suite runs on the build's sha a3292b54da (GT6, 0101_071718_people-five-p4). test_one_truth is green there.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_one_truth | 16c88905 | **FAIL** rc=1 | 183 | 4.9 | 0 |
| test_task_card_live | 16c88905 | pass | 138 | 4.9 | 0 |
| test_text_fit_world_cards | 16c88905 | pass | 231 | 5.3 | 0 |
| test_first_evening_keys | 16c88905 | **FAIL** rc=1 | 249 | 6.8 | 0 |
| test_own_past | 16c88905 | pass | 606 | 5.4 | 0 |
| test_one_truth (once more) | 16c88905 | **FAIL** rc=1 | 173 | 4.9 | 0 |

**test_one_truth** @ 16c88905 (rc=1, 183 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

**test_first_evening_keys** @ 16c88905 (rc=1, 249 s)
```
FAIL FE3 one place for the lens in each conversation -- [1, 0, 0]
```

**test_one_truth (once more)** @ 16c88905 (rc=1, 173 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```
