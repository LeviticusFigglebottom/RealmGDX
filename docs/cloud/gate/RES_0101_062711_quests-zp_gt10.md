# Result 0101_062711_quests-zp_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-quests-p4 @ 44d2a6c8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 3 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 8; leak or orphan lines: 1

**Taken by GT10, 06:31 UTC: test_one_truth, test_task_card_live, test_text_fit_world_cards, test_first_half.** What is not named here is free.
test_one_truth OT12 is red twice. test_task_card_live and test_text_fit_world_cards go on with the newer 16c88905c0 (0101_065642_quests-zq). The latter's red is one SCRIPT ERROR in the test: test_text_fit_world_cards.gd:111 (_talk) reads 'offer' where there is none.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_one_truth | 44d2a6c8 | **FAIL** rc=1 | 152 | 4.9 | 0 |
| test_task_card_live | 44d2a6c8 | **FAIL** rc=4 | 134 | 4.9 | 0 |
| test_text_fit_world_cards | 44d2a6c8 | **FAIL** rc=99 | 281 | 5.4 | 8 |
| test_first_half [--fixed-fps 60] | 44d2a6c8 | pass | 871 | 5.7 | 0 |
| test_one_truth (once more) | 44d2a6c8 | **FAIL** rc=1 | 159 | 4.8 | 0 |

**test_one_truth** @ 44d2a6c8 (rc=1, 152 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```

**test_task_card_live** @ 44d2a6c8 (rc=4, 134 s)
```
  FAIL: TK2 the second one comes after the first
  FAIL: TK4 Esc sends it away, and no pause menu opens
  FAIL: TK3 the next click is a blow again
  FAIL: TK4 the journal's key opens the journal
```

**test_text_fit_world_cards** @ 44d2a6c8 (rc=99, 281 s)
```
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'offer' on a base object of type 'Dictionary'.
```

**test_one_truth (once more)** @ 44d2a6c8 (rc=1, 159 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```
