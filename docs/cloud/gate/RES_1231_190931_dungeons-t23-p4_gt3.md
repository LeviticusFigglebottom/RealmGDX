# Result 1231_190931_dungeons-t23-p4_gt3 (FINAL, 19:31 UTC, by GT3)
- branch: claude/prod-dungeons-trial23-p4 @ 4788cc6b7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```
TABLE game out1n6 reader new won 0 of 10   [dodge_tell0.2]
TABLE game out1n6 reader new won 8 of 10   [dodge_tell0.35]
TABLE game out1n6 reader new won 10 of 10   [dodge_tell0.5]
TABLE game out1n6 reader new won 10 of 10   [guard_up_tell0.2]
TABLE game out1n6 reader new won 10 of 10   [guard_up_tell0.35]
TABLE game out1n6 reader new won 10 of 10   [guard_up_tell0.5]
TABLE game out1n6 reader new won 7 of 10   [parry_tell0.2]
TABLE game out1n6 reader new won 8 of 10   [parry_tell0.35]
TABLE game out1n6 reader new won 10 of 10   [parry_tell0.5]
```

**With every start different, all rows are ten different fights, and the answer of t19 stands: the standing guard needs no eyes.**

| run | won | different fights | seconds | king left | hero left |
|---|---|---|---|---|---|
| dodge_tell0.2 | 0 of 10 | 10 | 42 (33 to 51) | 20 % | 0 % |
| dodge_tell0.35 | 8 of 10 | 10 | 42 (34 to 48) | 4 % | 40 % |
| dodge_tell0.5 | 10 of 10 | 10 | 42 (35 to 54) | 0 % | 54 % |
| guard_up_tell0.2 | 10 of 10 | 10 | 37 (30 to 44) | 0 % | 60 % |
| guard_up_tell0.35 | 10 of 10 | 10 | 36 (30 to 44) | 0 % | 55 % |
| guard_up_tell0.5 | 10 of 10 | 10 | 37 (30 to 44) | 0 % | 56 % |
| parry_tell0.2 | 7 of 10 | 10 | 39 (28 to 50) | 2 % | 25 % |
| parry_tell0.35 | 8 of 10 | 10 | 35 (25 to 44) | 1 % | 42 % |
| parry_tell0.5 | 10 of 10 | 10 | 29 (21 to 38) | 0 % | 68 % |

- **guard_up** wins 10 of 10 at every reading, and keeps as much health with 0.2 as with 0.5: seeing the signs is worth nothing to him.
- **dodge** falls from 10 through 8 to 0, **parry** see the table: both are paid for by the eye.
- At poor reading (0.2) the shield is far the best answer to him, and it asks the least of the player.

**Every line, whole, of the runs that have ended:**

dodge_tell0.2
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

