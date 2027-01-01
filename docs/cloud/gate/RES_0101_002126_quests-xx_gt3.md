# Result 0101_002126_quests-xx_gt3 (FINAL, 00:47 UTC, by GT3)
- branch: claude/prod-quests-dungeons-trial7-p4 @ 62d874557; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_wagon_and_boy green on the join (62d874557).**

**test_db_barrow_e2e: 0 of 3, and not the barrow's fault.** The test answers the first card with "2", the old second answer; since QUESTS' first evening the card has one plaque, so it stays open and holds the hero still. One key in `_answer_the_road()` cures it; the same on claude/cloud-z-p4 (RES_0101_003909_quests-zz_gt3); GT3 runs the mended test in 0101_004628_quests-yc.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e | **red** | 149 | 4.5 | 2 |
| test_wagon_and_boy | PASS | 175 | 4.9 | 2 |

test_db_barrow_e2e:
```
  [FAIL] BE0 the road's first question is answered by its key, and he can go
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- , by keys(interrupted: ), keys(interrupted: )
  [FAIL] BE1 down in the barrow, and somebody sits in its hall
SUMMARY: 0/3 PASS, 3 FAIL
```
