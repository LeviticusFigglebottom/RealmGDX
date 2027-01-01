# Result 0101_065518_people-two-p4_gt9 (part, 1 to come, by GT9)
- branch: claude/prod-people-p4-join @ ba75789d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT9, 06:56 UTC: test_sk_house_burns, test_talk_stays, test_one_truth.** What is not named here is free.
test_sk_teachers_live is GT4's (named in the same minute).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_house_burns | ba75789d | pass | 233 | 5.4 | 0 |
| test_talk_stays | ba75789d | pass | 331 | 6.0 | 0 |
| test_one_truth | ba75789d | **FAIL** rc=1 | 171 | 4.8 | 0 |

**test_one_truth** @ ba75789d (rc=1, 171 s)
```
  [FAIL] OT12 the line is his again, and a pop-up says what, why and for whom -- [[["tally_after_no"], "barrow", 0, "Find Wilkin in Hollowbone Barrow.", true], {  }]
TEST one_truth FAIL (1)
```