dodge_tell0.35
```
DUEL game out1n6 reader new seed 7: dead 39 s king 24% hero 0% phase 2 kit 5 king's { "hit": 8, "dodged": 4 } hurt by { "king:": 79.6, "king:heavy": 57.9, "barrow_skeleton_1": 90.1, "king:sweep": 22.4 } n { "king:": 5, "king:heavy": 2, "barrow_skeleton_1": 11, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 43 s king 0% hero 55% phase 2 kit 3 king's { "hit": 5, "dodged": 7 } hurt by { "king:": 62.0, "king:heavy": 28.8, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 48.1 } n { "king:": 4, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 2: WON 44 s king 0% hero 55% phase 2 kit 5 king's { "hit": 7, "dodged": 5, "blocked": 1 } hurt by { "king:": 98.2, "king:sweep": 22.4, "barrow_skeleton_1": 74.0 } n { "king:": 7, "king:sweep": 1, "barrow_skeleton_1": 10 }
DUEL game out1n6 reader new seed 3: WON 44 s king 0% hero 28% phase 2 kit 5 king's { "dodged": 4, "hit": 8, "guard_break": 1 } hurt by { "king:": 103.4, "king:heavy": 53.2, "barrow_skeleton_1": 65.2 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 9 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 62% phase 2 kit 2 king's { "dodged": 7, "hit": 5 } hurt by { "king:": 86.4, "barrow_skeleton_1": 41.4 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 41 s king 0% hero 81% phase 2 kit 2 king's { "dodged": 10, "hit": 3, "missed": 1 } hurt by { "king:": 30.9, "king:heavy": 30.0, "barrow_skeleton_1": 16.2, "barrow_skeleton_2": 31.9 } n { "king:": 2, "king:heavy": 1, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: dead 43 s king 19% hero 0% phase 2 kit 5 king's { "hit": 9, "dodged": 4 } hurt by { "king:": 114.8, "king:heavy": 53.8, "barrow_skeleton_1": 7.9, "barrow_skeleton_2": 73.8 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 9 }
DUEL game out1n6 reader new seed 8: WON 48 s king 0% hero 50% phase 2 kit 5 king's { "hit": 6, "dodged": 6 } hurt by { "king:": 96.4, "barrow_skeleton_1": 103.1 } n { "king:": 6, "barrow_skeleton_1": 13 }
DUEL game out1n6 reader new seed 9: WON 34 s king 0% hero 52% phase 2 kit 2 king's { "hit": 6, "dodged": 5 } hurt by { "king:": 83.5, "barrow_skeleton_1": 31.8, "king:sweep": 22.4 } n { "king:": 5, "barrow_skeleton_1": 4, "king:sweep": 1 }
DUEL game out1n6 reader new seed 10: WON 47 s king 0% hero 14% phase 2 kit 5 king's { "hit": 7, "dodged": 6 } hurt by { "king:": 102.9, "barrow_skeleton_1": 23.4, "king:heavy": 29.7, "barrow_skeleton_2": 79.8 } n { "king:": 6, "barrow_skeleton_1": 3, "king:heavy": 1, "barrow_skeleton_2": 10 }
TABLE game out1n6 reader new won 8 of 10
```

