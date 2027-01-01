# Result 0101_040223_people-final3-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4-join @ bcfec17e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 04:07 UTC: test_trade_and_talk_small, test_talk_after_a_farewell, test_first_evening_hall, test_talk_scenes, test_followups, test_fallen_ruler_told.** What is not named here is free.

test_fallen_ruler_told FR04: the same row GT7 has on c21eafd4 and here; the newer c624268b (0101_045911_people-ready-p4) answers it, GT4 has it there. The other five are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_trade_and_talk_small | bcfec17e | pass | 183 | 4.8 | 0 |
| test_talk_after_a_farewell | bcfec17e | pass | 48 | 3.6 | 0 |
| test_first_evening_hall | bcfec17e | pass | 333 | 5.6 | 0 |
| test_talk_scenes | bcfec17e | pass | 173 | 6.5 | 0 |
| test_followups [--fixed-fps 60] | bcfec17e | pass | 66 | 5.7 | 0 |
| test_fallen_ruler_told | bcfec17e | **FAIL** rc=1 | 164 | 5.4 | 0 |

**test_fallen_ruler_told** @ bcfec17e (rc=1, 164 s)
```
CHECK FAIL FR04 while there is news the question stands there [4, 1]
TEST fallen_ruler_told FAIL (8 checks, 1 failed)
```
