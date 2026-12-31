# Result 1231_201228_dungeons-t31-p4_gt3 (FINAL, 20:32 UTC, by GT3)
- branch: claude/prod-dungeons-trial32-p4 @ ab1db4b0a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE game out1n6 reader new won 10 of 10   [A1_dodge]
TABLE game out1n6 reader new won 10 of 10   [A2_dodge_tell0.5]
TABLE game out1n6 reader new won 7 of 10   [A3_dodge_tell0.35]
TABLE game out1n6 reader new won 0 of 10   [A4_dodge_tell0.2]
TABLE game out1n6 reader new won 8 of 10   [A5_dodge_tell0.5_one_press]
TABLE game out1n6 reader new won 4 of 10   [A6_dodge_tell0.35_one_press]
TABLE game out1n6 reader new won 0 of 10   [A7_dodge_tell0.2_one_press]
TABLE game out1n6 reader new won 10 of 10   [B1_dodge]
TABLE game out1n6 reader new won 10 of 10   [B2_dodge_tell0.5]
TABLE game out1n6 reader new won 6 of 10   [B3_dodge_tell0.35]
TABLE game out1n6 reader new won 3 of 10   [B4_dodge_tell0.2]
TABLE game out1n6 reader new won 10 of 10   [B5_dodge_tell0.5_one_press]
TABLE game out1n6 reader new won 5 of 10   [B6_dodge_tell0.35_one_press]
TABLE game out1n6 reader new won 0 of 10   [B7_dodge_tell0.2_one_press]
```

**Seven of the nine rows, both trees (A trial31, B the same with the held roll). Rows 8 and 9, the shield, are not run: GT4's answer to t33 has them, and t34 takes the place of what is left here, test_hoard_wakes too.**

| run | tree | won | different | s | hero left | king left | dodged | hit | guard broken | parried | blocked | lost to plain | heavy | sweep | his people |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1_dodge | A | 10 of 10 | 10 | 55 | 69 % | 0 % | 166 | 18 | 6 | 0 | 7 | 31 | 5 | 8 | 19 |
| 1_dodge | B | 10 of 10 | 10 | 44 | 78 % | 0 % | 128 | 14 | 4 | 1 | 8 | 26 | 1 | 6 | 17 |
| 2_dodge_tell0.5 | A | 10 of 10 | 10 | 42 | 56 % | 0 % | 82 | 44 | 1 | 1 | 1 | 62 | 21 | 1 | 57 |
| 2_dodge_tell0.5 | B | 10 of 10 | 10 | 38 | 55 % | 0 % | 72 | 47 | 1 | 0 | 0 | 67 | 17 | 4 | 46 |
| 3_dodge_tell0.35 | A | 7 of 10 | 10 | 41 | 38 % | 7 % | 56 | 65 | 1 | 0 | 1 | 85 | 28 | 8 | 69 |
| 3_dodge_tell0.35 | B | 6 of 10 | 10 | 41 | 30 % | 10 % | 56 | 67 | 2 | 0 | 1 | 87 | 31 | 12 | 70 |
| 4_dodge_tell0.2 | A | 0 of 10 | 10 | 42 | 0 % | 20 % | 35 | 88 | 0 | 0 | 1 | 108 | 51 | 11 | 79 |
| 4_dodge_tell0.2 | B | 3 of 10 | 10 | 42 | 8 % | 18 % | 37 | 88 | 0 | 0 | 1 | 106 | 51 | 11 | 74 |
| 5_dodge_tell0.5_one_press | A | 8 of 10 | 10 | 47 | 39 % | 2 % | 80 | 56 | 0 | 0 | 0 | 70 | 23 | 16 | 81 |
| 5_dodge_tell0.5_one_press | B | 10 of 10 | 10 | 43 | 51 % | 0 % | 76 | 48 | 0 | 0 | 0 | 60 | 23 | 9 | 73 |
| 6_dodge_tell0.35_one_press | A | 4 of 10 | 10 | 43 | 21 % | 12 % | 59 | 68 | 0 | 0 | 0 | 85 | 29 | 19 | 92 |
| 6_dodge_tell0.35_one_press | B | 5 of 10 | 10 | 43 | 25 % | 6 % | 62 | 60 | 0 | 0 | 0 | 76 | 23 | 14 | 87 |
| 7_dodge_tell0.2_one_press | A | 0 of 10 | 10 | 38 | 0 % | 27 % | 31 | 89 | 0 | 0 | 0 | 110 | 50 | 16 | 74 |
| 7_dodge_tell0.2_one_press | B | 0 of 10 | 10 | 40 | 0 % | 19 % | 30 | 89 | 0 | 0 | 0 | 108 | 51 | 16 | 75 |

(won to king left: per ten fights and mean; dodged to blocked: sums of the king's blows over ten fights; lost: health per fight)

- **The held roll helps a little, if at all, and changes no picture:** summed over the seven rows B wins 44 of 70, A 39 of 70; in row 3 it is B who wins one less. The largest steps are 0 to 3 of 10 (row 4) and 8 to 10 (row 5): with ten fights a row either can be chance.
- **One press costs the dodger more than the held roll gives back:** at 0.35 he wins 7 and 6 with as many presses as he likes, 4 and 5 with one.
- **What decides is the eye:** 10, 10, 6 to 7, 0 to 3 of 10 for all signs, 0.5, 0.35, 0.2.

**Every line, whole, of the runs that have ended:**

A1_dodge
```
DUEL game out1n6 reader new seed 7: WON 45 s king 0% hero 61% phase 2 kit 1 king's { "dodged": 10, "guard_break": 1, "hit": 3, "blocked": 1 } hurt by { "barrow_skeleton_1": 14.0, "king:sweep": 13.4, "king:": 54.7, "king:heavy": 2.6 } n { "barrow_skeleton_1": 4, "king:sweep": 1, "king:": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 64 s king 0% hero 82% phase 2 kit 1 king's { "dodged": 19, "hit": 2, "guard_break": 1, "blocked": 1 } hurt by { "king:": 34.8, "barrow_skeleton_1": 11.7, "king:sweep": 14.7, "king:heavy": 2.5 } n { "king:": 2, "barrow_skeleton_1": 3, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 55 s king 0% hero 80% phase 2 kit 2 king's { "dodged": 15, "hit": 4, "guard_break": 1 } hurt by { "king:": 68.7, "barrow_skeleton_1": 28.2, "king:sweep": 13.4 } n { "king:": 4, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: WON 69 s king 0% hero 64% phase 2 kit 0 king's { "dodged": 24, "guard_break": 1, "hit": 1 } hurt by { "barrow_skeleton_1": 3.9, "king:sweep": 14.7, "king:": 17.6 } n { "barrow_skeleton_1": 2, "king:sweep": 1, "king:": 1 }
DUEL game out1n6 reader new seed 4: WON 58 s king 0% hero 47% phase 2 kit 0 king's { "dodged": 18, "blocked": 2, "hit": 1 } hurt by { "barrow_skeleton_1": 28.0, "king:heavy": 5.0, "king:": 20.4 } n { "barrow_skeleton_1": 8, "king:heavy": 2, "king:": 1 }
DUEL game out1n6 reader new seed 5: WON 46 s king 0% hero 79% phase 2 kit 2 king's { "dodged": 12, "guard_break": 1, "hit": 3 } hurt by { "barrow_skeleton_1": 42.1, "king:sweep": 14.1, "king:": 54.8 } n { "barrow_skeleton_1": 7, "king:sweep": 1, "king:": 3 }
DUEL game out1n6 reader new seed 6: WON 56 s king 0% hero 61% phase 2 kit 1 king's { "dodged": 16, "guard_break": 1, "hit": 2, "blocked": 1 } hurt by { "barrow_skeleton_1": 20.1, "king:sweep": 14.0, "king:": 17.6, "king:heavy": 32.4 } n { "barrow_skeleton_1": 4, "king:sweep": 1, "king:": 1, "king:heavy": 2 }
DUEL game out1n6 reader new seed 8: WON 63 s king 0% hero 88% phase 2 kit 0 king's { "dodged": 22, "blocked": 1 } hurt by { "barrow_skeleton_1": 9.8, "king:heavy": 2.5 } n { "barrow_skeleton_1": 2, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 44 s king 0% hero 71% phase 2 kit 0 king's { "dodged": 15, "hit": 1 } hurt by { "barrow_skeleton_1": 12.0, "king:": 17.6 } n { "barrow_skeleton_1": 3, "king:": 1 }
DUEL game out1n6 reader new seed 10: WON 50 s king 0% hero 54% phase 2 kit 0 king's { "dodged": 15, "blocked": 1, "hit": 1 } hurt by { "barrow_skeleton_1": 23.5, "king:heavy": 2.5, "king:": 20.3 } n { "barrow_skeleton_1": 6, "king:heavy": 1, "king:": 1 }
TABLE game out1n6 reader new won 10 of 10
```

A2_dodge_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 45 s king 0% hero 47% phase 2 kit 4 king's { "hit": 6, "dodged": 9 } hurt by { "king:": 81.4, "barrow_skeleton_1": 72.4, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 9, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 82% phase 2 kit 2 king's { "hit": 4, "dodged": 6, "blocked": 1 } hurt by { "king:": 44.9, "king:heavy": 31.2, "barrow_skeleton_1": 8.0, "barrow_skeleton_2": 24.2 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 35 s king 0% hero 48% phase 2 kit 1 king's { "hit": 4, "dodged": 8 } hurt by { "king:": 69.7, "barrow_skeleton_1": 27.4 } n { "king:": 4, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 3: WON 37 s king 0% hero 56% phase 2 kit 4 king's { "dodged": 5, "hit": 6, "guard_break": 1 } hurt by { "king:": 81.4, "king:heavy": 27.3, "barrow_skeleton_1": 51.2, "king:sweep": 14.7 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 7, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 63% phase 2 kit 2 king's { "dodged": 7, "hit": 5 } hurt by { "king:": 86.4, "barrow_skeleton_1": 41.4 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 44 s king 0% hero 62% phase 2 kit 1 king's { "dodged": 9, "hit": 2, "parried": 1 } hurt by { "king:": 32.9, "barrow_skeleton_1": 50.4 } n { "king:": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 6: WON 45 s king 0% hero 55% phase 2 kit 3 king's { "hit": 4, "dodged": 9 } hurt by { "king:": 47.8, "king:heavy": 27.3, "barrow_skeleton_1": 80.8 } n { "king:": 3, "king:heavy": 1, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 8: WON 54 s king 0% hero 21% phase 2 kit 5 king's { "dodged": 9, "hit": 6 } hurt by { "barrow_skeleton_1": 96.7, "king:": 73.2, "king:heavy": 60.0 } n { "barrow_skeleton_1": 12, "king:": 4, "king:heavy": 2 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 71% phase 2 kit 1 king's { "hit": 2, "dodged": 12 } hurt by { "king:": 35.0, "barrow_skeleton_1": 39.7 } n { "king:": 2, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 10: WON 43 s king 0% hero 57% phase 2 kit 4 king's { "hit": 5, "dodged": 8 } hurt by { "king:": 65.2, "barrow_skeleton_1": 23.4, "barrow_skeleton_2": 55.8, "king:heavy": 29.7 } n { "king:": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 7, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```

A3_dodge_tell0.35
```
DUEL game out1n6 reader new seed 7: dead 39 s king 24% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 79.6, "king:heavy": 57.9, "barrow_skeleton_1": 90.1, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 43 s king 0% hero 56% phase 2 kit 3 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 62.0, "king:heavy": 28.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 48.1 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 2: WON 44 s king 0% hero 56% phase 2 kit 5 king's { "hit": 7, "dodged": 5, "blocked": 1 } hurt by { "king:": 98.2, "king:sweep": 22.4, "barrow_skeleton_1": 74.0 } n { "king:": 7, "king:sweep": 1, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 3: dead 34 s king 29% hero 0% phase 2 kit 5 king's { "dodged": 2, "hit": 9, "guard_break": 1 } hurt by { "king:": 99.1, "king:heavy": 83.2, "barrow_skeleton_1": 53.0, "king:sweep": 14.7 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 7, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 63% phase 2 kit 2 king's { "dodged": 7, "hit": 5 } hurt by { "king:": 86.4, "barrow_skeleton_1": 41.4 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 82% phase 2 kit 2 king's { "dodged": 10, "hit": 3, "missed": 1 } hurt by { "king:": 30.9, "king:heavy": 30.0, "barrow_skeleton_1": 16.2, "barrow_skeleton_2": 31.9 } n { "king:": 2, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: dead 43 s king 19% hero 0% phase 2 kit 5 king's { "hit": 9, "dodged": 4 } hurt by { "king:": 114.8, "king:heavy": 53.8, "barrow_skeleton_1": 7.9, "barrow_skeleton_2": 73.8 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 9 }
DUEL game out1n6 reader new seed 8: WON 48 s king 0% hero 51% phase 2 kit 5 king's { "hit": 6, "dodged": 6 } hurt by { "king:": 96.4, "barrow_skeleton_1": 103.1 } n { "king:": 6, "barrow_skeleton_1": 13 }
DUEL game out1n6 reader new seed 9: WON 34 s king 0% hero 53% phase 2 kit 2 king's { "hit": 6, "dodged": 5 } hurt by { "king:": 83.5, "barrow_skeleton_1": 31.8, "king:sweep": 22.4 } n { "king:": 5, "barrow_skeleton_1": 4, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 47 s king 0% hero 15% phase 2 kit 5 king's { "hit": 7, "dodged": 6 } hurt by { "king:": 102.9, "barrow_skeleton_1": 23.4, "king:heavy": 29.7, "barrow_skeleton_2": 79.8 } n { "king:": 6, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 10 }
TABLE game out1n6 reader new won 7 of 10
```

A4_dodge_tell0.2
```
DUEL game out1n6 reader new seed 7: dead 33 s king 30% hero 0% phase 2 kit 5 king's { "hit": 12, "missed": 1, "dodged": 1 } hurt by { "king:": 143.1, "king:heavy": 84.8, "barrow_skeleton_1": 16.1, "barrow_skeleton_2": 6.0 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 1: dead 39 s king 34% hero 0% phase 1 kit 5 king's { "hit": 11, "dodged": 3 } hurt by { "king:": 131.2, "king:heavy": 83.2, "barrow_skeleton_1": 15.8, "barrow_skeleton_2": 19.7 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: dead 46 s king 11% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 3, "blocked": 1 } hurt by { "king:": 113.8, "king:sweep": 22.4, "barrow_skeleton_1": 113.8 } n { "king:": 8, "king:sweep": 1, "barrow_skeleton_1": 15 }
DUEL game out1n6 reader new seed 3: dead 48 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 4, "hit": 9, "missed": 1 } hurt by { "king:": 99.6, "king:heavy": 53.2, "barrow_skeleton_1": 7.8, "king:sweep": 23.0, "barrow_skeleton_2": 66.3 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 1, "king:sweep": 1, "barrow_skeleton_2": 9 }
DUEL game out1n6 reader new seed 4: dead 40 s king 19% hero 0% phase 2 kit 5 king's { "dodged": 4, "hit": 9, "downed": 1 } hurt by { "king:heavy": 85.3, "king:": 116.8, "barrow_skeleton_1": 7.6, "barrow_skeleton_2": 40.3 } n { "king:heavy": 3, "king:": 7, "barrow_skeleton_1": 1, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 5: dead 51 s king 6% hero 0% phase 2 kit 5 king's { "dodged": 6, "hit": 6 } hurt by { "king:": 83.0, "barrow_skeleton_1": 23.5, "king:heavy": 30.0, "barrow_skeleton_2": 113.7 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 14 }
DUEL game out1n6 reader new seed 6: dead 43 s king 11% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 4 } hurt by { "king:": 62.3, "king:heavy": 57.3, "barrow_skeleton_1": 107.0, "king:sweep": 23.3 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 13, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: dead 46 s king 9% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 5 } hurt by { "king:": 116.4, "barrow_skeleton_1": 103.7, "king:heavy": 30.0 } n { "king:": 7, "barrow_skeleton_1": 13, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: dead 40 s king 17% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 2 } hurt by { "king:": 98.8, "king:heavy": 30.0, "barrow_skeleton_1": 98.9, "king:sweep": 22.4 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 12, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 37 s king 40% hero 0% phase 1 kit 5 king's { "hit": 10, "dodged": 3 } hurt by { "king:": 114.2, "barrow_skeleton_1": 23.6, "king:heavy": 60.0, "king:sweep": 23.7, "barrow_skeleton_2": 28.8 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_2": 4 }
TABLE game out1n6 reader new won 0 of 10
```

A5_dodge_tell0.5_one_press
```
DUEL game out1n6 reader new seed 7: WON 48 s king 0% hero 54% phase 2 kit 5 king's { "hit": 5, "dodged": 9 } hurt by { "king:": 47.8, "barrow_skeleton_1": 96.2, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 3, "barrow_skeleton_1": 12, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 45 s king 0% hero 50% phase 2 kit 2 king's { "hit": 6, "dodged": 10 } hurt by { "king:": 83.6, "barrow_skeleton_1": 32.5, "king:sweep": 24.4 } n { "king:": 5, "barrow_skeleton_1": 4, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: WON 47 s king 0% hero 49% phase 2 kit 5 king's { "hit": 6, "dodged": 6 } hurt by { "king:": 82.1, "barrow_skeleton_1": 96.7, "king:sweep": 22.4 } n { "king:": 5, "barrow_skeleton_1": 12, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: WON 47 s king 0% hero 39% phase 2 kit 5 king's { "dodged": 9, "hit": 7 } hurt by { "king:": 86.3, "barrow_skeleton_1": 71.1, "king:sweep": 24.4, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 9, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 4: WON 41 s king 0% hero 50% phase 2 kit 3 king's { "dodged": 5, "hit": 5 } hurt by { "king:": 66.7, "barrow_skeleton_1": 71.5, "king:sweep": 22.4 } n { "king:": 4, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: WON 42 s king 0% hero 46% phase 2 kit 2 king's { "dodged": 8, "hit": 5 } hurt by { "king:heavy": 26.0, "barrow_skeleton_1": 40.4, "king:": 55.0, "king:sweep": 23.5 } n { "king:heavy": 1, "barrow_skeleton_1": 5, "king:": 3, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 50 s king 9% hero 0% phase 2 kit 5 king's { "hit": 6, "dodged": 7, "downed": 1 } hurt by { "king:": 71.3, "king:heavy": 57.0, "barrow_skeleton_1": 121.7 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 15 }
DUEL game out1n6 reader new seed 8: WON 53 s king 0% hero 53% phase 2 kit 5 king's { "dodged": 12, "hit": 3 } hurt by { "barrow_skeleton_1": 127.8, "king:sweep": 22.4, "king:": 17.3, "king:heavy": 30.0 } n { "barrow_skeleton_1": 16, "king:sweep": 1, "king:": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 46% phase 2 kit 2 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 66.1, "king:heavy": 30.0, "barrow_skeleton_1": 48.6 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 10: dead 52 s king 12% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 7 } hurt by { "king:": 120.3, "barrow_skeleton_1": 23.6, "king:heavy": 30.0, "barrow_skeleton_2": 76.4 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 10 }
TABLE game out1n6 reader new won 8 of 10
```

A6_dodge_tell0.35_one_press
```
DUEL game out1n6 reader new seed 7: dead 40 s king 20% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 82.3, "king:heavy": 57.9, "barrow_skeleton_1": 87.4, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 45 s king 0% hero 52% phase 2 kit 5 king's { "hit": 7, "dodged": 6 } hurt by { "king:": 101.2, "barrow_skeleton_1": 72.6, "king:sweep": 24.4 } n { "king:": 6, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: dead 46 s king 17% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 6, "downed": 1 } hurt by { "king:": 92.6, "barrow_skeleton_1": 104.9, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 6, "barrow_skeleton_1": 13, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 40 s king 0% hero 55% phase 2 kit 4 king's { "dodged": 7, "hit": 6 } hurt by { "king:": 87.2, "barrow_skeleton_1": 63.9, "king:sweep": 24.4 } n { "king:": 5, "barrow_skeleton_1": 8, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 40 s king 0% hero 56% phase 2 kit 3 king's { "dodged": 6, "hit": 5 } hurt by { "king:": 82.2, "barrow_skeleton_1": 72.3 } n { "king:": 5, "barrow_skeleton_1": 9 }
DUEL game out1n6 reader new seed 5: dead 46 s king 9% hero 0% phase 2 kit 5 king's { "dodged": 7, "hit": 8 } hurt by { "king:heavy": 26.0, "king:": 104.0, "barrow_skeleton_1": 96.4, "king:sweep": 23.5 } n { "king:heavy": 1, "king:": 6, "barrow_skeleton_1": 13, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 43 s king 34% hero 0% phase 1 kit 5 king's { "hit": 7, "dodged": 5 } hurt by { "king:": 82.3, "king:heavy": 57.0, "barrow_skeleton_1": 110.7 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 14 }
DUEL game out1n6 reader new seed 8: WON 49 s king 0% hero 43% phase 2 kit 5 king's { "hit": 5, "dodged": 9 } hurt by { "king:": 51.6, "barrow_skeleton_1": 104.0, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 3, "barrow_skeleton_1": 13, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: dead 35 s king 27% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 81.3, "king:heavy": 60.0, "barrow_skeleton_1": 86.5, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 48 s king 12% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 5 } hurt by { "king:": 81.7, "king:heavy": 26.8, "barrow_skeleton_1": 118.0, "king:sweep": 23.5 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 15, "king:sweep": 1 }
TABLE game out1n6 reader new won 4 of 10
```

A7_dodge_tell0.2_one_press
```
DUEL game out1n6 reader new seed 7: dead 37 s king 28% hero 0% phase 2 kit 5 king's { "hit": 12, "missed": 1, "dodged": 1, "downed": 1 } hurt by { "king:": 161.2, "king:heavy": 65.1, "barrow_skeleton_1": 7.9, "barrow_skeleton_2": 15.8 } n { "king:": 10, "king:heavy": 3, "barrow_skeleton_1": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 1: dead 40 s king 30% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 79.8, "king:heavy": 53.2, "barrow_skeleton_1": 92.3, "king:sweep": 24.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: dead 37 s king 41% hero 0% phase 1 kit 5 king's { "hit": 9, "dodged": 3 } hurt by { "king:": 112.0, "king:heavy": 57.4, "barrow_skeleton_1": 80.7 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 9 }
DUEL game out1n6 reader new seed 3: dead 38 s king 24% hero 0% phase 2 kit 5 king's { "dodged": 3, "hit": 9 } hurt by { "king:heavy": 57.3, "king:": 99.5, "barrow_skeleton_1": 68.8, "king:sweep": 24.4 } n { "king:heavy": 2, "king:": 6, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: dead 40 s king 12% hero 0% phase 2 kit 5 king's { "dodged": 3, "hit": 10 } hurt by { "king:": 133.4, "king:heavy": 30.0, "barrow_skeleton_1": 64.3, "king:sweep": 22.4 } n { "king:": 8, "king:heavy": 1, "barrow_skeleton_1": 8, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: dead 36 s king 34% hero 0% phase 1 kit 5 king's { "dodged": 4, "hit": 8, "downed": 1 } hurt by { "king:heavy": 55.5, "king:": 96.3, "barrow_skeleton_1": 74.8, "king:sweep": 23.5 } n { "king:heavy": 2, "king:": 6, "barrow_skeleton_1": 8, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 36 s king 34% hero 0% phase 1 kit 5 king's { "hit": 9, "dodged": 3 } hurt by { "king:": 97.8, "king:heavy": 57.0, "barrow_skeleton_1": 71.9, "king:sweep": 23.3 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: dead 40 s king 20% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4, "downed": 1 } hurt by { "king:": 95.4, "king:heavy": 60.0, "barrow_skeleton_1": 72.3, "king:sweep": 22.4 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 9: dead 31 s king 41% hero 0% phase 1 kit 5 king's { "hit": 9, "dodged": 2, "downed": 1 } hurt by { "king:": 124.5, "king:heavy": 38.4, "barrow_skeleton_1": 64.9, "king:sweep": 22.4 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 8, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 46 s king 4% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 4 } hurt by { "king:": 96.4, "king:heavy": 26.8, "barrow_skeleton_1": 127.0 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 16 }
TABLE game out1n6 reader new won 0 of 10
```

B1_dodge
```
DUEL game out1n6 reader new seed 7: WON 48 s king 0% hero 74% phase 2 kit 1 king's { "dodged": 12, "blocked": 2, "guard_break": 1, "hit": 2 } hurt by { "king:": 38.8, "king:sweep": 13.7, "king:heavy": 2.5, "barrow_skeleton_1": 16.3 } n { "king:": 3, "king:sweep": 1, "king:heavy": 1, "barrow_skeleton_1": 2 }
DUEL game out1n6 reader new seed 1: WON 44 s king 0% hero 82% phase 2 kit 1 king's { "dodged": 12, "guard_break": 1, "hit": 2, "blocked": 1 } hurt by { "king:sweep": 13.4, "king:": 37.1, "king:heavy": 2.6, "barrow_skeleton_1": 10.4 } n { "king:sweep": 1, "king:": 2, "king:heavy": 1, "barrow_skeleton_1": 2 }
DUEL game out1n6 reader new seed 2: WON 44 s king 0% hero 78% phase 2 kit 2 king's { "dodged": 9, "hit": 4, "guard_break": 1, "parried": 1 } hurt by { "king:": 69.2, "barrow_skeleton_1": 30.3, "king:sweep": 13.4 } n { "king:": 4, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: WON 46 s king 0% hero 68% phase 2 kit 0 king's { "dodged": 14, "blocked": 1, "hit": 1 } hurt by { "king:": 18.5, "barrow_skeleton_1": 14.2 } n { "king:": 2, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 4: WON 43 s king 0% hero 82% phase 2 kit 0 king's { "dodged": 13, "blocked": 1 } hurt by { "barrow_skeleton_1": 15.9, "king:heavy": 2.5 } n { "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 52 s king 0% hero 76% phase 2 kit 1 king's { "dodged": 17, "hit": 2 } hurt by { "king:": 37.5, "barrow_skeleton_1": 32.1 } n { "king:": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 6: WON 43 s king 0% hero 75% phase 2 kit 1 king's { "dodged": 11, "blocked": 1, "guard_break": 1, "hit": 2 } hurt by { "king:": 38.3, "king:sweep": 14.7, "barrow_skeleton_1": 17.9 } n { "king:": 3, "king:sweep": 1, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 8: WON 47 s king 0% hero 75% phase 2 kit 0 king's { "dodged": 14, "blocked": 2 } hurt by { "barrow_skeleton_1": 20.3, "king:heavy": 5.0 } n { "barrow_skeleton_1": 4, "king:heavy": 2 }
DUEL game out1n6 reader new seed 9: WON 39 s king 0% hero 97% phase 2 kit 0 king's { "dodged": 14 } hurt by { "barrow_skeleton_1": 3.8 } n { "barrow_skeleton_1": 2 }
DUEL game out1n6 reader new seed 10: WON 36 s king 0% hero 74% phase 2 kit 0 king's { "dodged": 12, "hit": 1 } hurt by { "barrow_skeleton_1": 8.2, "king:": 18.7 } n { "barrow_skeleton_1": 1, "king:": 1 }
TABLE game out1n6 reader new won 10 of 10
```

B2_dodge_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 36 s king 0% hero 55% phase 2 kit 2 king's { "hit": 6, "dodged": 7 } hurt by { "king:": 81.1, "barrow_skeleton_1": 24.2, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 33 s king 0% hero 57% phase 2 kit 3 king's { "hit": 7, "dodged": 4 } hurt by { "king:": 100.6, "king:heavy": 28.8, "barrow_skeleton_1": 8.0, "barrow_skeleton_2": 16.0 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 2: WON 42 s king 0% hero 52% phase 2 kit 3 king's { "hit": 4, "dodged": 8 } hurt by { "king:": 47.5, "barrow_skeleton_1": 81.1, "king:heavy": 30.0 } n { "king:": 3, "barrow_skeleton_1": 11, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 44 s king 0% hero 47% phase 2 kit 4 king's { "dodged": 8, "hit": 7, "guard_break": 1 } hurt by { "king:": 101.0, "king:heavy": 27.3, "barrow_skeleton_1": 40.5, "king:sweep": 14.7 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 35 s king 0% hero 57% phase 2 kit 1 king's { "dodged": 8, "hit": 3 } hurt by { "king:": 46.9, "barrow_skeleton_1": 42.0 } n { "king:": 3, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 38 s king 0% hero 50% phase 2 kit 1 king's { "dodged": 9, "hit": 4 } hurt by { "king:": 71.4, "barrow_skeleton_1": 23.7 } n { "king:": 4, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 6: WON 34 s king 0% hero 48% phase 2 kit 3 king's { "hit": 7, "dodged": 3 } hurt by { "king:": 103.3, "king:heavy": 27.3, "barrow_skeleton_1": 32.1 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 8: WON 38 s king 0% hero 81% phase 2 kit 2 king's { "dodged": 8, "hit": 3 } hurt by { "king:sweep": 23.2, "king:": 37.3, "barrow_skeleton_1": 49.2 } n { "king:sweep": 1, "king:": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 9: WON 33 s king 0% hero 46% phase 2 kit 0 king's { "hit": 1, "dodged": 9 } hurt by { "king:": 15.2, "barrow_skeleton_1": 39.6 } n { "king:": 1, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 10: WON 47 s king 0% hero 53% phase 2 kit 5 king's { "hit": 5, "dodged": 8 } hurt by { "king:": 65.2, "barrow_skeleton_1": 23.4, "barrow_skeleton_2": 79.6, "king:heavy": 29.7 } n { "king:": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 10, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```

B3_dodge_tell0.35
```
DUEL game out1n6 reader new seed 7: dead 37 s king 22% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 3, "guard_break": 1 } hurt by { "king:": 99.6, "king:heavy": 57.9, "barrow_skeleton_1": 79.2, "king:sweep": 13.4 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 43 s king 0% hero 56% phase 2 kit 3 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 62.0, "king:heavy": 28.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 48.1 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 2: dead 45 s king 4% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 6, "blocked": 1, "downed": 1 } hurt by { "king:": 112.7, "king:sweep": 46.5, "barrow_skeleton_1": 91.0 } n { "king:": 8, "king:sweep": 2, "barrow_skeleton_1": 12 }
DUEL game out1n6 reader new seed 3: dead 34 s king 43% hero 0% phase 1 kit 5 king's { "dodged": 2, "hit": 9, "guard_break": 1 } hurt by { "king:": 99.1, "king:heavy": 83.2, "barrow_skeleton_1": 53.0, "king:sweep": 14.7 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 7, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: WON 36 s king 0% hero 77% phase 2 kit 2 king's { "dodged": 7, "hit": 4 } hurt by { "king:": 66.8, "barrow_skeleton_1": 47.2 } n { "king:": 4, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 45 s king 0% hero 52% phase 2 kit 3 king's { "dodged": 9, "hit": 5, "missed": 1 } hurt by { "king:": 50.2, "king:heavy": 60.0, "barrow_skeleton_1": 16.2, "barrow_skeleton_2": 32.2 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: dead 40 s king 27% hero 0% phase 2 kit 5 king's { "hit": 10, "dodged": 5 } hurt by { "king:": 116.9, "king:heavy": 53.8, "barrow_skeleton_1": 16.0, "barrow_skeleton_2": 40.9, "king:sweep": 22.5 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: WON 42 s king 0% hero 55% phase 2 kit 4 king's { "hit": 6, "dodged": 5 } hurt by { "king:": 96.4, "barrow_skeleton_1": 79.4 } n { "king:": 6, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 53% phase 2 kit 3 king's { "hit": 5, "dodged": 6 } hurt by { "king:": 63.9, "barrow_skeleton_1": 71.6, "king:sweep": 22.4 } n { "king:": 4, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 50 s king 0% hero 7% phase 2 kit 5 king's { "hit": 7, "dodged": 6 } hurt by { "king:": 102.9, "barrow_skeleton_1": 23.4, "king:heavy": 29.7, "barrow_skeleton_2": 87.5 } n { "king:": 6, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 11 }
TABLE game out1n6 reader new won 6 of 10
```

B4_dodge_tell0.2
```
DUEL game out1n6 reader new seed 7: dead 33 s king 30% hero 0% phase 2 kit 5 king's { "hit": 12, "missed": 1, "dodged": 1 } hurt by { "king:": 143.1, "king:heavy": 84.8, "barrow_skeleton_1": 16.1, "barrow_skeleton_2": 6.0 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 1: dead 42 s king 24% hero 0% phase 2 kit 5 king's { "hit": 10, "dodged": 3 } hurt by { "king:": 113.4, "king:heavy": 83.2, "barrow_skeleton_1": 15.8, "barrow_skeleton_2": 37.5 } n { "king:": 7, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 2: dead 36 s king 26% hero 0% phase 2 kit 5 king's { "hit": 11, "dodged": 2, "blocked": 1 } hurt by { "king:": 148.4, "king:sweep": 22.4, "barrow_skeleton_1": 49.4, "king:heavy": 30.0 } n { "king:": 10, "king:sweep": 1, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: dead 48 s king 16% hero 0% phase 2 kit 5 king's { "dodged": 4, "hit": 9, "missed": 1 } hurt by { "king:": 99.6, "king:heavy": 53.2, "barrow_skeleton_1": 7.8, "king:sweep": 23.0, "barrow_skeleton_2": 66.3 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 1, "king:sweep": 1, "barrow_skeleton_2": 9 }
DUEL game out1n6 reader new seed 4: WON 52 s king 0% hero 5% phase 2 kit 5 king's { "dodged": 7, "hit": 7 } hurt by { "king:heavy": 85.3, "king:": 65.0, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 80.1 } n { "king:heavy": 3, "king:": 4, "barrow_skeleton_1": 2, "barrow_skeleton_2": 10 }
DUEL game out1n6 reader new seed 5: WON 51 s king 0% hero 18% phase 2 kit 5 king's { "dodged": 6, "hit": 6 } hurt by { "king:": 83.0, "barrow_skeleton_1": 23.5, "king:heavy": 30.0, "barrow_skeleton_2": 95.9 } n { "king:": 5, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 12 }
DUEL game out1n6 reader new seed 6: dead 37 s king 22% hero 0% phase 2 kit 5 king's { "hit": 9, "dodged": 3 } hurt by { "king:": 97.8, "king:heavy": 57.0, "barrow_skeleton_1": 72.0, "king:sweep": 23.3 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 10, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: WON 46 s king 0% hero 52% phase 2 kit 5 king's { "hit": 6, "dodged": 6 } hurt by { "king:": 96.1, "barrow_skeleton_1": 102.4 } n { "king:": 6, "barrow_skeleton_1": 13 }
DUEL game out1n6 reader new seed 9: dead 40 s king 17% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 2 } hurt by { "king:": 98.8, "king:heavy": 30.0, "barrow_skeleton_1": 98.9, "king:sweep": 22.4 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 12, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 37 s king 40% hero 0% phase 1 kit 5 king's { "hit": 10, "dodged": 3 } hurt by { "king:": 114.2, "barrow_skeleton_1": 23.6, "king:heavy": 60.0, "king:sweep": 23.7, "barrow_skeleton_2": 28.8 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_2": 4 }
TABLE game out1n6 reader new won 3 of 10
```

B5_dodge_tell0.5_one_press
```
DUEL game out1n6 reader new seed 7: WON 45 s king 0% hero 50% phase 2 kit 4 king's { "hit": 5, "dodged": 8 } hurt by { "king:": 47.8, "barrow_skeleton_1": 80.3, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 3, "barrow_skeleton_1": 10, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 45 s king 0% hero 47% phase 2 kit 4 king's { "hit": 6, "dodged": 8 } hurt by { "king:": 64.5, "barrow_skeleton_1": 64.9, "king:sweep": 24.4, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 8, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 39 s king 0% hero 53% phase 2 kit 2 king's { "hit": 5, "dodged": 6 } hurt by { "king:": 67.1, "barrow_skeleton_1": 48.3, "king:sweep": 22.4 } n { "king:": 4, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 3: WON 40 s king 0% hero 47% phase 2 kit 3 king's { "dodged": 8, "hit": 5 } hurt by { "king:": 91.6, "barrow_skeleton_1": 72.3 } n { "king:": 5, "barrow_skeleton_1": 9 }
DUEL game out1n6 reader new seed 4: WON 41 s king 0% hero 68% phase 2 kit 2 king's { "dodged": 7, "hit": 4 } hurt by { "king:": 67.0, "barrow_skeleton_1": 55.4 } n { "king:": 4, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 5: WON 39 s king 0% hero 74% phase 2 kit 2 king's { "dodged": 10, "hit": 2 } hurt by { "king:heavy": 26.0, "barrow_skeleton_1": 73.0, "king:": 17.8 } n { "king:heavy": 1, "barrow_skeleton_1": 9, "king:": 1 }
DUEL game out1n6 reader new seed 6: WON 49 s king 0% hero 2% phase 2 kit 5 king's { "hit": 7, "dodged": 6 } hurt by { "king:": 81.0, "king:heavy": 57.0, "barrow_skeleton_1": 110.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 14 }
DUEL game out1n6 reader new seed 8: WON 46 s king 0% hero 56% phase 2 kit 4 king's { "dodged": 8, "hit": 4 } hurt by { "king:": 33.5, "king:sweep": 23.2, "barrow_skeleton_1": 87.6, "king:heavy": 30.0 } n { "king:": 2, "king:sweep": 1, "barrow_skeleton_1": 11, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 56% phase 2 kit 3 king's { "hit": 5, "dodged": 6 } hurt by { "king:": 68.7, "king:heavy": 30.0, "barrow_skeleton_1": 55.8 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 10: WON 48 s king 0% hero 56% phase 2 kit 4 king's { "hit": 5, "dodged": 9 } hurt by { "king:": 65.0, "king:heavy": 30.0, "barrow_skeleton_1": 15.7, "barrow_skeleton_2": 64.2 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 8 }
TABLE game out1n6 reader new won 10 of 10
```

B6_dodge_tell0.35_one_press
```
DUEL game out1n6 reader new seed 7: WON 41 s king 0% hero 58% phase 2 kit 3 king's { "hit": 4, "dodged": 7 } hurt by { "king:": 45.4, "king:heavy": 27.9, "barrow_skeleton_1": 79.6 } n { "king:": 3, "king:heavy": 1, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 1: WON 39 s king 0% hero 55% phase 2 kit 2 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 62.1, "barrow_skeleton_1": 48.6, "king:sweep": 24.4 } n { "king:": 4, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: dead 48 s king 24% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 7, "downed": 1 } hurt by { "king:": 82.1, "barrow_skeleton_1": 112.4, "king:sweep": 22.4, "king:heavy": 33.1 } n { "king:": 5, "barrow_skeleton_1": 14, "king:sweep": 1, "king:heavy": 2 }
DUEL game out1n6 reader new seed 3: WON 40 s king 0% hero 47% phase 2 kit 3 king's { "dodged": 8, "hit": 5 } hurt by { "king:": 91.6, "barrow_skeleton_1": 72.3 } n { "king:": 5, "barrow_skeleton_1": 9 }
DUEL game out1n6 reader new seed 4: WON 34 s king 0% hero 51% phase 2 kit 1 king's { "dodged": 6, "hit": 4 } hurt by { "king:": 62.3, "barrow_skeleton_1": 32.0 } n { "king:": 4, "barrow_skeleton_1": 4 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 43% phase 2 kit 5 king's { "dodged": 5, "hit": 7 } hurt by { "king:heavy": 26.0, "king:": 85.3, "barrow_skeleton_1": 72.4, "king:sweep": 23.5 } n { "king:heavy": 1, "king:": 5, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 48 s king 4% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 5 } hurt by { "king:": 98.9, "king:heavy": 27.3, "barrow_skeleton_1": 123.8 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 16 }
DUEL game out1n6 reader new seed 8: dead 53 s king 1% hero 0% phase 2 kit 5 king's { "hit": 6, "dodged": 8 } hurt by { "king:": 68.9, "barrow_skeleton_1": 129.0, "king:sweep": 22.4, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 17, "king:sweep": 1, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: dead 36 s king 23% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 81.3, "king:heavy": 60.0, "barrow_skeleton_1": 86.5, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 48 s king 8% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 5 } hurt by { "king:": 81.7, "king:heavy": 26.8, "barrow_skeleton_1": 118.0, "king:sweep": 23.5 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 15, "king:sweep": 1 }
TABLE game out1n6 reader new won 5 of 10
```

B7_dodge_tell0.2_one_press
```
DUEL game out1n6 reader new seed 7: dead 34 s king 36% hero 0% phase 1 kit 5 king's { "hit": 12, "missed": 1, "dodged": 1 } hurt by { "king:": 143.4, "king:heavy": 85.1, "barrow_skeleton_1": 16.0, "barrow_skeleton_2": 5.6 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 1: dead 42 s king 28% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 79.8, "king:heavy": 53.2, "barrow_skeleton_1": 92.3, "king:sweep": 24.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 2: dead 40 s king 25% hero 0% phase 2 kit 5 king's { "hit": 9, "dodged": 3 } hurt by { "king:": 112.0, "king:heavy": 57.4, "barrow_skeleton_1": 80.6 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 3: dead 39 s king 28% hero 0% phase 2 kit 5 king's { "dodged": 3, "hit": 9 } hurt by { "king:heavy": 57.3, "king:": 99.5, "barrow_skeleton_1": 68.8, "king:sweep": 24.4 } n { "king:heavy": 2, "king:": 6, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 4: dead 40 s king 8% hero 0% phase 2 kit 5 king's { "dodged": 3, "hit": 10 } hurt by { "king:": 133.4, "king:heavy": 30.0, "barrow_skeleton_1": 64.3, "king:sweep": 22.4 } n { "king:": 8, "king:heavy": 1, "barrow_skeleton_1": 8, "king:sweep": 1 }
DUEL game out1n6 reader new seed 5: dead 40 s king 10% hero 0% phase 2 kit 5 king's { "dodged": 4, "hit": 9 } hurt by { "king:heavy": 55.5, "king:": 101.3, "barrow_skeleton_1": 69.8, "king:sweep": 23.5 } n { "king:heavy": 2, "king:": 6, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 6: dead 45 s king 2% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 2 } hurt by { "king:": 98.9, "king:heavy": 27.3, "barrow_skeleton_1": 100.4, "king:sweep": 23.3 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 13, "king:sweep": 1 }
DUEL game out1n6 reader new seed 8: dead 40 s king 16% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4, "downed": 1 } hurt by { "king:": 95.4, "king:heavy": 60.0, "barrow_skeleton_1": 72.3, "king:sweep": 22.4 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 9, "king:sweep": 1 }
DUEL game out1n6 reader new seed 9: dead 31 s king 33% hero 0% phase 1 kit 5 king's { "hit": 9, "dodged": 2, "downed": 1 } hurt by { "king:": 124.5, "king:heavy": 54.4, "barrow_skeleton_1": 48.9, "king:sweep": 22.4 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 6, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: dead 47 s king 4% hero 0% phase 2 kit 5 king's { "hit": 7, "dodged": 4 } hurt by { "king:": 96.4, "king:heavy": 26.8, "barrow_skeleton_1": 127.0 } n { "king:": 6, "king:heavy": 1, "barrow_skeleton_1": 16 }
TABLE game out1n6 reader new won 0 of 10
```

14 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| A1_dodge | PASS | 74 | 3.7 | 1 |
| A2_dodge_tell0.5 | PASS | 71 | 3.7 | 1 |
| A3_dodge_tell0.35 | PASS | 72 | 3.7 | 2 |
| A4_dodge_tell0.2 | PASS | 70 | 3.7 | 2 |
| A5_dodge_tell0.5_one_press | PASS | 72 | 3.7 | 1 |
| A6_dodge_tell0.35_one_press | PASS | 71 | 3.7 | 2 |
| A7_dodge_tell0.2_one_press | PASS | 65 | 3.7 | 2 |
| B1_dodge | PASS | 72 | 3.8 | 2 |
| B2_dodge_tell0.5 | PASS | 74 | 3.8 | 2 |
| B3_dodge_tell0.35 | PASS | 71 | 3.8 | 2 |
| B4_dodge_tell0.2 | PASS | 71 | 3.8 | 2 |
| B5_dodge_tell0.5_one_press | PASS | 70 | 3.8 | 2 |
| B6_dodge_tell0.35_one_press | PASS | 71 | 3.8 | 2 |
| B7_dodge_tell0.2_one_press | PASS | 62 | 3.8 | 2 |