dodge_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 45 s king 0% hero 46% phase 2 kit 4 king's { "hit": 6, "dodged": 9 } hurt by { "king:": 81.4, "barrow_skeleton_1": 72.4, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 9, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 81% phase 2 kit 2 king's { "hit": 4, "dodged": 6, "blocked": 1 } hurt by { "king:": 44.9, "king:heavy": 31.2, "barrow_skeleton_1": 8.0, "barrow_skeleton_2": 24.2 } n { "king:": 3, "king:heavy": 2, "barrow_skeleton_1": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 35 s king 0% hero 47% phase 2 kit 1 king's { "hit": 4, "dodged": 8 } hurt by { "king:": 69.7, "barrow_skeleton_1": 27.4 } n { "king:": 4, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 3: WON 42 s king 0% hero 47% phase 2 kit 2 king's { "dodged": 8, "hit": 6, "guard_break": 1 } hurt by { "king:": 81.4, "king:heavy": 27.3, "barrow_skeleton_1": 34.0 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 4: WON 37 s king 0% hero 62% phase 2 kit 2 king's { "dodged": 7, "hit": 5 } hurt by { "king:": 86.4, "barrow_skeleton_1": 41.4 } n { "king:": 5, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 5: WON 44 s king 0% hero 61% phase 2 kit 1 king's { "dodged": 9, "hit": 2, "parried": 1 } hurt by { "king:": 32.9, "barrow_skeleton_1": 50.4 } n { "king:": 2, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 6: WON 45 s king 0% hero 54% phase 2 kit 3 king's { "hit": 4, "dodged": 9 } hurt by { "king:": 47.8, "king:heavy": 27.3, "barrow_skeleton_1": 80.8 } n { "king:": 3, "king:heavy": 1, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 8: WON 54 s king 0% hero 20% phase 2 kit 5 king's { "dodged": 9, "hit": 6 } hurt by { "barrow_skeleton_1": 96.7, "king:": 73.2, "king:heavy": 60.0 } n { "barrow_skeleton_1": 12, "king:": 4, "king:heavy": 2 }
DUEL game out1n6 reader new seed 9: WON 41 s king 0% hero 70% phase 2 kit 1 king's { "hit": 2, "dodged": 12 } hurt by { "king:": 35.0, "barrow_skeleton_1": 39.7 } n { "king:": 2, "barrow_skeleton_1": 5 }
DUEL game out1n6 reader new seed 10: WON 43 s king 0% hero 56% phase 2 kit 4 king's { "hit": 5, "dodged": 8 } hurt by { "king:": 65.2, "barrow_skeleton_1": 23.4, "barrow_skeleton_2": 55.8, "king:heavy": 29.7 } n { "king:": 4, "barrow_skeleton_1": 3, "barrow_skeleton_2": 7, "king:heavy": 1 }
TABLE game out1n6 reader new won 10 of 10
```

guard_up_tell0.2
```
DUEL game out1n6 reader new seed 7: WON 39 s king 0% hero 45% phase 2 kit 3 king's { "blocked": 5, "guard_break": 1, "hit": 6, "dodged": 1 } hurt by { "king:": 93.7, "king:heavy": 34.8, "barrow_skeleton_1": 28.3, "barrow_skeleton_2": 7.8 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 5, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 65% phase 2 kit 1 king's { "blocked": 8, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 45.3, "king:heavy": 7.1, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 11.5 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 35 s king 0% hero 51% phase 2 kit 1 king's { "blocked": 6, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 56.3, "king:heavy": 7.2, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 35 s king 0% hero 89% phase 2 kit 1 king's { "blocked": 8, "guard_break": 3, "hit": 1, "parried": 1 } hurt by { "king:": 21.8, "king:heavy": 7.3, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 11.4 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 4: WON 30 s king 0% hero 51% phase 2 kit 0 king's { "blocked": 5, "guard_break": 2, "hit": 1, "parried": 2 } hurt by { "king:": 17.6, "king:heavy": 7.2, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 7.6 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 5: WON 37 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 8, "guard_break": 2, "hit": 3, "dodged": 1 } hurt by { "king:": 45.4, "king:heavy": 7.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 19.1 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: WON 44 s king 0% hero 53% phase 2 kit 2 king's { "blocked": 10, "guard_break": 2, "hit": 4, "dodged": 1 } hurt by { "king:": 81.8, "barrow_skeleton_1": 27.2, "king:heavy": 7.4, "barrow_skeleton_2": 10.1, "barrow_skeleton_3": 9.8 } n { "king:": 11, "barrow_skeleton_1": 5, "king:heavy": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 8: WON 33 s king 0% hero 62% phase 2 kit 0 king's { "blocked": 10, "guard_break": 2 } hurt by { "king:": 11.5, "king:heavy": 4.7, "barrow_skeleton_1": 11.7, "barrow_skeleton_2": 9.5 } n { "king:": 8, "king:heavy": 2, "barrow_skeleton_1": 3, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 9: WON 39 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 8, "guard_break": 3, "hit": 3 } hurt by { "king:": 47.8, "king:heavy": 7.3, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 21.7 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 10: WON 37 s king 0% hero 81% phase 2 kit 1 king's { "blocked": 8, "guard_break": 3, "hit": 1, "parried": 1 } hurt by { "king:": 23.2, "barrow_skeleton_1": 17.4, "king:heavy": 4.9, "barrow_skeleton_2": 17.9 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 2, "barrow_skeleton_2": 3 }
TABLE game out1n6 reader new won 10 of 10
```

guard_up_tell0.35
```
DUEL game out1n6 reader new seed 7: WON 39 s king 0% hero 45% phase 2 kit 3 king's { "blocked": 5, "guard_break": 1, "hit": 6, "dodged": 1 } hurt by { "king:": 93.7, "king:heavy": 34.8, "barrow_skeleton_1": 28.3, "barrow_skeleton_2": 7.8 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 5, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 8, "guard_break": 2, "hit": 4 } hurt by { "king:": 45.0, "king:heavy": 7.3, "barrow_skeleton_1": 15.9, "king:sweep": 23.8, "barrow_skeleton_2": 5.8 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 35 s king 0% hero 51% phase 2 kit 1 king's { "blocked": 6, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 56.3, "king:heavy": 7.2, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 36 s king 0% hero 71% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "hit": 2, "dodged": 1 } hurt by { "king:": 42.6, "king:heavy": 7.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 8.2 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 4: WON 30 s king 0% hero 51% phase 2 kit 0 king's { "blocked": 5, "guard_break": 2, "hit": 1, "parried": 2 } hurt by { "king:": 17.6, "king:heavy": 7.2, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 7.6 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 5: WON 37 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 8, "guard_break": 2, "hit": 3, "dodged": 1 } hurt by { "king:": 45.4, "king:heavy": 7.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 19.1 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: WON 44 s king 0% hero 53% phase 2 kit 2 king's { "blocked": 10, "guard_break": 2, "hit": 4, "dodged": 1 } hurt by { "king:": 81.8, "barrow_skeleton_1": 27.2, "king:heavy": 7.4, "barrow_skeleton_2": 10.1, "barrow_skeleton_3": 9.8 } n { "king:": 11, "barrow_skeleton_1": 5, "king:heavy": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 8: WON 31 s king 0% hero 46% phase 2 kit 1 king's { "blocked": 6, "guard_break": 1, "hit": 3, "parried": 1 } hurt by { "king:": 26.9, "king:heavy": 32.2, "barrow_skeleton_1": 11.7, "king:sweep": 23.8, "barrow_skeleton_2": 3.8 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 9: WON 39 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 8, "guard_break": 3, "hit": 3 } hurt by { "king:": 47.8, "king:heavy": 7.3, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 21.7 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 10: WON 37 s king 0% hero 81% phase 2 kit 1 king's { "blocked": 8, "guard_break": 3, "hit": 1, "parried": 1 } hurt by { "king:": 23.2, "barrow_skeleton_1": 17.4, "king:heavy": 4.9, "barrow_skeleton_2": 17.9 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 2, "barrow_skeleton_2": 3 }
TABLE game out1n6 reader new won 10 of 10
```

guard_up_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 39 s king 0% hero 45% phase 2 kit 3 king's { "blocked": 5, "guard_break": 1, "hit": 6, "dodged": 1 } hurt by { "king:": 93.7, "king:heavy": 34.8, "barrow_skeleton_1": 28.3, "barrow_skeleton_2": 7.8 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 5, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 1: WON 37 s king 0% hero 47% phase 2 kit 1 king's { "blocked": 8, "guard_break": 2, "hit": 4 } hurt by { "king:": 45.0, "king:heavy": 7.3, "barrow_skeleton_1": 15.9, "king:sweep": 23.8, "barrow_skeleton_2": 5.8 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "king:sweep": 1, "barrow_skeleton_2": 3 }
DUEL game out1n6 reader new seed 2: WON 35 s king 0% hero 51% phase 2 kit 1 king's { "blocked": 6, "guard_break": 2, "hit": 3, "parried": 1 } hurt by { "king:": 56.3, "king:heavy": 7.2, "barrow_skeleton_1": 25.9, "barrow_skeleton_2": 3.8 } n { "king:": 6, "king:heavy": 3, "barrow_skeleton_1": 4, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 3: WON 36 s king 0% hero 71% phase 2 kit 1 king's { "blocked": 9, "guard_break": 2, "hit": 2, "dodged": 1 } hurt by { "king:": 42.6, "king:heavy": 7.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 8.2 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 4: WON 30 s king 0% hero 51% phase 2 kit 0 king's { "blocked": 5, "guard_break": 2, "hit": 1, "parried": 2 } hurt by { "king:": 17.6, "king:heavy": 7.2, "barrow_skeleton_1": 15.9, "barrow_skeleton_2": 7.6 } n { "king:": 3, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 1 }
DUEL game out1n6 reader new seed 5: WON 37 s king 0% hero 57% phase 2 kit 1 king's { "blocked": 8, "guard_break": 2, "hit": 3, "dodged": 1 } hurt by { "king:": 45.4, "king:heavy": 7.1, "barrow_skeleton_1": 15.5, "barrow_skeleton_2": 19.1 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 2, "barrow_skeleton_2": 4 }
DUEL game out1n6 reader new seed 6: WON 44 s king 0% hero 53% phase 2 kit 2 king's { "blocked": 10, "guard_break": 2, "hit": 4, "dodged": 1 } hurt by { "king:": 81.8, "barrow_skeleton_1": 27.2, "king:heavy": 7.4, "barrow_skeleton_2": 10.1, "barrow_skeleton_3": 9.8 } n { "king:": 11, "barrow_skeleton_1": 5, "king:heavy": 3, "barrow_skeleton_2": 2, "barrow_skeleton_3": 2 }
DUEL game out1n6 reader new seed 8: WON 31 s king 0% hero 46% phase 2 kit 1 king's { "blocked": 6, "guard_break": 1, "hit": 3, "parried": 1 } hurt by { "king:": 26.9, "king:heavy": 32.2, "barrow_skeleton_1": 11.7, "king:sweep": 23.8, "barrow_skeleton_2": 3.8 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 3, "king:sweep": 1, "barrow_skeleton_2": 2 }
DUEL game out1n6 reader new seed 9: WON 39 s king 0% hero 50% phase 2 kit 1 king's { "blocked": 8, "guard_break": 3, "hit": 3 } hurt by { "king:": 47.8, "king:heavy": 7.3, "barrow_skeleton_1": 17.6, "barrow_skeleton_2": 21.7 } n { "king:": 8, "king:heavy": 3, "barrow_skeleton_1": 3, "barrow_skeleton_2": 5 }
DUEL game out1n6 reader new seed 10: WON 38 s king 0% hero 88% phase 2 kit 1 king's { "blocked": 7, "guard_break": 1, "hit": 2, "parried": 3, "dodged": 1 } hurt by { "king:": 27.9, "barrow_skeleton_1": 17.4, "king:heavy": 4.9, "barrow_skeleton_2": 6.0 } n { "king:": 7, "barrow_skeleton_1": 3, "king:heavy": 2, "barrow_skeleton_2": 3 }
TABLE game out1n6 reader new won 10 of 10
```

parry_tell0.2
```
DUEL game out1n6 reader new seed 7: dead 38 s king 3% hero 0% phase 2 kit 5 king's { "hit": 12, "parried": 2, "downed": 1 } hurt by { "king:": 147.7, "king:heavy": 62.1, "barrow_skeleton_1": 16.0, "king:sweep": 24.2 } n { "king:": 9, "king:heavy": 3, "barrow_skeleton_1": 2, "king:sweep": 1 }
DUEL game out1n6 reader new seed 1: WON 38 s king 0% hero 42% phase 2 kit 5 king's { "hit": 8, "parried": 3 } hurt by { "king:": 80.6, "king:heavy": 57.3, "king:sweep": 22.3, "barrow_skeleton_2": 47.2 } n { "king:": 5, "king:heavy": 2, "king:sweep": 1, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 2: WON 36 s king 0% hero 51% phase 2 kit 3 king's { "hit": 5, "parried": 4 } hurt by { "king:": 64.5, "barrow_skeleton_1": 16.3, "king:heavy": 30.0, "barrow_skeleton_2": 47.6 } n { "king:": 4, "barrow_skeleton_1": 2, "king:heavy": 1, "barrow_skeleton_2": 6 }
DUEL game out1n6 reader new seed 3: WON 28 s king 0% hero 63% phase 2 kit 2 king's { "parried": 5, "hit": 3 } hurt by { "barrow_skeleton_1": 56.4, "king:heavy": 30.0, "king:": 39.7 } n { "barrow_skeleton_1": 7, "king:heavy": 1, "king:": 2 }
DUEL game out1n6 reader new seed 4: WON 47 s king 0% hero 20% phase 2 kit 5 king's { "parried": 4, "hit": 7, "dodged": 1 } hurt by { "king:": 102.6, "barrow_skeleton_1": 96.8, "king:heavy": 30.0 } n { "king:": 6, "barrow_skeleton_1": 12, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 33 s king 0% hero 59% phase 2 kit 4 king's { "parried": 4, "hit": 6 } hurt by { "barrow_skeleton_1": 48.1, "king:": 93.8, "king:heavy": 28.8 } n { "barrow_skeleton_1": 6, "king:": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 6: WON 46 s king 0% hero 2% phase 2 kit 5 king's { "hit": 6, "parried": 3 } hurt by { "king:": 63.2, "king:heavy": 57.3, "barrow_skeleton_1": 127.2 } n { "king:": 4, "king:heavy": 2, "barrow_skeleton_1": 16 }
DUEL game out1n6 reader new seed 8: WON 50 s king 0% hero 9% phase 2 kit 5 king's { "hit": 6, "parried": 5 } hurt by { "king:": 89.8, "barrow_skeleton_1": 120.6, "king:heavy": 30.0 } n { "king:": 5, "barrow_skeleton_1": 15, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: dead 37 s king 11% hero 0% phase 2 kit 5 king's { "hit": 8, "parried": 2 } hurt by { "king:": 128.5, "barrow_skeleton_1": 92.0, "king:heavy": 29.7 } n { "king:": 7, "barrow_skeleton_1": 12, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: dead 34 s king 4% hero 0% phase 2 kit 5 king's { "hit": 10, "parried": 1 } hurt by { "king:": 121.1, "king:heavy": 57.9, "barrow_skeleton_1": 48.6, "king:sweep": 22.4 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 6, "king:sweep": 1 }
TABLE game out1n6 reader new won 7 of 10
```

parry_tell0.35
```
DUEL game out1n6 reader new seed 7: WON 36 s king 0% hero 41% phase 2 kit 5 king's { "hit": 8, "parried": 3 } hurt by { "king:": 103.5, "king:heavy": 56.9, "barrow_skeleton_1": 47.9 } n { "king:": 6, "king:heavy": 2, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 1: WON 34 s king 0% hero 46% phase 2 kit 1 king's { "hit": 2, "parried": 6, "blocked": 1 } hurt by { "king:": 30.0, "barrow_skeleton_1": 66.3, "king:heavy": 2.5 } n { "king:": 2, "barrow_skeleton_1": 9, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 41 s king 0% hero 48% phase 2 kit 5 king's { "hit": 8, "parried": 4 } hurt by { "king:": 144.5, "barrow_skeleton_1": 56.9 } n { "king:": 8, "barrow_skeleton_1": 7 }
DUEL game out1n6 reader new seed 3: WON 25 s king 0% hero 48% phase 2 kit 0 king's { "parried": 5, "hit": 1 } hurt by { "barrow_skeleton_1": 31.3, "king:": 20.4 } n { "barrow_skeleton_1": 4, "king:": 1 }
DUEL game out1n6 reader new seed 4: WON 32 s king 0% hero 67% phase 2 kit 2 king's { "parried": 4, "hit": 5, "blocked": 1 } hurt by { "king:": 86.0, "barrow_skeleton_1": 34.4, "king:heavy": 2.5 } n { "king:": 5, "barrow_skeleton_1": 5, "king:heavy": 1 }
DUEL game out1n6 reader new seed 5: WON 27 s king 0% hero 67% phase 2 kit 1 king's { "parried": 5, "hit": 2 } hurt by { "barrow_skeleton_1": 39.8, "king:": 37.2 } n { "barrow_skeleton_1": 5, "king:": 2 }
DUEL game out1n6 reader new seed 6: dead 39 s king 5% hero 0% phase 2 kit 5 king's { "hit": 7, "parried": 3, "blocked": 1 } hurt by { "king:": 75.8, "king:heavy": 86.0, "barrow_skeleton_1": 88.2 } n { "king:": 5, "king:heavy": 3, "barrow_skeleton_1": 11 }
DUEL game out1n6 reader new seed 8: WON 44 s king 0% hero 52% phase 2 kit 4 king's { "hit": 4, "parried": 7 } hurt by { "king:": 50.8, "barrow_skeleton_1": 96.7, "king:heavy": 30.0 } n { "king:": 3, "barrow_skeleton_1": 12, "king:heavy": 1 }
DUEL game out1n6 reader new seed 9: WON 37 s king 0% hero 53% phase 2 kit 5 king's { "hit": 7, "parried": 5 } hurt by { "king:": 110.9, "barrow_skeleton_1": 55.9, "king:heavy": 30.0 } n { "king:": 6, "barrow_skeleton_1": 7, "king:heavy": 1 }
DUEL game out1n6 reader new seed 10: dead 34 s king 4% hero 0% phase 2 kit 5 king's { "hit": 10, "parried": 1 } hurt by { "king:": 121.1, "king:heavy": 57.9, "barrow_skeleton_1": 48.6, "king:sweep": 22.4 } n { "king:": 7, "king:heavy": 2, "barrow_skeleton_1": 6, "king:sweep": 1 }
TABLE game out1n6 reader new won 8 of 10
```

parry_tell0.5
```
DUEL game out1n6 reader new seed 7: WON 30 s king 0% hero 81% phase 2 kit 2 king's { "hit": 4, "parried": 4 } hurt by { "king:": 48.3, "barrow_skeleton_1": 30.9, "king:heavy": 29.7 } n { "king:": 3, "barrow_skeleton_1": 4, "king:heavy": 1 }
DUEL game out1n6 reader new seed 1: WON 31 s king 0% hero 73% phase 2 kit 1 king's { "hit": 3, "parried": 5, "blocked": 1 } hurt by { "king:": 50.3, "barrow_skeleton_1": 18.6, "king:heavy": 2.5 } n { "king:": 3, "barrow_skeleton_1": 3, "king:heavy": 1 }
DUEL game out1n6 reader new seed 2: WON 38 s king 0% hero 51% phase 2 kit 2 king's { "hit": 5, "parried": 5 } hurt by { "king:": 65.7, "barrow_skeleton_1": 42.2, "king:heavy": 30.0 } n { "king:": 4, "barrow_skeleton_1": 6, "king:heavy": 1 }
DUEL game out1n6 reader new seed 3: WON 25 s king 0% hero 81% phase 2 kit 1 king's { "parried": 4, "hit": 2 } hurt by { "barrow_skeleton_1": 23.2, "king:": 40.4 } n { "barrow_skeleton_1": 3, "king:": 2 }
DUEL game out1n6 reader new seed 4: WON 28 s king 0% hero 47% phase 2 kit 1 king's { "parried": 3, "hit": 5, "blocked": 1 } hurt by { "king:": 86.8, "king:heavy": 2.5, "barrow_skeleton_1": 7.7 } n { "king:": 5, "king:heavy": 1, "barrow_skeleton_1": 1 }
DUEL game out1n6 reader new seed 5: WON 21 s king 0% hero 100% phase 2 kit 0 king's { "parried": 4 } hurt by {  } n {  }
DUEL game out1n6 reader new seed 6: WON 30 s king 0% hero 56% phase 2 kit 1 king's { "hit": 3, "parried": 4, "blocked": 1 } hurt by { "king:": 36.7, "king:heavy": 27.3, "barrow_skeleton_1": 24.8 } n { "king:": 3, "king:heavy": 1, "barrow_skeleton_1": 3 }
DUEL game out1n6 reader new seed 8: WON 28 s king 0% hero 69% phase 2 kit 0 king's { "parried": 7, "hit": 1 } hurt by { "king:": 14.9, "barrow_skeleton_1": 15.8 } n { "king:": 1, "barrow_skeleton_1": 2 }
DUEL game out1n6 reader new seed 9: WON 29 s king 0% hero 67% phase 2 kit 1 king's { "hit": 2, "parried": 7 } hurt by { "king:": 35.2, "barrow_skeleton_1": 42.0 } n { "king:": 2, "barrow_skeleton_1": 6 }
DUEL game out1n6 reader new seed 10: WON 28 s king 0% hero 59% phase 2 kit 1 king's { "hit": 3, "parried": 5 } hurt by { "king:": 54.4, "barrow_skeleton_1": 31.5 } n { "king:": 3, "barrow_skeleton_1": 4 }
TABLE game out1n6 reader new won 10 of 10
```

9 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| dodge_tell0.2 | PASS | 75 | 3.7 | 1 |
| dodge_tell0.35 | PASS | 78 | 3.7 | 1 |
| dodge_tell0.5 | PASS | 80 | 3.7 | 2 |
| guard_up_tell0.2 | PASS | 79 | 3.7 | 2 |
| guard_up_tell0.35 | PASS | 80 | 3.7 | 2 |
| guard_up_tell0.5 | PASS | 83 | 3.7 | 1 |
| parry_tell0.2 | PASS | 78 | 3.7 | 2 |
| parry_tell0.35 | PASS | 85 | 3.7 | 2 |
| parry_tell0.5 | PASS | 90 | 3.7 | 1 |
