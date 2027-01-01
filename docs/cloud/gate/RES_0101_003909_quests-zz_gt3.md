# Result 0101_003909_quests-zz_gt3 (part, 1 to come, 00:44 UTC, by GT3)
- branch: claude/cloud-z-p4 @ a171c94e6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_barrow.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**0 of 3, and none of it is the barrow's: the test does not get past the first card.** Read in the sources: since QUESTS' first evening joined (ea5f3dfbf1, in the tree with be69cf8a42) the card at the start is "one card to read ... with one plaque" (valley_orientation.gd, `_show_card`). `_answer_the_road()` in test_db_barrow_e2e.gd still presses "2", the old second answer ("I know these roads"), which the card does not have; it stays open, holds the hero still, and BE0 and both BE1 follow from that.

The cure is one key in the test: the card's one plaque ("1", or its accept key) instead of "2". **Until then nothing is said about the king on this tree**; on DUNGEONS' own 9b3883521 the same suite is 14 of 14 (RES_1231_233408_dungeons-t43-p4_gt3). The test on the trial (quests-xx, 62d874557) has the same line.

A copy of the test (not pushed) that answers with the card's own key, E, runs here next, so that the king is tried on this tree all the same.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_e2e | **red** | 160 | 4.6 | 0 |

test_db_barrow_e2e:
```
  [FAIL] BE0 the road's first question is answered by its key, and he can go
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- , by keys(interrupted: ), keys(interrupted: )
  [FAIL] BE1 down in the barrow, and somebody sits in its hall
SUMMARY: 0/3 PASS, 3 FAIL
```
