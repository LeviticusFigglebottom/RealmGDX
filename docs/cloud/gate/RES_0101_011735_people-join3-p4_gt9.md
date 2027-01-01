# Result 0101_011735_people-join3-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4-join @ c12d109c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 01:22 UTC: test_first_evening_hall, test_orientation_live, test_talk_menu.** What is not named here is free.

**test_talk_menu: the same two planted MU10 rows as on 81029ceb** (0101_004159_people-join2-p4_gt9 says why); every row of the game is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_hall | c12d109c | pass | 253 | 5.6 | 0 |
| test_orientation_live | c12d109c | pass | 215 | 5.3 | 0 |
| test_talk_menu | c12d109c | **FAIL** rc=1 | 502 | 6.4 | 0 |

**test_talk_menu** @ c12d109c (rc=1, 502 s)
```
  [FAIL] MU10 :: planted: no rule, and MU1 and MU3 are red -- []
  [FAIL] MU10 :: planted: a question answered stands there again -- ["scene:row:accept", "scene:row:refuse", "scene:row:why", "farewell"]
TALK MENU: FAIL (39 checks, 2 failed; 116 talks, 1215 pages, 6 rows at most)
SUMMARY 0/0
```
